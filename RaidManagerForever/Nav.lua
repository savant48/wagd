local _,F=...
-- Back and forward through the pages of the main window, as in a browser. The history
-- lives until /reload; nothing of it is saved or sent.
local H,T,U=F.hub,F.T,F.ui
local M=U.M
local N={}
F.nav=N
local LIMIT=50
-- entries[at] is the page on screen; what stands after it is the way forward.
local entries,at={},0
local busy,quiet

local titles={[2]="Rosters & Members",[3]="Calendar",[4]="Professions",[5]="Bank",[6]="Usury",
    [7]="Settings",[8]="Looking for Group",[9]="Home"}

-- The page on screen: "id" tells two pages apart, the rest brings this one back.
-- Filters, searches and scrolling are not in the id, so they are never a step.
local function capture()
    local section=H.section
    local place=H.places[section]
    local e={section=section,id=tostring(section),title=titles[section]}
    if section==1 then
        e.id,e.title,e.data=F.raidPlace.id(),F.raidPlace.title(),F.raidPlace.save()
        return e
    end
    if place then
        e.data=place.save()
        if place.title then e.title=place.title() end
    end
    e.scrolls={}
    for key,list in pairs(H.body.scrolls or {}) do
        if list.viewport:IsShown() then e.scrolls[key]=list.offset end
    end
    return e
end
local function id() return H.section==1 and F.raidPlace.id() or tostring(H.section) end
local function gone(e)
    if not H.tabShown(e.section) then return true end
    if e.section==1 then return F.raidPlace.gone(e.data) end
    local place=H.places[e.section]
    return place and place.gone and place.gone(e.data) or false
end
-- The next page that way which still exists and is not the one on screen.
local function target(way)
    if at==0 then return end
    local here=id()
    local i=at+way
    while entries[i] do
        if entries[i].id~=here and not gone(entries[i]) then return i end
        i=i+way
    end
end
-- A dialog may hold a half filled form, and a preview is not a place to return to.
local function blocked()
    return not F.mainVisible() or F.raidPlace.blocked() or H.overlay.frame:IsShown()
end

-- Everything that opens a page runs in here, from before it changes anything. The outer
-- call takes the step. A call broken by an error is forgotten with its frame.
function N.step(run)
    if quiet or busy==GetTime() or F.raidPlace.test() then return run() end
    busy=GetTime()
    local before
    if at>0 and H.win then
        before=id()
        entries[at]=capture()
    end
    run()
    busy=nil
    if not F.mainVisible() or F.raidPlace.test() then return end
    if at==0 or id()~=before then
        at=at+1
        entries[at]=capture()
        for i=#entries,at+1,-1 do entries[i]=nil end
        if at>LIMIT then table.remove(entries,1) at=at-1 end
    end
    N.refresh()
end
-- Pages shown by something else than the player, such as the guide.
function N.quietly(run)
    local old=quiet
    quiet=true
    local ok,err=pcall(run)
    quiet=old
    if not ok then geterrorhandler()(err) end
    N.refresh()
end

function N.go(way)
    if blocked() then return end
    local i=target(way)
    if not i then return end
    entries[at]=capture()
    at=i
    local e=entries[i]
    N.quietly(function()
        if e.section==1 then F.raidPlace.load(e.data) return end
        H.go(e.section,function()
            local place=H.places[e.section]
            if place then place.load(e.data) end
            for key,offset in pairs(e.scrolls) do
                local list=H.body.scrolls and H.body.scrolls[key]
                if list then list.offset,list.wheelTo=offset,nil end
            end
        end)
    end)
end

-- The two buttons in the header.
local function tip(b,way)
    local i=target(way)
    if not i then return end
    GameTooltip:SetOwner(b,"ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(T(way<0 and "Back: %s" or "Forward: %s"):format(T(entries[i].title)),1,.82,0)
    if N.mouse() then GameTooltip:AddLine(T("Mouse side buttons work too"),1,1,1) end
    GameTooltip:Show()
end
function N.header(s)
    N.buttons={}
    for i,way in ipairs({-1,1}) do
        local b=s:button(12+(i-1)*30,7,27,M.btnH,way<0 and "←" or "→",function()
            GameTooltip:Hide()
            N.go(way)
        end,"plain")
        b.enter=function() tip(b,way) end
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        N.buttons[way]=b
    end
    N.refresh()
end
function N.refresh()
    for way,b in pairs(N.buttons or {}) do
        local on=target(way)~=nil and not F.raidPlace.test()
        b:SetEnabled(on)
        b:SetAlpha(on and 1 or .4)
    end
end

-- The side buttons of the mouse. The window takes these clicks for itself, so a key
-- binding on them stays silent over it and works as ever anywhere else.
function N.mouse() return RaidManagerForeverDB.mouseNav~=false end
local ways={Button4=-1,Button5=1}
local function over()
    local win=H.win
    if not win or not win:IsVisible() or not win:IsMouseOver() then return false end
    if not GetMouseFoci then return true end
    -- Another window may lie on top of this one.
    local f=GetMouseFoci()[1]
    while f do
        if f==win then return true end
        if f.IsForbidden and f:IsForbidden() then return false end
        f=f:GetParent()
    end
    return false
end
local watcher=CreateFrame("Frame")
N.watcher=watcher
watcher:RegisterEvent("GLOBAL_MOUSE_DOWN")
watcher:SetScript("OnEvent",function(_,_,key)
    local way=ways[key]
    if way and N.mouse() and over() then N.go(way) end
end)
