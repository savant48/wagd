local addon, F = ...
local T = F.T
local win, tabs, pages, status, dialog, render, selectTab, reopen, stale, edit
local ensure, warming
-- "broken": a part of the window failed; its frames are half made until /reload.
local broken, queued, driving
local test, savedView
local tab, viewed = 1, nil
local raid = F.raids[1]
-- The bosses ticked in the Raid Browser: a set per raid, kept until /reload.
local ticked = {}
local lootTitle, drops, focus, all
-- The item Demand was opened for: "only my wishes" never hides it.
local asked
-- Demand (all) and Set Priority (cached) show every cached player outside a raid.
-- A manual choice lasts until the raid state changes; test views keep their own.
local cached, scopeRaid
local function syncScope()
    if test then return end
    local raid=not not IsInRaid()
    if raid~=scopeRaid then scopeRaid,all,cached=raid,not raid,not raid end
end
local demandRaid,demandBoss,demandText=nil,nil,""
local gold, muted = "f5d77f", "94a3b8"
local tier = {"p1","p2","p3"}
local function color(value,hex) return "|cff"..F.ThemeManager.text(hex)..value.."|r" end
local function priority(p) return color("P"..p,tier[p]) end
-- The whole of a line the client had to cut with "...", as a tooltip. Asked on hover,
-- since only a laid out line knows whether it was cut.
local function isCut(line)
    if line.IsTruncated then return line:IsTruncated() end
    return line.GetUnboundedStringWidth and line:GetUnboundedStringWidth()>line:GetWidth()+1 or false
end
local function fullTip(owner,line)
    if not isCut(line) then return end
    GameTooltip:SetOwner(owner,"ANCHOR_TOPLEFT")
    GameTooltip:SetText(line:GetText(),1,1,1,1,true)
    GameTooltip:Show()
end
-- One date everywhere: day and month in numbers, the same in both languages.
local function stamp(t) return date("%d.%m %H:%M",t) end

local M={headerH=38,sidebarW=188,btnH=24,btnSmH=20,btnLgH=28,
    inputH=24,subTabH=24,roleW=36,roleH=15,iconMd=30,iconSm=22,
    fontXs=9,fontSm=10,fontMd=11,fontLg=13}
local round=function(n) return math.floor(n+.5) end
local placements,raidLists
local raidAreaHeight,raidPageHeight=590,488
local function place(frame,x,y,w,h)
    frame:SetSize(round(w),round(h))
    frame:SetPoint("TOPLEFT",round(x),-round(y))
    if placements then
        placements[#placements+1]={frame=frame,x=x,y=y,w=w,h=h}
    end
    return frame
end
local function background(frame,r,g,b,a)
    local t = frame:CreateTexture(nil,"BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function panel(parent,x,y,w,h)
    return place(CreateFrame("Frame",nil,parent),x,y,w,h)
end
local function rgb(hex)
    local theme=F.ThemeManager
    if theme then hex=theme.palette[hex] or hex end
    return tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255
end
local function style(frame,variant,mark) F.ThemeManager.skin(frame,variant,mark) end
-- The first face is the default. "scale" keeps a wide or small face close to the
-- width the layout was made for; "single" faces have no bold file.
local faces={
    {key="NotoSans",name="Noto Sans",scale=1},
    {key="Philosopher",name="Philosopher",scale=1},
    {key="Exo2",name="Exo 2",scale=1},
    {key="AlegreyaSans",name="Alegreya Sans",scale=1.1},
    {key="Forum",name="Forum",scale=1.08,single=true},
    {key="CormorantSC",name="Cormorant SC",scale=1.05},
    {key="Jura",name="Jura",scale=.94},
    {key="Pangolin",name="Pangolin",scale=1,single=true},
    {key="Comfortaa",name="Comfortaa",scale=.9},
}
local faceByKey={}
for _,f in ipairs(faces) do faceByKey[f.key]=f end
local media="Interface\\AddOns\\RaidManagerForever\\Media\\"
-- Settings, "Text size": on top of the UI scale, for the addon's own text only.
-- Normal is the look the layout was made for and leaves the saved field empty.
local textSizes={small=.9,big=1.15}
local function textFactor()
    local settings=F.guild and F.guild.settings
    return settings and textSizes[settings.textSize] or 1
end
local function setFont(line,px,bold,only)
    local manager=F.ThemeManager
    local face=faceByKey[only or manager.face] or faces[1]
    local path=media..(face==faces[1] and "" or "Fonts\\")..face.key.."-"..(bold and not face.single and "Bold" or "Regular")..".ttf"
    -- A file added by an update is unknown until the client restarts.
    if line:SetFont(path,px*face.scale,"")==false then
        line:SetFont(media.."NotoSans-"..(bold and "Bold" or "Regular")..".ttf",px,"")
    end
    line.textPx=px
    local shadow=manager.tokens().shadow
    line:SetShadowColor(0,0,0,1)
    line:SetShadowOffset(shadow,-shadow)
end
-- The layout has fixed widths. A larger text that would be cut there gives the size
-- back, never below Normal: Big shows nothing less than Normal does.
local function fit(line)
    local set=F.ThemeManager.fonts[line]
    local factor=textFactor()
    if not set or factor<=1 then return end
    local size,want=set[1],set[1]*factor
    local function apply(px) if px~=line.textPx then setFont(line,px,set[2],set[3]) end end
    local width=line:GetWidth() or 0
    if line.wraps then
        apply(want)
        local height=line:GetHeight() or 0
        if height>0 and (line.IsTruncated and line:IsTruncated() or (line:GetStringHeight() or 0)>height+1) then apply(size) end
        return
    end
    local measure=line.GetUnboundedStringWidth or line.GetStringWidth
    local wide=width>1 and measure(line) or 0
    local full=wide*want/line.textPx
    apply(full>width and math.max(size,math.floor(want*width/full*4)/4) or want)
end
local function font(line,size,bold,only)
    F.ThemeManager.fonts[line]={size,bold,only}
    setFont(line,size*textFactor(),bold,only)
    if line.fits then fit(line) end
end
-- Whatever changes the text or its room later is measured again.
local function watchFit(line)
    line.fits=true
    if not hooksecurefunc then return end
    hooksecurefunc(line,"SetWordWrap",function(self,wraps) self.wraps=wraps and true or false fit(self) end)
    for _,method in ipairs({"SetText","SetWidth","SetSize"}) do hooksecurefunc(line,method,fit) end
end
-- Colour a registered line so that a skin switch can translate it again.
local function tint(line,hex)
    line.tint=hex
    line:SetTextColor(rgb(F.ThemeManager.text(hex)))
end
-- Window resizing scales x positions. A pinned frame instead keeps its design offset from
-- "anchor" (text beside an icon), while its right edge still stretches with the row.
local function pin(frame,anchor)
    frame.raidAnchor=anchor or 0
    return frame
end
local function text(parent,x,y,w,h,label,fontName,align)
    local line = place(parent:CreateFontString(nil,"OVERLAY",fontName or "GameFontHighlight"),x,y,w,h)
    line:SetJustifyH(align or "LEFT")
    line:SetWordWrap(false)
    watchFit(line)
    font(line,fontName=="GameFontNormalLarge" and M.fontLg or fontName=="GameFontHighlightSmall" and M.fontSm or M.fontMd,fontName=="GameFontNormalLarge" or fontName=="GameFontNormal")
    if fontName=="GameFontNormal" or fontName=="GameFontNormalLarge" then tint(line,gold) end
    F.caption(line,label or "")
    return line
end
-- One-symbol buttons are drawn with lines: a font's side bearings and baseline put
-- its "+" or "x" off centre, differently in every face. Strokes are in unit space.
local marks={
    ["+"]={{-1,0,1,0},{0,-1,0,1}},
    ["-"]={{-1,0,1,0}},
    ["×"]={{-.75,-.75,.75,.75},{-.75,.75,.75,-.75}},
    ["‹"]={{.4,.8,-.4,0},{-.4,0,.4,-.8}},
    ["›"]={{-.4,.8,.4,0},{.4,0,-.4,-.8}},
    ["←"]={{-1,0,1,0},{-1,0,-.25,.72},{-1,0,-.25,-.72}},
    ["→"]={{-1,0,1,0},{1,0,.25,.72},{1,0,.25,-.72}},
    ["⤢"]={{-.8,-.8,.8,.8},{.1,.8,.8,.8},{.8,.8,.8,.1},{-.8,-.8,-.1,-.8},{-.8,-.8,-.8,-.1}},
    ["⌄"]={{-.8,.4,0,-.4},{0,-.4,.8,.4}},
}
marks["–"],marks["−"],marks.X=marks["-"],marks["-"],marks["×"]
-- The text stays on the label, unseen, so it still names the button.
local function mark(b,w,h,value)
    local shape=b.CreateLine and marks[value]
    for _,line in ipairs(b.sign or {}) do line:Hide() end
    b.signed=shape and true or false
    b.label:SetAlpha(shape and 0 or 1)
    if not shape then return end
    b.sign=b.sign or {}
    local r=math.max(4,math.min(7,math.min(w,h)*.24))
    for i,s in ipairs(shape) do
        local line=b.sign[i]
        if not line then line=b:CreateLine(nil,"ARTWORK") b.sign[i]=line end
        line:SetThickness(1.6)
        line:SetStartPoint("CENTER",b,s[1]*r,s[2]*r)
        line:SetEndPoint("CENTER",b,s[3]*r,s[4]*r)
        line:Show()
    end
    style(b,b.variant,b.mark)
end
local function button(parent,x,y,w,h,label,action,noTemplate)
    local b=place(CreateFrame("Button",nil,parent),x,y,w,h)
    b.isItem=noTemplate
    -- One unit in, so both washes stay inside the rounded border.
    local hover = F.ThemeManager.shape(b,"HIGHLIGHT",1)
    local press = F.ThemeManager.shape(b,"OVERLAY",1)
    press:Hide()
    b.hover,b.press=hover,press
    -- The game reports the mouse on a disabled button too; it shows no press.
    b:SetScript("OnMouseDown",function(self) if not self.IsEnabled or self:IsEnabled() then press:Show() end end)
    b:SetScript("OnMouseUp",function() press:Hide() end)
    b:SetScript("OnHide",function() press:Hide() end)
    b.label = text(b,4,0,w-8,h,label,nil,"CENTER")
    tint(b.label,"e2e8f0")
    style(b,noTemplate and "item" or "plain")
    if b.HookScript then
        local function repaint() style(b,b.variant,b.mark) end
        b:HookScript("OnEnable",repaint)
        b:HookScript("OnDisable",repaint)
    end
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",action)
    mark(b,w,h,label)
    return b
end
local function active(b,on)
    tint(b.label,on and gold or "cbd5e1")
    if b.isItem then style(b,on and "itemSelected" or "item") else style(b,on and "on" or "plain") end
end
local function subtab(b,on)
    tint(b.label,on and gold or "cbd5e1")
    F.ThemeManager.skinSubTab(b,on)
end
local function tooltip(b)
    if b.id and b.id > 0 and (not b.tipZone or b.tipZone(b)) then
        -- b.pictured is the item pictured in place of b.id, a class piece for a token.
        if b.tipZone then
            -- A browser row: one fixed spot over its P1-P3 buttons, clear of the names.
            GameTooltip:SetOwner(b,"ANCHOR_NONE")
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("TOPRIGHT",b,"TOPRIGHT",-8,0)
        else
            GameTooltip:SetOwner(b,"ANCHOR_CURSOR_RIGHT")
        end
        GameTooltip:SetItemByID(b.pictured or b.id)
        if b.pictured then GameTooltip:AddLine(T("From token: %s"):format(F.flb.name(b.id)),rgb("tipNote")) end
        -- b.wishes is the list of the player this widget describes, if not mine.
        local other=F.partner(b.wishes or F.me and F.me.wishlist,b.id)
        if other then GameTooltip:AddLine(T("Linked with: %s"):format(F.flb.name(other)),rgb("tipNote")) end
        GameTooltip:Show()
    end
end
-- A pair for a tooltip that is not read from anyone's current wishlist.
local function pairList(head,reward) return {[head]={link=reward},[reward]={link=head}} end
local pairText={owned="Reward owned",head="Head received"}
-- IsMouseOver is pure geometry: it is also true on hidden pages and under dialogs.
-- Only OnEnter tells that the mouse is really on a widget, so redraws rely on it.
-- "zone" narrows the tooltip to parts of a wide row. The mouse moves between them
-- without leaving the row, so a hovered row has to watch for that itself.
local function tipTarget(b,zone)
    b.tipZone=zone
    local function watch(self)
        local over=zone(self) and true or false
        if over==self.tipOver then return end
        self.tipOver=over
        if over then tooltip(self) else GameTooltip:Hide() end
    end
    b:SetScript("OnEnter",function(self)
        self.hovered=true
        if not zone then tooltip(self) return end
        self.tipOver=nil
        watch(self)
        self:SetScript("OnUpdate",watch)
    end)
    b:SetScript("OnLeave",function(self)
        self.hovered=nil
        if zone then self:SetScript("OnUpdate",nil) end
        GameTooltip:Hide()
    end)
end

local lower = strlower or string.lower
local requested, names = {}, {}
local function english(id,name)
    local data=F.englishItems[id]
    if GetLocale and not GetLocale():match("^en") then return data and data[1] end
    return name
end
local function loadName(id)
    if requested[id] then return end
    requested[id] = true
    Item:CreateFromItemID(id):ContinueOnItemLoad(function()
        local name = english(id,C_Item.GetItemInfo(id))
        if name then names[id] = lower(name) end
        F.refresh()
    end)
end
local function item(id)
    local name, link, _, _, _, _, _, _, _, texture = C_Item.GetItemInfo(id)
    if GetLocale and not GetLocale():match("^en") then
        name=english(id,name)
        local tint=link and link:match("|cff(%x%x%x%x%x%x)") or "itemName"
        link=name and color("["..name.."]",tint)
    end
    link=F.ThemeManager.itemLink(link)
    if name then names[id] = lower(name) end
    if not link then loadName(id) end
    return link or name or color("Item #"..id,muted), texture or C_Item.GetItemIconByID(id) or 134400
end
-- The client's own link: nothing is sent, and a closed chat box opens with it.
local function linkItem(id)
    local link=select(2,C_Item.GetItemInfo(id))
    if not link then
        loadName(id)
        F.say("The item link is still loading. Try again in a moment.")
    elseif ChatFrameUtil and ChatFrameUtil.LinkItem then ChatFrameUtil.LinkItem(id,link)
    else F.say("Chat edit box unavailable.") end
end
local function shiftLink(id)
    if not (id and id>0 and IsShiftKeyDown()) then return false end
    linkItem(id)
    return true
end
local function altDown() return IsAltKeyDown and IsAltKeyDown() end
local function icon(parent,x,y,size,action)
    local b = button(parent,x,y,size,size,"",action,true)
    b.tex = place(b:CreateTexture(nil,"ARTWORK"),1,1,size-2,size-2)
    b.tex:SetTexCoord(0.07,0.93,0.07,0.93)
    F.ThemeManager.mask(b,b.tex)
    tipTarget(b)
    return b
end
-- Raids & Wishlist icons link on Shift; F.ui.icon stays plain for the loot window.
local function linkIcon(parent,x,y,size,action)
    return icon(parent,x,y,size,function(self,...)
        if not shiftLink(self.pictured or self.id) and action then action(self,...) end
    end)
end
local function setIcon(b,id)
    b.id = id
    b.wishes, b.pictured = nil, nil
    if id and id > 0 then
        local _, texture = item(id)
        b.tex:SetTexture(texture)
        b.tex:Show()
        b.label:SetText("")
    else
        b.tex:Hide()
        b.label:SetText(color("-",muted))
    end
end

-- Recycle only the visible rows. Wheel and page buttons share one scroll offset.
local function list(parent,x,y,w,h,count,setup,draw,fixedHeight,rowStep)
    local area = panel(parent,x,y,w,h)
    local step = rowStep or math.floor((h-30)/count)
    local visible=count
    local rows, data, offset = {}, {}, 0
    local baseStep, listHeight = step, h
    local pages
    local footer = text(area,35,h-26,w-70,24,"","GameFontHighlightSmall","CENTER")
    -- Optional area.rowStep(row,data): the height the entries need at this width.
    local function reflow()
        step = math.max(baseStep,area.rowStep(rows[1],data))
        for i,row in ipairs(rows) do
            row.listHeight=step-2
            row:SetHeight(step-2)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",0,-(i-1)*step)
        end
        visible = math.max(1,math.min(#rows,math.floor((listHeight-28)/step)))
    end
    local function paint()
        if area.rowStep then reflow() end
        offset = math.min(math.max(offset,0),math.max(0,#data-visible))
        for i,row in ipairs(rows) do
            local entry = i<=visible and data[offset+i]
            row:SetShown(entry and true or false)
            if entry then
                row.entry = entry
                draw(row,entry)
                if row.hovered and row.id and row:IsVisible() and row:IsMouseOver() then tooltip(row) end
            end
        end
        if area.painted then area.painted(data[offset+1]) end
        local first,last,total=offset+1,math.min(offset+visible,#data),#data
        if area.span and total>0 then first,last,total=area.span(first,last,total) end
        footer:SetText(total == 0 and "" or color(("%d - %d  /  %d"):format(first,last,total),muted))
        if pages then pages() end
    end
    local function move(delta)
        GameTooltip:Hide()
        offset = offset+delta
        paint()
    end
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel",function(_,delta) move(-delta*3) end)
    local function addRow(i)
        local row = button(area,0,(i-1)*step,w,step-2,"")
        rows[i] = row
        setup(row,w,step-2)
    end
    for i=1,count do addRow(i) end
    local prev=button(area,0,h-26,30,M.btnH,"<",function() move(-visible) end)
    local nextPage=button(area,w-30,h-26,30,M.btnH,">",function() move(visible) end)
    pages=function()
        prev:SetEnabled(offset>0)
        nextPage:SetEnabled(offset+visible<#data)
    end
    if raidLists then
        local geometry,entry=placements,{}
        raidLists[#raidLists+1]=entry
        -- Runs before frames are placed, so new rows are stretched like the first ones.
        function entry.grow(delta)
            if fixedHeight then return end
            local previous=placements
            placements=geometry
            for i=#rows+1,math.floor((h+delta-28)/baseStep) do addRow(i) end
            placements=previous
        end
        function entry.layout(ratio,delta)
            area.raidRatio=ratio
            local width=w*ratio
            local height=fixedHeight and h or h+delta
            visible=math.max(1,math.min(#rows,math.floor((height-28)/step)))
            area:SetHeight(height)
            listHeight=height
            for _,b in ipairs({prev,nextPage}) do
                b:ClearAllPoints()
                place(b,b==prev and 0 or width-30,height-24,30,M.btnH)
                -- The page stretched the caption too, but the button keeps its size.
                b.label:ClearAllPoints()
                place(b.label,4,0,22,M.btnH)
            end
            footer:ClearAllPoints()
            place(footer,35,height-24,width-70,M.btnH)
            paint()
        end
    end
    function area:update(entries,reset,revealIndex)
        data = entries
        if reset then offset = 0 end
        if revealIndex then self:reveal(revealIndex) end
        paint()
    end
    -- Where the list is scrolled to; "to" brings it back there.
    function area:scrolled(to)
        if to then offset=to paint() end
        return offset
    end
    function area:reveal(i)
        if i <= offset or i > offset+visible then offset = i-1 end
    end
    return area
end

-- A window built when first asked for. The game may cut a long script short anywhere, so a
-- window counts as made only after its last part, and one cut short is built anew.
-- make(pause) builds it hidden, calls pause between parts and returns it. The result is
-- called with "again": it returns the window, at once out of a fight; in a fight a part is
-- built per frame, nil is returned, and "again" runs when the window is ready.
local function staged(make)
    local done,job,queued,ticking
    local function part()
        local ok,err=true
        if coroutine.status(job)~="dead" then ok,err=coroutine.resume(job) end
        if coroutine.status(job)~="dead" then return end
        job=nil
        if done then return end
        queued=nil
        if not ok then geterrorhandler()(err) end
        F.say("The window could not be built. Open it again or type /reload.")
    end
    local function tick()
        if job then
            -- Scheduled before the part: a part cut short must not stop the rest.
            C_Timer.After(0,tick)
            part()
            return
        end
        ticking=nil
        local run=queued
        queued=nil
        if done and run then run() end
    end
    return function(again)
        queued=nil
        if done then return done end
        if not job then job=coroutine.create(function() done=make(coroutine.yield) end) end
        if InCombatLockdown and InCombatLockdown() then
            queued=again
            if not ticking then ticking=true C_Timer.After(0,tick) end
            return
        end
        while job do part() end
        return done
    end
end

-- over: the level of a popup that has to lie over the main window, both being DIALOG.
F.ui={M=M,staged=staged,over=200,style=style,tint=tint,subtab=subtab,rgb=rgb,font=font,textFactor=textFactor,place=place,panel=panel,background=background,text=text,button=button,list=list,active=active,
    faces=faces,mark=mark,item=item,pin=pin,shiftLink=shiftLink,tipTarget=tipTarget,icon=icon,setIcon=setIcon,color=color,priority=priority,pairList=pairList,fullTip=fullTip,stamp=stamp}

local function buildEditor()
    dialog = panel(win,0,0,F.hub.w,F.hub.h)
    dialog:SetFrameLevel(win:GetFrameLevel()+40)
    dialog:EnableMouse(true)
    dialog:EnableMouseWheel(true)
    style(dialog,"dim")
    local box = panel(dialog,362,162,474,342)
    box:ClearAllPoints()
    box:SetPoint("CENTER")
    style(box,"popup")
    local pic = linkIcon(box,18,16,42)
    local title = text(box,72,14,380,25,"","GameFontNormalLarge")
    local note = text(box,72,39,380,20,"","GameFontHighlightSmall")
    local tiers, choices = {}, {}
    local id, slot, replaceP
    -- Quest head: the chosen priority and reward, what blocks them, what may go.
    local pickP, picked, blocked, replaced
    local hand = button(box,18,71,438,27,"",function()
        slot = slot == "WEAPON_MAIN" and "WEAPON_OFF" or "WEAPON_MAIN"
        replaceP = nil
        dialog.redraw()
    end)
    local function close() dialog:Hide() end
    local function choose(p,replace)
        local ok = F.assign(id,slot,p,replace)
        if ok then close() else replaceP = p dialog.redraw() end
    end
    local function tryPair(reward)
        picked=reward
        local ok,conflicts,full = F.assignPair(id,reward,pickP,replaced)
        if ok then return close() end
        blocked=conflicts and {ids=conflicts,item=full}
        dialog.redraw()
    end
    for p=1,3 do
        local level = p
        tiers[p] = button(box,18+(p-1)*148,108,142,36,"",function()
            if not F.questHead[id] then return choose(level) end
            pickP,blocked,replaced = level,nil,{}
            dialog.redraw()
        end)
    end
    local prompt = text(box,18,150,438,24,"","GameFontHighlightSmall")
    for i=1,6 do
        local b = button(box,18+((i-1)%2)*222,176+math.floor((i-1)/2)*32,216,29,"",function(self)
            if shiftLink(self.id) then return end
            if blocked then
                replaced[self.id]=true
                tryPair(picked)
            elseif replaceP then choose(replaceP,self.id) end
        end)
        tipTarget(b)
        choices[i] = b
    end
    local rewards = {}
    for i,reward in ipairs(F.questRewards) do
        local b = button(box,18,176+(i-1)*38,438,36,"",function()
            if not shiftLink(reward) then tryPair(reward) end
        end)
        b.pic = place(b:CreateTexture(nil,"ARTWORK"),4,3,M.iconMd,M.iconMd)
        b.pic:SetTexCoord(.07,.93,.07,.93)
        F.ThemeManager.mask(b,b.pic)
        b.title = text(b,40,1,292,18)
        b.stats = text(b,40,18,392,17,"","GameFontHighlightSmall")
        b.where = text(b,332,1,100,18,"","GameFontHighlightSmall","RIGHT")
        tipTarget(b)
        rewards[i] = b
    end
    button(box,18,292,124,32,"Clear",function() choose(nil) end)
    button(box,152,292,158,32,"View demand",function()
        close()
        F.showLoot("Selected item",{id},id)
    end)
    button(box,320,292,136,32,"Cancel",close)
    function dialog.redraw()
        local list = F.me.wishlist
        local w = list[id]
        local head = F.questHead[id] ~= nil
        local offered = not F.hiddenItem(id)
        local reward = head and F.partner(list,id) or nil
        setIcon(pic,id)
        title:SetText((item(id)))
        local about = F.slotName(slot)..(F.kind(id) == "TWO" and "  /  "..T("Both hands") or "")..
            (w and "    "..T("Current").."  "..priority(w.p).."  "..F.slotName(w.slot) or "")
        if head then
            local state = F.pairState(F,F.name,id,reward)
            about = about.."    "..(reward and F.flb.name(reward) or T("Reward not chosen"))
                ..(state and "  /  "..T(pairText[state]) or "")
        end
        note:SetText(about)
        hand:SetShown(F.kind(id) == "ONE")
        hand.label:SetText(F.labels[slot].."    /    "..T("Switch hand"))
        for p=1,3 do
            local used = #F.occupants(list,slot,p)
            tiers[p]:SetShown(offered)
            tiers[p].label:SetText(priority(p).."     "..used.."/"..F.capacity(slot,p))
            local marked = replaceP or pickP
            local on=p == marked or (not marked and w and w.p == p)
            active(tiers[p],on)
            if on then style(tiers[p],"prio"..p) end
        end
        local picking = head and pickP ~= nil and not blocked
        for i,b in ipairs(rewards) do
            b:SetShown(picking)
            if picking then
                local rewardID = F.questRewards[i]
                local link,texture = item(rewardID)
                local data,rewardSlot = F.englishItems[rewardID],F.slot(rewardID)
                b.id = rewardID
                b.pic:SetTexture(texture)
                b.title:SetText(link)
                b.stats:SetText(color(data and data[3] or "","statText"))
                b.where:SetText(color(F.slotName(rewardSlot).."  "..#F.occupants(list,rewardSlot,pickP,list[rewardID] and rewardID)
                    .."/"..F.capacity(rewardSlot,pickP),muted))
                active(b,rewardID == (reward or picked))
            end
        end
        local ids = {}
        if head and blocked then
            for _,other in ipairs(blocked.ids) do
                if list[other] then ids[#ids+1] = other end
            end
            prompt:SetText(color(T("%s is full. Click an item to replace it."):format(F.slotName(F.slot(blocked.item))),gold))
        elseif picking then
            prompt:SetText(color(T("Choose the reward you want for the head."),gold))
        elseif replaceP then
            ids = F.conflicts(list,id,slot,replaceP)
            local linked
            for _,other in ipairs(ids) do linked = linked or F.partner(list,other) end
            prompt:SetText(color(#ids==2 and replaceP==1 and F.kind(id)=="TWO" and
                T("Both items will be removed. Click either to confirm.")
                or T(linked and "Click an item to replace it. Its linked item goes too."
                    or "Click an item below to replace it."),gold))
        else
            prompt:SetText(color(offered and T("Select a priority to add or move this item.")
                or T("The other faction's head. Use Clear to remove it."),muted))
            for p=1,3 do
                for _,other in ipairs(F.occupants(list,slot,p)) do ids[#ids+1] = other end
            end
        end
        for i,b in ipairs(choices) do
            b.id = not picking and ids[i] or nil
            b:SetShown(b.id ~= nil)
            if b.id then b.label:SetText(priority(list[b.id].p).."   "..item(b.id)) end
        end
    end
    edit = function(itemID,level)
        local list = F.me.wishlist
        local reward
        -- A reward is edited through its head: the two are one choice.
        if F.questReward[itemID] then
            local head = F.partner(list,itemID) or F.head()
            if head then reward,itemID = itemID,head end
        end
        id, replaceP, pickP, blocked, replaced = itemID, nil, nil, nil, {}
        picked = reward
        slot = F.me.wishlist[id] and F.me.wishlist[id].slot or F.slot(id)
        if level then
            if F.questHead[id] then pickP=level else replaceP=level end
        end
        dialog:SetSize(F.hub.w,F.hub.h)
        dialog.redraw()
        dialog:Show()
    end
    dialog:Hide()
end

-- Build the localized name index on the first text query, in small batches.
local nextItem, loading = 1, false
local function indexNames()
    loading = true
    local last = math.min(nextItem+31,#F.catalog)
    for i=nextItem,last do
        local id = F.catalog[i]
        if not names[id] then
            local name = english(id,C_Item.GetItemInfo(id))
            if name then names[id] = lower(name) else loadName(id) end
        end
    end
    nextItem = last+1
    F.refresh()
    if nextItem <= #F.catalog then
        C_Timer.After(0.05,indexNames)
    else
        -- Failed item requests must not leave the UI stuck in a loading state.
        C_Timer.After(8,function() loading = false F.refresh() end)
    end
end

-- Shared by the browser and CSV export. Keep bosses grouped by raid in catalog order.
local sources,order={},{}
for _,raid in ipairs(F.raids) do
    for _,boss in ipairs(raid.bosses) do
        for _,id in ipairs(boss.items) do
            local source=sources[id]
            if not source then
                source={raids={},bosses={},labels={}}
                sources[id]=source
                order[#order+1]=id
            end
            local i=#source.raids
            if source.raids[i]~=raid.name then
                i=i+1
                source.raids[i]=raid.name
                source.bosses[i]=boss.name
            else
                source.bosses[i]=source.bosses[i]..", "..boss.name
            end
            source.labels[i]=raid.name.."  /  "..source.bosses[i]
        end
    end
end

local function itemQuery(raw)
    return lower(raw:match("|Hitem:(%d+)") or raw:match("^%s*(.-)%s*$"))
end
local function searchItems(ids,query)
    if F.head() then
        local shown={}
        for _,id in ipairs(ids) do
            if not F.hiddenItem(id) then shown[#shown+1]=id end
        end
        ids=shown
    end
    if query=="" then return ids,false end
    if not query:match("^%d+$") and nextItem==1 then indexNames() end
    local results,pending={},false
    local numeric=query:match("^%d+$")
    for _,id in ipairs(ids) do
        local key=numeric and tostring(id) or names[id]
        if not key then pending=loading
        elseif key:find(query,1,true) then results[#results+1]=id end
    end
    return results,pending
end

-- Armour types cover body armour only: cloaks and jewellery have no useful type.
local armorTypes={"Cloth","Leather","Mail","Plate"}
local armorSlots={HEAD=true,SHOULDER=true,CHEST=true,WRIST=true,HANDS=true,WAIST=true,LEGS=true,FEET=true}
-- The type named beside a browser row's slot, by the client's item subclass.
local weaponTypes={[0]="Axe",[1]="Axe",[2]="Bow",[3]="Gun",[4]="Mace",[5]="Mace",[6]="Polearm",
    [7]="Sword",[8]="Sword",[9]="Warglaive",[10]="Staff",[13]="Fist weapon",[15]="Dagger",[16]="Thrown",
    [18]="Crossbow",[19]="Wand",[20]="Fishing pole"}
local offArmorTypes={[6]="Shield",[7]="Libram",[8]="Idol",[9]="Totem",[10]="Sigil"}
-- nil for jewellery, cloaks, off-hand frills and anything the client cannot describe.
local function typeName(id)
    local _,_,_,_,_,class,subclass=C_Item.GetItemInfoInstant(id)
    if class==2 then return weaponTypes[subclass] end
    if class~=4 then return end
    if armorSlots[F.kind(id)] then return armorTypes[subclass] end
    return offArmorTypes[subclass]
end
-- A one-hander fits either hand, so both hand filters list it.
local slotOptions={}
for _,slot in ipairs({"HEAD","NECK","SHOULDER","BACK","CHEST","WRIST","HANDS","WAIST","LEGS","FEET",
    "FINGER","TRINKET"}) do
    slotOptions[#slotOptions+1]={label=F.slotKey(slot),kinds={[slot]=true}}
end
for _,option in ipairs({{"Main hand","ONE","WEAPON_MAIN"},{"Off hand","ONE","WEAPON_OFF"},
    {"Two-hand","TWO"},{"Ranged","RANGED"},{"Other","OTHER"}}) do
    local kinds={}
    for i=2,#option do kinds[option[i]]=true end
    slotOptions[#slotOptions+1]={label=option[1],kinds=kinds}
end
F.slotOptions=slotOptions
-- Filters read the client's item data. An item it cannot describe yet is requested
-- and left out until the next refresh; nothing is remembered about it.
-- "armor" and "slots" are sets of the picked values, nil when nothing is picked:
-- an item passes with any of the picked types and any of the picked slots.
local function filterItems(ids,armor,slots)
    if not armor and not slots then return ids,false end
    local results,pending={},false
    for _,id in ipairs(ids) do
        local match=not slots
        if slots then
            local kind=F.kind(id)
            for slot in pairs(slots) do match=match or slot.kinds[kind] end
        end
        if match and armor then
            local _,_,_,_,_,class,subclass=C_Item.GetItemInfoInstant(id)
            if not class then
                loadName(id)
                pending=true
                match=false
            else
                -- Item class 4 is armour; subclasses 1-4 follow armorTypes.
                match=class==4 and armor[subclass] and armorSlots[F.kind(id)]
            end
        end
        if match then results[#results+1]=id end
    end
    return results,pending
end

-- One loot list out of several bosses, in their order. An item two of them drop is
-- listed once, under the first: "owner" names that boss, "also" the others.
local function mergeLoot(bosses)
    local ids,owner,also={},{},{}
    for _,boss in ipairs(bosses) do
        for _,id in ipairs(boss.items) do
            if not owner[id] then
                owner[id]=boss
                ids[#ids+1]=id
            elseif owner[id]~=boss then
                also[id]=also[id] or {}
                table.insert(also[id],boss.name)
            end
        end
    end
    return ids,owner,also
end

local function buildBrowser(page)
    local previous, query, results = nil, "", {}
    -- What the ticked bosses drop; "several" is set only while their lists are merged.
    local loot, owner, also, several = {}, {}, {}, false
    -- A raid opens on its first boss.
    local function picks()
        if not ticked[raid] then ticked[raid]={[raid.bosses[1]]=true} end
        return ticked[raid]
    end
    local function chosen()
        local set,bosses=picks(),{}
        for _,boss in ipairs(raid.bosses) do if set[boss] then bosses[#bosses+1]=boss end end
        return bosses
    end
    local armor, slotFilter, previousArmor, previousSlot
    -- A new set per click, so that a changed filter is a changed value.
    local function flip(set,value)
        if value==nil then return nil end
        local copy={}
        for key in pairs(set or {}) do copy[key]=true end
        copy[value]=not copy[value] or nil
        return next(copy) and copy
    end
    local panelY=26
    local frame=panel(page,270,panelY,714,raidPageHeight-panelY)
    frame:SetFrameLevel(page:GetFrameLevel())
    style(frame,"panel")
    local bossY=panelY
    local bossPanel=panel(page,0,bossY,258,raidPageHeight-bossY)
    style(bossPanel,"panel")
    local allBosses,noBosses
    function page.resize(_,height)
        frame:SetHeight(height-panelY)
        bossPanel:SetHeight(height-bossY)
    end
    local heading = text(page,284,31,192,24,"","GameFontNormal")
    font(heading,13,true)
    local count = text(page,792,33,180,20,"","GameFontHighlightSmall","RIGHT")
    local picker
    local dropdown=button(page,0,0,258,M.inputH,"")
    active(dropdown,true)
    F.hub.symbol(dropdown,11,226,4,16,gold)
    local field = panel(page,520,0,258,M.inputH)
    style(field,"input")
    F.hub.symbol(field,9,8,4,16,muted)
    local search = pin(place(CreateFrame("EditBox",nil,field),30,0,190,M.inputH))
    search:SetAutoFocus(false)
    font(search,12)
    search:SetMaxLetters(100)
    local placeholder = pin(text(field,30,0,190,M.inputH,color("Search all raids by name or ID",muted),"GameFontHighlightSmall"))
    local function clear()
        search:SetText("")
        search:ClearFocus()
    end
    local reset = button(field,218,0,28,M.inputH,"X",clear,true)
    style(reset,"chromeless")
    search:SetScript("OnEscapePressed",clear)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    search:SetScript("OnHide",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",function(self)
        local raw = self:GetText()
        query = itemQuery(raw)
        placeholder:SetShown(raw == "")
        reset:SetShown(raw ~= "")
        render()
    end)
    reset:Hide()
    local function demand(id)
        search:ClearFocus()
        if query == "" then
            local bosses=chosen()
            if #bosses==1 then F.showLoot(bosses[1].name,bosses[1].items,id,raid,bosses[1])
            elseif #bosses>1 then
                F.showLoot(#bosses==#raid.bosses and raid.name or "Selected bosses",mergeLoot(bosses),id,raid)
            end
        elseif #results > 0 then F.showLoot("Search results",results,id) end
    end
    local view = button(page,788,0,184,M.btnH,"View boss demand",function() demand() end)
    local empty = text(page,276,180,708,34,"","GameFontHighlight","CENTER")
    local menus={}
    local function closeMenus(except)
        for _,menu in ipairs(menus) do if menu~=except then menu:Hide() end end
    end
    local function toggle(menu)
        closeMenus(menu)
        menu:SetShown(not menu:IsShown())
    end
    local function filterButton(x)
        local menu
        local b=button(page,x,31,150,M.inputH,"",function() toggle(menu) end)
        b.label:ClearAllPoints()
        place(b.label,8,0,118,M.inputH)
        b.label:SetJustifyH("LEFT")
        font(b.label,M.fontSm)
        F.hub.symbol(b,11,132,7,10,gold)
        return b,function(m) menu=m end
    end
    -- Picking a value lights it up and leaves the menu open; "All" clears and closes.
    local function filterMenu(x,columns,width,options,choose)
        local rows=math.ceil(#options/columns)
        local menu=panel(page,x,57,columns*width+8,rows*24+8)
        menu:SetFrameLevel(page:GetFrameLevel()+15)
        menu:EnableMouse(true)
        style(menu,"popup")
        menu.buttons={}
        for i,option in ipairs(options) do
            menu.buttons[i]=button(menu,4+math.floor((i-1)/rows)*width,4+((i-1)%rows)*24,width-2,22,
                option.label,function()
                    if option.value==nil then menu:Hide() end
                    choose(option.value)
                    render()
                end)
        end
        menu:Hide()
        menus[#menus+1]=menu
        return menu
    end
    local function paintMenu(menu,choices,set)
        for i,b in ipairs(menu.buttons) do
            local value=choices[i].value
            if value==nil then active(b,set==nil)
            else active(b,set~=nil and set[value]==true) end
        end
    end
    -- The picked names in menu order; what does not fit becomes "+N".
    local function caption(b,choices,set)
        local picked={}
        for _,choice in ipairs(choices) do
            if choice.value~=nil and set and set[choice.value] then picked[#picked+1]=T(choice.label) end
        end
        if #picked==0 then b.label:SetText(T(choices[1].label)) return end
        for shown=#picked,1,-1 do
            local value=table.concat(picked,", ",1,shown)
            if shown<#picked then value=value.." +"..(#picked-shown) end
            b.label:SetText(value)
            if shown==1 or b.label:GetStringWidth()<=b.label:GetWidth() then return end
        end
    end
    local armorButton,setArmorMenu=filterButton(480)
    local slotButton,setSlotMenu=filterButton(636)
    local armorChoices={{label="All types"}}
    for i,name in ipairs(armorTypes) do armorChoices[i+1]={label=name,value=i} end
    local slotChoices={{label="All slots"}}
    for _,option in ipairs(slotOptions) do slotChoices[#slotChoices+1]={label=option.label,value=option} end
    local armorMenu=filterMenu(480,1,142,armorChoices,function(value) armor=flip(armor,value) end)
    local slotMenu=filterMenu(636,2,163,slotChoices,function(value) slotFilter=flip(slotFilter,value) end)
    setArmorMenu(armorMenu)
    setSlotMenu(slotMenu)
    local resetFilters=button(page,556,220,160,M.btnH,"Reset filters",function()
        armor,slotFilter=nil,nil
        render()
    end)
    resetFilters:Hide()
    -- Every change is a new set, so that a changed choice is a changed value.
    local function tick(set)
        ticked[raid]=set
        clear()
        closeMenus()
        render()
    end
    allBosses=button(page,8,34,118,M.btnH,"All",function()
        local set={}
        for _,boss in ipairs(raid.bosses) do set[boss]=true end
        tick(set)
    end)
    noBosses=button(page,132,34,118,M.btnH,"Clear",function() tick({}) end)
    local nav = list(page,8,64,242,418,12,function(row,w,h)
        row.title=text(row,10,0,w-20,h)
        row:SetScript("OnClick",function(self)
            local boss=self.entry
            -- A search hides the choice, and Alt asks for one boss: both go to that boss alone.
            if altDown() then
                tick({[boss]=true})
                F.showLoot(boss.name,boss.items,nil,raid,boss)
            elseif query~="" then tick({[boss]=true})
            else tick(flip(picks(),boss) or {}) end
        end)
    end,function(row,boss)
        local on=query=="" and picks()[boss] or false
        active(row,on)
        if not on then style(row,"rowAlt") end
        row.title:SetText(color(boss.name,on and gold or muted))
    end)
    F.hub.closers[#F.hub.closers+1]=function()
        if not page:IsVisible() then return end
        local open=picker:IsShown()
        picker:Hide()
        for _,menu in ipairs(menus) do
            open=open or menu:IsShown()
            menu:Hide()
        end
        return open
    end
    picker=panel(page,0,26,258,8+26*#F.raids)
    picker:SetFrameLevel(page:GetFrameLevel()+15)
    style(picker,"popup")
    local function choose(r)
        closeMenus()
        raid=r
        picker:Hide()
        nav:update(r.bosses,true)
        clear()
        render()
    end
    for i,r in ipairs(F.raids) do
        button(picker,4,4+26*(i-1),250,M.btnH,r.name.." ("..r.size..")",function() choose(r) end)
    end
    picker:Hide()
    menus[#menus+1]=picker
    dropdown:SetScript("OnClick",function() toggle(picker) end)
    page:SetScript("OnHide",function() closeMenus() end)
    -- Shift links, Alt shows demand; every part of an item row obeys both.
    local function modified(id)
        if shiftLink(id) then return true end
        if altDown() then demand(id) return true end
    end
    -- One click sets, moves or (on the active priority) removes a wish. A full place
    -- opens the editor's replacement choice; the quest head always asks for a reward.
    local function quick(id,p)
        search:ClearFocus()
        closeMenus()
        if F.questHead[id] then edit(id,p) return end
        local wish=F.me.wishlist[id]
        local slot=wish and wish.slot or F.slot(id)
        if wish and wish.p==p then F.assign(id,slot,nil)
        else
            local ok,conflicts=F.assign(id,slot,p)
            if not ok and conflicts then edit(id,p) return end
        end
        render()
    end
    -- The slot, type and item level sit at the right edge, as wide as they read.
    -- Where that would squeeze the stats, they take two lines and the badge joins the second.
    -- Every stat is shown: what does not fit one line wraps between stats, and where two
    -- lines are not enough the row grows and the slot moves under the name.
    local function statLine() return math.ceil(13*math.max(1,textFactor())) end
    local function measure(line,value)
        line:SetSize(1000,18)
        line:SetText(value)
        return math.ceil(line:GetStringWidth())+2
    end
    local function wrapStats(line,stats,width)
        local lines={}
        for stat in (stats.."  "):gmatch("(.-)  ") do
            local last=lines[#lines]
            if last and measure(line,last.."  "..stat)<=width then lines[#lines]=last.."  "..stat
            else lines[#lines+1]=stat end
        end
        return lines
    end
    local function rowCaption(row,id,plus)
        local wish,info=F.me.wishlist[id],F.englishItems[id]
        local slot = F.slotName(wish and wish.slot or F.slot(id))
        if F.kind(id)=="TWO" then slot="Two-hand" end
        if F.kind(id)=="ONE" and not wish then slot="One-hand" end
        local kind=typeName(id)
        if kind then slot=slot.." · "..kind end
        local level=info and info[2]~="" and "ilvl "..info[2] or ""
        local right=562+((row:GetParent().raidRatio or 1)-1)*row.designWidth
        local function fit(width) return math.max(1,right-width-52) end
        local c={slot=slot,level=level,plus=plus,right=right,height=0}
        c.one=level~="" and slot.."   "..level or slot
        c.width=measure(row.slot,c.one)
        c.stacked=level~="" and fit(c.width)<220
        if c.stacked then
            local below=(plus and plus.."   " or "")..level
            c.width=math.max(measure(row.slot,slot),measure(row.slotBelow,below))
        end
        c.statWidth,c.titleWidth=fit(c.width),(plus and not c.stacked) and fit(48) or fit(c.width)
        -- A search names the sources instead of the stats, on one line as before.
        local stats=query=="" and not F.questHead[id] and info and info[3] or ""
        local others=several and also[id] and T("Also:").." "..table.concat(also[id],",  ")
        -- Measured on a line of the same font that is written again below: the stats keep theirs.
        if others or stats~="" and measure(row.slotBelow,stats)>c.statWidth then
            -- The other bosses of a shared item go on lines of their own, below the stats.
            local function wrap()
                c.lines=stats~="" and wrapStats(row.slotBelow,stats,c.statWidth) or {}
                c.statLines=#c.lines
                for _,line in ipairs(others and wrapStats(row.slotBelow,others,c.statWidth) or {}) do
                    c.lines[#c.lines+1]=line
                end
            end
            wrap()
            if #c.lines>2 then
                c.tall,c.statWidth,c.titleWidth=true,fit(0),fit(0)
                wrap()
                c.height=31+#c.lines*statLine()+3
            end
        end
        return c
    end
    local function placeCaption(row,c)
        local right,width,plus,level=c.right,c.width,c.plus,c.level
        -- A row grown for another item's stats keeps its own content in the middle.
        local rowHeight=row.listHeight or 40
        local down=c.tall and 0 or math.floor((rowHeight-40)/2)
        local function put(line,x,y,w,h)
            line:SetSize(math.max(1,math.floor(w+.5)),h or 18)
            line:SetPoint("TOPLEFT",math.floor(x+.5),-(y+down))
        end
        put(row.gain,right-48,2,48)
        row.slot:SetJustifyH(c.tall and "LEFT" or "RIGHT")
        if c.tall then
            row.gain:SetText("")
            row.slotBelow:SetText("")
            row.slot:SetText((plus and color(plus,"gain").."   " or "")..color(c.one,muted))
            put(row.slot,48,16,c.titleWidth,14)
        elseif c.stacked then
            row.slot:SetText(color(c.slot,muted))
            row.slotBelow:SetText((plus and color(plus,"gain").."   " or "")..color(level,muted))
            row.gain:SetText("")
            put(row.slot,right-width,2,width)
            put(row.slotBelow,right-width,20,width)
        else
            row.gain:SetText(plus and color(plus,"gain") or "")
            row.slot:SetText(plus and "" or color(c.one,muted))
            row.slotBelow:SetText(plus and color(c.one,muted) or "")
            put(row.slot,right-width,11,width)
            put(row.slotBelow,right-width,20,width)
        end
        if c.lines then
            local text={}
            for i,value in ipairs(c.lines) do text[i]=color(value,i>c.statLines and gold or "statText") end
            row.source:SetText(table.concat(text,"\n"))
            put(row.source,48,c.tall and 31 or 14,c.statWidth,#text*statLine())
        else
            put(row.source,48,20,c.statWidth)
        end
        -- Beside a badge the title only has to clear the badge.
        put(row.title,48,c.lines and 1 or 2,c.titleWidth,c.lines and 14 or 18)
        -- The icon and the priority buttons stay in the middle of a grown row.
        row.pic:SetPoint("TOPLEFT",7,-math.floor((rowHeight-30)/2))
        local bar=row.levels[1]:GetParent()
        bar:SetPoint("TOPLEFT",math.floor(right+8.5),-math.floor((rowHeight-36)/2))
    end
    local items = list(page,282,60,690,422,9,function(row,w,h)
        -- At narrow widths the right-hand controls keep their size and follow the
        -- row's right edge ("shift"), and the texts before them shrink ("stretch").
        local function shift(frame) frame.raidShift=w return frame end
        local function stretch(frame) frame.raidStretch=w return frame end
        row.pic = place(row:CreateTexture(nil,"ARTWORK"),7,(h-M.iconMd)/2,M.iconMd,M.iconMd)
        row.pic:SetTexCoord(.07,.93,.07,.93)
        F.ThemeManager.mask(row,row.pic)
        pin(row.pic)
        row.designWidth=w
        row.title = stretch(pin(text(row,48,2,462,18)))
        font(row.title,12,true)
        row.source = stretch(pin(text(row,48,20,406,18,"","GameFontHighlightSmall")))
        row.source:SetWordWrap(true) -- long stats take more lines, broken in caption
        row.gain = shift(text(row,514,2,48,18,"","GameFontHighlightSmall","RIGHT"))
        -- The slot is centred on its own and moves down to make room for a badge.
        -- placeCaption sizes these two, the title and the stats on every draw.
        row.slot = shift(text(row,458,11,104,18,"","GameFontHighlightSmall","RIGHT"))
        row.slotBelow = shift(text(row,458,20,104,18,"","GameFontHighlightSmall","RIGHT"))
        -- With several bosses ticked a row may name the boss of the rows below it.
        row.boss = stretch(pin(text(row,4,0,674,18,"","GameFontNormal")))
        font(row.boss,13,true)
        local bar=shift(panel(row,570,(h-36)/2,112,36))
        row.levels={}
        for p=1,3 do
            row.levels[p]=button(bar,(p-1)*38,0,36,36,"",function()
                if not modified(row.id) then quick(row.id,p) end
            end)
        end
        -- The icon and the [name] itself, not the empty space after it.
        tipTarget(row,function(self)
            return self.pic:IsMouseOver()
                or self.title:IsMouseOver(0,0,0,math.min(0,self.title:GetStringWidth()-self.title:GetWidth()))
        end)
        row:SetScript("OnClick",function(self)
            search:ClearFocus()
            closeMenus()
            if not modified(self.id) then edit(self.id) end
        end)
    end,function(row,id)
        local head=type(id)=="table" and id
        row.boss:SetShown(head and true or false)
        for _,part in ipairs({row.pic,row.title,row.source,row.gain,row.slot,row.slotBelow,row.levels[1]:GetParent()}) do
            part:SetShown(not head)
        end
        row:EnableMouse(not head)
        if head then
            row.id,row.wishes=nil,nil
            row.boss:SetText(head.boss.name.."   "..color(head.count.." "..T(head.count==1 and "drop" or "drops"),muted))
            row.boss:SetPoint("TOPLEFT",4,-((row.listHeight or 40)-22))
            style(row,"chromeless")
            return
        end
        local link, texture = item(id)
        local wish, info = F.me.wishlist[id], F.englishItems[id]
        row.id=id
        row.pic:SetTexture(texture)
        row.title:SetText(link)
        local stats=info and info[3] or ""
        row.source:SetText(query~="" and color(table.concat(sources[id].labels,"; "),muted) or color(stats~="" and stats or "#"..id,"statText"))
        row.wishes=nil
        local reward=F.questHead[id] and F.partner(F.me.wishlist,id)
        if reward then
            local state=F.pairState(F,F.name,id,reward)
            row.source:SetText(color(F.flb.name(reward)..(state and "   /   "..T(pairText[state]) or ""),gold))
        end
        for p,b in ipairs(row.levels) do
            local on=wish~=nil and wish.p==p
            active(b,on)
            if on then style(b,"prio"..p) end
            b.label:SetText(on and priority(p) or color("P"..p,muted))
        end
        local plus=F.flb.badges() and F.flb.upgrade(id)
        placeCaption(row,rowCaption(row,id,plus and ("+%.1f"):format(plus)))
        style(row,wish and "wishP"..wish.p or "item")
    end,nil,42)
    -- One height for the whole list: that of its longest stats at this width.
    -- Scrolling asks again on every notch, and a whole raid is long: the answer is kept
    -- until the next render, width or text size.
    local stepFor,stepRatio,stepFactor,stepHeight
    items.rowStep=function(row,entries)
        local ratio,factor=items.raidRatio or 1,textFactor()
        if stepFor==entries and stepRatio==ratio and stepFactor==factor then return stepHeight end
        local height=0
        if query=="" then
            local badges=F.flb.badges()
            for _,id in ipairs(entries) do
                if type(id)=="number" then
                    -- Rating an item is slow, so only a row that a badge could make taller is rated.
                    local own=rowCaption(row,id,badges and "+99.9" or nil).height
                    if own>height and badges then
                        local plus=F.flb.upgrade(id)
                        own=rowCaption(row,id,plus and ("+%.1f"):format(plus)).height
                    end
                    height=math.max(height,own)
                end
            end
        end
        stepFor,stepRatio,stepFactor,stepHeight=entries,ratio,factor,height+2
        return stepHeight
    end
    -- The heading names the boss of the top row, so the boss stays known while scrolling.
    local headingText=""
    items.painted=function(first)
        local boss=several and first and (type(first)=="table" and first.boss or owner[first])
        heading:SetText(boss and boss.name or headingText)
    end
    -- The page line counts drops, not the rows with a boss name between them.
    local headings={}
    items.span=function(first,last,total)
        if not several then return first,last,total end
        local before,within=0,0
        for _,at in ipairs(headings) do
            if at<first then before=before+1 elseif at<=last then within=within+1 end
        end
        return first-before,last-before-within,total-#headings
    end
    -- The drops with a row naming the boss before each of the next bosses; the first
    -- one stands in the heading above the list.
    local function grouped(ids)
        local entries,last,group={},nil,nil
        headings={}
        for _,id in ipairs(ids) do
            local boss=owner[id]
            if boss~=last then
                group={boss=boss,count=0}
                if last then
                    entries[#entries+1]=group
                    headings[#headings+1]=#entries
                end
                last=boss
            end
            group.count=group.count+1
            entries[#entries+1]=id
        end
        return entries
    end
    page.render = function()
        dropdown.label:SetText(raid.name.." ("..raid.size..")")
        local searching = query ~= ""
        local pending
        local bosses,set=chosen(),picks()
        local none=not searching and #bosses==0
        several=not searching and #bosses>1
        loot,owner,also=mergeLoot(bosses)
        results,pending=searchItems(searching and order or loot,query)
        local unfiltered=#results
        local waiting
        results,waiting=filterItems(results,armor,slotFilter)
        pending=pending or waiting
        caption(armorButton,armorChoices,armor)
        caption(slotButton,slotChoices,slotFilter)
        active(armorButton,armor~=nil)
        active(slotButton,slotFilter~=nil)
        paintMenu(armorMenu,armorChoices,armor)
        paintMenu(slotMenu,slotChoices,slotFilter)
        headingText=searching and T("All raids") or #bosses==1 and bosses[1].name or raid.name
        active(allBosses,not searching and #bosses==#raid.bosses)
        noBosses:SetEnabled(#bosses>0)
        local unit = searching and (#results == 1 and " "..T("match") or " "..T("matches")) or (#results == 1 and " "..T("drop") or " "..T("drops"))
        count:SetText(none and "" or color(#results..unit..(pending and "  /  "..T("Loading...") or ""),muted))
        view.label:SetText(searching and T("View results demand") or T(several and "View bosses demand" or "View boss demand"))
        -- Boss demand covers everything the ticked bosses drop; search demand only the listed results.
        view:SetEnabled(not none and (not searching or #results > 0))
        local filtered=not none and (armor~=nil or slotFilter~=nil) and #results==0 and (unfiltered>0 or not searching)
        local message=""
        if none then message=T("Pick one or more bosses on the left to see their loot.")
        elseif #results==0 then
            message=pending and T(filtered and "Loading item data..." or "Loading item names...")
                or T(filtered and "No items match these filters." or "No matching loot in any raid.")
        end
        empty:SetText(message~="" and color(message,muted) or "")
        resetFilters:SetShown(filtered)
        nav:update(raid.bosses)
        local key = searching and query or set
        items:update(several and grouped(results) or results,previous ~= key or previousArmor ~= armor or previousSlot ~= slotFilter)
        previous,previousArmor,previousSlot = key,armor,slotFilter
    end
    page.save=function()
        return {raid=raid,picks=picks(),text=search:GetText(),armor=armor,slots=slotFilter,
            nav=nav:scrolled(),items=items:scrolled()}
    end
    page.load=function(p)
        raid,ticked[p.raid],armor,slotFilter=p.raid,p.picks,p.armor,p.slots
        query=itemQuery(p.text)
        if search:GetText()~=p.text then search:SetText(p.text) end
    end
    page.scrolled=function(p) nav:scrolled(p.nav) items:scrolled(p.items) end
end


local function csvField(value)
    if value:find('[,"\r\n]') then return '"'..value:gsub('"','""')..'"' end
    return value
end

function F.wishlistCSV(name,wishlist)
    -- Iterate actual wishes once; two-handers also appear in the off-hand column.
    local ids={}
    for id in pairs(wishlist) do ids[#ids+1]=id end
    table.sort(ids,function(a,b)
        local x,y=wishlist[a],wishlist[b]
        if x.p~=y.p then return x.p<y.p end
        if x.slot~=y.slot then return x.slot<y.slot end
        return a<b
    end)
    local rows={"Character,Priority,Slot,ItemID,ItemName,Raid,Boss"}
    for _,id in ipairs(ids) do
        local w=wishlist[id]
        local entry=F.englishItems[id]
        local title=entry and entry[1] or english(id,C_Item.GetItemInfo(id)) or "Item #"..id
        local source=sources[id]
        local raids=source and table.concat(source.raids,"; ") or ""
        local bosses=source and table.concat(source.bosses,"; ") or ""
        if F.questReward[id] then raids,bosses="Onyxia's Lair","Head of Onyxia quest" end
        rows[#rows+1]=table.concat({csvField(name),"P"..w.p,csvField(F.labels[w.slot] or w.slot),
            id,csvField(title),csvField(raids),csvField(bosses)},",")
    end
    return table.concat(rows,"\n"),#ids
end

local function exportWishlist()
    local record=(test or F).db[viewed]
    if not record then return end
    local csv,count=F.wishlistCSV(viewed,record.wishlist)
    local H=F.hub
    local s=H.modal(740,450,T("Export Wish List").."   •   "..viewed)
    s:label(18,43,700,24,"CSV    /    "..F.wishCount(count),muted)
    s:box(18,74,704,306,"input")
    local list=s:scroll("wishlistCSV",29,84,685,286)
    local box=list.editor
    if not box then
        box=CreateFrame("EditBox",nil,list.frame)
        list.editor=box
        box:SetPoint("TOPLEFT",0,0)
        box:SetWidth(list.w)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetMaxLetters(0)
        font(box,13)
        tint(box,"e2e8f0")
        box:SetScript("OnEscapePressed",H.close)
        box:SetScript("OnHide",function(self) self:ClearFocus() end)
        box:SetScript("OnSizeChanged",function(_,_,height) list:finish(height+6) end)
        box:SetScript("OnTextChanged",function(self,user)
            if user then self:SetText(self.csv) self:HighlightText() end
        end)
    end
    local function selectAll()
        box:SetFocus()
        box:SetCursorPosition(0)
        box:HighlightText()
        list:scrollTo(0)
    end
    box.csv=csv
    box:SetText(csv)
    list:finish(box:GetHeight()+6,0)
    s:label(18,394,384,36,T("Press Ctrl+C to copy"),muted)
    s:button(418,394,148,36,T("Select all"),selectAll,"soft")
    s:button(574,394,148,36,T("Done"),H.close,"primary")
    selectAll()
end

-- The paper doll of My Character. Gear Check draws it narrower for another player:
-- "options" then gives name(), draw(model,name), center and compact.
local function buildCharacter(page,options)
    local shown,own
    local columns={
        {"HEAD","NECK","SHOULDER","BACK","CHEST","WRIST"},
        {"HANDS","WAIST","LEGS","FEET","FINGER","TRINKET"},
    }
    local weapons={"WEAPON_MAIN","WEAPON_OFF","RANGED","OTHER"}
    local cards,headers={},{}
    -- The largest size at which the whole line shows, down to the smallest readable one.
    local function fitText(line,width,size,bold,least)
        for px=size,least or 8,-1 do
            font(line,px,bold)
            local wide=line.GetUnboundedStringWidth or line.GetStringWidth
            if wide(line)<=width then return true end
        end
    end
    local geometry=placements
    placements=nil
    local center=panel(page,0,0,1,1)
    style(center,"panel")
    local title=text(center,0,0,1,1,"","GameFontNormal","CENTER")
    local stats=text(center,0,0,1,1,"","GameFontHighlightSmall","CENTER")
    stats:SetWordWrap(true)
    local model=CreateFrame("PlayerModel",nil,center)
    local chip=panel(center,0,0,1,1)
    style(chip,"card")
    local score=text(chip,0,0,1,1,"","GameFontNormal","CENTER")
    local totals=text(center,0,0,1,1,"",nil,"CENTER")
    local back=button(center,0,0,1,M.btnH,"My character",function()
        if test then selectTab(3) else F.showCharacter(F.name) end
    end)
    local function change(b,mouse)
        if not b.id then return end
        if mouse=="RightButton" and own then edit(b.id)
        elseif altDown() then F.showLoot("Selected item",{b.id},b.id) end
    end
    local function createCard(slot,weapon)
        local card=panel(page,0,0,1,1)
        cards[slot]=card
        style(card,"card")
        card.name=text(card,0,0,1,1,F.slotKey(slot),weapon and "GameFontNormal" or "GameFontHighlightSmall")
        card.gear,card.wishes,card.empty,card.count,card.headers={},{},{},{},{}
        -- Worn raid loot answers Alt like a wish does; nobody demands anything else.
        for i=1,#F.slots[slot] do card.gear[i]=linkIcon(card,0,0,M.iconMd,function(self)
            if self.id and (F.index[self.id] or F.questReward[self.id]) then change(self) end
        end) end
        for p=1,3 do
            card.empty[p]=text(card,0,0,1,1,color("-",muted),nil,"CENTER")
            if weapon then card.headers[p]=text(card,0,0,1,1,priority(p),nil,"CENTER") end
            card.wishes[p]={}
            card.count[p]=0
            for i=1,F.capacity(slot,p) do
                local b=linkIcon(card,0,0,M.iconMd,change)
                -- Ticks an item the character has had at least once.
                b.check=b:CreateTexture(nil,"OVERLAY")
                b.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
                b.check:SetPoint("BOTTOMRIGHT",2,-2)
                b.check:Hide()
                card.wishes[p][i]=b
            end
        end
    end
    for col,slots in ipairs(columns) do
        local labels={"SLOT","WORN",priority(1),priority(2),priority(3)}
        headers[col]={}
        for i,label in ipairs(labels) do
            headers[col][i]=text(page,0,0,1,1,label,i<=2 and "GameFontHighlightSmall" or nil,i==1 and "LEFT" or "CENTER")
            if i<=2 then tint(headers[col][i],muted) end
        end
        for _,slot in ipairs(slots) do createCard(slot,false) end
    end
    for _,slot in ipairs(weapons) do createCard(slot,true) end
    placements=geometry

    local function position(frame,x,y,w,h)
        frame:ClearAllPoints()
        place(frame,x,y,w,h)
    end
    local function positionIcons(icons,count,x,y,w,h)
        local gap=2
        local size=math.max(1,math.min(M.iconMd,h-4,math.floor((w-4-(count-1)*gap)/math.max(1,count))))
        local start=x+(w-count*size-(count-1)*gap)/2
        for i,b in ipairs(icons) do
            if i<=count then
                position(b,start+(i-1)*(size+gap),y+(h-size)/2,size,size)
                b.tex:SetSize(size-2,size-2)
                b.label:SetSize(math.max(1,size-4),size)
                if b.check then b.check:SetSize(math.max(10,size*.65),math.max(10,size*.65)) end
            end
        end
    end
    local function positionWishes(card)
        for p=1,3 do
            local x=card.wishX+(p-1)*card.wishW
            positionIcons(card.wishes[p],card.count[p],x,card.iconY,card.wishW,card.iconH)
            position(card.empty[p],x,card.iconY,card.wishW,card.iconH)
        end
    end
    function page.resize(w,h)
        local top,gap,weaponH=27,9,76
        local height=math.min(raidPageHeight,h-1)
        local step=math.min(62,math.floor((height-top-gap-weaponH)/6))
        local armorHeight=top+6*step
        local centerW=math.floor(w*(options and options.center or 202/984))
        local sideW=math.floor((w-centerW-2*gap)/2)
        -- A narrow half gives the slot name and two rings what they need first.
        local nameW=math.max(math.min(62,math.floor(sideW*.28)),math.floor(sideW*.22))
        local gearW=math.max(math.min(48,math.floor(sideW*.22)),math.floor(sideW*.19))
        local wishW=(sideW-nameW-gearW)/3
        for col,slots in ipairs(columns) do
            local x=col==1 and 0 or w-sideW
            local head=headers[col]
            position(head[1],x+7,0,nameW-7,top)
            -- Wider than its column: the caption is centred over the icons and P1 beside
            -- it is only two letters.
            position(head[2],x+nameW-8,0,gearW+16,top)
            fitText(head[2],gearW+16,M.fontSm)
            for p=1,3 do position(head[p+2],x+nameW+gearW+(p-1)*wishW,0,wishW,top) end
            for i,slot in ipairs(slots) do
                local card=cards[slot]
                position(card,x,top+(i-1)*step,sideW,step-3)
                position(card.name,7,0,nameW-7,step-3)
                fitText(card.name,nameW-7,M.fontSm)
                positionIcons(card.gear,#card.gear,nameW,0,gearW,step-3)
                card.wishX,card.wishW,card.iconY,card.iconH=nameW+gearW,wishW,0,step-3
                positionWishes(card)
            end
        end
        position(center,sideW+gap,0,centerW,armorHeight-3)
        position(title,3,7,centerW-6,23)
        position(stats,3,31,centerW-6,26)
        -- From the bottom up: the button when there is one, P1-P3, GearScore; the
        -- model takes what is left.
        page.stack=function()
            local bottom=armorHeight-(back:IsShown() and 36 or 7)-22
            position(totals,3,bottom,centerW-6,22)
            if chip:IsShown() then
                bottom=bottom-30
                position(chip,8,bottom,centerW-16,26)
                position(score,4,0,centerW-24,26)
            end
            position(model,0,58,centerW,bottom-62)
        end
        page.stack()
        page.fitTotals=function()
            fitText(totals,centerW-8,M.fontMd)
            -- A very narrow doll says GS: the number itself is never cut.
            if score.points then
                score:SetText(color("GearScore ","textSecondary")..score.points)
                if not fitText(score,centerW-28,M.fontLg,true,M.fontSm) then
                    score:SetText(color("GS ","textSecondary")..score.points)
                    fitText(score,centerW-28,M.fontLg,true)
                end
            end
            fitText(title,centerW-8,M.fontMd,true)
        end
        page.fitTotals()
        position(back,5,armorHeight-33,centerW-10,M.btnH)
        back.label:SetSize(centerW-18,M.btnH)

        local weaponStep=(w+gap)/4
        for i,slot in ipairs(weapons) do
            local card=cards[slot]
            local width=weaponStep-gap
            local compact=width<(options and options.compact or 175)
            local gear=math.floor(width*.31)
            local headerY=compact and 21 or 4
            local iconY=headerY+18
            position(card,(i-1)*weaponStep,armorHeight+gap-3,width,weaponH)
            position(card.name,6,2,compact and width-12 or gear-6,20)
            card.wishX,card.wishW,card.iconY,card.iconH=gear,(width-gear)/3,iconY,weaponH-iconY
            for p=1,3 do position(card.headers[p],gear+(p-1)*card.wishW,headerY,card.wishW,18) end
            positionIcons(card.gear,#card.gear,0,iconY,gear,card.iconH)
            positionWishes(card)
        end
    end

    local inventorySlots={"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands",
        "Finger0","Finger1","Trinket0","Trinket1","Back","MainHand","SecondaryHand","Ranged","Tabard"}
    local currentUnit
    page.render=function()
        -- Gear Check always shows live data, even while a test view is open.
        local state=not options and test or F
        if options then shown=options.name() else shown=viewed end
        own=state==F and shown==F.name
        local record=state.db[shown] or F.me
        local count,sums=0,{0,0,0}
        for _,wish in pairs(record.wishlist) do count=count+1 sums[wish.p]=sums[wish.p]+1 end
        totals:SetText(priority(1).." "..sums[1].."   "..priority(2).." "..sums[2].."   "..priority(3).." "..sums[3])
        title:SetText(shown)
        -- The date has a line of its own, so it never breaks in the middle.
        stats:SetText(F.wishCount(count).."\n"..stamp(record.updatedAt))
        back:SetShown(not options and (test~=nil or viewed~=F.name))
        back.label:SetText(test and T("Back to loot") or T("My character"))
        local member=state.roster[shown]
        if options then
            options.draw(model,shown)
        else
            local unit=member and member.unit
            model:SetShown(unit~=nil)
            if unit and unit~=currentUnit then model:SetUnit(unit) end
            currentUnit=unit
        end
        local className=member and member.class or record.class
        local points,loading=F.score.of(record,className)
        chip:SetShown(points~=nil or loading)
        score.points=points and color(points,F.score.color(points)) or color("...","textMuted")
        if page.stack then page.stack() page.fitTotals() end
        local class=F.tierClasses[className]
        for slot,card in pairs(cards) do
            -- What is worn here; a set piece also fulfils a wish for its token.
            local worn,best={},nil
            for _,index in ipairs(F.slots[slot]) do
                local id=record.equip[index]
                if id then
                    worn[id]=true
                    local piece=class and class.lookup[id]
                    if piece then worn[F.tierTokens[class.family][piece.slot]]=true end
                end
            end
            for i,b in ipairs(card.gear) do
                local index=F.slots[slot][i]
                setIcon(b,record.equip[index])
                b.wishes=record.wishlist
                if own and GetInventoryItemTexture then
                    local tex=GetInventoryItemTexture("player",index)
                    if not tex and GetInventorySlotInfo then tex=select(2,GetInventorySlotInfo(inventorySlots[index].."Slot")) end
                    if tex then b.tex:SetTexture(tex) b.tex:Show() b.label:SetText("") end
                end
            end
            for p=1,3 do
                local ids=F.occupants(record.wishlist,slot,p)
                for _,id in ipairs(ids) do
                    if worn[id] then best=best or p end
                end
                card.count[p]=#ids
                card.empty[p]:SetShown(#ids==0)
                for i,b in ipairs(card.wishes[p]) do
                    setIcon(b,ids[i])
                    b.wishes=record.wishlist
                    local piece=ids[i] and F.tierPiece(ids[i],className,record,own)
                    if piece then
                        b.pictured=piece
                        b.tex:SetTexture(select(2,item(piece)))
                    end
                    b.check:SetShown(ids[i]~=nil and F.owned.has(state,shown,ids[i]))
                    b:SetShown(ids[i]~=nil)
                end
            end
            positionWishes(card)
            style(card,best and "wishP"..best or "card")
        end
    end
    page:SetScript("OnShow",function() currentUnit=nil end)
end
F.ui.paperDoll=buildCharacter

local function buildLoot(page)
    local previous,previousSource,previousQuery,previousScope,previousMine
    local raidItems={}
    local allRaids,allBosses={name="All raids"},{name="All bosses"}
    local raidOptions={allRaids}
    for _,r in ipairs(F.raids) do
        raidOptions[#raidOptions+1]=r
        local items,seen={},{}
        for _,b in ipairs(r.bosses) do
            for _,id in ipairs(b.items) do
                if not seen[id] then items[#items+1]=id seen[id]=true end
            end
        end
        raidItems[r]=items
    end
    local raidPicker,bossPicker
    local function browse(r,b)
        demandRaid,demandBoss=r,b
        lootTitle,drops,focus,asked=nil,nil,nil,nil
        raidPicker:Hide()
        bossPicker:Hide()
        render()
    end
    local raidButton=button(page,0,0,272,M.inputH,"",function()
        bossPicker:Hide()
        raidPicker:SetShown(not raidPicker:IsShown())
    end)
    local bossButton=button(page,280,0,270,M.inputH,"",function()
        if not demandRaid then return end
        raidPicker:Hide()
        bossPicker:SetShown(not bossPicker:IsShown())
    end)
    for _,control in ipairs({raidButton,bossButton}) do
        F.hub.symbol(control,11,247,4,16,gold)
        control.label:ClearAllPoints()
        place(control.label,8,0,231,M.inputH)
        control.label:SetJustifyH("LEFT")
    end
    local function picker(x,choose)
        local menu=list(page,x,25,270,232,7,function(row)
            row:SetScript("OnClick",function(self) choose(self.entry) end)
        end,function(row,entry)
            row.label:SetText(T(entry.name)..(entry.size and " ("..entry.size..")" or ""))
        end,true)
        style(menu,"popup")
        menu:SetFrameLevel(page:GetFrameLevel()+15)
        menu:Hide()
        return menu
    end
    raidPicker=picker(0,function(entry) browse(entry~=allRaids and entry or nil,nil) end)
    bossPicker=picker(280,function(entry) browse(demandRaid,entry~=allBosses and entry or nil) end)
    raidPicker:update(raidOptions)
    F.hub.closers[#F.hub.closers+1]=function()
        if not page:IsVisible() then return end
        local open=raidPicker:IsShown() or bossPicker:IsShown()
        raidPicker:Hide()
        bossPicker:Hide()
        return open
    end
    local previousRaid
    local searchField=panel(page,558,0,226,M.inputH)
    style(searchField,"input")
    F.hub.symbol(searchField,9,8,4,16,muted)
    local search=pin(place(CreateFrame("EditBox",nil,searchField),28,0,160,M.inputH))
    search:SetAutoFocus(false)
    search:SetMaxLetters(100)
    font(search,M.fontMd)
    local placeholder=pin(text(searchField,28,0,160,M.inputH,"Search item name or ID","GameFontHighlightSmall"))
    local function clearSearch()
        search:SetText("")
        search:ClearFocus()
    end
    local reset=button(searchField,193,0,28,M.inputH,"X",clearSearch,true)
    style(reset,"chromeless")
    search:SetScript("OnEscapePressed",clearSearch)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",function(self)
        if self:GetText()==demandText then return end
        demandText=self:GetText()
        lootTitle,drops,asked=nil,nil,nil
        raidPicker:Hide()
        bossPicker:Hide()
        render()
    end)
    page:SetScript("OnHide",function()
        search:ClearFocus()
        raidPicker:Hide()
        bossPicker:Hide()
    end)
    local mineButton=button(page,792,0,192,M.inputH,"Only my wishes",function()
        RaidManagerForeverDB.demandMine=not RaidManagerForeverDB.demandMine or nil
        asked=nil
        raidPicker:Hide()
        bossPicker:Hide()
        render()
    end)
    mineButton.label:ClearAllPoints()
    place(mineButton.label,28,0,160,M.inputH)
    mineButton.label:SetJustifyH("LEFT")
    mineButton.box=pin(place(CreateFrame("Frame",nil,mineButton),7,math.floor((M.inputH-16)/2),16,16))
    mineButton.box:EnableMouse(false)
    F.hub.symbol(mineButton.box,15,1,1,14,"checkMark")
    local title = text(page,0,26,290,M.btnH,"","GameFontNormalLarge")
    local target = text(page,304,26,312,M.btnH)
    local targetLink=button(page,304,26,312,M.btnH,"",function() shiftLink(focus) end)
    style(targetLink,"chromeless")
    local scope = button(page,624,26,188,M.btnH,"",function() all = not all render() end)
    local inspect = button(page,820,26,164,M.btnH,"Inspect nearby",function()
        if test then
            test.empty = not test.empty
            render()
            return
        end
        if F.Loot.canConfigure() then F.queueInspect() else F.say("Only the group leader can refresh nearby gear.") end
    end)
    local menu = list(page,0,54,292,434,11,function(row,w,h)
        row.pic = pin(place(row:CreateTexture(nil,"ARTWORK"),4,3,29,29))
        F.ThemeManager.mask(row,row.pic)
        row.title = pin(text(row,40,1,w-46,18,"","GameFontHighlightSmall"))
        row.source = pin(text(row,40,18,w-46,h-18,"","GameFontHighlightSmall"))
        row.check = pin(place(row:CreateTexture(nil,"OVERLAY"),22,20,14,14))
        row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        tipTarget(row)
        row:SetScript("OnClick",function(self)
            if not shiftLink(self.id) then focus = self.id render() end
        end)
    end,function(row,id)
        local label, texture = item(id)
        row.id = id
        row.pic:SetTexture(texture)
        row.title:SetText(label)
        local source=sources[id]
        local label=source and table.concat(source.labels,"; ") or ""
        if source and demandRaid then
            for i,name in ipairs(source.raids) do
                if name==demandRaid.name then label=source.bosses[i] break end
            end
        end
        row.source:SetText(color(label,muted))
        row.check:SetShown(previousMine and F.owned.has(F,F.name,id))
        active(row,id == focus)
    end)
    local function header(x,w,label)
        return text(page,x,53,w,24,color(label,muted),"GameFontHighlightSmall")
    end
    header(316,190,"PLAYER")
    header(514,70,"PRIORITY")
    local equippedHeader=header(600,130,"EQUIPPED")
    header(746,214,"LAST SYNC   /   STATUS")
    local empty = text(page,305,172,677,42,"","GameFontHighlight","CENTER")
    empty:SetWordWrap(true)
    local candidates = list(page,304,79,680,409,9,function(row,w,h)
        row.name = text(row,12,0,190,h)
        row.p = text(row,220,0,68,h)
        row.gear = {linkIcon(row,296,7,M.iconSm),linkIcon(row,334,7,M.iconSm)}
        row.stamp = text(row,442,0,231,h,"","GameFontHighlightSmall")
        row.reward = linkIcon(row,296,7,M.iconSm)
        -- Ticks the wished item among what the player wears.
        for _,b in ipairs({row.gear[1],row.gear[2],row.reward}) do
            b.check=b:CreateTexture(nil,"OVERLAY")
            b.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
            b.check:SetPoint("BOTTOMRIGHT",2,-2)
            b.check:SetSize(math.floor(M.iconSm*.65),math.floor(M.iconSm*.65))
        end
        row.rewardName = pin(text(row,322,0,116,h,"","GameFontHighlightSmall"),296)
        row:SetScript("OnClick",function(self) F.showCharacter(self.entry.name) end)
    end,function(row,entry)
        row.name:SetText(entry.name)
        tint(row.name,F.hub.classHex(entry.name,entry.class))
        row.p:SetText(priority(entry.p))
        local slots = F.slots[entry.slot]
        if F.kind(focus) == "TWO" then slots = {16,17} end
        for j,b in ipairs(row.gear) do
            b:SetShown(slots[j] ~= nil)
            local worn=slots[j] and entry.equip[slots[j]]
            if slots[j] then setIcon(b,worn) b.wishes={} end
            b.check:SetShown(worn~=nil and F.owned.wears({worn},focus))
        end
        local reward=entry.reward
        row.reward:SetShown(reward~=nil)
        if reward then
            setIcon(row.reward,reward)
            row.reward.wishes=pairList(focus,reward)
        end
        row.reward.check:SetShown(reward~=nil and F.owned.wears(entry.equip,reward))
        row.rewardName:SetText(reward and F.flb.name(reward)
            or F.questHead[focus] and color(T("Reward not chosen"),muted) or "")
        local seen = stamp(entry.updatedAt)
        if entry.live then seen = seen..color("   "..T("Live"),"live") end
        if entry.pair then seen = seen..color("   "..T(pairText[entry.pair]),gold)
        elseif entry.acquired then seen = seen..color("   "..T("Acquired"),gold) end
        row.stamp:SetText(seen)
    end)
    page.render = function()
        raidButton:SetShown(not test)
        bossButton:SetShown(not test)
        searchField:SetShown(not test)
        raidButton.label:SetText(demandRaid and (demandRaid.name.." ("..demandRaid.size..")") or T("All raids"))
        bossButton.label:SetText(demandBoss and demandBoss.name or T("All bosses"))
        bossButton:SetEnabled(demandRaid~=nil)
        if previousRaid~=demandRaid then
            local options={allBosses}
            for _,boss in ipairs(demandRaid and demandRaid.bosses or {}) do options[#options+1]=boss end
            bossPicker:update(options,true)
            previousRaid=demandRaid
        end
        if search:GetText()~=demandText then search:SetText(demandText) end
        placeholder:SetShown(demandText=="")
        reset:SetShown(demandText~="")
        local query=itemQuery(demandText)
        local source=drops or demandBoss and demandBoss.items or demandRaid and raidItems[demandRaid] or order
        local items,pending=searchItems(source,query)
        local mine=not test and RaidManagerForeverDB.demandMine or false
        local found=#items
        if mine then
            local wished={}
            for _,id in ipairs(items) do
                if F.me.wishlist[id] or id==asked then wished[#wished+1]=id end
            end
            items=wished
        end
        mineButton:SetShown(not test)
        active(mineButton,mine)
        style(mineButton.box,mine and "checked" or "check")
        mineButton.box.glyph:SetShown(mine)
        local index
        for i,id in ipairs(items) do if id==focus then index=i break end end
        if not index then focus=items[1] index=focus and 1 end
        local changed=previousSource~=source or previousQuery~=query or previousMine~=mine
        previousMine=mine
        local caption=lootTitle and T(lootTitle) or demandBoss and demandBoss.name
            or demandRaid and demandRaid.name or T("All raids")
        title:SetText(caption)
        F.caption(equippedHeader,color(focus and F.questHead[focus] and "REWARD" or "EQUIPPED",muted))
        scope.label:SetText(all and T("All cached players") or T(IsInRaid() and "Current raid" or "Current group"))
        inspect.label:SetText(test and (test.empty and T("Show wishes") or T("Empty list")) or T("Inspect nearby"))
        local rows = focus and not (test and test.empty) and F.candidates(focus,all,test) or {}
        target:SetText(focus and (color(#rows.."  /  ",gold)..item(focus)) or "")
        menu:update(items,changed,(changed or previous~=focus) and index or nil)
        candidates:update(rows,focus~=previous or changed or all~=previousScope)
        if not focus then
            empty:SetText(T(pending and "Loading item names..."
                or mine and found>0 and "Nothing on your wishlist here." or "No items match this search."))
        elseif #rows==0 then
            empty:SetText(T(all and "No cached player has selected this item." or "No one in your raid or party has this item on their wishlist."))
        else
            empty:SetText("")
        end
        previous,previousSource,previousQuery,previousScope=focus,source,query,all
    end
    page.save=function()
        return {title=lootTitle,drops=drops,focus=focus,asked=asked,raid=demandRaid,boss=demandBoss,text=demandText,
            all=all,scope=scopeRaid,menu=menu:scrolled(),players=candidates:scrolled()}
    end
    page.load=function(p)
        lootTitle,drops,focus,asked=p.title,p.drops,p.focus,p.asked
        demandRaid,demandBoss,demandText=p.raid,p.boss,p.text
        syncScope()
        -- Entering or leaving a raid picks the players anew.
        if p.scope==scopeRaid then all=p.all end
    end
    page.scrolled=function(p) menu:scrolled(p.menu) candidates:scrolled(p.players) end
end

local sourceColors = {Worn="sourceWorn", Bag="sourceBag", Token="sourceToken", Bank="sourceBank", Loot="sourceLoot"}
local function tierLabel(cell,known)
    if cell.source then return color(T(cell.source),sourceColors[cell.source]) end
    if not known then return color("?",muted) end
    if cell.p then return priority(cell.p) end
    return color("-",muted)
end

local function buildSets(page)
    local family, filterSlot, most, reset = nil, nil, false, true
    local shownCached
    local function update()
        reset = true
        render()
    end
    local mine = panel(page,0,0,984,68)
    style(mine,"panel")
    local summary = text(mine,12,7,182,23,"","GameFontNormalLarge")
    local group = text(mine,12,33,182,22,"","GameFontHighlightSmall")
    local bank, headers, families = {}, {}, {}
    for i,slot in ipairs(F.tierSlots) do
        local key, index = slot, i
        local x = 196+(i-1)*131
        local b = button(mine,x,34,124,26,"",function() if not test then F.toggleBank(key) end end)
        b.item=pin(linkIcon(mine,x,6,M.iconSm),x)
        b.box=pin(place(CreateFrame("Frame",nil,b),7,5,16,16))
        b.box:EnableMouse(false)
        F.hub.symbol(b.box,15,1,1,14,"checkMark")
        b.state = pin(text(mine,x+23,3,101,29,"","GameFontHighlightSmall","CENTER"),x)
        bank[i] = b
        headers[i] = button(page,358+(i-1)*84,119,81,27,F.labels[slot],function()
            if filterSlot == index then filterSlot = nil else filterSlot = index end
            update()
        end)
    end

    for i,label in ipairs({"All tokens","Harbinger","Sentinel","Warden"}) do
        local pool
        if i > 1 then pool = label end
        families[i] = button(page,(i-1)*108,78,103,29,label,function()
            family = pool
            update()
        end)
    end
    local missing = button(page,440,78,192,29,"",function() filterSlot = nil update() end)
    local sort = button(page,640,78,164,29,"",function() most = not most update() end)
    local scope = button(page,812,78,172,29,"",function() cached = not cached update() end)
    local players = text(page,10,119,164,27,"","GameFontNormal")
    text(page,192,119,93,27,color("TOKEN",muted),"GameFontHighlightSmall")
    text(page,285,119,68,27,color("OWNED",muted),"GameFontHighlightSmall","CENTER")
    text(page,867,119,110,27,color("LAST SYNC",muted),"GameFontHighlightSmall","CENTER")
    local empty = text(page,0,254,984,40,"","GameFontHighlight","CENTER")
    local grid = list(page,0,152,984,336,8,function(row,w,h)
        row.player = text(row,10,0,177,h)
        row.family = text(row,192,0,93,h,"","GameFontHighlightSmall")
        row.total = text(row,285,0,68,h,"","GameFontNormal","CENTER")
        row.last = text(row,867,0,110,h,"","GameFontHighlightSmall","CENTER")
        row.cells = {}
        for i=1,6 do
            local cell = button(row,358+(i-1)*84,1,81,h-2,"",function(self)
                if shiftLink(self.id) then return end
                if self.token then F.showLoot("Tier 1 token",{self.token},self.token) end
            end)
            cell.tex=place(cell:CreateTexture(nil,"ARTWORK"),3,7,M.iconSm,M.iconSm)
            F.ThemeManager.mask(cell,cell.tex)
            pin(cell.tex)
            cell.label:ClearAllPoints()
            pin(place(cell.label,24,0,55,h-2))
            tipTarget(cell)
            row.cells[i] = cell
        end
    end,function(row,entry)
        active(row,entry.name == (test or F).name)
        row.player:SetText(entry.name)
        tint(row.player,F.hub.classHex(entry.name,entry.class))
        row.family:SetText(entry.family or "?")
        local total = entry.known and entry.count.."/6" or (entry.count > 0 and entry.count.."+/6" or "?")
        row.total:SetText(color(total,entry.count == 6 and "live" or gold))
        row.last:SetText(color(entry.updatedAt and stamp(entry.updatedAt) or T("No sync"),muted))
        for i,cell in ipairs(entry.cells) do
            local b = row.cells[i]
            b.token = cell.token
            b.id = cell.id or (not cell.source and cell.token)
            if b.id then
                local _,texture=item(b.id)
                b.tex:SetTexture(texture)
            end
            b.tex:SetShown(b.id~=nil)
            b.label:SetText(tierLabel(cell,entry.known))
            active(b,i == filterSlot)
        end
    end)
    page.render = function()
        local state = test or F
        local own = F.tierRow(state.name,nil,state)
        summary:SetText((test and T("Test Tier 1").."   " or T("My Tier 1").."   ")..(own.known and own.count.."/6" or "?"))
        group:SetText(test and state.name or color(own.family or T("Unknown"),muted).."   /   "..T("Bank flags"))
        for i,slot in ipairs(F.tierSlots) do
            local marked = state.bank[slot]
            local b = bank[i]
            b:SetEnabled(not test)
            setIcon(b.item,own.cells[i].id or own.cells[i].token)
            b.state:SetText(F.labels[slot].."   "..tierLabel(own.cells[i],own.known))
            b.label:SetText(T("In bank"))
            active(b,marked)
            style(b.box,marked and "checked" or "check")
            b.box.glyph:SetShown(marked and true or false)
            active(headers[i],i == filterSlot)
        end
        for i,b in ipairs(families) do active(b,(i == 1 and not family) or b.label:GetText() == family) end
        missing.label:SetText(filterSlot and T("Missing").." "..F.labels[F.tierSlots[filterSlot]].."   x" or T("All slots"))
        active(missing,filterSlot)
        sort.label:SetText(most and T("Most pieces first") or T("Fewest pieces first"))
        scope.label:SetText(cached and T("All cached players") or T(IsInRaid() and "Current raid" or "Current group"))
        local rows = F.tierRows(cached,family,filterSlot,most,test)
        players:SetText(T("PLAYERS").."   "..#rows)
        empty:SetText(#rows == 0 and T("No matching players. Clear a filter or check for missing sync data.") or "")
        grid:update(rows,reset or cached~=shownCached)
        reset,shownCached = false,cached
    end
    page.save=function()
        return {family=family,slot=filterSlot,most=most,cached=cached,scope=scopeRaid,grid=grid:scrolled()}
    end
    page.load=function(p)
        syncScope()
        family,filterSlot,most=p.family,p.slot,p.most
        if p.scope==scopeRaid then cached=p.cached end
    end
    page.scrolled=function(p) grid:scrolled(p.grid) end
    page.filters = function(values)
        local previous = {family=family,slot=filterSlot,most=most,cached=cached}
        family, filterSlot, most, cached, reset = values.family,values.slot,values.most,values.cached,true
        return previous
    end
end

function F.lootVisible()
    return F.Loot.visible() or (win and win:IsShown() and F.hub.section==1 and (tab == 3 or tab == 4))
end

local hints = {
    "P1-P3 or click: set priority. Shift-click: link in chat. Alt-click a boss or item: demand.",
    "Right-click: edit a wish. Shift-click: link in chat. Alt-click: demand.",
    "Click a player to view their wishlist. Shift-click an item to link it in chat.",
    "Click a slot header for missing pieces, P1 first. Cell: token demand, Shift: chat link. ? = incomplete data. Bank flags are manual.",
    "Click a player to see their gear and wishes. Shift-click: link in chat. Alt-click: demand.",
}
render = function()
    syncScope()
    if not win or not win:IsShown() then return end
    -- Response buttons on Settings exist only for the raid leader.
    if F.hub.section==7 and F.hub.configShown~=F.Loot.canConfigure() then F.hub.redraw() end
    -- Another section covers the raid pages: they catch up when shown again.
    if F.hub.section~=1 then
        stale=true
        if dialog:IsShown() then dialog.redraw() end
        return
    end
    stale=nil
    pages[tab].render()
    local hint = tab == 2 and viewed ~= F.name and T("Viewing a shared wishlist. Shift-click: link in chat. Alt-click: demand.") or hints[tab]
    status:SetText(color(T(hint),muted))
    local locked=F.locked()
    win.sync:SetShown(not F.guild.live or test~=nil)
    win.sync:SetText(locked and color(F.me.pendingSync and T("Paused  /  pending") or T("Chat only"),gold)
        or color(F.me.pendingSync and T("Sync pending") or T("Sync enabled"),"live"))
    win.share:SetShown(not not (not test and (IsInGroup() or F.instanceGroup())))
    local muteShare=F.chatLockdown()
    win.share:SetEnabled(not muteShare)
    win.share:SetAlpha(muteShare and .45 or 1)
    win.export:SetShown(tab==2 and (test or F).db[viewed]~=nil)
    win.closeTest:SetShown(test~=nil)
    -- Import writes the player's own list, so it is offered only there.
    local importing=F.flb.api()~=nil and not test and (tab==1 or tab==2 and viewed==F.name)
    win.import:SetShown(importing)
    win.moveImport()
    if importing then
        win.import:SetEnabled(F.flb.available())
        F.flb.subscribe()
    end
    tabs[2].label:SetText(T(test and "Test Character" or "My Character"))
    if test then
        win.sync:SetText(color(T("SIMULATION"),gold))
    end
    if dialog:IsShown() then dialog.redraw() end
end
local scheduled = false
function F.refresh()
    if scheduled then return end
    scheduled = true
    C_Timer.After(0,function()
        scheduled=false
        render()
        F.refreshDeveloper()
        F.Loot.refresh()
    end)
end

local backToLoot
-- The tab of the raid pages that is highlighted and on top, drawn or not.
local function choose(index)
    tab=index
    for i,b in pairs(tabs) do subtab(b,tab == i) end
    for i=1,5 do
        pages[i]:SetShown(tab == i)
    end
end

-- "pause" hands the frame back between the parts when the window is built ahead.
local function build(pause)
    win = CreateFrame("Frame","RaidManagerForeverWindow",UIParent)
    win:SetSize(F.hub.width(),580)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart",function(self) if not test then self:StartMoving() end end)
    win:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    win:Hide()
    -- Escape hides whatever UISpecialFrames lists. A stand-in frame takes that call, so
    -- an open dialog or menu closes first and the window only with the next press.
    local escape=CreateFrame("Frame","RaidManagerForeverEscape",UIParent)
    escape:Hide()
    table.insert(UISpecialFrames,"RaidManagerForeverEscape")
    escape:SetScript("OnHide",function(self)
        -- Hidden with the whole interface, or together with the window: nothing to do.
        if self:IsShown() or not win:IsShown() then return end
        if F.hub.dismiss() then self:Show() else win:Hide() end
    end)
    win:SetScript("OnShow",function() escape:Show() end)
    local area=F.hub.build(win)
    local geometry,lists={},{}
    placements,raidLists=geometry,lists
    local function step()
        if not pause then return end
        -- Whatever is placed between the frames is not part of the raid pages.
        local p,l=placements,raidLists
        placements,raidLists=nil,nil
        pause()
        placements,raidLists=p,l
    end
    tabs,pages={},{}
    local labels={"Raid Browser","My Character","Demand","Set Priority","Gear Check"}
    local widths={128,120,96,136,124}
    local x=0
    for _,index in ipairs({1,2,4,3,5}) do
        tabs[index]=button(area,x,0,widths[index],M.subTabH,labels[index],function()
            if test and index==1 then return end
            F.nav.step(function()
                if index==2 then viewed=(test or F).name end
                selectTab(index)
            end)
        end)
        x=x+widths[index]+6
    end
    win.closeTest=button(area,804,0,180,M.btnH,"Close preview",function() F.closeTestView() end)
    win.share=button(area,780,0,204,M.btnH,"Share in Chat",function() F.share() end)
    style(win.share,"soft")
    local shareIconSize=18
    F.hub.symbol(win.share,10,12,(M.btnH-shareIconSize)/2,shareIconSize,gold)
    tint(win.share.label,gold)
    win.share.label:ClearAllPoints()
    pin(place(win.share.label,27,0,166,M.btnH))
    win.import=button(area,864,0,120,M.btnH,"flb_import_btn",function() F.flb.open() end)
    if win.import.SetMotionScriptsWhileDisabled then win.import:SetMotionScriptsWhileDisabled(true) end
    win.import:SetScript("OnEnter",function(self)
        if F.flb.available() then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText(T("flb_outdated"))
        GameTooltip:Show()
    end)
    win.import:SetScript("OnLeave",function() GameTooltip:Hide() end)
    win.import:Hide()
    -- What P1, P2 and P3 mean, in the right corner of every raid page.
    -- A square looks taller than the wide buttons beside it: one unit in all round.
    local infoSize=M.btnH-2
    local function explain(self)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText(T("Wishlist priorities"),1,.82,0)
        for p,meaning in ipairs({"Absolute best in slot","An upgrade",
            "Would not say no: not necessarily an upgrade, or off-spec"}) do
            GameTooltip:AddLine(priority(p).."  "..T(meaning),1,1,1,true)
        end
        GameTooltip:Show()
    end
    win.info=button(area,960,1,infoSize,infoSize,"i")
    -- Only hovered, never pressed: it must not look as if a click did something.
    win.info:SetScript("OnMouseDown",nil)
    font(win.info.label,18,true)
    tint(win.info.label,gold)
    win.info:SetScript("OnEnter",explain)
    win.info:SetScript("OnLeave",function() GameTooltip:Hide() end)
    style(panel(area,0,29,984,1),"divider")
    for i=1,5 do
        pages[i]=panel(area,0,37,984,raidPageHeight)
        pages[i]:Hide()
    end
    status=text(area,0,542,984,20,"","GameFontHighlightSmall")
    win.sync=text(area,0,564,230,M.btnH,"","GameFontHighlightSmall")
    win.export=button(area,242,564,195,M.btnH,"Export Wish List",exportWishlist)
    if F.hasDevModule() then
        win.devButton=button(area,840,564,144,M.btnH,"Dev",function() F.toggleDeveloper() end)
    end
    step()
    buildBrowser(pages[1])
    step()
    buildCharacter(pages[2])
    step()
    buildLoot(pages[3])
    step()
    buildSets(pages[4])
    step()
    F.gear.build(pages[5])
    -- The corner keeps fixed gaps between its buttons, which the proportional
    -- layout cannot do: moveImport places them.
    for i=#placements,1,-1 do
        local f=placements[i].frame
        if f==win.import or f==win.import.label or f==win.info or f==win.info.label
            or f==win.share or f==win.share.label then table.remove(placements,i) end
    end
    placements,raidLists=nil,nil
    -- From the right: the info button, Share in Chat while it is shown, Import FLB.
    function win.moveImport(areaW)
        local ratio=(areaW or F.hub.body.w or 984)/984
        local right=984*ratio
        local function put(frame,x,y,w,h)
            frame:ClearAllPoints()
            place(frame,x,y,w,h)
        end
        -- A preview has its own button in this corner.
        win.info:SetShown(test==nil)
        if not test then
            right=right-infoSize
            put(win.info,right,1,infoSize,infoSize)
            put(win.info.label,0,0,infoSize,infoSize)
            right=right-6
        end
        -- As wide as the caption needs, so that the row never reaches the subtabs.
        local function fit(b,left,pad)
            put(b.label,0,0,1000,M.btnH)
            local width=math.ceil(b.label:GetStringWidth())+left+pad
            put(b,right-width,0,width,M.btnH)
            put(b.label,left,0,width-left,M.btnH)
            right=right-width-6
        end
        if win.share:IsShown() then
            put(win.share.label,27,0,1000,M.btnH)
            local width=math.ceil(win.share.label:GetStringWidth())+37
            put(win.share,right-width,0,width,M.btnH)
            put(win.share.label,27,0,width-30,M.btnH)
            right=right-width-6
        end
        fit(win.import,0,24)
    end
    local sized
    function F.resizeRaids(w,h)
        -- Every draw of the window comes here; anchors stay until a size changes.
        local key=w..":"..h..":"..F.hub.w..":"..F.hub.h
        if key==sized then return end
        sized=key
        local ratio=w/984
        local delta=h-raidAreaHeight
        local pageHeight=raidPageHeight+delta
        for _,entry in ipairs(lists) do entry.grow(delta) end
        for _,g in ipairs(geometry) do
            local f=g.frame
            local parent=f:GetParent()
            local childRatio=parent.raidFixedWidth and 1 or ratio
            f.raidFixedWidth=g.w==g.h and g.w<=44 or f.raidShift~=nil or parent.raidFixedWidth
            local anchor,x=f.raidAnchor,g.x*childRatio
            if anchor then x=anchor*childRatio+g.x-anchor end
            local width=f.raidFixedWidth and g.w
                or anchor and math.max(1,(g.x+g.w)*childRatio-x) or g.w*childRatio
            if f.raidShift then x=g.x+(childRatio-1)*f.raidShift end
            if f.raidStretch then width=math.max(1,g.w+(childRatio-1)*f.raidStretch) end
            local y=g.y>=542 and parent==area and g.y+delta or g.y
            local height=parent==area and g.h==raidPageHeight and pageHeight or g.h
            f:ClearAllPoints()
            place(f,x,y,width,height)

        end
        for _,entry in ipairs(lists) do entry.layout(ratio,delta) end
        win.moveImport(w)
        for _,page in ipairs(pages) do if page.resize then page.resize(w,pageHeight) end end
        if dialog then dialog:SetSize(F.hub.w,F.hub.h) end
    end
    step()
    choose(tab)
    buildEditor()
    -- Dialogs lie above the menus of the page, so they go first.
    table.insert(F.hub.closers,1,function()
        if dialog:IsShown() then dialog:Hide() return true end
    end)
    win:SetScript("OnHide",function()
        F.hub.close()
        -- Also fires when the whole interface is hidden; the window stays open then.
        if not win:IsShown() then F.hub.cancel() F.guide.stop() escape:Hide() end
        dialog:Hide()
        GameTooltip:Hide()
        F.Loot.showSurface(true)
        if test then F.closeTestView() end
        -- OnHide also fires when the whole interface is hidden.
        if backToLoot and not win:IsShown() then
            backToLoot=nil
            -- Escape hides every open window in one pass: the table comes back after it.
            C_Timer.After(0,function() if not win:IsShown() and not F.Loot.blocked() then F.Loot.open() end end)
        end
    end)
end

-- One part of the window built ahead; false once there is nothing left to do.
local function warm()
    if not warming then return false end
    local ok,err=coroutine.resume(warming)
    if not ok then broken=true geterrorhandler()(err) end
    if not ok or coroutine.status(warming)=="dead" then warming=nil end
    return warming~=nil
end
local function start()
    if win or warming then return end
    warming=coroutine.create(function()
        build(coroutine.yield)
        coroutine.yield()
        F.hub.warm()
    end)
end
-- The whole window, now.
ensure=function()
    start()
    while warm() do end
end

-- A part per frame, then what the player asked for last.
local function drive()
    if driving then return end
    driving=true
    local function step()
        if warming then
            -- Scheduled before the part: a part cut short must not stop the rest.
            C_Timer.After(0,step)
            warm()
            return
        end
        driving=nil
        local run=queued
        queued=nil
        if run then run() end
    end
    C_Timer.After(0,step)
end
-- Every way into the window starts with this. In a fight the game cuts a long
-- script short, so a window not built yet is built a part per frame: true means
-- "return now", and "again" runs once the window is ready.
function F.deferred(again)
    if not broken and (warming or not win) and InCombatLockdown and InCombatLockdown() then
        queued=again
        start()
        drive()
        return true
    end
    queued=nil
    if not broken then ensure() end
    if broken then F.say("The window could not be built. Type /reload.") end
    return broken or false
end

-- Built hidden a while after login, a part per frame, so that the first opening
-- costs what any other does. It waits out a fight.
function F.prewarm()
    local function step()
        if not warming then return end
        if InCombatLockdown() then C_Timer.After(2,step) return end
        if warm() then C_Timer.After(0,step) end
    end
    C_Timer.After(5,function()
        if win then return end
        start()
        step()
    end)
end

selectTab = function(index)
    ensure()
    F.Loot.showSurface(false)
    dialog:Hide()
    F.hub.go(1)
    win:Show()
    choose(index)
    if tab == 4 and not test then F.scanTier() end
    if F.lootVisible() then F.queueInspect() end
    render()
end

-- Back onto another section: drawing the raid pages first would only be thrown away.
reopen = function(section)
    F.Loot.showSurface(false)
    dialog:Hide()
    stale=true
    win:Show()
    F.hub.open(section)
    if tab == 4 and not test then F.scanTier() end
    if F.lootVisible() then F.queueInspect() end
end
-- The raid pages catch up when they come into view.
function F.raidsShown()
    if stale then stale=nil render() end
end

-- Only reserve the left margin when both windows were opened explicitly.
local original
function F.fitMain()
    if not win then return end
    local left=F.developerWidth()
    local oldScale=win:GetScale()
    local point,relative,anchor,x,y=win:GetPoint(1)
    if left>0 and not original then
        original={point,relative,anchor,(x or 0)*oldScale,(y or 0)*oldScale}
    end
    local h=F.hub
    local userScale=(F.guild.settings.uiScale or 85)/100
    local fit=math.min((UIParent:GetWidth()-left-20)/h.w,(UIParent:GetHeight()-20)/h.h)
    local scale=math.max(.5,math.min(userScale,fit))
    if scale~=oldScale then win:SetScale(scale) end
    if left>0 then
        win:ClearAllPoints()
        win:SetPoint("CENTER",UIParent,"CENTER",left/(2*scale),0)
    elseif original then
        win:ClearAllPoints()
        win:SetPoint(original[1],original[2],original[3],original[4]/scale,original[5]/scale)
        original=nil
    elseif scale~=oldScale and point and ((x or 0)~=0 or (y or 0)~=0) then
        -- Anchor offsets are measured in the window's scaled coordinates.
        win:ClearAllPoints()
        win:SetPoint(point,relative,anchor,(x or 0)*oldScale/scale,(y or 0)*oldScale/scale)
    end
end

function F.mainVisible()
    return win and win:IsShown()
end

function F.hideForLoot()
    backToLoot=nil
    if F.mainVisible() then win:Hide() end
end

function F.showLoot(title,ids,id,sourceRaid,sourceBoss)
    -- Rewards never drop: demand for one is demand for the head.
    local wanted=id or ids[1]
    if F.questReward[wanted] then
        local head=F.partner(F.me.wishlist,wanted) or F.head()
        if head then ids,id={head},head end
    end
    F.nav.step(function()
        lootTitle,drops,focus,asked=title,ids,id or ids[1],id
        demandRaid,demandBoss,demandText=sourceRaid,sourceBoss,""
        selectTab(3)
    end)
end
function F.showCharacter(name)
    if F.deferred(function() F.showCharacter(name) end) then return end
    if test and not test.db[name] then F.closeTestView() end
    F.nav.step(function()
        viewed = name
        selectTab(2)
    end)
end
-- The raid pages for the history of the window (Nav.lua). Every list of drops is a page
-- of its own, and so is every character.
local pageTitles={"Raid Browser","My Character","Demand","Set Priority","Gear Check"}
F.raidPlace={
    test=function() return test~=nil end,
    blocked=function() return test~=nil or dialog:IsShown() end,
    id=function()
        if tab==2 then return "1:2:"..tostring(viewed or F.name) end
        if tab==3 then return "1:3:"..tostring(drops)..":"..tostring(asked) end
        return "1:"..tab
    end,
    title=function() return tab==2 and viewed and viewed~=F.name and viewed or pageTitles[tab] end,
    save=function()
        local page=pages[tab]
        return {tab=tab,viewed=viewed,page=page.save and page.save()}
    end,
    load=function(p)
        local page=pages[p.tab]
        if p.tab==2 then viewed=p.viewed end
        if p.page then page.load(p.page) end
        selectTab(p.tab)
        if p.page then page.scrolled(p.page) end
    end,
    gone=function(p) return p.tab==2 and p.viewed and p.viewed~=F.name and not F.db[p.viewed] end,
}
-- Opened from the loot table, Settings returns to it when the window closes.
function F.openSettings(fromLoot)
    if F.deferred(function() F.openSettings(fromLoot) end) then return end
    if dialog then dialog:Hide() end
    if not F.mainVisible() then F.toggle(true) end
    if fromLoot then backToLoot=true end
    F.hub.go(7)
end
-- "quiet": the caller opens the window to show a page of its own, not the first-time guide.
function F.toggle(quiet)
    if F.mainVisible() then win:Hide() return end
    if F.deferred(function() F.toggle(quiet) end) then return end
    local section=F.hub.section
    F.nav.step(function() if section~=1 then reopen(section) else selectTab(tab) end end)
    if not quiet then F.guide.firstOpen() end
end

-- The optional wish/gear preview is only entered by an explicit Test views click.
function F.openTestView(state,id)
    if F.deferred(function() F.openTestView(state,id) end) then return end
    if not savedView then
        savedView={filters=pages[4].filters({}),tab=tab,viewed=viewed,all=all,title=lootTitle,drops=drops,focus=focus,
            raid=demandRaid,boss=demandBoss,query=demandText}
    end
    test,all=state,false
    tabs[1]:SetEnabled(false)
    tabs[2].label:SetText(T("Test Character"))
    F.showLoot(state.boss.name,state.items,id)
end
function F.closeTestView()
    if not savedView then return end
    local old=savedView
    test,savedView=nil,nil
    tabs[1]:SetEnabled(true)
    tabs[2].label:SetText(T("My Character"))
    tab,viewed,all=old.tab,old.viewed,old.all
    lootTitle,drops,focus=old.title,old.drops,old.focus
    demandRaid,demandBoss,demandText=old.raid,old.boss,old.query
    pages[4].filters(old.filters)
    if win:IsShown() then win:Hide() end
end

function F.createMinimapButton()
    if not Minimap or RaidManagerForeverMinimapButton then return end
    local b = CreateFrame("Button","RaidManagerForeverMinimapButton",Minimap)
    b:SetSize(32,32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+10)
    b:SetHighlightTexture(136477)
    local base = b:CreateTexture(nil,"BACKGROUND")
    base:SetTexture(136467)
    base:SetSize(25,25)
    base:SetPoint("CENTER")
    b.icon = b:CreateTexture(nil,"ARTWORK")
    b.icon:SetTexture("Interface\\AddOns\\RaidManagerForever\\Media\\Icon")
    b.icon:SetSize(20,20)
    b.icon:SetPoint("CENTER")
    local rim = b:CreateTexture(nil,"OVERLAY")
    rim:SetTexture(136430)
    rim:SetSize(53,53)
    rim:SetPoint("TOPLEFT")

    local function position()
        -- Button collectors own the layout after reparenting.
        if b:GetParent() ~= Minimap then return end
        local angle = RaidManagerForeverDB.minimapAngle or math.rad(225)
        local x, y = math.cos(angle), math.sin(angle)
        if GetMinimapShape and GetMinimapShape() == "SQUARE" then
            local edge = math.max(math.abs(x),math.abs(y))
            x, y = x/edge, y/edge
        end
        b:ClearAllPoints()
        b:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()/2+5),y*(Minimap:GetHeight()/2+5))
    end
    local function drag()
        local cx, cy = Minimap:GetCenter()
        if not cx or not cy then return end
        local x, y = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        RaidManagerForeverDB.minimapAngle = math.atan2(y/scale-cy,x/scale-cx)
        position()
    end
    local function stop() b:SetScript("OnUpdate",nil) end
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart",function()
        GameTooltip:Hide()
        b:SetScript("OnUpdate",drag)
    end)
    b:SetScript("OnDragStop",stop)
    b:SetScript("OnHide",stop)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function(_,key)
        GameTooltip:Hide()
        if key=="RightButton" then F.quick.toggle() else F.toggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("RaidManagerForever")
        GameTooltip:AddLine(T("Click to open or close."),1,1,1)
        GameTooltip:AddLine(T("Right click for the quick panel."),1,1,1)
        if self:GetParent() == Minimap then GameTooltip:AddLine(T("Drag to move around the minimap."),1,1,1) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    Minimap:HookScript("OnSizeChanged",position)
    position()
end
