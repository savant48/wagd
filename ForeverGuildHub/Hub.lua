local _, F = ...
local U,T,S = F.ui,F.T,F.samples
local H = {section=1, chat=true, officer=true, main="RDD", off="HEAL", builders={}, onOpen={}}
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
    if self.content then self.content:Hide() self.content=nil end
    if self.scrolls then
        for _,list in pairs(self.scrolls) do list.viewport:Hide() list.rail:Hide() end
    end
    for k,pool in pairs(self.pool) do
        for i=1,self.used[k] do
            local w=pool[i]
            if not (self.filtering and k=="field") then w:Hide() end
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
        if kind=="label" then
            obj=U.text(self.frame,0,0,1,1)
        elseif kind=="image" then
            obj=self.frame:CreateTexture(nil,"ARTWORK")
        elseif kind=="field" then
            obj=CreateFrame("EditBox",nil,self.frame)
            obj:SetAutoFocus(false)
            obj:SetMaxLetters(120)
            U.font(obj,12)
            obj:SetScript("OnEscapePressed",blur)
            obj:SetScript("OnEnterPressed",blur)
            obj:SetScript("OnHide",blur)
            obj:SetScript("OnTextChanged",input)
        elseif kind=="box" then
            obj=U.panel(self.frame,0,0,1,1)
            obj:SetFrameLevel(self.frame:GetFrameLevel())
        else
            obj=U.button(self.frame,0,0,1,1,"",action)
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
function Surface:box(x,y,w,h,bg,edge)
    local b=self:get("box",x,y,w,h)
    if b.glyph then b.glyph:Hide() end
    if b.highlight then b.highlight:Hide() end
    b:EnableMouse(false)
    b:SetScript("OnMouseUp",nil)
    U.style(b,bg or "121621",edge or "262e42")
    return b
end
function Surface:label(x,y,w,h,value,tint,size,bold,align)
    local l=self:get("label",x,y,w,h)
    l:SetJustifyH(align or "LEFT")
    l:SetWordWrap(false)
    U.font(l,size or 12,bold)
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
function Surface:button(x,y,w,h,value,fn,theme,id,left,size,top)
    local b=self:get(top and "top" or "button",x,y,w,h)
    local colors=type(theme)=="table" and theme or palettes[theme or "plain"]
    U.style(b,colors[1],colors[2])
    b:SetAlpha(1)
    b:SetEnabled(true)
    b.label:SetShadowOffset(0,0)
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
    l:SetTextColor(U.rgb(colors[3]))
    l:SetWordWrap(false)
    U.font(l,size or 12,theme=="primary" or theme=="on")
    l:SetText(value)
    return b
end
function Surface:field(x,y,w,h,placeholder,value,change)
    self:box(x,y,w,h,"0d111a","2b354f")
    local e=self:get("field",x+10,y,w-20,h)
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
    self:box(x,y,37,16,t[1],t[2])
    return self:label(x,y,37,16,r,t[3],9,true,"CENTER")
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
    list:begin()
    list.w,list.h=w-12,h
    position(list.viewport,x,y,list.w,h)
    position(list.rail,x+w-7,y,7,h)
    list.viewport:Show()
    return list
end
function Surface:card(x,y,w,h,on,fn)
    local b=self:box(x,y,w,h,on and "221d12" or "0e121b",on and "d4af37" or "242d42")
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
    self:box(x,y,w,31,"0d111a","283148")
    local mark=self:get("image",x+9,y+8,15,15)
    mark:SetTexture("Interface\\AddOns\\ForeverGuildHub\\Media\\Symbols.tga")
    mark:SetTexCoord(.266,.484,.516,.734)
    mark:SetVertexColor(U.rgb(muted))
    local e=self:get("field",x+30,y,w-58,31)
    if e:GetText()~=value then e:SetText(value) end
    local hint=self:label(x+30,y,w-36,31,placeholder,muted,12)
    hint:SetShown(value=="")
    e.change=function(v) hint:SetShown(v=="") change(v) end
    if value~="" then self:button(x+w-26,y+4,22,22,"×",function() e:SetText("") end,"nav") end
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
    s:button(0,0,H.width(),H.h,"",H.close,"nav"):SetAlpha(.74)
    local m=H.dialog
    m:begin()
    local scale=math.min(1,(H.h-14)/h)
    m.frame:SetScale(scale)
    m.frame:ClearAllPoints()
    U.place(m.frame,anchorX or math.floor((H.width()/scale-w)/2),anchorY or math.floor((H.h/scale-h)/2),w,h)
    m.frame:EnableMouse(true)
    U.style(m.frame,"141926","876e33")
    m:label(18,8,w-65,32,title,gold,15,true)
    m:button(w-40,8,30,30,"",H.close,"plain",13)
    return m
end
H.builders[6]=function(s)
    s:label(0,0,520,33,T("Settings"),gold,17,true)
    s:box(0,42,s.w,1,"252d42","252d42")
    s:box(0,60,s.w,186,"121621","262e42")
    s:label(20,74,600,28,T("Interface language"),white,14,true)
    s:label(20,100,950,22,T("Changes apply immediately to all characters."),muted)
    for i,lang in ipairs({"uk","en"}) do
        local active=F.language==lang
        local b=s:button(20+(i-1)*232,134,222,42,i==1 and "Українська" or "English",function()
            if F.language==lang then return end
            F.language,ForeverGuildHubDB.language=lang,lang
            F.relabel()
            H.draw()
            F.refresh()
        end,active and "on" or "plain",nil,true,13)
        if active then symbol(b,15,189,12,18,gold) end
    end
    s:box(20,193,s.w-40,1,"252d42","252d42")
    s:label(20,201,624,32,T("Items, recipes, raids and bosses"),muted)
    s:label(s.w-220,201,200,32,"English",white,12,true,"RIGHT")
end
local function rolePicker()
    local s=H.modal(325,205,T("My role and offspec"),188,45)
    s:label(16,46,290,20,T("Main role"),muted)
    for i,r in ipairs(roles) do
        s:button(16+(i-1)*74,70,69,30,r,function()
            H.main=r
            if H.off==r then H.off=nil end
            S.people[1].main,S.people[1].off=H.main,H.off
            H.draw() rolePicker()
        end,H.main==r and "primary" or "plain")
    end
    s:label(16,113,290,20,T("Offspec"),muted)
    for i,r in ipairs({"—","TANK","RDD","MDD","HEAL"}) do
        s:button(16+(i-1)*59,138,54,30,r,function()
            if H.main==r then return end
            H.off=i>1 and r or nil
            S.people[1].main,S.people[1].off=H.main,H.off
            H.draw() rolePicker()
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
local chatScale=.8
local function drawChat()
    local s=H.dock
    s:begin()
    s.frame:SetShown(H.chat)
    if not H.chat then return end
    local w,h=s.w,s.h
    s:box(0,0,w,h,"0d111a","21283b")
    symbol(s.frame,7,14,13,17,"40ff40")
    s:label(38,0,w-114,42,T("Guild chat"),"40ff40",12,true)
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
    H.input=s:field(12,h-50,w-64,34,T("Write to /g..."),H.draft,function(v) H.draft=v end)
    s:button(w-46,h-50,34,34,"",H.demo,"good",14)
    H.input:SetScript("OnEnterPressed",function(self) self:ClearFocus() H.demo() end)
end
function H.demo()
    local s=H.modal(380,145,T("UI preview"))
    s:label(18,48,344,40,T("Demo data only. Nothing is sent or saved."),white,12):SetWordWrap(true)
    s:button(242,97,120,32,T("Done"),H.close,"on")
end
-- The outer window and chat splitter use independent, unscaled dimensions.
local function layout(w,h,c)
    local maxW=math.max(1466,math.floor((UIParent:GetWidth()-20)*.96/.91))
    local maxH=math.max(666,math.floor((UIParent:GetHeight()-20)*.96/.91))
    H.w=clamp(math.floor(w+.5),1160,maxW)
    H.h=clamp(math.floor(h+.5),510,maxH)
    H.chatW=clamp(math.floor(c+.5),198,math.min(540,H.w-960))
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
function H.width() return H.w or 1466 end

function H.go(i)
    H.close()
    H.section=i
    if H.onOpen[i] then H.onOpen[i]() end
    H.draw()
end
function H.draw()
    local s,w,h=H.shell,H.w,H.h
    s:begin()
    H.win:SetSize(w,h)
    s.frame:SetSize(w,h)
    H.overlay.frame:SetSize(w,h)
    F.fitMain()
    if F.developerWidth()==0 then
        -- Keep the same UI scale while dragging on smaller displays.
        local fit=(UIParent:GetWidth()-20)*.96/math.max(1466,w)
        H.win:SetScale(math.max(.25,math.min(H.win:GetScale(),fit)))
    end
    local split=w-(H.chat and H.chatW or 0)
    local cw,ch=split-214,h-76
    local scale=math.min(1,cw/984)
    H.body.w,H.body.h=math.floor(cw/scale+.5),math.floor(ch/scale+.5)
    H.body.frame:SetScale(scale)
    position(H.body.frame,199/scale,63/scale,H.body.w,H.body.h)
    -- The existing raid view keeps its own coordinates and controls.
    local rs=math.min(1,cw/984,ch/590)
    H.raids:SetScale(rs)
    position(H.raids,(199+(cw-984*rs)/2)/rs,63/rs,984,590)
    H.dock.w,H.dock.h=H.chatW/chatScale,(h-48)/chatScale
    H.dock.frame:SetScale(chatScale)
    position(H.dock.frame,split/chatScale,48/chatScale,H.dock.w,H.dock.h)
    position(H.handles.split,split-5,49,10,h-60)
    H.handles.split:SetShown(H.chat)
    position(H.handles.right,w-7,48,7,h-68)
    position(H.handles.bottom,1,h-7,w-21,7)
    position(H.handles.corner,w-20,h-20,20,20)
    s:box(0,0,w,h,"0b0e16","293148")
    s:box(0,0,w,48,"10141f","252d42")
    s:button(12,10,28,28,"",nil,"primary",0)
    s:label(50,0,143,48,"ForeverGuild Hub",gold,14,true)
    local c=RAID_CLASS_COLORS[F.me.class]
    local name=c and string.format("%02x%02x%02x",c.r*255,c.g*255,c.b*255) or "3fc7eb"
    local player=s:button(195,9,334,30,U.color(F.name,name),rolePicker,"plain",nil,true,12)
    player.label:SetWidth(191)
    U.font(player.label,12,true)
    symbol(player,11,310,7,15,muted)
    s:button(399,14,46,20,H.main,rolePicker,roleStyles[H.main],nil,false,10,true)
    if H.off then s:button(451,14,45,20,H.off,rolePicker,roleStyles.off,nil,false,10,true) end
    s:button(w-198,9,110,30,T(H.officer and "Officer" or "Raider"),function() H.officer=not H.officer H.draw() end,H.officer and "on" or "plain",8,true)
    s:button(w-80,9,31,30,"",function() H.chat=not H.chat H.draw() end,H.chat and "soft" or "plain",7)
    s:button(w-41,9,31,30,"",function() H.win:Hide() end,"plain",13)
    s:box(0,48,184,h-48,"0d111a","21283b")
    for i,title in ipairs({"Raids & Wishlist","Rosters & Members","Calendar","Professions","Bank"}) do
        s:button(8,57+(i-1)*44,168,40,T(title),function() H.go(i) end,H.section==i and "on" or "nav",i,true,12)
    end
    s:button(8,h-51,168,40,T("Settings"),F.openSettings,H.section==6 and "on" or "nav",6,true)
    if H.section>1 and H.section<6 then s:label(18,h-82,148,24,T("Demo data"),muted,11) end
    H.raids:SetShown(H.section==1)
    H.body.frame:SetShown(H.section~=1)
    H.redraw()
    drawChat()
end
function H.build(win)
    H.win=win
    local saved=ForeverGuildHubDB.layout or {}
    layout(tonumber(saved.width) or 1466,tonumber(saved.height) or 666,tonumber(saved.chat) or 268)
    H.handles={split=grip("split"),bottom=grip("bottom"),right=grip("right"),corner=grip("corner")}
    H.shell=H.surface(win,0,0,1466,666,1)
    H.raids=U.panel(win,199,63,984,590)
    H.raids:SetFrameLevel(win:GetFrameLevel()+6)
    H.body=H.surface(win,199,63,984,590,6)
    H.dock=H.surface(win,1198,48,268,618,6)
    H.overlay=H.surface(win,0,0,1466,666,60)
    H.dialog=H.surface(H.overlay.frame,0,0,1,1,10)
    H.overlay.frame:Hide()
    return H.raids
end
