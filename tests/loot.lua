-- The drop list across a raid: several clients, some of them released versions.
-- Runs after smoke.lua's stubs; run.py sets OLD_ADDON and RELEASED_ADDON.
local ML,SUM,AMB="Savant Moltenmind","Summer Rain","Amber Light"
local active,clients,wire,looter,leader={name="Nobody"},{},{},1,"raid1"
local order={ML,SUM,AMB}
local after=C_Timer.After
local function as(c,fn,...)
    local before=active
    active=c
    names.player=c.name
    RaidManagerForeverDB=c.savedDB
    local r=fn(...)
    active=before
    if before.savedDB then names.player=before.name RaidManagerForeverDB=before.savedDB end
    return r
end
C_Timer.After=function(delay,fn)
    local c=active
    after(delay,c.savedDB and function() as(c,fn) end or fn)
end
IsInRaid=function() return true end
IsInGroup=function() return true end
GetNumGroupMembers=function() return 3 end
UnitIsGroupLeader=function(unit)
    if unit=="player" then return active.name==order[tonumber(leader:sub(5))] end
    return unit==leader
end
IsMasterLooter=function() return active.name==order[looter] end
C_PartyInfo={GetLootMethod=function() return "master",nil,looter end}
GetInstanceInfo=function() return "Onyxia's Lair","raid",9,nil,nil,nil,nil,249 end
GetNumSavedInstances=function() return 0 end
InCombatLockdown=function() return false end

local junk={[900001]={3,4,"INVTYPE_FINGER"},[900002]={3,9,""},[900003]={2,4,"INVTYPE_CLOAK"}}
C_Item.GetItemInfoInstant=function(id)
    local j=junk[id]
    if j then return id,nil,nil,j[3],nil,j[2] end
    if id==17966 then return id,nil,nil,"INVTYPE_BAG",nil,1 end
    return id,nil,nil,""
end
C_Item.GetItemInfo=function(id)
    local q=junk[id] and junk[id][1] or 4
    return "Gear "..id,"[Gear "..id.."]",q,nil,nil,nil,nil,nil,nil,123
end
local BACKPACK,RING,HELM,BLUE,CODEX,GREEN=17966,18813,279033,900001,900002,900003
local loot,corpse={},"Creature-0-onyxia"
GetNumLootItems=function() return #loot end
local function link(id) return "|Hitem:"..id..":0|h[x]|h" end
GetLootSlotLink=function(i) return loot[i] and link(loot[i]) end
GetLootSourceInfo=function() return corpse end
LOOT_ITEM="%s receives loot: %s."

local function client(name,root)
    root=root or "RaidManagerForever"
    local c={name=name,F={},savedDB={language="en",guideSeen=true},first=#frames+1,offers=0,cards=0,sent={}}
    as(c,function()
        for file in io.lines(root.."/RaidManagerForever.toc") do
            file=file:gsub("\r","")
            if file:match("%.lua$") then assert(loadfile(root.."/"..file))("RaidManagerForever",c.F) end
        end
    end)
    c.last=#frames
    function c.event(e,...)
        as(c,function(...)
            for i=c.first,c.last do
                local f=frames[i]
                if f.scripts.OnEvent and f.events and f.events[e] then f.scripts.OnEvent(f,e,...) end
            end
        end,...)
    end
    c.event("PLAYER_LOGIN")
    c.F.raidPacket=function(packet)
        c.sent[#c.sent+1]=packet
        wire[#wire+1]={from=c,packet=packet}
    end
    local L=c.F.Loot
    local offer,present=L.offer,L.present
    L.offer=function(b) if L.leader(b) then c.offers=c.offers+1 end return offer(b) end
    L.present=function(b,fresh) c.cards=c.cards+1 return present(b,fresh) end
    clients[#clients+1]=c
    return c
end
local function deliver()
    local i=1
    while wire[i] do
        local p=wire[i]
        for _,c in ipairs(clients) do
            if c~=p.from then as(c,c.F.Loot.receive,p.from.name,p.packet) end
        end
        i=i+1
    end
    wire={}
end
local function step(seconds)
    for _=1,(seconds or 10)*4 do advance(.25) deliver() end
end
-- A new raid: fresh clients, everybody sees the kill.
local function raid(spec,ml,rl)
    step(60)
    clients,wire,looter,leader={},{},ml or 1,"raid"..(rl or 1)
    local made={}
    for i,v in ipairs(spec) do made[i]=client(v[1],v[2]) end
    for _,c in ipairs(made) do c.event("PLAYER_ENTERING_WORLD") end
    step(30)
    for _,c in ipairs(made) do c.event("ENCOUNTER_END",1084,"Onyxia",9,40,1) c.sent={} c.offers,c.cards=0,0 end
    return unpack(made)
end
local function boss(c) local run=c.F.Loot.run return run and run.bosses[#run.bosses] end
local function count(c,id)
    local n=0
    for _,d in ipairs(boss(c) and boss(c).drops or {}) do if not id or d.id==id then n=n+1 end end
    return n
end
local function open(c) c.event("LOOT_OPENED") deliver() end
local function lists(c)
    local n=0
    for _,p in ipairs(c.sent) do if p:sub(1,2)=="D:" then n=n+1 end end
    return n
end
local function award(id,to)
    for _,c in ipairs(clients) do c.event("CHAT_MSG_LOOT","|Hplayer:"..to..":1|h["..to.."]|h receives loot: "..link(id)..".",to) end
    deliver()
end
local full={BACKPACK,RING,HELM,HELM,HELM,HELM,BLUE,CODEX,GREEN}

-- The Master Looter opens the corpse: the whole list is on record everywhere, in silence.
do
    loot=full
    local a,b,old=raid({{ML},{SUM},{AMB,RELEASED_ADDON}})
    open(a)
    assert(count(a)==8 and count(b)==8 and count(a,GREEN)==0,"rare and up, no green trash")
    assert(count(b,HELM)==4 and count(b,BLUE)==1 and count(b,CODEX)==1)
    assert(count(old)==0,"a released client ignores the list")
    assert(lists(a)==1 and b.offers==0 and b.cards==0 and a.offers==1)
    assert(not boss(b).drops[1].started and not boss(b).wire)
    assert(b.F.Loot.boss==boss(b),"/rmf loot opens on this boss")
    open(a) step(20)
    assert(lists(a)==1 and lists(b)==0 and count(a)==8 and count(b)==8,"a reopened corpse says nothing new")
    for _,to in ipairs({SUM,AMB,SUM,AMB}) do award(HELM,to) step(12) end
    assert(count(b,HELM)==4)
    for _,d in ipairs(boss(b).drops) do assert((d.winner~=nil)==(d.id==HELM),"each helm got its own recipient") end
    -- The vote comes later and lands on the drops already there.
    as(a,a.F.Loot.start,boss(a)) step(2)
    -- The released client had the helms from chat and takes the rest, blue ones too, from the vote.
    assert(count(b)==8 and b.cards>0 and count(old)==8)
    local started=0
    for _,d in ipairs(boss(b).drops) do if d.started then started=started+1 end end
    assert(started==4)
    print("drop list: Master Looter to the raid, silent, rare and up, then vote OK")
end

-- Players roll themselves: the Master Looter listens to /roll, a raider has the button, the released
-- client skips the packet, types /roll and sees the award.
do
    loot={BACKPACK}
    local a,b,old=raid({{ML},{SUM},{AMB,RELEASED_ADDON}})
    RANDOM_ROLL_RESULT="%s rolls %d (%d-%d)"
    local function say(name,n,low,high)
        for _,c in ipairs(clients) do c.event("CHAT_MSG_SYSTEM",RANDOM_ROLL_RESULT:format(name,n,low or 1,high or 100)) end
        deliver()
    end
    local clicks,said=0,{}
    RandomRoll=function(low,high) clicks=clicks+1 say(active.name,42,low,high) end
    C_ChatInfo.SendChatMessage=function(text,where) said[#said+1]=where..text end
    open(a)
    as(a,a.F.Loot.start,boss(a)) step(2)
    local function row(c,name) return boss(c).drops[1].rows[name] end
    local function vote(c,n) assert(as(c,c.F.Loot.vote,boss(c),boss(c).drops[1],n)) deliver() end
    local function call(c,fn) return as(c,c.F.Loot[fn],boss(c),boss(c).drops[1]) end
    vote(b,1) vote(old,1) vote(a,4) step(1)
    assert(not call(b,"call"),"only the one who distributes")
    assert(call(a,"call")) deliver()
    assert(#said==1 and said[1]:find("^RAID_WARNING") and said[1]:find("/roll",1,true))
    assert(boss(b).drops[1].calling and not call(a,"canRoll") and call(b,"canRoll"))
    assert(not boss(old).drops[1].rolled and not row(old,SUM).roll,"no false rolls in the released client")
    -- What the game hides is not read and breaks nothing.
    local secret=issecretvalue
    issecretvalue=function() return true end
    a.event("CHAT_MSG_SYSTEM","x")
    issecretvalue=secret
    say(ML,90) say(AMB,70,1,200)
    assert(not row(a,ML).roll and not row(a,AMB).roll,"Pass and another range")
    call(b,"rollMine") call(b,"rollMine") step(2)
    assert(clicks==1 and row(a,SUM).roll==42 and row(b,SUM).roll==42,"one click, one roll, the same table")
    say(AMB,65) say(AMB,99) step(2)
    assert(row(b,AMB).roll==65 and row(a,AMB).roll==65,"the released client by /roll, once")
    award(BACKPACK,AMB) step(2)
    say(SUM,100) step(2)
    for _,c in ipairs({a,b,old}) do assert(boss(c).drops[1].winner==AMB) end
    assert(row(a,SUM).roll==42 and not as(a,a.F.Loot.called),"the award ends it")
    RandomRoll=nil
    print("players roll: button and /roll, one roll each, a released raider, until the award OK")
end

-- Neither the Master Looter nor the leader has the addon: raiders tell each other, once.
do
    loot=full
    local b,c=raid({{SUM},{AMB}},1,1)
    open(b)
    assert(count(b)==8 and count(c)==0 and lists(b)==0 and b.offers==0)
    step(10)
    assert(lists(b)==1 and count(c)==8)
    open(c) step(10)
    assert(lists(c)==0 and count(c)==8 and count(b)==8,"whoever heard it stays silent")
    for _,d in ipairs(boss(c).drops) do d.winner=nil end
    print("drop list: from a raider when nobody distributes, without repeats OK")
end

-- A raider opens first: the Master Looter records quietly and is still offered the loot.
do
    loot=full
    local a,b=raid({{ML},{SUM}})
    open(b) step(10)
    assert(count(a)==8 and a.offers==0)
    open(a)
    assert(a.offers==1 and count(a)==8 and count(b)==8 and boss(a).wire)
    step(10)
    assert(lists(a)==0,"the raid has heard the whole list")
    print("drop list: a raider first, then the Master Looter OK")
end

-- Coming later: the question is answered with the list by the one who distributes.
do
    loot=full
    local a,b,c=raid({{ML},{SUM},{AMB}})
    local receive=c.F.Loot.receive
    c.F.Loot.receive=function() end
    open(a)
    c.F.Loot.receive=receive
    assert(count(c)==0)
    a.sent,b.sent={},{}
    step(20)
    wire[#wire+1]={from=c,packet="Q:"..GetServerTime()..":1"}
    step(15)
    assert(count(c)==8 and lists(a)==1 and lists(b)==0)
    print("drop list: repeated for a client that asks OK")
end

-- A released Master Looter: raiders record from their own corpse, and its vote still fits.
do
    loot=full
    local old,b,c=raid({{ML,RELEASED_ADDON},{SUM},{AMB}})
    open(old)
    assert(count(old)==6 and count(b)==0,count(old).." "..count(b))
    open(b) step(10)
    assert(count(b)==8 and count(c)==8 and count(old)==6)
    as(old,old.F.Loot.start,boss(old)) step(2)
    assert(count(b)==8 and count(c)==8,count(b).." "..count(c))
    local started=0
    for _,d in ipairs(boss(c).drops) do if d.started then started=started+1 end end
    assert(started==6)
    print("drop list: beside a released Master Looter OK")
end

-- The first releases also pass over a packet kind they do not know.
do
    loot=full
    local a,b=raid({{ML},{SUM,OLD_ADDON}})
    open(a) step(5)
    assert(count(a)==8 and count(b)==0)
    print("drop list: ignored by 1.0.0 OK")
end

-- Garbage from another client: green gear is left out, the rest of the list stays.
do
    loot={HELM}
    local a,b=raid({{ML},{SUM}})
    as(b,function()
        local e=b.F.encode
        b.F.Loot.receive(ML,"D:"..boss(b).at..":"..e(GREEN,4)..e(1,1)..e(HELM,4)..e(1,1))
    end)
    assert(count(b)==1 and count(b,HELM)==1,"a green item from another client is on record")
    print("drop list: green items from others are left out OK")
end

-- A blue item of the trash, long after the kill, is an icon and no window.
do
    loot={BLUE}
    local a=raid({{ML},{SUM}})
    step(400)
    open(a)
    assert(count(a,BLUE)==1 and a.offers==0,"a window for a blue trash item")
    loot,corpse={HELM},"Creature-0-other"
    open(a)
    assert(a.offers==1,"loot of the catalog still opens it")
    corpse="Creature-0-onyxia"
    print("blue trash: an icon only OK")
end

-- A bag container is not a corpse.
do
    loot,corpse={HELM},"Item-0-lockbox"
    local b=raid({{SUM}},1,1)
    open(b) step(10)
    assert(count(b)==0 and lists(b)==0)
    corpse="Creature-0-onyxia"
    print("drop list: containers from the bags are ignored OK")
end
-- Loot lines reach only those nearby: the recipient tells the raid, so copies are counted right.
local function helm(c,n) for _,d in ipairs(boss(c).drops) do if d.id==HELM and d.copy==n then return d.winner end end end
local function sees(to,...)
    for _,c in ipairs({...}) do c.event("CHAT_MSG_LOOT","|Hplayer:"..to..":1|h["..to.."]|h receives loot: "..link(HELM)..".",to) end
    deliver()
end
local function reports(c)
    local n=0
    for _,p in ipairs(c.sent) do if p:sub(1,2)=="G:" then n=n+1 end end
    return n
end
do
    loot={HELM,HELM}
    local a,b,c=raid({{ML},{SUM},{AMB}})
    local old=client("Amber Light",RELEASED_ADDON)
    open(a) step(5)
    sees(SUM,b) -- far from the others
    assert(reports(b)==1)
    for _,x in ipairs({a,b,c}) do assert(helm(x,1)==SUM and not helm(x,2),x.name..": the far recipient") end
    step(30)
    sees(AMB,a,c)
    for _,x in ipairs({a,c}) do assert(helm(x,1)==SUM and helm(x,2)==AMB,x.name..": the second copy") end
    assert(reports(c)==1 and helm(b,2)==AMB and count(b)==2)
    print("own report: a far recipient keeps the first copy, a released client lives on OK")
end
do
    loot={HELM,HELM}
    local a,b,c=raid({{ML},{SUM},{AMB}})
    open(a) step(5)
    -- The usual case, everybody nearby: the report adds nothing.
    sees(SUM,a,b,c)
    for _,x in ipairs({a,b,c}) do assert(helm(x,1)==SUM and not helm(x,2),x.name..": counted once") end
    -- The same report once more, and late.
    local packet
    for _,p in ipairs(b.sent) do if p:sub(1,2)=="G:" then packet=p end end
    step(40)
    as(a,a.F.Loot.receive,SUM,packet)
    assert(helm(a,1)==SUM and not helm(a,2),"a late repeat")
    -- Two copies to one player, both seen by nobody else.
    step(30) sees(SUM,b)
    for _,x in ipairs({a,b,c}) do assert(helm(x,1)==SUM and helm(x,2)==SUM and count(x)==2,x.name..": both of one player") end
    print("own report: never counted twice OK")
end

-- Two records that gave one copy to two players, as they met in the guild.
do
    local a=raid({{ML}})
    local L=a.F.Loot
    local function drop(copy,winner,awarded,extra)
        local d={id=HELM,copy=copy,at=100,rows={},log={},index=copy}
        if winner then
            d.winner,d.awarded=winner,awarded
            d.rows[winner]={name=winner,gear={0,0}}
            d.log[1]={at=awarded,winner=winner,from=extra and extra.from,by=extra and extra.by}
        end
        return d
    end
    local function kill(...) return {name="Onyxia",at=100,players={},drops={...}} end
    local function who(b) return (b.drops[1].winner or "-").."/"..(b.drops[2] and b.drops[2].winner or "-") end
    local early=function() return kill(drop(1,SUM,1000)) end
    local late=function() return kill(drop(1,AMB,1100),drop(2)) end
    local m=L.mergeKill(late(),early())
    assert(who(m)==AMB.."/"..SUM and m.drops[2].awarded==1000 and m.drops[2].rows[SUM],who(m))
    local other=kill(drop(1,SUM,1000),drop(2))
    assert(who(L.mergeKill(other,late()))==AMB.."/"..SUM)
    assert(who(L.mergeKill(m,early()))==AMB.."/"..SUM,"a stale record changes nothing")
    assert(who(L.mergeKill(early(),L.mergeKill(late(),early())))==AMB.."/"..SUM)
    -- One receipt under two numbers is not two.
    local both=function() return kill(drop(1,SUM,1000),drop(2,AMB,1100)) end
    assert(who(L.mergeKill(late(),both()))==AMB.."/"..SUM,who(L.mergeKill(late(),both())))
    assert(who(L.mergeKill(both(),late()))==SUM.."/"..AMB)
    -- A trade and a correction replace the recipient.
    assert(who(L.mergeKill(kill(drop(1,AMB,1100,{from=SUM}),drop(2)),early()))==AMB.."/-","a trade")
    assert(who(L.mergeKill(early(),kill(drop(1,AMB,1100,{from=SUM,by=ML}),drop(2))))==AMB.."/-","a correction")
    -- Traded on from the copy it had moved to: the old record must not bring it back.
    assert(who(L.mergeKill(kill(drop(1,AMB,1100),drop(2,ML,1200,{from=SUM})),early()))==AMB.."/"..ML,"traded on")
    -- No free copy: as before, the later one stays.
    assert(who(L.mergeKill(kill(drop(1,AMB,1100)),early()))==AMB.."/-")
    print("merge: one copy, two recipients, both kept OK")
end
-- A vote in combat: the cards open by themselves, a piece a frame when nothing was built ahead.
do
    local fighting=true
    InCombatLockdown=function() return fighting end
    loot={RING,RING,RING}
    local a,b,old=raid({{ML},{SUM},{AMB,RELEASED_ADDON}})
    local function card(c,n)
        local found
        as(c,function()
            for i=c.first,#frames do
                local f=frames[i]
                if f.actions and f.drop==boss(c).drops[n] then found=f end
            end
        end)
        return found and found:IsShown() or false
    end
    open(a)
    as(a,a.F.Loot.start,boss(a)) deliver()
    assert(not card(b,1),"built in the frame the packet came in")
    step(5)
    for n=1,3 do assert(card(b,n),"no card in combat: "..n) end
    assert(boss(old).drops[1].started and not card(old,1),"a released client waits for the end, as before")
    as(b,b.F.Loot.vote,boss(b),boss(b).drops[1],4) deliver() step(1)
    assert(boss(a).drops[1].rows[SUM].answer==4 and boss(old).drops[1].rows[SUM].answer==4,"the answer of a fight did not arrive")
    fighting=false
    for _,c in ipairs({a,b,old}) do c.event("PLAYER_REGEN_ENABLED") end
    step(3)
    assert(card(old,1) and card(b,2),"cards after the fight")
    -- A piece the game cuts short: one error, no half built card, the icon stays.
    fighting=true
    local c,d=raid({{ML},{SUM}})
    local errors,handler,create=0,geterrorhandler,CreateFrame
    geterrorhandler=function() return function() errors=errors+1 end end
    open(c)
    CreateFrame=function(kind,name,...) if kind=="EditBox" then error("script ran too long") end return create(kind,name,...) end
    as(d,d.F.Loot.receive,ML,"P:"..boss(c).at..":3"..d.F.encode(RING,4)..d.F.encode(1,1)) step(3)
    CreateFrame,geterrorhandler=create,handler
    assert(errors==1 and not card(d,1),"errors "..errors)
    assert(d.F.notify.button("loot"):IsShown(),"the icon is gone")
    fighting=false
    print("vote in combat: cards by themselves, in parts, answers arrive, a cut piece is harmless OK")
end

-- /rmf loot knows only the raid that goes on: this evening's bosses, never an earlier raid.
do
    clients,wire={},{}
    local a=client(ML)
    local L,H=a.F.Loot,3600
    as(a,function()
        local t=GetServerTime()
        local info,raiding=GetInstanceInfo,a.F.raiding
        local function boss(name,at,winner)
            return {name=name,at=at,closed=at,players={[ML]="MAGE",[SUM]="MAGE",[AMB]="MAGE"},drops={{id=HELM,index=1,rows={},log={},winner=winner}}}
        end
        local function names(run) local r={} for _,b in ipairs(L.tonight(run)) do r[#r+1]=b.name end return table.concat(r,",") end
        local run={raid="Onyxia's Lair",base="x",key="x",started=t-30*H,bosses={boss("Old",t-30*H,SUM),boss("One",t-7*H,SUM),boss("Two",t-2*H,SUM)}}
        L.history.x=run
        L.run=nil
        assert(L.current()==nil,"an earlier raid is not taken for the one that goes on")
        L.run=run
        assert(L.current()==run and names(run)=="One,Two","the evening is a chain of kills less than 6 hours apart: "..names(run))
        for _,b in ipairs(run.bosses) do b.at=b.at-5*H end
        assert(names(run)=="","6 hours after the last kill another evening starts")
        run.bosses[1].closed=nil
        assert(names(run)=="Old","what can still be given stays: "..names(run))
        run.bosses[1].closed=1
        for _,b in ipairs(run.bosses) do b.at=b.at+5*H end
        -- Outside: the same people within the hour.
        L.run,run.left=nil,t-60
        assert(L.current()==nil,"in the instance only its own raid counts")
        GetInstanceInfo=function() return "Durotar","none",0,nil,nil,nil,nil,1 end
        assert(L.current()==run)
        run.bosses[3].players={[ML]="MAGE"}
        assert(L.current()==nil,"another group after the raid")
        run.bosses[3].players[SUM],run.left="MAGE",t-2*H
        assert(L.current()==nil,"more than an hour outside")
        run.left=t-60
        a.F.raiding=function() return false end
        assert(L.current()==nil,"no raid, nothing current")
        a.F.raiding,GetInstanceInfo=raiding,info
        L.history.x=nil
    end)
    print("loot table: only the raid that goes on, this evening's bosses OK")
end
C_Timer.After=after
