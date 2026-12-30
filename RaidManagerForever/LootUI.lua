local _,F=...
local T=F.T
local L,u=F.Loot,F.ui
local text,button,color=u.text,u.button,u.color
local gold,muted="ffd681","abbaca"
local colors={"answerNeed","answerUpgrade","answerOffspec","answerPass"}
local win,menu,selected,confirm,archive,sure,sureCall
local ballot,notice,sync,dock,host
local cards={}
local tableW,tableH,voteW,voteH,gap=968,608,448,172,10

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
    -- Same scale as the main window, shrunk only when the windows would not fit.
    local zoom=(F.guild.settings.uiScale or 85)/100
    local best,cols,wide,high,stackW,stackH=0,1
    local extra=(invite and 56+gap or 0)+(chat and 70+gap or 0)
    for n=1,math.max(1,#active) do
        local rows=math.ceil(#active/n)
        local w=#active>0 and n*(voteW+gap)-gap or chat and voteW or invite and 280 or 0
        local h=math.max(0,rows*(voteH+gap)+extra-gap)
        local totalW=w+(hasTable and tableW+(w>0 and gap or 0) or 0)
        local totalH=math.max(h,hasTable and tableH or 0)
        local scale=math.min(zoom,width/totalW,height/totalH)
        if scale>best then
            best,cols,wide,high,stackW,stackH=scale,n,totalW,totalH,w,h
        end
    end
    local key=table.concat({wide,high,left,best,zoom,UIParent:GetWidth()},":")
    if key~=dock.layout or not dock:IsShown() then
        dock.layout=key
        dock:ClearAllPoints()
        dock:SetSize(wide,high)
        dock:SetScale(best)
        local margin=math.max(10,math.min(110,(height-high*best)/2))
        -- Centred, moved right only as far as needed to clear the Developer panel.
        local shift=math.max(0,left-(UIParent:GetWidth()-wide*best)/2)
        dock:SetPoint("BOTTOM",UIParent,"BOTTOM",shift/best,margin/best)
    end
    dock:Show()
    local function place(frame,x,y)
        frame:ClearAllPoints()
        frame:SetScale(best)
        frame:SetPoint("TOPLEFT",dock,"TOPLEFT",x,-y)
    end
    if hasTable then place(win,0,(high-tableH)/2) end
    local x=hasTable and tableW+gap or 0
    local y=high-stackH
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
    -- First of all: a script cut short must not leave an empty window on the screen.
    f:Hide()
    f:SetSize(w,h)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() dock:StartMoving() end)
    f:SetScript("OnDragStop",function() dock:StopMovingOrSizing() end)
    f:SetFrameStrata("DIALOG")
    u.style(f,"window")
    -- Short of the corners it would otherwise stick out past.
    u.style(u.panel(f,6,0,w-12,3),"accentLine")
    -- Same size and column as the note button on the cards.
    if not noClose then f.close=button(f,w-44,9,32,30,"X",function() f:Hide() end) end
    table.insert(UISpecialFrames,name)
    return f
end
local function enable(b,ok)
    b:SetEnabled(not not ok)
    u.active(b,ok)
    u.tint(b.label,ok and "e2e8f0" or "687792")
end
function L.visible() return win and win:IsShown() end
function L.closeVote()
    ballot=nil
    F.notify.set("loot",{})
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
    selected,confirm,sure,sureCall=nil,nil,nil,nil
    if menu then menu:Hide() end
    F.refresh()
end
local function runTitle(run)
    return date("%d.%m.%y",run.started).."   "..run.raid.."   "..(run.lockID or (run.simulated and "TEST" or T("pending")))
end
-- The raid of the live table: its date is this evening's, also when the lockout goes on.
local function liveTitle(run)
    local choice=not F.preview and not F.raiding() and F.guild.lootChoice
    if choice then run=choice.run end
    local raid=run and run.raid or L.place()
    if not raid then return "-" end
    local first=choice and run.bosses[1] or run and L.tonight(run)[1]
    return date("%d.%m.%y",first and first.at or GetServerTime()).."   "..raid
        ..(run and "   "..(run.lockID or T(run.simulated and "TEST" or "pending")) or "")
end
local function dropTitle(d)
    return d and ("#"..d.index.."   "..u.item(d.id)) or T("No drops recorded")
end
-- The dropdowns of the live table. What is shown now is highlighted, and the
-- list opens on the page that holds it.
local function choose(which,x)
    if menu:IsShown() and menu.which==which then menu:Hide() return end
    local entries,current={},nil
    local function entry(label,fn,id,on)
        entries[#entries+1]={title=label,fn=fn,id=id,on=on}
        if on then current=#entries end
        return entries[#entries]
    end
    if which==2 and L.view then
        for _,b in ipairs(L.tonight(L.view)) do
            entry(u.stamp(b.at).."    "..b.name.."  ("..#b.drops..")",function()
                L.select(L.view,b,b.drops[1])
            end,nil,b==L.boss)
        end
    elseif which==3 and L.boss then
        for _,d in ipairs(L.boss.drops) do
            local status=d.winner and T("Given") or d.calling and T("Listening") or d.started and T("Voting") or L.leader(L.boss) and T("Ready") or ""
            entry(dropTitle(d).."  "..status,function() L.select(L.view,L.boss,d) end,d.id,d==L.drop).drop=d
        end
    elseif which==4 and F.guild.lootChoice then
        for _,id in ipairs(F.guild.lootChoice.list) do
            local event=F.guild.db.EVENTS[id]
            if event and not event.deleted then
                entry(u.stamp(event.startTs).."    "..F.guild.plain(event.title).."  ("..F.hub.nick(event.owner)..")",function() F.guild.chooseEvent(id) end)
            end
        end
    end
    menu:Hide()
    if #entries==0 then return end
    menu.which=which
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",win,"TOPLEFT",math.min(x,tableW-menu.widthLimit-16),-105)
    menu.list:update(entries,true,current)
    menu:Show()
end
-- The note button: the addon's speech-bubble icon, gold and framed once a note exists.
local function noteButton(parent,x,y,action)
    local b=button(parent,x,y,32,30,"",action)
    local function show(note)
        F.hub.symbol(b,7,7,6,18,note and gold or muted)
        u.active(b,note~=nil)
    end
    show()
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(self.author or T("Raid note"),u.rgb("tipNote"))
        GameTooltip:AddLine(self.value or (action and T("Add a note before choosing your answer.") or T("No note")),1,1,1,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    function b:update(author,note)
        self.author,self.value=author,note
        show(note)
    end
    return b
end
local function plain(n) return n>0 and "+"..n or tostring(n) end
local function signed(n) return n>0 and color("+"..n,"live") or color(tostring(n),"balanceDown") end
-- The history names its item in plain text: no box, hover light or press, as
-- nothing opens from here. Only the tooltip and Shift-click remain.
local function buildHeading(view)
    local frame=u.panel(view,16,48,44,44)
    local picture=frame:CreateTexture(nil,"ARTWORK")
    picture:SetAllPoints()
    picture:SetTexCoord(.07,.93,.07,.93)
    F.ThemeManager.mask(frame,picture)
    local head={picture=picture,name=text(view,72,47,600,22),about=text(view,72,70,880,22,"","GameFontHighlightSmall")}
    local hover=u.panel(view,16,48,44,44)
    head.hover=hover
    hover:EnableMouse(true)
    hover:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_CURSOR_RIGHT")
        GameTooltip:SetItemByID(self.id)
        GameTooltip:Show()
    end)
    hover:SetScript("OnLeave",function() GameTooltip:Hide() end)
    hover:SetScript("OnMouseUp",function(self) u.shiftLink(self.id) end)
    return head
end
-- A small checkbox in the colours of the settings pages.
local function tickBox(parent,x,y,fn) return button(parent,x,y,18,18,"",fn) end
local function tick(box,on,ok)
    u.style(box,on and "checked" or "check")
    if on then F.hub.symbol(box,15,1,1,16,"checkMark") end
    if box.glyph then box.glyph:SetShown(on and true or false) end
    box:SetEnabled(not not ok)
    box:SetAlpha(ok and 1 or .45)
end
-- The roll bonus of one row in the live table: what the coming roll takes, and for the one
-- who rolls a tick to leave a penalty out. Points the player chose have no tick. A grey
-- number stays with the player.
local function bonusCell(state,r)
    if r.bonus then return signed(r.bonus) end
    local d,B=state.drop,F.bonus
    if not r.answer or r.answer>3 or r.auto or not d.started or d.rolled or r.roll then return "" end
    local n,on=B.ready(r.name)
    if not n or n==0 then return "" end
    local manager=B.manages(B.current())
    local why
    if not L.competes(d,r) then why="Somebody answered higher or has a better priority."
    elseif n>0 and not r.use then why="The player did not tick their bonus." end
    if why then
        if manager then return color(plain(n),muted),nil,why end
        return ""
    end
    if n>0 then
        if manager then return signed(n),nil,"The player chose to use the bonus: it counts in this roll." end
        return color(plain(n),muted)
    end
    local applies=on and not B.skipped(d,r.name)
    if manager and L.leader(state.boss) then
        return applies and signed(n) or color(plain(n),muted),{on=applies,ok=not B.off()},
            B.off() and "Penalties are switched off for the whole raid."
            or applies and "The penalty counts in this roll. Untick to leave it out." or "Left out of this roll."
    end
    return (applies or manager) and color(plain(n),muted) or ""
end
-- While players roll themselves: who is still to roll, and for the one who listens a grey
-- number in brackets that does not count. A star: rolled more than once.
local function rollCell(state,r)
    local d=state.drop
    local no=state==L and L.leader(state.boss) and L.refused(d,r.name)
    if r.roll then return r.roll..(no and color(" *",muted) or "") end
    if no then return color("("..no.roll..")",muted) end
    if state==L and d.calling and not d.winner and L.wants(r) and (F.preview or F.roster[r.name]) then return color(T("waits"),gold) end
    return ""
end
local function toggleSkip(d,name)
    local B=F.bonus
    -- A switch heard from a raid leader of an earlier version is taken off by the same tick.
    if B.off(name) then
        B.setOff(name,false)
        B.skip(d,name,false)
    else B.skip(d,name,not B.skipped(d,name)) end
    L.refresh()
end
-- The calendar owns an independent selection. Only the live table wires up loot actions.
local function buildTableBody(win,state,pause)
    local history=state~=L
    local function picker(x,w,label,i)
        text(win,x,44,w,18,color(label,muted),"GameFontHighlightSmall")
        local b=button(win,x,64,w,36,"",function() choose(i,math.min(x,610)) end)
        b.label:SetJustifyH("LEFT")
        return b
    end
    if history then win.head=buildHeading(win)
    else
        -- Not a list: past raids are in the calendar.
        text(win,16,44,318,18,color("RAID   /   LOCKOUT",muted),"GameFontHighlightSmall")
        win.run=u.panel(win,16,64,318,36)
        u.style(win.run,"inset")
        win.run.label=text(win.run,0,0,306,36)
        win.boss=picker(344,256,"BOSS",2)
        win.dropIcon=u.icon(win,610,64,36,function() choose(3,610) end)
        win.item=picker(652,300,"DROP",3)
        win.item.base=win.item.variant
        u.tipTarget(win.item)
    end
    win.status=text(win,17,106,930,24,"","GameFontHighlightSmall")
    for _,h in ipairs({{28,"PLAYER",195},{232,"CLASS",100},{338,"ANSWER",130},{474,"WISH",96},
        {576,"EQUIPPED",95},{676,"NOTE",50},{731,"ROLL",60},{796,"BONUS",60},{861,"TOTAL",90}}) do
        -- The live table keeps a tick before the bonus.
        local x=h[2]=="BONUS" and not history and 814 or h[1]
        text(win,x,137,h[3],20,color(h[2],muted),"GameFontHighlightSmall")
    end
    if not history then
        -- The tick of the column: the penalties of the whole raid.
        win.all=tickBox(win,792,138,function()
            F.bonus.setOff("*",not F.bonus.off())
            L.refresh()
        end)
        if win.all.HookScript then
            win.all:HookScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_TOP")
                GameTooltip:SetText(T("Penalties of the whole raid. Points a player chose always count."),1,1,1,1,true)
                GameTooltip:Show()
            end)
            win.all:HookScript("OnLeave",function() GameTooltip:Hide() end)
        end
        win.all:Hide()
    end
    win.rows=u.list(win,16,161,936,382,10,function(row,w,h)
        pause()
        row.player=text(row,12,0,200,h)
        row.class=text(row,216,0,102,h,"","GameFontHighlightSmall")
        row.answer=text(row,322,0,132,h)
        row.wish=text(row,458,0,60,h)
        row.reward=u.icon(row,520,1,h-2)
        row.gear={u.icon(row,560,1,h-2),u.icon(row,597,1,h-2)}
        row.letter=noteButton(row,660,1)
        row.roll=text(row,715,0,58,h)
        row.bonus=text(row,history and 780 or 798,0,history and 58 or 44,h)
        if not history then
            row.use=tickBox(row,775,(h-18)/2,function() toggleSkip(L.drop,row.entry.name) end)
            row.use:Hide()
            -- Why the number is grey; a click still picks the row.
            row.hint=u.panel(row,772,0,70,h)
            row.hint:EnableMouse(true)
            row.hint:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_TOP")
                GameTooltip:SetText(T(self.why),1,1,1,1,true)
                GameTooltip:Show()
            end)
            row.hint:SetScript("OnLeave",function() GameTooltip:Hide() end)
            row.hint:SetScript("OnMouseUp",function() row:GetScript("OnClick")(row) end)
            row.hint:Hide()
            row.use:SetFrameLevel(row.hint:GetFrameLevel()+1)
        end
        if not history then
            -- A roll that does not count, for the one who listens.
            row.rollHint=u.panel(row,711,0,60,h)
            row.rollHint:EnableMouse(true)
            row.rollHint:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_TOP")
                GameTooltip:SetText(self.why,1,1,1,1,true)
                GameTooltip:Show()
            end)
            row.rollHint:SetScript("OnLeave",function() GameTooltip:Hide() end)
            row.rollHint:SetScript("OnMouseUp",function() row:GetScript("OnClick")(row) end)
            row.rollHint:Hide()
        end
        row.total=text(row,845,0,75,h)
        row:SetScript("OnClick",function(self)
            if state.pick then return state.pick(self.entry.name) end
            if state~=L or not L.leader(L.boss) or L.drop.winner then return end
            selected,confirm=self.entry.name,nil
            L.refresh()
        end)
    end,function(row,r)
        local won=state.drop.winner==r.name
        local member=state==L and not F.preview and L.live(state.boss) and F.roster[r.name]
        local away=member and member.unit and not UnitIsConnected(member.unit)
        row.player:SetText(away and r.name.."   "..T("Offline") or r.name)
        u.tint(row.player,away and "687792" or F.hub.classHex(r.name,r.class))
        row.class:SetText(color(r.class or "?",muted))
        row.answer:SetText(r.answer and color(r.auto and T("Auto Pass") or T(L.labels[r.answer]),colors[r.answer]) or color(state.drop.started and T("Waiting") or "-",muted))
        row.wish:SetText(r.p and "P"..r.p or "-")
        row.letter:update(r.name,r.note)
        for i,v in ipairs(row.gear) do
            local equipped=r.gear and r.gear[i] or 0
            u.setIcon(v,equipped)
            v.wishes={}
            -- In the history an empty slot would only be a button that does nothing.
            v:SetShown(equipped>0 or i==1 and not history)
            if history then F.hub.still(v) end
        end
        local head=state.drop.id
        local reward
        if F.questHead[head] then
            local record=(state==L and F.preview or F).db[r.name]
            reward=r.reward or record and F.partner(record.wishlist,head)
        end
        row.reward:SetShown(reward~=nil)
        if reward then
            u.setIcon(row.reward,reward)
            row.reward.wishes=u.pairList(head,reward)
        end
        if history then
            F.hub.still(row.reward)
            F.hub.still(row.letter)
            row.letter:SetShown(r.note~=nil)
        end
        row.roll:SetText(rollCell(state,r))
        if not history then
            local no=L.leader(state.boss) and L.refused(state.drop,r.name)
            row.rollHint.why=no and no.text
            row.rollHint:SetShown(no and true or false)
        end
        if history then row.bonus:SetText(r.bonus and signed(r.bonus) or "")
        else
            local value,box,why=bonusCell(state,r)
            row.bonus:SetText(value)
            row.use:SetShown(box~=nil)
            if box then tick(row.use,box.on and box.ok,box.ok) end
            row.hint.why=why
            row.hint:SetShown(why~=nil)
        end
        row.total:SetText(r.roll and tostring(L.total(r)) or "")
        row:EnableMouse(not not (state.pick or state==L and L.leader(L.boss) and not L.drop.winner))
        u.active(row,(state==L and selected or state.selected)==r.name or won)
        -- A reader of the history cannot pick anyone: flat rows, not buttons.
        if history and not state.pick then u.style(row,won and "cardSelected" or "inset") end
    end)
    win.empty=text(win,32,218,904,60,"","GameFontHighlight","CENTER")
end
local function buildMenu(win,pause)
    local width=342
    local menu=u.panel(win,0,0,width,290)
    menu:Hide()
    local made=0
    menu.widthLimit=width
    u.style(menu,"popup")
    menu:SetFrameLevel(win:GetFrameLevel()+12)
    menu:EnableMouse(true)
    menu.list=u.list(menu,6,6,width-12,278,8,function(row)
        made=made+1
        if made%3==0 then pause() end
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
        u.active(row,e.on)
        -- A drop somebody needs takes the priority's colour; the shown one keeps a bright edge.
        local need=e.drop and L.need(e.drop)
        if need then u.style(row,"wishP"..need,e.on and "selected" or nil) end
    end)
    win.menu=menu
end
-- How the item got to its owner, when it was not straight from the boss.
local function origin(d)
    for i=#(d.log or {}),1,-1 do
        local v=d.log[i]
        if v.winner then
            if v.winner~=d.winner then return "" end
            if v.by then return color("  ("..T("changed by").." "..v.by..", "..u.stamp(v.at)..")",muted) end
            return v.from and color("  ("..T("traded by").." "..v.from..")",muted) or ""
        end
    end
    return ""
end
local function paintTable(win,state,live)
    local b,d=state.boss,state.drop
    local history=state~=L
    if history then
        local head=win.head
        local name,texture=u.item(d.id)
        head.picture:SetTexture(texture)
        head.name:SetText(name)
        head.about:SetText(color(b.name,gold).."     "..color(runTitle(state.view),muted))
        head.hover.id=d.id
        head.hover:SetSize(64+head.name:GetStringWidth(),44)
    else
        win.run.label:SetText("   "..liveTitle(state.view))
        win.boss.label:SetText("   "..(b and b.name or T("No boss kills")))
        win.item.label:SetText("   "..dropTitle(d))
        win.item.id=d and d.id
        u.setIcon(win.dropIcon,win.item.id)
        local need=d and L.need(d)
        u.style(win.item,need and "wishP"..need or win.item.base)
    end
    local rows=d and d.rows and L.rows(d) or {}
    if state.pick and d then
        -- Everybody who was there can turn out to be the recipient.
        local names={}
        for name in pairs(b.players or {}) do if not d.rows[name] then names[#names+1]=name end end
        table.sort(names)
        for _,name in ipairs(names) do
            local class=b.players[name]
            rows[#rows+1]={name=name,class=type(class)=="string" and class or nil}
        end
    end
    local answers=0
    for _,r in ipairs(rows) do if r.answer then answers=answers+1 end end
    local phase=d and (d.winner and T("Assigned") or not history and d.calling and T("Players roll") or not history and d.started and T("Voting") or live and T("Not started") or T(history and "History" or "Closed"))
    local came,all=0,0
    if d and d.calling then came,all=L.rolledCount(d) end
    win.status:SetText(d and (phase.."    "..answers.." / "..#rows.." "..T("answered").."     "..u.stamp(d.at)
        ..(d.calling and "     "..(d.winner and T("Players rolled themselves") or color(T("Rolled: %d of %d"):format(came,all),gold)) or "")
        ..(d.roller and "     "..T("Rolled by").." "..F.hub.nick(d.roller) or "")
        ..(d.winner and color("      "..T("Received by").." ",gold)..F.hub.nick(d.winner)..origin(d) or "")
        ..(live and not F.preview and F.locked() and "     "..T("Raid chat   /   Confirm with Enter") or "")) or "")
    win.rows:update(rows,win.previous~=d)
    win.previous=d
    win.empty:SetText(#rows>0 and "" or history and T(d and "No player responses recorded" or "No drops recorded") or (b and T(live and not L.masterLoot() and "Not Master Loot: only received items are recorded." or "No drops yet. Open the boss loot.") or
        (F.preview and T("Select drops and click Kill boss.")
            or T(F.raiding() and "No kills this evening. Past raids are in the calendar." or "Choose the event for this raid. Its loot will be in the calendar."))))
end
-- Event history never selects a live run or opens a ballot: a list of the whole
-- raid, and behind each item the loot table of that item alone.
local paintEvent
local function itemTip(widget,id)
    widget.enter=function()
        GameTooltip:SetOwner(widget,"ANCHOR_CURSOR_RIGHT")
        GameTooltip:SetItemByID(id)
        GameTooltip:Show()
    end
end
-- Who got the item, and the winning roll with its bonus, when there was one.
local function outcome(boss,d)
    if not d.winner then return color(T("Not given"),muted),"" end
    local row=d.rows and d.rows[d.winner]
    local class=row and row.class or boss.players and boss.players[d.winner]
    local roll=row and row.roll and tostring(L.total(row)) or ""
    if roll~="" and row.bonus then roll=roll.."  ("..signed(row.bonus)..")" end
    return F.hub.nick(d.winner,type(class)=="string" and class or nil),roll
end
local function paintList()
    local state,s=archive.state,archive.list
    local run,items=state.view,0
    for _,b in ipairs(run.bosses) do items=items+#b.drops end
    s:begin()
    s.frame:Show()
    s:label(16,47,600,22,runTitle(run),nil,14,true)
    s:label(16,70,600,22,T("Bosses %d   /   Items %d"):format(#run.bosses,items),muted,11)
    s:label(592,70,360,22,T("Click an item for answers and rolls."),muted,11,false,"RIGHT")
    for _,h in ipairs({{76,"ITEM"},{506,"RECEIVED BY"},{766,"ROLL"}}) do
        s:label(h[1],106,170,18,T(h[2]),muted,11)
    end
    local list=s:scroll("raid",16,128,936,tableH-144)
    list:begin()
    local y=0
    for _,b in ipairs(run.bosses) do
        local h=38+math.max(1,#b.drops)*36
        list:box(0,y,list.w,h,"panel")
        list:box(12,y+33,list.w-24,1,"divider")
        list:label(16,y+4,560,28,b.name,gold,14,true)
        list:label(list.w-216,y+4,200,28,u.stamp(b.at),muted,11,false,"RIGHT")
        local top=y+36
        if #b.drops==0 then list:label(60,top,400,32,T("No drops recorded"),muted) end
        for _,d in ipairs(b.drops) do
            local function open()
                if not u.shiftLink(d.id) then state.select(run,b,d) end
            end
            list:card(24,top,list.w-32,32,false,open)
            local name,texture=u.item(d.id)
            local pic=list:get("image",30,top+3,26,26)
            pic:SetTexture(texture)
            pic:SetTexCoord(.07,.93,.07,.93)
            F.ThemeManager.mask(list.frame,pic)
            list:label(60,top,420,32,name)
            local winner,roll=outcome(b,d)
            list:label(490,top,250,32,winner)
            list:label(750,top,160,32,roll)
            -- Only the picture and the name explain the item.
            local hover=list:playerHover(28,top,454,32,nil,open)
            hover.drop=d
            itemTip(hover,d.id)
            top=top+36
        end
        y=y+h+10
    end
    if #run.bosses==0 then list:label(16,8,list.w-32,32,T("No kills recorded yet."),muted) y=48 end
    list:finish(math.max(0,y-10),state.top and 0 or nil)
    state.top=nil
end
local function paintDetail()
    local state,view=archive.state,archive.detail
    paintTable(view,state,false)
    local drops=state.boss.drops
    for i,icon in ipairs(view.icons) do
        local d=drops[i]
        -- A lone item has nothing to switch to.
        icon:SetShown(d~=nil and #drops>1)
        if d then
            u.setIcon(icon,d.id)
            u.active(icon,d==state.drop)
        end
    end
    local name,d=state.selected,state.drop
    view.hint:SetShown(not state.pick)
    view.change:SetShown(state.pick~=nil)
    view.change.label:SetText(name and T(state.sure and "Confirm: %s" or "New recipient: %s"):format(name) or T("Select the new recipient"))
    enable(view.change,name~=nil and d.winner~=name)
end
function paintEvent()
    local detail=archive.state.drop~=nil
    archive.detail:SetShown(detail)
    if detail then
        archive.list.frame:Hide()
        paintDetail()
    else paintList() end
end
local readyArchive=u.staged(function(pause)
    local archive=u.panel(F.hub.dialog.frame,0,0,tableW,tableH)
    archive:Hide()
    local state={}
    archive.state=state
    archive.list=F.hub.surface(archive,0,0,tableW,tableH,1)
    local view=u.panel(archive,0,0,tableW,tableH)
    archive.detail=view
    buildTableBody(view,state,pause)
    view.icons={}
    for i=1,16 do
        if i%8==1 then pause() end
        view.icons[i]=u.icon(view,16+(i-1)*42,554,36,function()
            local d=state.boss.drops[i]
            if not u.shiftLink(d.id) then state.select(state.view,state.boss,d) end
        end)
    end
    view.back=button(view,tableW-383,9,160,28,"Back",function() state.select(state.view) end)
    view.hint=text(view,tableW-275,552,257,38,color("Hover equipped items for details.",muted),"GameFontHighlightSmall","RIGHT")
    -- Without a drop this is the list; it keeps its place while an item is open.
    function state.select(run,b,d)
        if d~=state.drop then state.selected,state.sure=nil,nil end
        state.view,state.boss,state.drop=run,b,d
        GameTooltip:Hide()
        paintEvent()
    end
    view.change=button(view,tableW-275,557,259,32,"",function()
        if not state.sure then state.sure=true return paintEvent() end
        local saved=F.guild.correctLoot(state.event,state.boss,state.drop,state.selected)
        state.selected,state.sure=nil,nil
        for _,b in ipairs(saved and saved.bosses or {}) do
            if b.at==state.boss.at and b.name==state.boss.name then
                return state.select(saved,b,b.drops[state.drop.index])
            end
        end
        -- The list must show the corrected copy too.
        if saved then state.view=saved end
        paintEvent()
    end)
    archive:SetScript("OnHide",function() GameTooltip:Hide() end)
    return archive
end)
function L.openEvent(run,attendance,event)
    archive=readyArchive(function()
        -- Built in a fight, a moment after the click: the window may be closed by now.
        if F.mainVisible() then L.openEvent(run,attendance,event) end
    end)
    if not archive then return end
    local dialog=F.hub.modal(tableW,tableH,T("Raid Loot").."    •    "..T(event and not F.preview and F.guild.active() and F.guild.edit() and "History" or "History   /   Read only"))
    local state=archive.state
    state.event,state.selected,state.sure,state.pick=event,nil,nil,nil
    if event and not F.preview and F.guild.active() and F.guild.edit() then
        state.pick=function(name)
            state.selected,state.sure=name~=state.selected and name or nil,nil
            paintEvent()
        end
    end
    dialog.content=archive
    archive:Show()
    if attendance then dialog:button(tableW-215,9,160,28,T("Attendance"),attendance,"soft") end
    state.top=true
    state.select(run)
end

-- /rmf roll: the balances of one roster, apart from the loot table. A raid leader or an
-- officer gives points; anyone else sees their own balance in each roster.
local bonus
local B
-- Outside a raid the roster is only looked at; in a raid it is the raid's.
local looked
local function leads()
    if F.preview then return not F.preview.asRaider end
    local role=F.guild.role(F.name)
    return F.guild.admin(F.name) or role=="Raid Leader"
end
local function shownRoster()
    if F.preview or F.raiding() then return B.current() end
    if not B.rosterName(looked) then
        local mine=B.managed()
        looked=#mine==1 and mine[1] or nil
    end
    return looked,looked and "look" or #B.managed()>0 and "several" or "none"
end
local function history(row)
    local e=row.entry
    if not e or not e.roster then return end
    local list=B.history(e.name,e.roster)
    if #list==0 then return end
    GameTooltip:SetOwner(row,"ANCHOR_TOPLEFT")
    GameTooltip:SetText(e.name.."   /   "..(B.rosterName(e.roster) or ""),1,1,1,1,true)
    for i=1,math.min(10,#list) do
        local op=list[i]
        local what=op.item and T("used on %s"):format((u.item(op.item)))
            or type(op.back)=="number" and T("returned: %s"):format((u.item(op.back))) or (op.by or "")
        GameTooltip:AddDoubleLine(u.stamp(op.at).."   "..what,signed(op.n),.8,.84,.9,1,1,1)
    end
    GameTooltip:Show()
end
local paintBonus
local readyBonus=u.staged(function(pause)
    local w=window("RaidManagerForeverBonusWindow",500,564)
    w:SetPoint("CENTER")
    w:SetClampedToScreen(true)
    w:SetScript("OnDragStart",function() w:StartMoving() end)
    w:SetScript("OnDragStop",function() w:StopMovingOrSizing() end)
    text(w,16,9,420,31,"Roll bonus","GameFontNormalLarge")
    text(w,16,42,470,20,"Per roster. Penalties are switched on and off in the loot table.","GameFontHighlightSmall")
    w.rosterCaption=text(w,16,70,90,28,color("ROSTER",muted),"GameFontHighlightSmall")
    w.roster=button(w,110,70,374,28,"",function()
        w.picking=not w.picking
        paintBonus()
    end)
    w.status=text(w,16,102,468,34,"","GameFontHighlightSmall")
    w.status:SetWordWrap(true)
    w.who=text(w,28,140,180,20,color("PLAYER",muted),"GameFontHighlightSmall")
    w.sum=text(w,226,140,80,20,color("BALANCE",muted),"GameFontHighlightSmall")
    -- Typed numbers belong to players, not to the pooled rows.
    local typed={}
    local function add(row,sign)
        local name=row.entry.name
        local n=math.floor(math.abs(tonumber(typed[name]) or 0))
        if n==0 then row.field:SetFocus() return end
        typed[name]=nil
        row.field:ClearFocus()
        if not B.add(name,sign*n,row.entry.roster) then typed[name]=tostring(n) end
        L.refresh()
    end
    w.rows=u.list(w,16,164,468,350,9,function(row,_,h)
        pause()
        row.player=text(row,12,0,192,h)
        row.balance=text(row,210,0,60,h)
        local box=u.panel(row,278,3,70,h-6)
        u.style(box,"input")
        row.box=box
        row.field=CreateFrame("EditBox",nil,box)
        row.field:SetPoint("TOPLEFT",box,"TOPLEFT",8,0)
        row.field:SetPoint("BOTTOMRIGHT",box,"BOTTOMRIGHT",-8,0)
        row.field:SetAutoFocus(false)
        row.field:SetMaxLetters(3)
        u.font(row.field,13)
        row.field:SetScript("OnTextChanged",function(self,user)
            if user and row.entry then typed[row.entry.name]=self:GetText() end
        end)
        row.field:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        row.field:SetScript("OnEnterPressed",function() add(row,1) end)
        row.plus=button(row,356,3,48,h-6,"+",function() add(row,1) end)
        row.minus=button(row,412,3,48,h-6,"−",function() add(row,-1) end)
        row:SetScript("OnEnter",history)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end,function(row,e)
        if row.name~=e.name then row.field:ClearFocus() end
        row.name=e.name
        row.player:SetText(e.label or e.name)
        u.tint(row.player,e.label and "e2e8f0" or F.hub.classHex(e.name,e.class))
        local n=e.balance
        row.balance:SetText(not n and color("—",muted) or n==0 and color("0",muted) or signed(n))
        row.field:SetText(typed[e.name] or "")
        for _,v in ipairs({row.box,row.plus,row.minus}) do v:SetShown(e.edit or false) end
    end)
    pause()
    w.picker=u.list(w,16,140,468,374,10,function(row,_,h)
        pause()
        row.title=text(row,12,0,440,h)
        row:SetScript("OnClick",function()
            local id=row.entry.id
            w.picking=nil
            if not F.preview and not F.raiding() then looked=id else B.choose(id) end
            paintBonus()
        end)
    end,function(row,e)
        row.title:SetText(B.rosterName(e.id) or "")
        u.active(row,e.on)
    end)
    w.empty=text(w,32,210,436,60,"","GameFontHighlight","CENTER")
    w.empty:SetWordWrap(true)
    w.old=button(w,16,524,468,28,"",function()
        B.migrate(shownRoster())
        paintBonus()
    end)
    return w
end)
paintBonus=function()
    if not bonus or not bonus:IsShown() then return end
    if not B.available() then return bonus:Hide() end
    local manager=leads()
    local id,why,title
    if manager then
        if F.preview or F.raiding() then id,why,title=B.current() else id,why=shownRoster() end
    end
    local managed=manager and B.managed() or {}
    if #managed==0 then bonus.picking=nil end
    local can=id and B.manages(id)
    bonus.rosterCaption:SetShown(manager)
    bonus.roster:SetShown(manager)
    bonus.roster.label:SetText(B.rosterName(id) or T("Choose a roster"))
    enable(bonus.roster,#managed>(id and can and 1 or 0))
    local status
    if not manager then status=T("Your balances")
    elseif id and not can then status=T("You cannot change the balances of this roster.")
    elseif why=="event" then status=T("From the calendar event: %s"):format(title or "")
    elseif why=="chosen" then status=T("Chosen for this raid.")
    elseif why=="own" then status=T("No calendar event for this raid: your roster.")
    elseif why=="look" then status=T("Outside a raid: the roster's players and their balances.")
    elseif why=="several" and (F.preview or F.raiding()) then status=T("Several rosters fit this raid. Choose one.")
    elseif why=="several" then status=T("Choose a roster.")
    else status=T("You cannot give points: you have no roster. Create one or ask an officer.") end
    bonus.status:SetText(color(status,why=="none" and "balanceDown" or muted))
    local list={}
    if not manager then
        for _,v in ipairs(B.own((F.preview or F).name)) do
            local label=(v.balance>0 or B.enabled((F.preview or F).name)) and v.name or v.name.."   "..color(T("off"),muted)
            list[#list+1]={name=(F.preview or F).name,label=label,roster=v.id,balance=v.balance}
        end
    else
        local names={}
        if F.preview or F.raiding() then
            for name,m in pairs((F.preview or F).roster) do names[name]=m.class or "UNKNOWN" end
        elseif id then
            local r=F.guild.db.ROSTERS[id]
            for _,key in ipairs({"core","bench"}) do
                for _,name in ipairs(r[key]) do names[name]="" end
            end
            for _,v in pairs(F.guild.db.BONUS) do
                if v.roster==id and B.balance(v.player,id)~=0 then names[v.player]="" end
            end
        end
        for name,class in pairs(names) do
            if class=="" then
                local member=F.guild.members[name]
                class=member and member.class or "UNKNOWN"
            end
            list[#list+1]={name=name,class=class,roster=id,balance=id and B.balance(name,id),edit=can}
        end
    end
    table.sort(list,function(a,b)
        if a.label then return a.label<b.label end
        return a.name<b.name
    end)
    local picking=bonus.picking
    local choices={}
    for i,rosterID in ipairs(managed) do choices[i]={id=rosterID,on=rosterID==id} end
    bonus.who:SetShown(not picking)
    bonus.sum:SetShown(not picking)
    bonus.who:SetText(color(T(manager and "PLAYER" or "ROSTER"),muted))
    bonus.rows:SetShown(not picking)
    bonus.picker:SetShown(picking or false)
    if picking then bonus.picker:update(choices) else bonus.rows:update(list) end
    bonus.empty:SetText(not manager and T("You have no roll bonus.") or
        (F.preview or F.raiding()) and T("No raid members") or id and T("This roster has no players.") or "")
    bonus.empty:SetShown(not picking and #list==0)
    local old=manager and B.left() or 0
    bonus.old:SetShown(old>0 and can and not picking or false)
    bonus.old.label:SetText(T("Move old balances to this roster (players: %d)"):format(old))
end
-- Balances and switches also show on the cards and in the table.
L.refreshBonus=function() paintBonus() L.refresh() end
function L.openBonus()
    B=F.bonus
    if not B.available() then F.say("Roll bonuses need a guild.") return end
    B.migrate()
    bonus=readyBonus(L.openBonus)
    if not bonus then return end
    L.bonusWindow=bonus
    bonus.picking=nil
    bonus:SetScale((F.guild.settings.uiScale or 85)/100)
    bonus:Show()
    if bonus.Raise then bonus:Raise() end
    paintBonus()
end

local readyTable=u.staged(function(pause)
    local win=window("RaidManagerForeverLootWindow",tableW,tableH)
    -- Header buttons end where the drop field and rows end (x=952), 8px apart.
    win.close:ClearAllPoints()
    win.close:SetPoint("TOPLEFT",win,"TOPLEFT",tableW-48,-11)
    win.close:SetSize(32,28)
    win.close.label:SetSize(24,28)
    text(win,16,9,225,31,"Raid Loot","GameFontNormalLarge")
    win.mode=text(win,178,10,362,30,"","GameFontHighlightSmall")
    -- While players roll themselves the same button is the player's roll.
    win.reply=button(win,646,11,130,28,"My answer",function()
        if L.canRoll(L.boss,L.drop) then L.rollMine(L.boss,L.drop) else L.prompt(L.boss,L.drop) end
    end)
    -- Shown only when two events suit this raid equally.
    win.event=button(win,480,11,158,28,"Choose event",function() choose(4,480) end)
    u.active(win.event,true)
    button(win,784,11,128,28,"Settings",function()
        menu:Hide()
        F.openSettings(true)
    end)
    pause()
    buildTableBody(win,L,pause)
    pause()
    win.note=text(win,17,554,326,35,"","GameFontHighlightSmall")
    win.note:SetWordWrap(true)
    win.start=button(win,348,554,126,35,"Start item",function() if L.drop then L.start(L.boss,L.drop) end end)
    win.startAll=button(win,482,554,118,35,"Start all",function() L.start(L.boss) end)
    win.shareRoll=button(win,608,554,110,35,"Share rolls",function() L.sendRoll(L.boss,L.drop,true) end)
    -- In the place of Share rolls, which comes only after a roll of the addon.
    win.call=button(win,608,554,110,35,"Players roll",function()
        local d=L.drop
        if not d then return end
        sure=nil
        if sureCall~=d and L.unanswered(d)>0 then sureCall=d return L.refresh() end
        sureCall=nil
        L.call(L.boss,d)
        L.refresh()
    end)
    win.call:SetScript("OnEnter",function(self)
        local d=L.drop
        if not d or d.winner then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(T(d.calling and "Listening for rolls" or "Players roll themselves"),1,1,1)
        GameTooltip:AddLine(T(d.calling and "The first /roll 1-100 of each player who asked for the item counts, until you give it. Restart cancels it."
            or "Announces the item in a raid warning. Players press Roll or type /roll, and the table fills in until you give the item."),nil,nil,nil,true)
        local _,why,what=L.canCall(L.boss,d)
        if why and d.started then GameTooltip:AddLine(T(why):format(what),1,.5,.5,true) end
        GameTooltip:Show()
    end)
    win.call:SetScript("OnLeave",function() GameTooltip:Hide() end)
    if win.call.SetMotionScriptsWhileDisabled then win.call:SetMotionScriptsWhileDisabled(true) end
    win.roll=button(win,726,554,80,35,"Roll",function()
        local d=L.drop
        if not d then return end
        sureCall=nil
        -- The second click: the vote starts over, or somebody has not answered yet.
        if sure~=d and (L.closed(d) or L.unanswered(d)>0) then sure=d return L.refresh() end
        sure=nil
        if L.closed(d) then L.restart(L.boss,d) else L.roll(L.boss,d) end
        L.refresh()
    end)
    win.roll:SetScript("OnEnter",function(self)
        local d=L.drop
        if not d or d.winner then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        if not L.closed(d) then
            GameTooltip:SetText(T("The addon rolls for everybody at once."),1,1,1,1,true)
            return GameTooltip:Show()
        end
        GameTooltip:SetText(T("Restart the vote"),1,1,1)
        GameTooltip:AddLine(T("The rolls are cleared and answers open again. Spent bonuses and penalties return."),nil,nil,nil,true)
        local _,why=L.canRestart(L.boss,d)
        if why then GameTooltip:AddLine(T(why),1,.5,.5,true) end
        GameTooltip:Show()
    end)
    win.roll:SetScript("OnLeave",function() GameTooltip:Hide() end)
    if win.roll.SetMotionScriptsWhileDisabled then win.roll:SetMotionScriptsWhileDisabled(true) end
    win.give=button(win,814,554,138,35,"Give Loot",function()
        if not L.candidate(L.boss,L.drop,selected) then return end
        if confirm==selected then
            confirm=nil
            L.give(L.boss,L.drop,selected)
        else confirm=selected end
        L.refresh()
    end)
    pause()
    buildMenu(win,pause)
    win:SetScript("OnHide",function()
        menu:Hide()
        confirm,sure,sureCall=nil,nil,nil
        GameTooltip:Hide()
        F.refresh()
    end)
    return win
end)

local function showEditor(card,open)
    card.field:SetShown(open)
    card.wish:SetShown(not open)
    if open then card.edit:SetFocus() else card.edit:ClearFocus() end
end

local function toggleBonus(card)
    if not card.mayUse then return end
    card.use=not card.use
    -- The bonus goes on one item only.
    if card.use then
        for _,other in ipairs(cards) do
            if other~=card then other.use=nil end
        end
    end
    L.refresh()
end
local function buildCard(index)
    local name="RaidManagerForeverLootVote"..(index==1 and "" or index)
    local card=window(name,voteW,voteH)
    card.title=text(card,12,8,385,25,"","GameFontNormal")
    card.icon=u.icon(card,12,40,46)
    card.item=text(card,68,35,324,26)
    card.wish=text(card,68,62,324,24,"","GameFontHighlightSmall")
    card.letter=noteButton(card,404,53,function()
        GameTooltip:Hide()
        showEditor(card,not card.field:IsShown())
    end)
    card.field=u.panel(card,68,61,327,28)
    u.style(card.field,"input")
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
            if L.vote(ballot,card.drop,i,edit:GetText(),card.use and card.mayUse) then
                card:Hide()
                L.refresh()
            end
        end)
    end
    -- Instead of the answers, while players roll themselves.
    card.roll=button(card,12,98,voteW-24,34,"Roll",function() L.rollMine(ballot,card.drop) end)
    card.roll:Hide()
    card.box=tickBox(card,12,141,function() toggleBonus(card) end)
    card.boxLabel=button(card,34,140,402,20,"",function() toggleBonus(card) end)
    u.style(card.boxLabel,"nav")
    card.boxLabel.label:SetJustifyH("LEFT")
    card:SetScript("OnHide",function()
        if card:IsShown() then return end
        showEditor(card,false)
        card.drop=nil
        GameTooltip:Hide()
        F.refresh()
    end)
    return card
end

-- Something to press: an answer or a roll.
local function asks(b,d) return L.canAnswer(b,d) or L.canRoll(b,d) or L.rollState(b,d)=="locked" end
local function showCard(d)
    if not asks(ballot,d) then return end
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
    free.use=row.use
    showEditor(free,false)
    free.edit:SetText(row.note or "")
    free.letter:update(nil,row.note)
    free:Show()
end
-- The card of a drop whose players roll themselves.
local function paintRoll(card,d,r,state)
    local s=F.preview or F
    showEditor(card,false)
    local answer=color(T(L.labels[r.answer]),colors[r.answer])..(r.p and "   /   P"..r.p or "")
    local line
    if state=="done" then
        line=T("Your roll: %s"):format(r.roll..(r.bonus and " "..signed(r.bonus).." = "..L.total(r) or ""))
    elseif state=="sent" then line=T("Waiting for the raid leader's table...")
    elseif state=="lost" then line=color(T("The raid leader did not see your roll. Roll again."),"balanceDown")
    elseif state=="locked" then line=T("The game hides chat in this fight. Roll after it.")
    else line=T("Your answer").."   /   "..answer end
    card.wish:SetText(line)
    enable(card.roll,state=="open" or state=="lost")
    u.active(card.roll,state=="open" or state=="lost")
    card.roll.label:SetText(T(state=="done" and "Rolled. The raid leader gives the item." or "Roll 1-100"))
    local points,on=F.bonus.ready(s.name)
    local bonus=""
    if not r.roll and points and L.competes(d,r) then
        if points>0 and r.use then bonus=T("Your bonus %s is added to this roll."):format(plain(points))
        elseif points<0 and on then bonus=T("Your penalty %s is added to this roll."):format(plain(points)) end
    end
    card.boxLabel.label:SetText(color(bonus,points and points<0 and "balanceDown" or "e2e8f0"))
    card.boxLabel:SetEnabled(false)
end
local function paintCard(card)
    local s=F.preview or F
    local d=card.drop
    local r=d.rows[s.name]
    local state=L.rollState(ballot,d)
    if not state and not L.canAnswer(ballot,d) then card:Hide() return end
    -- Restarted while the card was open: the answer it had comes back.
    if card.rolling and not state then
        card.use=r.use
        card.edit:SetText(r.note or "")
    end
    card.rolling=state~=nil
    card.roll:SetShown(card.rolling)
    card.letter:SetShown(not card.rolling)
    card.box:SetShown(not card.rolling)
    if state then
        for _,b in ipairs(card.actions) do b:Hide() end
        card.title:SetText((F.preview and "TEST   /   " or "")..ballot.name.."    "..d.index.." / "..#ballot.drops)
        u.setIcon(card.icon,d.id)
        card.item:SetText((u.item(d.id)))
        return paintRoll(card,d,r,state)
    end
    card.title:SetText((F.preview and "TEST   /   " or "")..ballot.name.."    "..d.index.." / "..#ballot.drops)
    u.setIcon(card.icon,d.id)
    card.item:SetText((u.item(d.id)))
    local wish=s.db[s.name].wishlist[d.id]
    local changed=L.cleanNote(card.edit:GetText())~=r.note
    local reward=F.questHead[d.id] and F.partner(s.db[s.name].wishlist,d.id)
    local free=L.free(d.id)
    local points,on=F.bonus.ready(s.name)
    card.mayUse=points and points>0 and not r.auto or false
    if not card.mayUse then card.use=nil end
    tick(card.box,card.use,card.mayUse)
    local label
    if not points then label=T("Use my bonus roll (the roster of this raid is not known)")
    elseif points<0 and not on then label=T("Your penalty is switched off by the raid leader")
    elseif points<0 then label=T("Penalty %s applies if nobody has a better answer or priority"):format(plain(points))
    elseif points==0 then label=T("Use my bonus roll (no points)")
    else
        label=T("Use my bonus roll %s"):format(plain(points))
        for _,other in ipairs(ballot.drops) do
            local mine=other~=d and not other.rolled and not card.use and other.rows[s.name]
            if mine and mine.use and not mine.roll then label=T("Bonus %s is on %s"):format(plain(points),(u.item(other.id))) end
        end
    end
    card.boxLabel.label:SetText(color(label,card.mayUse and "e2e8f0" or points and points<0 and "balanceDown" or muted))
    card.boxLabel:SetEnabled(card.mayUse)
    local moved=r.reported and not card.use~=not r.use
    card.wish:SetText(moved and T("Choose an answer to save your bonus choice.") or
        changed and T("Choose an answer to save your note.") or
        free and T("Everyone can Need this item") or
        (wish and T("Wishlist").."   /   P"..wish.p..(reward and "   /   "..F.itemName(reward) or "")
            ..(wish.p~=1 and "   /   "..T("Need is for P1") or "")
            or T("Need requires P1 on your wishlist")))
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
            enable(b,not r.auto and (i~=1 or free or wish and wish.p==1))
            u.active(b,r.answer==i)
        end
    end
end

-- Kept only when complete: a piece the game cut short must not be used.
local function buildNotice()
    local f=window("RaidManagerForeverLootNotice",280,56,true)
    f.open=button(f,10,12,132,34,"Loot Table",function() L.open() end)
    u.active(f.open,true)
    f.dismiss=button(f,150,12,120,34,"Dismiss",function() f:Hide() end)
    f:SetScript("OnHide",F.refresh)
    notice=f
end
local function offerTable()
    if not notice then buildNotice() end
    notice:Show()
end

-- The same news as an icon: it stays after the small window is dismissed.
local function announce(b,drops)
    local keys={}
    for _,d in ipairs(drops) do keys[#keys+1]=tostring(b.at)..":"..d.index end
    F.notify.set("loot",keys,{title="Raid loot",icon="Interface\\Icons\\INV_Misc_Bag_10",
        lines=function() return {b.name} end,
        open=function() L.open() end})
end

-- This strip is independent of the optional table. Dismiss never cancels votes.
local function buildSync()
    local f=window("RaidManagerForeverLootSync",voteW,70)
    f.note=text(f,12,6,390,22,"","GameFontHighlightSmall")
    f.send=button(f,146,33,155,28,"Send answers",function() L.sendVotes(ballot,true) end)
    f:SetScript("OnHide",F.refresh)
    sync=f
end
local function showSync()
    if F.preview or not F.locked() then return end
    if not sync then buildSync() end
    sync:Show()
end

-- Cards open in a fight too, but there the game cuts a long script short. So a raid gets them
-- built ahead, a piece a frame, and what a fight finds unbuilt is also built that way.
local AHEAD=4
local function unbuilt(n) return not notice or not sync or #cards<n end
local function buildNext()
    local ok,err=pcall(function()
        if not notice then buildNotice()
        elseif not sync then buildSync()
        else cards[#cards+1]=buildCard(#cards+1) end
    end)
    if not ok then geterrorhandler()(err) end
    return ok
end
local warming
function L.warm()
    if warming or F.preview or not F.raiding() or F.battleground() then return end
    warming=true
    local function step()
        -- L.afterCombat goes on with it.
        if InCombatLockdown() then warming=nil return end
        if unbuilt(AHEAD) and buildNext() then C_Timer.After(0,step) end
    end
    C_Timer.After(1,step)
end

-- Private invitation for the leader, before any item leaves this client.
function L.offer(b)
    if not L.leader(b) then return end
    if ballot~=b then L.closeVote() ballot=b end
    if not L.visible() then
        F.hideForLoot()
        offerTable()
        announce(b,b.drops)
    end
    L.refresh()
end
-- The icon alone, for what is not worth a window.
function L.hint(b)
    if L.leader(b) and not L.visible() then announce(b,b.drops) end
end
function L.present(b,fresh)
    if not L.live(b) then return end
    if ballot~=b then L.closeVote() ballot=b end
    if not F.preview and InCombatLockdown() then
        local need,shown=0,{}
        for _,card in ipairs(cards) do if card.drop then need=need+1 shown[card.drop]=true end end
        for _,d in ipairs(fresh) do if asks(b,d) and not shown[d] then need=need+1 end end
        if need>0 and unbuilt(need) then
            C_Timer.After(0,function()
                -- A newer boss took the ballot meanwhile: its cards are the ones to show.
                if ballot~=b then return end
                if buildNext() then L.present(b,fresh)
                -- The icon still leads to the table, where the answer can be given.
                else announce(b,fresh) end
            end)
            return
        end
    end
    local eligible=false
    for _,d in ipairs(fresh) do
        if asks(b,d) then
            if not eligible then F.hideForLoot() end
            eligible=true
            showCard(d)
        end
    end
    if eligible then
        if not L.visible() then offerTable() announce(b,fresh) end
        showSync()
    end
    L.refresh()
end

-- After /reload or a way back into the raid: the cards still without an answer.
function L.resume()
    local bosses=L.run and L.run.bosses or {}
    for i=#bosses,1,-1 do
        local b,open=bosses[i],{}
        for _,d in ipairs(b.drops) do
            local r=d.rows[F.name]
            if r and (not r.answer and L.canAnswer(b,d) or L.canRoll(b,d)) then open[#open+1]=d end
        end
        if #open>0 then return L.present(b,open) end
    end
end

-- False while the live table is still being built in a fight: again runs once it is ready.
local function tableReady(again)
    if not win then
        win=readyTable(again)
        if not win then return false end
        menu=win.menu
    end
    return true
end
-- A click on a raid loot line in chat: the cards still to answer, otherwise the table there.
function L.openLink(data)
    if F.preview then F.exitPreview() end
    if L.blocked() then F.say(L.blocked()) return end
    local stamp,id,n=data:match("^(%d+):?(%d*):?(%d*)$")
    if not stamp then L.open() return end
    local run,b,d=L.linked(tonumber(stamp),tonumber(id),tonumber(n))
    if not b then F.say("This loot is not from the current raid. Past raids are in the calendar.") return end
    local open={}
    for _,v in ipairs(b.drops) do
        local r=v.rows[F.name]
        if r and (not r.answer and L.canAnswer(b,v) or L.canRoll(b,v)) then open[#open+1]=v end
    end
    if #open>0 then return L.present(b,open) end
    if not tableReady(function() L.openLink(data) end) then return end
    L.open()
    L.select(run,b,d)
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
            T("Saved answers go to the raid leader when the fight ends."))
    end
end

-- Who has not answered, and how many of them still fight.
local function silent(d)
    local n,fighting=L.unanswered(d)
    if fighting>0 then return T("No answer yet: %d, in combat: %d. Click again to roll."):format(n,fighting) end
    return T("No answer yet: %d. Click again to roll."):format(n)
end

-- The live table shows the raid that goes on, never an earlier one: this client's own log of
-- a past raid can lack receipts and has no corrections, unlike the guild's in the calendar.
local function follow(fresh)
    local run=L.current()
    local list=run and L.tonight(run) or {}
    local shown=false
    for _,b in ipairs(list) do if b==L.boss then shown=true end end
    if not fresh and run==L.view and (shown or not L.boss and #list==0) then return end
    local b=not fresh and shown and L.boss or list[#list]
    L.select(run,b,b and (b==L.boss and L.drop or b.drops[1]))
end
function L.refresh()
    F.hub.refreshCalendar()
    if archive and archive:IsShown() then paintEvent() end
    redrawVotes()
    arrange()
    paintBonus()
    if not L.visible() then return end
    -- The raid is over, or its event has just been chosen.
    if L.blocked() then L.hideTable() return end
    follow()
    local b,d=L.boss,L.drop
    local live=L.live(b)
    local leader=L.leader(b)
    local mode=live and (leader and T("Current loot   /   Raid leader") or T("Live   /   Read only"))
        or T("Read only")
    if F.preview then mode=F.preview.asRaider and T("SIMULATION").."   /   "..mode or T("SIMULATION") end
    win.mode:SetText(color(mode,gold))
    paintTable(win,L,live)
    local switch=leader and d and not d.rolled and not d.winner and (F.preview or F.raiding())
        and F.bonus.manages(F.bonus.current())
    win.all:SetShown(not not switch)
    if switch then tick(win.all,not F.bonus.off(),true) end
    local rolling=L.canRoll(b,d)
    win.reply:SetShown(not not (rolling or L.canAnswer(b,d)))
    win.reply.label:SetText(T(rolling and "Roll 1-100" or "My answer"))
    u.active(win.reply,rolling)
    win.event:SetShown(not F.preview and F.guild.lootChoice~=nil)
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
    local again=d and L.closed(d) and not d.winner
    if not d or not leader then sure,sureCall=nil,nil end
    local canCall,why,what=L.canCall(b,d)
    if not canCall then sureCall=nil end
    win.call:SetShown(not not (leader and d and not d.rolled))
    enable(win.call,canCall)
    win.call.label:SetText(T(d and d.calling and not d.winner and "Listening" or sureCall and "Sure?" or "Players roll"))
    if d and d.calling and not d.winner then
        u.active(win.call,true)
        u.tint(win.call.label,gold)
    end
    enable(win.roll,d and d.started and not d.winner and (not L.closed(d) or L.canRestart(b,d)))
    win.roll.label:SetText(T(again and (sure==d and "Sure?" or "Restart") or sure and "Roll now" or "Roll"))
    local ok,reason=L.candidate(b,d,selected)
    if not ok then confirm=nil end
    enable(win.give,ok)
    win.give.label:SetText(confirm and T("Confirm give") or T("Give Loot"))
    -- Nobody picked yet: what the rolls wait for.
    local hint
    if leader and d and not d.winner and not selected and not L.pending then
        hint=d.calling and (not F.preview and F.locked() and T("The game hides chat in this fight: rolls are not heard until it ends.")
            or T("Listening for rolls until you give the item.")) or why and T(why):format(what)
    end
    win.note:SetText(sureCall and color(silent(d),gold) or sure and color(again and T("Click again: the rolls are cleared, the answers stay.")
        or silent(d),gold)
        or hint and color(hint,muted) or color(leader and (d and d.winner and T("Award recorded") or
        (L.pending and T("Waiting for loot receipt...") or ((selected and selected.."   /   " or "")..(T(reason) or (confirm and T("Click again to confirm") or T("Ready"))))))
        or T("Hover equipped items for details."),muted))
end
-- Why the live table does not open, or nil. Past raids are in the calendar; only the choice
-- between two events is made here at any time.
function L.blocked()
    if F.preview or F.guild.lootChoice then return end
    if not F.raiding() or F.battleground() then return "The loot table works only in a raid. Past raids are in the calendar." end
end
function L.open()
    if L.blocked() then F.say(L.blocked()) return end
    if not tableReady(L.open) then return end
    if not win:IsShown() then follow(true) end
    F.hideForLoot()
    if notice then notice:Hide() end
    F.notify.mark("loot")
    win:Show()
    if win.Raise then win:Raise() end
    if L.leader(L.boss) and not F.preview then F.queueInspect() end
    L.refresh()
end
