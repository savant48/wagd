local _,F=...
local T=F.T
local L,u=F.Loot,F.ui
local text,button,color=u.text,u.button,u.color
local gold,muted="ffd681","abbaca"
local colors={"77e2cf","ffd681","a5bfff","abbaca"}
local win,menu,settings,selected,confirm,archive
local ballot,notice,sync,dock,host
local cards={}
local tableW,tableH,voteW,voteH,gap=968,608,448,144,10

-- Reserve space for Dev and choose the card grid with the largest readable scale.
local function arrange()
    local active={}
    for _,card in ipairs(cards) do
        if card:IsShown() then active[#active+1]=card end
    end
    table.sort(active,function(a,b) return a.drop.index<b.drop.index end)
    local hasTable=win and win:IsShown()
    local invite=notice and notice:IsShown()
    local chat=sync and sync:IsShown()
    if not hasTable and #active==0 and not invite and not chat then
        if dock then dock:Hide() end
        return
    end
    if not dock then
        dock=CreateFrame("Frame",nil,UIParent)
        dock:SetMovable(true)
        dock:SetClampedToScreen(true)
    end
    local left=F.developerWidth()
    local width=UIParent:GetWidth()-left-20
    local height=UIParent:GetHeight()-20
    if width<300 then left=0 width=UIParent:GetWidth()-20 end
    local zoom=L.options.scale/100
    local best,cols,wide,high,stackW,stackH=0,1
    local extra=(invite and 56+gap or 0)+(chat and 70+gap or 0)
    for n=1,math.max(1,#active) do
        local rows=math.ceil(#active/n)
        local w=#active>0 and n*(voteW+gap)-gap or chat and voteW or invite and 280 or 0
        local h=math.max(0,rows*(voteH+gap)+extra-gap)
        local totalW=w*zoom+(hasTable and tableW+(w>0 and gap or 0) or 0)
        local totalH=math.max(h*zoom,hasTable and tableH or 0)
        local scale=math.min(1,width/totalW,height/totalH)
        if scale>best then
            best,cols,wide,high,stackW,stackH=scale,n,totalW,totalH,w,h
        end
    end
    local key=table.concat({wide,high,left,best,zoom},":")
    if key~=dock.layout or not dock:IsShown() then
        dock.layout=key
        dock:ClearAllPoints()
        dock:SetSize(wide,high)
        dock:SetScale(best)
        local margin=math.max(10,math.min(110,(height-high*best)/2))
        dock:SetPoint("BOTTOM",UIParent,"BOTTOM",left/(2*best),margin/best)
    end
    dock:Show()
    local function place(frame,x,y)
        frame:ClearAllPoints()
        frame:SetScale(best*(frame==win and 1 or zoom))
        frame:SetPoint("TOPLEFT",dock,"TOPLEFT",x,-y)
    end
    if hasTable then place(win,0,(high-tableH)/2) end
    local x=hasTable and (tableW+gap)/zoom or 0
    local y=high/zoom-stackH
    for i,card in ipairs(active) do
        place(card,x+(i-1)%cols*(voteW+gap),y+math.floor((i-1)/cols)*(voteH+gap))
    end
    y=y+math.ceil(#active/cols)*(voteH+gap)
    if invite then place(notice,x+(stackW-280)/2,y) y=y+56+gap end
    if chat then place(sync,x+(stackW-voteW)/2,y) end
end

local function window(name,w,h,noClose)
    if not host then
        host=CreateFrame("Frame",nil,UIParent)
        host:SetAllPoints(UIParent)
    end
    local f=CreateFrame("Frame",name,host)
    f:SetSize(w,h)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() dock:StartMoving() end)
    f:SetScript("OnDragStop",function() dock:StopMovingOrSizing() end)
    f:SetFrameStrata("DIALOG")
    u.style(f,"0b0e16","293148")
    u.background(u.panel(f,0,0,w,3),0.94,0.73,0.32)
    if not noClose then button(f,w-42,9,30,26,"X",function() f:Hide() end) end
    table.insert(UISpecialFrames,name)
    f:Hide()
    return f
end
local function enable(b,ok)
    b:SetEnabled(not not ok)
    if ok then b.label:SetTextColor(1,1,1) else b.label:SetTextColor(.43,.49,.54) end
    u.active(b,ok)
end
function L.visible() return win and win:IsShown() end
function L.closeVote()
    ballot=nil
    for _,card in ipairs(cards) do card:Hide() card.drop=nil end
    if notice then notice:Hide() end
    if sync then sync:Hide() end
    arrange()
end
function L.hideTable()
    if win then win:Hide() end
end
function L.showSurface(show)
    if not show then L.hideTable() end
    if host then host:SetShown(show) end
end
function L.resetUI()
    L.hideTable()
    L.closeVote()
    L.select(nil)
end
function L.select(run,b,d)
    L.view,L.boss,L.drop=run,b,d
    selected,confirm=nil,nil
    if menu then menu:Hide() end
    F.refresh()
end
local function runTitle(run)
    if not run then return T("No recorded raids") end
    return date("%d %b %y",run.started).."   "..run.raid.."   "..(run.lockID or (run.simulated and "TEST" or T("pending")))
end
local function dropTitle(d)
    return d and ("#"..d.index.."   "..u.item(d.id)) or T("No drops recorded")
end
local function choose(which,x,state)
    local owner=state.panel or win
    local menu=owner.menu
    if state~=L and which==1 then return end
    if menu:IsShown() and menu.which==which then menu:Hide() return end
    if settings then settings:Hide() end
    local entries={}
    local function entry(label,fn,id) entries[#entries+1]={title=label,fn=fn,id=id} end
    if which==1 then
        local saved={}
        for _,run in pairs(F.preview and {F.preview.run} or L.history) do saved[#saved+1]=run end
        table.sort(saved,function(a,b) return a.started>b.started end)
        for _,run in ipairs(saved) do
            entry(runTitle(run),function()
                local b=run.bosses[#run.bosses]
                L.select(run,b,b and b.drops[1])
            end)
        end
    elseif which==2 and state.view then
        for _,b in ipairs(state.view.bosses) do
            entry(date("%d %b  %H:%M",b.at).."    "..b.name.."  ("..#b.drops..")",function()
                state.select(state.view,b,b.drops[1])
            end)
        end
    elseif which==3 and state.boss then
        for _,d in ipairs(state.boss.drops) do
            local status
            if state==L then
                status=d.winner and T("Given") or d.started and T("Voting") or L.leader(state.boss) and T("Ready") or ""
            else
                status=d.winner and color(d.winner,gold) or ""
            end
            entry(dropTitle(d).."  "..status,function() state.select(state.view,state.boss,d) end,d.id)
        end
    end
    menu:Hide()
    if #entries==0 then return end
    menu.which=which
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",owner,"TOPLEFT",math.min(x,tableW-menu.widthLimit-16),-105)
    menu.list:update(entries,true)
    menu:Show()
end
local function paintSettings()
    if not settings or not settings:IsShown() then return end
    local leader=L.canConfigure()
    settings.percent:SetText(L.options.scale.."%")
    settings.hint:SetText(leader and T("Applied to new votes. Need and Pass stay visible.")
        or T("Only the raid leader can change response buttons."))
    for i,b in pairs(settings.buttons) do
        local on=L.enabled(L.options.responses,i)
        b.label:SetText(leader and ((on and "[x]   " or "[ ]   ")..T(L.labels[i])) or T(L.labels[i]))
        enable(b,leader)
        u.active(b,leader and on)
    end
end

function L.settings()
    if settings then
        settings:SetShown(not settings:IsShown())
        paintSettings()
        return
    end
    settings=CreateFrame("Frame","ForeverGuildHubSettings",UIParent)
    settings:SetSize(396,297)
    settings:SetPoint("CENTER",UIParent,"CENTER",0,55)
    settings:SetFrameStrata("FULLSCREEN_DIALOG")
    settings:SetClampedToScreen(true)
    settings:SetMovable(true)
    settings:EnableMouse(true)
    settings:RegisterForDrag("LeftButton")
    settings:SetScript("OnDragStart",function(self) self:StartMoving() end)
    settings:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    table.insert(UISpecialFrames,"ForeverGuildHubSettings")
    u.background(settings,.043,.059,.087,1)
    u.background(u.panel(settings,0,0,396,3),.94,.73,.32)
    text(settings,18,11,320,30,"Loot settings","GameFontNormalLarge")
    button(settings,347,11,32,28,"X",function() settings:Hide() end)
    text(settings,18,55,250,24,"Loot popup scale","GameFontNormal")
    settings.percent=text(settings,290,55,86,24,"",nil,"RIGHT")
    local slider=CreateFrame("Slider",nil,settings)
    settings.slider=slider
    slider:SetSize(350,26)
    slider:SetPoint("TOPLEFT",settings,"TOPLEFT",22,-84)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(50,120)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    if slider.GetThumbTexture then slider:GetThumbTexture():SetSize(28,28) end
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetPoint("CENTER")
    track:SetSize(350,5)
    track:SetColorTexture(.19,.38,.40)
    slider:SetValue(L.options.scale)
    slider:SetScript("OnValueChanged",function(_,v)
        L.options.scale=math.floor(v+.5)
        L.refresh()
    end)
    text(settings,18,112,220,24,color("100% = original size",muted),"GameFontHighlightSmall")
    button(settings,249,111,128,25,"Reset to 70%",function() slider:SetValue(70) end)
    text(settings,18,151,348,24,"Response buttons   /   Raid leader","GameFontNormal")
    settings.buttons={}
    for i=2,3 do
        settings.buttons[i]=button(settings,18+(i-2)*184,181,174,31,"",function()
            L.toggleResponse(i)
            paintSettings()
        end)
    end
    settings.hint=text(settings,18,215,360,23,"","GameFontHighlightSmall")
    button(settings,18,249,360,30,"Done",function() settings:Hide() end)
    paintSettings()
end

-- A small envelope drawn with solid pixels stays readable at either UI scale.
local function envelope(parent,x,y,action)
    local b=button(parent,x,y,32,30,"",action)
    local function rect(left,top,w,h)
        local t=b:CreateTexture(nil,"ARTWORK")
        t:SetPoint("TOPLEFT",b,"TOPLEFT",left,-top)
        t:SetSize(w,h)
        t:SetColorTexture(.10,.14,.18)
        return t
    end
    local paper=rect(6,8,20,14)
    for i=0,4 do
        rect(6+i*2,9+i,2,2)
        rect(24-i*2,9+i,2,2)
    end
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(self.author or T("Raid note"),1,.84,.45)
        GameTooltip:AddLine(self.value or (action and T("Add a note before choosing your answer.") or T("No note")),1,1,1,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    function b:update(author,note)
        self.author,self.value=author,note
        if note then paper:SetColorTexture(1,.82,.18)
        else paper:SetColorTexture(.48,.56,.65) end
        if self:IsMouseOver() then self:GetScript("OnEnter")(self) end
    end
    return b
end
-- The calendar owns an independent selection. Only the live table wires up loot actions.
local function buildTableBody(win,state)
    local function picker(x,w,label,i)
        text(win,x,44,w,18,color(label,muted),"GameFontHighlightSmall")
        local b=button(win,x,64,w,36,"",function() choose(i,math.min(x,610),state) end)
        b.label:SetJustifyH("LEFT")
        return b
    end
    win.run=picker(16,318,"RAID   /   LOCKOUT",1)
    win.boss=picker(344,256,"BOSS",2)
    win.dropIcon=u.icon(win,610,64,36,function() choose(3,610,state) end)
    win.item=picker(652,300,"DROP",3)
    u.tipTarget(win.item)
    win.status=text(win,17,106,930,24,"","GameFontHighlightSmall")
    for _,h in ipairs({{28,"PLAYER"},{259,"CLASS"},{393,"ANSWER"},{560,"WISH"},{649,"EQUIPPED"},{770,"NOTE"},{856,"ROLL"}}) do
        text(win,h[1],137,126,20,color(h[2],muted),"GameFontHighlightSmall")
    end
    win.rows=u.list(win,16,161,936,382,10,function(row,w,h)
        row.player=text(row,12,0,227,h)
        row.class=text(row,243,0,125,h,"","GameFontHighlightSmall")
        row.answer=text(row,377,0,154,h)
        row.wish=text(row,544,0,80,h)
        row.gear={u.icon(row,633,1,h-2),u.icon(row,670,1,h-2)}
        row.letter=envelope(row,755,1)
        row.roll=text(row,840,0,77,h)
        row:SetScript("OnClick",function(self)
            if state~=L or not L.leader(L.boss) or L.drop.winner then return end
            selected,confirm=self.entry.name,nil
            L.refresh()
        end)
    end,function(row,r)
        local won=state.drop.winner==r.name
        row.player:SetText(won and color(r.name,gold) or r.name)
        row.class:SetText(color(r.class or "?",muted))
        row.answer:SetText(r.answer and color(r.auto and T("Auto Pass") or T(L.labels[r.answer]),colors[r.answer]) or color(T("Waiting"),muted))
        row.wish:SetText(r.p and "P"..r.p or "-")
        row.letter:update(r.name,r.note)
        for i,v in ipairs(row.gear) do
            local equipped=r.gear and r.gear[i] or 0
            u.setIcon(v,equipped)
            v:SetShown(i==1 or equipped>0)
        end
        row.roll:SetText(r.roll and tostring(r.roll) or "")
        row:EnableMouse(not not (state==L and L.leader(L.boss) and not L.drop.winner))
        u.active(row,(state==L and selected==r.name) or won)
    end)
    win.empty=text(win,32,218,904,60,"","GameFontHighlight","CENTER")
end
local function buildMenu(win)
    local width=win==archive and 540 or 342
    local menu=u.panel(win,0,0,width,290)
    menu.widthLimit=width
    u.background(menu,.04,.06,.08)
    menu:SetFrameLevel(win:GetFrameLevel()+12)
    menu:EnableMouse(true)
    menu.list=u.list(menu,6,6,width-12,278,8,function(row)
        row.label:SetJustifyH("LEFT")
        row.pic=u.icon(row,2,1,26,function() row.entry.fn() end)
        row:SetScript("OnClick",function(self) self.entry.fn() end)
    end,function(row,e)
        row.pic:SetShown(e.id~=nil)
        if e.id then u.setIcon(row.pic,e.id) end
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT",row,"LEFT",e.id and 34 or 6,0)
        row.label:SetSize(width-(e.id and 52 or 24),27)
        row.label:SetText(e.title)
    end)
    menu:Hide()
    win.menu=menu
    return menu
end
local function paintTable(win,state,live)
    local b,d=state.boss,state.drop
    local history=state~=L
    win.run.label:SetText((history and "   " or " v   ")..runTitle(state.view))
    win.boss.label:SetText(" v   "..(b and b.name or T("No boss kills")))
    win.item.label:SetText(" v   "..dropTitle(d))
    win.item.id=d and d.id
    u.setIcon(win.dropIcon,win.item.id)
    local rows=d and d.rows and L.rows(d) or {}
    local answers=0
    for _,r in ipairs(rows) do if r.answer then answers=answers+1 end end
    local phase=d and (d.winner and T("Assigned") or not history and d.started and T("Voting") or live and T("Not started") or T("History"))
    win.status:SetText(d and (phase.."    "..answers.." / "..#rows.." "..T("answered").."     "..date("%d %b  %H:%M",d.at)
        ..(d.roller and "     "..T("Rolled by").." "..d.roller or "")
        ..(d.winner and color("      "..T("Received by").." "..d.winner,gold) or "")
        ..(live and not F.preview and F.locked() and "     "..T("Raid chat   /   Confirm with Enter") or "")) or "")
    win.rows:update(rows,win.previous~=d)
    win.previous=d
    win.empty:SetText(#rows>0 and "" or history and T(d and "No player responses recorded" or "No drops recorded") or (b and T("No drops yet. Open the boss loot.") or
        (F.preview and T("Select drops and click Kill boss.")
            or T(F.hasDevModule() and "No kills recorded yet. Use /fgh dev to simulate a boss." or "No kills recorded yet."))))
end
-- Event history reuses the loot table but never selects a live run or opens a ballot.
local function paintEvent()
    local state=archive.state
    if not state.drop then state.drop=state.boss.drops[1] end
    paintTable(archive,state,false)
    local drops=state.boss.drops
    for i,icon in ipairs(archive.icons) do
        local d=drops[i]
        icon:SetShown(d~=nil)
        if d then
            u.setIcon(icon,d.id)
            u.active(icon,d==state.drop)
        end
    end
end
function L.openEvent(run,attendance)
    local dialog=F.hub.modal(tableW,tableH,T("Raid Loot").."    •    "..T("History   /   Read only"))
    if not archive then
        archive=u.panel(dialog.frame,0,0,tableW,tableH)
        archive.state={panel=archive}
        buildTableBody(archive,archive.state)
        buildMenu(archive)
        archive.run:EnableMouse(false)
        archive.icons={}
        for i=1,16 do
            archive.icons[i]=u.icon(archive,16+(i-1)*42,554,36,function()
                local state=archive.state
                state.select(state.view,state.boss,state.boss.drops[i])
            end)
        end
        function archive.state.select(view,b,d)
            local state=archive.state
            state.view,state.boss,state.drop=view,b,d
            archive.menu:Hide()
            paintEvent()
        end
        archive:SetScript("OnHide",function()
            archive.menu:Hide()
            GameTooltip:Hide()
        end)
    end
    dialog.content=archive
    archive:Show()
    if attendance then dialog:button(tableW-215,9,160,28,T("Attendance"),attendance,"soft") end
    dialog:label(tableW-275,552,257,38,T("Hover equipped items for details."),muted,11,false,"RIGHT")
    local first=run.bosses[1]
    for _,b in ipairs(run.bosses) do
        if #b.drops>0 then first=b break end
    end
    archive.state.select(run,first,first.drops[1])
end

local function build()
    win=window("ForeverGuildHubLootWindow",tableW,tableH)
    text(win,16,9,225,31,"Raid Loot","GameFontNormalLarge")
    win.mode=text(win,178,10,362,30,"","GameFontHighlightSmall")
    win.finish=button(win,454,11,181,28,"Finish Distribution",function()
        if L.boss then F.guild.finish(L.boss,true) F.refresh() end
    end)
    win.reply=button(win,644,11,130,28,"My answer",function() L.prompt(L.boss,L.drop) end)
    button(win,784,11,128,28,"Settings",function()
        menu:Hide()
        L.settings()
    end)
    buildTableBody(win,L)
    win.note=text(win,17,554,326,35,"","GameFontHighlightSmall")
    win.start=button(win,348,554,126,35,"Start item",function() if L.drop then L.start(L.boss,L.drop) end end)
    win.startAll=button(win,482,554,118,35,"Start all",function() L.start(L.boss) end)
    win.shareRoll=button(win,608,554,110,35,"Share rolls",function() L.sendRoll(L.boss,L.drop,true) end)
    win.roll=button(win,726,554,80,35,"Roll",function() L.roll(L.boss,L.drop) end)
    win.give=button(win,814,554,138,35,"Give Loot",function()
        if not L.candidate(L.boss,L.drop,selected) then return end
        if confirm==selected then
            confirm=nil
            L.give(L.boss,L.drop,selected)
        else confirm=selected end
        L.refresh()
    end)
    menu=buildMenu(win)
    win:SetScript("OnHide",function()
        menu:Hide()
        if settings then settings:Hide() end
        confirm=nil
        GameTooltip:Hide()
        F.refresh()
    end)
end

local function showEditor(card,open)
    card.field:SetShown(open)
    card.wish:SetShown(not open)
    if open then card.edit:SetFocus() else card.edit:ClearFocus() end
end

local function buildCard(index)
    local name="ForeverGuildHubLootVote"..(index==1 and "" or index)
    local card=window(name,voteW,voteH)
    card.title=text(card,12,8,385,25,"","GameFontNormal")
    card.icon=u.icon(card,12,40,46)
    card.item=text(card,68,35,324,26)
    card.wish=text(card,68,62,324,24,"","GameFontHighlightSmall")
    card.letter=envelope(card,404,53,function()
        GameTooltip:Hide()
        showEditor(card,not card.field:IsShown())
    end)
    card.field=u.panel(card,68,61,327,28)
    u.background(card.field,.12,.17,.22)
    local edit=CreateFrame("EditBox",nil,card.field)
    card.edit=edit
    edit:SetPoint("TOPLEFT",card.field,"TOPLEFT",8,0)
    edit:SetSize(262,28)
    edit:SetAutoFocus(false)
    u.font(edit,12)
    edit:SetMaxBytes(L.noteBytes+1)
    local hint=text(card.field,8,0,260,28,color("Note   /   Choose an answer to save",muted),"GameFontHighlightSmall")
    local count=text(card.field,269,0,50,28,"","GameFontHighlightSmall","RIGHT")
    edit:SetScript("OnTextChanged",function(self,userInput)
        local raw=self:GetText()
        if not F.readable(raw) then return end
        hint:SetShown(raw=="")
        count:SetText(color(L.noteBytes-#raw,muted))
        card.letter:update(nil,L.cleanNote(raw))
        if userInput then F.refresh() end
    end)
    edit:SetScript("OnEnterPressed",function() showEditor(card,false) L.refresh() end)
    edit:SetScript("OnEscapePressed",function()
        edit:SetText(card.drop.rows[(F.preview or F).name].note or "")
        showEditor(card,false)
        L.refresh()
    end)
    card.field:Hide()
    card.actions={}
    for i,label in ipairs(L.labels) do
        card.actions[i]=button(card,0,0,100,34,label,function()
            if L.vote(ballot,card.drop,i,edit:GetText()) then
                card:Hide()
                L.refresh()
            end
        end)
    end
    card:SetScript("OnHide",function()
        if card:IsShown() then return end
        showEditor(card,false)
        card.drop=nil
        GameTooltip:Hide()
        F.refresh()
    end)
    return card
end

local function showCard(d)
    if not L.canAnswer(ballot,d) then return end
    local row=d.rows[(F.preview or F).name]
    if not row or d.winner then return end
    local free
    for _,card in ipairs(cards) do
        if card.drop==d then return end
        if not card.drop and not free then free=card end
    end
    if not free then
        free=buildCard(#cards+1)
        cards[#cards+1]=free
    end
    free.drop=d
    showEditor(free,false)
    free.edit:SetText(row.note or "")
    free.letter:update(nil,row.note)
    free:Show()
end
local function paintCard(card)
    local s=F.preview or F
    local d=card.drop
    local r=d.rows[s.name]
    if not L.canAnswer(ballot,d) then card:Hide() return end
    card.title:SetText((F.preview and "TEST   /   " or "")..ballot.name.."    "..d.index.." / "..#ballot.drops)
    u.setIcon(card.icon,d.id)
    card.item:SetText((u.item(d.id)))
    local wish=s.db[s.name].wishlist[d.id]
    local changed=L.cleanNote(card.edit:GetText())~=r.note
    card.wish:SetText(changed and T("Choose an answer to save your note.") or
        (wish and T("Wishlist").."   /   P"..wish.p or T("Need requires a wishlist priority")))
    local n=0
    for i=1,4 do if L.enabled(d.rules,i) then n=n+1 end end
    local x,w=12,math.floor((voteW-16)/n)-8
    for i,b in ipairs(card.actions) do
        b:SetShown(L.enabled(d.rules,i))
        if b:IsShown() then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",card,"TOPLEFT",x,-98)
            b:SetSize(w,34)
            b.label:SetSize(w-8,34)
            x=x+w+8
            enable(b,not r.auto and (i~=1 or wish))
            u.active(b,r.answer==i)
        end
    end
end

local function offerTable()
    if not notice then
        notice=window("ForeverGuildHubLootNotice",280,56,true)
        notice.open=button(notice,10,12,132,34,"Loot Table",function() L.open() end)
        u.active(notice.open,true)
        notice.dismiss=button(notice,150,12,120,34,"Dismiss",function() notice:Hide() end)
        notice:SetScript("OnHide",F.refresh)
    end
    notice:Show()
end

-- This strip is independent of the optional table. Dismiss never cancels votes.
local function showSync()
    if F.preview or not F.locked() then return end
    if not sync then
        sync=window("ForeverGuildHubLootSync",voteW,70)
        sync.note=text(sync,12,6,390,22,"","GameFontHighlightSmall")
        sync.send=button(sync,146,33,155,28,"Send answers",function() L.sendVotes(ballot,true) end)
        sync:SetScript("OnHide",F.refresh)
    end
    sync:Show()
end

-- Private invitation for the leader, before any item leaves this client.
function L.offer(b)
    if not L.leader(b) then return end
    if ballot~=b then L.closeVote() ballot=b end
    if not L.visible() then
        F.hideForLoot()
        offerTable()
    end
    L.refresh()
end
function L.present(b,fresh)
    if not L.live(b) then return end
    if ballot~=b then L.closeVote() ballot=b end
    local eligible=false
    for _,d in ipairs(fresh) do
        if L.canAnswer(b,d) then
            if not eligible then F.hideForLoot() end
            eligible=true
            showCard(d)
        end
    end
    if eligible then
        if not L.visible() then offerTable() end
        showSync()
    end
    L.refresh()
end

function L.prompt(b,d)
    if not L.canAnswer(b,d) then return end
    if ballot~=b then L.closeVote() ballot=b end
    showCard(d)
    showSync()
    L.refresh()
end

local function redrawVotes()
    if not ballot then return end
    if not L.live(ballot) then L.closeVote() return end
    for _,card in ipairs(cards) do
        if card.drop then paintCard(card) end
    end
    if sync and sync:IsShown() then
        if F.preview or not F.locked() then sync:Hide() return end
        local batch=ballot.wire and L.answerBatch(ballot)
        local total=batch and #batch.packets or 0
        enable(sync.send,total>0)
        sync.send.label:SetText(total>1 and (T("Send %d/%d")):format(batch.page,total) or T("Send answers"))
        sync.note:SetText(not ballot.wire and T("Waiting for leader to share drops.") or
            total>1 and T("Send each part and press Enter in raid chat.") or
            T("Raid chat   /   Choose your answers, then send + Enter."))
    end
end

function L.refresh()
    F.hub.refreshCalendar()
    if archive and archive:IsShown() then paintEvent() end
    paintSettings()
    redrawVotes()
    arrange()
    if not L.visible() then return end
    local b,d=L.boss,L.drop
    local live=L.live(b)
    local leader=L.leader(b)
    local mode=live and (leader and T("Current loot   /   Raid leader") or T("Live   /   Read only"))
        or T("History   /   Read only")
    if F.preview then mode=F.preview.asRaider and T("SIMULATION").."   /   "..mode or T("SIMULATION") end
    win.mode:SetText(color(mode,gold))
    paintTable(win,L,live)
    win.finish:SetShown(not not (leader and F.guild.active() and F.guild.key and not b.distributed))
    win.reply:SetShown(not not L.canAnswer(b,d))
    win.roll:SetShown(not not (leader and d))
    win.give:SetShown(not not (leader and d))
    win.start:SetShown(not not (leader and d))
    win.startAll:SetShown(not not (leader and d))
    local count=0
    if leader then
        for _,v in ipairs(b.drops) do if L.canStart(b,v) then count=count+1 end end
    end
    win.startAll.label:SetText(T("Start all").." ("..count..")")
    enable(win.start,L.canStart(b,d))
    enable(win.startAll,count>0)
    win.shareRoll:SetShown(not not (leader and d and d.rolled and not F.preview))
    enable(win.roll,d and d.started and not d.rolled and not d.winner)
    local ok,reason=L.candidate(b,d,selected)
    if not ok then confirm=nil end
    enable(win.give,ok)
    win.give.label:SetText(confirm and T("Confirm give") or T("Give Loot"))
    win.note:SetText(color(leader and (d and d.winner and T("Award recorded") or
        (L.pending and T("Waiting for loot receipt...") or ((selected and selected.."   /   " or "")..(T(reason) or (confirm and T("Click again to confirm") or T("Ready"))))))
        or T("Hover equipped items for details."),muted))
end
function L.open()
    if not win then build() end
    local run=F.preview and F.preview.run or L.run
    if not run and not F.preview then
        for _,r in pairs(L.history) do if not run or r.started>run.started then run=r end end
    end
    if F.preview and not F.preview.run then run=nil end
    if run~=L.view or not win:IsShown() then
        local b=run and run.bosses[#run.bosses]
        L.select(run,b,b and (b==L.boss and L.drop or b.drops[1]))
    end
    F.hideForLoot()
    if notice then notice:Hide() end
    win:Show()
    if win.Raise then win:Raise() end
    if L.leader(L.boss) and not F.preview then F.queueInspect() end
    L.refresh()
end
