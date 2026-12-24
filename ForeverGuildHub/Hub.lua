local _, F = ...
local U,T,S = F.ui,F.T,F.samples
local M=U.M
local H = {section=1, chat=false, officer=true, main="RDD", off="HEAL", builders={}, onOpen={}}
F.hub=H
local gold,muted,white,green="f5d77f","94a3b8","e2e8f0","6ee7b7"
local roles={"TANK","RDD","MDD","HEAL"}
local roleColors={TANK="7dd3fc",RDD="e8a9ff",MDD="fcd34d",HEAL=green}
local classes={MAGE="3fc7eb",ROGUE="fff569",HUNTER="abd473",WARRIOR="c79c6e",DRUID="ff7d0a",
    PRIEST="ffffff",SHAMAN="489afc",PALADIN="f58cba",WARLOCK="9898ff"}
H.gold,H.muted,H.white,H.green,H.roles=gold,muted,white,green,roles
function H.name(p) return U.color(p.name,classes[p.classID] or white) end
local roleStyles={
    TANK={"0c2c43","22618a",roleColors.TANK}, HEAL={"0a3029","176451",roleColors.HEAL},
    MDD={"352310","885521",roleColors.MDD}, RDD={"321738","74347d",roleColors.RDD},
    off={"1c2637","394963","a8b6cd"},
}
function H.roleStyle(r) return roleStyles[r] end
function H.classTint(p)
    local r,g,b=U.rgb(classes[p.classID] or white)
    local function shade(k)
        return ("%02x%02x%02x"):format(13+k*r,17+k*g,26+k*b)
    end
    return shade(26),shade(74)
end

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
function H.surface(parent,x,y,w,h,level)
    local frame=U.panel(parent,x,y,w,h)
    frame:SetFrameLevel(parent:GetFrameLevel()+level)
    return setmetatable({frame=frame,pool={},used={},offsets={}},Surface)
end
function Surface:begin()
    if self.nativePicker then self.nativePicker:Hide() end
    if self.autoBox then self.autoBox:Hide() end
    if self.content then self.content:Hide() self.content=nil end
    if self.scrolls then
        for _,list in pairs(self.scrolls) do list.viewport:Hide() list.rail:Hide() end
    end
    for k,pool in pairs(self.pool) do
        for i=1,self.used[k] do
            local w=pool[i]
            if not (self.filtering and (k=="field" or k=="nativeSearch")) then w:Hide() end
            w.action,w.enter,w.change=nil,nil,nil
        end
        self.used[k]=0
    end
end
local function action(b) if b.action then b.action() end end
local function enter(b) if b.enter then b.enter() end end
local function input(box) if box.change then box.change(box:GetText()) end end
local function blur(box) box:ClearFocus() end
function Surface:get(kind,x,y,w,h)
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
        elseif kind=="nativeSearch" then
            obj=CreateFrame("EditBox",nil,self.frame,"SearchBoxTemplate")
            obj:SetAutoFocus(false)
            obj:SetMaxLetters(120)
            obj:SetScript("OnEscapePressed",blur)
            obj:SetScript("OnEnterPressed",blur)
            obj:HookScript("OnTextChanged",input)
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
        elseif kind=="box" then
            obj=U.panel(self.frame,0,0,1,1)
            obj:SetFrameLevel(self.frame:GetFrameLevel())
        else
            obj=U.button(self.frame,0,0,1,1,"",action,kind=="item")
            obj:SetScript("OnEnter",enter)
            obj:SetFrameLevel(self.frame:GetFrameLevel()+(kind=="top" and 4 or 2))
        end
        pool[n]=obj
    end
    obj:ClearAllPoints()
    U.place(obj,x,y,w,h)
    obj:Show()
    return obj
end
function Surface:box(x,y,w,h,bg,edge,role)
    local b=self:get("box",x,y,w,h)
    b:SetAlpha(1)
    if b.glyph then b.glyph:Hide() end
    if b.highlight then b.highlight:Hide() end
    b:EnableMouse(false)
    b:SetScript("OnMouseUp",nil)
    U.style(b,bg or "121621",edge or "262e42",role or "panel")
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
    l:SetTextColor(U.rgb(tint or white))
    l:SetText(value)
    return l
end
local function symbol(owner,id,x,y,size,tint)
    local t=owner.glyph
    if not t then t=owner:CreateTexture(nil,"ARTWORK") owner.glyph=t end
    t:ClearAllPoints()
    U.place(t,x,y,size,size)
    t:SetTexture("Interface\\AddOns\\ForeverGuildHub\\Media\\Symbols.tga")
    local l,r=(id%4)*.25,math.floor(id/4)*.25
    t:SetTexCoord(l+.016,l+.234,r+.016,r+.234)
    t:SetVertexColor(U.rgb(tint))
    t:Show()
    return t
end
H.symbol=symbol
local palettes={
    on={"241e12","987632",gold}, plain={"121622","273047",muted}, nav={"0d111a","0d111a",muted},
    primary={"d4af37","f8df8c","100f09"}, good={"0c3029","166452",green}, bad={"351822","763544","fda4af"},
    soft={"1a2133","665329",gold}, dark={"0e121b","222a3e",white}, link={"0d111a","0d111a",gold},
}
local buttonRole={on="btn_primary",primary="btn_primary",plain="btn_secondary",soft="btn_secondary",
    dark="btn_secondary",nav="chromeless",link="chromeless",good="btn_good",bad="btn_bad"}
function Surface:button(x,y,w,h,value,fn,theme,id,left,size,top,noTemplate)
    local key=type(theme)=="string" and theme or "plain"
    local b=self:get(top and "top" or noTemplate and "item" or "button",x,y,w,h)
    local colors=type(theme)=="table" and theme or palettes[key]
    U.style(b,colors[1],colors[2],noTemplate and "item" or type(theme)=="table" and "custom" or buttonRole[key] or key)
    b:SetAlpha(1)
    b:SetEnabled(true)
    b.action=fn
    b:EnableMouse(fn~=nil)
    if b.glyph then b.glyph:Hide() end
    if b.picture then b.picture:Hide() end
    if b.refreshMark then b.refreshMark:Hide() end
    local pad=left and (id and 38 or 10) or 2
    if id then symbol(b,id,left and 10 or (w-18)/2,(h-18)/2,18,colors[3]) end
    local l=b.label
    l:ClearAllPoints()
    U.place(l,pad,0,w-pad-2,h)
    l:SetJustifyV("MIDDLE")
    l:SetJustifyH(left and "LEFT" or "CENTER")
    l:SetTextColor(U.rgb(F.ThemeManager.theme~="modern" and theme=="primary" and gold or colors[3]))
    l:SetWordWrap(false)
    U.font(l,size or M.fontMd,theme=="primary" or theme=="on")
    l:SetText(value)
    return b
end
function Surface:field(x,y,w,h,placeholder,value,change)
    h=M.inputH
    self:box(x,y,w,h,"0d111a","2b354f","inset")
    local e=self:get("field",x+10,y,w-20,h)
    -- Pooled boxes may have been numeric a moment ago.
    e:SetNumeric(false)
    e:SetMaxLetters(120)
    if e:GetText()~=(value or "") then e:SetText(value or "") end
    local hint=self:label(x+10,y,w-20,h,placeholder,muted,11)
    hint:SetShown(e:GetText()=="")
    e.change=function(v)
        hint:SetShown(v=="")
        if change then change(v) end
    end
    return e
end
function Surface:badge(x,y,w,h,label,tint,bg,edge)
    self:box(x,y,w,h,bg or "181f30",edge or "2b354f")
    return self:label(x,y,w,h,label,tint or muted,11,true,"CENTER")
end
function Surface:role(x,y,r,off)
    if not r then return end
    local t=roleStyles[off and "off" or r]
    self:box(x,y,M.roleW,M.roleH,t[1],t[2])
    return self:label(x,y,M.roleW,M.roleH,r,t[3],M.fontXs,true,"CENTER")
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
    if not animating then self.viewport:SetScript("OnUpdate",nil) end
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
        list.frame:ClearAllPoints()
        viewport:SetScrollChild(list.frame)
        list.viewport=viewport
        list.rail=U.panel(self.frame,0,0,7,1)
        list.rail:SetFrameLevel(self.frame:GetFrameLevel()+8)
        list.thumb=U.panel(list.rail,0,0,7,1)
        U.style(list.rail,"0b0e16")
        U.style(list.thumb,"41506b")
        local function wheel(_,delta) list:scrollTo(list.offset-delta*52) end
        viewport:SetScript("OnMouseWheel",wheel)
        list.rail:EnableMouseWheel(true)
        list.rail:SetScript("OnMouseWheel",wheel)
        track(list.thumb,function() return list.offset end,function(start,_,dy)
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
        self:begin()
        for i=first,last do draw(items[i],(i-1)*step) end
    end
    self:finish(#items*step)
end
function Surface:card(x,y,w,h,on,fn)
    local b=self:box(x,y,w,h,on and "221d12" or "0e121b",on and "d4af37" or "242d42",on and "selected" or "card")
    if not b.highlight then
        b.highlight=b:CreateTexture(nil,"HIGHLIGHT")
        b.highlight:SetAllPoints()
        b.highlight:SetColorTexture(.6,.7,.95,.055)
    end
    b.highlight:Show()
    b:EnableMouse(true)
    b:SetScript("OnMouseUp",function(self,key)
        if key=="LeftButton" and self:IsMouseOver() then fn() end
    end)
    return b
end
function Surface:search(x,y,w,placeholder,value,change)
    if F.ThemeManager.theme=="classic" and SearchBoxTemplate_OnTextChanged and self.frame.HookScript then
        local box=self:get("nativeSearch",x+5,y,w-10,M.inputH)
        if box:GetText()~=value then box:SetText(value) end
        if box.Instructions then box.Instructions:SetText(placeholder) end
        box.change=change
        return box
    end
    self:box(x,y,w,M.inputH,"0d111a","283148","inset")
    local mark=self:get("image",x+9,y+5,15,15)
    mark:SetTexture("Interface\\AddOns\\ForeverGuildHub\\Media\\Symbols.tga")
    mark:SetTexCoord(.266,.484,.516,.734)
    mark:SetVertexColor(U.rgb(muted))
    local e=self:get("field",x+30,y,w-58,M.inputH)
    if e:GetText()~=value then e:SetText(value) end
    local hint=self:label(x+30,y,w-36,M.inputH,placeholder,muted,12)
    hint:SetShown(value=="")
    e.change=function(v) hint:SetShown(v=="") change(v) end
    if value~="" then self:button(x+w-26,y,22,M.btnH,"×",function() e:SetText("") end,"nav") end
    return e
end

function H.filter()
    H.body.filtering=true
    H.redraw()
    H.body.filtering=nil
end
function H.redraw()
    local body=H.body
    body:begin()
    if H.section~=1 then H.builders[H.section](body) end
end
function H.close()
    H.overlay.frame:Hide()
    H.dialog:begin()
    H.overlay:begin()
end
function H.modal(w,h,title,anchorX,anchorY)
    local s=H.overlay
    s:begin()
    s.frame:Show()
    s:button(0,0,H.width(),H.h,"",H.close,{"0b0e16","0b0e16",white}):SetAlpha(.74)
    local m=H.dialog
    m:begin()
    m.frame:ClearAllPoints()
    U.place(m.frame,anchorX or (H.w-w)/2,anchorY or (H.h-h)/2,w,h)
    m.frame:EnableMouse(true)
    U.style(m.frame,"141926","876e33")
    m:label(18,8,w-65,32,title,gold,15,true)
    m:button(w-40,8,30,30,"",H.close,"plain",13)
    return m
end
local managing=false
H.onOpen[7]=function() managing=false end
H.builders[7]=function(s)
    local G=F.guild
    if G.active() and G.admin(F.name) then
        s:button(s.w-235,0,235,33,T(managing and "Settings" or "Manage permissions"),function()
            managing=not managing H.redraw()
        end,"soft")
        if managing then
            s:label(0,0,510,33,T("Manage permissions"),gold,17,true)
            return G.manage(s)
        end
    end
    s:label(0,0,s.w-245,32,T("Settings"),gold,M.fontLg,true)
    s:box(0,38,s.w,1,"252d42","252d42")
    s:label(0,48,s.w,M.btnH,T("Interface language"),white,M.fontLg,true)
    for i,lang in ipairs({"uk","en"}) do
        local selected=F.language==lang
        s:button((i-1)*172,78,164,M.btnH,i==1 and "Українська" or "English",function()
            if F.language==lang then return end
            F.language,ForeverGuildHubDB.language=lang,lang
            F.relabel()
            H.draw()
            F.refresh()
        end,selected and "on" or "plain")
    end
    s:label(0,117,s.w,M.btnH,T("Appearance"),gold,M.fontLg,true)
    local width=math.floor((s.w-12)/3)
    for i,k in ipairs({"modern","hybrid","classic"}) do
        s:button((i-1)*(width+6),148,width,M.btnH,({"Modern UI","Classic Stylized (Hybrid)","Blizzard Classic UI"})[i],
            function() F.ThemeManager:ApplyTheme(k) end,F.ThemeManager.theme==k and "on" or "plain")
    end
    local function setScale(scale)
        if G.settings.uiScale==scale then return end
        G.settings.uiScale=scale
        F.fitMain()
        H.redraw()
    end
    local scaleWidth=math.min(56,math.floor((s.w-60)/11))
    local scaleRowWidth=11*scaleWidth+60
    s:label(0,194,212,M.btnH,T("UI Scale"),white,M.fontMd,true)
    for scale=65,115,5 do
        local x=(scale-65)/5*(scaleWidth+6)
        s:button(x,223,scaleWidth,M.btnH,scale.."%",function() setScale(scale) end,
            G.settings.uiScale==scale and "on" or "plain")
    end
    s:button(scaleRowWidth-148,194,148,M.btnH,T("Reset to 85%"),function() setScale(85) end,"plain")
    if H.errorRow then H.errorRow(s,312) end
    local autoY=272
    local auto=G.settings.autoUpdate~=false
    if F.ThemeManager.theme=="classic" and s.frame.HookScript then
        local b=s.autoBox or CreateFrame("CheckButton",nil,s.frame,"UICheckButtonTemplate")
        s.autoBox=b
        b:ClearAllPoints()
        U.place(b,0,autoY,M.btnH,M.btnH)
        b:SetChecked(auto)
        b:SetScript("OnClick",function() G.settings.autoUpdate=not auto H.draw() end)
        b:Show()
        s:label(34,autoY,240,30,T("Auto Update"),gold,13,true)
        return
    end
    s:button(0,autoY,241,M.btnH,T("Auto Update"),function()
        G.settings.autoUpdate=not auto H.draw()
    end,auto and "on" or "plain",auto and 15 or nil,true)
end
local function setRoles()
    if F.guild.active() then
        F.me.main,F.me.off=H.main,H.off
        F.guild.profile("PROFILE_UPD")
    else
        S.people[1].main,S.people[1].off=H.main,H.off
    end
    H.draw()
end
local function rolePicker()
    local s=H.modal(325,205,T("My role and offspec"),188,45)
    s:label(16,46,290,20,T("Main role"),muted)
    for i,r in ipairs(roles) do
        s:button(16+(i-1)*74,70,69,30,r,function()
            H.main=r
            if H.off==r then H.off=nil end
            setRoles() rolePicker()
        end,H.main==r and "primary" or "plain")
    end
    s:label(16,113,290,20,T("Offspec"),muted)
    for i,r in ipairs({"—","TANK","RDD","MDD","HEAL"}) do
        s:button(16+(i-1)*59,138,54,30,r,function()
            if H.main==r then return end
            H.off=i>1 and r or nil
            setRoles() rolePicker()
        end,((not H.off and i==1) or H.off==r) and "good" or "plain"):SetEnabled(H.main~=r)
    end
end
local function inspect()
    local s=H.modal(432,265,T("Wishlist").." (!FWL)   /   Vaelen Sunstrider")
    for i,name in ipairs({"Netherwind Crown","Crown of the Sleeping Beast","Neltharion's Tear","Signet of Eternal Roots"}) do
        s:badge(16,52+(i-1)*48,48,34,i<3 and "P1" or "P2",i<3 and gold or "7dd3fc")
        s:label(75,52+(i-1)*48,338,34,"["..name.."]","c084fc",13,true)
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
    if not H.chat then return end
    local w,h=s.w,s.h
    s:box(0,0,w,h,"0d111a","21283b")
    symbol(s.frame,7,14,13,17,"40ff40")
    s:label(38,0,w-114,42,T("Guild chat"),"40ff40",12,true)
    if F.guild.active() then
        F.guild.chatLines(s)
        H.input=s:field(12,h-36,w-55,M.inputH,T("Write to /g..."),H.draft,function(v) H.draft=v end)
        s:button(w-37,h-36,M.btnH,M.btnH,"",F.guild.sendChat,"good",14)
        H.input:SetScript("OnEnterPressed",F.guild.sendChat)
        return
    end
    s:label(w-89,0,79,42,"!FWL  /  "..T("Demo"),muted,10,false,"RIGHT")
    s:box(0,42,w,1,"21283b","21283b")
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
            line=s:label(12,y,w-24,0,prefix..message,"40ff40",12)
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
    local extra=F.ThemeManager.theme~="modern" and 32 or 0
    local maxW=math.max(980,math.floor((UIParent:GetWidth()-F.developerWidth()-20)/scale))
    local maxH=math.max(500,math.floor((UIParent:GetHeight()-20)/scale-extra))
    H.w=clamp(math.floor(w+.5),980,maxW)
    H.h=clamp(math.floor(h+.5),500,maxH)
    H.chatW=clamp(math.floor(c+.5),190,math.min(380,H.w-760))
end
local function saveSize()
    ForeverGuildHubDB.layout={width=H.w,height=H.h,chat=H.chatW}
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
            local r,g,b=U.rgb(on and gold or "495977")
            mark:SetColorTexture(r,g,b,on and 1 or .8)
        end
    end
    highlight(false)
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

function H.go(i)
    H.close()
    H.section=i
    if H.onOpen[i] then H.onOpen[i]() end
    H.draw()
end
function H.syncStatus()
    local b=H.indicator
    if not b then return end
    local state=F.guild.status()
    b:SetShown(state~=nil)
    b:EnableMouse(state=="Queue")
    b.label:SetText(state and T(state) or "")
    if state=="Syncing" then
        b.elapsed=0
        b:SetScript("OnUpdate",function(self,delta)
            self.elapsed=self.elapsed+delta
            if self.glyph.SetRotation then self.glyph:SetRotation(-self.elapsed*5) end
        end)
    else
        b:SetScript("OnUpdate",nil)
        if state then b.glyph:Hide() b.label:SetText("II    "..T(state)) end
    end
    if state=="Syncing" then
        local t=symbol(b,0,9,7,16,gold)
        t:SetTexture("Interface\\Buttons\\UI-RefreshButton")
        t:SetTexCoord(0,1,0,1)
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
    local n=i==6 and F.usury.badge() or 0
    return T(title)..(n>0 and " "..U.color("("..n..")",gold) or "")
end
function H.refreshNav()
    if F.ThemeManager.theme~="modern" then F.ThemeManager.navigation(H.split)
    elseif H.usuryNav then H.usuryNav.label:SetText(H.navTitle(6,"Usury")) end
end
function H.draw()
    local G=F.guild
    local theme=F.ThemeManager.theme
    local classic,themed=theme=="classic",theme~="modern"
    local s,w,h=H.shell,H.w,H.h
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
    local split=w-(H.chat and H.chatW or 0)
    H.split=split
    local left=classic and 14 or themed and 12 or M.sidebarW+10
    local top=classic and 62 or 46
    local cw,ch=split-left-(classic and 14 or 10),h-(classic and 74 or 54)
    H.body.w,H.body.h=cw,ch
    position(H.body.frame,left,top,cw,ch)
    position(H.raids,left,top,cw,ch)
    if F.resizeRaids then F.resizeRaids(cw,ch) end
    local chatTop=classic and 56 or M.headerH
    H.dock.w,H.dock.h=H.chatW,h-chatTop-(classic and 8 or themed and 4 or 0)
    position(H.dock.frame,split,chatTop,H.dock.w,H.dock.h)
    position(H.handles.split,split-5,chatTop,10,H.dock.h)
    H.handles.split:SetShown(H.chat)
    position(H.handles.right,w-7,chatTop,7,h-chatTop-20)
    position(H.handles.bottom,1,h-7,w-21,7)
    position(H.handles.corner,w-20,h-20,20,20)
    if not classic then
        s:box(0,0,w,h,themed and "17120e" or "0b0e16","293148","chrome")
        s:box(0,0,w,M.headerH,themed and "211a14" or "10141f","252d42","chrome")
        if not themed then s:button(12,7,24,M.btnH,"",nil,"primary",0) end
        s:label(47,0,137,M.headerH,"ForeverGuild Hub",gold,M.fontLg,true)
    end
    local y=classic and 28 or 7
    local px=classic and 64 or themed and 186 or 172
    local c=RAID_CLASS_COLORS[F.me.class]
    local name=c and string.format("%02x%02x%02x",c.r*255,c.g*255,c.b*255) or "3fc7eb"
    local player=s:button(px,y,290,M.btnH,U.color(F.name,name),rolePicker,"plain",nil,true,M.fontMd)
    player.label:SetWidth(162)
    U.font(player.label,M.fontMd,true)
    symbol(player,11,269,4,15,muted)
    s:button(px+176,y+4,M.roleW,M.roleH,H.main,rolePicker,roleStyles[H.main],nil,false,M.fontXs,true)
    if H.off then s:button(px+220,y+4,M.roleW,M.roleH,H.off,rolePicker,roleStyles.off,nil,false,M.fontXs,true) end
    if G.active() then
        H.indicator=s:button(w-495,y,131,M.btnH,"",nil,"soft",0,true)
        H.indicator.enter=function()
            if G.status()~="Queue" then return end
            GameTooltip:SetOwner(H.indicator,"ANCHOR_BOTTOM")
            local fight,inside=InCombatLockdown(),IsInInstance()
            GameTooltip:SetText(T(fight and not inside and "Paused during combat" or inside and not fight and "Paused in an instance" or "Paused in combat or an instance"))
            GameTooltip:Show()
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
            local sync=s:button(w-355,y,118,M.btnH,T("Sync"),function()
                if G.sync() then countdown(H.manualSync) end
            end,"soft")
            H.manualSync=sync
            sync.due=nil
            sync:SetScript("OnUpdate",countdown)
            countdown(sync)
        end
        H.rankBadge=s:button(w-228,y,140,M.btnH,"",nil,"plain",8,true)
        H.guildRank()
        if G.invites then G.invites.header(s,w,y,px) end
    else
        H.indicator=nil
        s:button(w-198,y,110,M.btnH,T(H.officer and "Officer" or "Raider"),function() H.officer=not H.officer H.draw() end,H.officer and "on" or "plain",8,true)
    end
    s:button(w-(classic and 43 or 80),y,31,M.btnH,"",function() H.chat=not H.chat H.draw() end,H.chat and "soft" or "plain",7)
    F.ThemeManager.navigation(split)
    if F.ThemeManager.theme~="classic" or not F.ThemeManager.close then
        s:button(w-41,y,31,M.btnH,"",function() H.win:Hide() end,"plain",13)
    end
    if not themed then
    s:box(0,M.headerH,M.sidebarW,h-M.headerH,"0d111a","21283b","chrome")
    local navW=M.sidebarW-12
    for i,title in ipairs({"Raids & Wishlist","Rosters & Members","Calendar","Professions","Bank","Usury"}) do
        local b=s:button(6,48+(i-1)*34,navW,M.btnLgH,H.navTitle(i,title),function() H.go(i) end,
            H.section==i and "on" or "nav",i==6 and 0 or i,true,12)
        if i==6 then H.usuryNav=b end
    end
    s:button(6,h-39,navW,M.btnLgH,T("Settings"),F.openSettings,H.section==7 and "on" or "nav",6,true)
    end
    if not themed and not G.active() and H.section>1 and H.section<7 then s:label(12,h-64,144,24,T("Demo data"),muted,11) end
    H.raids:SetShown(H.section==1)
    H.body.frame:SetShown(H.section~=1)
    H.redraw()
    drawChat()
end
function H.build(win)
    H.win=win
    local saved=ForeverGuildHubDB.layout or {}
    local w,h=tonumber(saved.width),tonumber(saved.height)
    if w==1466 and h==666 then w,h=nil,nil end
    layout(w or 1180,h or 580,w and tonumber(saved.chat) or 236)
    H.handles={split=grip("split"),bottom=grip("bottom"),right=grip("right"),corner=grip("corner")}
    H.shell=H.surface(win,0,0,H.w,H.h,3)
    H.raids=U.panel(win,0,0,1,1)
    H.raids:SetFrameLevel(win:GetFrameLevel()+6)
    H.body=H.surface(win,0,0,1,1,6)
    H.dock=H.surface(win,0,0,1,1,6)
    H.overlay=H.surface(win,0,0,H.w,H.h,60)
    H.dialog=H.surface(H.overlay.frame,0,0,1,1,10)
    H.overlay.frame:Hide()
    return H.raids
end
