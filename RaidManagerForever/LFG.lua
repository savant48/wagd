local _, F = ...
local H,G,U,T=F.hub,F.guild,F.ui,F.T
local M=U.M
local gold,muted,white,green=H.gold,H.muted,H.white,H.green

-- Guild Looking for Group. Ads live minutes, so this is not a sync domain: no
-- revisions and no catch-up. The LFG_* commands carry no `d` and no `k`, which every
-- released version drops without a word. Only the leader writes an ad, and only
-- the own one is saved (db.lfg), to survive /reload.
-- Signing up ahead: the leader accepts a request and the seat is held (ad.s) without a game
-- invite. Released clients know nothing of it: `need` stays a value they can live with, the
-- truth travels beside it in `left` and `s`.
local LFG={}
F.lfg=LFG
G.lfg=LFG

local SECTION,DUNGEONS=8,2
local BEAT,TTL,GRACE=60,180,1800
-- Seconds: an invite stands open, the reminder before the start, and how far ahead of the
-- start a request is better accepted than invited.
local OPEN,SOON,AHEAD=60,600,300
local ROLES={"TANK","HEAL","DPS"}
local roleVariant={TANK={"role_TANK","roleTankText"},HEAL={"role_HEAL","roleHealText"},DPS={"role_RDD","roleRddText"}}
local gameRole={TANK="TANK",HEALER="HEAL",DAMAGER="DPS"}
local mainRole={TANK="TANK",HEAL="HEAL",MDD="DPS",RDD="DPS"}

-- joined: my requests; replies: news about them; gone: groups I left, by listing id.
local groups,joined,unseen,known,replies,gone={}, {}, {}, {}, {}, {}
local sentState,sentAt,askedAt,answeredAt=nil,0,-100,-100
local beating,pendingRefresh,drawnCount,relogged
local clocks={}
local drawnState,remindKeys="",""
local popup,popupData
local draft

local function now() return GetServerTime() end
local function cut(s,limit)
    if #s<=limit then return s end
    while limit>0 and s:byte(limit+1)>=128 and s:byte(limit+1)<192 do limit=limit-1 end
    return s:sub(1,limit)
end
-- Text written by other players must not carry colour or link codes into the UI.
local function plain(s) return (s:gsub("|","||")) end
local function level()
    local n=UnitLevel and UnitLevel("player")
    return F.readable(n) and type(n)=="number" and n or nil
end

-- On, in a guild and not a demo: the only state in which anything is sent or shown.
function LFG.on() return G.active() and G.key and G.shares("LFG") and true or false end
local function mine()
    local store=G.db and G.db.lfg
    local ad=store and F.name and store[F.name] or nil
    -- q: requests by name, s: signed up in order, roles: what they signed up as.
    if ad and not ad.q then ad.q,ad.s,ad.roles={}, {}, {} end
    return ad
end
local function asks()
    local ad=mine()
    return ad and ad.q or {}
end
LFG.mine=mine
local function visible() return F.mainVisible() and H.section==SECTION and true or false end

-- Dungeons as the game's group finder knows them -------------------------------
local function activityInfo(id)
    if not (C_LFGList and C_LFGList.GetActivityInfoTable) then return end
    local ok,info=pcall(C_LFGList.GetActivityInfoTable,id)
    if ok and type(info)=="table" then return info end
end
local function activityName(info,fallback)
    local name=info and (info.fullName or info.shortName)
    if F.readable(name) and type(name)=="string" and name~="" then return name end
    return fallback
end
local function isDungeon(info)
    if not info then return false end
    if info.categoryID and info.categoryID~=DUNGEONS then return false end
    return not info.maxNumPlayers or info.maxNumPlayers<=5
end
function LFG.activities()
    local list={}
    if not (C_LFGList and C_LFGList.GetAvailableActivities) then return list end
    local ok,ids=pcall(C_LFGList.GetAvailableActivities,DUNGEONS)
    if not ok or type(ids)~="table" then return list end
    local mineLevel=level()
    for _,id in ipairs(ids) do
        local info=activityInfo(id)
        local name=isDungeon(info) and activityName(info)
        if name then
            local low,high=info.minLevel or info.minLevelSuggestion or 0,info.maxLevelSuggestion or 0
            list[#list+1]={id=id,n=name,low=low,
                fits=not mineLevel or mineLevel>=low and (high==0 or mineLevel<=high)}
        end
    end
    table.sort(list,function(a,b) if a.low~=b.low then return a.low<b.low end return a.n<b.n end)
    return list
end

-- The group as the game has it -------------------------------------------------
local function memberRole(name,unit,grouped)
    if grouped and UnitGroupRolesAssigned then
        local role=UnitGroupRolesAssigned(unit)
        if F.readable(role) and gameRole[role] then return gameRole[role] end
    end
    -- The game has no role: what they signed up as, else the addon's main of a guild member.
    local ad=mine()
    if ad and ad.roles[name] then return ad.roles[name] end
    if name==F.name then return mainRole[F.me.main] end
    if G.members[name] then
        local record=G.db.WISHLIST[name]
        return record and mainRole[record.main] or nil
    end
end
local function party()
    local grouped=IsInGroup() and true or false
    local units={}
    if grouped and IsInRaid() then
        for i=1,40 do units[#units+1]="raid"..i end
    elseif grouped then
        units[1]="player"
        for i=1,4 do units[#units+1]="party"..i end
    end
    local list,seen={},{}
    local function add(unit,name)
        if not name or seen[name] then return end
        seen[name]=true
        local _,class=UnitClass(unit)
        list[#list+1]={n=name,r=memberRole(name,unit,grouped),
            c=F.readable(class) and type(class)=="string" and class or nil}
    end
    add("player",F.name)
    for _,unit in ipairs(units) do add(unit,F.unitName(unit)) end
    return list
end
local function canLead() return not IsInGroup() or UnitIsGroupLeader("player") and true or false end
local function tally(members)
    local have={TANK=0,HEAL=0,DPS=0}
    for _,m in ipairs(members) do if m.r then have[m.r]=have[m.r]+1 end end
    return have
end
local function total(need) return need.TANK+need.HEAL+need.DPS end
-- Free places by role. Members without a role still take a seat of the five.
local function free(want,members)
    local have,need=tally(members),{}
    for _,r in ipairs(ROLES) do need[r]=math.max(0,(want[r] or 0)-have[r]) end
    local seats=math.max(0,5-#members)
    for _,r in ipairs({"DPS","HEAL","TANK"}) do
        need[r]=need[r]-math.max(0,math.min(need[r],total(need)-seats))
    end
    return need
end
-- Signed up and not in the group yet. Their seats are taken like those of the members.
local function booked(ad,members)
    local here,list={}, {}
    for _,m in ipairs(members) do here[m.n]=true end
    for _,e in ipairs(ad.s) do if not here[e.n] then list[#list+1]=e end end
    return list
end
local function everyone(members,pending)
    local list={}
    for _,m in ipairs(members) do list[#list+1]=m end
    for _,e in ipairs(pending) do list[#list+1]=e end
    return list
end
local function vacant(ad)
    local members=party()
    return free(ad.want,everyone(members,booked(ad,members))),members
end
local function signed(ad,name)
    for i,e in ipairs(ad.s) do if e.n==name then return e,i end end
end
-- My own place in somebody's listing.
local function place(g)
    if gone[g.leader]==g.id then return end
    for _,e in ipairs(g.s) do if e.n==F.name then return e end end
end
-- The game's group decides whether I am in theirs: the member list of a listing may lag behind.
local function together(leader) return F.roster[leader]~=nil end
function LFG.defaults()
    local members=party()
    return free({TANK=1,HEAL=1,DPS=3},members),members
end

-- Redraw and clock --------------------------------------------------------------
local paintAlert,paintPopup,schedule,answers
function LFG.count()
    if not LFG.on() then return 0 end
    local n=mine() and 1 or 0
    for _ in pairs(groups) do n=n+1 end
    return n
end
local function redraw()
    -- The request may be gone by now: its window goes with it.
    if popupData and popupData.kind=="join" then paintPopup() end
    if H.win and H.win:IsShown() then
        if drawnCount~=LFG.count() then H.refreshNav() end
        if H.section==SECTION and not H.overlay.frame:IsShown() then H.redraw() end
    end
    drawnCount=LFG.count()
    paintAlert()
end

-- Own ad -------------------------------------------------------------------------
local function snapshot(ad,members,pending,left)
    local list,s={},nil
    for i,a in ipairs(ad.a) do list[i]={id=a.id,n=a.n} end
    for i=1,math.min(#pending,5) do
        local e=pending[i]
        s=s or {}
        s[i]={n=e.n,r=e.r,c=e.c}
    end
    local need=left
    if total(left)==0 then
        -- Released clients drop a listing without free places: they are left one of the held
        -- ones, and whoever asks for it is told the group is full.
        need={TANK=0,HEAL=0,DPS=0}
        local unheld=free(ad.want,members)
        for _,r in ipairs(ROLES) do if unheld[r]>0 then need[r]=1 break end end
    end
    return {c="LFG_SET",id=ad.id,a=list,wq=ad.wq,need=need,left=left,m=members,s=s,t=ad.t,at=ad.at}
end
local function fingerprint(members,pending,left)
    local parts={left.TANK,left.HEAL,left.DPS}
    for _,m in ipairs(members) do parts[#parts+1]=m.n..":"..(m.r or "")..":"..(m.c or "") end
    for _,e in ipairs(pending) do parts[#parts+1]="+"..e.n..":"..e.r end
    return table.concat(parts,";")
end
local function forget()
    if G.db and G.db.lfg then G.db.lfg[F.name]=nil end
    sentState=nil
    if popupData and popupData.kind~="post" then popupData=nil paintPopup() end
end
function LFG.close(full)
    local ad=mine()
    if not ad then return end
    F.log("LFG","listing closed",full and "full" or nil)
    if G.shares("LFG") then G.message({c="LFG_END",id=ad.id,r=full and "FULL" or nil},nil,"lfg") end
    forget()
    if full then F.say("Your group is full. The guild listing is closed.") end
    redraw()
end
-- Sends the ad when it differs from what left last, or when forced (heartbeat).
local function publish(force)
    local ad=mine()
    if not ad or not LFG.on() or not G.members[F.name] then return end
    if now()>ad.at+GRACE then LFG.close() return end
    if not canLead() then LFG.close() return end
    local members=party()
    -- Held places do not close it: the group is full once the people are in it.
    if #members>5 or total(free(ad.want,members))==0 then LFG.close(true) return end
    local came=false
    for _,m in ipairs(members) do
        local _,i=signed(ad,m.n)
        if i then table.remove(ad.s,i) end
        if ad.q[m.n] then ad.q[m.n],came=nil,true end
    end
    if came then redraw() end
    local left=free(ad.want,everyone(members,ad.s))
    local state=fingerprint(members,ad.s,left)
    local changed=state~=sentState
    if not changed and not force then return end
    sentState,sentAt=state,GetTime()
    G.message(snapshot(ad,members,ad.s,left),nil,"lfg")
    if changed then redraw() end
end
-- Roster events come in bursts.
function LFG.changed()
    if pendingRefresh or not mine() then return end
    pendingRefresh=true
    C_Timer.After(1,function() pendingRefresh=nil publish() end)
end
function LFG.create(form)
    if not LFG.on() or not canLead() then return end
    local list={}
    for i,a in ipairs(form.a) do list[i]={id=a.id,n=cut(a.n,100)} end
    if #list==0 and not form.wq then F.say("Choose a dungeon or Weekly quest.") return end
    local old=mine()
    local members=party()
    local pending=old and booked(old,members) or {}
    local all=everyone(members,pending)
    local have,want,wanted=tally(all),{},0
    for _,r in ipairs(ROLES) do
        want[r]=have[r]+(form.need[r] or 0)
        wanted=wanted+(form.need[r] or 0)
    end
    if #pending==0 and (wanted==0 or total(free(want,all))==0) then
        F.say("Nobody is needed: the group is full.")
        return
    end
    G.db.lfg=G.db.lfg or {}
    local text=cut((form.t or ""):match("^%s*(.-)%s*$"),120)
    -- An edit that did not touch the time keeps the start to the second.
    local at=form.at or now()+math.max(0,math.min(1440,math.floor(form.minutes or 0)))*60
    G.db.lfg[F.name]={id=old and old.id or now(),a=list,wq=form.wq or nil,want=want,
        t=text~="" and text or nil,at=at,game=form.game or nil,
        made=old and old.at==at and old.made or now(),
        q=old and old.q or {},s=old and old.s or {},roles=old and old.roles or {}}
    sentState=nil
    F.log("LFG",old and "listing edited" or "listing created","need "..wanted)
    publish(true)
    schedule()
    redraw()
    return true
end

-- Other people's ads ---------------------------------------------------------------
local function drop(leader)
    if not groups[leader] then return false end
    groups[leader],unseen[leader],joined[leader]=nil,nil,nil
    return true
end
local function short(s,limit) return type(s)=="string" and #s<=limit end
local function parse(p)
    if type(p.id)~="number" or type(p.at)~="number" or type(p.a)~="table" or type(p.need)~="table"
        or type(p.m)~="table" then return end
    if p.at<now()-GRACE or p.at>now()+2*86400 then return end
    local g={id=p.id,at=p.at,wq=p.wq and true or nil,a={},need={},m={}}
    for i=1,math.min(#p.a,40) do
        local a=p.a[i]
        if type(a)~="table" or type(a.id)~="number" or not short(a.n,100) then return end
        g.a[i]={id=a.id,n=a.n}
    end
    for _,r in ipairs(ROLES) do
        local n=p.need[r] or 0
        if type(n)~="number" or n<0 or n>5 or n%1~=0 then return end
        g.need[r]=n
    end
    for i=1,math.min(#p.m,5) do
        local m=p.m[i]
        if type(m)~="table" or not short(m.n,64) then return end
        g.m[i]={n=m.n,r=roleVariant[m.r] and m.r or nil,c=short(m.c,20) and m.c or nil}
    end
    if p.t~=nil then
        if not short(p.t,240) then return end
        g.t=p.t
    end
    if #g.a==0 and not g.wq then return end
    -- From a leader whose version takes sign-ups. Anything odd here is as good as absent.
    g.s={}
    if type(p.left)=="table" then
        local left={}
        for _,r in ipairs(ROLES) do
            local n=p.left[r] or 0
            if type(n)~="number" or n<0 or n>5 or n%1~=0 then return g end
            left[r]=n
        end
        g.need,g.ahead=left,true
        for i=1,type(p.s)=="table" and math.min(#p.s,5) or 0 do
            local e=p.s[i]
            if type(e)=="table" and short(e.n,64) and roleVariant[e.r] then
                g.s[#g.s+1]={n=e.n,r=e.r,c=short(e.c,20) and e.c or nil}
            end
        end
    end
    return g
end
local function answer(leader,id,r)
    replies[leader]={id=id,r=r,at=GetTime()}
    F.say(string.format(T(answers[r]),plain(leader)))
end
local function subject(g)
    local parts={g.wq and "wq" or "",g.at}
    for _,a in ipairs(g.a) do parts[#parts+1]=a.id end
    return table.concat(parts,":")
end
local handlers={}
function handlers.LFG_SET(p,n,ch)
    if ch~="GUILD" then return end
    local g=parse(p)
    if not g then return end
    if total(g.need)==0 and not g.ahead then if drop(n) then redraw() end return end
    g.leader,g.seen=n,GetTime()
    local old=groups[n]
    if old and old.id~=g.id then joined[n],old=nil,nil end
    if gone[n] and gone[n]~=g.id then gone[n]=nil end
    if gone[n] then
        -- I left while the leader could not hear it.
        for _,e in ipairs(g.s) do
            if e.n==F.name then G.message({c="LFG_LEAVE",id=g.id},n) break end
        end
    end
    local asked=joined[n]
    if place(g) then
        if not (asked and asked.state) and old and not place(old) then
            joined[n]={id=g.id,at=GetTime(),state="ACCEPTED"}
            answer(n,g.id,"ACCEPTED")
        elseif old and place(old) and subject(old)~=subject(g) then
            answer(n,g.id,"CHANGED")
        end
    elseif asked and asked.state=="ACCEPTED" and GetTime()-asked.at>5 then
        joined[n]=nil
    end
    groups[n]=g
    local key=n..":"..g.id
    if not known[key] then
        known[key]=true
        if not visible() and not together(n) then unseen[n]=true end
    end
    schedule()
    redraw()
end
function handlers.LFG_END(p,n,ch)
    if ch~="GUILD" or not groups[n] or groups[n].id~=p.id then return end
    if place(groups[n]) and not F.roster[n] then answer(n,p.id,p.r=="FULL" and "FULL" or "CLOSED") end
    drop(n)
    redraw()
end
function handlers.LFG_ASK(_,_,ch)
    if ch~="GUILD" or not mine() or GetTime()-answeredAt<10 then return end
    answeredAt=GetTime()
    -- Spread the answers of many leaders.
    C_Timer.After(.5+math.random()*2.5,function() publish(true) end)
end
local function reply(name,id,reason)
    F.log("LFG","answer to "..name,reason)
    G.message({c="LFG_REPLY",id=id,r=reason},name)
end
function handlers.LFG_JOIN(p,n,ch)
    if ch~="WHISPER" or type(p.id)~="number" or not roleVariant[p.role] then return end
    local ad=mine()
    if not ad or ad.id~=p.id then reply(n,p.id,"CLOSED") return end
    -- Already in the group: earlier versions still offer the button. INVITED is the one answer
    -- they all know that ends their request.
    for _,m in ipairs(party()) do
        if m.n==n then reply(n,p.id,"INVITED") return end
    end
    local own=signed(ad,n)
    if own then
        -- Asked again: an earlier version shows no answer, a newer one may have missed it.
        if own.v then reply(n,p.id,"ACCEPTED") end
        return
    end
    if total((vacant(ad)))==0 then reply(n,p.id,"FULL") return end
    local fresh=not ad.q[n]
    ad.q[n]={role=p.role,at=now(),v=p.v and true or nil}
    if fresh then
        F.say(string.format(T("%s wants to join your group (%s)."),n,p.role))
        popupData={kind="join",name=n}
        F.log("LFG","request window",n,p.role)
        paintPopup()
    end
    schedule()
    redraw()
end
function handlers.LFG_LEAVE(p,n,ch)
    local ad=mine()
    if ch~="WHISPER" or not ad or ad.id~=p.id then return end
    local _,i=signed(ad,n)
    if i then
        table.remove(ad.s,i)
        ad.roles[n]=nil
        F.say(string.format(T("%s no longer comes to your group."),n))
        LFG.changed()
    elseif not ad.q[n] then return end
    ad.q[n]=nil
    if popupData and popupData.name==n then popupData=nil paintPopup() end
    redraw()
end
answers={INVITED="%s is inviting you.",FULL="%s has no free spots.",
    DECLINED="%s declined your request.",CLOSED="%s closed the listing.",
    ACCEPTED="%s signed you up. The invite comes before the start.",
    REMOVED="%s took you off the group list.",CHANGED="%s changed the group you signed up for."}
function handlers.LFG_REPLY(p,n,ch)
    local asked,g=joined[n],groups[n]
    if ch~="WHISPER" or not answers[p.r] or p.r=="CHANGED" then return end
    if asked and asked.id~=p.id then asked=nil end
    -- Signed up before a /reload: the listing itself still names me.
    if not asked and not (g and g.id==p.id and place(g)) then return end
    if asked and asked.state=="ACCEPTED" and p.r=="ACCEPTED" then return end
    joined[n]={id=p.id,at=GetTime(),state=p.r}
    if p.r=="REMOVED" and g then
        for i=#g.s,1,-1 do if g.s[i].n==F.name then table.remove(g.s,i) end end
    end
    answer(n,p.id,p.r)
    redraw()
end
function LFG.receive(p,n,ch)
    if handlers[p.c] and G.shares("LFG") then
        if ch=="WHISPER" then F.log("LFG","from "..n,p.c,p.role or p.r) end
        handlers[p.c](p,n,ch)
    end
end

-- Requests -------------------------------------------------------------------------
local function settled(name)
    if popupData and popupData.name==name then popupData=nil paintPopup() end
    redraw()
end
-- A guildmate on an earlier version gets no answer from the addon: a line in the chat, once.
local function tellOld()
    local ad=mine()
    if not ad or F.locked() then return end
    for _,e in ipairs(ad.s) do
        if e.tell then
            e.tell=nil
            local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
            local minutes=math.max(0,math.ceil((ad.at-now())/60))
            if send then
                send(string.format(T("You are signed up as %s. We start in %d min, I will invite you."),e.r,minutes),
                    "WHISPER",nil,e.n)
            end
        end
    end
end
-- The seat is held, no game invite yet.
function LFG.accept(name)
    local ad=mine()
    local request=ad and ad.q[name]
    if not request then F.log("LFG","accept failed",name,ad and "request is gone" or "no listing") settled(name) return end
    local left=vacant(ad)
    if total(left)==0 then
        ad.q[name]=nil
        reply(name,ad.id,"FULL")
        settled(name)
        return
    end
    if left[request.role]==0 then F.log("LFG","accept failed",name,"no place for "..request.role) F.say(string.format(T("No free place for %s."),request.role)) return end
    local member=G.members[name]
    ad.q[name]=nil
    ad.s[#ad.s+1]={n=name,r=request.role,c=member and member.class or nil,v=request.v,tell=not request.v or nil}
    ad.roles[name]=request.role
    if request.v then reply(name,ad.id,"ACCEPTED") else tellOld() end
    LFG.changed()
    settled(name)
    return true
end
local function call(ad,e)
    C_PartyInfo.InviteUnit(e.n)
    e.i=now()
    reply(e.n,ad.id,"INVITED")
end
function LFG.invite(name)
    local ad=mine()
    if not ad then F.log("LFG","invite failed",name,"no listing") settled(name) return end
    local own,request=signed(ad,name),ad.q[name]
    if not own and not request then F.log("LFG","invite failed",name,"request is gone") settled(name) return end
    F.log("LFG","invite",name,#party().." in group")
    if not (C_PartyInfo and C_PartyInfo.InviteUnit) then F.say("Inviting is unavailable.") return end
    if own then
        if #party()>=5 then F.say("The group has no free seat.") return end
        call(ad,own)
        redraw()
        return
    end
    if total((vacant(ad)))==0 then
        reply(name,ad.id,"FULL")
    else
        C_PartyInfo.InviteUnit(name)
        reply(name,ad.id,"INVITED")
        ad.roles[name]=request.role
    end
    ad.q[name]=nil
    settled(name)
end
local function waiting(e) return e.i and now()-e.i<OPEN end
-- Those Invite all would call now.
local function callable(ad,members)
    local list={}
    for _,e in ipairs(booked(ad,members)) do if not waiting(e) then list[#list+1]=e end end
    return list
end
-- In the order they signed up, as many as the group has seats for.
function LFG.inviteAll()
    local ad=mine()
    if not ad or not canLead() then return end
    if not (C_PartyInfo and C_PartyInfo.InviteUnit) then F.say("Inviting is unavailable.") return end
    local members=party()
    local list=callable(ad,members)
    local seats=5-#members-(#booked(ad,members)-#list)
    if seats<=0 and #list>0 then F.say("The group has no free seat.") return end
    for i=1,math.min(seats,#list) do call(ad,list[i]) end
    redraw()
end
function LFG.remove(name)
    local ad=mine()
    local own,i
    if ad then own,i=signed(ad,name) end
    if not own then return end
    table.remove(ad.s,i)
    ad.roles[name]=nil
    -- An earlier version knows no REMOVED.
    reply(name,ad.id,own.v and "REMOVED" or "DECLINED")
    LFG.changed()
    settled(name)
end
function LFG.decline(name)
    local ad=mine()
    if not ad or not ad.q[name] then F.log("LFG","decline failed",name,"request is gone") settled(name) return end
    ad.q[name]=nil
    reply(name,ad.id,"DECLINED")
    settled(name)
end
function LFG.join(leader,role)
    local g=groups[leader]
    if not g or not roleVariant[role] or not LFG.on() then return end
    if together(leader) then F.log("LFG","join refused",leader,"already in this group") redraw() return end
    F.log("LFG","join",leader,role)
    replies[leader],gone[leader]=nil,nil
    joined[leader]={id=g.id,at=GetTime()}
    G.message({c="LFG_JOIN",id=g.id,role=role,v=1},leader)
    redraw()
end
-- Takes back the request or the held place.
function LFG.leave(leader)
    local g=groups[leader]
    if not g or not LFG.on() then return end
    joined[leader],replies[leader]=nil,nil
    gone[leader]=g.id
    if g.away then drop(leader) else G.message({c="LFG_LEAVE",id=g.id},leader) end
    redraw()
end
function LFG.ask()
    if not LFG.on() or GetTime()-askedAt<30 then return end
    askedAt=GetTime()
    G.message({c="LFG_ASK"},nil,"lfg-ask")
end
function LFG.refresh() paintAlert() end
function LFG.seen()
    for name in pairs(unseen) do unseen[name]=nil end
    paintAlert()
end

-- Housekeeping ----------------------------------------------------------------------
local function prune()
    local changed=false
    for leader,g in pairs(groups) do
        local member=G.members[leader]
        -- Offline is read from a cached roster: believe it only after a missed heartbeat.
        local silent=GetTime()-g.seen>=TTL or member and member.online==false and GetTime()-g.seen>BEAT+15
        if not member or now()>g.at+GRACE or silent and not place(g) then
            changed=drop(leader) or changed
        elseif silent and not g.away then
            -- My place is held: the leader may well be back before the start.
            g.away,changed=true,true
        end
        -- In their group: the request is over and the listing is no news.
        if together(leader) and (joined[leader] or unseen[leader]) then
            joined[leader],unseen[leader],changed=nil,nil,true
        end
    end
    local ad=mine()
    if ad and G.members[F.name] then
        for name in pairs(ad.q) do if not G.members[name] then ad.q[name],changed=nil,true end end
        for i=#ad.s,1,-1 do
            if not G.members[ad.s[i].n] then table.remove(ad.s,i) changed=true end
        end
    end
    return changed
end
local function clock(at)
    local left=at-now()
    local value=math.abs(left)
    local text=string.format("%d:%02d",math.floor(value/60),value%60)
    if left<0 then return "-"..text,"danger" end
    return text,white
end
-- What the leader sees next to a held place.
local function standing(e)
    if waiting(e) then return "invited","roleHealText" end
    local member=G.members[e.n]
    if member and member.online==false then return "offline",muted end
    if e.i then return "did not join","danger" end
    return "signed up",green
end
-- Shortly before the start: the leader while someone is still to be invited, and those signed up.
local function reminders()
    local keys,lines={}, {}
    local function add(at,leader,id,since)
        local left=at-now()
        if left<=SOON and left>-GRACE and at-since>SOON then
            keys[#keys+1]="start:"..leader..":"..id..":"..at
            lines[#lines+1]=string.format(T("%s: the group starts at %s."),leader,date("%H:%M",at))
        end
    end
    if LFG.on() then
        local ad=mine()
        if ad and ad.s[1] then add(ad.at,F.name,ad.id,ad.made or ad.id) end
        for leader,g in pairs(groups) do
            local asked=joined[leader]
            -- Signed up within the last minutes: they know.
            if place(g) and not F.roster[leader] then
                add(g.at,leader,g.id,asked and asked.state and now()-(GetTime()-asked.at) or 0)
            end
        end
    end
    table.sort(keys)
    return keys,lines
end
-- Things that change with time alone and need a new drawing.
local function drawn()
    local parts={}
    local ad=mine()
    if ad then for _,e in ipairs(ad.s) do parts[#parts+1]=e.n..(standing(e)) end end
    local with={}
    for leader in pairs(groups) do if together(leader) then with[#with+1]="="..leader end end
    table.sort(with)
    for _,leader in ipairs(with) do parts[#parts+1]=leader end
    return table.concat(parts,";")
end
local function beat()
    beating=false
    local changed=prune()
    local ad=mine()
    if ad then tellOld() end
    local state=drawn()
    if state~=drawnState then drawnState,changed=state,true end
    if table.concat((reminders()),";")~=remindKeys then paintAlert() end
    if ad and LFG.on() and G.members[F.name] then
        if now()>ad.at+GRACE then LFG.close()
        else publish(GetTime()-sentAt>=BEAT) end
    end
    if changed then redraw() else
        if visible() then
            for line,at in pairs(clocks) do
                local text,tint=clock(at)
                line:SetText(text)
                U.tint(line,tint)
            end
        end
    end
    schedule()
end
function schedule()
    if beating or not (mine() or next(groups)) then return end
    beating=true
    C_Timer.After(1,beat)
end

-- Notifications -----------------------------------------------------------------------
local ICON="Interface\\AddOns\\RaidManagerForever\\Media\\Icon"
-- The guild's own crest when the client can draw it, else the addon icon.
local function crest(f)
    local info
    if C_GuildInfo and C_GuildInfo.GetGuildTabardInfo then
        local ok,value=pcall(C_GuildInfo.GetGuildTabardInfo,"player")
        if ok and type(value)=="table" and (value.emblemFileID or 0)>0 then info=value end
    end
    f.icon:SetTexCoord(0,1,0,1)
    f.icon:SetVertexColor(1,1,1)
    f.back:SetVertexColor(1,1,1)
    if info then
        local drawn=SetSmallGuildTabardTextures
            and pcall(SetSmallGuildTabardTextures,"player",f.icon,f.back)
        if not drawn then
            f.icon:SetTexture(info.emblemFileID)
            local c,b=info.emblemColor,info.backgroundColor
            if c then f.icon:SetVertexColor(c.r,c.g,c.b) end
            f.back:SetTexture(136467)
            if b then f.back:SetVertexColor(b.r,b.g,b.b) end
        end
    else
        f.back:SetTexture(136467)
        f.icon:SetTexture(ICON)
    end
end
-- New listings (the setting), requests to my group and answers to my requests.
function paintAlert()
    local on=LFG.on()
    local listed={}
    if on and G.settings.lfgAlert~=false and H.tabShown(SECTION) then
        for leader in pairs(unseen) do listed[#listed+1]=leader..":"..groups[leader].id end
        table.sort(listed)
    end
    F.notify.set("lfg",listed,{title="Looking for Group",paint=crest,
        lines=function()
            local list={}
            for leader in pairs(unseen) do list[#list+1]=leader end
            return list
        end,
        open=function() LFG.open() LFG.seen() end,
        dismiss=function() LFG.seen() end})
    local asked,ad={},on and mine()
    if ad then
        for name,request in pairs(ad.q) do asked[#asked+1]=name..":"..ad.id..":"..request.at end
        table.sort(asked)
    end
    F.notify.set("request",asked,{title="Join request",icon="Interface\\Icons\\Spell_Holy_PrayerOfSpirit",keep=true,
        lines=function()
            local list={}
            for name,request in pairs(asks()) do
                list[#list+1]=string.format(T("%s wants to join your group (%s)."),name,request.role)
            end
            return list
        end,
        open=function() LFG.open() end})
    local answered={}
    if on then
        for leader,answer in pairs(replies) do answered[#answered+1]=leader..":"..answer.id..":"..answer.r..":"..answer.at end
        table.sort(answered)
    end
    F.notify.set("reply",answered,{title="Looking for Group",icon="Interface\\Icons\\INV_Misc_Note_01",
        lines=function()
            local list={}
            for leader,answer in pairs(replies) do list[#list+1]=string.format(T(answers[answer.r]),leader) end
            return list
        end,
        open=function() replies={} LFG.open() end,
        dismiss=function() replies={} end})
    local starting=reminders()
    remindKeys=table.concat(starting,";")
    F.notify.set("start",starting,{title="Group starts soon",icon="Interface\\Icons\\INV_Misc_PocketWatch_01",persist=true,
        lines=function() return (select(2,reminders())) end,
        open=function() LFG.open() end})
end

-- Small window: post in the guild too, close with the game listing, a join request ------
local function buildPopup()
    local f=CreateFrame("Frame","RaidManagerForeverLFGPopup",UIParent)
    -- First of all: a script cut short must not leave an empty window on the screen.
    f:Hide()
    f:SetSize(300,92)
    f:SetPoint("TOP",UIParent,"TOP",0,-228)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    U.style(U.panel(f,0,0,300,92),"window")
    local top=U.panel(f,0,0,300,92)
    local function line(x,y,w,h,tint,size,bold)
        local l=U.text(top,x,y,w,h,"")
        U.font(l,size,bold)
        U.tint(l,tint)
        return l
    end
    f.title=line(10,6,256,20,gold,M.fontMd,true)
    f.text=line(10,28,280,28,white,M.fontSm)
    f.text:SetWordWrap(true)
    f.close=U.button(top,272,6,20,20,"X",function() popupData=nil paintPopup() end)
    f.yes=U.button(top,10,60,136,M.btnH,"",function() f.press(f.yes,f.accept) end)
    U.style(f.yes,"primary")
    f.also=U.button(top,105,60,90,M.btnH,"",function() f.press(f.also,f.other) end)
    f.no=U.button(top,154,60,136,M.btnH,"",function() f.press(f.no,f.refuse) end)
    return f
end
local function dismiss() popupData=nil paintPopup() end
-- A button of the small window, with what is known about the request at that moment.
local function clicked(label)
    local data=popupData
    F.log("LFG","click "..label,data and data.name,data and data.kind or "no window",
        data and data.name and (asks()[data.name] and "request is open" or "request is gone") or nil)
end
function paintPopup()
    local data=popupData
    if not data then
        if popup then popup:Hide() end
        return
    end
    popup=popup or buildPopup()
    popup.press=function(b,fn) clicked(b.label:GetText()) if fn then fn() end end
    popup:SetScale((G.settings.uiScale or 85)/100)
    local title,text,yes,no,also
    if data.kind=="post" then
        title,text="Looking for Group","Post in the guild too?"
        yes,no="Post","Not now"
        popup.accept=function()
            dismiss()
            LFG.form(data.form)
        end
        popup.refuse=dismiss
    elseif data.kind=="close" then
        title,text="Looking for Group","The game listing is gone. Close the guild listing too?"
        yes,no="Close listing","Keep"
        popup.accept=function() dismiss() LFG.close() end
        popup.refuse=dismiss
    else
        local request=asks()[data.name]
        if not request then dismiss() return end
        title="Join request"
        text=string.format(T("%s wants to join your group (%s)."),data.name,request.role)
        yes,also,no="Invite","Accept","Decline"
        popup.accept=function() LFG.invite(data.name) end
        popup.other=function() LFG.accept(data.name) end
        if mine().at-now()>AHEAD then
            yes,also=also,yes
            popup.accept,popup.other=popup.other,popup.accept
        end
        popup.refuse=function() LFG.decline(data.name) end
    end
    popup.title:SetText(T(title))
    popup.text:SetText(T(text))
    popup.yes.label:SetText(T(yes))
    popup.no.label:SetText(T(no))
    -- Three buttons for a request, two for the rest.
    local width=also and 90 or 136
    U.place(popup.yes,10,60,width,M.btnH)
    U.place(popup.no,290-width,60,width,M.btnH)
    for _,b in ipairs({popup.yes,popup.no}) do
        b.label:ClearAllPoints()
        U.place(b.label,2,0,width-4,M.btnH)
    end
    popup.also:SetShown(also~=nil)
    if also then popup.also.label:SetText(T(also)) end
    popup:Show()
end

-- The game's group finder ------------------------------------------------------------
local function listedDungeons()
    if not (C_LFGList and C_LFGList.GetActiveEntryInfo) then return {} end
    local ok,entry=pcall(C_LFGList.GetActiveEntryInfo)
    if not ok or type(entry)~="table" then return {} end
    local ids=entry.activityIDs or {entry.activityID}
    local list={}
    if not F.readable(ids) or type(ids)~="table" then return list end
    for _,id in ipairs(ids) do
        local info=F.readable(id) and activityInfo(id)
        local name=isDungeon(info) and activityName(info)
        if name then list[#list+1]={id=id,n=name} end
    end
    return list
end
local function listingChanged(created)
    if created==true then
        local list=listedDungeons()
        if #list==0 or not LFG.on() or not H.tabShown(SECTION) or mine() or not canLead() then return end
        popupData={kind="post",form={a=list,game=true}}
        paintPopup()
    elseif C_LFGList and C_LFGList.HasActiveEntryInfo and not C_LFGList.HasActiveEntryInfo() then
        if popupData and popupData.kind=="post" then dismiss() end
        local ad=mine()
        if ad and ad.game then
            popupData={kind="close"}
            paintPopup()
        end
    end
end

-- Tab -----------------------------------------------------------------------------------
function LFG.open()
    if F.deferred(LFG.open) then return end
    if not F.mainVisible() then F.toggle(true) end
    H.go(SECTION)
end
local function stepper(s,x,y,r)
    s:badge(x,y+3,44,18,r,roleVariant[r][2],roleVariant[r][1])
    s:button(x+48,y,24,M.btnH,"-",function() draft.need[r]=math.max(0,draft.need[r]-1) LFG.drawForm() end)
    s:label(x+72,y,26,M.btnH,tostring(draft.need[r]),white,M.fontMd,true,"CENTER")
    s:button(x+98,y,24,M.btnH,"+",function() draft.need[r]=math.min(4,draft.need[r]+1) LFG.drawForm() end)
end
local function chosen(id)
    for i,a in ipairs(draft.a) do if a.id==id then return i end end
end
function LFG.drawForm()
    local s=H.modal(520,446,T(mine() and "Edit group" or "Create group"))
    s:label(18,44,200,18,T("Dungeons"),gold,M.fontMd,true)
    s:button(352,42,150,M.btnSmH,T(draft.all and "Only my level" or "All levels"),function()
        draft.all=not draft.all LFG.drawForm()
    end)
    local shown={}
    local all=LFG.activities()
    for _,a in ipairs(all) do if draft.all or a.fits or chosen(a.id) then shown[#shown+1]=a end end
    if #shown==0 then shown=all end
    -- A dungeon from the game listing may not be in the available list.
    for _,a in ipairs(draft.a) do
        local found=false
        for _,other in ipairs(shown) do if other.id==a.id then found=true end end
        if not found then table.insert(shown,1,a) end
    end
    local rows={{wq=true,n=T("Weekly quest")}}
    for _,a in ipairs(shown) do rows[#rows+1]=a end
    local list=s:scroll("lfgDungeons",18,66,484,170)
    for i,a in ipairs(rows) do
        local y=(i-1)*22
        local on
        if a.wq then on=draft.wq else on=chosen(a.id) end
        local function toggle()
            if a.wq then draft.wq=not draft.wq or nil
            elseif chosen(a.id) then table.remove(draft.a,chosen(a.id))
            else draft.a[#draft.a+1]={id=a.id,n=a.n} end
            LFG.drawForm()
        end
        local box=list:button(2,y+2,18,18,"",toggle,on and {"checked","checkMark"} or {"check",white})
        if on then H.symbol(box,15,1,1,16,"checkMark") end
        list:button(24,y,list.w-28,22,plain(a.n),toggle,{"nav",a.wq and gold or white},nil,true)
    end
    list:finish(#rows*22)
    local y=244
    if #all==0 then
        s:label(18,y-6,484,16,T("The game gave no dungeon list."),muted,M.fontSm)
    end
    y=256
    s:label(18,y,200,18,T("Looking for"),gold,M.fontMd,true)
    for i,r in ipairs(ROLES) do stepper(s,18+(i-1)*164,y+20,r) end
    y=308
    s:label(18,y,200,18,T("Starts in (minutes)"),gold,M.fontMd,true)
    for i,n in ipairs({0,5,10,15,30,60}) do
        s:button(18+(i-1)*48,y+20,44,M.btnH,tostring(n),function()
            draft.minutes,draft.custom,draft.at=n,"",nil LFG.drawForm()
        end,draft.custom=="" and draft.minutes==n and "on" or "plain")
    end
    local own=s:field(312,y+20,120,M.btnH,T("Other"),draft.custom,function(v)
        if v~=draft.custom then draft.at=nil end
        draft.custom=v
        if tonumber(v) then draft.minutes=tonumber(v) end
    end,true)
    own:SetNumeric(true)
    own:SetMaxLetters(4)
    y=360
    s:field(18,y,484,M.btnH,T("Short comment"),draft.t,function(v) draft.t=v end,true)
    s:button(18,400,110,M.btnLgH,T("Cancel"),H.close)
    s:button(352,400,150,M.btnLgH,T(mine() and "Save" or "Post"),function()
        if LFG.create(draft) then H.close() H.redraw() end
    end,"primary")
end
-- prefill: {a=dungeons,game=true} from the game listing.
function LFG.form(prefill)
    if not LFG.on() then return end
    if not canLead() then F.say("Only the group leader can post.") return end
    if F.deferred(function() LFG.form(prefill) end) then return end
    LFG.open()
    local ad=mine()
    local need=LFG.defaults()
    draft={a={},need=need,minutes=0,custom="",t=""}
    if ad then
        for i,a in ipairs(ad.a) do draft.a[i]={id=a.id,n=a.n} end
        draft.wq,draft.t,draft.game,draft.need,draft.at=ad.wq,ad.t or "",ad.game,(vacant(ad)),ad.at
        draft.minutes=math.max(0,math.ceil((ad.at-now())/60))
        draft.custom=tostring(draft.minutes)
    elseif prefill then
        for i,a in ipairs(prefill.a) do draft.a[i]={id=a.id,n=a.n} end
        draft.game=prefill.game
    end
    LFG.drawForm()
end
local function rolePicker(leader)
    local g=groups[leader]
    if not g then return end
    local s=H.modal(300,150,T("Want to join"))
    s:label(16,44,268,20,T("Choose your role"),muted)
    for i,r in ipairs(ROLES) do
        -- Leaders on an earlier version take a request for any role.
        local open=not g.ahead or g.need[r]>0
        local b=s:button(16+(i-1)*91,70,86,30,r,open and function()
            H.close()
            LFG.join(leader,r)
        end or nil,open and mainRole[F.me.main]==r and "primary" or "plain")
        b:SetEnabled(open)
    end
    s:button(184,112,100,M.btnH,T("Cancel"),H.close)
end

local function title(g)
    local parts={}
    if g.wq then parts[1]=T("Weekly quest") end
    for _,a in ipairs(g.a) do
        parts[#parts+1]=plain(activityName(activityInfo(a.id),a.n))
    end
    return table.concat(parts,"  /  ")
end
local function person(s,x,y,m,w)
    s:label(x,y,w,18,H.name({name=plain(m.n),classID=m.c}),white,M.fontMd,true)
    s:playerHover(x,y,w,18,m.n)
end
-- Returns the height of the card.
local function card(list,g,top,w,own)
    local asked=own and {} or nil
    if own then
        for name in pairs(asks()) do asked[#asked+1]=name end
        table.sort(asked)
    end
    local x,y,columns=10,54,0
    local places,here={}, {}
    for _,m in ipairs(g.m) do here[m.n]=true end
    -- On the own card held places are rows with buttons.
    local people=own and g.m or everyone(g.m,booked(g,g.m))
    local tag=T("signed up")
    local tagW=H.measure(tag,M.fontSm)+8
    for _,m in ipairs(people) do
        local width=H.measure(m.n,M.fontMd,true)+56+(here[m.n] and 0 or tagW)
        if columns>0 and x+width>w-10 then x,y,columns=10,y+22,0 end
        places[#places+1]={x,y,width,m}
        x,columns=x+width+8,columns+1
    end
    y=y+24
    local commentY=g.t and y
    if g.t then y=y+20 end
    local buttonsY=y+2
    y=buttonsY+M.btnH+8
    local signedY=y
    if own and #g.s>0 then y=y+20+#g.s*26 end
    local requestsY=y
    if own and #asked>0 then y=y+20+#asked*26 end
    if y>signedY then y=y+6 end
    local height=y
    list:glow(list:box(0,top,w,height,own and "cardSelected" or "card"))
    local name=list:label(10,top+6,w-90,20,title(g),gold,M.fontMd,true)
    name:SetWordWrap(false)
    list:full(name,10,top+6,w-90,20)
    local text,tint=clock(g.at)
    clocks[list:label(w-76,top+6,66,20,text,tint,M.fontLg,true,"RIGHT")]=g.at
    local leader={n=g.leader}
    for _,m in ipairs(g.m) do if m.n==g.leader then leader=m end end
    local lw=H.measure(leader.n,M.fontMd,true)+4
    person(list,10,top+30,leader,lw)
    local nx=lw+24
    if total(g.need)==0 then
        local over=#g.m+#booked(g,g.m)-5
        list:label(nx,top+30,w-nx-10,18,own and over>0 and string.format(T("More people than places: %d"),over)
            or T("Group is full"),own and over>0 and "danger" or green,M.fontSm)
    else
        list:label(nx,top+30,70,18,T("Needed:"),muted,M.fontSm)
    end
    nx=nx+H.measure(T("Needed:"),M.fontSm)+10
    for _,r in ipairs(ROLES) do
        if g.need[r]>0 then
            list:badge(nx,top+30,58,18,g.need[r].." "..r,roleVariant[r][2],roleVariant[r][1])
            nx=nx+62
        end
    end
    for _,p in ipairs(places) do
        local m=p[4]
        if m.r then list:badge(p[1],top+p[2],40,18,m.r,roleVariant[m.r][2],roleVariant[m.r][1])
        else list:badge(p[1],top+p[2],40,18,"?",muted) end
        local tail=here[m.n] and 0 or tagW
        person(list,p[1]+46,top+p[2],m,p[3]-46-tail)
        if tail>0 then list:label(p[1]+p[3]-tail,top+p[2],tail,18,tag,muted,M.fontSm) end
    end
    if g.t then
        list:full(list:label(10,top+commentY,w-20,18,plain(g.t),muted,M.fontSm),10,top+commentY,w-20,18)
    end
    if own then
        list:button(10,top+buttonsY,110,M.btnH,T("Edit"),function() LFG.form() end,"soft")
        list:button(126,top+buttonsY,130,M.btnH,T("Close listing"),function() LFG.close() end,"bad")
        local calls=callable(mine(),g.m)
        if #g.s>0 then
            local b=list:button(262,top+buttonsY,math.min(170,w-272),M.btnH,string.format(T("Invite all (%d)"),#calls),
                #calls>0 and function() LFG.inviteAll() end or nil,"primary")
            b:SetEnabled(#calls>0)
            list:label(10,top+signedY,w-20,18,T("Signed up"),gold,M.fontSm,true)
        end
        -- Where else a guildmate holds a place.
        local function elsewhere(who)
            for _,other in pairs(groups) do
                for _,e in ipairs(other.s) do if e.n==who then return other.leader end end
            end
        end
        local buttons=math.min(96,math.floor((w-150)/3)-4)
        local function row(at,who,role,class,count)
            list:badge(10,at+3,40,18,role,roleVariant[role][2],roleVariant[role][1])
            local room=w-56-(buttons+4)*count-14
            local nameW=math.min(room,H.measure(who,M.fontMd,true)+6)
            person(list,56,at+3,{n=who,c=class},nameW)
            return 56+nameW+6,room-nameW-6
        end
        local function button(at,n,label,fn,theme)
            list:button(w-10-n*(buttons+4)+4,at,buttons,M.btnH,T(label),fn,theme)
        end
        for i,e in ipairs(g.s) do
            local at=top+signedY+20+(i-1)*26
            local x,room=row(at,e.n,e.r,e.c,2)
            local word,tint=standing(e)
            local note,other=T(word),elsewhere(e.n)
            if other then note=note..", "..string.format(T("also with %s"),plain(other)) end
            if room>20 then list:full(list:label(x,at+3,room,18,note,tint,M.fontSm),x,at+3,room,18) end
            button(at,2,"Invite",function() LFG.invite(e.n) end)
            button(at,1,"Remove",function() LFG.remove(e.n) end)
        end
        if #asked>0 then list:label(10,top+requestsY,w-20,18,T("Requests"),gold,M.fontSm,true) end
        local ahead=g.at-now()>AHEAD
        for i,who in ipairs(asked) do
            local at=top+requestsY+20+(i-1)*26
            local member=G.members[who]
            local x,room=row(at,who,asks()[who].role,member and member.class,3)
            local other=elsewhere(who)
            if other and room>20 then
                list:full(list:label(x,at+3,room,18,string.format(T("also with %s"),plain(other)),muted,M.fontSm),x,at+3,room,18)
            end
            button(at,3,"Accept",function() LFG.accept(who) end,ahead and "primary" or "plain")
            button(at,2,"Invite",function() LFG.invite(who) end,ahead and "plain" or "primary")
            button(at,1,"Decline",function() LFG.decline(who) end)
        end
    else
        list:button(10,top+buttonsY,110,M.btnH,T("Whisper"),function() H.whisper({name=g.leader}) end)
        local mineJoin,held=joined[g.leader],place(g)
        local state=mineJoin and mineJoin.state
        -- A leader who takes sign-ups keeps the request; an earlier version may be asked again after a minute.
        local pending=mineJoin and not state and (g.ahead or GetTime()-mineJoin.at<60)
        local inside=together(g.leader)
        local note=inside and "You are in this group" or state=="INVITED" and "Invited" or (held or state=="ACCEPTED") and "You are signed up"
            or pending and "Request sent" or total(g.need)==0 and "Group is full"
        local b=list:button(126,top+buttonsY,150,M.btnH,T(note or "Want to join"),not note and function() rolePicker(g.leader) end or nil,
            note and "plain" or "primary")
        b:SetEnabled(not note)
        local x=282
        if g.ahead and not inside and (held or pending or state=="ACCEPTED") then
            list:button(x,top+buttonsY,110,M.btnH,T(pending and "Cancel request" or "Leave"),function() LFG.leave(g.leader) end)
            x=x+120
        end
        if g.away and w-x>40 then list:label(x,top+buttonsY,w-x-10,M.btnH,T("leader offline"),muted,M.fontSm) end
    end
    return height
end

H.onOpen[SECTION]=function() LFG.ask() end
H.builders[SECTION]=function(s)
    clocks={}
    local ad=mine()
    s:label(0,0,s.w-170,28,T("Looking for Group"),gold,M.fontLg,true)
    local note
    if not G.active() or not G.key then note="Join a guild to use Looking for Group."
    elseif not G.shares("LFG") then note="Looking for Group exchange is off. Turn it on in Settings."
    elseif not ad and not canLead() then note="Only the group leader can post." end
    if LFG.on() and not ad then
        local b=s:button(s.w-160,0,160,M.btnLgH,T("Create group"),canLead() and function() LFG.form() end or nil,"primary")
        b:SetEnabled(canLead())
    end
    local top=36
    if note then
        s:label(0,top,s.w,18,T(note),gold,M.fontSm)
        top=top+22
    end
    if not LFG.on() then return end
    local ordered={}
    for _,g in pairs(groups) do ordered[#ordered+1]=g end
    table.sort(ordered,function(a,b) if a.at~=b.at then return a.at<b.at end return a.leader<b.leader end)
    local list=s:scroll("lfg",0,top,s.w,s.h-top)
    local y,w=0,list.w
    if ad then
        local need,members=vacant(ad)
        y=y+card(list,{leader=F.name,a=ad.a,wq=ad.wq,t=ad.t,at=ad.at,m=members,s=booked(ad,members),need=need},y,w,true)+8
    end
    for _,g in ipairs(ordered) do y=y+card(list,g,y,w)+8 end
    if y==0 then list:label(0,28,w,30,T("No groups are looking for members right now."),muted,M.fontMd,false,"CENTER") end
    list:finish(y)
    if F.mainVisible() then LFG.seen() end
end

-- Lifecycle -----------------------------------------------------------------------------
-- A guild change or a new login: nothing from before may stay.
function LFG.reset()
    groups,joined,unseen,known,replies,gone={}, {}, {}, {}, {}, {}
    sentState,askedAt,answeredAt,popupData=nil,-100,-100,nil
    paintPopup()
    paintAlert()
end
-- After a new login the listing stays while its start is ahead or places are held.
local function discard()
    if not relogged or not G.key then return end
    relogged=false
    local ad=mine()
    if ad and now()<=ad.at+GRACE and (now()<ad.at or ad.s[1]) then return end
    forget()
end
local function entered(initial)
    if initial~=true then return end
    relogged=true
    discard()
end
function LFG.login()
    discard()
    local db=G.db
    C_Timer.After(4+math.random()*3,function()
        if G.db~=db then return end
        LFG.ask()
        publish(true)
        schedule()
        redraw()
    end)
end
function LFG.shares(on)
    if on then
        askedAt=-100
        LFG.login()
    else
        local ad=mine()
        if ad then G.message({c="LFG_END",id=ad.id},nil,"lfg") forget() end
        LFG.reset()
    end
end
LFG.events={
    PLAYER_ENTERING_WORLD=entered,
    GROUP_ROSTER_UPDATE=function()
        -- Already in their group: the answer is old news.
        for leader in pairs(replies) do
            if F.roster[leader] then replies[leader]=nil paintAlert() end
        end
        LFG.changed()
    end,
    PLAYER_ROLES_ASSIGNED=LFG.changed,
    ROLE_CHANGED_INFORM=LFG.changed,
    PARTY_LEADER_CHANGED=LFG.changed,
    UNIT_NAME_UPDATE=LFG.changed,
    LFG_LIST_ACTIVE_ENTRY_UPDATE=listingChanged,
}
local frame=CreateFrame("Frame")
for event in pairs(LFG.events) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,...)
    if not F.me or not G.live or not G.db then return end
    local args={...}
    xpcall(function() LFG.events[event](unpack(args)) end,F.captureError)
end)
