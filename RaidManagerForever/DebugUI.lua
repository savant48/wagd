local _,F=...
-- The window of the debug log: text to copy, by period. The data is in DebugLog.lua.
local H,T,U,D=F.hub,F.T,F.ui,F.DebugLog
local M=U.M
local muted=H.muted
local periods={{15,"15 min"},{60,"1 hour"},{360,"Evening"}}
local chosen,confirming=60,false
local draw

function F.markLog(text,ago)
    if D.mark(text,ago) then F.say("Marked in the debug log. /rmf log shows it.")
    else F.say("The debug log is off: Settings, Keep a debug log.") end
end

local function askMark()
    local s=H.modal(430,150,T("Add mark"))
    s:label(18,42,394,18,T("What went wrong? A few words are enough."),muted,M.fontSm)
    local field
    local function save()
        local text=field:GetText()
        D.mark(F.readable(text) and text:match("^%s*(.-)%s*$") or nil)
        draw()
    end
    field=s:field(18,64,394,M.inputH,T("Water was given, the order is still there"),"",nil,true)
    field:SetMaxLetters(100)
    field:SetScript("OnEnterPressed",save)
    s:button(182,106,110,M.btnLgH,T("Back"),draw,"plain")
    s:button(302,106,110,M.btnLgH,T("Add mark"),save,"primary")
    field:SetFocus()
end

draw=function()
    local text,lines=D.report(chosen)
    local s=H.modal(760,460,T("Debug Log"))
    local x=18
    for _,p in ipairs(periods) do
        s:button(x,46,96,M.btnH,T(p[2]),function() chosen,confirming=p[1],false draw() end,p[1]==chosen and "on" or "plain")
        x=x+102
    end
    local note=s:label(332,42,410,30,T("Lines")..": "..lines.."  •  "..T("Contains player names, no chat. The addon sends it nowhere: you copy it yourself."),
        muted,M.fontSm,false,"RIGHT")
    note:SetWordWrap(true)
    local box,list=H.textBox(s,"debugLog",18,80,724,324,text)
    local function selectAll()
        box:SetFocus()
        box:SetCursorPosition(0)
        box:HighlightText()
    end
    s:button(18,416,130,M.btnLgH,T(confirming and "Confirm clear" or "Clear"),function()
        if confirming then D.clear() end
        confirming=not confirming
        draw()
    end,"bad")
    s:label(158,416,220,M.btnLgH,T(D.enabled() and "Press Ctrl+C to copy" or "The debug log is off in Settings"),muted)
    local mark=s:button(388,416,116,M.btnLgH,T("Add mark"),D.enabled() and askMark or nil,"plain")
    mark:SetEnabled(D.enabled())
    mark:SetAlpha(D.enabled() and 1 or .45)
    s:button(510,416,116,M.btnLgH,T("Select all"),selectAll,"soft")
    s:button(632,416,110,M.btnLgH,T("Done"),H.close,"primary")
    selectAll()
    -- The newest lines are what the player came for.
    list:scrollTo(math.huge)
    -- The game measures a long text a frame later.
    C_Timer.After(.05,function() if box:IsVisible() and box.report==text then list:scrollTo(math.huge) end end)
end

-- The bug on the quick panel: a window of its own, so the main one stays as it is.
local W,TALL=340,132
local popup,noticed
local function buildMark()
    local f=CreateFrame("Frame","RaidManagerForeverMarkPopup",UIParent)
    f:Hide()
    f:SetSize(W,TALL)
    f:SetPoint("TOP",UIParent,"TOP",0,-230)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(U.over)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    U.style(f,"modal")
    local m=H.surface(f,0,0,W,TALL,1)
    -- Typing must not swallow the movement keys of a fight. The words stay.
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function() if f.field then f.field:ClearFocus() end end)
    table.insert(UISpecialFrames,"RaidManagerForeverMarkPopup")
    return {frame=f,surface=m}
end
function F.askMark()
    popup=popup or buildMark()
    local f,m=popup.frame,popup.surface
    if f:IsShown() then f:Hide() return end
    noticed=GetTime()
    f:SetScale((F.guild.settings.uiScale or 85)/100)
    local function close() f:Hide() end
    m:begin()
    m:label(14,8,W-60,22,T("Mark a problem"),H.gold,M.fontMd,true)
    m:button(W-36,8,24,22,"X",close,"plain")
    m:label(14,34,W-28,16,T("What went wrong? A few words are enough."),muted,M.fontSm)
    local field=m:field(14,54,W-28,M.inputH,T("Water was given, the order is still there"),"",nil,true)
    f.field=field
    local function save()
        local text=field:GetText()
        close()
        F.markLog(F.readable(text) and text:match("^%s*(.-)%s*$") or nil,GetTime()-noticed)
    end
    field:SetMaxLetters(100)
    field:SetScript("OnEnterPressed",save)
    field:SetScript("OnEscapePressed",close)
    m:button(W-14-132-8-110,TALL-40,110,28,T("Cancel"),close,"plain")
    m:button(W-14-132,TALL-40,132,28,T("Add mark"),save,"primary")
    f:Show()
    field:SetFocus()
end

function F.openDebugLog()
    if F.deferred(F.openDebugLog) then return end
    F.openSettings()
    confirming=false
    draw()
end
