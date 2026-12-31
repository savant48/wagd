local _,F=...
local G,H,T=F.guild,F.hub,F.T
local function sorted(t)
    local a={}
    for k in pairs(t) do a[#a+1]=k end
    table.sort(a)
    return a
end
G.sorted=sorted
function G.person(n)
    local m=G.members[n] or {}
    local v=F.db[n] or {}
    -- Another player's text: keep it on one line and out of the client's escape codes.
    local note=type(v.note)=="string" and v.note:sub(1,240):gsub("[%z\1-\31\127]"," "):gsub("|","||") or ""
    local class=m.class or v.class or "UNKNOWN"
    local main,unsure=F.spec.of(class,v.main)
    return {name=n,note=note~="" and note or nil,main=main,unsure=unsure,off=H.roleStyle(v.off) and v.off,
        classID=class,online=m.online,jobs={},spec=G.role(n)}
end
-- The place of a player in a roster's Core. "roles" is optional and names only those put
-- there by another role than their profile's; anything unreadable in it means the profile.
function G.rosterRole(r,n)
    local role=type(r.roles)=="table" and r.roles[n]
    return role~="off" and H.roleStyle(role) and role or G.person(n).main
end
-- A roster does not change in a fight. The event comes before the game's own answer turns.
local fighting=false
function G.fighting() return fighting or InCombatLockdown and InCombatLockdown() and true or false end
function G.setFighting(on) fighting=on end
function G.view()
    local db=G.db
    local s={people={},groups={},events={},lockouts={},mine={},index={}}
    local function person(n)
        if s.index[n] then return s.index[n] end
        s.people[#s.people+1]=G.person(n)
        s.index[n]=#s.people
        return #s.people
    end
    person(F.name)
    for _,n in ipairs(sorted(G.members)) do person(n) end
    for main,others in pairs(G.alts()) do
        for _,name in ipairs(others) do
            if s.index[name] then s.people[s.index[name]].altOf=main end
        end
    end
    -- Rosters of the shown team first, `shown` of them; the rest only name an event.
    local idx,ordered,rest={},{},{}
    for _,id in ipairs(sorted(db.ROSTERS)) do
        local a=db.ROSTERS[id]
        if not a.deleted and a.core then
            local list=G.teamShown(G.validTeam(a.team)) and ordered or rest
            list[#list+1]=id
        end
    end
    s.shown=#ordered
    for _,id in ipairs(rest) do ordered[#ordered+1]=id end
    for _,id in ipairs(ordered) do
        local a=db.ROSTERS[id]
        do
            local g={id=id,core={},bench={},leader=person(a.owner),size=a.size,name=a.name,team=G.validTeam(a.team),schedule=a.schedule,
                progress=G.progress(id),roles={}}
            for _,key in ipairs({"core","bench"}) do
                for _,n in ipairs(a[key]) do
                    if G.members[n] and not G.leftRoster(a,n) then
                        local p=person(n)
                        table.insert(g[key],p)
                        g.roles[p]=G.rosterRole(a,n)
                    end
                end
            end
            s.groups[#s.groups+1]=g
            idx[id]=#s.groups
        end
    end
    local offers=G.offers()
    for id,v in pairs(db.EVENTS) do
        local orphan=G.orphan(v)
        if not v.deleted and v.startTs and (idx[v.roster] or v.auto or orphan) and G.eventShown(id,v) then
            local t=date("*t",v.startTs)
            local e={id=id,group=idx[v.roster],orphan=orphan or nil,title=G.plain(v.title),day=t.day,month=t.month,year=t.year,raid=v.raid,
                time=date("%H:%M",v.startTs).."–"..date("%H:%M",v.endTs),size=v.size,sign={},comment=G.plain(v.comment),
                owner=person(v.owner),auto=v.auto}
            local came={}
            local loot,unconfirmed=G.eventLoot(id,offers)
            if loot then
                e.loot,e.unconfirmed=loot,unconfirmed
                e.lockID=e.loot.lockID
                e.lock="Raid ID #"..e.lockID
                local present,rows={},{}
                for index,boss in ipairs(e.loot.bosses) do
                    for n in pairs(boss.players or {}) do
                        present[n]=present[n] or {}
                        came[n]=true
                        present[n][index]=true
                    end
                end
                for _,n in ipairs(sorted(present)) do
                    local p=person(n)
                    rows[#rows+1]={p,s.people[p].main,present[n]}
                end
                if #rows>0 then e.present=rows end
            end
            local marks=(db.EVENTS["n:"..id] or {}).marks or {}
            local function add(n,r,out)
                local a=db.EVENTS["r:"..id..":"..n]
                local p=s.people[person(n)]
                local status=a and a.status or (n==v.owner and not v.auto and "Confirmed" or "Pending")
                -- No answer, but on a boss of the raid; accepted, but on none of them.
                if status=="Pending" and came[n] then status="Showed up"
                elseif status=="Confirmed" and loot and not came[n] then status=marks[n] or status end
                e.sign[#e.sign+1]={name=n,classID=p.classID,player=s.index[n],role=r or a and a.role or p.main,
                    status=status,origin=out and "OUTSIDE" or "CORE"}
            end
            for _,n in ipairs(sorted(v.invites)) do if not G.leftEvent(id,v,n) then add(n,v.invites[n]) end end
            local roster=not orphan and db.ROSTERS[v.roster or ""] or nil
            local members={}
            if roster then
                for _,list in ipairs({roster.core or {},roster.bench or {}}) do
                    for _,name in ipairs(list) do if not G.leftRoster(roster,name) then members[name]=true end end
                end
            end
            for _,a in pairs(db.EVENTS) do
                if a.event==id and a.player and not v.invites[a.player] and a.status=="Confirmed"
                    and not G.leftEvent(id,v,a.player) then
                    add(a.player,nil,not members[a.player])
                end
            end
            -- Nobody signed up for an automatic event: it lists who was there.
            if v.auto then
                for _,n in ipairs(sorted(came)) do
                    if not v.invites[n] and not db.EVENTS["r:"..id..":"..n] then add(n,nil,roster and not members[n]) end
                end
            end
            s.events[#s.events+1]=e
        end
    end
    table.sort(s.events,function(a,b)
        local x,y=db.EVENTS[a.id].startTs,db.EVENTS[b.id].startTs
        if x~=y then return x<y end
        return a.id<b.id
    end)
    return s
end
-- Logs of players without rights, by event.
function G.offers()
    local list={}
    for _,v in pairs(G.db.EVENTS) do
        if v.author and v.run then
            local id=G.db.EVENTS[v.event] and v.event or G.offerEvent(v)
            list[id]=list[id] or {}
            table.insert(list[id],v)
        end
    end
    for _,l in pairs(list) do table.sort(l,function(a,b) return a.author<b.author end) end
    return list
end
local function sameLoot(a,b)
    local function text(boss)
        local t={}
        for _,d in ipairs(boss.drops) do t[#t+1]=d.id..":"..(d.winner or "") end
        table.sort(t)
        return table.concat(t,";")
    end
    return F.Loot.sameKill(a,b) and text(a)==text(b)
end
G.sameLoot=sameLoot
-- The history of an event: the record of a raid leader or an officer, and what two players
-- saw alike. The rest is shown only to those who can confirm it; the second result says so.
function G.eventLoot(id,offers,agreed)
    local saved=G.db.EVENTS["l:"..id]
    saved=saved and saved.run
    local list=(offers or G.offers())[id]
    if not list then return saved end
    local run,extra,waiting=saved,{},false
    local lock,raid,started=saved and saved.lockID,nil,nil
    local function known(boss)
        for _,b in ipairs(saved and saved.bosses or {}) do if F.Loot.sameKill(b,boss) then return true end end
        for _,b in ipairs(extra) do if F.Loot.sameKill(b,boss) then return true end end
    end
    local function each(fn)
        for _,v in ipairs(list) do
            if not lock or v.run.lockID==lock then for _,boss in ipairs(v.run.bosses) do fn(v,boss) end end
        end
    end
    local function take(v,boss)
        lock,raid,started=v.run.lockID,v.run.raid,v.run.started
        extra[#extra+1]=boss
    end
    each(function(v,boss)
        if known(boss) then return end
        for _,w in ipairs(list) do
            if w.author~=v.author and w.run.lockID==v.run.lockID then
                for _,b in ipairs(w.run.bosses) do if sameLoot(boss,b) then return take(v,boss) end end
            end
        end
    end)
    if not agreed and G.edit() then
        each(function(v,boss) if not known(boss) then waiting=true take(v,boss) end end)
    end
    if #extra==0 then return saved end
    run={lockID=lock,raid=saved and saved.raid or raid,started=saved and saved.started or started,bosses=extra}
    for _,b in ipairs(saved and saved.bosses or {}) do extra[#extra+1]=b end
    table.sort(extra,function(a,b) return a.at<b.at end)
    return run,waiting
end
-- Bosses of the raid this kill list covers. Catalog names count; so does any other
-- real encounter, but not a boss only guessed from loot (trash, a chest).
local function bossesDown(run)
    local listed,total,seen,n={},0,{},0
    for _,raid in ipairs(F.raids) do
        if raid.name==F.Loot.raidName(run.raid) then
            for _,boss in ipairs(raid.bosses) do
                if not boss.group then listed[boss.name],total=true,total+1 end
            end
        end
    end
    for _,boss in ipairs(run.bosses or {}) do
        local name=F.encounters[boss.id] or boss.name
        if not seen[name] and (listed[name] or boss.id and not boss.inferred) then
            seen[name],n=true,n+1
        end
    end
    return math.min(n,total)
end
-- A roster's best night in each raid. Old events are pruned after a month, so the
-- numbers are also kept on the roster record, which every version copies as it is.
function G.progress(id)
    local best={}
    local roster=id and G.db.ROSTERS[id]
    if not roster then return best end
    for raid,n in pairs(type(roster.progress)=="table" and roster.progress or {}) do
        if type(n)=="number" then best[raid]=n end
    end
    -- One Raid ID played on several evenings is one lockout.
    local locks,offers={},G.offers()
    for key,v in pairs(G.db.EVENTS) do
        local loot=v.roster==id and not v.deleted and v.startTs and G.eventLoot(key,offers,true)
        if loot and loot.raid then
            local raid=F.Loot.raidName(loot.raid)
            local lock=raid.."/"..tostring(loot.lockID)
            locks[lock]=locks[lock] or {raid=raid,bosses={}}
            for _,b in ipairs(loot.bosses) do table.insert(locks[lock].bosses,b) end
        end
    end
    for _,lock in pairs(locks) do
        local n=bossesDown(lock)
        if n>(best[lock.raid] or 0) then best[lock.raid]=n end
    end
    return best
end
function G.keepProgress(id)
    local roster=id and G.db.ROSTERS[id]
    if not roster or roster.deleted or not G.manages(roster) then return end
    local best,stored=G.progress(id),type(roster.progress)=="table" and roster.progress or {}
    for raid,n in pairs(best) do
        if n>(tonumber(stored[raid]) or 0) then
            local r=G.copy(roster)
            r.progress=best
            return G.put("ROSTERS",id,r,"ROSTER_UPD",3)
        end
    end
end
-- dest: "core", "bench", or nil to remove. role: the place in Core; without it a player keeps
-- the one they had in this roster. Core may hold more players than the raid size.
function G.move(id,name,dest,role)
    local r=G.db.ROSTERS[id]
    if not r or r.deleted or G.fighting() then return end
    r=G.pruneRoster(r)
    local from
    for _,key in ipairs({"core","bench"}) do
        for _,n in ipairs(r[key]) do if n==name then from=from or key end end
    end
    if from==dest and (not dest or not role or role==G.rosterRole(r,name)) then return end
    if from~=dest then
        for _,key in ipairs({"core","bench"}) do
            for i=#r[key],1,-1 do if r[key][i]==name then table.remove(r[key],i) end end
        end
        if dest then table.insert(r[dest],name) end
    end
    if role or not dest then
        r.roles=r.roles or {}
        r.roles[name]=dest and role~=G.person(name).main and role or nil
        if not next(r.roles) then r.roles=nil end
    end
    G.welcome(r,dest and G.validTeam(r.team),name)
    local best=G.progress(id)
    if next(best) then r.progress=best end
    G.put("ROSTERS",id,r,"ROSTER_UPD",3)
end
-- From one roster into another: two ordinary records. The new place comes first, so a
-- change that is refused leaves the player where they were.
function G.shift(from,to,name,dest,role)
    local r=G.db.ROSTERS[to]
    if from==to or not r or r.deleted or G.fighting() then return end
    G.move(to,name,dest,role)
    for _,n in ipairs(G.db.ROSTERS[to][dest]) do
        if n==name then return G.move(from,name) end
    end
end
-- Who may give a roster away: an officer, or the raid leader who owns it.
function G.transferable(r) return G.admin(F.name) or r.owner==F.name and G.edit(r.owner) end
-- Who may receive it: officers and raid leaders; a team's roster goes to nobody of another team.
function G.heir(r,n)
    if n==r.owner or not G.members[n] or not G.edit(nil,n) then return false end
    local team,own=G.validTeam(r.team),G.team(n)
    return G.admin(n) or not team or not own or own==team
end
function G.transfer(id,name)
    local r=G.db.ROSTERS[id]
    if not r or r.deleted or not G.transferable(r) or not G.heir(r,name) then return end
    local old,now=r.owner,GetServerTime()
    -- Its events that have not ended go along, or the new leader could not change them.
    -- They are sent before the roster: a client that lacks one judges it by the old owner.
    for _,eid in ipairs(G.sorted(G.db.EVENTS)) do
        local v=G.db.EVENTS[eid]
        if v.roster==id and v.owner==old and v.startTs and not v.deleted and not v.auto and v.endTs>now then
            local ev=G.copy(v)
            ev.owner=name
            ev.invites[name]=ev.invites[name] or G.person(name).main
            G.welcome(ev,G.eventTeam(ev),name)
            -- An owner counts as coming without an answer: keep that for the one handing over.
            if old==F.name and not G.raidStarted(ev) and not G.db.EVENTS["r:"..eid..":"..old] then
                G.rsvp({id=eid},"Confirmed")
            end
            G.put("EVENTS",eid,ev,"EVENT_UPD")
        end
    end
    r=G.pruneRoster(r)
    r.owner=name
    local best=G.progress(id)
    if next(best) then r.progress=best end
    return G.put("ROSTERS",id,r,"ROSTER_UPD",3)
end
function G.raidStarted(v) return v and v.startTs and GetServerTime()>=v.startTs or false end
-- A raid whose roster was deleted: it stays for its loot and attendance.
function G.orphan(v)
    local r=not v.auto and G.db.ROSTERS[v.roster or ""]
    return r and r.deleted or false
end
function G.rsvp(e,status)
    local v=G.db.EVENTS[e.id]
    if not v or v.deleted then F.say(F.T("This event was deleted.")) G.refresh() return end
    if G.raidStarted(v) then F.say(F.T("The raid has started: answers are closed.")) G.refresh() return end
    G.put("EVENTS","r:"..e.id..":"..F.name,{event=e.id,ts=v.startTs,player=F.name,role=v.invites[F.name] or H.main,status=status,
        team=G.team(F.name)},"EVENT_RSVP",1.5)
end
function G.confirm(text,fn)
    local s=H.modal(420,136,text)
    s:button(28,76,170,32,T("Cancel"),H.close)
    s:button(222,76,170,32,T("Confirm"),function() H.close() fn() end,"bad")
end
function G.manage(s)
    if not G.admin(F.name) then return end
    local list=s:scroll("rights",0,53,s.w,s.h-58)
    local y=0
    -- Narrow panels put the role buttons on a line of their own.
    local wide=list.w>=905
    local height=wide and 35 or 66
    for _,n in ipairs(sorted(G.members)) do
        local role=G.role(n)
        list:box(0,y,list.w,height)
        list:label(10,y,300,35,H.nick(n),H.white,12,true)
        list:label(319,y,140,35,T(role),H.gold)
        if role~="Guild Master" and (G.role(F.name)=="Guild Master" or role~="Officer") then
            for i,r in ipairs({"Raider","Raid Leader","Officer"}) do
                if i<3 or G.role(F.name)=="Guild Master" then
                    list:button((wide and 470 or 10)+(i-1)*145,y+(wide and 4 or 34),139,27,T(r),function()
                        G.put("ROSTERS","@"..n,{role=r},"ROSTER_UPD")
                    end,r==role and "on" or "plain")
                end
            end
        end
        y=y+height+4
    end
    list:finish(y)
end
-- Officers and the Guild Master pick raid leaders from the whole guild roster.
-- Only a role record is written, so the member does not need the addon yet.
function G.raidLeaders()
    if not G.active() or not G.key or not G.admin(F.name) then return end
    local m=H.modal(500,420,T("Raid leaders"))
    -- A guild window that hides offline members also hides them from the roster.
    -- Show them while the list is open, then put the player's choice back.
    local hidden=GetGuildRosterShowOffline and SetGuildRosterShowOffline and not GetGuildRosterShowOffline()
    local query,fill="",nil
    H.onClose=function()
        G.picker=nil
        if hidden then SetGuildRosterShowOffline(false) end
    end
    if hidden then SetGuildRosterShowOffline(true) G.scan() end
    if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
    local heading=m:label(18,44,464,22,"",H.muted)
    m:box(18,170,464,1,"divider")
    m:label(18,178,464,22,T("Add raid leader"),H.white,13,true)
    local function set(n,role)
        G.put("ROSTERS","@"..n,{role=role},"ROSTER_UPD")
        fill()
    end
    local function row(list,n,y,role,label,variant,nextRole)
        local member=G.members[n]
        local rank=role=="Raider" and member.rankName or T(role)
        list:box(0,y,list.w,30)
        list:label(8,y,214,30,H.nick(n),H.white,12,true):SetAlpha(member.online and 1 or .6)
        list:label(228,y,116,30,rank,role=="Raider" and H.muted or H.gold,11)
        if label then list:button(list.w-100,y+2,96,26,T(label),function() set(n,nextRole) end,variant) end
    end
    fill=function()
        if not G.admin(F.name) then return H.close() end
        local leaders,found={},{}
        local q=query:match("^%s*(.-)%s*$"):lower()
        for _,n in ipairs(sorted(G.members)) do
            if G.role(n)=="Raid Leader" then leaders[#leaders+1]=n end
            if n:lower():find(q,1,true) then found[#found+1]=n end
        end
        heading:SetText(string.format(T("Current raid leaders (%d)"),#leaders))
        local current=m:scroll("leaders",18,68,464,96)
        current:rows(leaders,32,function(n,y) row(current,n,y,"Raid Leader","Remove","plain","Raider") end)
        if #leaders==0 then current:label(8,0,current.w-16,30,T("No raid leaders yet."),H.muted,12) end
        local list=m:scroll("candidates",18,238,464,170)
        list:rows(found,32,function(n,y)
            local role=G.role(n)
            -- Officers and the Guild Master already have every raid leader right.
            row(list,n,y,role,role=="Raider" and "Add","good","Raid Leader")
        end)
        if #found==0 then list:label(8,0,list.w-16,30,T("Nobody found."),H.muted,12) end
    end
    m:search(18,202,464,T("Search the guild..."),query,function(value)
        if value==query then return end
        query=value
        m.scrolls.candidates.offset=0
        fill()
    end)
    G.picker=fill
    fill()
end
-- Seconds a raid log waits for the next item before it is sent.
local SEND=20
local waiting={}
-- What a raid log says, short enough to compare: bosses, items and who has them.
local function digest(run)
    local t={}
    for _,b in ipairs(run.bosses) do
        t[#t+1]=b.name.."@"..b.at
        for _,d in ipairs(b.drops) do t[#t+1]=d.id.."/"..(d.copy or 1).."/"..(d.winner or "") end
    end
    return table.concat(t,";")
end
-- One visit to a raid: a pause this long starts another one under the same Raid ID.
local OUTING=6*3600
local function outings(run)
    local list={}
    for _,boss in ipairs(run.bosses) do
        local part=list[#list]
        if not part or boss.at-part.bosses[#part.bosses].at>=OUTING then
            part={started=run.started,raid=run.raid,lockID=run.lockID,leader=run.leader,bosses={}}
            list[#list+1]=part
        end
        part.bosses[#part.bosses+1]=boss
    end
    return list
end
local function real(run)
    for _,b in ipairs(run.bosses) do if not b.inferred then return true end end
    return false
end
-- The event this Raid ID already belongs to: the link is made once and time no longer matters.
local function linked(run)
    local first,last,found,ts=run.bosses[1].at,run.bosses[#run.bosses].at,nil,nil
    for _,v in pairs(G.db.EVENTS) do
        local event=v.run and G.db.EVENTS[v.event]
        if event and not event.deleted and v.run.lockID==run.lockID and F.Loot.raidName(v.run.raid)==run.raid then
            for _,b in ipairs(v.run.bosses) do
                if b.at>first-OUTING and b.at<last+OUTING then
                    if not found or v.ts>ts then found,ts=v.event,v.ts end
                    break
                end
            end
        end
    end
    return found
end
-- Events the raid can belong to, only the best ones: the leader's own, then the
-- leader's team, then the one with more of these people on its list.
local function candidates(n,run)
    local boss=run.bosses[1]
    local best,list=0,{}
    for key,v in pairs(G.db.EVENTS) do
        local taken=G.db.EVENTS["l:"..key]
        if v.startTs and not v.deleted and F.Loot.raidName(v.raid)==run.raid
            and boss.at>=v.startTs-1800 and boss.at<=v.endTs+5400
            and not (taken and taken.run and taken.run.lockID~=run.lockID) then
            local roster=G.db.ROSTERS[v.roster]
            local team=G.eventTeam(v)
            local own=v.owner==n or roster and roster.owner==n
            local same=team and team==G.team(n)
            local came,all=0,0
            for name in pairs(boss.players) do
                local a=G.db.EVENTS["r:"..key..":"..name]
                all=all+1
                if v.invites[name] or a and a.status=="Confirmed" then came=came+1 end
            end
            local ours=came>0 and came*2>=all
            if own or ours and (not team or same or boss.players[v.owner]) then
                local score=(own and 2000 or 0)+(same and 1000 or 0)+came
                if score>best then best,list=score,{} end
                if score==best then list[#list+1]=key end
            end
        end
    end
    table.sort(list)
    return list
end
-- A pickup raid of a stranger is not the guild's: at least half of it must be.
local function guildRaid(run)
    local here,all=0,0
    for name in pairs(run.bosses[#run.bosses].players) do
        all=all+1
        if G.members[name] then here=here+1 end
    end
    return here*2>=all
end
local function write(id,n,run)
    local event=G.db.EVENTS[id]
    local old=G.db.EVENTS["l:"..id]
    if old and old.run.lockID~=run.lockID then return end
    -- An officer can take over midway through a lockout with a shorter local log.
    if old then
        for _,b in ipairs(G.copy(old.run.bosses)) do
            local twin
            for _,v in ipairs(run.bosses) do if F.Loot.sameKill(v,b) then twin=v break end end
            if twin then
                F.Loot.mergeKill(twin,b)
                if not b.inferred then twin.at=b.at end
            else table.insert(run.bosses,b) end
        end
        table.sort(run.bosses,function(a,b) return a.at<b.at end)
        if digest(old.run)==digest(run) then return old end
    end
    local last=run.bosses[#run.bosses].at
    if event.auto and last>event.endTs and G.canWrite(event.owner,G.eventTeam(event)) then
        local longer=G.copy(event)
        longer.endTs=last+60
        G.put("EVENTS",id,longer,"EVENT_UPD")
    end
    -- Sent once for several items given in a row; the change survives a logout.
    local saved=G.put("EVENTS","l:"..id,{event=id,ts=event.startTs,run=run},"EVENT_RAID_ID_UPD",n==F.name and SEND or nil)
    if saved then G.keepProgress(event.roster) end
    return saved
end
-- What another client sent about a raid, before anything is computed from it.
local function sane(run)
    if type(run.raid)~="string" or not run.bosses[1] then return false end
    for _,b in ipairs(run.bosses) do if type(b.at)~="number" then return false end end
    return true
end
-- The event of a log that names none known here: another one already has this raid, or the
-- only one it fits was planned where the author did not see it. Otherwise its own key.
function G.offerEvent(v)
    if not sane(v.run) then return v.event end
    local id=linked(v.run)
    if id then return id end
    local list=candidates(v.author,v.run)
    return #list==1 and list[1] or v.event
end
-- An event for a raid nobody planned. Its key comes from the Raid ID and the day, so two
-- officers who create it at once make one event.
local function autoKey(run) return "a:"..run.lockID..":"..math.floor(run.bosses[1].at/86400) end
local function createAuto(run,key)
    local first,last=run.bosses[1],run.bosses[#run.bosses]
    local size
    for _,raid in ipairs(F.raids) do if raid.name==run.raid then size=raid.size end end
    if not size then return end
    local best,came,roster=0,run.bosses[1].players,nil
    for _,id in ipairs(sorted(G.db.ROSTERS)) do
        local r=G.db.ROSTERS[id]
        if not r.deleted and r.core and G.canWrite(r.owner,G.validTeam(r.team)) then
            local here,all=0,0
            for _,list in ipairs({r.core,r.bench}) do
                for _,name in ipairs(list) do if came[name] then here=here+1 end end
            end
            for _ in pairs(came) do all=all+1 end
            if here*2>=all and here>best then best,roster=here,id end
        end
    end
    local id=key or autoKey(run)
    local start=run.started
    if start>first.at or first.at-start>3*3600 then start=first.at end
    local saved=G.put("EVENTS",id,{owner=F.name,roster=roster,team=not roster and "guild" or nil,raid=run.raid,size=size,title=run.raid,
        startTs=start,endTs=math.max(last.at,start)+60,invites={},auto=true},"EVENT_CREATE")
    return saved and id
end
-- n: who led the raid. Returns the record of the latest visit, if there is an event for it.
-- source: the log on this client; over: the raid has ended, so a missing event is created.
local function attach(n,run,source,over)
    local saved
    if #run.bosses==0 then return end
    run.raid=F.Loot.raidName(run.raid)
    if not G.members[n] and not guildRaid(run) then return end
    for _,part in ipairs(outings(run)) do
        saved=nil
        local id=linked(part)
        local mine,removed={},false
        for _,b in ipairs(source and source.bosses or {}) do
            if b.at>=part.bosses[1].at-120 and b.at<=part.bosses[#part.bosses].at+120 then
                mine[#mine+1]=b
                local event=b.event and G.db.EVENTS[b.event]
                removed=removed or event and event.deleted
            end
        end
        if not id then
            local list=candidates(n,part)
            if #list==1 then id=list[1]
            elseif #list>1 then
                local known=G.lootChoice and G.lootChoice.run.lockID==part.lockID
                G.lootChoice={n=n,run=part,list=list}
                if not known then F.say("Two events fit this raid. Choose one in Raid Loot.") end
            -- A deleted event stays deleted, and a pickup raid is not the guild's.
            elseif over and not removed and real(part) and guildRaid(part) then id=createAuto(part)
            end
        end
        if id then
            if G.lootChoice and G.lootChoice.run.lockID==part.lockID then G.lootChoice=nil end
            saved=write(id,n,part)
            if saved then for _,b in ipairs(mine) do b.event=id end end
        end
    end
    return saved
end
function G.chooseEvent(id)
    local choice=G.lootChoice
    if not choice then return end
    G.lootChoice=nil
    local event=G.db.EVENTS[id]
    if event and not event.deleted then write(id,choice.n,choice.run) end
    F.refresh()
end
function G.delegate(n,run)
    local unit=F.roster[n] and F.roster[n].unit
    if not unit or not UnitIsGroupLeader(unit) or G.edit(nil,n) then return end
    local rank=0
    for _,name in ipairs(sorted(F.roster)) do
        local member=F.roster[name]
        if member.unit and UnitIsConnected(member.unit) and G.edit(nil,name) then
            rank=rank+1
            if name==F.name then
                if rank==1 then return attach(n,run) end
                local db=G.db
                local snapshot=G.copy(run)
                C_Timer.After(60*(rank-1),function()
                    local leader=F.roster[n] and F.roster[n].unit
                    if G.active() and G.db==db and leader and UnitIsGroupLeader(leader) and G.edit() then
                        attach(n,snapshot)
                    end
                end)
                return
            end
        end
    end
end
local function raidLeader()
    for name,m in pairs(F.roster) do if m.unit and UnitIsGroupLeader(m.unit) then return name end end
end
-- The leader's client puts a boss on record from its kill on, and again with every item given.
-- Raid leaders and officers in the raid keep the same log: the leader may have no addon.
function G.finish(b,run)
    run=run or F.Loot.run
    if not b or not run or not G.active() or not G.key or not F.raiding() then return end
    b.distributed,b.guildKey=true,G.key
    run.leader=raidLeader() or run.leader
    if not G.edit() then run.offer=true end
    if not UnitIsGroupLeader("player") and not G.edit() then return end
    G.recordRun(run)
end
local function logOf(run)
    local out={started=run.started,raid=F.Loot.raidName(run.raid,run.map),lockID=run.lockID,leader=run.leader,bosses={}}
    for _,boss in ipairs(run.bosses) do
        if boss.distributed and boss.guildKey==G.key then
            local b=G.copy(boss)
            b.guids,b.event=nil,nil
            for _,d in ipairs(b.drops) do d.corpse=nil end
            out.bosses[#out.bosses+1]=b
        end
    end
    return out
end
function G.recordRun(run)
    if not run or not G.key then return end
    if F.preview then return end
    if not UnitIsGroupLeader("player") and not G.edit() then run.awaitingID=nil return end
    run.unsent=true
    if not run.lockID then
        if not run.awaitingID then run.awaitingID=true if RequestRaidInfo then RequestRaidInfo() end end
        return
    end
    run.awaitingID=nil
    local out=logOf(run)
    if #out.bosses==0 then run.unsent=nil return end
    local leading=UnitIsGroupLeader("player") or not F.raiding()
    if leading and G.edit() then
        local saved=attach(F.name,out,run)
        run.unsent=not saved or nil
        if saved then return saved end
    end
    if waiting[run] then return end
    waiting[run]=true
    -- Without rights the log goes to an officer in the raid, once for several items in a row.
    -- Without the leader's log the first officer writes, the next ones only what is missing.
    local delay=SEND
    if G.edit() then
        delay=45
        for _,name in ipairs(sorted(F.roster)) do
            if name==F.name then break end
            local unit=F.roster[name].unit
            if unit and UnitIsConnected(unit) and G.usesAddon(name) and G.edit(nil,name) then delay=delay+60 end
        end
    end
    C_Timer.After(delay,function()
        waiting[run]=nil
        if not G.key or F.preview or not run.unsent then return end
        if not G.edit() then
            run.unsent=nil
            if UnitIsGroupLeader("player") then G.forward(logOf(run)) end
        elseif attach(raidLeader() or run.leader or F.name,logOf(run),run) then run.unsent=nil
        -- No event yet: it may be created during the raid.
        elseif F.Loot.run==run then G.recordRun(run) end
    end)
end

-- The end of a raid -------------------------------------------------------------
-- Every boss is down, the group is gone, or the player has been outside for 20 minutes.
-- A logout counts as leaving, so a raid cut short by it ends at the next login.
local OUTSIDE=1200
local function over(run,cleared)
    local raid
    for _,r in ipairs(F.raids) do if r.name==F.Loot.raidName(run.raid,run.map) then raid=r end end
    if raid and #run.bosses>0 then
        local total=0
        for _,b in ipairs(raid.bosses) do if not b.group then total=total+1 end end
        if bossesDown(run)>=total then return true end
    end
    if cleared then return false end
    return run~=F.Loot.run and run.left and (not F.raiding() or GetServerTime()-run.left>=OUTSIDE) and true or false
end
G.raidOver=over
-- The place of this player among those who could send the same log: the first ones do it at once.
local function turn(run,able)
    local place,last=0,run.bosses[#run.bosses]
    local names={}
    for name in pairs(last.players) do
        if name~=F.name and name~=run.leader and able(name) then names[#names+1]=name end
    end
    if run.leader==F.name then return 0 end
    if run.leader and able(run.leader) then place=1 end
    for _,name in ipairs(names) do if name<F.name then place=place+1 end end
    return place
end
-- A player's log for the guild when no raid leader or officer kept one.
local function offer(run)
    local log=logOf(run)
    if #log.bosses==0 then return true end
    local done=true
    for _,part in ipairs(outings(log)) do
        local id=linked(part)
        if not id then
            local list=candidates(run.leader or F.name,part)
            id=#list==1 and list[1]
        end
        local planned=id and true or false
        if not id and real(part) and guildRaid(part) then
            -- No event: the log waits under the key of the one an officer's client will make.
            -- Others may have started counting on another day, so theirs comes first.
            local first,last=part.bosses[1].at,part.bosses[#part.bosses].at
            for _,v in pairs(G.db.EVENTS) do
                if v.author and v.run and v.run.lockID==part.lockID and v.run.raid==part.raid and sane(v.run)
                    and v.run.bosses[1].at<last+OUTING and v.run.bosses[#v.run.bosses].at>first-OUTING
                    and (not id or v.event<id) then id=v.event end
            end
            id=id or autoKey(part)
            if G.db.EVENTS[id] and G.db.EVENTS[id].deleted then id=nil end
        end
        F.log("SYNC","raid log for the guild",part.raid,part.lockID,not id and "no event for it" or planned and "to its event" or "no event yet: an officer's addon makes it")
        if id and (not planned or G.members[run.leader or F.name] or guildRaid(part)) then
            -- Bosses the guild already has, or that two others reported alike, need no third copy.
            local missing={started=part.started,raid=part.raid,lockID=part.lockID,bosses={}}
            local known=G.eventLoot(id,nil,true)
            for _,b in ipairs(part.bosses) do
                local found
                for _,v in ipairs(known and known.lockID==part.lockID and known.bosses or {}) do
                    if F.Loot.sameKill(v,b) then found=true end
                end
                if not found and not b.inferred then
                    for _,d in ipairs(b.drops) do
                        d.log={}
                        d.rows=d.winner and {[d.winner]=d.rows[d.winner]} or {}
                    end
                    missing.bosses[#missing.bosses+1]=b
                end
            end
            local key="p:"..id..":"..F.name
            local old=G.db.EVENTS[key]
            if #missing.bosses>0 and not (known and known.lockID~=part.lockID)
                and not (old and digest(old.run)==digest(missing)) then
                if not G.put("EVENTS",key,{event=id,ts=planned and G.db.EVENTS[id].startTs or part.bosses[1].at,author=F.name,run=missing},"EVENT_RAID_ID_UPD") then done=false end
            end
        end
    end
    return done
end
-- An officer accepts what only one player has recorded.
function G.confirmLoot(id)
    if not G.edit() then return end
    local run,unconfirmed=G.eventLoot(id)
    if not run or not unconfirmed then return end
    return write(id,F.name,G.copy(run))
end
-- A raid leader or an officer puts another recipient on record. A later award wins every
-- merge, so logs that arrive afterwards do not undo it.
function G.correctLoot(id,boss,drop,name)
    if not G.edit() or not G.db.EVENTS[id] then return end
    local run=G.copy(G.eventLoot(id))
    for _,b in ipairs(run and run.bosses or {}) do
        if b.at==boss.at and b.name==boss.name then
            for _,d in ipairs(b.drops) do
                if d.id==drop.id and (d.copy or 1)==(drop.copy or 1) and d.winner~=name then
                    local was=d.winner
                    d.winner,d.awarded=name,GetServerTime()
                    d.log=d.log or {}
                    d.log[#d.log+1]={at=d.awarded,winner=name,from=was,by=F.name}
                    if not d.rows[name] then
                        local class=b.players and b.players[name]
                        d.rows[name]={name=name,class=type(class)=="string" and class or nil,gear={0,0}}
                    end
                    if not G.put("EVENTS","l:"..id,{event=id,ts=G.db.EVENTS[id].startTs,run=run},"EVENT_RAID_ID_UPD") then return end
                    F.moveLoot(was,name,d.id)
                    return run
                end
            end
        end
    end
end
-- A guild raid without an event, a raid leader or an officer: the first of them who comes
-- online makes the event from what the players sent. Being in that raid is not needed.
local seen={}
local function adopt()
    local now,place=GetServerTime(),nil
    for id,list in pairs(G.offers()) do
        local run
        for _,v in ipairs(not G.db.EVENTS[id] and id:sub(1,2)=="a:" and list or {}) do
            local r=v.run
            if sane(r) and id:sub(1,#tostring(r.lockID)+3)=="a:"..tostring(r.lockID)..":" and guildRaid(r) and real(r)
                and now-r.bosses[1].at<2592000 and r.bosses[#r.bosses].at<=now+60 then
                run=run or {lockID=r.lockID,raid=F.Loot.raidName(r.raid),started=r.started,bosses={}}
                if r.lockID==run.lockID and F.Loot.raidName(r.raid)==run.raid then
                    run.started=math.min(run.started,r.started)
                    for _,b in ipairs(r.bosses) do run.bosses[#run.bosses+1]=b end
                end
            end
        end
        if run then
            if not place then
                place=0
                for n,m in pairs(G.members) do
                    if n<F.name and m.online and G.usesAddon(n) and G.edit(nil,n) then place=place+1 end
                end
            end
            seen[id]=seen[id] or now
            -- One of them at a time; an older version does not do it, then the next one does.
            if now-seen[id]>=20+60*place then
                table.sort(run.bosses,function(a,b) return a.at<b.at end)
                local made=createAuto(run,id)
                F.log("SYNC","event from the players' log",run.raid,run.lockID,made and "created" or "not created: unknown raid or no rights")
                seen[id]=made and seen[id] or now+3600
            end
        end
    end
end
local function settleRaids()
    if G.key and F.bonus then F.bonus.migrate() end
    if not G.key or not G.db or F.preview or not F.Loot.history then return end
    -- After login the guild's events come first: the raid may already be recorded.
    if not G.synced and GetTime()<(G.loginAt or 0)+180 then return end
    local now=GetServerTime()
    for _,run in pairs(F.Loot.history) do
        if (run.unsent or run.offer) and run.lockID and #run.bosses>0 and now-run.bosses[#run.bosses].at<2592000 then
            if not over(run) then run.overAt=nil
            else
                run.overAt=run.overAt or now
                local waited=now-run.overAt
                if G.edit() then
                    if run.unsent and waited>=60*turn(run,function(n) return G.usesAddon(n) and G.edit(nil,n) end) then
                        if attach(run.leader or F.name,logOf(run),run,true) then run.unsent=nil end
                    end
                    run.offer=nil
                -- Raid leaders and officers had their chance first.
                elseif run.offer and waited>=120+60*turn(run,G.usesAddon) then
                    if offer(run) then run.offer=nil end
                end
            end
        end
    end
    if G.edit() then adopt() end
end
function G.settleRaids()
    settleRaids()
    if G.key and G.db and not F.preview and (G.synced or GetTime()>=(G.loginAt or 0)+180) then G.absent.check() end
end
