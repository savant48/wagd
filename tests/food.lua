-- Water and food from a mage between clients in one group. Runs after the smoke.lua stubs.
local LYRA,ZED,ANNA,BJORN="Lyra Frostweave","Zed Arcane","Anna Reed","Bjorn Ashe"
local classes={[LYRA]="MAGE",[ZED]="MAGE",[ANNA]="PRIEST",[BJORN]="ROGUE"}
local levels={[ANNA]=40,[BJORN]=60}
local units={raid1=LYRA,raid2=ZED,raid3=ANNA,raid4=BJORN}
local unitOf={}
for unit,name in pairs(units) do names[unit],unitOf[name]=name,unit end

local clients,order,active={}, {}, nil
local function enter(c)
    active=c
    names.player=c.name
    names.NPC=c.partner
end
ERR_TRADE_COMPLETE="Trade complete."
function UnitClass(unit) local class=classes[names[unit] or ""] return class,class end
function UnitLevel(unit) return levels[names[unit] or ""] or 60 end
function IsInRaid() return active.raid and active.chan=="RAID" end
function IsInGroup(category) return category~=2 and active.raid end
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
function GetNumSubgroupMembers() return 0 end
function IsInInstance() return true end
function InCombatLockdown() return active.combat end
function CheckInteractDistance(unit) return active.near[names[unit]] and true or false end
function InitiateTrade(unit) active.asked[#active.asked+1]=names[unit] end
C_Spell={GetSpellName=function(id) return id==587 and "Conjure Food" or "Conjure Water" end}
C_Container={
    GetContainerNumSlots=function(bag) return bag==0 and 16 or 0 end,
    GetContainerItemInfo=function(_,slot)
        local s=active.bags[slot]
        return s and {itemID=s[1],stackCount=s[2]} or nil
    end,
    PickupContainerItem=function(_,slot) active.cursor=active.bags[slot] active.from=slot end,
}
function CursorHasItem() return active.cursor~=nil end
function ClearCursor() active.cursor=nil end
function ClickTradeButton(i)
    if active.refuse then return end
    active.slots[i],active.cursor=active.cursor,nil
    if active.slots[i] then active.bags[active.from]=nil end
end
function GetTradePlayerItemLink(i) local s=active.slots[i] return s and "item:"..s[1] or nil end
function GetTradePlayerItemInfo(i) local s=active.slots[i] return s and "Conjured" or nil end
methods.SetAttribute=function(self,k,v) assert(not (active and active.combat),"a secure button touched in combat") self[k]=v end

-- A timer runs as the client that started it.
local after=C_Timer.After
local globals={"RaidManagerForeverFoodAsk","RaidManagerForeverFoodOrder","RaidManagerForeverFoodQueue",
    "RaidManagerForeverFoodConjure","RaidManagerForeverFoodTrade","RaidManagerForeverFoodEvents",
    "RaidManagerForeverWaterAlert","RaidManagerForeverWaterQueueAlert"}
-- Every client creates frames under the same names: keep each one with its owner.
local function harvest(c)
    for _,name in ipairs(globals) do
        if _G[name] then c.ui[name:gsub("RaidManagerForever","")]=_G[name] _G[name]=nil end
    end
end
local function as(c,fn,...)
    local before=active
    enter(c)
    fn(...)
    harvest(c)
    if before then enter(before) end
end
C_Timer.After=function(seconds,fn)
    local c=active
    after(seconds,c and function() as(c,fn) end or fn)
end
local every={}
C_Timer.NewTicker=function(seconds,fn)
    local c=active
    local t={seconds=seconds,fn=c and function() as(c,fn) end or fn,last=GetTime()}
    function t:Cancel() self.off=true end
    every[#every+1]=t
    return t
end
local function fire(c,event,...)
    as(c,c.ui.FoodEvents.scripts.OnEvent,c.ui.FoodEvents,event,...)
end
C_ChatInfo.RegisterAddonMessagePrefix=function() return 0 end
C_ChatInfo.InChatMessagingLockdown=function() return false end
C_ChatInfo.SendAddonMessage=function(tag,text,channel)
    if tag~="RMFEat" then return 0 end
    assert(channel==active.chan and #text<=255,active.name.." "..channel.." "..active.chan.." "..tostring(active.raid).." "..text)
    local from=active
    for _,name in ipairs(order) do
        local c=clients[name]
        if c~=from and c.raid then fire(c,"CHAT_MSG_ADDON","RMFEat",text,channel,from.name.."-Forever") end
    end
    return 0
end
local function client(name)
    local c={name=name,ui={},raid=false,chan="RAID",near={},asked={},bags={},slots={},
        me={main="RDD",updatedAt=GetServerTime(),class=classes[name],equip={},wishlist={},tier="000000"},roster={}}
    RaidManagerForeverDB=RaidManagerForeverDB or {language="en",settings={}}
    for file in io.lines(addon.."/"..addon..".toc") do
        file=file:gsub("\r","")
        if file:match("%.lua$") then assert(loadfile(addon.."/"..file))(addon,c) end
    end
    c.language="en"
    c.guild.live,c.guild.settings=true,{}
    clients[name],order[#order+1]=c,name
    as(c,c.food.init)
    return c
end
local function join(c)
    c.raid=true
    for _,name in ipairs(order) do
        for _,other in ipairs({c,clients[name]}) do
            if other.raid then
                for unit,n in pairs(units) do
                    if clients[n] and clients[n].raid or n==BJORN then other.roster[n]={unit=unit,class=classes[n]} end
                end
            end
        end
    end
    fire(c,"GROUP_ROSTER_UPDATE")
end
local function wait(seconds)
    for _=1,(seconds or 1)*4 do
        advance(.25)
        for _,t in ipairs(every) do
            if not t.off and t.seconds>=.25 and GetTime()-t.last>=t.seconds then t.last=GetTime() t.fn() end
        end
    end
end
local function shown(c,key) return c.ui[key] and c.ui[key]:visible() or false end
local function press(c,frame) assert(frame and frame:visible(),"no button to press") as(c,frame.scripts.OnClick,frame,"LeftButton") end
local function inside(c,key,w)
    local p=w
    while p and p~=c.ui[key] do p=p.parent end
    return p~=nil
end
local function button(c,key,label)
    for _,w in ipairs(frames) do
        if inside(c,key,w) and w.scripts.OnClick and w.label and w.label.value==label and w:visible() then return w end
    end
end
local function hasText(c,key,text)
    for _,w in ipairs(frames) do
        if inside(c,key,w) and w.value==text and w:visible() then return true end
    end
    return false
end

local lyra,zed,anna=client(LYRA),client(ZED),client(ANNA)
wait(2)

-- A mage who joins is asked; nobody else is.
join(lyra) join(anna) wait(2)
assert(shown(lyra,"FoodAsk") and not shown(anna,"FoodAsk"))
press(lyra,button(lyra,"FoodAsk","Yes")) wait()
assert(shown(lyra,"FoodQueue") and hasText(lyra,"FoodQueue","Nobody is waiting."))
assert(shown(anna,"WaterAlert") and not shown(anna,"FoodOrder"),"an icon, not a popup")

-- One water by default, no food; a second stack and food are added by hand.
press(anna,anna.ui.WaterAlert) wait()
assert(hasText(anna,"FoodOrder","water ×1 · click a slot to remove"))
press(anna,button(anna,"FoodOrder","+ Food")) press(anna,button(anna,"FoodOrder","+ Water")) wait()
assert(hasText(anna,"FoodOrder","water ×2, food ×1 · click a slot to remove"))
press(anna,button(anna,"FoodOrder","Order (stacks: 3)")) wait()
assert(hasText(lyra,"FoodQueue","water ×2, food ×1 · far"))
assert(hasText(anna,"FoodOrder","You are #1 in line. Go to a mage."))
assert(not button(anna,"FoodOrder","Get your order") and not button(lyra,"FoodQueue","Give water: "..ANNA))

-- Within reach: a button on both sides, and only a click opens the trade.
anna.near[LYRA],lyra.near[ANNA]=true,true
wait(2)
assert(#anna.asked==0 and #lyra.asked==0)
assert(button(anna,"FoodOrder","Get your order") and button(lyra,"FoodQueue","Give water: "..ANNA))
-- A second mage sees who took the order and cannot give it too.
join(zed) wait(2) press(zed,button(zed,"FoodAsk","Yes")) wait()
zed.near[ANNA]=true wait(2)
press(lyra,button(lyra,"FoodQueue","Give water: "..ANNA)) wait()
assert(lyra.asked[1]==ANNA)
assert(hasText(zed,"FoodQueue","water ×2, food ×1 · served by "..LYRA))
assert(not button(zed,"FoodQueue","Give water: "..ANNA))

-- The trade: the best rank a level 40 can drink (35, not 55), full stacks first; food short.
lyra.bags={{8079,20},{8077,5},{8077,20},{8077,20},{3772,20},{1114,20}}
lyra.partner=ANNA
fire(lyra,"TRADE_SHOW") wait(3)
assert(lyra.slots[1][1]==8077 and lyra.slots[1][2]==20 and lyra.slots[2][1]==8077 and lyra.slots[2][2]==20)
assert(lyra.slots[3][1]==1114 and not lyra.slots[4])
assert(shown(lyra,"FoodTrade") and hasText(lyra,"FoodTrade","All in. Check it and press Trade."))
fire(lyra,"TRADE_PLAYER_ITEM_CHANGED")
-- A cancelled trade changes nothing.
fire(lyra,"TRADE_CLOSED") lyra.slots={} wait(3)
assert(hasText(zed,"FoodQueue","water ×2, food ×1 · near"))

-- The game refuses to take the items: the panel keeps a button for a click.
lyra.bags={{8077,20}}
lyra.refuse=true
fire(lyra,"TRADE_SHOW") wait(3)
assert(not lyra.cursor and not lyra.slots[1])
assert(button(lyra,"FoodTrade","Put in: water ×2, food ×1"))
lyra.refuse=false
press(lyra,button(lyra,"FoodTrade","Put in: water ×2, food ×1")) wait(2)
assert(lyra.slots[1][1]==8077)
-- Only one water was there: the rest stays ordered.
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1)
fire(lyra,"TRADE_CLOSED")
lyra.slots={} fire(lyra,"TRADE_PLAYER_ITEM_CHANGED",1)
fire(lyra,"UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE) wait(3)
assert(hasText(zed,"FoodQueue","water ×1, food ×1 · near"),"the other mage did not hear of the delivery")
assert(hasText(anna,"FoodOrder","Received: water ×1 · still waiting: water ×1, food ×1"))

-- Combat hides the windows.
lyra.combat=true fire(lyra,"PLAYER_REGEN_DISABLED") wait(2)
assert(not shown(lyra,"FoodQueue"))
lyra.combat=false fire(lyra,"PLAYER_REGEN_ENABLED") wait()
assert(shown(lyra,"FoodQueue"))

-- Cancel removes the order everywhere.
press(anna,button(anna,"FoodOrder","Cancel request")) wait()
assert(hasText(lyra,"FoodQueue","Nobody is waiting.") and hasText(zed,"FoodQueue","Nobody is waiting."))

-- A player without the addon: one word, one stack. A whisper reaches the other mage too.
fire(lyra,"CHAT_MSG_RAID","water",BJORN) fire(zed,"CHAT_MSG_RAID","water",BJORN)
fire(lyra,"CHAT_MSG_RAID","water pls",BJORN) wait()
assert(hasText(lyra,"FoodQueue","water ×1 · far"))
fire(lyra,"CHAT_MSG_WHISPER","булки",BJORN) wait()
assert(hasText(zed,"FoodQueue","water ×1, food ×1 · far"))
-- A mage stops: the queue closes for them; with no mage left the icon goes away.
press(lyra,button(lyra,"FoodQueue","Stop accepting")) wait()
press(zed,button(zed,"FoodQueue","Stop accepting")) wait(2)
assert(not shown(anna,"WaterAlert"))

-- A party of five talks on the party channel.
for _,c in ipairs({lyra,anna,zed}) do c.raid=false fire(c,"GROUP_LEFT") end wait(2)
for _,c in ipairs({lyra,anna}) do c.chan="PARTY" join(c) end wait(2)
press(lyra,button(lyra,"FoodAsk","Yes")) wait()
as(anna,anna.food.toggle) wait()
press(anna,button(anna,"FoodOrder","Order (stacks: 1)")) wait()
assert(hasText(lyra,"FoodQueue","water ×1 · far") or hasText(lyra,"FoodQueue","water ×1 · near"))
print("mage food: opt-in, six slots, range, claims, trade fill and fallback, partial delivery, chat words, combat, party OK")
