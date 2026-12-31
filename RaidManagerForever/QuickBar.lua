local _, F = ...
-- Quick panel: the everyday actions in a small window of its own, in three sizes: a grid,
-- a strip and a single button. It has no secure buttons, so it may be moved and hidden at
-- any time; the game's protected actions stay in their own windows. It never shows in combat.
local T,U=F.T,F.ui
local M=U.M
local Q={}
F.quick=Q

local ICON="Interface\\AddOns\\RaidManagerForever\\Media\\Icon"
local PULL=10
-- "raised": asked for by hand, so it lies over the main window. On its own it stays under
-- every window: in a raid it must not sit on what the player is working with.
local frame,fighting,raised

-- {view="grid"|"strip"|"mini", open=, dismissed=, auto=, x=, y=}; dismissed: the character
-- who closed it in the raid they are in (true in earlier versions).
local function saved()
    RaidManagerForeverDB.quick=RaidManagerForeverDB.quick or {}
    return RaidManagerForeverDB.quick
end
local function inRaid() return IsInRaid() and true or false end
local function inCombat() return fighting or InCombatLockdown and InCombatLockdown() and true or false end
function Q.auto() return saved().auto~=false end
-- Wanted on screen, combat aside: opened by hand, or in a raid and not closed there.
function Q.wanted()
    local v=saved()
    return v.open or Q.auto() and inRaid() and not F.battleground() and not (v.dismissed==true or v.dismissed==F.name) or false
end

-- Actions -----------------------------------------------------------------------
local function leads()
    return inRaid() and (UnitIsGroupLeader("player")
        or UnitIsGroupAssistant and UnitIsGroupAssistant("player")) and true or false
end
local function readyCheck() return C_PartyInfo and C_PartyInfo.DoReadyCheck or DoReadyCheck end
local function countdown() return C_PartyInfo and C_PartyInfo.DoCountdown end
-- Drops of this run that still wait for me to hand them out.
local function lootWaiting()
    local L,n=F.Loot,0
    for _,b in ipairs(L.run and L.run.bosses or {}) do
        if L.leader(b) then
            for _,d in ipairs(b.drops) do if not d.winner then n=n+1 end end
        end
    end
    return n
end

-- Why an action would do nothing right now, or nil. Such a button is greyed out.
local function alone()
    if not (IsInGroup() or F.raiding()) then return "You are not in a group." end
end
-- Balances can be looked at anywhere, as with /rmf roll.
local function noBonus() return not F.bonus.available() and "Roll bonuses need a guild." or nil end
local function noSummon() return alone() or F.summon.blocked() end

-- name: the grid's caption; title: the tooltip. icon: a cell of Symbols.tga or a file name.
-- What always works comes first.
local actions={
    {key="window",name="Window",title="Main window",icon="Home",run=function() F.toggle() end},
    {key="settings",name="Options",title="Settings",icon=6,run=function() F.openSettings() end},
    {key="loot",name="Loot",title="Raid Loot",icon=5,run=function() F.Loot.open() end,badge=lootWaiting,blocked=function() return F.Loot.blocked() end},
    {key="bonus",name="Bonus",title="Roll bonus",icon=0,run=function() F.Loot.openBonus() end,blocked=noBonus},
    {key="summon",name="Summon",title="Summon",icon=14,run=function() F.summon.toggle() end,blocked=noSummon,
        badge=function() return F.summon.waiting() end},
    {key="water",name="Water",title="Water from a mage",icon="Water",run=function() F.food.toggle() end,
        blocked=function() return F.food.blocked() end,badge=function() return F.food.waiting() end},
}
local inviteNames={start={"Invites","Start invites"},stop={"Stop","Stop invites"},join={"Join","Join raid"}}
local raid={
    {key="invites",icon=2,run=function()
        local action,id=F.guild.invites.quick()
        if action then F.guild.invites.run(action,id) end
    end},
    {key="ready",name="Ready?",title="Ready check",icon=15,run=function() readyCheck()() end},
    {key="pull",name="Pull 10",title="Pull countdown",icon=1,run=function() countdown()(PULL) end},
}
-- Which of the raid actions exist right now.
local function raidActions()
    local list={}
    local invite=F.guild.invites.quick()
    if invite then
        raid[1].name,raid[1].title=inviteNames[invite][1],inviteNames[invite][2]
        list[#list+1]=raid[1]
    end
    if leads() then
        if readyCheck() then list[#list+1]=raid[2] end
        if countdown() then list[#list+1]=raid[3] end
    end
    return list
end

-- Window ------------------------------------------------------------------------
local function scale() return ((F.guild.settings or {}).uiScale or 85)/100 end
-- The top left corner stays put when the size changes. Kept in the screen's units, so the
-- panel does not wander with the interface size.
local function stand()
    local v,s=saved(),scale()
    frame:SetScale(s)
    frame:ClearAllPoints()
    if v.x then frame:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",v.x/s,v.y/s)
    else frame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",240/s,-160/s) end
end
-- A drag that starts on a button takes its mouse release with it: the press would stay lit.
local function dragStart(self)
    if self.press then self.press:Hide() end
    GameTooltip:Hide()
    frame.dragging=true
    frame:StartMoving()
end
local function dragStop()
    frame:StopMovingOrSizing()
    frame.dragging=nil
    local v,s=saved(),scale()
    local x,y=frame:GetLeft(),frame:GetTop()
    if x and y then v.x,v.y=x*s,y*s end
    stand()
end
local function draggable(f)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",dragStart)
    f:SetScript("OnDragStop",dragStop)
end
local function tooltip(b)
    b:SetScript("OnEnter",function(self)
        if not self.tip then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText(T(self.tip))
        if self.reason then GameTooltip:AddLine(T(self.reason),1,.5,.5,true) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

local function button(value,fn)
    local b=U.button(frame.top,0,0,20,20,value,fn)
    draggable(b)
    tooltip(b)
    return b
end
local function actionButton(a)
    local b=button("",function() GameTooltip:Hide() a.run() Q.update() end)
    b.action=a
    -- A greyed out button still says why.
    if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
    b.badge=CreateFrame("Frame",nil,b)
    b.badge:SetFrameLevel(b:GetFrameLevel()+2)
    b.badge:SetSize(14,13)
    b.badge:SetPoint("TOPRIGHT",4,5)
    U.style(b.badge,"primary")
    b.badge.text=U.text(b.badge,0,0,14,13,"",nil,"CENTER")
    U.font(b.badge.text,M.fontXs,true)
    b.badge:Hide()
    return b
end

local function build()
    frame=CreateFrame("Frame","RaidManagerForeverQuickPanel",UIParent)
    -- Hidden until "built": a script cut short must leave nothing on the screen.
    frame:Hide()
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    draggable(frame)
    frame.back=U.panel(frame,0,0,10,10)
    U.style(frame.back,"window")
    frame.top=U.panel(frame,0,0,10,10)
    frame.top:SetFrameLevel(frame.back:GetFrameLevel()+2)
    frame.title=U.text(frame.top,8,5,140,20,"")
    U.font(frame.title,M.fontMd,true)
    U.tint(frame.title,F.hub.gold)
    frame.section=U.text(frame.top,8,0,200,14,"")
    U.font(frame.section,M.fontXs,false)
    U.tint(frame.section,F.hub.muted)
    frame.line=frame.top:CreateTexture(nil,"ARTWORK")
    frame.line:SetHeight(1)
    local function view(name) return function() GameTooltip:Hide() Q.view(name) end end
    -- The text is never seen, only the drawn sign: it must not pass for a "–" or "›" elsewhere.
    local function control(mark,name,fn)
        local b=button("quick "..name,fn)
        b.drawn=mark
        return b
    end
    frame.shrink=control("–","shrink",view("strip"))
    frame.tiny=control("‹","tiny",view("mini"))
    frame.grow=control("⤢","grow",view("grid"))
    frame.widen=control("›","widen",view("strip"))
    frame.close=control("×","close",function() GameTooltip:Hide() Q.close() end)
    frame.shrink.tip,frame.tiny.tip="Collapse to a strip","Collapse to a button"
    frame.grow.tip,frame.widen.tip,frame.close.tip="Expand","Expand","Close"
    -- Next to them, in both open sizes: something went wrong just now.
    frame.bug=button("quick bug",function() GameTooltip:Hide() F.askMark() end)
    frame.bug.label:Hide()
    if frame.bug.SetMotionScriptsWhileDisabled then frame.bug:SetMotionScriptsWhileDisabled(true) end
    frame.bug.tip="Mark a problem"
    frame.icon=actionButton({run=function() Q.view("strip") end})
    frame.icon.tip="Quick panel"
    frame.icon.picture=frame.icon:CreateTexture(nil,"ARTWORK")
    frame.icon.picture:SetTexture(ICON)
    frame.icon.picture:SetSize(26,26)
    frame.icon.picture:SetPoint("CENTER")
    F.ThemeManager.mask(frame.icon,frame.icon.picture)
    frame.buttons={}
    for _,list in ipairs({actions,raid}) do
        for _,a in ipairs(list) do frame.buttons[a.key]=actionButton(a) end
    end
    -- Badges, the raid actions and the language change on their own.
    frame.since=0
    frame:SetScript("OnUpdate",function(self,elapsed)
        self.since=self.since+(elapsed or 0)
        if self.since<.5 or self.dragging then return end
        self.since=0
        Q.update()
    end)
    frame.built=true
end

local function show(b,x,y,w,h)
    U.place(b,x,y,w,h)
    b.used=true
    b:Show()
end
local function sign(b,x,y,w,h)
    show(b,x,y,w,h)
    U.place(b.label,0,0,w,h)
    U.mark(b,w,h,b.drawn)
end
local function bug(x,y)
    local b,on=frame.bug,F.DebugLog.enabled()
    show(b,x,y,20,20)
    F.hub.symbol(b,"Bug",3,3,14,F.hub.gold)
    b.reason=not on and "The debug log is off in Settings" or nil
    b:SetEnabled(on)
    b.glyph:SetAlpha(on and 1 or .35)
end
local function count(b,n)
    b.badge:SetShown(n>0)
    b.badge.text:SetText(n>0 and tostring(math.min(n,99)) or "")
end
-- One action: a tile with its name in the grid, a square with a tooltip in the strip.
local function tile(a,x,y,w,h,captioned)
    local b=frame.buttons[a.key]
    show(b,x,y,w,h)
    b.tip=a.title
    U.place(b.label,2,h-17,w-4,14)
    U.font(b.label,M.fontSm,false)
    b.label:SetText(captioned and T(a.name) or "")
    F.hub.symbol(b,a.icon,(w-18)/2,captioned and 8 or (h-18)/2,18,F.hub.gold)
    b.reason=a.blocked and a.blocked() or nil
    b:SetEnabled(not b.reason)
    local alpha=b.reason and .35 or 1
    b.glyph:SetAlpha(alpha)
    b.label:SetAlpha(alpha)
    count(b,not b.reason and a.badge and a.badge() or 0)
end

local TILE,TALL,SMALL,GAP=70,46,32,4
local function layoutGrid(list)
    local w=3*TILE+2*GAP+12
    frame.title:Show()
    frame.title:SetText(T("Quick panel"))
    bug(w-74,5)
    sign(frame.shrink,w-50,5,20,20)
    sign(frame.close,w-26,5,20,20)
    local function rows(items,top)
        for i,a in ipairs(items) do
            tile(a,6+(i-1)%3*(TILE+GAP),top+math.floor((i-1)/3)*(TALL+GAP),TILE,TALL,true)
        end
        return top+math.ceil(#items/3)*(TALL+GAP)-GAP
    end
    local bottom=rows(actions,30)
    if #list>0 then
        frame.line:ClearAllPoints()
        frame.line:SetPoint("TOPLEFT",6,-(bottom+6))
        frame.line:SetWidth(w-12)
        frame.line:SetColorTexture(U.rgb("divider"))
        frame.line:Show()
        frame.section:ClearAllPoints()
        frame.section:SetPoint("TOPLEFT",8,-(bottom+9))
        frame.section:SetText(T("Raid"))
        frame.section:Show()
        bottom=rows(list,bottom+24)
    end
    return w,bottom+6
end
local function layoutStrip(list)
    local x=5
    sign(frame.tiny,x,11,18,20)
    x=x+18+GAP
    local function row(items)
        for _,a in ipairs(items) do
            tile(a,x,5,SMALL,SMALL,false)
            x=x+SMALL+GAP
        end
    end
    row(actions)
    if #list>0 then
        frame.line:ClearAllPoints()
        frame.line:SetPoint("TOPLEFT",x,-8)
        frame.line:SetSize(1,SMALL-6)
        frame.line:SetColorTexture(U.rgb("btnBorder"))
        frame.line:Show()
        x=x+1+GAP
        row(list)
    end
    bug(x+GAP,11)
    sign(frame.grow,x+GAP+24,11,20,20)
    sign(frame.close,x+GAP+48,11,20,20)
    return x+GAP+73,SMALL+10
end
local function layoutMini(list)
    show(frame.icon,5,5,SMALL,SMALL)
    local n=0
    for _,items in ipairs({actions,list}) do
        for _,a in ipairs(items) do
            if a.badge and not (a.blocked and a.blocked()) then n=n+a.badge() end
        end
    end
    count(frame.icon,n)
    sign(frame.widen,SMALL+9,11,18,20)
    return SMALL+32,SMALL+10
end
local layouts={grid=layoutGrid,strip=layoutStrip,mini=layoutMini}

-- Repainted twice a second. A button that stays is never hidden on the way: the game
-- drops the click of a button hidden between the press and the release.
local controls={"shrink","tiny","grow","widen","close","bug","icon"}
local function paint()
    for _,b in pairs(frame.buttons) do b.used=false end
    for _,key in ipairs(controls) do frame[key].used=false end
    for _,key in ipairs({"title","section","line"}) do frame[key]:Hide() end
    local w,h=layouts[Q.size()](raidActions())
    for _,b in pairs(frame.buttons) do if not b.used then b:Hide() end end
    for _,key in ipairs(controls) do if not frame[key].used then frame[key]:Hide() end end
    frame:SetSize(w,h)
    frame.back:SetSize(w,h)
    frame.top:SetSize(w,h)
    -- The corners follow the size: a low strip is rounded less than the grid.
    U.style(frame.back,"window")
end

function Q.raised() return raised or false end
function Q.size()
    local view=saved().view
    return layouts[view] and view or "grid"
end
function Q.update()
    if not F.me then return end
    if not Q.wanted() or inCombat() then
        if frame then frame:Hide() end
        return
    end
    if not frame or not frame.built then build() end
    if not frame:IsShown() then stand() end
    -- The main window is a DIALOG too, hence the level.
    local strata=raised and "DIALOG" or "MEDIUM"
    if frame.strata~=strata then
        frame.strata=strata
        frame:SetFrameStrata(strata)
        frame:SetFrameLevel(raised and 200 or 10)
    end
    paint()
    frame:SetScale(scale())
    frame:Show()
end
function Q.view(name)
    saved().view=name
    Q.update()
end
function Q.open()
    local v=saved()
    v.open,v.dismissed=true,false
    raised=true
    if inCombat() then F.say("The quick panel will appear after combat.") end
    Q.update()
end
-- Closed in a raid, it does not come back on its own until the next raid.
function Q.close()
    local v=saved()
    v.open=false
    if not F.battleground() then v.dismissed=inRaid() and F.name end
    raised=false
    Q.update()
end
-- A panel under the open main window is brought up, not closed unseen.
function Q.toggle()
    if Q.wanted() and (raised or not F.mainVisible()) then Q.close() else Q.open() end
end
function Q.setAuto(on)
    local v=saved()
    v.auto,v.dismissed=on and true or false,false
    Q.update()
end

local events={
    GROUP_ROSTER_UPDATE=function() C_Timer.After(0,Q.update) end,
    PARTY_LEADER_CHANGED=function() Q.update() end,
    GROUP_LEFT=function(category)
        -- Leaving a battleground is not leaving the raid.
        if category==nil or category~=LE_PARTY_CATEGORY_INSTANCE then saved().dismissed=false end
        C_Timer.After(0,Q.update)
    end,
    PLAYER_ENTERING_WORLD=function()
        C_Timer.After(1,Q.update)
        -- The raid may have ended while I was offline, and then no event tells it.
        C_Timer.After(5,function() if not inRaid() then saved().dismissed=false end end)
    end,
    PLAYER_REGEN_DISABLED=function() fighting=true Q.update() end,
    PLAYER_REGEN_ENABLED=function() fighting=false Q.update() end,
}
function Q.init()
    local listener=CreateFrame("Frame","RaidManagerForeverQuickEvents")
    for event in pairs(events) do pcall(listener.RegisterEvent,listener,event) end
    listener:SetScript("OnEvent",function(_,event,...) if F.me and events[event] then events[event](...) end end)
    C_Timer.After(1,Q.update)
end
