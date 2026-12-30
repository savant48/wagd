local _, F = ...
-- "Start invites": a beacon record in G.db.EVENTS["i:<event>"] tells confirmed
-- players to whisper the raid leader, whose client queues the game invites.
local G,H,T,U=F.guild,F.hub,F.T,F.ui
local M=U.M
local I={}
G.invites=I

local LIMIT=40
local queue,queued,pending={}, {}, {}
local sending,ticker,formed,rosterAsked=false,nil,false,0
local expected,failure,accepted=nil,nil,false
local dismissed,pushed,heard={}, {}, {}
local scheduled,headerKey=false,nil
local repeated,chased=-100,-100
local popup

local function now() return GetServerTime() end
local function event(id)
    local ev=G.db and G.db.EVENTS[id]
    if ev and not ev.deleted and ev.startTs then return ev end
end
local function beacon(id)
    local b=G.db and G.db.EVENTS["i:"..id]
    if b and b.active and now()<b.expiresAt and event(id) then return b end
end
local function beacons()
    local list={}
    for key,v in pairs(G.db and G.db.EVENTS or {}) do
        if key:sub(1,2)=="i:" and beacon(v.event) then list[#list+1]=v end
    end
    table.sort(list,function(a,b) return a.rev>b.rev end)
    return list
end
local function mine()
    for _,b in ipairs(beacons()) do if b.rl==F.name then return b end end
end
local function status(id,name)
    local ev=event(id)
    if ev and G.leftEvent(id,ev,name) then return "Cancelled" end
    local a=G.db.EVENTS["r:"..id..":"..name]
    if a then return a.status end
    return ev and name==ev.owner and "Confirmed" or "Pending"
end
local function title(ev) return ev.title and ev.title~="" and G.plain(ev.title) or ev.raid end

local function joinable(b)
    if not G.active() or b.rl==F.name or F.roster[b.rl] or status(b.event,F.name)~="Confirmed" then return false end
    local m=G.members[b.rl]
    -- A packet straight from the leader is newer than a cold guild roster.
    return not m or m.online or GetTime()-(heard[b.rl] or -100)<60
end

-- Raid leader ---------------------------------------------------------------
local function clearQueue()
    queue,queued,pending={}, {}, {}
end

local function invite(name)
    pending[name]=GetTime()
    F.log("INVITE","sent",name)
    C_PartyInfo.InviteUnit(name)
end

local function take()
    local name=table.remove(queue,1)
    queued[name]=nil
    return name
end

local function refuse(name,id,reason)
    F.log("INVITE","refused",name,reason)
    G.message({c="INV_ERR",e=id,r=reason},name)
end

local flush
local function step()
    sending=false
    if not mine() or not IsInRaid() or not UnitIsGroupLeader("player") or #queue==0 then return end
    local name=take()
    if not F.roster[name] then
        if GetNumGroupMembers()>=LIMIT then refuse(name,mine().event,"FULL")
        else invite(name) end
    end
    flush()
end

flush=function()
    for name,at in pairs(pending) do
        if F.roster[name] or GetTime()-at>=60 then pending[name]=nil end
    end
    if not mine() or IsInGroup() and not UnitIsGroupLeader("player") or #queue==0 then return end
    if IsInRaid() then
        if not sending then
            sending=true
            C_Timer.After(.15,step)
        end
    elseif IsInGroup() then
        C_PartyInfo.ConvertToRaid()
    else
        -- A party holds five: the leader and four open invites.
        local open=0
        for _,at in pairs(pending) do if GetTime()-at<30 then open=open+1 end end
        while #queue>0 and open<4 do
            local name=take()
            if not F.roster[name] then invite(name) open=open+1 end
        end
    end
end

function I.request(name,id)
    if type(id)~="string" or not G.db then return end
    local b=beacon(id)
    if not b or b.rl~=F.name then refuse(name,id,"STOPPED") return end
    -- Join is offered only to a confirmed player, so the request confirms by itself: our copy
    -- of the answer may still be on the way, or older than the one it was offered for.
    if not G.members[name] or F.roster[name] then F.log("INVITE","request ignored",name,F.roster[name] and "already here" or "not in the guild") return end
    F.log("INVITE","request",name)
    if IsInGroup() and not UnitIsGroupLeader("player") then refuse(name,id,"NOT_LEADER") return end
    if GetNumGroupMembers()>=LIMIT then refuse(name,id,"FULL") return end
    -- Asking again after a missed invite sends a fresh one.
    if pending[name] and GetTime()-pending[name]>=10 then pending[name]=nil end
    if not queued[name] and not pending[name] then
        queued[name]=true
        queue[#queue+1]=name
    end
    flush()
end

local function deactivate(b)
    local v=G.copy(b)
    v.active=false
    G.put("EVENTS","i:"..b.event,v,"EVENT_INVITES")
end

function I.stop(id)
    local b=G.db and G.db.EVENTS["i:"..id]
    if not b or not b.active then return end
    if b.rl==F.name then clearQueue() formed=false end
    deactivate(b)
    I.update()
end

function I.start(id)
    local ev=G.active() and event(id)
    if not ev or G.orphan(ev) or not G.manages(ev) then return end
    if IsInGroup() and not UnitIsGroupLeader("player") then
        F.say("You must be the group leader to start invites.")
        return
    end
    for _,b in ipairs(beacons()) do
        if b.rl==F.name and b.event~=id then deactivate(b) end
    end
    clearQueue()
    formed,repeated=false,GetTime()
    if not G.put("EVENTS","i:"..id,{event=id,ts=ev.startTs,active=true,rl=F.name,
        expiresAt=math.max(now()+2700,ev.endTs)},"EVENT_INVITES") then return end
    if IsInGroup() and not IsInRaid() then C_PartyInfo.ConvertToRaid() end
    I.update()
end

-- The player moved to another team: stop inviting for the old one.
function I.leaveTeam(team)
    local b=mine()
    if b and G.eventTeam(event(b.event))==team then I.stop(b.event) end
end

-- A confirmed player just logged in: hand them the beacon directly.
function I.arrived(name)
    local b=G.db and mine()
    if not b or F.roster[name] or status(b.event,name)~="Confirmed" then return end
    if GetTime()-(pushed[name] or -100)<20 then return end
    pushed[name]=GetTime()
    local db=G.db
    C_Timer.After(3,function()
        if G.db==db and beacon(b.event) and not F.roster[name] then G.push("EVENTS","i:"..b.event,name) end
    end)
end

local function tick()
    if not G.db then return end
    for key,v in pairs(G.db.EVENTS) do
        if key:sub(1,2)=="i:" and v.active and v.rl==F.name and (now()>=v.expiresAt or not event(v.event)) then
            clearQueue()
            if event(v.event) then deactivate(v) end
        end
    end
    if not mine() then
        ticker:Cancel()
        ticker=nil
        I.update()
        return
    end
    -- Logins reach GUILD_ROSTER_UPDATE only after a roster request.
    if GetTime()-rosterAsked>=15 then
        rosterAsked=GetTime()
        if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
    end
    -- A beacon is sent once, and a player in a loading screen or a lockdown never hears it.
    -- The same record again is ignored by every version that already has it.
    local b=mine()
    if b and GetTime()-repeated>=30 then
        repeated=GetTime()
        local key="i:"..b.event
        if not G.db.dirty["EVENTS:"..key] then G.message({c="SYNC_DATA",d="EVENTS",k=key,v=b},nil,"beacon") end
    end
    flush()
end

-- Confirmed player -------------------------------------------------------------
function I.join(id)
    local b=beacon(id)
    if not b or not joinable(b) then F.log("INVITE","join failed",b and b.rl,b and "not joinable" or "invites stopped") return end
    F.log("INVITE","join",b.rl,IsInGroup() and "in a group" or F.locked() and "chat locked" or nil)
    if IsInGroup() then
        failure={event=id,text="Leave your current group first."}
        F.say(failure.text)
    elseif F.locked() then
        failure={event=id,text="Wait until combat ends."}
        F.say(failure.text)
    else
        local request={rl=b.rl,event=id,till=GetTime()+15}
        expected,failure=request,nil
        G.message({c="INV_REQ",e=id},b.rl)
        C_Timer.After(15,function()
            if expected==request then
                expected=nil
                F.log("INVITE","no response",b.rl)
                failure={event=id,text="No response from Raid Leader."}
                I.update()
            end
        end)
    end
    I.update()
end

local refusals={FULL="Raid group is full.",STOPPED="Invites have stopped.",NOT_LEADER="The Raid Leader cannot invite right now."}
function I.refused(name,id,reason)
    if not expected or name~=expected.rl or id~=expected.event or not refusals[reason] then return end
    expected=nil
    F.log("INVITE","leader refused",name,reason)
    failure={event=id,text=refusals[reason]}
    F.say(failure.text)
    I.update()
end

function I.heard(name)
    heard[name]=GetTime()
    I.update()
end

function G.events.PARTY_INVITE_REQUEST(inviter)
    if not F.readable(inviter) then return end
    -- Only the leader we just asked, and only for a short while.
    if not expected or G.name(inviter)~=expected.rl or GetTime()>=expected.till then
        F.log("INVITE","game invite",G.name(inviter),"left to the player")
        return
    end
    F.log("INVITE","game invite",G.name(inviter),"accepted")
    AcceptGroup()
    expected,accepted=nil,true
    if StaticPopup_FindVisible then
        local dialog=StaticPopup_FindVisible("PARTY_INVITE")
        -- Without this, hiding the dialog would decline the invite.
        if dialog then dialog.inviteAccepted=1 end
    end
end

-- Called after F.roster is rebuilt.
function I.roster()
    if not G.db then return end
    if accepted and IsInGroup() then
        accepted=false
        if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
    end
    local b=mine()
    if b then
        if formed and not IsInGroup() or IsInGroup() and not UnitIsGroupLeader("player") then
            -- The raid was left or handed over: another leader may start again.
            clearQueue()
            formed=false
            deactivate(b)
        else
            if IsInRaid() then formed=true end
            flush()
        end
    end
    I.update()
end

-- Popup ----------------------------------------------------------------------
local function buildPopup()
    local f=CreateFrame("Frame","RaidManagerForeverInvitePopup",UIParent)
    -- First of all: a script cut short must not leave an empty window on the screen.
    f:Hide()
    f:SetSize(284,86)
    f:SetPoint("TOP",UIParent,"TOP",0,-130)
    f:SetFrameStrata("DIALOG")
    -- The main window is a DIALOG too: this lies over it.
    f:SetFrameLevel(U.over)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    local back=U.panel(f,0,0,284,86)
    U.style(back,"window")
    local glow=U.panel(f,0,0,284,86)
    -- Two one unit rings: a two unit gold frame that follows the popup's corners.
    for inset=0,1 do
        local ring=F.ThemeManager.shape(glow,"BACKGROUND",inset,true)
        local function paint() ring:SetColorTexture(F.ui.rgb("alertRing")) end
        paint()
        F.ThemeManager.onRestyle(paint)
    end
    f.pulse=glow:CreateAnimationGroup()
    local alpha=f.pulse:CreateAnimation("Alpha")
    alpha:SetFromAlpha(0.2)
    alpha:SetToAlpha(1)
    alpha:SetDuration(0.75)
    f.pulse:SetLooping("BOUNCE")
    local top=U.panel(f,0,0,284,86)
    top:SetFrameLevel(glow:GetFrameLevel()+2)
    local function line(x,y,w,tint,size,bold,align)
        local l=U.text(top,x,y,w,20,"",nil,align)
        U.font(l,size,bold)
        U.tint(l,tint)
        l:SetWordWrap(false)
        return l
    end
    f.title=line(10,6,220,H.gold,M.fontMd,true)
    f.close=U.button(top,256,6,20,20,"X",function()
        local b=f.event and beacon(f.event)
        if b then dismissed[f.event]=b.rev end
        I.update()
    end)
    f.name=line(10,30,214,H.white,M.fontMd,true)
    f.role=line(228,30,46,H.gold,M.fontXs,true,"RIGHT")
    f.info=line(10,56,166,H.muted,M.fontSm,false)
    f.join=U.button(top,178,54,96,M.btnH,"",function() if f.event then I.join(f.event) end end)
    U.style(f.join,"primary")
    return f
end

-- The icon stays while there is a raid to join, with the popup open or closed.
local function announce(open)
    local keys={}
    for i,b in ipairs(open) do keys[i]=b.event..":"..b.rev end
    F.notify.set("invite",keys,{title="Raid assembly",icon="Interface\\Icons\\INV_Letter_15",keep=true,
        lines=function()
            local list={}
            for i,b in ipairs(open) do
                local ev=event(b.event)
                if ev then list[#list+1]=title(ev).."  -  "..string.format(T("RL: %s"),b.rl) end
            end
            return list
        end,
        open=function()
            dismissed[open[1].event]=nil
            I.update()
        end})
end

local function paintPopup()
    local shown
    local open={}
    if G.active() then
        for _,b in ipairs(beacons()) do
            if joinable(b) then
                open[#open+1]=b
                if not shown and dismissed[b.event]~=b.rev then shown=b end
            end
        end
    end
    announce(open)
    if not shown then
        if popup then popup.pulse:Stop() popup:Hide() end
        return
    end
    popup=popup or buildPopup()
    local ev=event(shown.event)
    local answer=G.db.EVENTS["r:"..shown.event..":"..F.name]
    local waiting=expected and expected.event==shown.event
    local note=IsInGroup() and "Leave your current group first."
        or failure and failure.event==shown.event and failure.text
    popup.event=shown.event
    popup:SetScale((G.settings.uiScale or 85)/100)
    popup.title:SetText(T("Raid assembly"))
    popup.name:SetText(title(ev))
    popup.role:SetText(answer and answer.role or ev.invites[F.name] or H.main)
    popup.info:SetText(note and T(note) or string.format(T("RL: %s"),shown.rl))
    U.tint(popup.info,note and "warnText" or H.muted)
    popup.join.label:SetText(T(waiting and "Waiting..." or "Join"))
    popup.join:SetEnabled(not waiting)
    popup:Show()
    if waiting then popup.pulse:Stop() elseif not popup.pulse:IsPlaying() then popup.pulse:Play() end
end

-- Hub header and calendar ----------------------------------------------------
-- What the header button does right now: stop my beacon, join one, or start.
local function headerAction()
    if not G.active() then return end
    local b=mine()
    if b then return "stop",b.event end
    for _,other in ipairs(beacons()) do
        if joinable(other) then return "join",other.event end
    end
    local best,rank
    for id,ev in pairs(G.db.EVENTS) do
        if not id:match("^%a:") and event(id) and now()>=ev.startTs-3600 and now()<=ev.endTs and not G.orphan(ev) and G.manages(ev) then
            -- My own event, then one of my team, then anybody's.
            local team=G.eventTeam(ev)
            local score=(ev.owner==F.name and 0 or team and team==G.team(F.name) and 1e10 or 2e10)+ev.startTs
            if not rank or score<rank then best,rank=id,score end
        end
    end
    if best then return "start",best end
end

local styles={start={"Start invites","soft"},stop={"Stop invites","bad"},join={"Join raid","good"}}
local function run(action,id)
    if action=="start" then I.start(id) elseif action=="stop" then I.stop(id) else I.join(id) end
end

local function tooltip(button,id)
    local ev=event(id)
    if not ev then return end
    local total,inside,seen=0,0,{}
    local function count(name)
        if seen[name] then return end
        seen[name]=true
        if status(id,name)=="Confirmed" then
            total=total+1
            if F.roster[name] then inside=inside+1 end
        end
    end
    count(ev.owner)
    for _,record in pairs(G.db.EVENTS) do
        if record.event==id and record.player then count(record.player) end
    end
    GameTooltip:SetOwner(button,"ANCHOR_BOTTOM")
    GameTooltip:SetText(title(ev))
    GameTooltip:AddLine(string.format(T("In raid: %d / %d confirmed"),inside,total),1,1,1)
    GameTooltip:Show()
end

-- The same action for the quick panel.
I.quick,I.run=headerAction,run
function I.header(surface,w,y,edge,slide)
    local action,id=headerAction()
    headerKey=action and action..id
    if not action then return end
    -- "slide": the sync buttons stand in the place of the rank badge.
    local x,width=w-664+slide,128
    if x<edge+6 then
        -- Narrow window: take the free Sync slot, else the rank badge.
        if G.settings.autoUpdate~=false then x,width=w-394+slide,126
        elseif slide>0 then
            x,width=w-394+slide,126
            if H.manualSync then H.manualSync:SetScript("OnUpdate",nil) H.manualSync:Hide() H.manualSync=nil end
        else x,width=w-263,140 if H.rankBadge then H.rankBadge:Hide() H.rankBadge=nil end end
    end
    local button=surface:button(x,y,width,M.btnH,T(styles[action][1]),function() run(action,id) end,styles[action][2])
    H.inviteButton=button
    if action=="stop" then
        button.enter=function() tooltip(button,id) end
        button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    else
        button:SetScript("OnLeave",nil)
    end
end

-- Calendar event card; returns the next free row.
function I.card(list,id,top,w)
    local ev=event(id)
    if not ev then return top end
    local active=G.db.EVENTS["i:"..id]
    active=active and beacon(id)
    local action
    if active and active.rl==F.name then action="stop"
    elseif active and joinable(active) then action="join"
    elseif not G.orphan(ev) and G.manages(ev) and now()<=ev.endTs and not G.db.EVENTS["l:"..id]
        and (ev.startTs-now()<7200 or date("%Y%m%d",ev.startTs)==date("%Y%m%d",now())) then action="start" end
    if not action then return top end
    list:button(11,top,w-22,M.btnLgH,T(styles[action][1]),function() run(action,id) end,styles[action][2])
    return top+M.btnLgH+6
end

-- The guild roster is a cache: a leader who logged in after our last request still reads
-- offline there, and would be judged by that. The leader asks for his side every 15 s.
local function chaseRoster()
    if not G.active() or GetTime()-chased<15 or not (C_GuildInfo and C_GuildInfo.GuildRoster) then return end
    for _,b in ipairs(beacons()) do
        local m=G.members[b.rl]
        if b.rl~=F.name and m and not m.online and not F.roster[b.rl] and status(b.event,F.name)=="Confirmed" then
            chased=GetTime()
            C_GuildInfo.GuildRoster()
            return
        end
    end
end

-- Redraw what depends on beacons, group membership and time.
local function refresh(clock)
    scheduled=false
    if G.db and mine() and not ticker then ticker=C_Timer.NewTicker(1,tick) end
    chaseRoster()
    paintPopup()
    if H.win and H.win:IsShown() and G.active() and not H.overlay.frame:IsShown() then
        local action,id=headerAction()
        if (action and action..id)~=headerKey then H.draw()
        elseif H.section==3 and not clock then H.redraw() end
    end
end
local watching
function I.update()
    -- The header window opens an hour before the start and beacons expire silently.
    if not watching then watching=C_Timer.NewTicker(20,function() if G.db then refresh(true) end end) end
    if scheduled then return end
    scheduled=true
    C_Timer.After(0,function() refresh() end)
end
