local _, F = ...
-- Water and food from a mage, in a party or a raid. Every client keeps the same queue from
-- the group's addon messages; a mage who opens a trade claims the order, so two mages never
-- serve the same one. The trade opens only on a click; the addon then puts the stacks in,
-- and both players accept it themselves. Unlike summons it works inside instances, but not
-- in a battleground or a matchmade group.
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
-- The names in English, for as long as the game has not loaded its own.
local NAMES={
    water={"Water","Fresh Water","Purified Water","Spring Water","Mineral Water","Sparkling Water","Crystal Water"},
    food={"Muffin","Bread","Rye","Pumpernickel","Sourdough","Sweet Roll","Cinnamon Roll"},
}
-- The spell of each rank and the mage's level it is learned at; the last one comes from a book.
local SPELLS={water={5504,5505,5506,6127,10138,10139,10140},food={587,597,990,6129,10144,10145,28612}}
local LEARN={water={4,10,20,30,40,50,60},food={6,12,22,32,42,52,60}}
local BOOK=7
local PICTURES={water="Interface\\Icons\\INV_Drink_07",food="Interface\\Icons\\INV_Misc_Food_11"}
local ICON=PICTURES.water
local SLOTS,ROWS,BAGS,KINDS_SHOWN=6,10,4,5
-- Seconds: repeat of my state, silence that ends a peer's entry, a chat entry, a claim whose
-- trade never opened, a claim without a repeat, a mage's answer from a group of long ago,
-- and the pause between two stacks put into the trade.
local BEAT,QUIET,CHAT_TTL,GRACE,CLAIM_QUIET,STALE,STEP=30,100,600,8,40,3600,.3
-- How long the outcome of a closed trade is waited for, and a repeat of a served order ignored.
local LATE,ECHO=6,10
local WORDS={["water"]="water",["вода"]="water",["food"]="food",["bread"]="food",["булки"]="food"}

local kindOf,rankOf={}, {}
for _,kind in ipairs(KINDS) do
    for rank,id in ipairs(ITEMS[kind]) do kindOf[id],rankOf[id]=kind,rank end
end

-- queue[name]={t=,water=,food=,chat=,seen=}; claims[name]={by=,seen=,trading=,expires=}
local queue,claims,mages,outbox={}, {}, {}, {}
local active,beatAt=false,-100
-- What my own request window holds before it is sent.
local draft
local popupOpen,windowOpen,wasNear,nearSeen,got=false,false,false,{},nil
-- Closed by hand: my order's window, and the orders the mage's queue was closed with. They
-- come up by themselves again only for a new order.
local popupClosed,closedWith=false,{}
-- My own words in the chat before any mage took orders: {t=, water=, food=}
local said
-- away: in a battleground, while my own group waits outside.
local away=false
-- The open trade and the one that just closed: {partner=, given=, accepted=, busy=, other=}
local trade,closing
-- showing: the trade window is open; called={name=, at=}: whom I opened a trade with.
local showing,called
local served={}
-- The question was opened by hand, whatever the settings say.
local wanted=false
local askPopup,popup,window,helper,ticker
local scheduled,session=false,0
local update

local function now() return GetTime() end
local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end
local function matchmade()
    return F.instanceGroup() or F.battleground()
end
local function grouped() return (IsInRaid() or IsInGroup()) and not matchmade() end
local function channel() return IsInRaid() and "RAID" or "PARTY" end
local function myClass() return (select(2,UnitClass("player"))) end
local function myLevel()
    local n=UnitLevel and UnitLevel("player")
    return n and F.readable(n) and n>0 and n or 60
end
-- A mage who can already conjure something.
local function isMage() return myClass()=="MAGE" and myLevel()>=LEARN.water[1] end
-- Warriors and rogues have no mana to drink for.
local function usual()
    local class=myClass()
    return {(class=="WARRIOR" or class=="ROGUE") and "food" or "water"}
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
-- Whether this mage is still to be asked.
local function asking() return active and isMage() and saved().answer==nil and (wanted or F.asks.now("water")) end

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
        if code and code~=0 and code~=true then F.logNet("WATER","send refused",code) return end
        F.logNet("WATER","out "..outbox[1]:sub(1,1),"group",#outbox[1])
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
    if water+food==0 then
        if queue[name] then F.log("WATER","order done",name) end
        queue[name],claims[name]=nil,nil
        return
    end
    local e=queue[name]
    if not e or e.water~=water or e.food~=food then F.log("WATER","order",name,water.."w"..food.."f",chat and "by chat" or nil) end
    if not e then e={t=t,chat=chat} queue[name]=e end
    e.t,e.water,e.food=math.min(e.t,t),water,food
    if not chat then e.chat,e.seen=false,now() end
    return e
end
local function remove(name)
    if queue[name] then F.log("WATER","order removed",name) end
    queue[name],claims[name]=nil,nil
end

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
    if c and c.by~=F.name and c.by<F.name then F.log("WATER","taken by another mage",name,c.by) return false end
    if not c or c.by~=F.name then
        F.log("WATER","taken",name)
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
local function level(name)
    if name==F.name then return myLevel() end
    local m=member(name)
    local n=m and UnitLevel and UnitLevel(m.unit)
    return n and F.readable(n) and n>0 and n or 60
end
-- Ranks -------------------------------------------------------------------------
local function top(levels,lvl)
    local best=0
    for rank,need in ipairs(levels) do if need<=lvl then best=rank end end
    return best
end
local function knows(spell)
    for _,fn in pairs({C_SpellBook and C_SpellBook.IsSpellKnown,IsSpellKnown,IsPlayerSpell}) do
        local ok,yes=pcall(fn,spell)
        if ok and F.readable(yes) and yes then return true end
    end
    return false
end
-- The best rank I can conjure, 0 for none: from the spell book, else by level. The last rank
-- is learned from a book, so level alone does not tell; a stack in the bags does.
local function myRank(kind)
    for rank=BOOK,1,-1 do if knows(SPELLS[kind][rank]) then return rank end end
    local rank=top(LEARN[kind],myLevel())
    if rank<BOOK then return rank end
    for _,s in ipairs(stacks()) do if s.kind==kind and rankOf[s.id]==BOOK then return BOOK end end
    return BOOK-1
end
-- What a player is to get: the best they can use, but no better than the mage makes. Seen by
-- the one who orders, the mage is another player and only their level is known.
local function rankFor(kind,name)
    local best=0
    if myClass()=="MAGE" and name~=F.name then best=myRank(kind)
    else
        local c=claims[F.name]
        for _,mage in ipairs(c and {c.by} or others()) do best=math.max(best,top(LEARN[kind],level(mage))) end
    end
    return math.max(1,math.min(top(LEVELS,level(name)),best))
end
local function title(kind,rank)
    local name=C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(ITEMS[kind][rank])
    name=F.readable(name) and type(name)=="string" and name~="" and name or NAMES[kind][rank]
    -- "Conjured Purified Water" is too long for a row, and all of them are conjured.
    return (name:gsub("^Conjured (.+ .+)$","%1"):gsub("^Conjured ",""))
end
local function picture(kind,rank)
    local icon=C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(ITEMS[kind][rank])
    return F.readable(icon) and icon or PICTURES[kind]
end
-- An order by the names of what this player gets.
local function named(name,water,food)
    local parts={}
    if water>0 then parts[#parts+1]=title("water",rankFor("water",name)).." ×"..water end
    if food>0 then parts[#parts+1]=title("food",rankFor("food",name)).." ×"..food end
    return table.concat(parts,", ")
end
-- The stacks of exactly this rank, full ones first.
local function choose(kind,n,rank)
    local list={}
    for _,s in ipairs(stacks()) do
        if s.kind==kind and rankOf[s.id]==rank then list[#list+1]=s end
    end
    table.sort(list,function(a,b)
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
local function order(t,water,food)
    if not put(F.name,t,water,food) then return end
    said=nil
    send("R:"..t..":"..queue[F.name].water..":"..queue[F.name].food)
end
function W.request()
    if not active or #others()==0 then F.say("No mage is taking water orders.") return end
    local water,food=drafted()
    if water+food==0 or queue[F.name] then return end
    got,wasNear,popupClosed=nil,false,false
    order(GetServerTime(),water,food)
    update()
end
-- My own word in the chat, one stack of the kind, is an order like any other. Said before
-- any mage took orders, it waits for the first one.
local function ownWord(kind)
    if accepting() then return end
    local e=queue[F.name] or said
    local water,food=e and e.water or 0,e and e.food or 0
    if water+food>=SLOTS then return end
    if kind=="water" then water=water+1 else food=food+1 end
    local t=e and e.t or GetServerTime()
    if not queue[F.name] then
        got,wasNear,popupClosed=nil,false,false
        if #others()==0 then said={t=t,water=water,food=food} return end
    end
    order(t,water,food)
end
function W.cancel()
    popupOpen,got,said=false,nil,nil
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
    if not m or not InitiateTrade or inCombat() then F.log("WATER","trade not asked",name,m and "combat" or "not in group") return false end
    F.log("WATER","trade asked",name)
    called={name=name,at=now()}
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
    v.answer,v.at,wanted=yes and true or false,GetServerTime(),false
    F.log("WATER","serving",yes and "yes" or "no")
    if yes then
        send("W:1")
        send("?")
        windowOpen,beatAt,closedWith=true,now(),{}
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
    if not accepting() or not queue[name] or not near(name) then
        F.log("WATER","give refused",name,not accepting() and "not serving" or not queue[name] and "no order" or "too far or combat")
        return
    end
    if not claim(name) then return end
    openTrade(name)
    update()
end
-- How many wait for me.
function W.waiting() return accepting() and #ordered() or 0 end

local function inactive()
    return matchmade() and "Water orders do not work in battlegrounds and matchmade groups." or "You are not in a group."
end
-- Why W.toggle would only print a message, or nil.
function W.blocked()
    if not active then return inactive() end
    if not isMage() and not queue[F.name] and #others()==0 then return "No mage is taking water orders." end
end
local function closeWindow()
    windowOpen,closedWith=false,{}
    for name,e in pairs(queue) do closedWith[name]=e.t end
end
local function closePopup() popupOpen,popupClosed=false,true end
function W.toggle()
    if not active then F.say(inactive()) return end
    if isMage() and saved().answer==true then
        if windowOpen then closeWindow() else windowOpen=true end
    elseif isMage() then saved().answer,wanted=nil,true
    elseif #others()==0 and not queue[F.name] then F.say("No mage is taking water orders.")
    elseif popupOpen then closePopup() else popupOpen=true end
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
    if not e or trade.busy or trade.other or inCombat() or not ClickTradeButton then return end
    local have,list=offered(),{}
    for _,kind in ipairs(KINDS) do
        for _,s in ipairs(choose(kind,e[kind]-have[kind],rankFor(kind,trade.partner))) do list[#list+1]=s end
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

-- What lies in the trade when I accept it, and how much of it my bags hold: a completed trade
-- takes it out of them, a cancelled one does not.
local function held(id)
    local n,api=0,C_Container
    for bag=0,BAGS do
        for slot=1,api.GetContainerNumSlots(bag) or 0 do
            local info=api.GetContainerItemInfo(bag,slot)
            if info and info.itemID==id then n=n+(info.stackCount or 1) end
        end
    end
    return n
end
local function pledge()
    local given=offered()
    given.items={}
    for i=1,SLOTS do
        local link=GetTradePlayerItemLink and GetTradePlayerItemLink(i)
        local id=link and F.readable(link) and tonumber(link:match("item:(%d+)"))
        if id and kindOf[id] then
            local _,_,n=GetTradePlayerItemInfo(i)
            local v=given.items[id] or {n=0,had=held(id)}
            given.items[id]=v
            -- An unknown amount cannot be told from a few sips.
            v.n=v.n+(F.readable(n) and tonumber(n) or math.huge)
        end
    end
    return given
end
local function gone(given)
    if not given or not next(given.items) then return false end
    for id,v in pairs(given.items) do if v.had-held(id)<v.n then return false end end
    return true
end

-- An order that was served, as it was before: the buyer's repeat of it may still be on its way,
-- or the buyer never heard of the delivery.
local function serve(name,water,food,mine)
    local e=queue[name]
    if not e then return end
    water,food=math.min(water,e.water),math.min(food,e.food)
    served[name]={t=e.t,water=e.water,food=e.food,gave={water,food},at=now(),mine=mine,
        all=water==e.water and food==e.food}
    put(name,e.t,e.water-water,e.food-food,e.chat)
    return water,food
end
local function stale(name,t,water,food)
    local s=served[name]
    if not s or s.t~=t or s.water~=water or s.food~=food then return false end
    local fresh=now()-s.at<=ECHO
    if fresh or s.all then F.log("WATER","order already served",name) end
    if not s.all then return fresh end
    if s.mine and not fresh then send("D:"..s.gave[1]..":"..s.gave[2]..":"..name) end
    return true
end
local function deliver(done,how)
    local given=done.given
    done.logged=true
    if not given or given.water+given.food==0 then F.log("WATER","nothing given",done.partner,how) return end
    F.log("WATER","delivered",done.partner,given.water.."w"..given.food.."f",queue[done.partner] and "order found" or "no order",how)
    local water,food=serve(done.partner,given.water,given.food,true)
    if water then send("D:"..water..":"..food..":"..done.partner) end
end

-- The player of a closed trade is free for every mage, unless the same one trades again.
local function free(last)
    if not (trade and trade.partner==last.partner) then release(last.partner) end
end
-- The items left the bags: the trade went through, whatever the game says about it.
local function settle()
    local last=closing
    if not last or last.counted or not gone(last.given) then return end
    closing=nil
    deliver(last,"left the bags")
    free(last)
    update()
end
local function tradeClosed()
    showing=nil
    if not trade then return end
    local last=trade
    trade,closing=nil,last
    settle()
    C_Timer.After(1,function()
        settle()
        if closing==last then free(last) update() end
    end)
    -- "Trade complete." and the bags may come late.
    C_Timer.After(LATE,function()
        settle()
        if closing==last then closing=nil end
        if not last.logged then
            F.log("WATER","trade not completed",last.partner,last.given and "no Trade complete, items still here" or "never accepted")
        end
    end)
    update()
end
-- The surname of the partner may still be loading when the trade opens.
local function partnerName()
    local name=F.unitName("NPC")
    if name then return name end
    if UnitIsUnit then
        for other,m in pairs(F.roster) do
            local ok,same=pcall(UnitIsUnit,"NPC",m.unit)
            if ok and F.readable(same) and same and other~=F.name then return other end
        end
    end
    return called and now()-called.at<=GRACE and called.name or nil
end
local function begin()
    if trade or not showing or not accepting() then return end
    local partner=partnerName()
    if not partner or not member(partner) or not queue[partner] then
        local why=not partner and "no name" or not member(partner) and "not in group" or "no order"
        if showing.why~=why then
            showing.why=why
            F.log("WATER","trade ignored",partner,why)
        end
        return
    end
    local mine=claim(partner,true)
    trade={partner=partner,other=not mine}
    -- Another mage has the order: nothing is put in, but what I give by hand still counts.
    if not mine then F.log("WATER","fill refused",partner,"served by",claims[partner].by) F.say(string.format(T("%s is already serving %s."),claims[partner].by,partner)) end
    local opened=trade
    C_Timer.After(.4,function() if trade==opened then fill() end end)
    update()
end
local function tradeShow()
    tradeClosed()
    -- From here on the bags may shrink for the new trade.
    if closing then
        settle()
        if closing then closing.counted=true end
    end
    local mine={}
    showing=mine
    begin()
    for _,delay in ipairs({.5,1.5}) do
        C_Timer.After(delay,function() if showing==mine then begin() end end)
    end
end
local function accept(mine)
    begin()
    if trade then
        local yes=not F.readable(mine) or mine==1
        -- Both accepted: the game may empty the slots before it closes the trade. Taking a stack
        -- out by hand withdraws my acceptance first.
        if yes then
            local given=pledge()
            if not trade.accepted or given.water+given.food>0 then
                local was=trade.given
                if not was or was.water~=given.water or was.food~=given.food then
                    F.log("WATER","in trade",trade.partner,given.water.."w"..given.food.."f","I accepted")
                end
                trade.given=given
            end
        elseif trade.accepted then F.log("WATER","accept withdrawn",trade.partner) end
        trade.accepted=yes
    end
    update()
end
local function info(_,message)
    if not F.readable(message) or message~=ERR_TRADE_COMPLETE then return end
    -- A trade completes only after I accepted it; else the message is about the one before.
    local done=trade and trade.given and trade or closing
    if not done then
        if accepting() then F.log("WATER","trade complete ignored","-","no water trade open") end
        return
    end
    deliver(done,"Trade complete")
    if done==closing then closing=nil else trade=nil end
    free(done)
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
    -- The main window is a DIALOG too: these lie over it.
    f:SetFrameLevel(U.over)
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
    f.close=U.button(f.top,272,6,20,20,"X",function() closePopup() update() end)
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
    f.hint=line(f.top,10,107,280,M.fontXs,F.hub.muted)
    f.water=U.button(f.top,10,128,136,M.btnH,"",function() W.add("water") end)
    f.food=U.button(f.top,154,128,136,M.btnH,"",function() W.add("food") end)
    f.go=U.button(f.top,10,156,280,M.btnLgH,"",function() W.request() end)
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
        if kind then b.picture:SetTexture(picture(kind,rankFor(kind,F.name))) end
    end
    for _,b in ipairs({f.water,f.food,f.go,f.hint}) do b:SetShown(not mine) end
    f.collect:SetShown(mine~=nil and myMage()~=nil)
    f.cancel:SetShown(mine~=nil)
    if mine then
        f.text:SetText(got and T("Received: %s"):format(got).." · "..T("still waiting: %s"):format(words(mine.water,mine.food))
            or named(F.name,mine.water,mine.food))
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
        f.note:SetText(#draft==0 and T("Add water or food.") or named(F.name,water,food))
        f.hint:SetText(#draft>0 and T("click a slot to remove") or "")
        f.water.label:SetText(T("+ Water"))
        f.food.label:SetText(T("+ Food"))
        f.water:SetEnabled(#draft<SLOTS)
        f.food:SetEnabled(#draft<SLOTS)
        f.go.label:SetText(string.format(T("Order (stacks: %d)"),#draft))
        f.go:SetEnabled(#draft>0)
        resize(f,156+M.btnLgH+8)
    end
    f:Show()
end

local function secure(name,parent,x,y,w,h)
    local b=CreateFrame("Button",name,parent,"SecureActionButtonTemplate")
    b:SetSize(w,h)
    b:SetPoint("TOPLEFT",x,-y)
    b:RegisterForClicks("AnyUp","AnyDown")
    -- By number: the name alone casts the highest rank.
    b:SetAttribute("type","spell")
    U.style(b,"plain")
    b.label=U.text(b,4,0,w-8,h,"",nil,"CENTER")
    return b
end

local WIDE=380
local function buildWindow()
    local f=dialog("RaidManagerForeverFoodQueue",WIDE,120,"Water queue")
    f.close=U.button(f.top,WIDE-28,6,20,20,"X",function()
        if inCombat() then return end
        closeWindow()
        update()
    end)
    f.kinds={}
    for i=1,KINDS_SHOWN do
        local row=U.panel(f.top,10,30+(i-1)*26,WIDE-20,24)
        row.picture=row:CreateTexture(nil,"ARTWORK")
        row.picture:SetPoint("LEFT",2,0)
        row.picture:SetSize(20,20)
        F.ThemeManager.mask(row,row.picture)
        row.text=line(row,28,3,200,M.fontSm,F.hub.white)
        row.conjure=secure("RaidManagerForeverFoodConjure"..i,row,WIDE-140,1,120,22)
        f.kinds[i]=row
    end
    f.next=U.button(f.top,10,0,WIDE-20,M.btnLgH,"",function() if f.next.player then W.give(f.next.player) end end)
    U.style(f.next,"primary")
    f.empty=line(f.top,10,0,WIDE-20,M.fontSm,F.hub.muted)
    f.rows={}
    for i=1,ROWS do
        local row=U.panel(f.top,10,0,WIDE-20,34)
        U.style(row,"panel")
        row.name=line(row,6,1,WIDE-120,M.fontSm,F.hub.white)
        row.note=line(row,6,16,WIDE-120,M.fontXs,F.hub.muted)
        row.go=U.button(row,WIDE-112,6,68,M.btnSmH,"",function() if row.player then W.give(row.player) end end)
        U.style(row.go,"primary")
        row.drop=U.button(row,WIDE-41,6,18,M.btnSmH,"X",function() if row.player then W.drop(row.player) end end)
        f.rows[i]=row
    end
    f.more=line(f.top,10,0,180,M.fontXs,F.hub.muted)
    f.stop=U.button(f.top,WIDE-130,0,120,M.btnSmH,"",function() if not inCombat() then W.answer(false) end end)
    return f
end

-- What the whole queue comes to, each water and food apart: {kind=, rank=, need=, have=}.
-- With nobody waiting, the best the mage makes.
local function demand(list)
    local found,out={}, {}
    local function want(kind,rank,n)
        local key=kind..rank
        if not found[key] then
            found[key]={kind=kind,rank=rank,need=0,have=0}
            out[#out+1]=found[key]
        end
        found[key].need=found[key].need+n
    end
    for _,name in ipairs(list) do
        for _,kind in ipairs(KINDS) do
            if queue[name][kind]>0 then want(kind,rankFor(kind,name),queue[name][kind]) end
        end
    end
    if #out==0 then
        for _,kind in ipairs(KINDS) do
            local rank=myRank(kind)
            if rank>0 then want(kind,rank,0) end
        end
    end
    for _,s in ipairs(stacks()) do
        local v=found[s.kind..rankOf[s.id]]
        if v then v.have=v.have+1 end
    end
    -- Where they do not all fit, what is short comes first.
    local many=#out>KINDS_SHOWN
    table.sort(out,function(a,b)
        local x,y=a.have<a.need,b.have<b.need
        if many and x~=y then return x end
        if a.kind~=b.kind then return a.kind=="water" end
        return a.rank>b.rank
    end)
    return out
end

local function paintWindow()
    -- The secure buttons make the window protected: the game forbids touching it in combat.
    if inCombat() then return end
    if not windowOpen or not accepting() then
        if window then window:Hide() end
        return
    end
    window=window or buildWindow()
    local f=window
    stand(f)
    f.title:SetText(T(f.heading))
    local list=ordered()
    local first
    for _,name in ipairs(list) do
        local c=claims[name]
        if not first and (not c or c.by==F.name) and near(name) then first=name end
    end
    local kinds=demand(list)
    for i,row in ipairs(f.kinds) do
        local v=kinds[i]
        row:SetShown(v~=nil)
        if v then
            local short=v.have<v.need
            row.picture:SetTexture(picture(v.kind,v.rank))
            row.text:SetText(title(v.kind,v.rank)..": "..(v.need>0 and string.format(T("%d of %d"),v.have,v.need) or v.have))
            U.tint(row.text,short and "warnText" or F.hub.white)
            local can=v.rank<=myRank(v.kind)
            row.conjure:SetShown(can)
            row.conjure:SetAttribute("spell",can and SPELLS[v.kind][v.rank] or nil)
            row.conjure.label:SetText(T("Conjure"))
        end
    end
    local y=30+math.min(#kinds,KINDS_SHOWN)*26+4
    f.next.player=first
    f.next:SetShown(first~=nil)
    f.next:ClearAllPoints()
    f.next:SetPoint("TOPLEFT",10,-y)
    f.next.label:SetText(first and string.format(T("Give water: %s"),first) or "")
    if first then y=y+M.btnLgH+4 end
    f.empty:SetShown(#list==0)
    f.empty:ClearAllPoints()
    f.empty:SetPoint("TOPLEFT",10,-y)
    f.empty:SetText(T("Nobody is waiting."))
    if #list==0 then y=y+22 end
    for i,row in ipairs(f.rows) do
        local name=list[i]
        row.player=name
        row:SetShown(name~=nil)
        if name then
            local e,c=queue[name],claims[name]
            local close=near(name)
            local taken=c and c.by~=F.name and c.by
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",10,-(y+(i-1)*36))
            row.name:SetText(name.." · "..level(name)..(e.chat and " · chat" or ""))
            row.note:SetText(named(name,e.water,e.food).." · "..(taken and string.format(T("served by %s"),taken)
                or T(close and "near" or "far")))
            row.go:SetShown(close and not taken)
            row.go.label:SetText(T("Give"))
        end
    end
    local bottom=y+math.min(#list,ROWS)*36+2
    f.more:SetText(#list>ROWS and string.format(T("+%d more"),#list-ROWS) or "")
    f.more:ClearAllPoints()
    f.more:SetPoint("TOPLEFT",10,-(bottom+2))
    f.stop:ClearAllPoints()
    f.stop:SetPoint("TOPLEFT",WIDE-130,-bottom)
    f.stop.label:SetText(T("Stop accepting"))
    resize(f,bottom+M.btnSmH+8)
    f:Show()
end

-- Under the game's trade window: what was asked and what is already in.
local function paintHelper()
    local e=trade and not trade.other and queue[trade.partner]
    if not e or inCombat() then
        if helper then helper:Hide() end
        return
    end
    if not helper then
        local f=dialog("RaidManagerForeverFoodTrade",360,100,"Water order")
        f.asked=line(f.top,10,28,340,M.fontMd,F.hub.white)
        f.done=line(f.top,10,48,340,M.fontSm,F.hub.muted)
        f.put=U.button(f.top,10,70,340,M.btnH,"",function() fill() end)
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
    local who=trade.partner
    f.asked:SetText(named(who,e.water,e.food))
    local water,food=math.max(0,e.water-have.water),math.max(0,e.food-have.food)
    local complete=water+food==0
    -- What can still go in, and what the bags do not have.
    local ready=#choose("water",water,rankFor("water",who))+#choose("food",food,rankFor("food",who))
    f.done:SetText(complete and T("All in. Check it and press Trade.")
        or ready==0 and not trade.busy and string.format(T("Level %d needs %s: not in your bags."),level(who),named(who,water,food))
        or words(have.water,have.food)~="" and string.format(T("In the trade: %s"),words(have.water,have.food))
        or T("Nothing in the trade yet."))
    local offer=not complete and not trade.busy and ready>0
    f.put:SetShown(offer)
    f.put.label:SetText(string.format(T("Put in: %s"),named(who,water,food)))
    resize(f,offer and 100 or 74)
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
        open=function() popupOpen,popupClosed=true,false update() end})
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
    paintAsk(asking() and not inCombat())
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
    popupOpen,wasNear,nearSeen,got,trade,closing=false,false,{},nil,nil,nil
    popupClosed,closedWith,said=false,{},nil
    showing,called,served,wanted=nil,nil,{},false
    draft=usual()
end

-- A window comes up by itself when somebody gets within reach: mine for the order, the
-- mage's queue for a new player. Closed by hand, it stays closed until there is a new order.
local function approach()
    -- A fight is not a new approach.
    if inCombat() then return end
    if queue[F.name] then
        local close=myMage()~=nil
        if close and not wasNear and not popupClosed then popupOpen=true end
        wasNear=close
    else wasNear=false end
    if not accepting() then nearSeen={} return end
    for name in pairs(queue) do
        if name~=F.name then
            local close=near(name)
            if close and not nearSeen[name] and closedWith[name]~=queue[name].t then windowOpen=true end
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
        draft=usual()
        send("?")
        -- Back from a battleground the queue does not come up again by itself.
        if accepting() then send("W:1") windowOpen,beatAt=not away,now() end
        away=false
        ticker=ticker or C_Timer.NewTicker(1,tick)
    else
        active,outbox=false,{}
        away=matchmade()
        reset()
        if ticker then ticker:Cancel() ticker=nil end
    end
    update()
end

local CHANNELS={RAID=true,PARTY=true}
local function receive(prefix,msg,kindOfChat,sender)
    if not active or not F.readable(prefix) or prefix~=PREFIX or not F.readable(kindOfChat) or not CHANNELS[kindOfChat] then return end
    if not F.readable(msg) or not F.readable(sender) or type(msg)~="string" then return end
    sender=F.guild.name(sender)
    if not sender or sender==F.name or not member(sender) then return end
    local mage=member(sender).class=="MAGE"
    local kind,value=msg:match("^([%u?]):?(.*)$")
    F.logNet("WATER","in "..tostring(kind),sender,#msg)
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
        if value=="1" then
            mages[sender]=now()
            if said and not queue[F.name] and GetServerTime()-said.t<=CHAT_TTL then order(GetServerTime(),said.water,said.food) end
            said=nil
        else
            mages[sender]=nil
            for name,c in pairs(claims) do if c.by==sender then claims[name]=nil end end
        end
    elseif kind=="R" then
        local t,water,food=value:match("^(%d+):(%d+):(%d+)")
        t=tonumber(t)
        if t and t<=GetServerTime()+300 and t>GetServerTime()-86400
            and not stale(sender,t,count(water),count(food)) then put(sender,t,water,food) end
    elseif kind=="X" then
        remove(sender)
    elseif kind=="C" and mage and member(value) then
        local c=claims[value]
        if not c or c.by==sender or sender<c.by then claims[value]={by=sender,seen=now()} end
    elseif kind=="U" and mage then
        if claims[value] and claims[value].by==sender then claims[value]=nil end
    elseif kind=="D" and mage then
        local water,food,name=value:match("^(%d+):(%d+):(.+)$")
        if name and queue[name] then
            water,food=serve(name,count(water),count(food))
            if name==F.name then
                got=words(water,food)
                if not queue[F.name] then
                    F.say(string.format(T("Received: %s"),got))
                    popupOpen,got,draft=false,nil,usual()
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

-- string.lower knows only Latin letters: capital Cyrillic ones are lowered by their bytes.
local function lower(text)
    return (text:gsub("[A-Z]",function(c) return string.char(c:byte()+32) end)
        :gsub("\208([\128-\175])",function(c)
            local n=c:byte()
            if n<144 then return "\209"..string.char(n+16) end
            return n<160 and "\208"..string.char(n+32) or "\209"..string.char(n-32)
        end))
end
-- A player without the addon orders with a word in the group chat: one word, one stack.
local function chat(msg,sender,whisper)
    if not active or not F.readable(msg) or not F.readable(sender) or type(msg)~="string" then return end
    local kind=WORDS[lower(msg:match("^ *(.-) *$"))]
    if not kind then return end
    local name=F.guild.name(sender)
    if not name or not member(name) then return end
    if whisper and not accepting() then return end
    if name==F.name then
        ownWord(kind)
        update()
        return
    end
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
    CHAT_MSG_WHISPER=function(msg,sender) chat(msg,sender,true) end,
    GROUP_ROSTER_UPDATE=function() C_Timer.After(0,check) end,
    GROUP_LEFT=function(category)
        -- Leaving a battleground is not leaving my own group.
        if category==LE_PARTY_CATEGORY_INSTANCE and category~=nil then return C_Timer.After(0,check) end
        saved().answer=nil
        C_Timer.After(0,check)
    end,
    PLAYER_ENTERING_WORLD=function() C_Timer.After(1,check) end,
    TRADE_SHOW=tradeShow,
    TRADE_PLAYER_ITEM_CHANGED=function() update() end,
    TRADE_ACCEPT_UPDATE=accept,
    TRADE_CLOSED=tradeClosed,
    UI_INFO_MESSAGE=info,
    BAG_UPDATE_DELAYED=function()
        settle()
        if window and window:IsShown() then update() end
    end,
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
