-- Warlock summons between clients in one raid. Runs after the smoke.lua stubs.
local MORT,ZED,LYRA,ANNA,BJORN="Mort Ashveil","Zed Hollow","Lyra Dawnwhisper","Anna Stormvale","Bjorn Ironfist"
local classes={[MORT]="WARLOCK",[ZED]="WARLOCK",[LYRA]="PRIEST",[ANNA]="MAGE",[BJORN]="ROGUE"}
local units={raid1=MORT,raid2=ZED,raid3=LYRA,raid4=ANNA,raid5=BJORN}
local unitOf={}
for unit,name in pairs(units) do names[unit],unitOf[name]=name,unit end

local clients,order,active,held={}, {}, nil,nil
local said={}
local function enter(c)
    active=c
    names.player=c.name
    names.target=c.target
end
function UnitClass(unit) local class=classes[names[unit] or ""] return class,class end
function UnitLevel() return 60 end
function IsInRaid() return active.raid end
function IsInGroup(category) return category~=LE_PARTY_CATEGORY_INSTANCE and active.raid end
function IsInInstance() return active.instance end
function InCombatLockdown() return active.combat end
function UnitChannelInfo() return active.channel end
function UnitCastingInfo() end
C_Spell={GetSpellName=function() return "Ritual of Summoning" end}
C_Item=C_Item or {}
C_Item.GetItemCount=function() return 5 end
C_IncomingSummon={IncomingSummonStatus=function(unit) return active.incoming[names[unit]] or 0 end}
C_SummonInfo={GetSummonConfirmTimeLeft=function() return active.left end}
function methods:GetChecked() return self.checked end
methods.SetAttribute=function(self,k,v) assert(not (active and active.combat),"a secure button touched in combat") self[k]=v end

-- A timer runs as the client that started it.
local after=C_Timer.After
local globals={"RaidManagerForeverSummonAsk","RaidManagerForeverSummonPopup","RaidManagerForeverSummonWindow",
    "RaidManagerForeverSummonNext","RaidManagerForeverSummonEvents","RaidManagerForeverSummonAssist",
    "RaidManagerForeverSummonAlert","RaidManagerForeverQueueAlert"}
for i=1,12 do globals[#globals+1]="RaidManagerForeverSummonGo"..i end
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
-- The smoke stub keeps one ticker per period; here every client needs its own.
local every,elapsed={},0
C_Timer.NewTicker=function(seconds,fn)
    local c=active
    local t={seconds=seconds,fn=c and function() as(c,fn) end or fn,last=GetTime()}
    function t:Cancel() self.off=true end
    every[#every+1]=t
    return t
end

local function deliver(from,text)
    for _,name in ipairs(order) do
        local c=clients[name]
        if c~=from and c.raid and not c.instance then
            as(c,c.ui.SummonEvents.scripts.OnEvent,c.ui.SummonEvents,"CHAT_MSG_ADDON","RMFSum",text,"RAID",from.name.."-Forever")
        end
    end
end
C_ChatInfo.RegisterAddonMessagePrefix=function() return 0 end
C_ChatInfo.InChatMessagingLockdown=function() return false end
C_ChatInfo.SendAddonMessage=function(tag,text,channel)
    if tag~="RMFSum" then return 0 end
    assert(channel=="RAID" and #text<=255)
    local from=active
    if held then held[#held+1]={from,text} else deliver(from,text) end
    return 0
end
C_ChatInfo.SendChatMessage=function(text,kind) said[#said+1]={from=active.name,text=text,kind=kind} end

local function fire(c,event,...)
    as(c,c.ui.SummonEvents.scripts.OnEvent,c.ui.SummonEvents,event,...)
end
local function client(name)
    local c={name=name,ui={},incoming={},raid=false,instance=false,combat=false,left=120,
        me={main="RDD",updatedAt=GetServerTime(),class=classes[name],equip={},wishlist={},tier="000000"},roster={}}
    RaidManagerForeverDB=RaidManagerForeverDB or {language="en",settings={}}
    for file in io.lines(addon.."/"..addon..".toc") do
        file=file:gsub("\r","")
        if file:match("%.lua$") then assert(loadfile(addon.."/"..file))(addon,c) end
    end
    c.language="en"
    c.guild.live,c.guild.settings=true,{}
    clients[name],order[#order+1]=c,name
    as(c,c.summon.init)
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
local function button(c,key,label)
    for _,w in ipairs(frames) do
        local p=w
        while p and p~=c.ui[key] do p=p.parent end
        if p and (w.scripts.OnClick or w.scripts.PreClick) and w.label and w.label.value==label and w:visible() then return w end
    end
end
local function hasText(c,key,text)
    for _,w in ipairs(frames) do
        local p=w
        while p and p~=c.ui[key] do p=p.parent end
        if p and w.value==text and w:visible() then return true end
    end
    return false
end
local function pre(c,key) as(c,c.ui[key].scripts.PreClick,c.ui[key]) end
local function macro(c,key) return c.ui[key].macrotext end

local mort,zed,lyra,anna=client(MORT),client(ZED),client(LYRA),client(ANNA)
wait(2)

-- A warlock who joins a raid is asked; nobody else is.
join(mort) join(anna) wait(2)
assert(shown(mort,"SummonAsk"),"the warlock was not asked")
assert(not shown(anna,"SummonAsk") and not shown(anna,"SummonPopup"))
assert(math.abs(mort.ui.SummonAsk.y*.85+192)<1 and mort.ui.SummonAsk.x==0 and mort.ui.SummonAsk.point=="TOP","the popup sits a quarter down, centred")
assert(not mort.ui.SummonAssist.checked,"assist is off by default")
wait(10)
mort.ui.SummonAssist.checked=true
as(mort,mort.ui.SummonAssist.scripts.OnClick,mort.ui.SummonAssist)
press(mort,button(mort,"SummonAsk","Yes"))
wait()
assert(shown(mort,"SummonWindow") and not shown(mort,"SummonAsk"))
assert(hasText(mort,"SummonWindow","Nobody is waiting."))

-- Already in the raid when the warlock turned it on: the minimap icon, no popup.
assert(shown(anna,"SummonAlert") and not shown(anna,"SummonPopup"),"an icon, not a popup")
-- Joining while the warlock accepts: the popup.
join(lyra) wait()
assert(shown(lyra,"SummonPopup"),"a newcomer was not offered a summon")
assert(lyra.ui.SummonPopup.y==mort.ui.SummonAsk.y)
assert(hasText(lyra,"SummonPopup","Mort Ashveil accepts summons."))
press(lyra,button(lyra,"SummonPopup","Request summon"))
wait()
assert(not shown(lyra,"SummonPopup") and shown(lyra,"SummonAlert"))
assert(shown(mort,"QueueAlert"))
assert(macro(mort,"SummonNext")=="/target raid3\n/cast Ritual of Summoning")
assert(button(mort,"SummonWindow","Summon next: "..LYRA))

wait(2)
press(anna,anna.ui.SummonAlert)
wait()
assert(shown(anna,"SummonPopup"))
press(anna,button(anna,"SummonPopup","Request summon"))
wait()
press(anna,anna.ui.SummonAlert) wait()
assert(hasText(anna,"SummonPopup","Summon: you are #2 in line."))
assert(button(anna,"SummonPopup","Cancel request"))

-- The second warlock learns the queue, and the two are offered different players.
join(zed) wait()
press(zed,button(zed,"SummonAsk","Yes")) wait(2)
assert(not shown(zed,"SummonPopup") and not shown(zed,"SummonAlert"),"a warlock who takes requests is not offered one")
assert(mort.summon.nextFor(MORT)==LYRA and zed.summon.nextFor(MORT)==LYRA)
assert(mort.summon.nextFor(ZED)==ANNA and zed.summon.nextFor(ZED)==ANNA)
assert(macro(zed,"SummonNext")=="/target raid4\n/cast Ritual of Summoning")

-- "sum" or "123" in raid chat adds a player without the addon; other words do not.
fire(mort,"CHAT_MSG_RAID","sum pls",BJORN.."-Forever")
fire(mort,"CHAT_MSG_RAID","sum",BJORN.."-Forever")
fire(zed,"CHAT_MSG_RAID_LEADER"," SUM ",BJORN.."-Forever")
wait()
assert(hasText(mort,"SummonWindow",BJORN.." · chat") and hasText(zed,"SummonWindow",BJORN.." · chat"))

-- Zed takes their "next": Mort sees who has Anna and cannot take her.
pre(zed,"SummonNext") wait()
assert(hasText(mort,"SummonWindow",ZED))
assert(mort.summon.nextFor(MORT)==LYRA)
assert(macro(mort,"SummonGo2")=="","another warlock's player has no cast button")
-- The button keeps its player between the mouse going down and up.
assert(macro(zed,"SummonNext")=="/target raid4\n/cast Ritual of Summoning")
-- No cast within a few seconds: Anna is free again.
wait(6)
assert(not hasText(mort,"SummonWindow",ZED))

-- A cast on the current target claims them and asks for two helpers, once.
mort.target,mort.channel=LYRA,"Ritual of Summoning"
fire(mort,"UNIT_SPELLCAST_CHANNEL_START","player","guid",698)
fire(mort,"UNIT_SPELLCAST_CHANNEL_START","player","guid",698)
wait()
assert(#said==1 and said[1].kind=="RAID" and said[1].from==MORT and said[1].text:find(LYRA,1,true),"one raid chat line")
assert(hasText(zed,"SummonWindow",MORT))
assert(hasText(mort,"SummonWindow","casting…"))
assert(not shown(mort,"SummonNext"),"no next one while the ritual runs")
wait(60)
assert(hasText(zed,"SummonWindow",MORT),"a long cast keeps the claim")
-- Lyra gets the game's offer.
mort.channel=nil
fire(mort,"UNIT_SPELLCAST_CHANNEL_STOP","player","guid",698)
fire(lyra,"CONFIRM_SUMMON",0,false)
wait()
assert(hasText(zed,"SummonWindow","accept the summon…"))
assert(mort.summon.nextFor(MORT)==ANNA)
-- Declined: back in the line, in the old place.
fire(lyra,"CANCEL_SUMMON") wait()
assert(mort.summon.nextFor(MORT)==LYRA)
-- Accepted: a loading screen right after the offer takes her off every list.
fire(lyra,"CONFIRM_SUMMON",0,false)
fire(lyra,"PLAYER_ENTERING_WORLD")
wait(2)
assert(not hasText(zed,"SummonWindow",LYRA) and not hasText(mort,"SummonWindow",LYRA))
assert(not shown(lyra,"SummonPopup"))

-- The game reports the summon of a player without the addon.
mort.incoming[BJORN]=2
fire(mort,"INCOMING_SUMMON_CHANGED","raid5") wait()
assert(not hasText(mort,"SummonWindow",BJORN.." · chat"))
mort.incoming[BJORN]=nil

-- Both warlocks press before either message lands: the first name keeps the player.
held={}
pre(mort,"SummonGo1")
pre(zed,"SummonGo1")
local late=held
held=nil
for _,p in ipairs(late) do deliver(p[1],p[2]) end
wait()
assert(hasText(zed,"SummonWindow",MORT) and not hasText(mort,"SummonWindow",ZED),"one owner of a clash")
wait(6)

-- Combat hides the protected window and nothing touches it until the fight ends.
mort.combat=false
fire(mort,"PLAYER_REGEN_DISABLED")
mort.combat=true
assert(not shown(mort,"SummonWindow"))
fire(anna,"GROUP_ROSTER_UPDATE") wait(35)
assert(not shown(mort,"SummonWindow"))
mort.combat=false
fire(mort,"PLAYER_REGEN_ENABLED") wait()
assert(shown(mort,"SummonWindow"))

-- Inside an instance nothing runs, and the old request is not sent again on the way out.
anna.instance=true
fire(anna,"ZONE_CHANGED_NEW_AREA") wait()
assert(not shown(anna,"SummonAlert") and not shown(anna,"SummonPopup"))
assert(not hasText(mort,"SummonWindow",ANNA))
anna.instance=false
fire(anna,"ZONE_CHANGED_NEW_AREA") wait(35)
assert(not hasText(mort,"SummonWindow",ANNA),"an old request came back")
assert(shown(anna,"SummonAlert") and not shown(anna,"SummonPopup"))

-- "123" from a player with the addon is their own request.
fire(anna,"CHAT_MSG_RAID","123",ANNA.."-Forever") wait()
assert(hasText(mort,"SummonWindow",ANNA))

-- Nobody accepting: requests and icons go.
press(mort,button(mort,"SummonWindow","Stop accepting")) wait()
assert(not shown(mort,"SummonWindow") and not shown(mort,"QueueAlert"))
assert(shown(anna,"SummonAlert"),"one warlock still accepts")
press(zed,button(zed,"SummonWindow","Stop accepting")) wait(2)
assert(not shown(anna,"SummonAlert") and not shown(anna,"SummonPopup"))
-- /rmf summon asks the warlock again.
as(mort,mort.summon.toggle) wait()
assert(shown(mort,"SummonAsk"))
press(mort,button(mort,"SummonAsk","No")) wait(5)
assert(not shown(mort,"SummonAsk") and not shown(anna,"SummonAlert"))

-- Leaving the raid forgets the answer.
mort.raid=false
fire(mort,"GROUP_LEFT") wait()
join(mort) wait()
assert(shown(mort,"SummonAsk"))

-- When the warlock is asked: unknown values read as the default.
local function rejoin(when,guildie)
    mort.guild.settings.summonWhen=when
    mort.guild.members=guildie and {[LYRA]={}} or {}
    mort.raid=false fire(mort,"GROUP_LEFT") wait(2) join(mort) wait(2)
    return shown(mort,"SummonAsk")
end
for _,v in ipairs({{nil,true,true},{"raidguild",false,true},{"never",false,false},{"group",true,true}}) do
    assert(rejoin(v[1],false)==v[2] and rejoin(v[1],true)==v[3],tostring(v[1]))
end
-- Never: like any other player they are offered a summon, and by hand they can still take requests.
assert(not rejoin("never",true))
as(mort,mort.summon.toggle) wait() assert(shown(mort,"SummonAsk"))
press(mort,button(mort,"SummonAsk","Yes")) wait() assert(shown(mort,"SummonWindow"))
mort.guild.settings.summonWhen=nil
print("warlock summons: opt-in, popup and icon, shared queue, claims, chat words, offers, combat and instance, when to ask OK")
