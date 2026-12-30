-- Water and food from a mage between clients in one group. Runs after the smoke.lua stubs.
local LYRA,ZED,ANNA,BJORN="Lyra Frostweave","Zed Arcane","Anna Reed","Bjorn Ashe"
local classes={[LYRA]="MAGE",[ZED]="MAGE",[ANNA]="PRIEST",[BJORN]="ROGUE"}
local levels={[ANNA]=40,[BJORN]=22}
local units={raid1=LYRA,raid2=ZED,raid3=ANNA,raid4=BJORN}
local unitOf={}
for unit,name in pairs(units) do names[unit],unitOf[name]=name,unit end

local clients,order,active={}, {}, nil
local function enter(c)
    active=c
    names.player=c.name
    names.NPC=not c.nameless and c.partner or nil
end
ERR_TRADE_COMPLETE="Trade complete."
function UnitClass(unit) local class=classes[names[unit] or ""] return class,class end
function UnitLevel(unit) return levels[names[unit] or ""] or 60 end
function IsInRaid() return active.ground or active.raid and active.chan=="RAID" end
function IsInGroup(category)
    if category==2 then return active.ground or false end
    return active.raid or active.ground
end
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
function GetNumSubgroupMembers() return 0 end
function IsInInstance() return true end
function InCombatLockdown() return active.combat end
function CheckInteractDistance(unit) return active.near[names[unit]] and true or false end
function InitiateTrade(unit) active.asked[#active.asked+1]=names[unit] end
IsSpellKnown=nil
IsPlayerSpell=nil
C_SpellBook=nil
C_Container={
    GetContainerNumSlots=function(bag) return bag==0 and 16 or 0 end,
    GetContainerItemInfo=function(_,slot)
        local s=active.bags[slot]
        return s and {itemID=s[1],stackCount=s[2],isLocked=s.locked} or nil
    end,
    PickupContainerItem=function(_,slot) active.cursor=active.bags[slot] active.from=slot end,
}
function CursorHasItem() return active.cursor~=nil end
function ClearCursor() active.cursor=nil end
function ClickTradeButton(i)
    if active.refuse then return end
    active.slots[i],active.cursor=active.cursor,nil
    -- As in the game, the stack stays in the bag, locked, until the trade completes.
    if active.slots[i] then active.slots[i].locked=true end
end
function GetTradePlayerItemLink(i) local s=active.slots[i] return s and "item:"..s[1] or nil end
function GetTradePlayerItemInfo(i) local s=active.slots[i] if s then return "Conjured",1,s[2] end end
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
assert(hasText(anna,"FoodOrder","Mineral Water ×1"))
press(anna,button(anna,"FoodOrder","+ Food")) press(anna,button(anna,"FoodOrder","+ Water")) wait()
assert(hasText(anna,"FoodOrder","Mineral Water ×2, Sourdough ×1"))
press(anna,button(anna,"FoodOrder","Order (stacks: 3)")) wait()
assert(hasText(lyra,"FoodQueue","Mineral Water ×2, Sourdough ×1 · far"))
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
assert(hasText(zed,"FoodQueue","Mineral Water ×2, Sourdough ×1 · served by "..LYRA))
assert(not button(zed,"FoodQueue","Give water: "..ANNA))

-- The trade: exactly the best rank a level 40 can use (35, not 55 or 25), full stacks first.
lyra.bags={{8079,20},{8077,5},{8077,20},{8077,20},{3772,20},{8075,20},{1114,20}}
lyra.partner=ANNA
fire(lyra,"TRADE_SHOW") wait(3)
assert(lyra.slots[1][1]==8077 and lyra.slots[1][2]==20 and lyra.slots[2][1]==8077 and lyra.slots[2][2]==20)
assert(lyra.slots[3][1]==8075 and not lyra.slots[4])
assert(shown(lyra,"FoodTrade") and hasText(lyra,"FoodTrade","All in. Check it and press Trade."))
fire(lyra,"TRADE_PLAYER_ITEM_CHANGED")
-- A cancelled trade changes nothing.
fire(lyra,"TRADE_CLOSED") lyra.slots={} wait(3)
assert(hasText(zed,"FoodQueue","Mineral Water ×2, Sourdough ×1 · near"))

-- The game refuses to take the items: the panel keeps a button for a click.
lyra.bags={{8077,20}}
lyra.refuse=true
fire(lyra,"TRADE_SHOW") wait(3)
assert(not lyra.cursor and not lyra.slots[1])
assert(button(lyra,"FoodTrade","Put in: Mineral Water ×2, Sourdough ×1"))
lyra.refuse=false
press(lyra,button(lyra,"FoodTrade","Put in: Mineral Water ×2, Sourdough ×1")) wait(2)
assert(lyra.slots[1][1]==8077)
-- Only one water was there: the rest stays ordered.
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1)
fire(lyra,"TRADE_CLOSED")
lyra.slots={} fire(lyra,"TRADE_PLAYER_ITEM_CHANGED",1)
fire(lyra,"UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE) wait(3)
assert(hasText(zed,"FoodQueue","Mineral Water ×1, Sourdough ×1 · near"),"the other mage did not hear of the delivery")
assert(hasText(anna,"FoodOrder","Received: water ×1 · still waiting: water ×1, food ×1"))
-- The debug log tells the whole story, the refused fill and the delivery included.
local story=lyra.DebugLog.report()
for _,part in ipairs({"WATER  order  "..ANNA.."  2w1f","WATER  taken  "..ANNA,"WATER  in trade  "..ANNA.."  1w0f",
    "WATER  trade not completed  "..ANNA.."  never accepted","WATER  delivered  "..ANNA.."  1w0f  order found","WATER  order  "..ANNA.."  1w1f"}) do
    assert(story:find(part,1,true),part.."\n"..story)
end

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
assert(hasText(lyra,"FoodQueue","Purified Water ×1 · far"))
fire(lyra,"CHAT_MSG_WHISPER","булки",BJORN) wait()
assert(hasText(zed,"FoodQueue","Purified Water ×1, Rye ×1 · far"))
-- Each water by its own name: what the queue needs, what is in the bags, and a button that
-- casts that very rank. Crystal Water is too high for level 22 and does not count.
lyra.bags={{8079,20},{8079,20},{2136,20}} fire(lyra,"CHAT_MSG_RAID","ВОДА",BJORN) wait(2)
assert(hasText(lyra,"FoodQueue",BJORN.." · 22 · chat"))
assert(hasText(lyra,"FoodQueue","Purified Water: 1 of 2") and hasText(lyra,"FoodQueue","Rye: 0 of 1"))
local casts={}
for _,w in ipairs(frames) do
    if inside(lyra,"FoodQueue",w) and w.type=="spell" and w:visible() then casts[w.spell]=true end
end
assert(casts[5506] and casts[990] and not casts[10140],"the button casts the rank that is needed")
-- The bags hold only what the player cannot use: the trade says so instead of staying empty.
lyra.bags={{8079,20}}
lyra.partner=BJORN fire(lyra,"TRADE_SHOW") wait(3)
assert(not lyra.slots[1] and hasText(lyra,"FoodTrade","Level 22 needs Purified Water ×2, Rye ×1: not in your bags."))
fire(lyra,"TRADE_CLOSED") wait(3)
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
assert(hasText(lyra,"FoodQueue","Mineral Water ×1 · far") or hasText(lyra,"FoodQueue","Mineral Water ×1 · near"))
press(anna,button(anna,"FoodOrder","Cancel request")) wait()

-- My own word in the chat is an ordinary order: it shows, grows and can be cancelled.
local function say(who,text) for _,c in ipairs({lyra,anna}) do fire(c,"CHAT_MSG_PARTY",text,who.name) end end
anna.near,lyra.near={}, {} wait(2)
say(anna,"Вода") wait()
assert(hasText(lyra,"FoodQueue","Mineral Water ×1 · far") and hasText(lyra,"FoodQueue",ANNA.." · 40"),"an ordinary order, not one of the chat")
as(anna,anna.food.toggle) wait()
assert(button(anna,"FoodOrder","Cancel request"),"my own word has no Cancel")
say(anna,"БУЛКИ") wait()
assert(hasText(lyra,"FoodQueue","Mineral Water ×1, Sourdough ×1 · far"))

-- Closed by hand, a window stays closed at the next approach; the icon stays.
press(anna,button(anna,"FoodOrder","X")) press(lyra,button(lyra,"FoodQueue","X")) wait()
for _=1,2 do
    anna.near[LYRA],lyra.near[ANNA]=true,true wait(2)
    assert(not shown(anna,"FoodOrder") and not shown(lyra,"FoodQueue"),"it came back at an approach")
    assert(shown(anna,"WaterAlert") and shown(lyra,"WaterQueueAlert"))
    anna.near,lyra.near={}, {} wait(2)
end
-- A new order opens it once more.
as(anna,anna.food.cancel) wait(2)
say(anna,"вода") wait()
anna.near[LYRA],lyra.near[ANNA]=true,true wait(2)
assert(shown(anna,"FoodOrder") and shown(lyra,"FoodQueue"),"a new order opens the windows")

-- One trade closed and another opened within a second: the first player is free again.
join(zed) zed.chan="PARTY" wait(2) press(zed,button(zed,"FoodAsk","Yes")) wait()
for _,c in ipairs({lyra,zed}) do fire(c,"CHAT_MSG_PARTY","water",BJORN) end wait()
lyra.near[BJORN],zed.near={},{[ANNA]=true,[BJORN]=true} lyra.near={[ANNA]=true,[BJORN]=true} wait(2)
lyra.bags={{8077,20},{2136,20}} lyra.partner=ANNA fire(lyra,"TRADE_SHOW") wait(2)
fire(lyra,"TRADE_PLAYER_ITEM_CHANGED") assert(lyra.slots[1][1]==8077)
fire(lyra,"TRADE_CLOSED") lyra.slots={} lyra.partner=BJORN fire(lyra,"TRADE_SHOW")
wait(3)
assert(lyra.slots[1] and lyra.slots[1][1]==2136)
assert(hasText(zed,"FoodQueue","Mineral Water ×1 · near"),"the first player stays taken for good")
fire(lyra,"TRADE_CLOSED") lyra.slots={} wait(3)
-- The game's "Trade complete." that comes after the next trade opened counts for the first.
lyra.bags={{8077,20},{2136,20}} lyra.partner=ANNA fire(lyra,"TRADE_SHOW") wait(2)
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1)
fire(lyra,"TRADE_CLOSED") lyra.slots={} lyra.partner=BJORN fire(lyra,"TRADE_SHOW")
fire(lyra,"UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE) wait(2)
assert(not hasText(zed,"FoodQueue",ANNA.." · 40") and hasText(zed,"FoodQueue",BJORN.." · 22 · chat"))
fire(lyra,"TRADE_CLOSED") lyra.slots={} wait(3)

-- My word before any mage takes orders waits for the first one.
press(lyra,button(lyra,"FoodQueue","Stop accepting")) press(zed,button(zed,"FoodQueue","Stop accepting")) wait(2)
fire(anna,"CHAT_MSG_PARTY","water",ANNA) wait()
as(lyra,lyra.food.toggle) wait() press(lyra,button(lyra,"FoodAsk","Yes")) wait()
assert(hasText(lyra,"FoodQueue","Mineral Water ×1 · near"))

-- On a battleground nothing of it works; back in the home group the mage is not asked again.
for _,c in ipairs({lyra,anna}) do c.ground=true fire(c,"GROUP_ROSTER_UPDATE") end wait(2)
for _,key in ipairs({"FoodQueue","FoodAsk","WaterQueueAlert"}) do assert(not shown(lyra,key),key) end
assert(not shown(anna,"FoodOrder") and not shown(anna,"WaterAlert") and anna.food.blocked())
fire(lyra,"CHAT_MSG_INSTANCE_CHAT","water",BJORN) wait()
assert(lyra.food.waiting()==0)
for _,c in ipairs({lyra,anna}) do c.ground=nil fire(c,"GROUP_LEFT",2) fire(c,"GROUP_ROSTER_UPDATE") end wait(2)
assert(not shown(lyra,"FoodAsk") and shown(lyra,"WaterQueueAlert") and shown(anna,"WaterAlert"))

-- A rogue has no use for water; a mage of level 3 has nothing to conjure and is not asked.
for _,c in ipairs({lyra,anna}) do c.raid=false fire(c,"GROUP_LEFT") end wait(2)
classes[ANNA]="ROGUE" levels[ZED]=3
zed.raid=false fire(zed,"GROUP_LEFT") wait(2)
for _,c in ipairs({lyra,anna,zed}) do join(c) end wait(2)
assert(shown(lyra,"FoodAsk") and not shown(zed,"FoodAsk"))
press(lyra,button(lyra,"FoodAsk","Yes")) wait()
as(anna,anna.food.toggle) wait()
assert(hasText(anna,"FoodOrder","Sourdough ×1"))
-- A mage of level 30 makes Spring Water at best, whoever asks.
levels[LYRA]=30 as(anna,anna.food.add,"water") wait()
press(anna,button(anna,"FoodOrder","Order (stacks: 2)")) wait()
assert(hasText(lyra,"FoodQueue","Spring Water ×1, Rye ×1 · near") and hasText(anna,"FoodOrder","Spring Water ×1, Rye ×1"))

-- How a trade can end ---------------------------------------------------------
local function home(chan)
    for _,c in ipairs({lyra,anna,zed}) do c.raid=false fire(c,"GROUP_LEFT") end wait(2)
    for _,c in ipairs({lyra,anna,zed}) do c.chan=chan or "RAID" c.near={} join(c) end wait(2)
end
classes[ANNA]="PRIEST" levels[ZED]=60 levels[LYRA]=60
home()
press(lyra,button(lyra,"FoodAsk","Yes")) press(zed,button(zed,"FoodAsk","Yes")) wait()
lyra.near[ANNA],zed.near[ANNA],anna.near[LYRA]=true,true,true
-- One water from Anna.
local function ordered()
    as(anna,anna.food.cancel) wait()
    if not shown(anna,"FoodOrder") then as(anna,anna.food.toggle) wait() end
    for i=6,2,-1 do as(anna,anna.food.take,i) end
    as(anna,anna.food.request) wait()
    assert(lyra.food.waiting()==1 and zed.food.waiting()==1,"no order")
end
local function open()
    ordered()
    lyra.slots,lyra.bags,lyra.partner={},{{8077,20}},ANNA
    as(lyra,lyra.food.give,ANNA) fire(lyra,"TRADE_SHOW") wait(2)
    assert(lyra.slots[1],"nothing was put in")
    fire(lyra,"TRADE_PLAYER_ITEM_CHANGED",1) fire(lyra,"TRADE_ACCEPT_UPDATE",1,0) fire(lyra,"TRADE_ACCEPT_UPDATE",1,1)
end
local function closed() fire(lyra,"TRADE_CLOSED") end
local function told() fire(lyra,"UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE) end
local function taken()
    lyra.slots={}
    for i,s in pairs(lyra.bags) do if s.locked then lyra.bags[i]=nil end end
end
local function back()
    lyra.slots={}
    for _,s in pairs(lyra.bags) do s.locked=nil end
end
local function bagged() fire(lyra,"BAG_UPDATE_DELAYED") end
local function left(n,why)
    wait(3) assert(lyra.food.waiting()==n and zed.food.waiting()==n,why)
    wait(35) assert(lyra.food.waiting()==n and zed.food.waiting()==n,why.." (after the repeat)")
end
open() closed() wait(3) taken() told() left(0,"the message came late")
open() taken() fire(lyra,"TRADE_PLAYER_ITEM_CHANGED",1) closed() told() left(0,"the slots were emptied before the window closed")
open() taken() fire(lyra,"TRADE_ACCEPT_UPDATE",0,0) told() closed() left(0,"the slots were emptied with the acceptance")
open() taken() fire(lyra,"TRADE_ACCEPT_UPDATE",1,1) told() closed() left(0,"the slots were empty at the last acceptance")
open() closed() wait(2) taken() bagged() left(0,"no message, but the stacks are gone")
open() closed() taken() left(0,"no message and no bag event")
-- The bags and the message both tell of the same trade: it counts once.
ordered() as(anna,anna.food.cancel) wait() as(anna,anna.food.add,"water") as(anna,anna.food.add,"water") as(anna,anna.food.request) wait()
lyra.slots,lyra.bags={},{{8077,20}} fire(lyra,"TRADE_SHOW") wait(2) fire(lyra,"TRADE_ACCEPT_UPDATE",1,1)
local before=0
for _,w in ipairs(frames) do if inside(zed,"FoodQueue",w) and w:visible() and type(w.value)=="string" then before=tonumber(w.value:match("^Mineral Water ×(%d) ")) or before end end
closed() taken() bagged() told() wait(2)
assert(before>1 and hasText(zed,"FoodQueue","Mineral Water ×"..(before-1).." · near"),"one trade was counted twice or not at all")
-- Cancelled: accepted by me, the stack is still mine; a sip from another stack is not a trade.
open() lyra.bags[2]={8077,20} closed() back() lyra.bags[2]={8077,19} bagged() left(1,"a cancelled trade was counted")
-- Accepted, then taken out by hand and accepted empty.
open() back() fire(lyra,"TRADE_ACCEPT_UPDATE",0,0) fire(lyra,"TRADE_PLAYER_ITEM_CHANGED",1)
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1) closed() told() left(1,"an empty trade was counted")
-- Cancelled, then the same stack goes to somebody else at once.
open() closed() back() lyra.partner=BJORN fire(lyra,"TRADE_SHOW") lyra.slots={lyra.bags[1]} lyra.bags[1].locked=true
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1) taken() fire(lyra,"TRADE_CLOSED") bagged() left(1,"another player's trade was counted")
-- The surname is still loading: the player I pressed Give for. Later it loads by itself.
lyra.nameless=true open() closed() taken() told() left(0,"the partner had no surname yet")
ordered() wait(12) lyra.slots,lyra.bags,lyra.partner={},{{8077,20}},ANNA fire(lyra,"TRADE_SHOW")
wait() lyra.nameless=nil wait(3) assert(lyra.slots[1],"the name that loaded late was not noticed")
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1) closed() taken() told() left(0,"the name loaded late")
-- The buyer's repeat crossed the delivery, and a buyer who never heard of it hears it again.
local sentR
local send=C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage=function(tag,text,channel)
    if active==anna and text:match("^R:") then sentR=text end
    return send(tag,text,channel)
end
open() closed() taken() told() wait()
for _,c in ipairs({lyra,zed}) do fire(c,"CHAT_MSG_ADDON","RMFEat",sentR,"RAID",ANNA.."-Forever") end
left(0,"a crossed repeat brought the order back")
open() anna.deaf=true
C_ChatInfo.SendAddonMessage=function(tag,text,channel)
    if anna.deaf and text:match("^D:") then return 0 end
    return send(tag,text,channel)
end
closed() taken() told() wait() anna.deaf=nil
assert(button(anna,"FoodOrder","Cancel request") or anna.food.blocked()==nil)
wait(45) as(anna,anna.food.toggle) wait()
assert(lyra.food.waiting()==0 and not button(anna,"FoodOrder","Cancel request"),"the buyer still waits")
C_ChatInfo.SendAddonMessage=send
-- Another mage holds the order: what I gave by hand counts all the same.
ordered() fire(lyra,"CHAT_MSG_ADDON","RMFEat","C:"..ANNA,"RAID",ZED.."-Forever")
lyra.slots,lyra.bags={{8077,20,locked=true}},{{8077,20,locked=true}} fire(lyra,"TRADE_SHOW") wait()
fire(lyra,"TRADE_ACCEPT_UPDATE",1,1) closed() taken() told() left(0,"given by hand")

-- When the mage is asked --------------------------------------------------------
local settings=lyra.guild.settings
local function asked(when,chan,guildie)
    settings.waterWhen=when
    for _,c in ipairs({lyra,zed,anna}) do c.guild.settings=settings end
    lyra.guild.members=guildie and {[LYRA]={},[ANNA]={}} or {[LYRA]={}}
    home(chan)
    return shown(lyra,"FoodAsk")
end
for _,v in ipairs({{nil,true,true,true,true},{"group",true,true,true,true},{"raid",false,false,true,true},
    {"guild",false,true,false,true},{"raidguild",false,false,false,true},{"never",false,false,false,false},
    {"from a newer version",true,true,true,true}}) do
    local when=v[1]
    for i,place in ipairs({{"PARTY",false},{"PARTY",true},{"RAID",false},{"RAID",true}}) do
        assert(asked(when,place[1],place[2])==v[i+1],tostring(when).." "..place[1].." "..tostring(place[2]))
    end
end
-- Never: nobody sees a mage; by hand it is asked, and Yes works as ever.
assert(not asked("never","RAID",true) and not shown(anna,"WaterAlert"))
as(lyra,lyra.food.toggle) wait() assert(shown(lyra,"FoodAsk"))
press(lyra,button(lyra,"FoodAsk","Yes")) wait() assert(shown(anna,"WaterAlert") and shown(lyra,"FoodQueue"))
wait(5) assert(shown(lyra,"FoodQueue"),"accepting goes on")
home() assert(not shown(lyra,"FoodAsk"),"a new group: not asked again")
-- A guildmate who comes later: the question comes with them, and goes with them.
assert(not asked("guild","RAID",false))
lyra.guild.members[ANNA]={} wait(2) assert(shown(lyra,"FoodAsk"))
lyra.guild.members[ANNA]=nil wait(2) assert(not shown(lyra,"FoodAsk"))
lyra.guild.members[ANNA]={} wait(2) press(lyra,button(lyra,"FoodAsk","Yes")) wait()
lyra.guild.members[ANNA]=nil wait(5) assert(shown(lyra,"FoodQueue") and shown(anna,"WaterAlert"),"accepting ended by itself")
settings.waterWhen=nil
print("mage food: opt-in, six slots, range, claims, trade fill and fallback, partial delivery, chat words, combat, party, ranks by level, own word, battleground, ends of a trade, when to ask OK")
