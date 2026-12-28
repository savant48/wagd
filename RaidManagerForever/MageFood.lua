local _, F = ...
-- Water and food from a mage, in a party or a raid. Every client keeps the same queue from
-- the group's addon messages; a mage who opens a trade claims the order, so two mages never
-- serve the same one. The trade opens only on a click; the addon then puts the stacks in,
-- and both players accept it themselves. Unlike summons it works inside instances.
local T,U=F.T,F.ui
local M=U.M
local W={}
F.food=W

local PREFIX="RMFEat"
-- Conjured items by rank, lowest first, and the level each rank is drunk or eaten from.
local ITEMS={
    water={5350,2288,2136,3772,8077,8078,8079},
    food={5349,1113,1114,1487,8075,8076,22895},
}
local LEVELS={1,5,15,25,35,45,55}
local KINDS={"water","food"}
local SPELLS={water={5504,"Conjure Water"},food={587,"Conjure Food"}}
local PICTURES={water="Interface\\Icons\\INV_Drink_07",food="Interface\\Icons\\INV_Misc_Food_11"}
local ICON=PICTURES.water
local SLOTS,ROWS,BAGS=6,10,4
-- Seconds: repeat of my state, silence that ends a peer's entry, a chat entry, a claim whose
-- trade never opened, a claim without a repeat, a mage's answer from a group of long ago,
-- and the pause between two stacks put into the trade.
local BEAT,QUIET,CHAT_TTL,GRACE,CLAIM_QUIET,STALE,STEP=30,100,600,8,40,3600,.3
local WORDS={["water"]="water",["вода"]="water",["food"]="food",["bread"]="food",["булки"]="food"}

local kindOf,rankOf={}, {}
for _,kind in ipairs(KINDS) do
    for rank,id in ipairs(ITEMS[kind]) do kindOf[id],rankOf[id]=kind,rank end
end

-- queue[name]={t=,water=,food=,chat=,seen=}; claims[name]={by=,seen=,trading=,expires=}
local queue,claims,mages,outbox={}, {}, {}, {}
local active,beatAt=false,-100
-- What my own request window holds before it is sent.
local draft={"water"}
local popupOpen,windowOpen,wasNear,nearSeen,got=false,false,false,{},nil
local trade -- the open trade: {partner=, sent=, step=, busy=}
local askPopup,popup,window,helper,ticker
local scheduled,session=false,0
local update

local function now() return GetTime() end
local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end
local function grouped() return (IsInRaid() or IsInGroup()) and true or false end
local function channel()
    local instance=LE_PARTY_CATEGORY_INSTANCE
    if instance and IsInGroup(instance) and not IsInGroup(LE_PARTY_CATEGORY_HOME) then return "INSTANCE_CHAT" end
    return IsInRaid() and "RAID" or "PARTY"
end
local function isMage()
    local _,class=UnitClass("player")
    return class=="MAGE"
end
local function saved()
    local root=RaidManagerForeverDB
    root.food=root.food or {}
    local v=root.food[F.name]
    if not v then v={} root.food[F.name]=v end
    return v
end
local function accepting() return active and isMage() and saved().answer==true end
local function member(name) return F.roster[name] end

-- The accepting mages other than me: whom my own order can go to.
local function others()
    local list={}
    for name in pairs(mages) do list[#list+1]=name end
    table.sort(list)
    return list
end

-- Whether the trade distance is reached. Where the game does not say, the button is offered
-- and the game itself answers "too far".
local function near(name)
    local m=member(name)
    if not m or inCombat() then return false end
    if CheckInteractDistance then
        local ok,close=pcall(CheckInteractDistance,m.unit,2)
        if ok and F.readable(close) and close~=nil then return close and true or false end
    end
    if UnitInRange then
        local ok,close,checked=pcall(UnitInRange,m.unit)
        if ok and F.readable(close) and F.readable(checked) and checked and not close then return false end
    end
    return true
end

-- Transport -------------------------------------------------------------------
local function flush()
    if F.locked() then return end
    -- What was meant for a group I am no longer in is dropped.
    if not grouped() then outbox={} return end
    while outbox[1] do
        local code=C_ChatInfo.SendAddonMessage(PREFIX,outbox[1],channel())
        -- Refused (throttled or locked): it goes on the next tick.
        if code and code~=0 and code~=true then return end
        table.remove(outbox,1)
    end
end
local function send(text)
    for _,waiting in ipairs(outbox) do if waiting==text then return end end
    if #outbox<64 then outbox[#outbox+1]=text end
    flush()
end

-- Queue -------------------------------------------------------------------------
local function count(n) return math.max(0,math.min(SLOTS,math.floor(tonumber(n) or 0))) end
local function put(name,t,water,food,chat)
    water,food=count(water),count(food)
    food=math.min(food,SLOTS-water)
    if water+food==0 then queue[name],claims[name]=nil,nil return end
    local e=queue[name]
    if not e then e={t=t,chat=chat} queue[name]=e end
    e.t,e.water,e.food=math.min(e.t,t),water,food
    if not chat then e.chat,e.seen=false,now() end
    return e
end
local function remove(name) queue[name],claims[name]=nil,nil end

local function ordered()
    local list={}
    for name in pairs(queue) do if name~=F.name then list[#list+1]=name end end
    table.sort(list,function(a,b)
        if queue[a].t~=queue[b].t then return queue[a].t<queue[b].t end
        return a<b
    end)
    return list
end
local function position(name)
    local i,mine=1,queue[name]
    for other,e in pairs(queue) do
        if other~=name and (e.t<mine.t or e.t==mine.t and other<name) then i=i+1 end
    end
    return i
end
local function words(water,food)
    local parts={}
    if water>0 then parts[#parts+1]=string.format(T("water ×%d"),water) end
    if food>0 then parts[#parts+1]=string.format(T("food ×%d"),food) end
    return table.concat(parts,", ")
end

-- Claims --------------------------------------------------------------------
local function release(name)
    local c=claims[name]
    if c and c.by==F.name then
        claims[name]=nil
        send("U:"..name)
    end
end
-- Two mages on one player at the same moment: the name that sorts first keeps it.
local function claim(name,trading)
    local c=claims[name]
    if c and c.by~=F.name and c.by<F.name then return false end
    if not c or c.by~=F.name then
        c={by=F.name,seen=now()}
        claims[name]=c
        send("C:"..name)
    end
    c.trading=trading or c.trading
    c.expires=not c.trading and now()+GRACE or nil
    return true
end

-- Bags ------------------------------------------------------------------------
local function stacks()
    local list={}
    local api=C_Container
    if not api then return list end
    for bag=0,BAGS do
        for slot=1,api.GetContainerNumSlots(bag) or 0 do
            local info=api.GetContainerItemInfo(bag,slot)
            if info and info.itemID and kindOf[info.itemID] and not info.isLocked then
                list[#list+1]={bag=bag,slot=slot,id=info.itemID,kind=kindOf[info.itemID],count=info.stackCount or 1}
            end
        end
    end
    return list
end
local function stock()
    local have={water=0,food=0}
    for _,s in ipairs(stacks()) do have[s.kind]=have[s.kind]+1 end
    return have
end
local function level(name)
    local m=member(name)
    local n=m and UnitLevel and UnitLevel(m.unit)
    return n and F.readable(n) and n>0 and n or 60
end
-- The best stacks a player of this level can use: the highest rank first, full stacks first.
local function choose(kind,n,lvl)
    local list={}
    for _,s in ipairs(stacks()) do
        if s.kind==kind and LEVELS[rankOf[s.id]]<=lvl then list[#list+1]=s end
    end
    table.sort(list,function(a,b)
        if rankOf[a.id]~=rankOf[b.id] then return rankOf[a.id]>rankOf[b.id] end
        if a.count~=b.count then return a.count>b.count end
        if a.bag~=b.bag then return a.bag<b.bag end
        return a.slot<b.slot
    end)
    local out={}
    for i=1,math.min(n,#list) do out[i]=list[i] end
    return out
end

-- The requester's side ----------------------------------------------------------
local function drafted()
    local water,food=0,0
    for _,kind in ipairs(draft) do
        if kind=="water" then water=water+1 else food=food+1 end
    end
    return water,food
end
function W.add(kind)
    if #draft<SLOTS then draft[#draft+1]=kind end
    update()
end
function W.take(i)
    if draft[i] then table.remove(draft,i) end
    update()
end
function W.request()
    if not active or #others()==0 then F.say("No mage is taking water orders.") return end
    local water,food=drafted()
    if water+food==0 or queue[F.name] then return end
    local t=GetServerTime()
    put(F.name,t,water,food)
    got,wasNear=nil,false
    send("R:"..t..":"..water..":"..food)
    update()
end
function W.cancel()
    popupOpen,got=false,nil
    if queue[F.name] then
        remove(F.name)
        send("X")
    end
    update()
end
-- The mage my button goes to: the one who already took the order, else the first one near.
local function myMage()
    local c=claims[F.name]
    if c then return near(c.by) and c.by or nil end
    for _,name in ipairs(others()) do if near(name) then return name end end
end
local function openTrade(name)
    local m=member(name)
    if not m or not InitiateTrade or inCombat() then return false end
    InitiateTrade(m.unit)
    return true
end
function W.collect()
    local name=queue[F.name] and myMage()
    if name then openTrade(name) end
end

-- The mage's side ---------------------------------------------------------------
function W.answer(yes)
    local v=saved()
    v.answer,v.at=yes and true or false,GetServerTime()
    if yes then
        send("W:1")
        send("?")
        windowOpen,beatAt=true,now()
    else
        for name in pairs(claims) do release(name) end
        send("W:0")
        windowOpen=false
    end
    update()
end
function W.drop(name)
    if not accepting() or not queue[name] then return end
    remove(name)
    send("G:"..name)
    update()
end
function W.give(name)
    if not accepting() or not queue[name] or not near(name) then return end
    if not claim(name) then return end
    openTrade(name)
    update()
end
-- How many wait for me.
function W.waiting() return accepting() and #ordered() or 0 end

-- Why W.toggle would only print a message, or nil.
function W.blocked()
    if not active then return "You are not in a group." end
    if not isMage() and not queue[F.name] and #others()==0 then return "No mage is taking water orders." end
end
function W.toggle()
    if not active then F.say("You are not in a group.") return end
    if isMage() and saved().answer==true then windowOpen=not windowOpen
    elseif isMage() then saved().answer=nil
    elseif #others()==0 and not queue[F.name] then F.say("No mage is taking water orders.")
    else popupOpen=not popupOpen end
    update()
end

-- Trade -------------------------------------------------------------------------
-- What lies in my side of the trade, in stacks by kind.
local function offered()
    local have={water=0,food=0}
    for i=1,SLOTS do
        local link=GetTradePlayerItemLink and GetTradePlayerItemLink(i)
        local id=link and F.readable(link) and tonumber(link:match("item:(%d+)"))
        if id and kindOf[id] then have[kindOf[id]]=have[kindOf[id]]+1 end
    end
    return have
end
local function freeSlot()
    for i=1,SLOTS do
        local item=GetTradePlayerItemInfo(i)
        if not item or item=="" then return i end
    end
end
-- Puts what is still missing into the trade, one stack at a time. Where the game refuses a
-- call, the panel's button stays for the mage to try with a click.
local function fill()
    local e=trade and queue[trade.partner]
    if not e or trade.busy or inCombat() or not ClickTradeButton then return end
    local have,list=offered(),{}
    for _,kind in ipairs(KINDS) do
        for _,s in ipairs(choose(kind,e[kind]-have[kind],level(trade.partner))) do list[#list+1]=s end
    end
    if not list[1] then update() return end
    local mine,i=trade,0
    mine.busy=true
    local function step()
        if trade~=mine then return end
        i=i+1
        local s=list[i]
        local free=s and freeSlot()
        if not free then mine.busy=false update() return end
        pcall(C_Container.PickupContainerItem,s.bag,s.slot)
        if not CursorHasItem or CursorHasItem() then
            pcall(ClickTradeButton,free)
            if CursorHasItem and CursorHasItem() then ClearCursor() end
        end
        update()
        C_Timer.After(STEP,step)
    end
    step()
end

local function tradeShow()
    trade=nil
    if not accepting() then return end
    local partner=F.unitName("NPC")
    if not partner or not member(partner) or not queue[partner] then return end
    if not claim(partner,true) then
        F.say(string.format(T("%s is already serving %s."),claims[partner].by,partner))
        return
    end
    trade={partner=partner,sent={water=0,food=0}}
    local mine=trade
    C_Timer.After(.4,function() if trade==mine then fill() end end)
    update()
end
local function snapshot()
    -- A closing window empties its slots: what was in it stays counted.
    if trade and not trade.closed then trade.sent=offered() end
    update()
end
local function tradeClosed()
    local mine=trade
    if not mine then return end
    mine.closed=true
    -- The game's "Trade complete." may come just after the window closed.
    C_Timer.After(1,function()
        if trade~=mine then return end
        trade=nil
        release(mine.partner)
        update()
    end)
    update()
end
local function info(_,message)
    if not trade or not F.readable(message) or message~=ERR_TRADE_COMPLETE then return end
    local name,sent=trade.partner,trade.sent
    local e=queue[name]
    if e and sent.water+sent.food>0 then
        local water,food=math.min(sent.water,e.water),math.min(sent.food,e.food)
        put(name,e.t,e.water-water,e.food-food,e.chat)
        send("D:"..water..":"..food..":"..name)
    end
    release(name)
    trade=nil
    update()
end

-- UI ----------------------------------------------------------------------------
local function stand(f)
    local scale=((F.guild.settings or {}).uiScale or 85)/100
    f:SetScale(scale)
    if f.moved then return end
    f:ClearAllPoints()
    f:SetPoint("TOP",UIParent,"TOP",0,-math.floor(UIParent:GetHeight()/4/scale+.5))
end
local function dialog(name,w,h,title)
    local f=CreateFrame("Frame",name,UIParent)
    f:SetSize(w,h)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) if not inCombat() then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() self.moved=true end)
    f.back=U.panel(f,0,0,w,h)
    U.style(f.back,"window")
    f.top=U.panel(f,0,0,w,h)
    f.top:SetFrameLevel(f.back:GetFrameLevel()+2)
    f.title=U.text(f.top,10,6,w-44,20,"")
    U.font(f.title,M.fontMd,true)
    U.tint(f.title,F.hub.gold)
    f.heading=title
    f:Hide()
    return f
end
local function resize(f,height)
    f:SetHeight(height)
    f.back:SetHeight(height)
    f.top:SetHeight(height)
    U.style(f.back,"window")
end
local function line(parent,x,y,w,size,tint)
    local l=U.text(parent,x,y,w,18,"")
    U.font(l,size,false)
    U.tint(l,tint)
    return l
end

local function paintAsk(show)
    if not show then if askPopup then askPopup:Hide() end return end
    if not askPopup then
        local f=dialog("RaidManagerForeverFoodAsk",300,90,"Water orders")
        f.text=line(f.top,10,30,280,M.fontMd,F.hub.white)
        f.yes=U.button(f.top,10,56,136,M.btnH,"",function() W.answer(true) end)
        U.style(f.yes,"good")
        f.no=U.button(f.top,154,56,136,M.btnH,"",function() W.answer(false) end)
        askPopup=f
    end
    local f=askPopup
    stand(f)
    f.title:SetText(T(f.heading))
    f.text:SetText(T("Take water and food orders from your group?"))
    f.yes.label:SetText(T("Yes"))
    f.no.label:SetText(T("No"))
    f:Show()
end

-- Six places, as in the trade window: a click on a filled one takes the stack out.
local function buildPopup()
    local f=dialog("RaidManagerForeverFoodOrder",300,150,"Water from a mage")
    f.close=U.button(f.top,272,6,20,20,"X",function() popupOpen=false update() end)
    f.text=line(f.top,10,28,280,M.fontSm,F.hub.muted)
    f.slots={}
    for i=1,SLOTS do
        local b=U.button(f.top,19+(i-1)*44,50,38,38,"",function() W.take(i) end,true)
        b.picture=b:CreateTexture(nil,"ARTWORK")
        b.picture:SetPoint("CENTER")
        b.picture:SetSize(32,32)
        F.ThemeManager.mask(b,b.picture)
        f.slots[i]=b
    end
    f.note=line(f.top,10,92,280,M.fontSm,F.hub.muted)
    f.water=U.button(f.top,10,114,136,M.btnH,"",function() W.add("water") end)
    f.food=U.button(f.top,154,114,136,M.btnH,"",function() W.add("food") end)
    f.go=U.button(f.top,10,142,280,M.btnLgH,"",function() W.request() end)
    U.style(f.go,"primary")
    f.collect=U.button(f.top,10,76,156,M.btnLgH,"",function() W.collect() end)
    U.style(f.collect,"primary")
    f.cancel=U.button(f.top,170,76,120,M.btnLgH,"",function() W.cancel() end)
    U.style(f.cancel,"bad")
    return f
end

local function status()
    local e=queue[F.name]
    if not e then return "" end
    local c=claims[F.name]
    local mine=myMage()
    if mine then return string.format(T("%s is near you."),mine) end
    if c then return string.format(T("%s takes your order. Come closer."),c.by) end
    return string.format(T("You are #%d in line. Go to a mage."),position(F.name))
end

local function paintPopup()
    local mine=queue[F.name]
    if not popupOpen or not active or inCombat() or not mine and (accepting() or #others()==0) then
        if popup then popup:Hide() end
        return
    end
    popup=popup or buildPopup()
    local f=popup
    stand(f)
    f.title:SetText(T(f.heading))
    local list=others()
    local water,food=drafted()
    for i,b in ipairs(f.slots) do
        local kind=draft[i]
        b:SetShown(not mine)
        b.picture:SetShown(kind~=nil)
        if kind then b.picture:SetTexture(PICTURES[kind]) end
    end
    for _,b in ipairs({f.water,f.food,f.go}) do b:SetShown(not mine) end
    f.collect:SetShown(mine~=nil and myMage()~=nil)
    f.cancel:SetShown(mine~=nil)
    if mine then
        f.text:SetText((got and T("Received: %s"):format(got).." · "..T("still waiting: %s") or "%s"):format(words(mine.water,mine.food)))
        f.note:ClearAllPoints()
        f.note:SetPoint("TOPLEFT",10,-48)
        f.note:SetText(status())
        f.collect.label:SetText(T("Get your order"))
        f.cancel.label:SetText(T("Cancel request"))
        resize(f,112)
    else
        f.text:SetText(#list==1 and string.format(T("%s takes water orders."),list[1])
            or string.format(T("Mages taking orders: %d"),#list))
        f.note:ClearAllPoints()
        f.note:SetPoint("TOPLEFT",10,-92)
        f.note:SetText(words(water,food)=="" and T("Add water or food.")
            or words(water,food).." · "..T("click a slot to remove"))
        f.water.label:SetText(T("+ Water"))
        f.food.label:SetText(T("+ Food"))
        f.water:SetEnabled(#draft<SLOTS)
        f.food:SetEnabled(#draft<SLOTS)
        f.go.label:SetText(string.format(T("Order (stacks: %d)"),#draft))
        f.go:SetEnabled(#draft>0)
        resize(f,142+M.btnLgH+8)
    end
    f:Show()
end

local function secure(name,parent,x,y,w,h)
    local b=CreateFrame("Button",name,parent,"SecureActionButtonTemplate")
    b:SetSize(w,h)
    b:SetPoint("TOPLEFT",x,-y)
    b:RegisterForClicks("AnyUp","AnyDown")
    b:SetAttribute("type","macro")
    U.style(b,"plain")
    b.label=U.text(b,4,0,w-8,h,"",nil,"CENTER")
    return b
end

local function buildWindow()
    local f=dialog("RaidManagerForeverFoodQueue",320,120,"Water queue")
    f.close=U.button(f.top,292,6,20,20,"X",function()
        if inCombat() then return end
        windowOpen=false
        update()
    end)
    f.stock=line(f.top,10,31,170,M.fontSm,F.hub.muted)
    f.conjure=secure("RaidManagerForeverFoodConjure",f.top,184,29,126,M.btnH)
    f.next=U.button(f.top,10,56,300,M.btnLgH,"",function() if f.next.player then W.give(f.next.player) end end)
    U.style(f.next,"primary")
    f.empty=line(f.top,10,58,300,M.fontSm,F.hub.muted)
    f.rows={}
    for i=1,ROWS do
        local row=U.panel(f.top,10,0,300,34)
        U.style(row,"panel")
        row.name=line(row,6,1,200,M.fontSm,F.hub.white)
        row.note=line(row,6,16,200,M.fontXs,F.hub.muted)
        row.go=U.button(row,208,6,68,M.btnSmH,"",function() if row.player then W.give(row.player) end end)
        U.style(row.go,"primary")
        row.drop=U.button(row,279,6,18,M.btnSmH,"X",function() if row.player then W.drop(row.player) end end)
        f.rows[i]=row
    end
    f.more=line(f.top,10,0,180,M.fontXs,F.hub.muted)
    f.stop=U.button(f.top,190,0,120,M.btnSmH,"",function() if not inCombat() then W.answer(false) end end)
    return f
end

local function paintWindow()
    -- The secure button makes the window protected: the game forbids touching it in combat.
    if inCombat() then return end
    if not windowOpen or not accepting() then
        if window then window:Hide() end
        return
    end
    window=window or buildWindow()
    local f=window
    stand(f)
    f.title:SetText(T(f.heading))
    local have,list=stock(),ordered()
    local need={water=0,food=0}
    local first
    for _,name in ipairs(list) do
        local e,c=queue[name],claims[name]
        need.water,need.food=need.water+e.water,need.food+e.food
        if not first and (not c or c.by==F.name) and near(name) then first=name end
    end
    f.stock:SetText(string.format(T("Stacks: water %d, food %d"),have.water,have.food))
    local kind=need.water<=have.water and need.food>have.food and "food" or "water"
    local spell=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(SPELLS[kind][1]) or SPELLS[kind][2]
    f.conjure:SetAttribute("macrotext","/cast "..spell)
    f.conjure.label:SetText(T(kind=="water" and "Conjure water" or "Conjure food"))
    f.next.player=first
    f.next:SetShown(first~=nil)
    f.next.label:SetText(first and string.format(T("Give water: %s"),first) or "")
    f.empty:SetShown(#list==0)
    f.empty:SetText(T("Nobody is waiting."))
    local top=first and 56+M.btnLgH+4 or #list==0 and 80 or 56
    for i,row in ipairs(f.rows) do
        local name=list[i]
        row.player=name
        row:SetShown(name~=nil)
        if name then
            local e,c=queue[name],claims[name]
            local close=near(name)
            local taken=c and c.by~=F.name and c.by
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",10,-(top+(i-1)*36))
            row.name:SetText(e.chat and name.." · chat" or name)
            row.note:SetText(words(e.water,e.food).." · "..(taken and string.format(T("served by %s"),taken)
                or T(close and "near" or "far")))
            row.go:SetShown(close and not taken)
            row.go.label:SetText(T("Give"))
        end
    end
    local bottom=top+math.min(#list,ROWS)*36+2
    local short=words(math.max(0,need.water-have.water),math.max(0,need.food-have.food))
    f.more:SetText(#list>ROWS and string.format(T("+%d more"),#list-ROWS)
        or short~="" and string.format(T("To conjure: %s"),short) or "")
    f.more:ClearAllPoints()
    f.more:SetPoint("TOPLEFT",10,-(bottom+2))
    f.stop:ClearAllPoints()
    f.stop:SetPoint("TOPLEFT",190,-bottom)
    f.stop.label:SetText(T("Stop accepting"))
    resize(f,bottom+M.btnSmH+8)
    f:Show()
end

-- Under the game's trade window: what was asked and what is already in.
local function paintHelper()
    local e=trade and not trade.closed and queue[trade.partner]
    if not e or inCombat() then
        if helper then helper:Hide() end
        return
    end
    if not helper then
        local f=dialog("RaidManagerForeverFoodTrade",300,100,"Water order")
        f.asked=line(f.top,10,28,280,M.fontMd,F.hub.white)
        f.done=line(f.top,10,48,280,M.fontSm,F.hub.muted)
        f.put=U.button(f.top,10,70,280,M.btnH,"",function() fill() end)
        U.style(f.put,"primary")
        helper=f
    end
    local f,have=helper,offered()
    stand(f)
    if not f.moved and TradeFrame and TradeFrame:IsShown() then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",TradeFrame,"BOTTOMLEFT",0,-4)
    end
    f.title:SetText(string.format(T("%s asks"),trade.partner))
    f.asked:SetText(words(e.water,e.food))
    local complete=have.water>=e.water and have.food>=e.food
    f.done:SetText(complete and T("All in. Check it and press Trade.")
        or words(have.water,have.food)~="" and string.format(T("In the trade: %s"),words(have.water,have.food))
        or T("Nothing in the trade yet."))
    f.put:SetShown(not complete and not trade.busy)
    f.put.label:SetText(string.format(T("Put in: %s"),words(math.max(0,e.water-have.water),math.max(0,e.food-have.food))))
    resize(f,complete and 74 or 100)
    f:Show()
end

local function paintIcons()
    local mine=active and queue[F.name]
    local keys={}
    if active and (mine or not accepting() and #others()>0) then
        keys[1]=mine and "mine:"..session..":"..mine.t or "ask:"..session
    end
    F.notify.set("water",keys,{title="Water from a mage",icon=ICON,keep=true,
        lines=function()
            if queue[F.name] then return {status()} end
            local lines={}
            for i,name in ipairs(others()) do lines[i]=string.format(T("%s takes water orders."),name) end
            return lines
        end,
        open=function() popupOpen=true update() end})
    local waiting={}
    if accepting() then
        for i,name in ipairs(ordered()) do waiting[i]=session..":"..name..":"..queue[name].t end
        if #waiting==0 then waiting[1]="on:"..session end
    end
    F.notify.set("waterQueue",waiting,{title="Water queue",icon=ICON,keep=true,
        lines=function() return ordered() end,
        open=function() windowOpen=true update() end})
end

local function paint()
    scheduled=false
    if not F.me then return end
    paintAsk(active and isMage() and saved().answer==nil and not inCombat())
    paintPopup()
    paintIcons()
    paintWindow()
    paintHelper()
end
update=function()
    if scheduled then return end
    scheduled=true
    C_Timer.After(0,paint)
end

-- Life cycle ------------------------------------------------------------------
local function reset()
    queue,claims,mages={}, {}, {}
    popupOpen,wasNear,nearSeen,got,trade=false,false,{},nil,nil
    draft={"water"}
end

-- A window comes up by itself when somebody gets within reach: mine for the order, the
-- mage's queue for a new player. Closed, it stays closed until the next approach.
local function approach()
    -- A fight is not a new approach.
    if inCombat() then return end
    if queue[F.name] then
        local close=myMage()~=nil
        if close and not wasNear then popupOpen=true end
        wasNear=close
    else wasNear=false end
    if not accepting() then nearSeen={} return end
    for name in pairs(queue) do
        if name~=F.name then
            local close=near(name)
            if close and not nearSeen[name] then windowOpen=true end
            nearSeen[name]=close or nil
        end
    end
end

local function tick()
    if not active then return end
    local t=now()
    local beat=t-beatAt>=BEAT
    if beat then beatAt=t end
    for name,seen in pairs(mages) do
        if t-seen>QUIET or not member(name) then mages[name]=nil end
    end
    for name,c in pairs(claims) do
        if c.expires and t>=c.expires then
            if c.by==F.name then release(name) else claims[name]=nil end
        elseif c.by~=F.name and (t-c.seen>CLAIM_QUIET or not mages[c.by]) then
            claims[name]=nil
        elseif c.by==F.name and t-c.seen>=10 then
            c.seen=t
            send("C:"..name)
        end
    end
    for name,e in pairs(queue) do
        if not member(name) then remove(name)
        elseif name~=F.name and (e.chat and GetServerTime()-e.t>CHAT_TTL or not e.chat and t-e.seen>QUIET) then
            remove(name)
        end
    end
    local mine=queue[F.name]
    if mine and beat then send("R:"..mine.t..":"..mine.water..":"..mine.food) end
    if beat and accepting() then
        saved().at=GetServerTime()
        send("W:1")
    end
    approach()
    flush()
    update()
end

local function check()
    if not F.me then return end
    local on=grouped()
    if on==active then
        if active then update() end
        return
    end
    if on then
        -- An answer given to a group of long ago is asked again.
        local v=saved()
        if v.at and GetServerTime()-v.at>STALE then v.answer,v.at=nil,nil end
        active=true
        session=session+1
        send("?")
        if accepting() then send("W:1") windowOpen,beatAt=true,now() end
        ticker=ticker or C_Timer.NewTicker(1,tick)
    else
        active,outbox=false,{}
        reset()
        if ticker then ticker:Cancel() ticker=nil end
    end
    update()
end

local CHANNELS={RAID=true,PARTY=true,INSTANCE_CHAT=true}
local function receive(prefix,msg,kindOfChat,sender)
    if not active or not F.readable(prefix) or prefix~=PREFIX or not F.readable(kindOfChat) or not CHANNELS[kindOfChat] then return end
    if not F.readable(msg) or not F.readable(sender) or type(msg)~="string" then return end
    sender=F.guild.name(sender)
    if not sender or sender==F.name or not member(sender) then return end
    local mage=member(sender).class=="MAGE"
    local kind,value=msg:match("^([%u?]):?(.*)$")
    if kind=="?" then
        if accepting() then
            send("W:1")
            for name,e in pairs(queue) do
                if e.chat then send("A:"..e.t..":"..e.water..":"..e.food..":"..name) end
            end
            for name,c in pairs(claims) do if c.by==F.name then send("C:"..name) end end
        end
        local mine=queue[F.name]
        if mine then send("R:"..mine.t..":"..mine.water..":"..mine.food) end
    elseif kind=="W" and mage then
        if value=="1" then mages[sender]=now()
        else
            mages[sender]=nil
            for name,c in pairs(claims) do if c.by==sender then claims[name]=nil end end
        end
    elseif kind=="R" then
        local t,water,food=value:match("^(%d+):(%d+):(%d+)")
        t=tonumber(t)
        if t and t<=GetServerTime()+300 and t>GetServerTime()-86400 then put(sender,t,water,food) end
    elseif kind=="X" then
        remove(sender)
    elseif kind=="C" and mage and member(value) then
        local c=claims[value]
        if not c or c.by==sender or sender<c.by then claims[value]={by=sender,seen=now()} end
    elseif kind=="U" and mage then
        if claims[value] and claims[value].by==sender then claims[value]=nil end
    elseif kind=="D" and mage then
        local water,food,name=value:match("^(%d+):(%d+):(.+)$")
        local e=name and queue[name]
        if e then
            water,food=math.min(count(water),e.water),math.min(count(food),e.food)
            put(name,e.t,e.water-water,e.food-food,e.chat)
            if name==F.name then
                got=words(water,food)
                if not queue[F.name] then
                    F.say(string.format(T("Received: %s"),got))
                    popupOpen,got,draft=false,nil,{"water"}
                end
            end
        end
    elseif kind=="G" and mage then
        if value==F.name then popupOpen,got=false,nil end
        remove(value)
    elseif kind=="A" and mage then
        local t,water,food,name=value:match("^(%d+):(%d+):(%d+):(.+)$")
        if name and member(name) then put(name,tonumber(t),water,food,true) end
    end
    update()
end

-- A player without the addon orders with a word in the group chat: one word, one stack.
local function chat(msg,sender,whisper)
    if not active or not F.readable(msg) or not F.readable(sender) or type(msg)~="string" then return end
    local word=msg:match("^%s*(.-)%s*$")
    local kind=WORDS[word:lower()] or WORDS[word]
    if not kind then return end
    local name=F.guild.name(sender)
    if not name or not member(name) then return end
    if whisper and not accepting() then return end
    if name==F.name then return end
    local e=queue[name]
    if e and not e.chat then return end
    local water,food=e and e.water or 0,e and e.food or 0
    if water+food>=SLOTS then return end
    if kind=="water" then water=water+1 else food=food+1 end
    e=put(name,e and e.t or GetServerTime(),water,food,true)
    -- The other mages did not see the whisper.
    if whisper then send("A:"..e.t..":"..e.water..":"..e.food..":"..name) end
    update()
end
local function group(msg,sender) chat(msg,sender) end

local events={
    CHAT_MSG_ADDON=receive,
    CHAT_MSG_RAID=group,
    CHAT_MSG_RAID_LEADER=group,
    CHAT_MSG_PARTY=group,
    CHAT_MSG_PARTY_LEADER=group,
    CHAT_MSG_INSTANCE_CHAT=group,
    CHAT_MSG_INSTANCE_CHAT_LEADER=group,
    CHAT_MSG_WHISPER=function(msg,sender) chat(msg,sender,true) end,
    GROUP_ROSTER_UPDATE=function() C_Timer.After(0,check) end,
    GROUP_LEFT=function()
        saved().answer=nil
        C_Timer.After(0,check)
    end,
    PLAYER_ENTERING_WORLD=function() C_Timer.After(1,check) end,
    TRADE_SHOW=tradeShow,
    TRADE_PLAYER_ITEM_CHANGED=snapshot,
    TRADE_ACCEPT_UPDATE=snapshot,
    TRADE_CLOSED=tradeClosed,
    UI_INFO_MESSAGE=info,
    BAG_UPDATE_DELAYED=function() if window and window:IsShown() then update() end end,
    PLAYER_REGEN_DISABLED=function()
        -- The last moment the protected window may still be hidden.
        if window then window:Hide() end
        if popup then popup:Hide() end
        if askPopup then askPopup:Hide() end
        if helper then helper:Hide() end
    end,
    PLAYER_REGEN_ENABLED=function() update() end,
}

function W.init()
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    local frame=CreateFrame("Frame","RaidManagerForeverFoodEvents")
    for event in pairs(events) do pcall(frame.RegisterEvent,frame,event) end
    frame:SetScript("OnEvent",function(_,event,...) if F.me and events[event] then events[event](...) end end)
    C_Timer.After(1,check)
end
