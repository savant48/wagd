local _,F=...
-- Teams inside a guild. A team is a guild rank that an officer marked as one. All data
-- still travels to the whole guild: a team only decides what a player is shown, and
-- whether a player still belongs to a roster or an event.
local G,H,T=F.guild,F.hub,F.T
local U=F.ui

-- The list lives in ROSTERS, where officer grants, this list, raid leader grants and
-- rosters already have a sending order. `deleted` keeps every roster loop away from it.
local KEY="teams"
G.teamsKey=KEY

local function text(v) return type(v)=="string" and v~="" end
-- { [rank index from 1]=name }, and whether the game named every rank.
function G.ranks()
    local n=GuildControlGetNumRanks and GuildControlGetNumRanks()
    if F.readable(n) and type(n)=="number" and n>0 and GuildControlGetRankName then
        local list={}
        for i=1,n do
            local name=GuildControlGetRankName(i)
            if not F.readable(name) or not text(name) then list=nil break end
            list[i]=name
        end
        if list then return list,true end
    end
    local list={}
    for _,m in pairs(G.members) do if m.rankName then list[m.rank+1]=m.rankName end end
    return list,false
end

function G.validTeams(v)
    if type(v.list)~="table" or type(v.leaders)~="table" or type(v.ranks)~="table" then return false end
    local ids,names={},{}
    for _,e in pairs(v.list) do
        if type(e)~="table" or not text(e.id) or not text(e.rank) or type(e.index)~="number"
            or ids[e.id] or names[e.rank] then return false end
        ids[e.id],names[e.rank]=true,true
    end
    for _,e in pairs(v.leaders) do
        if type(e)~="table" or not text(e.rank) or type(e.index)~="number" then return false end
    end
    for _,name in pairs(v.ranks) do if type(name)~="string" then return false end end
    return true
end

-- What the saved list means for the ranks the guild has now. Ranks are known by name,
-- since indexes move when one is added. A name that is gone while the number of ranks is
-- the same and its place holds a name nobody saw before was renamed.
local none={list={},teams={},byRank={},leaders={}}
local resolved,resolvedFor,resolvedAt
local stamp=0
local function resolve()
    local saved=G.db and G.db.ROSTERS[KEY]
    if not saved or not saved.list then return none end
    if resolvedFor==saved and resolvedAt==stamp then return resolved end
    local ranks,complete=G.ranks()
    local present,known={},{}
    for _,name in pairs(ranks) do present[name]=true end
    for _,name in pairs(saved.ranks) do known[name]=true end
    local function current(e)
        if present[e.rank] then return e.rank end
        local now=ranks[e.index]
        if complete and #ranks==#saved.ranks and now and not known[now] then return now end
    end
    local r={list={},teams={},byRank={},leaders={}}
    for i,e in ipairs(saved.list) do
        local name=current(e)
        local team={id=e.id,name=name or e.rank,rank=e.rank,index=e.index,missing=complete and not name}
        r.list[i],r.teams[e.id]=team,team
        if name then r.byRank[name]=e.id end
    end
    for _,e in ipairs(saved.leaders) do
        local name=current(e)
        if name then r.leaders[name]=true end
    end
    resolved,resolvedFor,resolvedAt=r,saved,stamp
    return r
end
function G.teams() return G.active() and resolve().list or none.list end
function G.validTeam(id) return id and resolve().teams[id] and id or nil end
function G.teamName(id) return id and resolve().teams[id] and resolve().teams[id].name end
function G.rankLeads(rankName) return rankName and resolve().leaders[rankName] or false end

-- A character's team, and whether the guild rank decides it.
function G.team(n)
    local r=resolve()
    if #r.list==0 then return end
    -- An unread rank decides nothing: guessing here would throw a player out of a roster.
    local m=G.members[n]
    if not m or not m.rankName then return end
    local id=r.byRank[m.rankName]
    if id then return id,true end
    if n==F.name then id=G.db.teamChoice and G.db.teamChoice[n]
    else id=G.db.WISHLIST[n] and G.db.WISHLIST[n].team end
    return G.validTeam(id),false
end
-- The saved choice, for the player's own profile.
function G.teamChoice() return G.db.teamChoice and G.db.teamChoice[F.name] end

-- The team of a roster, nil for "whole guild" and for a roster nobody assigned.
function G.rosterTeam(id)
    local r=id and G.db.ROSTERS[id]
    return r and G.validTeam(r.team)
end
function G.eventTeam(ev)
    if ev.team=="guild" then return end
    return G.rosterTeam(ev.roster)
end

-- Rosters and events keep guests: guests[name] is the guest's own team when added.
-- Anyone else from another team has moved on and counts as gone.
local function gone(team,guests,n)
    local own=team and G.team(n)
    return own and own~=team and not (type(guests)=="table" and guests[n]==own) or false
end
function G.leftRoster(r,n) return gone(G.validTeam(r.team),r.guests,n) end
function G.leftEvent(id,ev,n)
    if not ev.endTs or ev.endTs<GetServerTime() then return false end
    if not gone(G.eventTeam(ev),ev.guests,n) then return false end
    -- Signed up as a member of the team they are in now: a guest by their own choice.
    local a=G.db.EVENTS["r:"..id..":"..n]
    return not (a and a.status=="Confirmed" and a.team==G.team(n))
end

-- An event of another team shows only to those who are on it and did not turn it down.
function G.eventShown(id,ev)
    if G.teamShown(G.eventTeam(ev)) then return true end
    local a=G.db.EVENTS["r:"..id..":"..F.name]
    local status=a and a.status
    if not ev.invites[F.name] and status~="Confirmed" then return false end
    return status~="Declined" and status~="Cancelled" and not G.leftEvent(id,ev,F.name)
end

-- Who may change a roster or an event in the interface. The exchange itself is wider
-- (G.canWrite): a leader's current team must not invalidate what they wrote before.
function G.canWrite(owner,team,n)
    n=n or F.name
    return G.edit(owner,n) or G.role(n)=="Raid Leader" and G.validTeam(team)~=nil
end
function G.manages(v)
    if G.admin(F.name) then return true end
    if G.role(F.name)~="Raid Leader" then return false end
    local team
    if v.roster then team=G.eventTeam(v) else team=G.validTeam(v.team) end
    local mine=G.team(F.name)
    if team and mine then return team==mine end
    return v.owner==F.name
end

-- View ------------------------------------------------------------------------
-- G.viewTeam: nil is the player's own team, "all", or a team's id.
function G.shownTeam()
    if not G.active() or not G.db or #resolve().list==0 or G.viewTeam=="all" then return end
    return G.validTeam(G.viewTeam) or G.team(F.name)
end
function G.teamShown(team)
    local shown=G.shownTeam()
    return not shown or not team or team==shown
end
function G.personShown(n) return n==F.name or not G.shownTeam() or G.teamShown(G.team(n)) end

-- Membership ------------------------------------------------------------------
local function eachRoster(fn)
    for _,id in ipairs(G.sorted(G.db.ROSTERS)) do
        local r=G.db.ROSTERS[id]
        if not r.deleted and r.core then fn(id,r) end
    end
end
local function eachEvent(fn)
    for _,id in ipairs(G.sorted(G.db.EVENTS)) do
        local ev=G.db.EVENTS[id]
        if ev and not ev.deleted and ev.startTs and ev.endTs>=GetServerTime() then fn(id,ev) end
    end
end
-- Of guests or roles, only those of players still listed.
local function guestsOnly(guests,present)
    local left={}
    for n,team in pairs(type(guests)=="table" and guests or {}) do if present[n] then left[n]=team end end
    return next(left) and left or nil
end
-- Who left the guild. A list cut short must never empty a roster: a player counts as gone
-- only when two complete lists, some seconds apart, lack them and the last one is recent.
-- A list that is not complete starts the count again.
local CONFIRM,FRESH=5,60
local absent,listedAt,absentFor={},nil,nil
function G.trackLeft(members,complete)
    local now,out=GetTime(),{}
    if absentFor~=G.db then absent,absentFor={},G.db end
    if complete then
        eachRoster(function(_,r)
            for _,key in ipairs({"core","bench"}) do
                for _,n in ipairs(r[key]) do if not members[n] then out[n]=absent[n] or now end end
            end
        end)
    end
    absent,listedAt=out,complete and now or nil
end
function G.leftGuild(n)
    local since=absent[n]
    return since and absentFor==G.db and listedAt-since>=CONFIRM and GetTime()-listedAt<=FRESH or false
end
-- A copy without the players who moved to another team or left the guild, and whether
-- anyone was dropped.
function G.pruneRoster(r)
    local out,changed,present=G.copy(r),false,{}
    for _,key in ipairs({"core","bench"}) do
        out[key]={}
        for _,n in ipairs(r[key]) do
            if G.leftRoster(r,n) or G.leftGuild(n) then changed=true
            else table.insert(out[key],n) present[n]=true end
        end
    end
    out.guests,out.roles=guestsOnly(out.guests,present),guestsOnly(out.roles,present)
    return out,changed
end
local function pruneEvent(id,ev)
    local out,changed=G.copy(ev),false
    for n in pairs(ev.invites) do
        if G.leftEvent(id,ev,n) then out.invites[n],changed=nil,true end
    end
    return out,changed
end
-- Marks a player of another team as a guest, on a copy about to be saved.
function G.welcome(record,team,n)
    local own=G.team(n)
    local guest=team and own and own~=team and own or nil
    if not guest and not record.guests then return end
    record.guests=record.guests or {}
    record.guests[n]=guest
    if not next(record.guests) then record.guests=nil end
end

-- Changing the list of teams, or giving a roster its team, moves nobody: whoever was
-- there before and would now count as gone becomes a guest.
function G.retain(fn)
    local function members()
        local set={}
        eachRoster(function(id,r)
            for _,key in ipairs({"core","bench"}) do
                for _,n in ipairs(r[key]) do if not G.leftRoster(r,n) then set[id.."\n"..n]=true end end
            end
        end)
        eachEvent(function(id,ev)
            for n in pairs(ev.invites) do if not G.leftEvent(id,ev,n) then set[id.."\n"..n]=true end end
        end)
        for _,a in pairs(G.db.EVENTS) do
            local ev=a.player and a.status=="Confirmed" and G.db.EVENTS[a.event]
            if ev and ev.endTs and not G.leftEvent(a.event,ev,a.player) then set[a.event.."\n"..a.player]=true end
        end
        return set
    end
    local before=members()
    fn()
    local lost={}
    local after=members()
    for key in pairs(before) do
        if not after[key] then
            local id,n=key:match("^(.-)\n(.+)$")
            lost[id]=lost[id] or {}
            table.insert(lost[id],n)
        end
    end
    for _,id in ipairs(G.sorted(lost)) do
        local d=G.db.EVENTS[id] and "EVENTS" or "ROSTERS"
        local out=G.copy(G.db[d][id])
        if not out.deleted then
            local team
            if d=="EVENTS" then team=G.eventTeam(out) else team=G.validTeam(out.team) end
            for _,n in ipairs(lost[id]) do G.welcome(out,team,n) end
            G.put(d,id,out,d=="EVENTS" and "EVENT_UPD" or "ROSTER_UPD")
        end
    end
end

-- Everyone already sees the player gone. This writes it down, so that coming back to the
-- old team does not bring the old places back. Only with data known to be current:
-- a stale copy signed again would win over newer changes.
local cleaning
local function clean()
    if not G.active() or not G.key or not G.synced or G.exchanging() or F.locked()
        or InCombatLockdown() or IsInInstance() then return end
    local work,ask={},false
    eachRoster(function(id,r)
        if G.manages(r) then
            for _,key in ipairs({"core","bench"}) do
                for _,n in ipairs(r[key]) do ask=ask or absent[n] and not G.leftGuild(n) end
            end
            local out,changed=G.pruneRoster(r)
            if changed then work[#work+1]={"ROSTERS",id,out,"ROSTER_UPD"} end
        end
    end)
    eachEvent(function(id,ev)
        if G.manages(ev) then
            local out,changed=pruneEvent(id,ev)
            if changed then work[#work+1]={"EVENTS",id,out,"EVENT_UPD"} end
        end
    end)
    for _,w in ipairs(work) do G.put(w[1],w[2],w[3],w[4]) end
    -- Someone is missing, but only one list says so: another one settles it.
    if ask and C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
end
-- Several officers may notice at once: the random wait lets the first one do it.
function G.cleanSoon()
    if cleaning or #resolve().list==0 and not next(absent) then return end
    cleaning=true
    C_Timer.After(8+math.random()*20,function() cleaning=nil if G.db then clean() end end)
end

-- The player's own team --------------------------------------------------------
-- The one team whose rosters list the player, offered when they have to choose.
local function suggested()
    local found
    for _,r in pairs(G.db.ROSTERS) do
        local team=not r.deleted and r.core and G.validTeam(r.team)
        for _,key in ipairs(team and {"core","bench"} or {}) do
            for _,n in ipairs(r[key]) do
                if n==F.name then
                    if found and found~=team then return end
                    found=team
                end
            end
        end
    end
    return found
end
local function moved(old)
    G.viewTeam=nil
    if G.invites then G.invites.leaveTeam(old) end
    -- Take back the answers, so they do not return with the player.
    for _,key in ipairs(G.sorted(G.db.EVENTS)) do
        local a=G.db.EVENTS[key]
        local ev=a and a.player==F.name and a.status=="Confirmed" and G.db.EVENTS[a.event]
        -- After the start the answer stays: it is closed.
        if ev and ev.endTs and not G.raidStarted(ev) and G.leftEvent(a.event,ev,F.name) then
            G.put("EVENTS",key,{event=a.event,ts=a.ts,player=F.name,role=a.role,team=G.team(F.name),
                status=ev.invites[F.name] and "Declined" or "Cancelled"},"EVENT_RSVP",1.5)
        end
    end
end
local function notify()
    if not F.notify then return end
    local keys,lines={},nil
    local mine=G.team(F.name)
    local notice=G.db.teamNotice and G.db.teamNotice[F.name]
    if G.active() and #resolve().list>0 then
        if notice and mine==notice.to and G.teamName(notice.from) then
            keys[1]="moved:"..notice.at
            lines={T("You are now in %s."):format(G.teamName(mine)),
                T("You left the rosters and coming events of %s."):format(G.teamName(notice.from))}
        elseif not mine and G.members[F.name] and G.members[F.name].rankName then
            keys[1]="choose:"..F.name..":"..G.key
            lines={T("Choose your team to see its rosters and events.")}
        end
    end
    local function open()
        if F.deferred(open) then return end
        if not F.mainVisible() then F.toggle(true) end
        H.flush()
        H.teamWindow()
    end
    F.notify.set("team",keys,{title="Team",icon="Interface\\Icons\\INV_BannerPVP_02",persist=true,
        lines=function() return lines or {} end,
        open=open})
end
-- After a roster scan or new data: did the player's team change, and by whom?
function G.trackTeam(chosen)
    local db=G.db
    if not db then return end
    db.teamChoice,db.lastTeam,db.teamNotice=db.teamChoice or {},db.lastTeam or {},db.teamNotice or {}
    local mine,byRank=G.team(F.name)
    if byRank then db.teamChoice[F.name]=nil end
    local last=db.lastTeam[F.name]
    if mine then
        db.lastTeam[F.name]=mine
        if last and last~=mine and G.validTeam(last) then
            moved(last)
            db.teamNotice[F.name]=not chosen and {from=last,to=mine,at=GetServerTime()} or nil
        end
    end
    notify()
    G.cleanSoon()
end
function G.chooseTeam(id)
    local _,byRank=G.team(F.name)
    if byRank or not G.validTeam(id) then return end
    G.trackTeam(true)
    G.db.teamChoice[F.name]=id
    G.trackTeam(true)
    G.profile("PROFILE_UPD")
    G.refresh()
end
function G.rankStamp() stamp=stamp+1 end

-- Officers ----------------------------------------------------------------------
-- teams and leaders are sets of current rank names. bind[id]=rank gives a team whose
-- rank is gone a new one.
function G.saveTeams(teams,leaders,bind)
    if not G.admin(F.name) then return end
    local ranks,r=G.ranks(),resolve()
    local index,snapshot,ids={},{},{}
    for i,name in pairs(ranks) do
        index[name]=math.min(index[name] or i,i)
        snapshot[i]=name
    end
    local value={deleted=true,owner=F.name,list={},leaders={},ranks=snapshot}
    for name,id in pairs(r.byRank) do ids[name]=id end
    for id,name in pairs(bind or {}) do ids[name]=id end
    local names={}
    for name in pairs(teams) do if index[name] then names[#names+1]=name end end
    table.sort(names,function(a,b) return index[a]<index[b] end)
    local used={}
    for _,name in ipairs(names) do
        local id=ids[name] or G.id()
        used[id]=true
        value.list[#value.list+1]={id=id,rank=name,index=index[name]}
    end
    -- A team whose rank cannot be found keeps its id until an officer binds or drops it.
    for _,team in ipairs(r.list) do
        if not used[team.id] and not r.byRank[team.name] and teams[team.id] then
            value.list[#value.list+1]={id=team.id,rank=team.rank,index=team.index}
        end
    end
    for name in pairs(leaders) do if index[name] then value.leaders[#value.leaders+1]={rank=name,index=index[name]} end end
    table.sort(value.leaders,function(a,b) return a.index<b.index end)
    local saved
    G.retain(function() saved=G.put("ROSTERS",KEY,value,"ROSTER_UPD") end)
    if saved then G.trackTeam() G.refresh() end
    return saved
end

-- Windows -----------------------------------------------------------------------
local gold,muted,white=H.gold,H.muted,H.white
local function lines(s,x,y,w,h,value,tint)
    local l=s:label(x,y,w,h,value,tint or muted,12)
    l:SetWordWrap(true)
    l:SetJustifyV("TOP")
    return l
end
function H.guildTeams()
    if not G.active() or not G.key or not G.admin(F.name) then return end
    local r=resolve()
    local base=G.db.ROSTERS[KEY]
    local teams,leaders,bind,binding={},{},{},nil
    for name in pairs(r.byRank) do teams[name]=true end
    for name in pairs(r.leaders) do leaders[name]=true end
    local missing={}
    for _,team in ipairs(r.list) do
        if not r.byRank[team.name] then missing[#missing+1]=team teams[team.id]=true end
    end
    local ranks=G.ranks()
    local rows,seen,double={},{},nil
    for i=1,20 do
        local name=ranks[i]
        if name and seen[name] then double=name
        elseif name then seen[name]=true rows[#rows+1]={name=name,index=i} end
    end
    local s=H.modal(500,440,T("Guild teams"))
    lines(s,18,44,464,34,T("A team is one guild rank. Members of a raid leader rank get raid leader rights by themselves."))
    s:label(270,84,90,20,T("Team"),gold,12,true,"CENTER")
    s:label(366,84,100,20,T("Raid Leader"),gold,12,true,"CENTER")
    local fill
    local function box(list,x,y,on,fn)
        local b=list:button(x,y+5,18,18,"",fn,on and {"checked","checkMark"} or {"check",white})
        if on then H.symbol(b,15,1,1,16,"checkMark") end
    end
    fill=function()
        local list=s:scroll("ranks",18,106,464,262)
        local y=0
        for _,team in ipairs(missing) do
            if teams[team.id] then
                list:box(0,y,list.w,28,"rowGuest")
                list:label(8,y,220,28,T("Rank not found: %s"):format(team.name),"teamWarn",11)
                list:button(list.w-216,y+2,120,24,T(binding==team.id and "Pick a rank below" or "Choose rank"),function()
                    binding=binding~=team.id and team.id or nil
                    fill()
                end,binding==team.id and "on" or "plain",nil,false,11)
                list:button(list.w-92,y+2,88,24,T("Remove"),function() teams[team.id],binding=nil,nil fill() end,"bad",nil,false,11)
                y=y+32
            end
        end
        for _,row in ipairs(rows) do
            local name=row.name
            list:box(0,y,list.w,28)
            list:label(8,y,230,28,name,white,12,true)
            box(list,288,y,teams[name],function()
                if binding and not teams[name] then
                    bind[binding],teams[binding],teams[name],binding=name,nil,true,nil
                else teams[name]=not teams[name] or nil end
                fill()
            end)
            box(list,389,y,leaders[name],function() leaders[name]=not leaders[name] or nil fill() end)
            y=y+32
        end
        list:finish(y)
    end
    fill()
    if double then lines(s,18,372,250,30,T("Two ranks are named %s: they count as one."):format(double),"teamWarn") end
    s:button(214,396,130,32,T("Cancel"),H.close)
    s:button(352,396,130,32,T("Save"),function()
        if G.db.ROSTERS[KEY]~=base then
            F.say("Another officer changed the teams. Check them and save again.")
            return H.guildTeams()
        end
        if G.saveTeams(teams,leaders,bind) then H.close() H.draw() end
    end,"primary")
end

local function confirmTeam(id)
    local mine=G.team(F.name)
    if not mine then G.chooseTeam(id) H.close() H.draw() return end
    if mine==id then return end
    local s=H.modal(440,210,T("Change team"))
    lines(s,18,50,404,94,T("You move from %s to %s. You leave the rosters and coming events of %s. Past events and loot history stay.")
        :format(G.teamName(mine),G.teamName(id),G.teamName(mine)),white)
    s:button(152,160,130,34,T("Cancel"),H.teamWindow)
    s:button(292,160,130,34,T("Move"),function() G.chooseTeam(id) H.close() H.draw() end,"primary")
end
-- One window for both questions: which team is mine, and whose rosters are shown.
function H.teamWindow()
    local list=G.teams()
    if #list==0 then return end
    local mine,byRank=G.team(F.name)
    local visible=math.min(4,#list)
    local top=byRank and 44 or visible*32
    local view=math.min(5,#list+1)*32
    local s=H.modal(380,44+26+top+38+view+14,T("Team"))
    s:label(18,44,344,22,T("My team"),muted,12)
    if byRank then
        s:label(18,66,344,22,G.teamName(mine),gold,14,true)
        s:label(18,88,344,20,T("Set by your guild rank."),muted,11)
    else
        local hintFor=not mine and suggested()
        local rows=s:scroll("myteam",18,68,344,visible*32)
        for i,team in ipairs(list) do
            rows:button(0,(i-1)*32,rows.w,28,team.name..(team.id==hintFor and "   "..T("(your rosters)") or ""),
                function() confirmTeam(team.id) end,team.id==mine and "on" or team.id==hintFor and "soft" or "plain")
        end
        rows:finish(#list*32)
    end
    local y=44+26+top+8
    s:label(18,y,344,22,T("Show rosters and events of"),muted,12)
    local shown=G.shownTeam()
    local rows=s:scroll("viewteam",18,y+24,344,view)
    for i=1,#list+1 do
        local team=list[i]
        local on
        if team then on=shown==team.id else on=not shown end
        rows:button(0,(i-1)*32,rows.w,28,team and team.name or T("All teams"),function()
            G.viewTeam=team and team.id or "all"
            if team and team.id==mine then G.viewTeam=nil end
            H.close() H.draw() F.refresh()
        end,on and "on" or "plain")
    end
    rows:finish((#list+1)*32)
end
-- The switch above Settings in the left menu.
function H.teamSwitch(s,x,y,w)
    if #G.teams()==0 then return end
    local shown=G.shownTeam()
    local name=shown and G.teamName(shown) or T("All teams")
    s:label(x+4,y,w-8,16,T("Team shown"),muted,10)
    local b=s:button(x,y+17,w,U.M.btnH,name,H.teamWindow,shown and shown==G.team(F.name) and "plain" or "soft",nil,true,11)
    b.enter=function() U.fullTip(b,b.label) end
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
-- Settings: returns the height used.
function H.teamSettings(s,y,w)
    local officer=G.admin(F.name)
    local any=#G.teams()>0
    if not officer and not any then return 0 end
    s:label(0,y,w,16,T("Team"),gold,U.M.fontMd,true)
    local x=0
    if any then
        local mine=G.team(F.name)
        s:button(0,y+18,260,U.M.btnH,mine and G.teamName(mine) or T("Choose team"),H.teamWindow)
        x=272
    end
    if officer then s:button(x,y+18,200,U.M.btnH,T("Guild teams"),H.guildTeams,"soft") end
    return 50
end
