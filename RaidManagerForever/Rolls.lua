local _, F = ...
-- My own P1-P3 on the game's roll window (Need / Greed / Pass): a coloured frame around it and
-- a small sign on the item. Only shows; the player rolls. The game's own frame is never
-- written to, everything lies on a child frame, so its buttons stay the game's.
local U=F.ui
local R={}
F.rolls=R

local FRAMES=4
local marks={}

local function paint(mark)
    local p=mark.p
    local r,g,b=U.rgb(mark.owned and "textSecondary" or "p"..p)
    for i,ring in ipairs(mark.rings) do
        ring:SetShown(not mark.owned)
        ring:SetColorTexture(r,g,b,i==1 and .4 or 1)
    end
    mark.fill:SetColorTexture(r,g,b)
    mark.edge:SetColorTexture(.06,.05,.04)
    -- Readable on the light and the dark colours of every theme.
    local ink=.3*r+.59*g+.11*b>.45 and .06 or 1
    mark.text:SetTextColor(ink,ink,ink)
    if mark.text.SetShadowColor then mark.text:SetShadowColor(0,0,0,0) mark.text:SetShadowOffset(0,0) end
    mark.text:SetText("P"..p)
end
local function build(roll)
    local mark=CreateFrame("Frame",nil,roll)
    mark:Hide()
    -- The game's border is a little larger than its frame.
    mark:SetSize((roll:GetWidth() or 277)+14,(roll:GetHeight() or 67)+14)
    mark:SetPoint("CENTER",roll,"CENTER",0,0)
    mark:SetFrameLevel(roll:GetFrameLevel()+6)
    mark.rings={}
    for i=1,3 do mark.rings[i]=F.ThemeManager.shape(mark,"BACKGROUND",i-1,true) end
    local badge=CreateFrame("Frame",nil,mark)
    badge:SetSize(22,14)
    badge:SetPoint("CENTER",roll.IconFrame or roll,roll.IconFrame and "BOTTOMRIGHT" or "LEFT",roll.IconFrame and -1 or 40,roll.IconFrame and 1 or -8)
    badge:SetFrameLevel(mark:GetFrameLevel()+2)
    mark.badge=badge
    mark.edge=F.ThemeManager.shape(badge,"BACKGROUND")
    mark.fill=F.ThemeManager.shape(badge,"ARTWORK",1)
    mark.text=badge:CreateFontString(nil,"OVERLAY")
    mark.text:SetPoint("CENTER",badge,"CENTER",0,0)
    U.font(mark.text,U.M.fontXs,true)
    F.ThemeManager.onRestyle(function() if mark.p then paint(mark) end end)
    return mark
end

-- The item of a roll, nil while the game does not tell it.
local function item(id)
    if not (id and F.readable(id) and GetLootRollItemLink) then return end
    local link=GetLootRollItemLink(id)
    return F.readable(link) and type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil
end
-- My priority for the item and whether I already have it.
function R.wish(id)
    local wish=id and F.me and F.me.wishlist[id]
    if not wish then return end
    return wish.p,F.owned.has(F,F.name,id)
end
local function update(i,log)
    local roll=_G["GroupLootFrame"..i]
    local mark=marks[i]
    if not roll or not roll:IsShown() then return end
    local id=item(roll.rollID)
    local p,owned=R.wish(id)
    if log then F.log("ROLL",id or "item unknown",p and "P"..p or "not in my wishlist",owned and "already have it" or nil) end
    if not p then
        if mark then mark.p=nil mark:Hide() end
        return
    end
    if not mark then mark=build(roll) marks[i]=mark end
    mark.p,mark.owned=p,owned
    paint(mark)
    mark:Show()
end
function R.update() for i=1,FRAMES do update(i) end end

function R.init()
    for i=1,FRAMES do
        local roll=_G["GroupLootFrame"..i]
        if roll and roll.HookScript then
            -- The game gives a frame its roll before it shows it, also to a roll that waited.
            roll:HookScript("OnShow",function() update(i,true) end)
        end
    end
    -- /reload in the middle of a roll.
    R.update()
end
