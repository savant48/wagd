local _, F = ...
local U,T,S = F.ui,F.T,F.samples
local M=U.M
local H = {section=9, chat=false, officer=true, main="RDD", off="HEAL", builders={}, onOpen={}, places={}}
F.hub=H
local gold,muted,white,green="f5d77f","94a3b8","e2e8f0","6ee7b7"
local roles={"TANK","RDD","MDD","HEAL"}
local roleColors={TANK="roleTankText",RDD="roleRddText",MDD="roleMddText",HEAL="roleHealText"}
-- Colour roles of the theme, not colours: a theme may change every class.
local classes={}
for _,class in ipairs({"MAGE","ROGUE","HUNTER","WARRIOR","DRUID","PRIEST","SHAMAN","PALADIN","WARLOCK"}) do
    classes[class]="cls_"..class
end
H.gold,H.muted,H.white,H.green,H.roles=gold,muted,white,green,roles
H.classColors=classes
function H.name(p) return U.color(p.name,classes[p.classID] or white) end
-- Every written player name takes its class colour. The class is looked up when the
-- caller does not have it: guild roster, raid, then the shared wishlist.
function H.classHex(name,class)
    if not classes[class] then
        local known=F.guild.members and F.guild.members[name] or F.roster[name] or F.db and F.db[name]
        class=known and known.class
    end
    return classes[class] or white
end
function H.nick(name,class) return U.color(name,H.classHex(name,class)) end
-- What Escape closes before the window itself: each returns true if it closed something.
H.closers={}
function H.dismiss()
    if H.cancelDrag() then return true end
    if H.closePopup() then return true end
    if H.overlay.frame:IsShown() then H.close() return true end
    for _,close in ipairs(H.closers) do if close() then return true end end
end
local roleStyles={
    TANK={"role_TANK",roleColors.TANK}, HEAL={"role_HEAL",roleColors.HEAL},
    MDD={"role_MDD",roleColors.MDD}, RDD={"role_RDD",roleColors.RDD},
    off={"role_off","roleOffText"},
}
-- The whole width of a label, whatever is cut on the screen.
function H.wholeText(label)
    local measure=label.GetUnboundedStringWidth or label.GetStringWidth
    return math.ceil(measure(label))
end
function H.roleStyle(r) return roleStyles[r] end
function H.classTint(p) return "class_"..tostring(p.classID) end

-- Each surface reuses its own widgets. Hidden controls retain no callbacks.
local ruler
function H.measure(value,size,bold)
    if not ruler then ruler=U.text(UIParent,0,0,1000,20,"") ruler:Hide() end
    U.font(ruler,size,bold)
    ruler:SetText(value)
    return math.ceil(ruler:GetStringWidth())
end
local Surface={}
Surface.__index=Surface
-- kind -> function(parent) building a pooled widget of another module.
H.kinds={}
-- A heavy page is drawn in portions, a few milliseconds per frame, so that the
-- window shell shows at once. The unfinished page is one coroutine: it gives the
-- frame back between two widgets, and dropping it cancels the rest.
local BUDGET,RESTARTS=8,3
local job
local function breathe()
    if job and not job.atomic and coroutine.running()==job.co
        and debugprofilestop()-job.started>=job.budget then coroutine.yield() end
end
local run
local function later(j)
    if j.queued then return end
    j.queued=true
    C_Timer.After(0,function()
        j.queued=nil
        if job~=j then return end
        if H.win:IsShown() then run(j,BUDGET) else H.cancel() end
    end)
end
run=function(j,budget)
    j.started,j.budget=debugprofilestop(),budget
    local ok,err=coroutine.resume(j.co)
    if job~=j then return end
    if not ok then
        job=nil
        geterrorhandler()(err)
    elseif coroutine.status(j.co)=="dead" then
        job,H.drawn=nil,j.section
    else
        later(j)
    end
end
function H.cancel() job,H.drawn=nil,nil end
-- Finishes the page now: whatever the player touches on it expects all of it.
function H.flush()
    if job and coroutine.running()~=job.co then run(job,math.huge) end
end
local function touched(surface)
    if surface and surface.lazy then H.flush() end
end
-- The unit of a guild member, when the game can see them right now.
local around={"target","mouseover"}
for i=1,4 do around[#around+1]="party"..i end
for i=1,40 do around[#around+1]="raid"..i end
for i=1,40 do around[#around+1]="nameplate"..i end
function H.unitOf(name)
    if name==F.name then return "player" end
    for _,unit in ipairs(around) do
        if F.unitName(unit)==name and (not UnitIsVisible or UnitIsVisible(unit)) then return unit end
    end
end
-- Level, race and zone as the guild roster has them; the race only once the client
-- knows it, the zone only while the member is online.
local function rosterRow(name)
    if not GetGuildRosterInfo then return end
    for i=1,GetNumGuildMembers() do
        local row={GetGuildRosterInfo(i)}
        if F.guild.name(row[1])==name then
            local level,class,guid,race=row[4],row[5],row[17],nil
            local zone,online=row[6],row[9]
            if not (F.readable(online) and online and F.readable(zone) and zone~="") then zone=nil end
            if GetPlayerInfoByGUID and F.readable(guid) and guid then
                race=select(3,GetPlayerInfoByGUID(guid))
            end
            return F.readable(level) and level,F.readable(class) and class,F.readable(race) and race,zone
        end
    end
end
-- The game's own character tooltip, in the game's own corner. Without a unit the
-- same lines come from the guild roster; there is no health bar to show then.
function H.playerTip(owner,name)
    local tip=GameTooltip
    if GameTooltip_SetDefaultAnchor then GameTooltip_SetDefaultAnchor(tip,owner)
    else tip:SetOwner(owner,"ANCHOR_RIGHT") end
    local unit=H.unitOf(name)
    local level,class,race,zone=rosterRow(name)
    if unit then
        tip:SetUnit(unit)
    else
        tip:SetText(name,1,1,1)
        if level then
            local guild=F.guild.key and F.guild.key:match(":(.+)$")
            if guild then tip:AddLine(guild,1,1,1) end
            tip:AddLine((LEVEL or "Level").." "..level..(race and " "..race or "").." ("..(PLAYER or "Player")..")",1,1,1)
            if class then tip:AddLine(class,1,1,1) end
            local _,faction=UnitFactionGroup("player")
            if faction then tip:AddLine(faction,1,1,1) end
        end
    end
    if zone then tip:AddLine(zone,1,1,1) end
    tip:Show()
end
function H.surface(parent,x,y,w,h,level)
    local frame=U.panel(parent,x,y,w,h)
    frame:SetFrameLevel(parent:GetFrameLevel()+level)
    return setmetatable({frame=frame,pool={},used={},offsets={}},Surface)
end
function Surface:begin()
    if self.content then self.content:Hide() self.content=nil end
    if self.scrolls then
        for _,list in pairs(self.scrolls) do list.viewport:Hide() list.rail:Hide() end
    end
    for k,pool in pairs(self.pool) do
        for i=1,self.used[k] do
            local w=pool[i]
            -- A filter keeps what the player may be typing in or dragging.
            if not (self.filtering and (k=="field" or H.kinds[k])) then w:Hide() end
            w.action,w.enter,w.change=nil,nil,nil
        end
        self.used[k]=0
    end
end
local function action(b)
    touched(b.surface)
    if b.action then b.action() end
end
-- A card is lit as long as the mouse is anywhere on it. The engine's own hover layer
-- goes out over every name and button inside, so the light is kept by hand: whatever the
-- mouse enters lights the card under it, and a watcher puts it out or, after a redraw,
-- moves it to the card that is under the mouse now. A "host" is a clickable card that
-- stays dark itself and lights the rows in it: they take no mouse, so it is watched.
local lamp,host,watcher
-- What the mouse carries from one place of the page to another (Dragging, below).
local carry
local function under(surface)
    if surface.viewport and not surface.viewport:IsMouseOver() then return end
    if H.overlay and H.overlay.frame:IsShown()
        and surface.frame:GetFrameLevel()<H.overlay.frame:GetFrameLevel() then return end
    for i=surface.used.box or 0,1,-1 do
        local card=surface.pool.box[i]
        if card.glows and card:IsVisible() and card:IsMouseOver() then return card end
    end
end
local function light(card)
    if lamp==card and (not card or card.lit:IsShown()) then return end
    if lamp then lamp.lit:Hide() end
    lamp=card
    if card then card.lit:Show() end
end
local function watch()
    if host and not (host.hosts and host:IsVisible() and host:IsMouseOver()) then host=nil end
    local at=not carry and (host or lamp)
    if at then light(under(at.surface)) else watcher:Hide() end
end
-- A tooltip is costly to build, and while the wheel turns a list a new row comes under
-- the mouse every frame: it is shown once the wheel has rested.
local REST=.15
local wheeled,resting
local function rested()
    local left=wheeled+REST-GetTime()
    if left>0 then C_Timer.After(left,rested) return end
    local b=resting
    resting=nil
    if b and b.enter and b:IsVisible() and b:IsMouseOver() then b.enter() end
end
local function tipOf(b)
    if not wheeled or GetTime()-wheeled>=REST then b.enter() return end
    if not resting then C_Timer.After(REST,rested) end
    resting=b
end
local function enter(b)
    -- Nothing lights up or explains itself under a carried card.
    if carry then return end
    host=b.hosts and b or nil
    light(under(b.surface))
    if host or lamp then
        if not watcher then
            watcher=CreateFrame("Frame")
            watcher:SetScript("OnUpdate",watch)
        end
        watcher:Show()
    end
    if b.enter then tipOf(b) end
end
-- The client may report a text the addon wrote itself; only a new one counts.
local function input(box)
    local value=box:GetText()
    if not box.change or value==box.last then return end
    box.last=value
    touched(box.surface)
    box.change(value)
end
local function blur(box) box:ClearFocus() end
function Surface:get(kind,x,y,w,h)
    breathe()
    local pool=self.pool[kind] or {}
    self.pool[kind]=pool
    local n=(self.used[kind] or 0)+1
    self.used[kind]=n
    local obj=pool[n]
    if not obj then
        if kind=="check" then
            obj=CreateFrame("CheckButton",nil,self.frame,"UICheckButtonTemplate")
            obj.label=U.text(obj,27,0,1,M.btnH)
            obj:SetScript("OnClick",action)
        elseif kind=="label" then
            obj=U.text(self.frame,0,0,1,1)
        elseif kind=="rule" then
            obj=self.frame:CreateTexture(nil,"OVERLAY",nil,7)
        elseif kind=="image" then
            obj=self.frame:CreateTexture(nil,"ARTWORK")
        elseif kind=="field" then
            obj=CreateFrame("EditBox",nil,self.frame)
            obj:SetAutoFocus(false)
            obj:SetMaxLetters(120)
            U.font(obj,M.fontMd)
            obj:SetScript("OnEscapePressed",blur)
            obj:SetScript("OnEnterPressed",blur)
            obj:SetScript("OnHide",blur)
            obj:SetScript("OnTextChanged",input)
        elseif H.kinds[kind] then
            obj=H.kinds[kind](self.frame)
        elseif kind=="box" then
            obj=U.panel(self.frame,0,0,1,1)
            obj:SetFrameLevel(self.frame:GetFrameLevel())
        else
            obj=U.button(self.frame,0,0,1,1,"",action,kind=="item" or kind=="name")
            obj:SetScript("OnEnter",enter)
            obj:SetFrameLevel(self.frame:GetFrameLevel()+(kind=="top" and 4 or 2))
        end
        obj.surface=self
        pool[n]=obj
    end
    obj:ClearAllPoints()
    U.place(obj,x,y,w,h)
    obj:Show()
    return obj
end
-- Text with a tooltip is not a button: no box lights up under it. The next style of a
-- pooled widget paints all three again.
function H.still(b)
    b.hover:SetColorTexture(0,0,0,0)
    b.press:SetColorTexture(0,0,0,0)
    if b.glow then b.glow:Hide() end
end
-- A hover area over a written name: tooltip, and the menu on a right click.
-- "click" keeps what lies under it clickable.
function Surface:playerHover(x,y,w,h,name,click)
    local b=self:get("name",x,y,w,h)
    F.ui.style(b,"chromeless")
    b:SetAlpha(1)
    b:SetEnabled(true)
    H.still(b)
    if b.glyph then b.glyph:Hide() end
    if b.picture then b.picture:Hide() end
    if b.refreshMark then b.refreshMark:Hide() end
    b.label:SetText("")
    b:SetScript("OnClick",function(_,key)
        touched(self)
        if key=="RightButton" then
            if name then GameTooltip:Hide() H.playerMenu(b,name) end
        elseif click then click() end
    end)
    b:SetScript("OnMouseDown",H.press)
    b:EnableMouse(true)
    b.enter=function() H.playerTip(b,name) end
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
-- Hover area over a written line that may be cut: the tooltip shows it whole.
function Surface:full(label,x,y,w,h,click)
    local b=self:playerHover(x,y,w,h,nil,click)
    b.enter=function() U.fullTip(b,label) end
    return b
end
function Surface:box(x,y,w,h,variant)
    local b=self:get("box",x,y,w,h)
    b:SetAlpha(1)
    if b.glyph then b.glyph:Hide() end
    if b.lit then b.lit:Hide() end
    if b.demo then b.demo:Hide() end
    if b.ringExample then b.ringExample:Hide() end
    b.glows,b.hosts,b.grab=nil,nil,nil
    b:EnableMouse(false)
    b:SetScript("OnMouseUp",nil)
    b:SetScript("OnMouseDown",nil)
    U.style(b,variant or "panel")
    -- Boxes of one surface share a frame level: one drawn inside another goes above it.
    local depth=0
    for i=1,self.used.box-1 do
        local r=self.pool.box[i].rect
        if r and x>=r.x and y>=r.y and x+w<=r.x+r.w and y+h<=r.y+r.h then depth=math.max(depth,r.depth+1) end
    end
    b.rect={x=x,y=y,w=w,h=h,depth=depth}
    F.ThemeManager.raise(b,depth)
    return b
end
-- A one pixel line drawn above text, used to strike settled debts through.
function Surface:rule(x,y,w,tint)
    local t=self:get("rule",x,y,w,1)
    local r,g,b=U.rgb(tint)
    t:SetColorTexture(r,g,b,.85)
    return t
end
function Surface:label(x,y,w,h,value,tint,size,bold,align)
    local l=self:get("label",x,y,w,h)
    l:SetAlpha(1)
    l:SetJustifyH(align or "LEFT")
    l:SetWordWrap(false)
    U.font(l,size or M.fontMd,bold)
    U.tint(l,tint or white)
    l:SetText(value)
    return l
end
local function symbol(owner,id,x,y,size,tint)
    local t=owner.glyph
    if not t then t=owner:CreateTexture(nil,"ARTWORK") owner.glyph=t end
    t:ClearAllPoints()
    U.place(t,x,y,size,size)
    local media="Interface\\AddOns\\RaidManagerForever\\Media\\"
    -- A number is a cell of the 4x4 atlas; a string is a file holding one icon.
    if type(id)=="string" then
        t:SetTexture(media..id..".tga")
        t:SetTexCoord(0,1,0,1)
    else
        t:SetTexture(media.."Symbols.tga")
        local l,r=(id%4)*.25,math.floor(id/4)*.25
        t:SetTexCoord(l+.016,l+.234,r+.016,r+.234)
    end
    t:SetVertexColor(U.rgb(F.ThemeManager.text(tint)))
    t:Show()
    return t
end
H.symbol=symbol
-- Four squares: the atlas has no such cell.
function H.gridMark(owner)
    owner.squares=owner.squares or {}
    for i=1,4 do
        local t=owner.squares[i] or owner:CreateTexture(nil,"ARTWORK")
        owner.squares[i]=t
        t:ClearAllPoints()
        t:SetPoint("CENTER",owner,"CENTER",(i%2==1) and -4 or 4,i<3 and 4 or -4)
        t:SetSize(6,6)
        t:SetColorTexture(U.rgb(F.ThemeManager.ink("plain")))
        t:Show()
    end
end
function Surface:button(x,y,w,h,value,fn,theme,id,left,size,top,noTemplate)
    -- A theme is a variant name, or {variant, text colour} for gameplay colours.
    local custom=type(theme)=="table"
    local variant=custom and theme[1] or theme or "plain"
    local b=self:get(top and "top" or noTemplate and "item" or "button",x,y,w,h)
    local ink=custom and theme[2] or F.ThemeManager.ink(variant)
    U.style(b,variant)
    b:SetAlpha(1)
    b:SetEnabled(true)
    b.action=fn
    b:EnableMouse(fn~=nil)
    if b.glyph then b.glyph:Hide() end
    if b.picture then b.picture:Hide() end
    if b.refreshMark then b.refreshMark:Hide() end
    if b.demo then b.demo:Hide() end
    for _,t in ipairs(b.squares or {}) do t:Hide() end
    local pad=left and (id and 38 or 10) or 2
    if id then symbol(b,id,left and 10 or (w-18)/2,(h-18)/2,18,ink) end
    local l=b.label
    l:ClearAllPoints()
    U.place(l,pad,0,w-pad-2,h)
    l:SetJustifyV("MIDDLE")
    l:SetJustifyH(left and "LEFT" or "CENTER")
    U.tint(l,ink)
    l:SetWordWrap(false)
    U.font(l,size or M.fontMd,theme=="primary" or theme=="on")
    l:SetText(value)
    U.mark(b,w,h,value)
    return b
end
-- "tall" keeps the asked height, to line up with the dropdowns of a form.
function Surface:field(x,y,w,h,placeholder,value,change,tall)
    if not tall then h=M.inputH end
    self:box(x,y,w,h,"input")
    local e=self:get("field",x+10,y,w-20,h)
    -- Pooled boxes may have been numeric a moment ago.
    e:SetNumeric(false)
    e:SetMaxLetters(120)
    if e:GetText()~=(value or "") then e:SetText(value or "") end
    e.last=e:GetText()
    local hint=self:label(x+10,y,w-20,h,placeholder,muted,11)
    hint:SetShown(e:GetText()=="")
    e.change=function(v)
        hint:SetShown(v=="")
        if change then change(v) end
    end
    return e
end
function Surface:badge(x,y,w,h,label,tint,variant)
    self:box(x,y,w,h,variant or "badge")
    return self:label(x,y,w,h,label,tint or muted,11,true,"CENTER")
end
function Surface:role(x,y,r,off)
    if not r then return end
    -- "?" stands for a player whose role nobody knows yet.
    local t=roleStyles[(off or r=="?") and "off" or r]
    self:box(x,y,M.roleW,M.roleH,t[1])
    return self:label(x,y,M.roleW,M.roleH,r,t[2],M.fontXs,true,"CENTER")
end
-- Scroll contents live under a single clipped child. Rerendering preserves the
-- offset unless navigation or a new filter supplies a target.
local function clamp(n,lo,hi) return math.max(lo,math.min(n,hi)) end
local function position(frame,x,y,w,h)
    frame:ClearAllPoints()
    U.place(frame,x,y,w,h)
end
local function track(handle,begin,move,done)
    handle:EnableMouse(true)
    handle:SetScript("OnMouseDown",function(self,key)
        if key~="LeftButton" then return end
        local x,y=GetCursorPosition()
        local scale=self:GetEffectiveScale()
        local data=begin()
        if not data then return end
        self.dragData=data
        local elapsed=1
        self:SetScript("OnUpdate",function(_,dt)
            -- Resize repaints the current page. Scroll thumbs can run at full speed.
            elapsed=elapsed+dt
            if done and dt>0 and elapsed<1/40 then return end
            elapsed=0
            local a,b=GetCursorPosition()
            move(data,(a-x)/scale,(y-b)/scale)
        end)
    end)
    local function stop(self,key)
        if not self.dragData then return end
        if key=="LeftButton" then self:GetScript("OnUpdate")(self,0) end
        self:SetScript("OnUpdate",nil)
        self.dragData=nil
        if done then done() end
    end
    handle:SetScript("OnMouseUp",stop)
    handle:SetScript("OnHide",stop)
end
function Surface:scrollTo(offset,animating)
    if not animating then self.viewport:SetScript("OnUpdate",nil) self.wheelTo=nil end
    self.offset=clamp(math.floor(offset+.5),0,self.limit)
    self.viewport:SetVerticalScroll(self.offset)
    if self.limit>0 then
        position(self.thumb,0,(self.h-self.thumbH)*self.offset/self.limit,7,self.thumbH)
    end
    if self.paintRows then self.paintRows() end
end
function Surface:reveal(offset)
    local start,elapsed=self.offset,0
    local target=clamp(offset,0,self.limit)
    if start==target then return end
    local function step(_,dt)
        elapsed=elapsed+dt
        local t=math.min(1,elapsed/.23)
        self:scrollTo(target+(start-target)*(1-t)^3,t<1)
    end
    self.viewport:SetScript("OnUpdate",step)
end
function Surface:finish(height,target)
    self.limit=math.max(0,height-self.h)
    self.frame:SetSize(self.w,math.max(height,self.h))
    if self.viewport.UpdateScrollChildRect then self.viewport:UpdateScrollChildRect() end
    self.thumbH=math.max(26,self.h*self.h/math.max(self.h,height))
    self.rail:SetShown(self.limit>0)
    self:scrollTo(target or self.offset or 0)
end
function Surface:scroll(key,x,y,w,h)
    self.scrolls=self.scrolls or {}
    local list=self.scrolls[key]
    if not list then
        local viewport=CreateFrame("ScrollFrame",nil,self.frame)
        viewport:SetFrameLevel(self.frame:GetFrameLevel()+6)
        viewport:EnableMouseWheel(true)
        list=H.surface(viewport,0,0,1,1,1)
        list.lazy=self.lazy
        list.frame:ClearAllPoints()
        viewport:SetScrollChild(list.frame)
        list.viewport=viewport
        list.rail=U.panel(self.frame,0,0,7,1)
        list.rail:SetFrameLevel(self.frame:GetFrameLevel()+8)
        list.thumb=U.panel(list.rail,0,0,7,1)
        F.ThemeManager.skinScroll(list.rail,list.thumb)
        -- A fast wheel sends several steps a frame, and each repaint of the rows is
        -- costly: the first step is shown at once, the rest once a frame.
        local function follow()
            local to=list.wheelTo
            if to==list.offset then
                list.wheelTo=nil
                viewport:SetScript("OnUpdate",nil)
            else list:scrollTo(to,true) end
        end
        local function wheel(_,delta)
            touched(list)
            wheeled=GetTime()
            local to=clamp(math.floor((list.wheelTo or list.offset)-delta*52+.5),0,list.limit)
            if list.wheelTo then list.wheelTo=to return end
            list:scrollTo(to)
            list.wheelTo=to
            viewport:SetScript("OnUpdate",follow)
        end
        viewport:SetScript("OnMouseWheel",wheel)
        list.rail:EnableMouseWheel(true)
        list.rail:SetScript("OnMouseWheel",wheel)
        track(list.thumb,function() touched(list) return list.offset end,function(start,_,dy)
            list:scrollTo(start+dy*list.limit/math.max(1,list.h-list.thumbH))
        end)
        self.scrolls[key]=list
    end
    list.paintRows=nil
    list:begin()
    list.w,list.h=w-12,h
    position(list.viewport,x,y,list.w,h)
    position(list.rail,x+w-7,y,7,h)
    list.viewport:Show()
    return list
end
function Surface:rows(items,step,draw)
    local start,stop
    self.paintRows=function()
        local first=math.floor(self.offset/step)+1
        local last=math.min(#items,math.ceil((self.offset+self.h)/step))
        if first==start and last==stop then return end
        start,stop=first,last
        -- A repaint from a scroll must not meet a half painted list: never yield here.
        local held=job
        if held then held.atomic=true end
        self:begin()
        for i=first,last do draw(items[i],(i-1)*step) end
        if held then held.atomic=nil end
    end
    self:finish(#items*step)
end
-- Rows of different heights in a list too long to keep drawn: item i lies from
-- tops[i] to tops[i+1]. Only what is in view is drawn, with a few rows around it.
local SPARE=3
function Surface:window(tops,draw)
    local n,from,to=#tops-1,nil,nil
    -- The first item that ends below y.
    local function at(y)
        local lo,hi=1,n
        while lo<hi do
            local mid=math.floor((lo+hi)/2)
            if tops[mid+1]>y then hi=mid else lo=mid+1 end
        end
        return lo
    end
    self.paintRows=function()
        local first,last=at(self.offset),math.min(n,at(self.offset+self.h))
        if from and first>=from and last<=to then return end
        from,to=math.max(1,first-SPARE),math.min(n,last+SPARE)
        local held=job
        if held then held.atomic=true end
        self:begin()
        for i=from,to do draw(i,tops[i]) end
        if held then held.atomic=nil end
    end
    self:finish(tops[n+1])
end
-- The height of a text wrapped to a width, without drawing it.
function Surface:textHeight(value,width,size)
    local t=self.ruler
    if not t then t=U.text(self.frame,0,0,1,1,"") t:Hide() self.ruler=t end
    U.font(t,size)
    t:SetWordWrap(true)
    t:SetWidth(width)
    t:SetHeight(0)
    t:SetText(value)
    return math.ceil(t:GetStringHeight())
end
-- Makes a box light up softly while the mouse is on it or on anything inside it.
-- "host" is the card around it, when that one takes the clicks and must stay dark.
function Surface:glow(b,host)
    if not b.lit then
        b.lit=F.ThemeManager.shape(b,"OVERLAY",1)
        b.lit:Hide()
        b:SetScript("OnEnter",enter)
    end
    local r,g,bl=U.rgb("cardHoverGlow")
    b.lit:SetColorTexture(r,g,bl,.055)
    b.glows=true
    if host then host.glows,host.hosts=nil,true else b:EnableMouse(true) end
    return b
end
function Surface:card(x,y,w,h,on,fn)
    local b=self:glow(self:box(x,y,w,h,on and "cardSelected" or "card"))
    b:SetScript("OnMouseUp",function(self,key)
        if key=="LeftButton" and self:IsMouseOver() then touched(self.surface) fn() end
    end)
    return b
end
function Surface:search(x,y,w,placeholder,value,change)
    self:box(x,y,w,M.inputH,"input")
    local mark=self:get("image",x+9,y+5,15,15)
    mark:SetTexture("Interface\\AddOns\\RaidManagerForever\\Media\\Symbols.tga")
    mark:SetTexCoord(.266,.484,.516,.734)
    mark:SetVertexColor(U.rgb("glyphMuted"))
    local e=self:get("field",x+30,y,w-58,M.inputH)
    if e:GetText()~=value then e:SetText(value) end
    e.last=e:GetText()
    local hint=self:label(x+30,y,w-36,M.inputH,placeholder,muted,12)
    hint:SetShown(value=="")
    e.change=function(v) hint:SetShown(v=="") change(v) end
    if value~="" then self:button(x+w-26,y,22,M.btnH,"×",function() e:SetText("") end,"nav") end
    return e
end

-- Dragging ----------------------------------------------------------------------
-- A card is picked up anywhere but on its buttons and put on a target of the page.
-- What is carried is plain data (names and ids), never a frame: cards are pooled and a
-- long list draws only those in view. Data that arrives meanwhile is saved as usual, only
-- the redraw waits for the mouse button.
local PULL,EDGE,SPEED=5,34,460
local pressed,mover
-- A place to put things on, unseen until something is carried.
H.kinds.target=function(parent)
    local t=CreateFrame("Frame",nil,parent)
    t.fill=F.ThemeManager.shape(t,"ARTWORK")
    t.ring=F.ThemeManager.shape(t,"OVERLAY",0,true)
    t.label=U.text(t,0,0,1,1,"",nil,"CENTER")
    return t
end
-- "over": nil unseen, false offered, true under the mouse.
local function markTarget(t,over)
    local spec=t.spec
    F.ThemeManager.fit(t)
    t.fill:SetShown(over or false)
    t.ring:SetShown(over~=nil)
    t.label:SetShown(over and spec.label and true or false)
    if over==nil then return end
    local r,g,b=U.rgb(spec.danger and "dangerBorder" or "cardSelectedBorder")
    t.ring:SetColorTexture(r,g,b,over and 1 or .4)
    if not over then return end
    if spec.danger then r,g,b=U.rgb("dangerBg") end
    t.fill:SetColorTexture(r,g,b,spec.danger and .86 or .16)
    U.tint(t.label,spec.danger and "dangerText" or gold)
end
-- spec: accepts(item), drop(item), and for a removal danger and label.
-- "above" lifts it over the lists of a page.
function Surface:target(x,y,w,h,spec,above)
    local t=self:get("target",x,y,w,h)
    t:SetFrameLevel(self.frame:GetFrameLevel()+(above and 14 or 4))
    t.spec=spec
    t.label:ClearAllPoints()
    U.place(t.label,6,h/2-16,w-12,32)
    U.font(t.label,M.fontLg,true)
    t.label:SetText(spec.label or "")
    markTarget(t)
    return t
end
-- item: what the page wants back, plus paint(surface,w,h) for the copy under the mouse.
function Surface:grab(b,item)
    b.grab=item
    b:SetScript("OnMouseDown",H.press)
end
local function eachTarget(fn)
    local function scan(s) for i=1,s.used.target or 0 do fn(s.pool.target[i],s) end end
    scan(H.body)
    for _,list in pairs(H.body.scrolls or {}) do if list.viewport:IsVisible() then scan(list) end end
end
-- Ends it without putting anything anywhere; the redraw that waited comes last.
local function letGo(drop)
    local item,target=carry,carry and carry.target
    carry,pressed=nil,nil
    if mover then mover:Hide() end
    if not item then return false end
    H.ghost.frame:Hide()
    eachTarget(function(t) markTarget(t) end)
    if drop and target then target.drop(item.data) end
    if item.redraw and H.win:IsShown() then H.redraw() end
    return true
end
function H.cancelDrag() return letGo() end
function H.dragged() return carry and carry.data end
local function lift()
    local p=pressed
    carry={data=p.item,dx=p.dx,dy=p.dy}
    GameTooltip:Hide()
    resting=nil
    light(nil)
    if not H.ghost then H.ghost=H.surface(H.win,0,0,1,1,90) end
    local ghost=H.ghost
    ghost.frame:SetScale(H.body.frame:GetScale())
    ghost.frame:SetSize(p.w,p.h)
    ghost:begin()
    p.item.paint(ghost,p.w,p.h)
    ghost.frame:Show()
    eachTarget(function(t) if t.spec.accepts(carry.data) then markTarget(t,false) end end)
end
-- Near the edge of a list that has targets the list moves, the faster the nearer.
local function pullLists(x,y,dt)
    for _,list in pairs(H.body.scrolls or {}) do
        local v=list.viewport
        if (list.used.target or 0)>0 and v:IsVisible() and (list.limit or 0)>0 then
            local k=v:GetEffectiveScale()
            local left,top=(v:GetLeft() or 0)*k,(v:GetTop() or 0)*k
            local bottom,edge=top-list.h*k,EDGE*k
            local depth=0
            if x>=left and x<=left+list.w*k then
                if y>top-edge and y<top+edge then depth=-math.min(1,(y-top+edge)/edge)
                elseif y<bottom+edge and y>bottom-edge then depth=math.min(1,(bottom+edge-y)/edge) end
            end
            -- A slow pull moves less than a pixel a frame: the rest is kept for the next one.
            carry.rest=depth~=0 and (carry.rest or 0)+depth*SPEED*dt or 0
            local whole=carry.rest<0 and math.ceil(carry.rest) or math.floor(carry.rest)
            if whole~=0 then
                carry.rest=carry.rest-whole
                list:scrollTo(list.offset+whole)
            end
        end
    end
end
local function aim()
    local found
    eachTarget(function(t,s)
        if not found and t:IsMouseOver() and (not s.viewport or s.viewport:IsMouseOver())
            and t.spec.accepts(carry.data) then found=t.spec end
    end)
    if found==carry.target then return end
    carry.target=found
    eachTarget(function(t)
        if t.spec.accepts(carry.data) then markTarget(t,t.spec==found) end
    end)
end
local function follow(_,dt)
    local x,y=GetCursorPosition()
    if not IsMouseButtonDown("LeftButton") then
        if carry then aim() end
        letGo(true)
        return
    end
    if not carry then
        if math.abs(x-pressed.x)<PULL and math.abs(y-pressed.y)<PULL then return end
        lift()
    end
    local f=H.ghost.frame
    local k=f:GetEffectiveScale()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/k-carry.dx,y/k+carry.dy)
    pullLists(x,y,dt or 0)
    aim()
end
-- The mouse goes down on a card or on a name written on it.
function H.press(b,key)
    if key~="LeftButton" or carry then return end
    touched(b.surface)
    local card=under(b.surface)
    if not card or not card.grab then return end
    local x,y=GetCursorPosition()
    local k=card:GetEffectiveScale()
    local w,h=math.min(card.rect.w,250),card.grab.h or card.rect.h
    pressed={item=card.grab,x=x,y=y,w=w,h=h,
        dx=clamp(x/k-(card:GetLeft() or 0),8,w-8),dy=clamp((card:GetTop() or 0)-y/k,6,h-6)}
    if not mover then
        mover=CreateFrame("Frame",nil,H.win)
        mover:Hide()
        mover:SetScript("OnUpdate",follow)
        -- The window was closed under the hand.
        mover:SetScript("OnHide",function() letGo() end)
    end
    mover:Show()
end

local function paint(section,filtering)
    local body=H.body
    -- A filter keeps the edit boxes, and with them the focus.
    body.filtering=filtering
    body:begin()
    body.filtering=nil
    if section==1 then return end
    H.builders[section](body)
    if not filtering then return end
    -- begin() spared these; drop the ones not drawn again.
    for kind,pool in pairs(body.pool) do
        if kind=="field" or H.kinds[kind] then
            for i=(body.used[kind] or 0)+1,#pool do pool[i]:Hide() end
        end
    end
end
-- A page not yet on screen appears in portions. Redrawing a finished one stays
-- within the frame, so nothing blinks.
function H.redraw(filtering)
    if H.warming then return end
    if carry then carry.redraw=true return end
    if job and coroutine.running()==job.co then return end
    local old,section=job,H.section
    job=nil
    local restarts=0
    if old and old.section==section then
        restarts,filtering=old.restarts+1,filtering or old.filtering
    end
    -- Updates that keep coming would otherwise never let the page finish.
    if section==1 or not debugprofilestop or not H.win:IsShown()
        or H.drawn==section and not old or restarts>=RESTARTS then
        paint(section,filtering)
        H.drawn=section
        return
    end
    H.drawn=nil
    job={section=section,filtering=filtering,restarts=restarts,
        co=coroutine.create(function() paint(section,filtering) end)}
    if H.opening then
        -- The frame that opens the window draws its shell only. What the page
        -- showed last time must not stay in view until the next one.
        H.body:begin()
        later(job)
    else
        run(job,BUDGET)
    end
end
-- Showing the window: the page starts a frame after the shell.
function H.open(section)
    H.opening=true
    H.go(section)
    H.opening=nil
end
-- Draws the shell of a window nobody sees yet, and leaves the page alone.
function H.warm()
    H.warming=true
    H.draw()
    H.warming=nil
end
function H.filter() H.redraw(true) end
-- A dialog that changed something temporary undoes it here.
local function dialogClosed()
    local undo=H.onClose
    H.onClose=nil
    if undo then undo() end
end
-- A small window on top of an open dialog, which stays as it is underneath.
function H.closePopup()
    if not H.veil or not H.veil.frame:IsShown() then return end
    H.popupWindow:begin()
    H.veil:begin()
    H.veil.frame:Hide()
    return true
end
function H.popup(w,h,title)
    H.cancelDrag()
    if not H.veil then
        H.veil=H.surface(H.overlay.frame,0,0,H.width(),H.h,40)
        H.popupWindow=H.surface(H.veil.frame,0,0,1,1,10)
    end
    local s,m=H.veil,H.popupWindow
    s.frame:SetSize(H.width(),H.h)
    s:begin()
    s.frame:Show()
    local shade=s:button(0,0,H.width(),H.h,"",H.closePopup,"shade")
    shade:SetAlpha(.6)
    -- The wheel must not scroll what is underneath.
    shade:EnableMouseWheel(true)
    shade:SetScript("OnMouseWheel",function() end)
    m:begin()
    m.frame:ClearAllPoints()
    U.place(m.frame,(H.w-w)/2,(H.h-h)/2,w,h)
    m.frame:EnableMouse(true)
    U.style(m.frame,"modal")
    m:label(18,8,w-65,32,title,gold,15,true)
    m:button(w-40,8,30,30,"",H.closePopup,"plain",13)
    return m
end
function H.close()
    H.closePopup()
    dialogClosed()
    H.modalID=(H.modalID or 0)+1
    H.overlay.frame:Hide()
    H.dialog:begin()
    H.overlay:begin()
    -- Data that arrived under the dialog is drawn now.
    if H.stale then H.stale=nil F.guild.refresh() end
end
-- The open dropdown of Settings, by key. A dialog, another tab or Escape closes it.
local openList
local function closeList()
    if not openList then return end
    openList=nil
    if H.section==7 then H.redraw() end
    return true
end
H.closers[#H.closers+1]=closeList
-- The look of the recipe filters: a button with the choice, under it the list.
-- "items" are {label,on,pick,face}; "up" opens the list above, for a dropdown low on a page. Draw it after what it has to cover.
function H.dropdown(s,key,x,y,w,label,items,face,up)
    local current=s:button(x,y,w,M.inputH,label,function()
        openList=openList~=key and key or nil
        H.redraw()
    end,"dark",nil,true,M.fontSm)
    U.font(current.label,M.fontSm,false,face)
    current.label:SetWidth(w-28)
    H.symbol(current,11,w-16,7,10,gold)
    if openList~=key then return end
    -- A click anywhere else on the page closes the list.
    local catcher=s:box(0,0,s.w,1000,"chromeless")
    catcher:EnableMouse(true)
    catcher:SetScript("OnMouseUp",closeList)
    local full=#items*24+8
    local height=math.min(full,10*24+8)
    local list=s:scroll(key.."menu",x,up and math.max(0,y-height-2) or y+M.inputH+2,w,height)
    -- Above what follows it on the same page.
    if not list.raised then
        list.raised=true
        local level=s.frame:GetFrameLevel()+16
        list.viewport:SetFrameLevel(level)
        list.frame:SetFrameLevel(level+1)
        list.rail:SetFrameLevel(level+6)
    end
    list:box(0,0,list.w,full,"popup"):EnableMouse(true)
    for i,item in ipairs(items) do
        local b=list:button(4,4+(i-1)*24,list.w-8,22,item.label,function()
            openList=nil
            item.pick()
            H.redraw()
        end,item.on and "on" or "nav",nil,true,M.fontSm)
        U.font(b.label,M.fontSm,false,item.face)
    end
    list:finish(full)
end
function H.modal(w,h,title,anchorX,anchorY)
    H.cancelDrag()
    H.closePopup()
    dialogClosed()
    closeList()
    H.modalID=(H.modalID or 0)+1
    local s=H.overlay
    s:begin()
    s.frame:Show()
    s:button(0,0,H.width(),H.h,"",H.close,"shade"):SetAlpha(.74)
    local m=H.dialog
    m:begin()
    m.frame:ClearAllPoints()
    m.frame:SetScale(1)
    U.place(m.frame,anchorX or (H.w-w)/2,anchorY or (H.h-h)/2,w,h)
    m.frame:EnableMouse(true)
    U.style(m.frame,"modal")
    m:label(18,8,w-65,32,title,gold,15,true)
    m:button(w-40,8,30,30,"",H.close,"plain",13)
    return m
end
-- Optional tabs by section number. Both switches are local and on by default.
local optionalTabs={[4]="PROFS",[5]="BANK",[6]="DEBTS",[8]="LFG"}
function H.tabShown(i)
    local settings=F.guild.settings
    local hidden=settings and settings.hiddenTabs
    return not (hidden and optionalTabs[i] and hidden[optionalTabs[i]])
end
local function hideTip() GameTooltip:Hide() end
-- Above the control, so the tooltip never covers the label it explains.
local function hint(widget,title,body)
    widget.enter=title and function()
        GameTooltip:SetOwner(widget,"ANCHOR_TOPLEFT")
        GameTooltip:SetText(title,1,.82,0)
        GameTooltip:AddLine(body,1,1,1,true)
        GameTooltip:Show()
    end or nil
    widget:SetScript("OnLeave",hideTip)
end
-- A caption that does nothing on click but still explains itself on hover.
local function caption(s,x,y,w,h,value,tint,size,title,body)
    local b=s:button(x,y,w,h,value,nil,{"nav",tint},nil,true,size)
    H.still(b)
    b:EnableMouse(true)
    hint(b,title,body)
    return b
end
local function checkbox(s,x,y,on,fn,title,body)
    local box=s:button(x,y,18,18,"",fn,on and {"checked","checkMark"} or {"check",white})
    if on then symbol(box,15,1,1,16,"checkMark") end
    hint(box,title,body)
    return box
end
-- A checkbox with a clickable label; both show the same tooltip.
local function option(s,x,y,w,label,on,fn,body)
    local title=T(label)
    checkbox(s,x,y+1,on,fn,title,body)
    hint(s:button(x+18,y,w-18,20,title,fn,{"nav",white},nil,true),title,body)
end
local function heading(s,x,y,w,value)
    s:label(x,y,w,16,T(value),gold,M.fontMd,true)
end
local function wrapped(s,x,y,w,value,align)
    local line=s:label(x,y,w,0,value,muted,M.fontSm,false,align)
    line:SetWordWrap(true)
    line:SetHeight(0)
    local h=math.max(14,math.ceil(line:GetStringHeight()))
    line:SetHeight(h)
    return h
end
local tabNames={[4]="Professions",[5]="Bank",[6]="Usury",[8]="Looking for Group"}
local function tabSettings(s,y,w,rowWidth)
    local G=F.guild
    local first,second=170,math.min(330,rowWidth-130)
    heading(s,0,y,first-10,"Tabs")
    caption(s,first-10,y,second-first,16,T("Show tab"),muted,M.fontSm,T("Show tab"),T("tip_col_show"))
    caption(s,second-10,y,140,16,T("Data exchange"),muted,M.fontSm,T("Data exchange"),T("tip_col_data"))
    y=y+18
    for _,section in ipairs({4,5,6,8}) do
        local title,d=tabNames[section],optionalTabs[section]
        local shown,shares=H.tabShown(section),G.shares(d)
        local showTip,dataTip=T("tip_show_"..d),T("tip_data_"..d)
        caption(s,-10,y,first-8,20,T(title),white,M.fontMd,T(title),
            T("Show tab")..". "..showTip.."\n\n"..T("Data exchange")..". "..dataTip)
        checkbox(s,first,y+1,shown,function()
            G.settings.hiddenTabs=G.settings.hiddenTabs or {}
            G.settings.hiddenTabs[d]=shown or nil
            -- A hidden tab takes its notification icons with it.
            G.refresh()
            F.lfg.refresh()
            H.draw()
        end,T("Show tab")..": "..T(title),showTip)
        checkbox(s,second,y+1,shares,function()
            G.setShares(d,not shares)
            H.draw()
        end,T("Data exchange")..": "..T(title),dataTip)
        y=y+21
    end
    return y+2+wrapped(s,0,y+2,rowWidth,T("Show tab: the menu entry. Data exchange: send and receive guild data. Saved data is never deleted."))
end
-- A volume bar dragged or clicked in steps.
H.kinds.volume=function(parent)
    local f=CreateFrame("Frame",nil,parent)
    local function part(variant)
        local p=CreateFrame("Frame",nil,f)
        U.style(p,variant)
        return p
    end
    local rail,fill,thumb=part("input"),part("on"),part("checked")
    function f:set(v)
        local w,N=self:GetWidth(),F.notify
        local at=(v-N.volumeStep)/(N.volumeMax-N.volumeStep)*(w-12)
        self.value=v
        U.place(rail,0,6,w,6)
        fill:ClearAllPoints()
        U.place(fill,0,6,at+6,6)
        thumb:ClearAllPoints()
        U.place(thumb,at,0,12,18)
        if self.number then self.number:SetText(v.."%") end
    end
    -- The step under the mouse.
    local function read(self)
        local N=F.notify
        local x=GetCursorPosition()/self:GetEffectiveScale()-(self:GetLeft() or 0)
        local part=math.max(0,math.min(1,(x-6)/(self:GetWidth()-12)))
        local steps=(N.volumeMax-N.volumeStep)/N.volumeStep
        self:set(N.volumeStep+math.floor(part*steps+.5)*N.volumeStep)
    end
    local function stop(self)
        if not self.dragging then return end
        self.dragging=nil
        self:SetScript("OnUpdate",nil)
        if self.done then self.done(self.value) end
    end
    f:EnableMouse(true)
    f:SetScript("OnMouseDown",function(self,key)
        if key~="LeftButton" then return end
        self.dragging=true
        read(self)
        self:SetScript("OnUpdate",read)
    end)
    f:SetScript("OnMouseUp",stop)
    f:SetScript("OnHide",stop)
    return f
end
-- A wide page has the block to the right of the switches, with the sounds side by
-- side; a narrow one below them, one sound a line. Returns where it ends; the dropdowns
-- are drawn by the caller after the whole page.
local SOUND_AT,SOUND_WIDE=270,1140
local function soundSettings(s,y,w,lists)
    local N=F.notify
    local beside=w>=SOUND_WIDE
    local x0,width=beside and SOUND_AT or 0,beside and w-SOUND_AT or w
    if not beside then
        heading(s,0,y,w,"Notification sounds")
        y=y+19
    end
    local on=N.soundOn()
    option(s,x0,y,260,"Play a sound with the icon",on,function()
        N.setSoundOn(not on)
        H.redraw()
    end,T("tip_sound"))
    if not on then return y+24 end
    local function volume(x,at)
        s:label(x,at,110,18,T("Sound volume"),white,M.fontSm)
        local bar=s:get("volume",x+114,at,120,18)
        bar.number=s:label(x+240,at,44,18,"",muted,M.fontSm)
        bar.done=function(v)
            N.setVolume(v)
            N.play(N.pick(N.groups[1].key))
        end
        bar:set(N.volume())
    end
    -- One sound: its choice and a button to hear it.
    local function choice(g,x,at,size)
        local chosen=N.pick(g.key)
        local items,label={},T("No sound")
        items[1]={label=label,on=chosen=="",pick=function() N.setPick(g.key,"") end}
        for _,sound in ipairs(N.sounds) do
            local id,name=sound[1],T(sound[2])
            if id==chosen then label=name end
            items[#items+1]={label=name,on=id==chosen,pick=function() N.setPick(g.key,id) N.play(id) end}
        end
        lists[#lists+1]=function() H.dropdown(s,"sound"..g.key,x,at,size,label,items,nil,true) end
        s:button(x+size+6,at,82,M.inputH,T("Listen"),function() N.play(N.pick(g.key)) end,"plain",nil,false,M.fontSm)
    end
    y=y+24
    if beside then
        volume(x0+280,y-23)
        local column=math.min(260,math.floor(width/#N.groups))
        for i,g in ipairs(N.groups) do
            local x=x0+(i-1)*column
            s:label(x,y,column-8,16,T(g.name),white,M.fontSm)
            choice(g,x,y+16,column-92)
        end
        return y+16+M.inputH
    end
    local x=math.min(150,w-270)
    for _,g in ipairs(N.groups) do
        s:label(0,y,x-6,M.inputH,T(g.name),white,M.fontSm)
        choice(g,x,y,170)
        y=y+M.inputH+6
    end
    volume(0,y)
    return y+24
end
-- The label at `at`, the dropdown at `x`. The caller draws the dropdown after the whole page.
local function animationSettings(s,at,x,y,size,lists)
    local N=F.notify
    local items,label={},""
    for _,style in ipairs(N.styles) do
        local id,name=style[1],T(style[2])
        local on=id==N.style()
        if on then label=name end
        items[#items+1]={label=name,on=on,pick=function() N.setStyle(id) N.demo() end}
    end
    s:label(at,y,x-at-4,M.inputH,T("Icon animation"),white,M.fontSm)
    lists[#lists+1]=function() H.dropdown(s,"alertStyle",x,y,size,label,items,nil,true) end
    s:button(x+size+6,y,82,M.inputH,T("Preview"),N.demo,"plain",nil,false,M.fontSm)
end
local function chatCommands()
    local list={}
    for _,c in ipairs(F.commands) do
        if not c.dev or F.hasDevModule() then list[#list+1]=c end
    end
    return list,24+math.ceil(#list/2)*16
end
local function commandList(s,list,top,w)
    local rows=math.ceil(#list/2)
    local half=math.floor(w/2)
    s:box(0,top,w,1,"divider")
    s:label(0,top+5,w,18,T("Chat commands"),white,M.fontMd,true)
    for i,c in ipairs(list) do
        local x=(i>rows and half or 0)
        local row=top+24+((i-1)%rows)*16
        s:label(x,row,108,16,c[1]=="" and F.slash or F.slash.." "..c[1],gold,M.fontSm,true)
        s:label(x+112,row,half-116,16,T(c[2]),muted,M.fontSm)
    end
end
local function setScale(scale)
    local G=F.guild
    if G.settings.uiScale==scale then return end
    G.settings.uiScale=scale
    F.fitMain()
    H.redraw()
    F.refresh()
end
-- The addon cannot open a browser or send HTTP, so it only shows the link to copy.
-- The link carries the addon version and language, nothing about the player.
local REQUEST_SERVER="http://savantcloud.duckdns.org:8090"
-- Ctrl+C, or Cmd+C on a Mac, with no other modifier.
local function copyChord(key)
    return key=="C" and (IsControlKeyDown() or IsMetaKeyDown and IsMetaKeyDown())
        and not IsShiftKeyDown() and not IsAltKeyDown()
end
-- An addon may not write to the clipboard itself, so the text is offered selected.
local function copyWindow(title,note,value)
    local s=H.modal(460,212,title)
    if note then wrapped(s,18,46,424,note) end
    s:box(18,90,424,32,"input")
    local list=s:scroll("requestURL",26,96,416,20)
    local box=list.editor
    if not box then
        box=CreateFrame("EditBox",nil,list.frame)
        list.editor=box
        box:SetPoint("TOPLEFT",0,0)
        box:SetSize(list.w,20)
        box:SetAutoFocus(false)
        box:SetMaxLetters(0)
        U.font(box,M.fontMd)
        U.tint(box,"e2e8f0")
        box:SetScript("OnEscapePressed",H.close)
        box:SetScript("OnHide",function(self) self.copying=nil self:ClearFocus() end)
        box:SetScript("OnMouseUp",function(self) self:HighlightText() end)
        box:SetScript("OnTextChanged",function(self,user)
            if user then self:SetText(self.url) self:HighlightText() end
        end)
        -- The client copies on key down and a box hidden right then may copy nothing,
        -- so close on release. Ctrl may already be up by then.
        box:SetScript("OnKeyDown",function(self,key)
            if copyChord(key) then self.copying=true end
        end)
        box:SetScript("OnKeyUp",function(self,key)
            if key=="C" and self.copying then H.close() end
        end)
    end
    list:finish(20,0)
    box.copying=nil
    box.url=value
    box:SetText(value)
    box:SetFocus()
    box:HighlightText()
    s:label(18,128,424,20,T("Press Ctrl+C to copy, then the window closes"),muted,M.fontSm)
    s:button(332,164,110,M.btnLgH,T("Done"),H.close,"primary")
end
H.copyWindow=copyWindow
local function requestFeature()
    local get=C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    local version=get and get("RaidManagerForever","Version")
    copyWindow(T("Request Feature"),
        T("The addon cannot open a browser. Copy this link and open it in your browser to send an idea with screenshots."),
        REQUEST_SERVER.."/?"..(version and "v="..version.."&" or "").."lang="..F.language)
end
-- What the game's own menu would offer: invite, or ask to join someone already in a group.
local function inviteType(guid)
    if GetDisplayedInviteType then return GetDisplayedInviteType(guid) end
    if not IsInGroup() and guid and C_SocialQueue and C_SocialQueue.GetGroupForPlayer then
        local group,solo=C_SocialQueue.GetGroupForPlayer(guid)
        if group and not solo then return "REQUEST_INVITE" end
    end
    return "INVITE"
end
local function inMyGroup(name)
    local unit=H.unitOf(name)
    return unit and (UnitInParty and UnitInParty(unit) or UnitInRaid and UnitInRaid(unit)) and true or false
end
function H.playerMenu(owner,name)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    local guid,online
    if GetGuildRosterInfo then
        for i=1,GetNumGuildMembers() do
            local row={GetGuildRosterInfo(i)}
            if F.guild.name(row[1])==name then
                guid=F.readable(row[17]) and row[17] or nil
                online=F.readable(row[9]) and row[9] and true or false
                break
            end
        end
    end
    MenuUtil.CreateContextMenu(owner,function(_,menu)
        menu:CreateTitle(name)
        -- Someone outside the guild roster may well be online; an offline member is not.
        if name~=F.name and online~=false then
            if not inMyGroup(name) then
                if inviteType(guid)=="REQUEST_INVITE" then
                    menu:CreateButton(REQUEST_INVITE or "Request to Join Group",function() C_PartyInfo.RequestInviteFromUnit(name) end)
                else
                    menu:CreateButton(INVITE or "Invite",function() C_PartyInfo.InviteUnit(name) end)
                end
            end
            menu:CreateButton(WHISPER or "Whisper",function() H.whisper({name=name}) end)
        end
        menu:CreateButton(COPY_CHARACTER_NAME or "Copy Character Name",function()
            copyWindow(T("Copy Character Name"),nil,name)
        end)
    end)
end
-- The shortcut is an override binding: the game's saved bindings are never written.
-- hotkey: nil is the default (only while the game leaves it free), false is none,
-- a string is the player's choice, taken over from the game on purpose.
local DEFAULT_KEY="SHIFT-J"
local hotkeyButton,boundKey
local function gameBinding(key)
    local action=GetBindingAction and GetBindingAction(key) or ""
    if action=="" then return end
    return _G["BINDING_NAME_"..action] or action
end
local function keyName(key) return (key:gsub("SHIFT%-","Shift-"):gsub("CTRL%-","Ctrl-"):gsub("ALT%-","Alt-")) end
function F.hotkey()
    local key=RaidManagerForeverDB.hotkey
    if key==nil then return not gameBinding(DEFAULT_KEY) and DEFAULT_KEY or nil end
    return key or nil
end
function F.applyHotkey()
    if not SetOverrideBindingClick or InCombatLockdown() then return end
    local key=F.hotkey()
    -- Binding itself raises UPDATE_BINDINGS, so stop when nothing changes.
    if key==boundKey then return end
    if not hotkeyButton then
        hotkeyButton=CreateFrame("Button","RaidManagerForeverHotkey",UIParent)
        hotkeyButton:RegisterForClicks("AnyUp")
        hotkeyButton:SetScript("OnClick",function() F.toggle() end)
    end
    boundKey=key
    ClearOverrideBindings(hotkeyButton)
    if key then SetOverrideBindingClick(hotkeyButton,false,key,"RaidManagerForeverHotkey") end
end
local function setHotkey(key)
    RaidManagerForeverDB.hotkey=key
    F.applyHotkey()
end
local modifierKeys={LSHIFT=true,RSHIFT=true,LCTRL=true,RCTRL=true,LALT=true,RALT=true,LMETA=true,RMETA=true,UNKNOWN=true}
local function captureHotkey(pending)
    if InCombatLockdown() then F.say("Shortcuts cannot be changed in combat.") return end
    local s=H.modal(460,212,T("Open window shortcut"))
    local list=s:scroll("hotkey",26,48,416,20)
    local catcher=list.catcher
    if not catcher then
        catcher=CreateFrame("Frame",nil,list.frame)
        list.catcher=catcher
        catcher:SetAllPoints()
        catcher:RegisterEvent("PLAYER_REGEN_DISABLED")
        -- A frame that holds the keyboard must not stay up in a fight.
        catcher:SetScript("OnEvent",function(self) if self:IsVisible() then H.close() end end)
    end
    catcher:EnableKeyboard(true)
    list:finish(20,0)
    local text=pending and T("%s is used by the game: %s. The addon takes it over while it is assigned here.")
        :format(keyName(pending),gameBinding(pending))
        or T("Press the key combination. Escape cancels.")
    wrapped(s,18,76,424,text)
    if pending then
        s:button(18,164,200,M.btnLgH,T("Use it anyway"),function()
            setHotkey(pending) H.close() H.redraw()
        end,"primary")
    end
    s:button(332,164,110,M.btnLgH,T("Cancel"),H.close)
    catcher:SetScript("OnKeyDown",function(_,key)
        if key=="ESCAPE" then H.close() return end
        if modifierKeys[key] then return end
        key=(IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")..key
        if gameBinding(key) then
            captureHotkey(key)
        else
            setHotkey(key) H.close() H.redraw()
        end
    end)
end
-- The scrollable part of Settings. Returns the height it needs.
function H.setLanguage(lang)
    if F.language==lang then return end
    F.language,RaidManagerForeverDB.language=lang,lang
    F.relabel()
    H.draw()
    F.refresh()
    if F.shop then F.shop.refresh() end
end
local function settingsPage(s,view)
    local G=F.guild
    local L=F.Loot
    local w=s.w
    local y=0
    heading(s,0,y,w,"Interface language")
    local pick=math.min(164,math.floor((w-8)/2))
    for i,lang in ipairs({"uk","en"}) do
        s:button((i-1)*(pick+8),y+18,pick,M.btnH,i==1 and "Українська" or "English",function()
            H.setLanguage(lang)
        end,F.language==lang and "on" or "plain")
    end
    s:button(w-150,y+18,150,M.btnH,T("Show guide"),function() F.guide.open() end,"soft")
    y=y+48
    local themesAt
    if F.ThemeManager.allowSwitch then
        heading(s,0,y,w,"Appearance")
        themesAt=y+18
        s:button(248,themesAt,150,M.inputH,T("Theme editor"),F.themeEditor.open,"soft")
        y=y+48
    end
    heading(s,0,y,w,"UI Scale")
    local reset=112
    local step=math.min(44,math.floor((w-reset-38)/11))
    for scale=65,115,5 do
        s:button((scale-65)/5*(step+3),y+18,step,M.btnH,scale.."%",function() setScale(scale) end,
            G.settings.uiScale==scale and "on" or "plain")
    end
    s:button(11*step+38,y+18,reset,M.btnH,T("Reset to 85%"),function() setScale(85) end,"plain",nil,false,M.fontSm)
    y=y+50

    heading(s,0,y,w,"Text size")
    for i,size in ipairs({{"small","Small"},{"normal","Normal"},{"big","Big"}}) do
        s:button((i-1)*118,y+18,110,M.btnH,T(size[2]),function() F.ThemeManager.setTextSize(size[1]) end,
            (G.settings.textSize or "normal")==size[1] and "on" or "plain")
    end
    y=y+50

    heading(s,0,y,w,"Font")
    local faces,chosen=U.faces,U.faces[1]
    for _,f in ipairs(faces) do if f.key==F.ThemeManager.face then chosen=f end end
    -- Every name is written in its own face.
    local drop,top=240,y+18
    local items={}
    for i,f in ipairs(faces) do
        items[i]={label=f.name,face=f.key,on=f==chosen,pick=function() F.ThemeManager.setFace(f.key) end}
    end
    y=y+50
    local function dropdowns()
        H.dropdown(s,"font",0,top,drop,chosen.name,items,chosen.key)
        -- Last: it lies over the font dropdown when open.
        if themesAt then F.themeEditor.dropdown(s,0,themesAt,240) end
    end

    heading(s,0,y,w,"Open window shortcut")
    local key=F.hotkey()
    s:button(0,y+18,164,M.btnH,key and keyName(key) or T("Not set"),function() captureHotkey() end,key and "on" or "plain")
    if key then
        s:button(172,y+18,112,M.btnH,T("Clear"),function() setHotkey(false) H.redraw() end)
    end
    local side=F.nav.mouse()
    option(s,300,y+19,math.min(270,w-300),"Mouse side buttons: back / forward",side,function()
        RaidManagerForeverDB.mouseNav=not side
        H.redraw()
    end,T("tip_mousenav"))
    y=y+50

    if G.active() and G.key then
        heading(s,0,y,w,"Main character")
        local main=G.mainName()
        if main==F.name then
            s:label(0,y+18,w,M.btnH,T("This character is your main."),white,12)
        else
            s:button(0,y+18,260,M.btnH,T("Make this character main"),function() G.makeMain() H.redraw() end)
            s:label(272,y+18,w-272,M.btnH,T("Main: %s"):format(H.nick(main)),muted,12)
        end
        y=y+48
        y=y+wrapped(s,0,y,w,T("The cards of your other characters in this guild name your main."))+8
    end

    if G.active() and G.key then y=y+H.teamSettings(s,y,w) end

    -- A wide page keeps Error Logs beside the lower sections, a narrow one below them.
    local errorWidth,errorHeight=250,56
    local beside=w>=720
    local left=beside and w-errorWidth-16 or w
    local rules={}
    local function rule()
        rules[#rules+1]=y
        y=y+8
    end
    rule()
    local switches=y
    local auto=G.settings.autoUpdate~=false
    option(s,0,y,230,"Auto Sync",auto,function()
        G.settings.autoUpdate=not auto H.draw()
    end,T("tip_autosync"))
    y=y+22
    local alerts=G.settings.lfgAlert~=false
    option(s,0,y,230,"lfg_alert",alerts,function()
        G.settings.lfgAlert=not alerts
        F.lfg.refresh()
        H.draw()
    end,T("tip_lfg_alert"))
    y=y+26
    local quickAuto=F.quick.auto()
    option(s,0,y,230,"Show quick panel in raid",quickAuto,function()
        F.quick.setAuto(not quickAuto)
        H.draw()
    end,T("tip_quickraid"))
    y=y+26
    local soundLists={}
    if w>=SOUND_WIDE then y=math.max(y,soundSettings(s,switches,w,soundLists)+6)
    else rule() y=soundSettings(s,y,w,soundLists) end
    -- A very wide page has room for it at the end of the sound block's first line.
    if w>=1140 then animationSettings(s,838,924,switches-2,132,soundLists)
    else
        local x=math.min(150,w-270)
        animationSettings(s,0,x,y,170,soundLists)
        y=y+M.inputH+4
    end
    if F.flb.available() then
        rule()
        heading(s,0,y,left,"Forever Leveling BiS")
        y=y+19
        local badges=RaidManagerForeverDB.flbBadges~=false
        option(s,0,y,left-30,"flb_show_badges",badges,function()
            RaidManagerForeverDB.flbBadges=not badges
            H.redraw()
            F.refresh()
        end,T("tip_flb_badges"))
        y=y+22
        local follow=F.flbsync.enabled()
        option(s,0,y,left-30,"flb_auto",follow,function()
            F.flbsync.setEnabled(not follow)
            H.redraw()
        end,T("tip_flb_auto"))
        y=y+24
    end
    rule()
    y=tabSettings(s,y,w,left)
    H.responsesAt=nil
    if H.configShown then
        y=y+6
        rule()
        H.responsesAt=y
        heading(s,0,y,left,"Response buttons")
        y=y+19
        for i=2,3 do
            option(s,(i-2)*170,y,150,L.labels[i],L.enabled(L.options.responses,i),function()
                L.toggleResponse(i)
                H.redraw()
            end,T("tip_response_"..i))
        end
        y=y+22
        y=y+wrapped(s,0,y,left,T("Applied to new votes. Need and Pass stay visible."))
    end

    local commands,commandsHeight=chatCommands()
    local top=math.max(y+8+(beside and 0 or errorHeight+8),view-commandsHeight)
    local errorTop=top-errorHeight-8
    for _,at in ipairs(rules) do
        -- Stop short of the Error Logs block where the two share a height.
        s:box(0,at,at>=errorTop-4 and left or w,1,"divider")
    end
    if H.errorRow then H.errorRow(s,w-errorWidth,errorTop,errorWidth) end
    commandList(s,commands,top,w)
    -- Drawn after the page, so an open list covers what follows it.
    -- The lowest first, so that an upper list lies over the buttons under it.
    for i=#soundLists,1,-1 do soundLists[i]() end
    dropdowns()
    return top+commandsHeight
end
-- A scrolled page that takes the bar's width only when it needs one. It remembers
-- the answer, since a pass thrown away would show up and vanish on a sliced page.
local overflows={}
function H.fitted(s,key,top,view,draw,guess)
    local over=overflows[key]
    if over==nil then over=guess or false end
    local function pass()
        local page=s:scroll(key,0,top,over and s.w or s.w+12,view)
        return page,draw(page)
    end
    local page,height=pass()
    if (height>view)~=over then
        over=not over
        page,height=pass()
        -- Fits only beside the bar: keep the bar.
        if not over and height>view then over=true page,height=pass() end
    end
    overflows[key]=over
    return page,height
end
local managing,toTop=false,false
H.onOpen[7]=function() managing,toTop,openList=false,true,nil end
H.places[7]={
    save=function() return {managing=managing,themes=F.themeEditor.shown} end,
    load=function(p) managing,toTop,F.themeEditor.shown=p.managing,false,p.themes end,
}
-- /rmf lootsettings: straight to the response buttons, or why they are not there.
function H.lootSettings()
    if F.deferred(H.lootSettings) then return end
    F.openSettings()
    if F.Loot.canConfigure() then
        H.flush()
        if H.responsesAt then H.body.scrolls.settings:scrollTo(H.responsesAt-8) end
    else F.say("Response buttons are set by the raid leader while in a raid.") end
end
H.builders[7]=function(s)
    if F.themeEditor.shown and F.ThemeManager.allowSwitch then return F.themeEditor.draw(s) end
    local G=F.guild
    H.configShown=F.Loot.canConfigure()
    -- Request Feature holds the top right corner, officer buttons stand left of it.
    s:button(s.w-210,0,210,33,T("Request Feature"),requestFeature,"soft")
    local officer=G.active() and G.admin(F.name)
    if officer then
        s:button(s.w-438,0,220,33,T(managing and "Settings" or "Manage permissions"),function()
            managing=not managing H.redraw()
        end,"soft")
        if managing then
            s:label(0,0,s.w-446,33,T("Manage permissions"),gold,17,true)
            return G.manage(s)
        end
        s:button(s.w-616,0,170,33,T("Add raid leader"),G.raidLeaders,"soft")
    end
    s:label(0,0,s.w-(officer and 624 or 218),32,T("Settings"),gold,M.fontLg,true)
    s:box(0,38,s.w,1,"divider")
    -- The title stays put, the rest scrolls. The bar takes width only when needed.
    local view=s.h-44
    local page,height=H.fitted(s,"settings",44,view,function(p) return settingsPage(p,view) end,true)
    page:finish(height,toTop and 0 or nil)
    toTop=false
end
local function setRoles(main)
    if F.guild.active() then
        if main then F.me.main=main F.spec.byHand() end
        F.me.off=H.off
        F.spec.show()
        F.guild.profile("PROFILE_UPD")
    else
        S.people[1].main,S.people[1].off=H.main,H.off
    end
    H.draw()
end
local rolePicker
function rolePicker()
    local s=H.modal(325,255,T("My role and offspec"),188,45)
    -- This window alone is a tenth smaller; its anchor is given in its own scale.
    s.frame:SetScale(.9)
    s.frame:ClearAllPoints()
    U.place(s.frame,188/.9,45/.9,325,255)
    local real=F.guild.active()
    s:label(16,46,150,20,T("Main role"),muted)
    if real then
        local auto=F.spec.auto()
        s:button(170,44,139,22,T("By talents"),function() F.spec.byTalents() H.draw() rolePicker() end,auto and "good" or "plain",nil,false,M.fontXs)
    end
    for i,r in ipairs(roles) do
        s:button(16+(i-1)*74,70,69,30,r,function()
            H.main=r
            if H.off==r then H.off=nil end
            setRoles(r) rolePicker()
        end,H.main==r and not (real and H.unsure) and "primary" or "plain"):SetEnabled(not real or F.spec.can(F.me.class,r))
    end
    s:label(16,113,290,20,T("Offspec"),muted)
    for i,r in ipairs({"—","TANK","RDD","MDD","HEAL"}) do
        s:button(16+(i-1)*59,138,54,30,r,function()
            if H.main==r then return end
            H.off=i>1 and r or nil
            setRoles() rolePicker()
        end,((not H.off and i==1) or H.off==r) and "good" or "plain"):SetEnabled(H.main~=r and (not real or F.spec.can(F.me.class,r)))
    end
    s:label(16,181,290,20,T("Note"),muted)
    local mine=F.guild.active() and F.me or S.people[1]
    local field=s:field(16,205,293,30,T("A few words about you"),mine.note,function(value)
        value=value:match("^%s*(.-)%s*$")
        if value==(mine.note or "") then return end
        mine.note=value~="" and value or nil
        -- Sending is delayed and merged, so typing does not flood the guild channel.
        if mine==F.me then F.guild.profile("PROFILE_UPD") end
        H.onClose=H.draw
    end)
    field:SetMaxLetters(60)
end
local function inspect()
    local s=H.modal(432,265,T("Wishlist").." (!FWL)   /   Vaelen Sunstrider")
    for i,name in ipairs({"Netherwind Crown","Crown of the Sleeping Beast","Neltharion's Tear","Signet of Eternal Roots"}) do
        s:badge(16,52+(i-1)*48,48,34,i<3 and "P1" or "P2",i<3 and gold or "info")
        s:label(75,52+(i-1)*48,338,34,"["..name.."]","itemName",13,true)
    end
end
function H.whisper(p)
    local util=ChatFrameUtil
    local box=util and util.ChooseBoxForSend and util.ChooseBoxForSend()
    if not box or not util.ActivateChat or not box.SetTellTarget then
        F.say("Chat edit box unavailable.")
        return
    end
    local active=util.GetActiveWindow and util.GetActiveWindow()
    for _,edit in pairs({active,box}) do
        if edit:IsShown() then
            local draft=edit:GetText()
            if not F.readable(draft) or draft~="" or edit.setText==1 then
                F.say("Finish your current chat draft first.")
                return
            end
        end
    end
    -- Forever names include spaces. SendTell reparses /w, and OnShow resets the channel.
    util.ActivateChat(box)
    box:SetText("")
    box:SetTellTarget(p.name)
    box:SetChatType("WHISPER")
    box:UpdateHeader()
end
local function drawChat()
    local s=H.dock
    s:begin()
    s.frame:SetShown(H.chat)
    H.chatLive=false
    if not H.chat then return end
    local w,h=s.w,s.h
    s:box(0,0,w,h,"dock")
    -- With a community the mode buttons take the place of the title.
    local switcher=F.chat.header(s,w)
    if s.frame.glyph then s.frame.glyph:SetShown(not switcher) end
    if not switcher then
        symbol(s.frame,7,14,13,17,"chatGuild")
        s:label(38,0,w-114,42,T("Guild chat"),"chatGuild",12,true)
    end
    if F.chat.live() then
        H.chatLive=true
        F.chat.draw(s)
        return
    end
    if not switcher then s:label(w-89,0,79,42,"!FWL  /  "..T("Demo"),muted,10,false,"RIGHT") end
    s:box(0,42,w,1,"divider")
    local y=52
    for i,id in ipairs({2,8,6}) do
        local stamp=({"19:42","19:45","19:48"})[i]
        local prefix=U.color("["..stamp.."]",muted).." "..H.name(S.people[id])..": "
        local message
        if i==2 then
            message=U.color("["..T("Updated Wishlist").."]",gold)
        else
            message=T(i==1 and "Kerchuk's group meets at 20:30. Savant's group raids tomorrow." or "Whisper me if you need flasks. There are lotuses in the guild bank.")
        end
        local line,link
        if i==2 then
            link=s:button(10,y,w-20,1,prefix..message,inspect,"nav")
            line=link.label
            line:SetJustifyH("LEFT")
            U.font(line,12)
        else
            line=s:label(12,y,w-24,0,prefix..message,"chatGuild",12)
        end
        line:SetWordWrap(true)
        line:SetJustifyV("TOP")
        line:SetHeight(0)
        local height=math.ceil(line:GetStringHeight())+2
        line:SetHeight(height)
        if link then link:SetHeight(height) end
        y=y+height+3
    end
    H.input=s:field(12,h-36,w-55,M.inputH,T("Write to /g..."),H.draft,function(v) H.draft=v end)
    s:button(w-37,h-36,M.btnH,M.btnH,"",H.demo,"good",14)
    H.input:SetScript("OnEnterPressed",function(self) self:ClearFocus() H.demo() end)
end
function H.demo()
    local s=H.modal(380,145,T("UI preview"))
    s:label(18,48,344,40,T("Demo data only. Nothing is sent or saved."),white,12):SetWordWrap(true)
    s:button(242,97,120,32,T("Done"),H.close,"on")
end
-- The outer window and chat splitter use independent, unscaled dimensions.
local function layout(w,h,c)
    local scale=(F.guild.settings.uiScale or 85)/100
    local maxW=math.max(980,math.floor((UIParent:GetWidth()-F.developerWidth()-20)/scale))
    local maxH=math.max(500,math.floor((UIParent:GetHeight()-20)/scale))
    if H.wide then
        H.w=clamp(math.floor(w+.5),760,maxW)
        H.h=clamp(math.floor(h+.5),500,maxH)
        return
    end
    H.w=clamp(math.floor(w+.5),980,maxW)
    H.h=clamp(math.floor(h+.5),500,maxH)
    H.chatW=clamp(math.floor(c+.5),190,math.min(380,H.w-760))
end
local function saveSize()
    if H.wide then RaidManagerForeverDB.board={width=H.w,height=H.h} return end
    RaidManagerForeverDB.layout={width=H.w,height=H.h,chat=H.chatW}
end
-- The roster board (Board.lua) takes the window over: no menu, no chat, a size and a place
-- of its own. Leaving it gives the window back as it was.
H.BOARD=10
local usual,boardSpot
-- A place on the screen, in units that do not depend on the window's scale.
local function spot()
    local point,relative,anchor,x,y=H.win:GetPoint(1)
    local scale=H.win:GetScale()
    return {point,relative,anchor,(x or 0)*scale,(y or 0)*scale}
end
local function putAt(at)
    local scale=H.win:GetScale()
    H.win:ClearAllPoints()
    H.win:SetPoint(at[1] or "CENTER",at[2] or UIParent,at[3] or at[1] or "CENTER",at[4]/scale,at[5]/scale)
end
local function widen(on)
    if on then
        if not H.wide then
            usual={w=H.w,h=H.h,at=spot()}
            H.wide=true
            putAt(boardSpot or {"CENTER",UIParent,"CENTER",0,0})
        end
        local saved=RaidManagerForeverDB.board
        saved=type(saved)=="table" and saved or {}
        local w,h=F.guild.board.size()
        layout(tonumber(saved.width) or w,tonumber(saved.height) or h)
    elseif H.wide then
        boardSpot=spot()
        H.wide=nil
        layout(usual.w,usual.h,H.chatW)
        putAt(usual.at)
    end
end
local function grip(kind)
    local handle=CreateFrame("Frame",nil,H.win)
    handle:SetFrameLevel(H.win:GetFrameLevel()+32)
    local mark=handle:CreateTexture(nil,"ARTWORK")
    local vertical=kind=="split" or kind=="right"
    mark:SetSize(vertical and 3 or 42,vertical and 42 or 3)
    mark:SetPoint("CENTER")
    if kind=="corner" then
        mark:SetSize(17,17)
        mark:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    end
    local function highlight(on)
        if kind=="corner" then mark:SetAlpha(on and 1 or .72)
        else
            local r,g,b=U.rgb(on and "resizeGripHot" or "resizeGrip")
            mark:SetColorTexture(r,g,b,on and 1 or .8)
        end
    end
    highlight(false)
    F.ThemeManager.onRestyle(function() highlight(handle:IsMouseOver()) end)
    handle:SetScript("OnEnter",function() highlight(true) end)
    handle:SetScript("OnLeave",function() highlight(false) end)
    track(handle,function()
        local win=H.win
        if kind~="split" and F.developerWidth()==0 then
            local x,y=win:GetLeft(),win:GetTop()
            win:ClearAllPoints()
            win:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x,y)
        end
        return {w=H.w,h=H.h,c=H.chatW}
    end,function(start,dx,dy)
        local w,h,c=H.w,H.h,H.chatW
        layout(start.w+((kind=="corner" or kind=="right") and dx or 0),
            start.h+((kind=="corner" or kind=="bottom") and dy or 0),
            start.c-(kind=="split" and dx or 0))
        if w~=H.w or h~=H.h or c~=H.chatW then H.draw() end
    end,saveSize)
    return handle
end
function H.width() return H.w or 1180 end

-- "restore" puts back what the page showed, before it is drawn. The history of the
-- pages (Nav.lua) asks H.places[section] for that: save() returns it, load(it) sets it,
-- gone(it) tells that the place no longer exists, title() names it.
function H.go(i,restore)
    F.nav.step(function()
        H.cancelDrag()
        if not H.tabShown(i) then i=1 end
        H.close()
        GameTooltip:Hide()
        H.section=i
        widen(i==H.BOARD)
        if H.onOpen[i] then H.onOpen[i]() end
        if restore then restore() end
        H.draw()
    end)
end
local waitNames={WISHLIST="Wishlist",ROSTERS="Rosters",BONUS="Roll bonus",EVENTS="Calendar",PROFS="Professions",
    BANK="Bank",DEBTS="Usury",LFG="Looking for Group",LOOT="Raid Loot"}
local function held(state) return state=="Queue" or state=="Paused" end
-- Says only what really is sent later: chat, invite requests and loot answers are not.
function H.syncTip(b)
    local G=F.guild
    local state=G.status()
    local fight,inside=InCombatLockdown(),IsInInstance()
    local known=fight or inside
    GameTooltip:SetOwner(b,"ANCHOR_BOTTOM")
    GameTooltip:SetText(T(state=="Queue" and "Messages in queue" or "Sync paused"),1,1,1)
    local function line(value,r,g,bl) GameTooltip:AddLine(value,r or .9,g or .9,bl or .9,true) end
    line(T(fight and inside and "The game blocks some addon functions while you are in an instance and in combat."
        or fight and "The game blocks some addon functions while you are in combat."
        or inside and "The game blocks some addon functions while you are in an instance."
        or "The game is blocking addon messages right now."))
    if state=="Queue" then
        local list=G.waiting()
        for i,d in ipairs(list) do list[i]=T(waitNames[d]) end
        if #list>0 then line(string.format(T("Waiting: %s"),table.concat(list,", ")),.96,.84,.5) end
        line(T(known and "It is sent automatically after you leave combat or the instance."
            or "It is sent automatically once the game allows it."))
        if not G.online then line(T("No guildmates online: it goes out when one appears.")) end
    else
        line(T(known and "Nothing is waiting. New changes are sent after you leave combat or the instance."
            or "Nothing is waiting. New changes are sent once the game allows it."))
    end
    line(T("Chat, invite requests and loot answers are not queued."),.58,.64,.72)
    if G.settings.autoUpdate==false then
        line(T("Auto Sync is off: press Sync afterwards to get other players' changes."),.58,.64,.72)
    end
    GameTooltip:Show()
end
function H.syncStatus()
    local b=H.indicator
    if not b then return end
    local state=F.guild.status()
    local paused=held(state)
    b:SetShown(state~=nil)
    b:EnableMouse(paused)
    U.font(b.label,M.fontMd)
    b.label:SetText(paused and "II    "..T(state=="Queue" and "In queue" or "Paused") or state and T(state) or "")
    -- A wider font than usual must not get its label cut.
    local wide=b.label.GetUnboundedStringWidth or b.label.GetStringWidth
    if paused and wide(b.label)>123 then U.font(b.label,M.fontSm) end
    if state=="Syncing" then
        b.elapsed=0
        b:SetScript("OnUpdate",function(self,delta)
            self.elapsed=self.elapsed+delta
            if self.glyph.SetRotation then self.glyph:SetRotation(-self.elapsed*5) end
        end)
        local t=symbol(b,0,9,7,16,gold)
        t:SetTexture("Interface\\Buttons\\UI-RefreshButton")
        t:SetTexCoord(0,1,0,1)
    else
        b:SetScript("OnUpdate",nil)
        -- A button that has never spun has no glyph yet.
        if b.glyph then b.glyph:Hide() end
    end
    if GameTooltip.IsOwned and GameTooltip:IsOwned(b) and GameTooltip:IsShown() then
        if paused then H.syncTip(b) else GameTooltip:Hide() end
    end
end
function H.guildRank()
    local b=H.rankBadge
    if not b then return end
    local G=F.guild
    local member=G.members[F.name]
    local rank=G.key and member and member.rankName
    b.label:SetText(rank or "")
    b:SetShown(rank and true or false)
end
function H.navTitle(i,title)
    local n=i==6 and F.usury.badge() or i==8 and F.lfg.count() or 0
    return T(title)..(n>0 and " "..U.color("("..n..")",gold) or "")
end
-- The number of open groups ends this row, so a long title gets smaller, not cut.
local function fitNav(b)
    local label=b.label
    for size=12,9,-1 do
        U.font(label,size)
        local wide=label.GetUnboundedStringWidth or label.GetStringWidth
        if wide(label)<=M.sidebarW-12-38-6 then return end
    end
end
function H.refreshNav()
    if H.usuryNav then H.usuryNav.label:SetText(H.navTitle(6,"Usury")) end
    if H.lfgNav then
        H.lfgNav.label:SetText(H.navTitle(8,"Looking for Group"))
        fitNav(H.lfgNav)
    end
end
-- The current guild; the addon name when there is none.
function H.title()
    local key=F.guild.key
    return key and key:match(":(.+)$") or "RaidManagerForever"
end
function H.draw()
    local G=F.guild
    local s,w,h=H.shell,H.w,H.h
    if not H.tabShown(H.section) then H.section=1 end
    if H.manualSync then H.manualSync:SetScript("OnUpdate",nil) H.manualSync=nil end
    if H.indicator then
        H.indicator:SetScript("OnUpdate",nil)
        if H.indicator.glyph and H.indicator.glyph.SetRotation then H.indicator.glyph:SetRotation(0) end
    end
    s:begin()
    H.rankBadge=nil
    H.win:SetSize(w,h)
    s.frame:SetSize(w,h)
    H.overlay.frame:SetSize(w,h)
    F.fitMain()
    if H.wide then
        H.indicator,H.usuryNav,H.lfgNav,H.quickButton,H.anchors=nil,nil,nil,nil,{}
        if H.betaTag then H.betaTag:Hide() H.betaTag=nil end
        H.titleShown=H.title()
        H.body.frame:SetScale(1)
        H.body.w,H.body.h=w,h
        position(H.body.frame,0,0,w,h)
        H.handles.split:Hide()
        position(H.handles.right,w-7,M.headerH,7,h-M.headerH-20)
        position(H.handles.bottom,1,h-7,w-21,7)
        position(H.handles.corner,w-20,h-20,20,20)
        s:box(0,0,w,h,"window")
        s:box(0,0,w,M.headerH,"header")
        F.nav.header(s)
        H.raids:Hide()
        H.dock.frame:Hide()
        H.chatLive=false
        H.body.frame:Show()
        H.redraw()
        if F.guide then F.guide.draw() end
        return
    end
    local split=w-(H.chat and H.chatW or 0)
    local left,top=M.sidebarW+10,46
    local cw,ch=split-left-10,h-54
    -- Rosters and Calendar read larger than the other tabs: draw them 5% smaller.
    -- The frame's offsets and size are in its own scaled units, hence the division.
    local zoom=(H.section==2 or H.section==3) and .95 or 1
    H.body.frame:SetScale(zoom)
    H.body.w,H.body.h=math.floor(cw/zoom),math.floor(ch/zoom)
    position(H.body.frame,left/zoom,top/zoom,H.body.w,H.body.h)
    position(H.raids,left,top,cw,ch)
    if F.resizeRaids then F.resizeRaids(cw,ch) end
    local chatTop=M.headerH
    H.dock.w,H.dock.h=H.chatW,h-chatTop
    position(H.dock.frame,split,chatTop,H.dock.w,H.dock.h)
    position(H.handles.split,split-5,chatTop,10,H.dock.h)
    H.handles.split:SetShown(H.chat)
    position(H.handles.right,w-7,chatTop,7,h-chatTop-20)
    position(H.handles.bottom,1,h-7,w-21,7)
    position(H.handles.corner,w-20,h-20,20,20)
    s:box(0,0,w,h,"window")
    s:box(0,0,w,M.headerH,"header")
    F.nav.header(s)
    -- Guild name and player plate are as wide as their text, measured on the widgets
    -- themselves: a ruler at another scale comes out short and the client cuts the
    -- name. The title is never cut: when a narrow header is full, the emblem before it
    -- goes first, then the rank, whose place the sync buttons take.
    local y=7
    local nameW=H.measure(F.name,M.fontMd,true)+2
    local rolesW=M.roleW+(H.off and M.roleW+8 or 0)
    local plateW=10+nameW+12+rolesW+8+15+8
    local titleX=111
    local active=G.active()
    local room=(active and w-530 or w-233)-8-titleX-16-plateW
    local title=H.title()
    H.titleShown=title
    local slide=0
    local heading=s:label(titleX,0,1000,M.headerH,title,gold,M.fontLg,true)
    -- No width of its own: the client cannot cut it, whatever the measurement says.
    heading:SetWidth(0)
    local titleW=H.wholeText(heading)
    if titleW<=room then s:button(76,7,24,M.btnH,"",nil,"primary",0)
    else
        room,titleX=room+titleX-76,76
        position(heading,titleX,0,1000,M.headerH)
        heading:SetWidth(0)
        if active and titleW>room then slide=148 room=room+slide end
        -- Only a name longer than the game allows gets here.
        for size=M.fontLg-1,9,-1 do
            if titleW<=room then break end
            U.font(heading,size,true)
            titleW=H.wholeText(heading)
        end
    end
    local px=titleX+titleW+16
    local player=s:button(px,y,plateW,M.btnH,H.nick(F.name,F.me.class),rolePicker,"plain",nil,true,M.fontMd)
    player.label:SetWidth(nameW)
    U.font(player.label,M.fontMd,true)
    symbol(player,11,plateW-23,4,15,muted)
    local rx=px+10+nameW+12
    s:button(rx,y+4,M.roleW,M.roleH,H.unsure and active and "?" or H.main,rolePicker,roleStyles[H.unsure and active and "off" or H.main],nil,false,M.fontXs,true)
    if H.off then s:button(rx+M.roleW+8,y+4,M.roleW,M.roleH,H.off,rolePicker,roleStyles.off,nil,false,M.fontXs,true) end
    -- What the guide can ring.
    local anchors={role={x=px,y=y,w=plateW,h=M.btnH}}
    H.anchors=anchors
    if G.active() then
        H.indicator=s:button(w-530+slide,y,131,M.btnH,"",nil,"soft",0,true)
        H.indicator.enter=function()
            if held(G.status()) then H.syncTip(H.indicator) end
        end
        H.indicator:SetScript("OnLeave",function() GameTooltip:Hide() end)
        H.syncStatus()
        if G.settings.autoUpdate==false then
            local function countdown(button)
                local due=math.max(0,math.ceil((G.syncDue or 0)-GetTime()))
                if button.due~=due then
                    button.due=due
                    button.label:SetText(T("Sync")..(due>0 and " ("..due..")" or ""))
                    button:SetEnabled(due==0)
                end
            end
            local sync=s:button(w-390+slide,y,118,M.btnH,T("Sync"),function()
                if G.sync() then countdown(H.manualSync) end
            end,"soft")
            H.manualSync=sync
            sync.due=nil
            sync:SetScript("OnUpdate",countdown)
            countdown(sync)
        end
        if slide==0 then
            H.rankBadge=s:button(w-263,y,140,M.btnH,"",nil,"plain",8,true)
            H.guildRank()
        end
        if G.invites then G.invites.header(s,w,y,px+plateW,slide) end
    else
        H.indicator=nil
        s:button(w-233,y,110,M.btnH,T(H.officer and "Officer" or "Raider"),function() H.officer=not H.officer H.draw() end,H.officer and "on" or "plain",8,true)
    end
    local quick=s:button(w-115,y,31,M.btnH,"",function() F.quick.toggle() end,"plain")
    quick.enter=function()
        GameTooltip:SetOwner(quick,"ANCHOR_BOTTOM")
        GameTooltip:SetText(T("Quick panel"))
        GameTooltip:Show()
    end
    quick:SetScript("OnLeave",function() GameTooltip:Hide() end)
    H.quickButton=quick
    H.gridMark(quick)
    s:button(w-80,y,31,M.btnH,"",function() H.chat=not H.chat H.draw() end,H.chat and "soft" or "plain",7)
    s:button(w-41,y,31,M.btnH,"",function() H.win:Hide() end,"plain",13)
    s:box(0,M.headerH,M.sidebarW,h-M.headerH,"sidebar")
    local navW=M.sidebarW-12
    local navY=48
    -- Pooled buttons get reused: a stale one must not receive the debt badge.
    H.usuryNav,H.lfgNav=nil,nil
    local function tab(i,title,icon)
        if not H.tabShown(i) then return end
        local b=s:button(6,navY,navW,M.btnLgH,H.navTitle(i,title),function() H.go(i) end,
            H.section==i and "tabActive" or "tab",icon,true,12)
        anchors[i]={x=6,y=navY,w=navW,h=M.btnLgH}
        navY=navY+34
        return b
    end
    tab(9,"Home","Home")
    for i,title in ipairs({"Raids & Wishlist","Rosters & Members","Calendar","Professions","Bank"}) do tab(i,title,i) end
    H.usuryNav=tab(6,"Usury","Coins")
    -- Cell 9 of the atlas is the magnifier.
    H.lfgNav=tab(8,"Looking for Group",9)
    -- A corner mark on that one button. Buttons are pooled, so the mark of the
    -- button that carried it last draw is hidden first.
    if H.betaTag then H.betaTag:Hide() H.betaTag=nil end
    local lfg=H.lfgNav
    if lfg then
        if not lfg.beta then
            lfg.beta=U.text(lfg,navW-35,1,32,11,"beta",nil,"RIGHT")
            U.font(lfg.beta,9)
        end
        fitNav(lfg)
        U.tint(lfg.beta,gold)
        lfg.beta:Show()
        H.betaTag=lfg.beta
    end
    if G.active() and G.key then H.teamSwitch(s,6,h-39-52,navW) end
    s:button(6,h-39,navW,M.btnLgH,T("Settings"),F.openSettings,H.section==7 and "tabActive" or "tab",6,true)
    anchors.settings={x=6,y=h-39,w=navW,h=M.btnLgH}
    if not G.active() and H.section>1 and H.section~=7 and H.section~=9 then s:label(12,h-64,144,24,T("Demo data"),muted,11) end
    H.raids:SetShown(H.section==1)
    H.body.frame:SetShown(H.section~=1)
    H.redraw()
    if H.section==1 and F.raidsShown then F.raidsShown() end
    drawChat()
    if F.guide then F.guide.draw() end
end
function H.build(win)
    H.win=win
    local saved=RaidManagerForeverDB.layout or {}
    local w,h=tonumber(saved.width),tonumber(saved.height)
    if w==1466 and h==666 then w,h=nil,nil end
    layout(w or 1180,h or 580,w and tonumber(saved.chat) or 236)
    H.handles={split=grip("split"),bottom=grip("bottom"),right=grip("right"),corner=grip("corner")}
    H.shell=H.surface(win,0,0,H.w,H.h,3)
    H.raids=U.panel(win,0,0,1,1)
    H.raids:SetFrameLevel(win:GetFrameLevel()+6)
    H.body=H.surface(win,0,0,1,1,6)
    H.body.lazy=true
    H.dock=H.surface(win,0,0,1,1,6)
    H.overlay=H.surface(win,0,0,H.w,H.h,60)
    H.dialog=H.surface(H.overlay.frame,0,0,1,1,10)
    H.overlay.frame:Hide()
    return H.raids
end
