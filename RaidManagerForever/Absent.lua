local _,F=...
-- People who accepted an event and were on none of its bosses. Nobody gets a bad mark by
-- itself: the raid leader decides about each one in a small window after the raid.
local G,H,U,T=F.guild,F.hub,F.ui,F.T
local A={}
G.absent=A
local now=GetServerTime

local function cameTo(run)
    local came={}
    for _,b in ipairs(run and run.bosses or {}) do
        for name in pairs(b.players or {}) do came[name]=true end
    end
    return came
end
function A.marks(id)
    local v=G.db.EVENTS["n:"..id]
    return v and v.marks or {}
end
-- Names, and how many of them nobody has decided about yet.
function A.list(id)
    local v=G.db.EVENTS[id]
    local run=v and not v.deleted and not v.auto and G.eventLoot(id,nil,true)
    if not run then return {},0 end
    local came,marks,names,open=cameTo(run),A.marks(id),{},0
    for _,a in pairs(G.db.EVENTS) do
        if a.event==id and a.player and a.status=="Confirmed" and a.player~=F.name and G.members[a.player]
            and not came[a.player] and not G.leftEvent(id,v,a.player) then
            names[#names+1]=a.player
            if not marks[a.player] then open=open+1 end
        end
    end
    table.sort(names)
    return names,open
end
function A.mark(id,name,value)
    if not G.edit() then return end
    local marks=G.copy(A.marks(id))
    marks[name]=value
    G.put("EVENTS","n:"..id,{event=id,ts=G.db.EVENTS[id].startTs,marks=marks},"EVENT_UPD",1.5)
end

-- The window ---------------------------------------------------------------------
local W=420
local popup,shown
function A.hide()
    if popup then popup.frame:Hide() end
    shown=nil
end
-- late: opened at a login long after the raid, so it says which raid it was.
function A.show(id,late)
    local names=A.list(id)
    local v=G.db.EVENTS[id]
    if not v or #names==0 then return A.hide() end
    if not popup then
        local f=CreateFrame("Frame","RaidManagerForeverAbsentPopup",UIParent)
        f:SetPoint("TOP",UIParent,"TOP",0,-150)
        -- Its button is in the calendar, so it lies above the main window.
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetClampedToScreen(true)
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self) self:StartMoving() end)
        f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        U.style(f,"modal")
        f:SetSize(W,200)
        popup={frame=f,surface=H.surface(f,0,0,W,200,1)}
        table.insert(UISpecialFrames,"RaidManagerForeverAbsentPopup")
    end
    shown={id=id,late=late}
    local rows=math.min(#names,8)*34
    local top=late and 96 or 58
    local total=top+rows+52
    popup.frame:SetSize(W,total)
    popup.frame:SetScale((G.settings.uiScale or 85)/100)
    local m=popup.surface
    m.frame:SetSize(W,total)
    m.w,m.h=W,total
    m:begin()
    m:label(16,10,W-70,22,T("Accepted but did not come"),H.gold,U.M.fontMd,true)
    m:button(W-40,8,28,24,"X",A.hide,"plain")
    if late then
        m:label(16,34,W-32,18,G.plain(v.title)..(v.title~=v.raid and "   •   "..v.raid or ""),H.white,12,true)
        m:label(16,52,W-32,18,date("%d.%m.%Y   %H:%M",v.startTs).."–"..date("%H:%M",v.endTs),H.muted,11)
        m:label(16,72,W-32,18,T("Decide about each player."),H.muted,11)
    else
        m:label(16,34,W-32,18,T("Decide about each player."),H.muted,11)
    end
    local marks=A.marks(id)
    local list=m:scroll("absent",14,top,W-28,rows)
    for i,name in ipairs(names) do
        local y=(i-1)*34
        list:box(0,y,list.w,30,"inset")
        list:label(10,y,list.w-220,30,H.nick(name),H.white,12,true)
        list:playerHover(10,y,list.w-220,30,name)
        for n,value in ipairs({"Agreed","No-show"}) do
            local on=marks[name]==value
            list:button(list.w-206+(n-1)*103,y+3,99,24,T(value),function()
                A.mark(id,name,value)
                A.show(id,late)
            end,n==1 and (on and "goodActive" or "good") or on and "badActive" or "bad")
        end
    end
    list:finish(#names*34,0)
    m:button(W-134,total-40,120,28,T("Done"),A.hide,"primary")
    popup.frame:Show()
end
function A.refresh()
    if popup and popup.frame:IsShown() and shown and G.db then A.show(shown.id,shown.late) end
end

-- When ---------------------------------------------------------------------------
local function ownRun(run)
    for _,r in pairs(F.Loot.history or {}) do
        if r.lockID==run.lockID and F.Loot.raidName(r.raid,r.map)==run.raid then return r end
    end
end
-- Whoever led the raid; its event's owner when the leader has no role or no addon.
local function judge(v,run)
    local leader=run.leader
    if leader and G.edit(nil,leader) and G.usesAddon(leader) then return leader end
    return v.owner
end
-- Leaving the group ends the raid at once. After a logout or 20 minutes outside the raid
-- may still go on without this player, so the event's own time has to be over too.
local function due(v,run)
    local mine=ownRun(run)
    if not mine then return now()>=v.endTs,true end
    if G.raidOver(mine,true) then return true,mine.loggedOut end
    if not G.raidOver(mine) then return false end
    if F.raiding() or mine.loggedOut then return now()>=v.endTs,mine.loggedOut end
    return true
end
function A.check()
    if not G.edit() or InCombatLockdown() or IsInInstance() and F.locked() or popup and popup.frame:IsShown() then return end
    local asked=RaidManagerForeverDB.absentAsked or {}
    RaidManagerForeverDB.absentAsked=asked
    for id,at in pairs(asked) do if now()-at>3456000 then asked[id]=nil end end
    for id,v in pairs(G.db.EVENTS) do
        if v.startTs and not v.deleted and not v.auto and not asked[id] and v.startTs<now() then
            -- Records of earlier versions do not say who led: those raids are left alone.
            local saved=G.db.EVENTS["l:"..id]
            local run=not (saved and saved.run and not saved.run.leader) and G.eventLoot(id,nil,true)
            if run and judge(v,run)==F.name then
                local ready,late=due(v,run)
                local _,open=A.list(id)
                if ready and open>0 then
                    asked[id]=now()
                    return A.show(id,late)
                end
            end
        end
    end
end
