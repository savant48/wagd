local _,F=...
local H,T,U,Theme=F.hub,F.T,F.ui,F.ThemeManager
local M=U.M
local gold,muted,white=H.gold,H.muted,H.white

-- Settings → Theme editor: every colour role with a live example of what it paints,
-- a colour picker beside the list, and the player's own themes.
local E={shown=false,group=1}
F.themeEditor=E

local function noop() end
local function rgb(hex) return U.rgb(hex) end
local function fill(s,x,y,w,h,token,alpha)
    local t=s:get("rule",x,y,w,h)
    local r,g,b=rgb(token)
    t:SetColorTexture(r,g,b,alpha or 1)
    return t
end
-- Examples are real widgets: hover and click behave as they do everywhere else.
local function button(s,x,y,w,label,theme)
    return s:button(x,y,w,22,label,noop,theme,nil,false,M.fontSm)
end
local function box(s,x,y,w,h,variant,label,tint)
    s:box(x,y,w,h,variant)
    if label then s:label(x+6,y,w-12,h,label,tint or white,M.fontSm,false,"CENTER") end
end
local function text(s,x,y,w,value,tint,bold) return s:label(x,y,w,20,value,tint,M.fontMd,bold) end
-- A state the mouse would show, held still.
local function wash(b,token,alpha)
    b.demo=b.demo or Theme.shape(b,"ARTWORK",1)
    local r,g,bl=rgb(token)
    b.demo:SetColorTexture(r,g,bl,alpha)
    b.demo:Show()
end
local function ringed(s,x,y,w,h,token)
    local b=s:box(x,y,w,h,"chromeless")
    b.ringExample=b.ringExample or Theme.shape(b,"OVERLAY",0,true)
    local r,g,bl=rgb(token)
    b.ringExample:SetColorTexture(r,g,bl,1)
    b.ringExample:Show()
    return b
end

---------------------------------------------------------------------------
-- The roles. A row is {title, {{token,slot name},...}, example, height}.
local groups={}
local rows
local function group(title)
    rows={}
    groups[#groups+1]={title=title,rows=rows}
end
local function row(title,slots,example,height)
    rows[#rows+1]={title=title,slots=slots,example=example,height=height or 26}
end

group("Window")
row("Main window",{{"windowBg","Fill"},{"windowBorder","Edge"},{"windowInnerBorder","Inner edge"},{"windowTopAccent","Top line"},{"textureTint","Stone"}},
    function(s,x,y,w) box(s,x,y,w,26,"window",T("The window itself")) end)
row("Header",{{"headerBgTop","Top"},{"headerBgBottom","Bottom"},{"headerBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"header","Sandbox Guild",gold) end)
row("Side menu and chat",{{"sidebarBg","Fill"},{"sidebarBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"sidebar",T("Side menu and chat")) end)
row("Panels",{{"panelBg","Fill"},{"panelBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"panel",T("Panel")) end)
row("Cards",{{"cardBg","Fill"},{"cardBorder","Edge"}},
    function(s,x,y,w) s:card(x,y,w,26,false,noop) s:label(x,y,w,26,T("Card"),white,M.fontSm,false,"CENTER") end)
row("Card under the mouse",{{"cardHoverGlow","Glow"}},function(s,x,y,w)
    wash(s:card(x,y,w,26,false,noop),"cardHoverGlow",.055)
    s:label(x,y,w,26,T("Hovered"),white,M.fontSm,false,"CENTER")
end)
row("Chosen card",{{"cardSelectedBg","Fill"},{"cardSelectedBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"cardSelected",T("Chosen card")) end)
row("Striped rows",{{"rowAltBg","Fill"}},function(s,x,y,w)
    box(s,x,y,w,13,"rowAlt") box(s,x,y+14,w,13,"card")
end,28)
row("Menus and dialogs",{{"popupBg","Fill"},{"modalBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"popup",T("Menu")) end)
row("Text fields",{{"inputBg","Fill"},{"inputBorder","Edge"},{"glyphMuted","Search icon"}},function(s,x,y,w)
    s:box(x,y,w,24,"input")
    local mark=s:get("image",x+7,y+5,14,14)
    mark:SetTexture("Interface\\AddOns\\RaidManagerForever\\Media\\Symbols.tga")
    mark:SetTexCoord(.266,.484,.516,.734)
    mark:SetVertexColor(rgb("glyphMuted"))
    s:label(x+28,y,w-34,24,T("Search"),muted,M.fontSm)
end)
row("Inset blocks",{{"insetBg","Fill"},{"insetBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"inset",T("Inset block")) end)
row("Divider lines",{{"divider","Colour"}},function(s,x,y,w) s:box(x,y+10,w,1,"divider") end)
row("Scrollbar",{{"scrollTrack","Track"},{"scrollThumb","Thumb"}},function(s,x,y,w)
    s:box(x,y+9,w,7,"scrollTrack") s:box(x+20,y+9,math.floor(w/3),7,"scrollThumb")
end)
row("Resize handles",{{"resizeGrip","Colour"},{"resizeGripHot","Hovered"}},function(s,x,y)
    fill(s,x,y+11,42,3,"resizeGrip") fill(s,x+56,y+11,42,3,"resizeGripHot")
end)
row("Shade behind dialogs",{{"shadeBg","Colour"}},function(s,x,y,w) box(s,x,y,w,26,"dim",T("Darkened")) end)

group("Buttons")
row("Button",{{"btnBgTop","Top"},{"btnBgBottom","Bottom"},{"btnBorder","Edge"},{"btnText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,160),T("Button"),"plain") end)
row("Mouse over a button",{{"btnHoverBorder","Edge"},{"hoverWash","Glow"}},function(s,x,y,w)
    local half=math.min(130,math.floor((w-8)/2))
    button(s,x,y,half,T("Hover me"),"plain")
    wash(button(s,x+half+8,y,half,T("Hovered"),"demoHover"),"hoverWash",.11)
end)
row("Button click",{{"pressWash","Flash"}},function(s,x,y,w)
    local half=math.min(130,math.floor((w-8)/2))
    button(s,x,y,half,T("Click me"),"plain")
    wash(button(s,x+half+8,y,half,T("Pressed"),"plain"),"pressWash",.14)
end)
row("Disabled button",{{"btnDisabledBg","Fill"},{"btnDisabledText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,160),T("Not now"),"plain"):SetEnabled(false) end)
row("Chosen option",{{"onBg","Fill"},{"onBorder","Edge"},{"onText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,160),T("Chosen"),"on") end)
row("Main action button",{{"primaryTop","Top"},{"primaryBottom","Bottom"},{"primaryBorder","Edge"},{"primaryHoverBorder","Hovered"},{"primaryText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,160),T("Create event"),"primary") end)
row("Secondary button",{{"softBorder","Edge"},{"softText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,160),T("Request Feature"),"soft") end)
row("Yes buttons",{{"goodBg","Fill"},{"goodBorder","Edge"},{"goodText","Text"}},function(s,x,y,w)
    local half=math.min(130,math.floor((w-8)/2))
    button(s,x,y,half,T("Confirm"),"good") button(s,x+half+8,y,half,T("Confirmed"),"goodActive")
end)
row("No buttons",{{"dangerBg","Fill"},{"dangerBorder","Edge"},{"dangerText","Text"}},function(s,x,y,w)
    local half=math.min(130,math.floor((w-8)/2))
    button(s,x,y,half,T("Decline"),"bad") button(s,x+half+8,y,half,T("Declined"),"badActive")
end)
row("Check boxes",{{"checkBg","Empty"},{"checkBorder","Empty edge"},{"checkedBg","Ticked"},{"checkedBorder","Ticked edge"},{"checkMark","Tick"}},
    function(s,x,y)
        s:button(x,y+3,18,18,"",noop,{"check",white})
        H.symbol(s:button(x+28,y+3,18,18,"",noop,{"checked","checkMark"}),15,1,1,16,"checkMark")
    end)
row("Badges",{{"btnBg","Fill"}},function(s,x,y)
    s:badge(x,y+3,70,19,"10 "..T("players"),muted,"badge") s:badge(x+78,y+3,70,19,"20",gold,"badgeGold")
end)

group("Tabs")
row("Menu tab",{{"tabBg","Fill"},{"tabText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,170),T("Calendar"),"tab") end)
row("Chosen menu tab",{{"tabActiveBg","Fill"},{"tabActiveText","Text"},{"tabAccentBar","Side bar"}},
    function(s,x,y,w) button(s,x,y,math.min(w,170),T("Raids & Wishlist"),"tabActive") end)
row("Small tab",{{"subtabBg","Fill"},{"subtabBorder","Edge"},{"subtabText","Text"}},
    function(s,x,y,w) button(s,x,y,math.min(w,170),T("Demand"),"subtab") end)
row("Chosen small tab",{{"subtabActiveBg","Fill"},{"subtabActiveText","Text"},{"subtabActiveLine","Underline"}},
    function(s,x,y,w) button(s,x,y,math.min(w,170),T("My Character"),"subtabActive") end)

group("Text")
for _,def in ipairs({{"textPrimary","Main text"},{"textSecondary","Second text"},{"textMuted","Quiet text"},
    {"textHeading","Headings"},{"textAccent","Highlighted text"},{"itemName","Item name without rarity"},
    {"statText","Item stats"}}) do
    row(def[2],{{def[1],"Colour"}},function(s,x,y,w) text(s,x,y+3,w,T(def[2]),def[1],def[1]=="textHeading") end)
end

group("Priorities")
for p=1,3 do
    local token="p"..p
    row("P"..p.." priority",{{token,"Text"},{token.."OnBg","Button"},{token.."OnBorder","Button edge"},{"wishP"..p.."Bg","Card"},{"wishP"..p.."Border","Card edge"}},
        function(s,x,y,w)
            button(s,x,y,36,U.color("P"..p,token),"prio"..p)
            button(s,x+40,y,36,U.color("P"..p,muted),"plain")
            box(s,x+86,y,math.max(60,math.min(150,w-86)),22,"wishP"..p,T("Worn and wished"),token)
        end)
end
row("Wished item in a list",{{"markedBg","Fill"},{"markedBorder","Edge"},{"markedText","Text"}},
    function(s,x,y,w) s:button(x,y,math.min(w,220),22,"[Netherwind Crown]",noop,"itemMarked",nil,true,M.fontSm,false,true) end)

group("Classes")
for _,def in ipairs({{"WARRIOR","Warrior"},{"MAGE","Mage"},{"HUNTER","Hunter"},{"ROGUE","Rogue"},{"DRUID","Druid"},
    {"PRIEST","Priest"},{"PALADIN","Paladin"},{"WARLOCK","Warlock"},{"SHAMAN","Shaman"}}) do
    local class=def[1]
    row(def[2],{{"cls_"..class,"Name"},{"ring_"..class,"Home chart"}},function(s,x,y,w)
        text(s,x,y+2,100,def[2].." Name","cls_"..class,true)
        box(s,x+108,y,70,24,"class_"..class,T("Roster"),"cls_"..class)
        fill(s,x+188,y+6,12,12,"ring_"..class)
    end)
end

group("Roles")
for _,def in ipairs({{"TANK","Tank","roleTank"},{"HEAL","Healer","roleHeal"},{"MDD","Melee damage","roleMdd"},
    {"RDD","Ranged damage","roleRdd"},{"off","Offspec","roleOff"}}) do
    row(def[2],{{def[3].."Text","Text"},{def[3].."Bg","Fill"},{def[3].."Border","Edge"}},function(s,x,y)
        if def[1]=="off" then s:role(x,y+4,"TANK",true)
        else s:role(x,y+4,def[1]) end
        button(s,x+46,y,70,def[1]=="off" and "Offspec" or def[1],{"role_"..def[1],def[3].."Text"})
    end)
end

group("Item quality")
for _,def in ipairs({{5,"Legendary"},{4,"Epic","EPIC","bankEpic"},{3,"Rare","RARE","bankRare"},
    {2,"Uncommon","UNCOMMON","bankUncommon"},{1,"Common","COMMON","bankCommon"},{0,"Poor"}}) do
    local n,name,bank,ink=def[1],def[2],def[3],def[4]
    local slots={{"quality"..n,"Item name"}}
    if bank then
        slots[2],slots[3],slots[4]={ink,"Bank text"},{"qualityBg_"..bank,"Bank fill"},{"qualityBorder_"..bank,"Bank edge"}
    end
    row(name,slots,function(s,x,y,w)
        text(s,x,y+2,130,"["..T(name).."]","quality"..n,true)
        if bank then button(s,x+138,y,math.min(110,w-138),"×20",{"quality_"..bank,ink}) end
    end)
end
row("Empty bank slot",{{"slotEmptyBg","Fill"},{"slotEmptyBorder","Edge"},{"bankEmpty","Text"}},
    function(s,x,y) button(s,x,y,34,"—",{"slotEmpty","bankEmpty"}) end)

group("Calendar")
local function day(s,x,y,variant,number,tint) s:box(x,y,40,30,variant) s:label(x,y,40,30,number,tint,12,true,"CENTER") end
row("Day",{{"calDayBg","Fill"},{"calDayBorder","Edge"},{"calDayText","Number"},{"calWeekendText","Weekend"}},function(s,x,y)
    day(s,x,y,"calDay","12","calDayText") day(s,x+44,y,"calDay","13","calWeekendText")
end,32)
row("Chosen day",{{"calSelectedBg","Fill"},{"calSelectedBorder","Edge"}},
    function(s,x,y) day(s,x,y,"calSelected","14",gold) end,32)
row("Today",{{"calTodayBg","Fill"},{"calTodayBorder","Edge"},{"calTodayBadge","Badge"},{"calTodayText","Badge text"},{"pickerGlyph","Date icon"}},function(s,x,y)
    s:box(x,y,40,30,"calToday")
    s:badge(x+8,y+7,24,16,"15","calTodayText","calBadge")
    H.symbol(s:button(x+48,y+4,22,22,"",noop,"chromeless"),3,2,2,18,"pickerGlyph")
end,32)
row("Day of another month",{{"calOutsideBg","Fill"},{"calOutsideBorder","Edge"},{"calOutsideText","Number"}},
    function(s,x,y) day(s,x,y,"calOutside","30","calOutsideText") end,32)
for _,size in ipairs({10,20,40}) do
    local token="event"..size
    row("Event for "..size,{{token.."Bg","Fill"},{token.."Border","Edge"},{token.."Text","Text"}},
        function(s,x,y,w) button(s,x,y,math.min(w,150),"20:00 Onyxia ("..size..")",{token,token.."Text"}) end)
end
row("Favorite heart",{{"favorite","Colour"}},function(s,x,y)
    H.symbol(s:button(x,y,22,22,"",noop,"chromeless"),12,3,3,16,"favorite")
end)

group("States")
local function swatchText(title,token,sample)
    row(title,{{token,"Colour"}},function(s,x,y,w) text(s,x,y+3,w,sample and T(sample) or T(title),token,true) end)
end
swatchText("Success","success","Confirmed")
swatchText("Warning","warning","Pending")
swatchText("Problem","danger","Rejected")
swatchText("Information","info","Bench / Unassigned")
row("Better item",{{"gain","Colour"}},function(s,x,y,w) text(s,x,y+3,w,"+12.4","gain",true) end)
swatchText("Removed or declined","negative","Declined")
swatchText("Live data","live","Live")
row("Online and offline dot",{{"onlineDot","Online"},{"offlineDot","Offline"}},function(s,x,y)
    text(s,x,y+3,60,"• Lyra","onlineDot",true) text(s,x+70,y+3,60,"• Bear","offlineDot",true)
end)
row("Loot source",{{"sourceWorn","Worn"},{"sourceBag","Bag"},{"sourceToken","Token"},{"sourceBank","Bank"},{"sourceLoot","Loot"}},function(s,x,y)
    for i,name in ipairs({"Worn","Bag","Token","Bank","Loot"}) do text(s,x+(i-1)*52,y+3,50,T(name),"source"..name) end
end)
row("Raid loot answers",{{"answerNeed","Need"},{"answerUpgrade","Upgrade"},{"answerOffspec","Offspec"},{"answerPass","Pass"}},function(s,x,y)
    for i,name in ipairs(F.Loot.labels) do text(s,x+(i-1)*66,y+3,64,T(name),({"answerNeed","answerUpgrade","answerOffspec","answerPass"})[i]) end
end)
row("Roll bonus lost",{{"balanceDown","Colour"}},function(s,x,y,w) text(s,x,y+3,w,"-10","balanceDown",true) end)
row("Raid progress bar",{{"progressDone","Killed"},{"progressTodo","Left"}},function(s,x,y)
    for k=1,8 do fill(s,x+(k-1)*20,y+9,18,7,k<=5 and "progressDone" or "progressTodo") end
end)
row("Unknown in Home chart",{{"chartUnknown","Colour"}},function(s,x,y) fill(s,x,y+9,90,9,"chartUnknown") end)
row("Own static roster",{{"myStaticBg","Fill"},{"myStaticBorder","Edge"}},
    function(s,x,y,w) box(s,x,y,w,26,"myStatic",T("My roster")) end)
row("Whisper button",{{"whisperBg","Fill"},{"whisperBorder","Edge"},{"whisperText","Text"}},
    function(s,x,y) button(s,x,y,120,T("Whisper"),{"whisper","whisperText"}) end)
swatchText("Missing team rank","teamWarn")

group("Chat and tips")
local function chatLine(title,token,sample)
    row(title,{{token,"Colour"}},function(s,x,y,w) text(s,x,y+3,w,sample(),token) end)
end
chatLine("Guild chat","chatGuild",function() return "[19:42] "..T("Guild chat") end)
chatLine("Community chat","chatClub",function() return "[C] "..T("Community chat") end)
chatLine("Both chats","chatBoth",function() return T("Both chats") end)
chatLine("Chat warning","chatWarn",function() return T("Chat warning") end)
chatLine("Addon name in chat","chatPrefix",function() return "RaidManagerForever" end)
chatLine("Raid loot line in chat","chatLoot",function() return "[FWL Raid Loot]" end)
chatLine("Wishlist link in chat","chatLink",function() return "["..T("Updated Wishlist").."]" end)
chatLine("Note in a tooltip","tipNote",function() return T("Linked with: %s"):format("Onyxia Tooth Pendant") end)
chatLine("Invite reminder text","warnText",function() return T("Chat warning") end)
row("Invite window frame",{{"alertRing","Colour"}},function(s,x,y,w) ringed(s,x,y,w,26,"alertRing") end)
row("Guide card",{{"guideBg","Fill"},{"guideBorder","Edge"},{"guideAccent","Glow"}},function(s,x,y,w)
    box(s,x,y,w,26,"guide",T("Guide"))
    ringed(s,x,y,w,26,"guideAccent")
end)
row("Dark note on the model",{{"noteShade","Colour"}},function(s,x,y,w) fill(s,x,y+3,w,20,"noteShade",.6) end)

E.groups=groups

---------------------------------------------------------------------------
-- Changes. A built-in theme is never edited: the first change makes a copy.
local function uniqueName(base)
    local taken={}
    for _,entry in ipairs(Theme.list()) do taken[Theme.name(entry.id)]=true end
    local name,n=base,1
    while taken[name] do n=n+1 name=base.." "..n end
    return name
end
local function ensureOwn()
    if Theme.custom() then return end
    local name=uniqueName(T("My %s"):format(Theme.name(Theme.theme)))
    Theme.use(Theme.create(Theme.theme,name))
    F.say(T("Built-in themes stay as they are: your copy \"%s\" was made."):format(Theme.name(Theme.theme)))
end

---------------------------------------------------------------------------
-- Colour maths.
local function toHSV(hex)
    local r,g,b=rgb(hex)
    local hi,lo=math.max(r,g,b),math.min(r,g,b)
    local d,h=hi-lo,0
    if d>0 then
        if hi==r then h=((g-b)/d)%6 elseif hi==g then h=(b-r)/d+2 else h=(r-g)/d+4 end
    end
    return h/6,hi>0 and d/hi or 0,hi
end
local function toRGB(h,s,v)
    local i=math.floor(h*6)%6
    local f=h*6-math.floor(h*6)
    local p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s)
    if i==0 then return v,t,p elseif i==1 then return q,v,p elseif i==2 then return p,v,t
    elseif i==3 then return p,q,v elseif i==4 then return t,p,v end
    return v,p,q
end
local function toHex(r,g,b)
    return ("%02x%02x%02x"):format(math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5))
end
E.toHSV,E.toRGB,E.toHex=toHSV,toRGB,toHex

-- The role being edited: {token,row title,slot name,before=the player's own value then}.
local picked,hsv
local typed
function E.select(token,title,slot)
    local custom=Theme.custom()
    picked={token=token,title=title,slot=slot,theme=Theme.theme,before=custom and custom.colors[token]}
    hsv={toHSV(Theme.palette[token])}
    typed=nil
    H.redraw()
end
-- "live" repaints this page only, for a drag; otherwise the whole addon.
function E.set(hex,live)
    if not picked then return end
    ensureOwn()
    picked.theme=Theme.theme
    Theme.setColor(picked.token,hex)
    if live then
        Theme.restyle(true)
        H.filter()
    else Theme.repaint() end
end
local function choose(hex,live)
    hsv={toHSV(hex)}
    typed=nil
    E.set(hex,live)
end
local function pickHSV(h,s,v,live)
    hsv={h,s,v}
    typed=nil
    E.set(toHex(toRGB(h,s,v)),live)
end

---------------------------------------------------------------------------
-- The picker's two drag areas: a saturation and brightness square, a hue bar.
local PICK_W,SQUARE_H,HUE_H=196,118,14
local function gradient(t,dir,a,b)
    if not (t.SetGradient and CreateColor) then return false end
    t:SetColorTexture(1,1,1,1)
    t:SetGradient(dir,CreateColor(a[1],a[2],a[3],a[4]),CreateColor(b[1],b[2],b[3],b[4]))
    return true
end
local function rounded(frame,textures)
    for _,t in ipairs(textures) do Theme.mask(frame,t) end
end
local function marker(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetSize(10,10)
    f:SetFrameLevel(parent:GetFrameLevel()+2)
    Theme.shape(f,"ARTWORK",0,true):SetColorTexture(1,1,1,1)
    Theme.shape(f,"ARTWORK",1,true):SetColorTexture(0,0,0,1)
    return f
end
-- "move" gets the mouse place inside the frame as two shares of its size.
local function drag(frame,move)
    frame:EnableMouse(true)
    local function at(live)
        local x,y=GetCursorPosition()
        local scale=frame:GetEffectiveScale()
        local u=(x/scale-(frame:GetLeft() or 0))/frame:GetWidth()
        local v=((frame:GetTop() or 0)-y/scale)/frame:GetHeight()
        move(math.max(0,math.min(1,u)),math.max(0,math.min(1,v)),live)
    end
    local function stop()
        if not frame.dragging then return end
        frame.dragging=nil
        frame:SetScript("OnUpdate",nil)
        at(false)
    end
    frame:SetScript("OnMouseDown",function(_,key)
        if key~="LeftButton" then return end
        frame.dragging,frame.wait=true,0
        at(true)
        frame:SetScript("OnUpdate",function(_,dt)
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then stop() return end
            -- Every step repaints the page: twenty a second are enough to follow.
            frame.wait=frame.wait+dt
            if frame.wait<.05 then return end
            frame.wait=0
            at(true)
        end)
    end)
    frame:SetScript("OnMouseUp",stop)
end
H.kinds.themeSquare=function(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetFrameLevel(parent:GetFrameLevel()+3)
    f.base=f:CreateTexture(nil,"BACKGROUND")
    f.base:SetAllPoints()
    f.white=f:CreateTexture(nil,"BORDER")
    f.white:SetAllPoints()
    f.black=f:CreateTexture(nil,"ARTWORK")
    f.black:SetAllPoints()
    if not gradient(f.white,"HORIZONTAL",{1,1,1,1},{1,1,1,0}) then f.white:Hide() end
    if not gradient(f.black,"VERTICAL",{0,0,0,1},{0,0,0,0}) then f.black:Hide() end
    rounded(f,{f.base,f.white,f.black})
    f.mark=marker(f)
    drag(f,function(u,v,live) if hsv then pickHSV(hsv[1],u,1-v,live) end end)
    return f
end
H.kinds.themeHue=function(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetFrameLevel(parent:GetFrameLevel()+3)
    local mask
    if f.CreateMaskTexture then
        mask=f:CreateMaskTexture()
        if mask:SetTexture("Interface\\AddOns\\RaidManagerForever\\Media\\Round\\Mask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")==false then mask=nil
        else mask:SetAllPoints(f) end
    end
    for i=0,5 do
        local t=f:CreateTexture(nil,"ARTWORK")
        t:SetSize(PICK_W/6,HUE_H)
        t:SetPoint("TOPLEFT",f,"TOPLEFT",i*PICK_W/6,0)
        local a,b={toRGB(i/6,1,1)},{toRGB((i+1)/6,1,1)}
        a[4],b[4]=1,1
        if not gradient(t,"HORIZONTAL",a,b) then t:SetColorTexture(a[1],a[2],a[3],1) end
        if mask and t.AddMaskTexture then t:AddMaskTexture(mask) end
    end
    f.mark=marker(f)
    drag(f,function(u,_,live) if hsv then pickHSV(math.min(u,.999),hsv[2],hsv[3],live) end end)
    return f
end
local function place(mark,frame,x,y)
    mark:ClearAllPoints()
    mark:SetPoint("CENTER",frame,"TOPLEFT",x,-y)
end

-- One clickable square of colour.
local function swatch(s,x,y,w,h,hex,selected,fn,tip)
    local b=s:button(x,y,w,h,"",fn,"swatch")
    b.bg:color(hex,hex,1)
    local edge=Theme.text(selected and "textPrimary" or "btnBorder")
    b.edges:color(edge,edge,1)
    b.swatch=hex
    b.enter=tip and function()
        GameTooltip:SetOwner(b,"ANCHOR_TOPLEFT")
        GameTooltip:SetText(tip,1,.82,0)
        GameTooltip:AddLine("#"..hex:upper(),1,1,1)
        GameTooltip:Show()
    end or nil
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end

local function picker(s,x,y,h)
    s:box(x,y,PICK_W+20,h,"panel")
    x,y=x+10,y+8
    if not picked then
        local hint=s:label(x,y,PICK_W,0,T("Click a colour square to change it. Hover an example to see it live."),muted,M.fontMd)
        hint:SetWordWrap(true)
        hint:SetHeight(0)
        return
    end
    local hex=Theme.palette[picked.token]
    s:label(x,y,PICK_W,18,T(picked.title),gold,M.fontMd,true)
    s:label(x,y+17,PICK_W,16,T(picked.slot),muted,M.fontSm)
    y=y+38
    local square=s:get("themeSquare",x,y,PICK_W,SQUARE_H)
    local r,g,b=toRGB(hsv[1],1,1)
    square.base:SetColorTexture(r,g,b,1)
    place(square.mark,square,hsv[2]*PICK_W,(1-hsv[3])*SQUARE_H)
    y=y+SQUARE_H+8
    local hue=s:get("themeHue",x,y,PICK_W,HUE_H)
    place(hue.mark,hue,hsv[1]*PICK_W,HUE_H/2)
    y=y+HUE_H+8
    -- Then and now side by side, and the value to type or copy.
    local before=picked.before or Theme.stock(picked.token)
    swatch(s,x,y,32,24,before,false,function() choose(before) end,T("Before"))
    swatch(s,x+34,y,32,24,hex,true,noop,T("Now"))
    s:label(x+74,y,12,24,"#",muted,M.fontMd)
    s:field(x+86,y,PICK_W-86,24,"rrggbb",typed or hex,function(value)
        local clean=value:gsub("#",""):match("^%s*(%x%x%x%x%x%x)%s*$")
        typed=value
        if clean and clean:lower()~=Theme.palette[picked.token] then
            hsv={toHSV(clean:lower())}
            E.set(clean:lower(),true)
        end
    end,true)
    y=y+32
    -- Ready colours: the classes, black and white, and the theme's own accents.
    local quick={"cls_WARRIOR","cls_MAGE","cls_HUNTER","cls_ROGUE","cls_DRUID","cls_PRIEST","cls_PALADIN",
        "cls_WARLOCK","cls_SHAMAN","000000","606060","c0c0c0","textAccent","p1","p2","p3","danger","info"}
    for i,token in ipairs(quick) do
        local value=Theme.text(token)
        swatch(s,x+((i-1)%9)*22,y+math.floor((i-1)/9)*20,20,18,value,false,function() choose(value) end)
    end
    y=y+46
    local reset=s:button(x,y,PICK_W,M.btnH,T("Default colour"),function()
        hsv={toHSV(Theme.stock(picked.token))}
        typed=nil
        E.set(nil)
    end)
    reset:SetEnabled(Theme.overridden(picked.token))
    s:button(x,y+M.btnH+4,PICK_W,M.btnH,T("Undo"),function()
        hsv={toHSV(picked.before or Theme.stock(picked.token))}
        typed=nil
        E.set(picked.before)
    end)
end

---------------------------------------------------------------------------
-- Theme list, names, sharing.
local function switch(id)
    picked=nil
    Theme.apply(id)
end
function E.dropdown(s,x,y,w)
    local items={}
    for _,entry in ipairs(Theme.list()) do
        items[#items+1]={label=Theme.name(entry.id),on=entry.id==Theme.theme,pick=function() switch(entry.id) end}
    end
    H.dropdown(s,"themes",x,y,w,Theme.name(Theme.theme),items)
end
local function askName(title,value,done)
    local m=H.modal(420,160,title)
    local name=value
    local field
    local function accept()
        local text=(field:GetText() or ""):match("^%s*(.-)%s*$")
        if text=="" then return end
        H.close()
        done(text)
    end
    field=m:field(18,52,384,30,T("Theme name"),value,nil,true)
    field:SetMaxLetters(32)
    field:SetScript("OnEnterPressed",accept)
    m:button(170,110,110,M.btnLgH,T("Cancel"),H.close)
    m:button(292,110,110,M.btnLgH,T("Done"),accept,"primary")
    field:SetFocus()
end
local function ask(title,note,label,done)
    local m=H.modal(420,170,title)
    local line=m:label(18,50,384,0,note,muted,M.fontMd)
    line:SetWordWrap(true)
    line:SetHeight(0)
    m:button(170,120,110,M.btnLgH,T("Cancel"),H.close)
    m:button(292,120,110,M.btnLgH,label,function() H.close() done() end,"primary")
end
local function copyTheme()
    local from=Theme.theme
    askName(T("New theme"),uniqueName(T("My %s"):format(Theme.name(from))),function(name)
        switch(Theme.create(from,name))
        H.redraw()
    end)
end
local function renameTheme()
    local id=Theme.theme
    askName(T("Rename theme"),Theme.name(id),function(name)
        Theme.rename(id,name)
        Theme.repaint()
    end)
end
local function deleteTheme()
    local id=Theme.theme
    ask(T("Delete theme"),T("\"%s\" will be deleted for good."):format(Theme.name(id)),T("Delete"),function()
        picked=nil
        Theme.delete(id)
    end)
end
local function resetTheme()
    ask(T("Reset theme"),T("Every colour of \"%s\" goes back to the theme it was copied from."):format(Theme.name(Theme.theme)),T("Reset"),function()
        picked=nil
        Theme.resetColors()
        Theme.repaint()
    end)
end
local function exportTheme()
    H.copyWindow(T("Share theme"),T("Send this line to a friend: they paste it into Import."),Theme.export(Theme.theme))
end
function E.import(line)
    local id=Theme.import(line)
    if not id then
        F.say("That is not a theme line.")
        return false
    end
    Theme.rename(id,uniqueName(Theme.name(id)))
    switch(id)
    return true
end
local function importTheme()
    local m=H.modal(520,170,T("Import theme"))
    m:label(18,46,484,20,T("Paste a theme line here."),muted,M.fontMd)
    local field=m:field(18,70,484,30,"RMFT1;…","",nil,true)
    field:SetMaxLetters(0)
    local function accept()
        local line=field:GetText()
        if E.import(line) then H.close() H.redraw() end
    end
    field:SetScript("OnEnterPressed",accept)
    m:button(270,120,110,M.btnLgH,T("Cancel"),H.close)
    m:button(392,120,110,M.btnLgH,T("Import"),accept,"primary")
    field:SetFocus()
end

---------------------------------------------------------------------------
-- The page: theme bar, groups, the roles with their examples, the picker.
function E.open()
    E.shown=true
    picked=nil
    H.redraw()
end
function E.close()
    E.shown,picked=false,nil
    H.redraw()
end
H.closers[#H.closers+1]=function()
    if not (E.shown and picked and H.section==7) then return end
    picked=nil
    H.redraw()
    return true
end
-- Buttons in a line that wraps when the page is narrow.
local function flow(s,w,y,entries,variant)
    local x=0
    for _,entry in ipairs(entries) do
        local wide=H.measure(entry[1],M.fontSm,true)+22
        if x>0 and x+wide>w then x,y=0,y+M.btnH+4 end
        local b=s:button(x,y,wide,M.btnH,entry[1],entry[2],entry.variant or variant,nil,false,M.fontSm)
        if entry.off then b:SetEnabled(false) end
        x=x+wide+4
    end
    return y+M.btnH
end

function E.draw(s)
    local w=s.w
    -- A theme picked in the list may not be the one the colour was chosen in.
    if picked and picked.theme~=Theme.theme then picked=nil end
    local own=Theme.custom()~=nil
    s:label(0,0,w-190,28,T("Theme editor"),gold,17,true)
    s:button(w-180,0,180,28,T("Back to Settings"),E.close,"soft")
    local drop=math.min(230,w)
    local y=36
    local actions={{T("Copy"),copyTheme},{T("Rename"),renameTheme,off=not own},{T("Delete"),deleteTheme,off=not own},
        {T("Reset"),resetTheme,off=not own},{T("Share"),exportTheme},{T("Import"),importTheme}}
    local wide=0
    for _,entry in ipairs(actions) do wide=wide+H.measure(entry[1],M.fontSm,true)+26 end
    local bottom
    if drop+8+wide<=w then
        local x=drop+8
        for _,entry in ipairs(actions) do
            local bw=H.measure(entry[1],M.fontSm,true)+22
            local b=s:button(x,y,bw,M.btnH,entry[1],entry[2],"plain",nil,false,M.fontSm)
            if entry.off then b:SetEnabled(false) end
            x=x+bw+4
        end
        bottom=y+M.btnH
    else bottom=flow(s,w,y+M.inputH+6,actions,"plain") end
    local dropTop=y
    y=bottom+6
    s:label(0,y,w,16,T(own and "Your theme: changes are saved at once." or "Built-in theme: the first change makes your own copy."),muted,M.fontSm)
    y=y+22
    local tabs={}
    for i,g in ipairs(groups) do
        tabs[i]={T(g.title),function() E.group=i picked=nil H.redraw() end,variant=E.group==i and "subtabActive" or "subtab"}
    end
    y=flow(s,w,y,tabs,"subtab")+8

    local height=math.max(120,s.h-y)
    local listW=w-PICK_W-28
    local custom=Theme.custom()
    picker(s,listW+8,y,math.max(height,370))
    local list=s:scroll("themeRows"..E.group,0,y,listW,height)
    local inner=list.w-12
    local at=0
    for _,def in ipairs(groups[E.group].rows) do
        -- The squares go under the title when both do not fit one line.
        local squares=#def.slots*26
        local reset=56
        local below=inner-squares-reset<130
        local rowH=(below and 46 or 24)+def.height+12
        list:box(0,at,list.w,rowH-4,"card")
        list:label(8,at+4,below and inner-reset-8 or inner-squares-reset-8,18,T(def.title),white,M.fontMd,true)
        local sx=below and 8 or inner-squares-reset
        local sy=at+(below and 24 or 4)
        local changed=false
        for i,slot in ipairs(def.slots) do
            local token,name=slot[1],slot[2]
            changed=changed or custom and custom.colors[token]~=nil
            swatch(list,sx+(i-1)*26,sy,22,18,Theme.palette[token],picked and picked.token==token,
                function() E.select(token,def.title,name) end,T(def.title)..": "..T(name))
        end
        if changed then
            list:button(inner-reset+4,at+4,reset-4,18,T("Reset"),function()
                for _,slot in ipairs(def.slots) do Theme.setColor(slot[1],nil) end
                if picked then hsv={toHSV(Theme.palette[picked.token])} end
                Theme.repaint()
            end,"soft",nil,false,10)
        end
        def.example(list,8,at+(below and 48 or 26),inner-8)
        at=at+rowH
    end
    list:finish(at)
    E.dropdown(s,0,dropTop,drop)
end
