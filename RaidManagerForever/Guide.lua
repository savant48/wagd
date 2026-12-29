local _,F=...
-- The short tour of the window, shown on its first opening: a card in the corner and a
-- gold ring round the control it speaks of. It holds nothing back, the player may click
-- anywhere while it is up.
local H,U,T=F.hub,F.ui,F.T
local M=U.M
local Guide={}
F.guide=Guide

local WIDTH,PAD=360,18
-- "section": the page a step opens. "spots": the H.anchors it rings.
local steps={
    {title="Welcome to RaidManagerForever",
        body="Rosters, calendar, wishlists and raid loot for your guild. Take a one-minute tour?"},
    {title="Settings",section=7,spots={"settings"},
        body="Language, theme, scale and font are at the top. Tabs you do not need can be hidden below."},
    {title="Your role",spots={"role"},
        body="Click your name to pick your main and off spec."},
    {title="Raids & Wishlist",section=1,spots={1},
        body="Browse raid loot and mark what you want: P1, P2, P3. Demand shows who wants what."},
    {title="Rosters & Members",section=2,spots={2},
        body="Raid groups and everyone in the guild, with their roles."},
    {title="Calendar",section=3,spots={3},
        body="Raid events: sign up here. After the raid it keeps who got what."},
    {title="More tools",section=4,spots={4,5,6,8},
        body="Professions, guild bank, debts and group finder."},
    {title="Loot during raids",section=9,
        body="In a raid, loot voting opens in its own window: /rmf loot. Past raids are in the calendar. To see this tour again: /rmf guide or Settings."},
}

local surface,at

-- A step whose tabs are all hidden has nothing to show.
local function possible(step)
    if not step.spots then return true end
    for _,key in ipairs(step.spots) do
        if H.anchors[key] then return true end
    end
end

local function list()
    local out={}
    for _,step in ipairs(steps) do
        if possible(step) then out[#out+1]=step end
    end
    return out
end

function Guide.active() return at~=nil end
-- The card's surface, once the guide has been drawn.
function Guide.card() return surface and surface.sheet end

-- Closes the card without remembering anything: the window went away under it.
function Guide.stop()
    if not at then return end
    at=nil
    surface:begin()
    surface.frame:Hide()
end

local function finish()
    RaidManagerForeverDB.guideSeen=true
    Guide.stop()
end

local function show(step)
    at=step
    if step.section and step.section~=H.section then F.nav.quietly(function() H.go(step.section) end) else H.draw() end
end

-- The box around every anchor of the step.
local function area(step)
    local left,top,right,bottom
    for _,key in ipairs(step.spots or {}) do
        local a=H.anchors[key]
        if a then
            left,top=math.min(left or a.x,a.x),math.min(top or a.y,a.y)
            right,bottom=math.max(right or 0,a.x+a.w),math.max(bottom or 0,a.y+a.h)
        end
    end
    if left then return left,top,right-left,bottom-top end
end

-- A wide gold edge and a soft pulsing halo: the card must not pass for a part of the page.
local GOLD="guideAccent"
local function emphasize(card,w,h)
    local Theme=F.ThemeManager
    local r,g,b=U.rgb(GOLD)
    if not card.halo then
        card.thick=Theme.shape(card,"ARTWORK",1,true)
        card.halo=CreateFrame("Frame",nil,card)
        card.glow={Theme.shape(card.halo,"ARTWORK",-1,true),Theme.shape(card.halo,"ARTWORK",-2,true)}
        card.pulse=card.halo:CreateAnimationGroup()
        local fade=card.pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(.25)
        fade:SetDuration(.8)
        card.pulse:SetLooping("BOUNCE")
    end
    card.thick:SetColorTexture(r,g,b)
    U.place(card.halo,0,0,w,h)
    Theme.fit(card.halo)
    card.glow[1]:SetColorTexture(r,g,b,.8)
    card.glow[2]:SetColorTexture(r,g,b,.45)
    if not card.pulse:IsPlaying() then card.pulse:Play() end
end

local function paragraph(s,x,y,w,value)
    local line=s:label(x,y,w,0,value,H.white,M.fontMd)
    line:SetWordWrap(true)
    line:SetHeight(0)
    local h=math.max(16,math.ceil(line:GetStringHeight()))
    line:SetHeight(h)
    return h
end

-- Called at the end of every H.draw, so the card follows the window's size and language.
function Guide.draw()
    if not at then return end
    local s=surface
    local w,h=H.w,H.h
    s:begin()
    s.frame:ClearAllPoints()
    U.place(s.frame,0,0,w,h)
    s.frame:Show()
    local x,y,sw,sh=area(at)
    if x then
        local ring=s:box(x-3,y-3,sw+6,sh+6,"chromeless")
        ring.spot=ring.spot or F.ThemeManager.shape(ring,"OVERLAY",0,true)
        ring.spot:SetColorTexture(U.rgb(F.ThemeManager.tokens().tabAccentBar))
        ring.spot:Show()
    end

    local all,n=list(),1
    for i,step in ipairs(all) do if step==at then n=i end end
    local welcome=n==1
    local inner=WIDTH-PAD*2
    -- The height depends on the wrapped text, so it is written first and placed after.
    if not s.sheet then
        s.sheet=H.surface(s.frame,0,0,WIDTH,100,12)
        s.sheet.frame:EnableMouse(true)
    end
    local c=s.sheet
    c:begin()
    c.frame:Show()
    U.style(c.frame,"guide")
    c:label(PAD,12,inner,22,T(at.title),H.gold,M.fontLg,true)
    local bottom=42+paragraph(c,PAD,42,inner,T(at.body))+14
    if welcome then
        c:button(PAD,bottom,110,M.btnH,T("Skip"),finish,"plain")
        c:button(WIDTH-PAD-150,bottom,150,M.btnH,T("Show me"),function() show(all[2]) end,"primary")
    else
        local last=n==#all
        c:label(PAD,bottom,40,M.btnH,(n-1).." / "..(#all-1),H.muted,M.fontSm)
        if not last then c:button(PAD+42,bottom,100,M.btnH,T("Skip"),finish,"plain") end
        c:button(WIDTH-PAD-178,bottom,80,M.btnH,T("Back"),function() show(all[n-1]) end,"plain")
        c:button(WIDTH-PAD-92,bottom,92,M.btnH,T(last and "Done" or "Next"),function()
            if last then finish() else show(all[n+1]) end
        end,"primary")
    end
    local height=bottom+M.btnH+14
    -- The welcome stands in the middle, the steps wait in the corner, out of the way.
    local cx,cy=w-WIDTH-14,h-height-14
    if welcome then cx,cy=(w-WIDTH)/2,(h-height)/2 end
    c.frame:ClearAllPoints()
    U.place(c.frame,cx,cy,WIDTH,height)
    emphasize(c.frame,WIDTH,height)
end

function Guide.start()
    if not surface then
        -- Above the pages and their menus, under the dialogs.
        surface=H.surface(H.win,0,0,H.w,H.h,35)
    end
    Guide.stop()
    show(steps[1])
end

-- The first time the player opens the window.
function Guide.firstOpen()
    if not RaidManagerForeverDB.guideSeen and F.mainVisible() then Guide.start() end
end

-- /rmf guide and the button in Settings.
function Guide.open()
    if F.deferred(Guide.open) then return end
    if not F.mainVisible() then F.toggle(true) end
    Guide.start()
end

H.closers[#H.closers+1]=function()
    if not at then return end
    finish()
    return true
end
