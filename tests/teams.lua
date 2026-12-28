-- Teams inside a guild, in an isolated runtime with the frame stubs of smoke.lua.
-- Five addon clients of one guild; packets are copied, so nobody shares a table.
local GM,OFF,LEAD,META,EXP="Gran Master","Olga Officer","Lena Leader","Mark Meta","Ivan Expedition"
local ranks={"Guild Master","Officer","Raid Lead","Out of Meta","Expedition","Social"}
local people={{GM,0},{OFF,1},{LEAD,2},{META,3},{EXP,4}}
local rankOf={}
for _,p in ipairs(people) do rankOf[p[1]]=p[2] end
function GetGuildInfo() return "Alpha" end
function UnitFactionGroup() return "Horde" end
function IsInGuild() return true end
function GetNumGuildMembers() return #people,#people,#people end
function GetGuildRosterInfo(i)
    local n=people[i] and people[i][1]
    if n then return n,ranks[rankOf[n]+1],rankOf[n],60,nil,nil,nil,nil,true,nil,"MAGE" end
end
function GuildControlGetNumRanks() return #ranks end
function GuildControlGetRankName(i) return ranks[i] end
local packets={}
local function pass(x) return x end
local function deep(t)
    if type(t)~="table" then return t end
    local r={}
    for k,v in pairs(t) do r[k]=deep(v) end
    return r
end
C_EncodingUtil={SerializeCBOR=function(p) packets[#packets+1]=deep(p) return tostring(#packets) end,
    DeserializeCBOR=function(x) return deep(packets[tonumber(x)]) end,
    CompressString=pass,DecompressString=pass,EncodeBase64=pass,DecodeBase64=pass}
C_ChatInfo.RegisterAddonMessagePrefix=function() return 3 end
local pumps={}
C_Timer.NewTicker=function(_,fn)
    pumps[fn]=true
    return {Cancel=function() pumps[fn]=nil end}
end
local clients,active={},nil
C_ChatInfo.SendAddonMessage=function(tag,msg,ch,to)
    if tag=="RMFSum" then return 0 end -- warlock summons: tests/summon.lua
    if tag=="RMFEat" then return 0 end -- mage water: tests/food.lua
    for _,c in ipairs(clients) do
        if c~=active and (not to or c.name==to) then c.receive(tag,msg,ch,active.name) end
    end
    return 0
end
local function client(n)
    local c={name=n,me={main="RDD",updatedAt=GetServerTime(),class="MAGE",equip={},wishlist={},tier="000000"},roster={}}
    RaidManagerForeverDB={language="en",settings={}}
    for file in io.lines(addon.."/"..addon..".toc") do
        file=file:gsub("\r","")
        if file:match("%.lua$") then assert(loadfile(addon.."/"..file))(addon,c) end
    end
    c.language="en"
    c.Loot.init()
    c.guild.init()
    clients[#clients+1]=c
    return c
end
local function tick(seconds)
    for _=1,seconds*4 do
        advance(.25)
        for fn in pairs(pumps) do
            for j=1,20 do
                local k,v=debug.getupvalue(fn,j)
                if k=="G" then for _,c in ipairs(clients) do if c.guild==v then active=c end end break end
            end
            fn()
        end
    end
end
local function scan() for _,c in ipairs(clients) do active=c c.guild.scan() end end
local function setRank(n,rank) rankOf[n]=rank scan() end
local gm,off,lead,meta,exp=client(GM),client(OFF),client(LEAD),client(META),client(EXP)
local function each(fn) for _,c in ipairs(clients) do fn(c,c.guild) end end
local function put(c,...) active=c return c.guild.put(...) end
local function has(list,n) for _,v in ipairs(list) do if v==n then return true end end return false end
local function shownRosters(c)
    active=c
    local s,out=c.guild.view(),{}
    for i=1,s.shown do out[#out+1]=s.groups[i].name end
    table.sort(out)
    return table.concat(out,",")
end
local function shownEvents(c)
    active=c
    local out={}
    for _,e in ipairs(c.guild.view().events) do out[#out+1]=e.title end
    table.sort(out)
    return table.concat(out,",")
end
each(function(c,g) active=c g.events.PLAYER_ENTERING_WORLD() end)
tick(25)

-- Nothing changes in a guild without teams: no switcher, no filter, no mark, no prompt.
do
    assert(#gm.guild.teams()==0 and not meta.guild.team(META) and not meta.guild.shownTeam())
    assert(lead.guild.role(LEAD)=="Raider")
    assert(not meta.notify.button("team"))
end
local function roster(c,name,core,team)
    active=c
    local id=c.guild.id()
    assert(c.guild.put("ROSTERS",id,{owner=c.name,core=core,bench={},size=10,name=name,team=team},"ROSTER_UPD"),name)
    return id
end
local start=GetServerTime()+7200
local function event(c,rid,title,names,extra)
    active=c
    local id,invites=c.guild.id(),{}
    for _,n in ipairs(names) do invites[n]="RDD" end
    local v={owner=c.name,roster=rid,raid="Barrow Deeps",size=10,title=title,startTs=start,endTs=start+7200,invites=invites}
    for k,x in pairs(extra or {}) do v[k]=x end
    assert(c.guild.put("EVENTS",id,v,"EVENT_CREATE"),title)
    return id
end
local mixed=roster(gm,"Mixed",{GM,META,EXP})
local old=event(gm,mixed,"Old mixed",{GM,META,EXP},{startTs=GetServerTime()-9000,endTs=GetServerTime()-1000})
tick(3)
assert(shownRosters(exp)=="Mixed")

-- Only the Guild Master and officers may write the list; a Raider's or a forged one is refused.
active=meta
assert(not meta.guild.saveTeams({["Out of Meta"]=true},{}))
assert(not put(meta,"ROSTERS","teams",{deleted=true,owner=META,list={},leaders={},ranks={}},"ROSTER_UPD"))
active=off
assert(off.guild.saveTeams({["Out of Meta"]=true,["Expedition"]=true},{["Raid Lead"]=true}))
tick(4)
local ID={}
each(function(c,g)
    active=c
    assert(#g.teams()==2,c.name)
    for _,t in ipairs(g.teams()) do ID[t.name]=t.id end
    assert(g.role(LEAD)=="Raid Leader" and g.role(META)=="Raider" and g.role(OFF)=="Officer")
    assert(g.team(META)==ID["Out of Meta"] and g.team(EXP)==ID["Expedition"] and not g.team(GM))
end)
local M,X=ID["Out of Meta"],ID["Expedition"]
-- A bad list: two teams on one rank.
assert(not put(gm,"ROSTERS","teams",{deleted=true,owner=GM,leaders={},ranks={},
    list={{id="1",rank="Social",index=6},{id="2",rank="Social",index=6}}},"ROSTER_UPD"))
print("Teams: officers choose ranks, everyone gets them, a leader rank gives rights, others are refused OK")

-- Assigning a roster its team moves nobody: today's members become guests.
do
    active=gm
    local r=gm.guild.copy(gm.guild.db.ROSTERS[mixed])
    r.team=M
    for _,n in ipairs(r.core) do gm.guild.welcome(r,M,n) end
    gm.guild.retain(function() assert(gm.guild.put("ROSTERS",mixed,r,"ROSTER_UPD")) end)
    tick(3)
    each(function(c,g) active=c assert(not g.leftRoster(g.db.ROSTERS[mixed],EXP)) end)
    tick(40)
    assert(has(gm.guild.db.ROSTERS[mixed].core,EXP),"a guest is not pruned")
end

-- Everyone sees their own team; the switch shows another one or all.
local ooM=roster(gm,"Meta one",{META},M)
local expo=roster(gm,"Expo one",{EXP},X)
local wide=roster(gm,"For all",{GM},"guild")
local evM=event(gm,ooM,"Meta raid",{META})
local evX=event(gm,expo,"Expo raid",{EXP})
local evAll=event(gm,ooM,"Guild raid",{META},{team="guild"})
tick(4)
assert(shownRosters(meta)=="For all,Meta one,Mixed" and shownRosters(exp)=="Expo one,For all")
assert(shownEvents(meta)=="Guild raid,Meta raid,Old mixed",shownEvents(meta))
assert(shownEvents(exp)=="Expo raid,Guild raid,Old mixed",shownEvents(exp))
-- Officers without a team see everything until they choose one.
assert(shownRosters(gm)=="Expo one,For all,Meta one,Mixed")
meta.guild.viewTeam=X
assert(shownRosters(meta)=="Expo one,For all")
meta.guild.viewTeam="all"
assert(shownRosters(meta)=="Expo one,For all,Meta one,Mixed")
meta.guild.viewTeam=nil
-- Data travels whole: a hidden roster is still stored and passed on.
assert(meta.guild.db.ROSTERS[expo] and meta.guild.db.EVENTS[evX])
print("Teams: own team by default, another or all by choice, guild-wide events, data stays whole OK")

-- An invited guest from another team sees that event until declining it.
do
    active=gm
    local v=gm.guild.copy(gm.guild.db.EVENTS[evM])
    v.invites[EXP]="RDD"
    gm.guild.welcome(v,M,EXP)
    put(gm,"EVENTS",evM,v,"EVENT_UPD") tick(2)
    assert(shownEvents(exp):find("Meta raid",1,true))
    active=exp exp.guild.rsvp({id=evM},"Declined") tick(4)
    assert(not shownEvents(exp):find("Meta raid",1,true))
end

-- Rights: a raid leader runs all of their own team in the interface.
do
    active=lead
    local g=lead.guild
    assert(g.edit() and not g.team(LEAD))
    assert(not g.manages(g.db.ROSTERS[ooM]),"no team chosen: only their own")
    g.chooseTeam(M) tick(5)
    assert(g.team(LEAD)==M and gm.guild.team(LEAD)==M,"the choice reaches others")
    active=lead
    assert(g.manages(g.db.ROSTERS[ooM]) and g.manages(g.db.EVENTS[evM]))
    assert(not g.manages(g.db.ROSTERS[expo]) and not g.manages(g.db.ROSTERS[wide]) and not g.manages(g.db.EVENTS[evAll]))
    g.move(ooM,LEAD,"core") tick(5)
    each(function(c,x) assert(has(x.db.ROSTERS[ooM].core,LEAD),c.name) end)
    active=meta
    assert(not meta.guild.manages(meta.guild.db.ROSTERS[ooM]))
    assert(not put(meta,"ROSTERS",ooM,meta.guild.db.ROSTERS[ooM],"ROSTER_UPD"))
    -- A leader deletes a roster of the team made by somebody else.
    local spare=roster(gm,"Spare",{},M) tick(3)
    active=lead
    assert(g.delete("ROSTERS",spare)) tick(3)
    each(function(c,x) assert(x.db.ROSTERS[spare].deleted,c.name) end)
end
-- Roll bonus follows the same rights: a leader gives to the team's rosters, officers to any.
do
    active=lead
    assert(lead.bonus.add(META,5,ooM) and not lead.bonus.add(EXP,5,expo) and not lead.bonus.add(META,5,wide))
    active=meta
    assert(not meta.bonus.add(META,5,ooM) and #meta.bonus.managed()==0)
    active=off
    assert(off.bonus.add(EXP,3,expo)) tick(3)
    each(function(c) active=c assert(c.bonus.balance(META,ooM)==5 and c.bonus.balance(EXP,expo)==3,c.name) end)
    active=meta
    assert(#meta.bonus.own(META)==1 and meta.bonus.own(META)[1].name=="Meta one")
end
print("Teams: a raid leader edits the whole own team and nothing else OK")

-- A rank change: gone at once from every roster and coming event, history stays.
active=meta meta.guild.rsvp({id=evM},"Confirmed")
active=exp exp.guild.rsvp({id=evAll},"Confirmed") tick(4)
do
    assert(meta.guild.synced and gm.guild.synced)
    setRank(META,4)
    active=gm
    local g=gm.guild
    assert(has(g.db.ROSTERS[ooM].core,META) and g.leftRoster(g.db.ROSTERS[ooM],META))
    local s=g.view()
    for _,r in ipairs(s.groups) do
        if r.name=="Meta one" or r.name=="Mixed" then
            for _,id in ipairs(r.core) do assert(s.people[id].name~=META,r.name) end
        end
    end
    local function on(title)
        for _,e in ipairs(s.events) do if e.title==title then
            for _,a in ipairs(e.sign) do if a.name==META then return true end end return false
        end end
    end
    assert(on("Meta raid")==false and on("Guild raid") and on("Old mixed"),"only coming events of the team")
    assert(shownRosters(meta)=="Expo one,For all")
    assert(not shownEvents(meta):find("Meta raid",1,true) and shownEvents(meta):find("Guild raid",1,true))
    local icon=meta.notify.button("team")
    assert(icon and icon:IsShown(),"a notice explains the change")
    -- Then it is written down once, and coming back does not restore the places.
    tick(45)
    each(function(c,x)
        assert(not has(x.db.ROSTERS[ooM].core,META) and not has(x.db.ROSTERS[mixed].core,META),c.name)
        assert(not x.db.EVENTS[evM].invites[META] and x.db.EVENTS[evAll].invites[META],c.name)
        assert(x.db.EVENTS[old].invites[META] and x.db.EVENTS["r:"..evM..":"..META].status=="Declined",c.name)
    end)
    setRank(META,3) tick(30)
    active=gm
    assert(not has(g.db.ROSTERS[ooM].core,META) and not g.leftRoster(g.db.ROSTERS[ooM],META))
    active=gm g.move(ooM,META,"core") tick(5)
    assert(has(exp.guild.db.ROSTERS[ooM].core,META))
end
print("Teams: a changed rank clears rosters and coming events, history and guild events stay OK")

-- Signing up for another team's open event makes a guest; an unread rank decides nothing.
do
    active=gm
    local saved=gm.guild.members[META].rankName
    gm.guild.members[META].rankName=nil
    assert(not gm.guild.team(META) and not gm.guild.leftRoster(gm.guild.db.ROSTERS[expo],META))
    gm.guild.members[META].rankName=saved
    active=meta meta.guild.rsvp({id=evX},"Confirmed") tick(4)
    active=gm
    assert(not gm.guild.leftEvent(evX,gm.guild.db.EVENTS[evX],META))
    assert(shownEvents(meta):find("Expo raid",1,true))
end

-- The leader's own move: confirmation window, invites stop, the roster stays for a new owner.
do
    active=lead
    local own=roster(lead,"Lena team",{LEAD},M)
    local ev=event(lead,own,"Lena raid",{LEAD})
    lead.guild.invites.start(ev) tick(2)
    assert(gm.guild.db.EVENTS["i:"..ev].active)
    active=lead lead.guild.chooseTeam(X) tick(45)
    active=gm
    assert(gm.guild.db.EVENTS["i:"..ev].active==false)
    local r=gm.guild.db.ROSTERS[own]
    assert(not r.deleted and r.owner==LEAD and not has(r.core,LEAD))
    active=lead assert(not lead.guild.manages(lead.guild.db.ROSTERS[own]))
    active=gm
    local v=gm.guild.copy(r) v.owner=GM
    assert(gm.guild.put("ROSTERS",own,v,"ROSTER_UPD")) tick(3)
    assert(exp.guild.db.ROSTERS[own].owner==GM)
end
print("Teams: sign-up as a guest, unread rank, a leader who leaves OK")

-- Ranks: one renamed, one inserted, one gone.
do
    ranks[5]="Explorers" scan() tick(2)
    active=meta
    assert(meta.guild.teamName(X)=="Explorers" and meta.guild.team(EXP)==X)
    ranks={"Guild Master","Officer","Raid Lead","Trial","Out of Meta","Expedition","Social"}
    rankOf[META],rankOf[EXP]=4,5
    scan() tick(2)
    assert(meta.guild.team(META)==M and meta.guild.team(EXP)==X and meta.guild.teamName(X)=="Expedition")
    ranks={"Guild Master","Officer","Raid Lead","Trial","Out of Meta","Social"}
    rankOf[EXP]=5 scan() tick(2)
    active=meta
    local team for _,t in ipairs(meta.guild.teams()) do if t.id==X then team=t end end
    assert(team.missing and not meta.guild.team(EXP))
    tick(40)
    assert(has(gm.guild.db.ROSTERS[expo].core,EXP),"a lost rank throws nobody out")
    active=off
    assert(off.guild.saveTeams({["Out of Meta"]=true,["Social"]=true},{["Raid Lead"]=true},{[X]="Social"})) tick(4)
    assert(meta.guild.team(EXP)==X and meta.guild.teamName(X)=="Social")
end
print("Teams: renamed, inserted and lost ranks OK")

-- A newcomer gets officers, teams, leaders and rosters in one sync, from an officer.
do
    local new="Nina Newcomer"
    people[#people+1]={new,4} rankOf[new]=4
    scan()
    local c=client(new)
    active=c c.guild.events.PLAYER_ENTERING_WORLD()
    tick(40)
    active=c
    local g=c.guild
    assert(#g.teams()==2 and g.role(LEAD)=="Raid Leader" and g.team(new)==M)
    assert(g.db.ROSTERS[expo] and g.db.ROSTERS[ooM] and g.db.EVENTS[evM])
    -- A raider cannot vouch for a list of teams: leader ranks are rights.
    local forged=g.copy(g.db.ROSTERS.teams)
    forged.leaders={{rank="Out of Meta",index=5}}
    forged.rev,forged.by=GetServerTime()*1000+900000,META
    active=meta
    meta.guild.message({c="ROSTER_UPD",d="ROSTERS",k="teams",v=forged}) tick(3)
    assert(g.role(META)=="Raider" and gm.guild.role(META)=="Raider")
end
print("Teams: a newcomer's first sync and a forged list OK")

-- Loot of a team event led by another leader or officer of the guild.
do
    active=gm
    local rid=roster(gm,"Loot team",{META},M)
    local now=GetServerTime()
    local ev=event(gm,rid,"Loot raid",{META,OFF},{startTs=now-60,endTs=now+3600,raid="Onyxia's Lair",size=40,team=nil})
    tick(3)
    active=lead lead.guild.chooseTeam(M) tick(4)
    local function run(players)
        active=lead
        lead.guild.recordRun({lockID="0-7",started=now,raid="Onyxia's Lair",bosses={{name="Onyxia",players=players,
            at=now,distributed=true,guildKey=lead.guild.key,drops={}}}})
        tick(23)
        return gm.guild.db.EVENTS["l:"..ev]
    end
    assert(not run({[LEAD]="MAGE",["Some Stranger"]="MAGE",[EXP]="MAGE"}),"another raid of the same evening")
    assert(run({[LEAD]="MAGE",[META]="MAGE",[OFF]="MAGE"}).run.lockID=="0-7")
end
print("Teams: loot of a team event led by another leader OK")

-- The window: switcher, the list of members, forms and the officer's window.
do
    local function all(surface,out)
        out=out or {}
        for _,pool in pairs(surface.pool) do for _,w in ipairs(pool) do if w:visible() then out[#out+1]=w end end end
        for _,l in pairs(surface.scrolls or {}) do all(l,out) end
        if surface.pickMenu then all(surface.pickMenu,out) end
        return out
    end
    local function find(surface,label,exact)
        for _,w in ipairs(all(surface)) do
            local t=w.label and w.label:GetText() or w.GetText and w:GetText()
            if type(t)=="string" and (t==label or not exact and t:find(label,1,true)) then return w end
        end
    end
    local function click(surface,label)
        local w=assert(find(surface,label,true),"no "..label)
        w.scripts.OnClick(w,"LeftButton")
    end
    local function open(c,section)
        active=c
        if not c.mainVisible() then c.toggle() end
        c.hub.close() c.hub.go(section) c.hub.flush()
    end
    open(meta,2)
    local H=meta.hub
    assert(find(H.body,"Meta one") and not find(H.body,"Expo one"))
    -- The rank badge in the header carries the same words but does nothing.
    local function switch(h)
        for _,w in ipairs(all(h.shell)) do if w.action==h.teamWindow then return w end end
    end
    assert(switch(H).label:GetText()=="Out of Meta","the switch in the menu")
    -- "Show only <my team>" stands first and filters the member list.
    local only,other=find(H.body,"Show only Out of Meta",true),find(H.body,"Show players without the addon",true)
    assert(only and other)
    assert(find(H.body.scrolls.guild,EXP),"off: everyone")
    only.scripts.OnClick(only) H.flush()
    assert(find(H.body.scrolls.guild,META) and not find(H.body.scrolls.guild,EXP) and not find(H.body.scrolls.guild,GM))
    only=find(H.body,"Show only Out of Meta",true)
    only.scripts.OnClick(only) H.flush()
    assert(find(H.body.scrolls.guild,EXP))
    -- Another team through the menu.
    switch(H).scripts.OnClick(switch(H),"LeftButton")
    assert(find(H.dialog,"Set by your guild rank.",true))
    click(H.dialog.scrolls.viewteam,"All teams") H.flush()
    assert(find(H.body,"Expo one"))
    meta.guild.viewTeam=nil
    assert(not find(H.body,"Edit roster"),"a Raider edits nothing")
    open(meta,3) open(meta,9) open(meta,7)
    assert(not find(H.body,"Guild teams"))

    -- A player without a team rank chooses, and confirms a change.
    open(lead,2)
    H=lead.hub
    H.teamWindow()
    click(H.dialog.scrolls.myteam,"Social")
    assert(lead.guild.team(LEAD)==M,"asks first")
    click(H.dialog,"Cancel")
    assert(lead.guild.team(LEAD)==M)
    click(H.dialog.scrolls.myteam,"Social") click(H.dialog,"Move")
    assert(lead.guild.team(LEAD)==X)

    -- The officer's forms.
    open(gm,2)
    H=gm.hub
    gm.guild.openRoster(expo) H.flush()
    click(H.body,"Edit roster")
    assert(find(H.dialog,"Social",true),"the roster's team is shown")
    click(H.dialog,"Social")
    click(H.dialog.pickMenu.scrolls.options,"Out of Meta")
    click(H.dialog,"Save") tick(5)
    local r=meta.guild.db.ROSTERS[expo]
    assert(r.team==M and has(r.core,EXP) and r.guests[EXP]==X,"a change of team keeps the people")
    assert(meta.guild.db.EVENTS[evX].invites[EXP] and meta.guild.db.EVENTS[evX].guests[EXP]==X)
    open(gm,7)
    click(H.body.scrolls.settings,"Guild teams")
    local list=H.dialog.scrolls.ranks
    assert(find(list,"Social",true) and find(list,"Trial",true))
    click(H.dialog,"Save") tick(3)
    assert(#meta.guild.teams()==2 and meta.guild.team(EXP)==X)
    -- Somebody else saved while this window was open.
    H.guildTeams()
    active=off off.guild.saveTeams({["Out of Meta"]=true},{["Raid Lead"]=true}) tick(3)
    active=gm click(H.dialog,"Save")
    assert(#gm.guild.teams()==1 and H.overlay.frame:IsShown(),"does not overwrite another officer")
    H.close()
    -- An event of a team's roster is opened for the whole guild; a guest typed in stays a guest.
    gm.guild.openRoster(ooM) H.flush()
    click(H.body,"Create event")
    local d=H.dialog
    if not d.raidPicker.label:GetText():find("%u") or d.raidPicker.label:GetText()=="Select a raid" then
        d.raidPicker.scripts.OnClick(d.raidPicker,"LeftButton")
        local pick=all(d.raidMenu.scrolls.raids)[1]
        pick.scripts.OnClick(pick,"LeftButton")
    end
    d.pool.field[1]:SetText("Open night")
    click(d,"For the whole guild")
    click(d,"Create event and notify players") tick(4)
    local made
    for _,v in pairs(exp.guild.db.EVENTS) do if v.title=="Open night" then made=v end end
    assert(made and made.team=="guild" and made.roster==ooM)
    open(gm,3)
    for _,lang in ipairs({"uk","en"}) do each(function(c) c.language=lang end) open(gm,2) open(meta,7) end
    -- No teams again: everything is as before.
    active=off off.guild.saveTeams({},{}) tick(3)
    open(meta,2)
    assert(not find(meta.hub.body,"Show only") and not switch(meta.hub))
    assert(shownRosters(meta)==shownRosters(gm))
end
print("Teams: switcher, member filter, choice, roster form and officer window OK")

-- Transfer ownership: a raid leader hands a roster and its coming events to another one.
do
    for _,c in ipairs(clients) do c.language="en" end
    active=off
    for _,n in ipairs({LEAD,META}) do assert(off.guild.put("ROSTERS","@"..n,{role="Raid Leader"},"ROSTER_UPD")) end
    tick(3)
    local id=roster(lead,"Handover",{LEAD,META,EXP})
    local now=GetServerTime()
    local soon=event(lead,id,"Soon",{LEAD,META},{startTs=now+3600,endTs=now+7200})
    local done=event(lead,id,"Done",{LEAD},{startTs=now-7200,endTs=now-3600})
    tick(5)
    active=exp
    assert(not exp.guild.transfer(id,META),"a raider cannot give it away")
    active=meta
    assert(not meta.guild.transfer(id,META),"another raid leader cannot take it")
    active=lead
    assert(not lead.guild.transfer(id,EXP),"a raider cannot receive it")
    assert(lead.guild.transfer(id,META))
    tick(8)
    each(function(c,g)
        active=c
        assert(g.db.ROSTERS[id].owner==META,c.name)
        assert(g.db.EVENTS[soon].owner==META and g.db.EVENTS[done].owner==LEAD,c.name)
        assert(g.db.EVENTS["r:"..soon..":"..LEAD].status=="Confirmed",c.name)
    end)
    active=meta
    assert(meta.guild.manages(meta.guild.db.ROSTERS[id]) and meta.guild.manages(meta.guild.db.EVENTS[soon]))
    active=lead
    assert(not lead.guild.manages(lead.guild.db.ROSTERS[id]) and not lead.guild.transfer(id,LEAD))
    active=meta
    assert(meta.guild.put("EVENTS",soon,meta.guild.db.EVENTS[soon],"EVENT_UPD"),"the new leader edits the event")
end
print("Teams: a roster and its coming events are handed to another raid leader OK")
