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
    local note=type(v.note)=="string" and v.note:sub(1,240):gsub("%c"," "):gsub("|","||") or ""
    return {name=n,note=note~="" and note or nil,main=H.roleStyle(v.main) and v.main or "RDD",off=H.roleStyle(v.off) and v.off,
        classID=m.class or v.class or "UNKNOWN",online=m.online,jobs={},spec=G.role(n)}
end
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
        if s.index[main] then s.people[s.index[main]].alts=others end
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
                progress=G.progress(id)}
            for _,key in ipairs({"core","bench"}) do
                for _,n in ipairs(a[key]) do if G.members[n] and not G.leftRoster(a,n) then table.insert(g[key],person(n)) end end
            end
            s.groups[#s.groups+1]=g
            idx[id]=#s.groups
        end
    end
    for id,v in pairs(db.EVENTS) do
        if not v.deleted and v.startTs and idx[v.roster] and G.eventShown(id,v) then
            local t=date("*t",v.startTs)
            local e={id=id,group=idx[v.roster],title=v.title,day=t.day,month=t.month,year=t.year,raid=v.raid,
                time=date("%H:%M",v.startTs).."–"..date("%H:%M",v.endTs),size=v.size,sign={},comment=v.comment}
            local loot=db.EVENTS["l:"..id]
            if loot then
                e.loot=loot.run
                e.lockID=e.loot.lockID
                e.lock="Raid ID #"..e.lockID
                local present,rows={},{}
                for _,boss in ipairs(e.loot.bosses) do
                    for n in pairs(boss.players or {}) do
                        present[n]=present[n] or {}
                        table.insert(present[n],boss.name)
                    end
                end
                for _,n in ipairs(sorted(present)) do
                    local p=person(n)
                    rows[#rows+1]={p,s.people[p].main,table.concat(present[n],", ")}
                end
                if #rows>0 then s.lockouts[e.lock]=rows end
            end
            local function add(n,r,out)
                local a=db.EVENTS["r:"..id..":"..n]
                local p=s.people[person(n)]
                local status=a and a.status or (n==v.owner and "Confirmed" or "Pending")
                e.sign[#e.sign+1]={name=n,classID=p.classID,player=s.index[n],role=r or a and a.role or p.main,
                    status=status,origin=out and "OUTSIDE" or "CORE"}
            end
            for _,n in ipairs(sorted(v.invites)) do if not G.leftEvent(id,v,n) then add(n,v.invites[n]) end end
            local roster=db.ROSTERS[v.roster or ""]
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
    for key,v in pairs(G.db.EVENTS) do
        local loot=v.roster==id and not v.deleted and G.db.EVENTS["l:"..key]
        if loot and loot.run and loot.run.raid then
            local n=bossesDown(loot.run)
            local raid=F.Loot.raidName(loot.run.raid)
            if n>(best[raid] or 0) then best[raid]=n end
        end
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
function G.move(id,name,dest)
    local r=G.db.ROSTERS[id]
    if not r or r.deleted then return end
    r=G.pruneRoster(r)
    if dest=="core" and #r.core>=r.size then return end
    for _,key in ipairs({"core","bench"}) do
        for i,n in ipairs(r[key]) do if n==name then table.remove(r[key],i) break end end
    end
    if dest then table.insert(r[dest],name) end
    G.welcome(r,dest and G.validTeam(r.team),name)
    local best=G.progress(id)
    if next(best) then r.progress=best end
    G.put("ROSTERS",id,r,"ROSTER_UPD",3)
end
function G.rsvp(e,status)
    local v=G.db.EVENTS[e.id]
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
            part={started=run.started,raid=run.raid,lockID=run.lockID,bosses={}}
            list[#list+1]=part
        end
        part.bosses[#part.bosses+1]=boss
    end
    return list
end
-- The event this Raid ID already belongs to: the link is made once and time no longer matters.
local function linked(run)
    local first,last,found=run.bosses[1].at,run.bosses[#run.bosses].at,nil
    for _,v in pairs(G.db.EVENTS) do
        local event=v.run and G.db.EVENTS[v.event]
        if event and not event.deleted and v.run.lockID==run.lockID and F.Loot.raidName(v.run.raid)==run.raid then
            for _,b in ipairs(v.run.bosses) do
                if b.at>first-OUTING and b.at<last+OUTING then
                    if not found or v.ts>G.db.EVENTS["l:"..found].ts then found=v.event end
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
    -- Sent once for several items given in a row; the change survives a logout.
    local saved=G.put("EVENTS","l:"..id,{event=id,ts=event.startTs,run=run},"EVENT_RAID_ID_UPD",n==F.name and SEND or nil)
    if saved then G.keepProgress(event.roster) end
    return saved
end
-- n: who led the raid. Returns the record of the latest visit, if there is an event for it.
local function attach(n,run)
    local saved
    if #run.bosses==0 then return end
    run.raid=F.Loot.raidName(run.raid)
    if not G.members[n] and not guildRaid(run) then return end
    for _,part in ipairs(outings(run)) do
        saved=nil
        local id=linked(part)
        if not id then
            local list=candidates(n,part)
            if #list==1 then id=list[1]
            elseif #list>1 then
                local known=G.lootChoice and G.lootChoice.run.lockID==part.lockID
                G.lootChoice={n=n,run=part,list=list}
                if not known then F.say("Two events fit this raid. Choose one in Raid Loot.") end
            end
        end
        if id then
            if G.lootChoice and G.lootChoice.run.lockID==part.lockID then G.lootChoice=nil end
            saved=write(id,n,part)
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
    if not UnitIsGroupLeader("player") and not G.edit() then return end
    b.distributed,b.guildKey=true,G.key
    G.recordRun(run)
end
local function logOf(run)
    local out={started=run.started,raid=F.Loot.raidName(run.raid,run.map),lockID=run.lockID,bosses={}}
    for _,boss in ipairs(run.bosses) do
        if boss.distributed and boss.guildKey==G.key then
            local b=G.copy(boss)
            b.guids=nil
            for _,d in ipairs(b.drops) do d.corpse=nil end
            out.bosses[#out.bosses+1]=b
        end
    end
    return out
end
function G.recordRun(run)
    if not run or not G.key then return end
    run.unsent=true
    if F.preview then return end
    if not run.lockID then
        if not run.awaitingID then run.awaitingID=true if RequestRaidInfo then RequestRaidInfo() end end
        return
    end
    run.awaitingID=nil
    local out=logOf(run)
    if #out.bosses==0 then run.unsent=nil return end
    local leading=UnitIsGroupLeader("player") or not F.raiding()
    if leading and G.edit() then
        local saved=attach(F.name,out)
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
        elseif attach(raidLeader() or F.name,logOf(run)) then run.unsent=nil
        -- No event yet: it may be created during the raid.
        elseif F.Loot.run==run then G.recordRun(run) end
    end)
end
