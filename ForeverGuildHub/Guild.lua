local _, F = ...
local H,T,S=F.hub,F.T,F.samples
local gold,muted,white,green=H.gold,H.muted,H.white,H.green
local group,filter,query,favorites=1,"All","",{}
local month,year,day,eventIndex=12,2026,24,2
local selectedMonth,selectedYear=month,year
local months={"January","February","March","April","May","June","July","August","September","October","November","December"}
local weekdays={"Mon","Tue","Wed","Thu","Fri","Sat","Sun"}
local function raidSize(n) return string.format(T("%d-player"),n) end
local names={"Persetron's 10","Kerchuk's 10","Savant's 10","20 · ZG / AQ20","40 · BWL + MC"}
local times={"Wed / Mon 20:00–23:00  •  Barrow Deeps + Karazhan Crypts","Thu 20:30–23:30  •  Farm",
    "Fri 21:00–23:30  •  Karazhan Crypts","Sat 19:30–22:30  •  Zul'Gurub + AQ20","Sun 19:00–23:00  •  Main raid"}
local function eventTitle(e)
    return e.raid.." ("..T(e.note or names[e.group])..")"
end
local function rosterModal()
    local s=H.modal(466,334,T("Create new roster"))
    s:label(18,46,420,25,T("Roster name"),muted)
    s:field(18,74,430,34,T("Evening group"))
    s:label(18,116,420,24,T("Raid size"),muted)
    local buttons={}
    for i,size in ipairs({10,20,40}) do
        buttons[i]=s:button(18+(i-1)*146,144,138,32,raidSize(size),function()
            for j,b in ipairs(buttons) do
                F.ui.style(b,i==j and "d4af37" or "0d111a",i==j and "fff0b3" or "283148")
                b.label:SetTextColor(F.ui.rgb(i==j and "0b0e16" or white))
            end
        end,i==1 and "primary" or "dark")
    end
    s:label(18,186,420,24,T("Description / schedule"),muted)
    s:field(18,214,430,34,T("Tue / Thu 20:00–23:00"))
    s:button(180,280,128,34,T("Cancel"),H.close)
    s:button(318,280,130,34,T("Create"),H.demo,"primary")
end
local function eventPopup(s,height,key)
    for i=1,s.used.field do s.pool.field[i]:ClearFocus() end
    if s.content then s.content:Hide() end
    local menu=s[key] or H.surface(s.frame,0,0,650,height,20)
    s[key]=menu
    menu:begin()
    menu.frame:SetSize(650,height)
    s.content=menu.frame
    local function dismiss()
        menu.frame:Hide()
        s.content=nil
    end
    menu:button(0,0,650,height,"",dismiss,"nav"):SetAlpha(0)
    menu.frame:Show()
    return menu,dismiss
end

-- Normalize calendar days at noon so DST changes don't shift the selected date.
local function calendarDate(y,m,d)
    return date("*t",time({year=y,month=m,day=d,hour=12}))
end
local function raidToday()
    local c=C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
    if c and c.monthDay then return calendarDate(c.year,c.month,c.monthDay) end
    return date("*t",GetServerTime())
end
local function sameDate(a,b)
    return a.year==b.year and a.month==b.month and a.day==b.day
end
local function mondayIndex(d)
    return (d.wday+5)%7+1
end
local function eventDatePicker(s,height)
    local picker
    local function selectDate(d)
        picker.raidDate=d
        picker.label:SetText(("%s, %02d.%02d.%04d"):format(T(weekdays[mondayIndex(d)]),d.day,d.month,d.year))
    end
    local function open()
        local menu,dismiss=eventPopup(s,height,"dateMenu")
        if not menu.calendar then
            menu.calendar=H.surface(menu.frame,18,223,318,310,5)
            F.ui.style(menu.calendar.frame,"101521","987632")
            menu.calendar.frame:EnableMouse(true)
            menu.calendar.frame:EnableMouseWheel(true)
        end
        local cal=menu.calendar
        local today=raidToday()
        local page=picker.raidDate
        local function choose(d)
            selectDate(d)
            dismiss()
        end
        local function draw(delta)
            page=calendarDate(page.year,page.month+delta,1)
            cal:begin()
            cal:button(12,10,28,26,"‹",function() draw(-1) end,"plain",nil,nil,18)
            cal:label(46,10,226,26,T(months[page.month]).." "..page.year,gold,14,true,"CENTER")
            cal:button(278,10,28,26,"›",function() draw(1) end,"plain",nil,nil,18)
            cal:box(12,43,294,1,"283148")
            for i,v in ipairs(weekdays) do
                cal:label(13+(i-1)*42,46,40,20,T(v),i>5 and gold or muted,12,true,"CENTER")
            end
            local first=2-mondayIndex(page)
            local outside={"101521","101521","687792"}
            local weekend={"1c1e28","292b38","ebcc87"}
            local normal={"161c2b","1e273b",white}
            local rows=math.ceil((calendarDate(page.year,page.month+1,0).day-first+1)/7)
            -- Leave the form actions visible even in a six-week month at minimum height.
            local rowHeight=math.min(32,math.floor((height-54-8-223-118)/rows))
            local footer=72+rows*rowHeight
            cal.frame:SetHeight(footer+46)
            for k=0,rows*7-1 do
                local d=calendarDate(page.year,page.month,first+k)
                local col=k%7
                local style=sameDate(d,picker.raidDate) and "primary" or sameDate(d,today) and "on"
                    or d.month~=page.month and outside or col>=5 and weekend or normal
                cal:button(13+col*42,68+math.floor(k/7)*rowHeight,40,rowHeight-3,tostring(d.day),function() choose(d) end,style)
            end
            cal:box(12,footer,294,1,"283148")
            cal:button(12,footer+9,143,26,T("Today"),function() choose(today) end,"soft")
            cal:button(163,footer+9,143,26,T("Tomorrow"),function()
                choose(calendarDate(today.year,today.month,today.day+1))
            end,"plain")
        end
        cal.frame:SetScript("OnMouseWheel",function(_,delta) draw(delta>0 and -1 or 1) end)
        draw(0)
    end

    picker=s:button(18,187,194,32,"",open,"dark",3,true)
    s.datePicker=picker
    picker.label:SetWidth(128)
    picker.glyph:SetVertexColor(F.ui.rgb(gold))
    s:button(184,194,18,18,"",nil,{"0e121b","0e121b",gold},11,nil,nil,true)
    local now=raidToday()
    selectDate(calendarDate(now.year,now.month,now.day+1))
end

-- The short leader name is a title suggestion only. Roster keys retain the surname.
local function eventFields(s,g,height)
    local leader=S.people[g.leader]
    local prefix=leader.name:match("^%S+").." "..g.size
    s:label(18,42,354,22,T("Event name"),muted)
    local title=s:field(18,65,354,32,T("Event name"),prefix)
    s:label(384,42,248,22,T("Raid").."  "..F.ui.color("("..raidSize(g.size)..")",gold),muted)
    local options={}
    for _,raid in ipairs(F.raids) do
        if raid.size==g.size then options[#options+1]=raid.name end
    end

    local selected,automatic=nil,prefix
    local function showOptions()
        local menu,dismiss=eventPopup(s,height,"raidMenu")
        local h=math.min(6,#options)*31
        local box=menu:box(384,100,248,h+8,"0d111a","665329")
        box:SetFrameLevel(menu.frame:GetFrameLevel()+3)
        local list=menu:scroll("raids",388,104,240,h)
        for i,name in ipairs(options) do
            list:button(0,(i-1)*31,list.w,30,name,function()
                selected=name
                s.raidPicker.label:SetText(name)
                -- Changing the raid must not overwrite a manually edited title.
                if title:GetText()==automatic or title:GetText()=="" then
                    automatic=prefix.." — "..name
                    title:SetText(automatic)
                end
                dismiss()
            end,selected==name and "on" or "dark",nil,true)
        end
        list:finish(#options*31,0)
    end
    local available=#options>0
    local picker=s:button(384,65,248,32,T(available and "Select a raid" or "No raids for this size"),
        available and showOptions or nil,available and "dark" or "plain",nil,true)
    s.raidPicker=picker
    picker.label:SetWidth(204)
    H.symbol(picker,11,221,8,16,available and gold or muted)
    s:label(18,103,614,22,T("Short comment"),muted)
    s:field(18,126,614,32,T("Instructions for the raid group..."))
    s:label(18,164,194,22,T("Raid date"),muted)
    eventDatePicker(s,height)
    for i,label in ipairs({"Raid start","Raid end"}) do
        local x=18+i*208
        s:label(x,164,194,22,T(label),muted)
        s:field(x,187,194,32,"",i==1 and "20:00" or "23:00")
    end
end
local function eventModal()
    local g=S.groups[group]
    local height=math.max(550,math.min(646,H.h-22))
    local s=H.modal(650,height,T("Create raid event").."   •   "..T(names[group]))
    eventFields(s,g,height)
    local heading=s:label(18,231,580,24,"",white,12,true)
    local bottom=height-106
    local bench=bottom-(#g.bench>0 and 39 or 0)
    local list=s:scroll("invites",18,259,614,bench-269)
    local invited,rows={},0
    local function add(p,source)
        if invited[p.name] then return end
        invited[p.name]=true
        local y=rows*33
        rows=rows+1
        heading:SetText(T("Event roster").."   ("..rows..")")
        list:box(0,y,list.w,29,"0d111a","222a3e")
        list:label(10,y,237,29,H.name(p),white,12,true)
        local main,off
        local function selectRole(useOff)
            local style=H.roleStyle(p.main)
            F.ui.style(main,style[1],useOff and style[2] or gold)
            main:SetAlpha(useOff and .5 or 1)
            if off then
                F.ui.style(off,"1c2637",useOff and gold or "394963")
                off:SetAlpha(useOff and 1 or .55)
            end
        end
        main=list:button(255,y+5,46,19,p.main,function() selectRole(false) end,H.roleStyle(p.main),nil,false,10)
        if p.off then off=list:button(307,y+5,46,19,p.off,function() selectRole(true) end,"plain",nil,false,10) end
        selectRole(false)
        list:label(363,y,list.w-375,29,T(source),muted,11,false,"RIGHT")
    end
    for _,id in ipairs(g.core) do add(S.people[id],"Core team") end
    list:finish(rows*33,0)
    local function append(p,source)
        add(p,source)
        list:finish(rows*33,rows*33)
    end
    if #g.bench>0 then s:label(18,bench,78,30,T("Bench"),muted) end
    for i,id in ipairs(g.bench) do
        local p=S.people[id]
        local b
        b=s:button(92+(i-1)*181,bench,177,28,"+ "..p.name.." ("..p.main..")",function()
            append(p,"Bench") b:Hide()
        end,H.roleStyle("TANK"),nil,false,10)
    end
    local guest=s:field(18,bottom,473,32,T("Add a guest by name..."))
    s:button(502,bottom,130,32,T("+ Add"),function()
        local name=guest:GetText():match("^%s*(.-)%s*$")
        if name=="" then return end
        append({name=name,main="RDD",classID="MAGE"},"Outside roster")
        guest:SetText("")
    end,"soft")
    s:button(18,height-54,135,36,T("Cancel"),H.close)
    s:button(166,height-54,466,36,T("Create event and notify players"),H.demo,"primary")
end
local function remove(p)
    local s=H.modal(406,166,T("Remove player"))
    s:label(18,48,372,48,string.format(T("Remove %s from %s?"),H.name(p),T(names[group]))):SetWordWrap(true)
    s:button(117,110,130,34,T("Cancel"),H.close)
    s:button(257,110,130,34,T("Remove"),H.demo,"bad")
end
local function participants(e)
    local rows=S.lockouts[e.lock]
    if not rows then return end
    local run=F.Loot.eventRun(e)
    local s=H.modal(480,run and 408 or 362,e.lock.."   •   "..e.raid)
    if run then
        s:button(14,357,452,34,T("Loot Table"),function()
            F.Loot.openEvent(run,function() participants(e) end)
        end,"on")
    end
    local list=s:scroll("attendance",14,51,452,294)
    for i,a in ipairs(rows) do
        local p,y=S.people[a[1]],(i-1)*33
        list:box(0,y,list.w,29,"0d111a","222a3e")
        list:label(8,y,163,29,H.name(p),white,11,true)
        list:label(176,y,45,29,a[2],muted,10)
        list:label(225,y,list.w-235,29,T(a[3]),muted,10,false,"RIGHT")
    end
    list:finish(#rows*33,0)
end
local function eventHistory(e)
    local run=F.Loot.eventRun(e)
    local attendance=S.lockouts[e.lock] and function() participants(e) end
    if run then F.Loot.openEvent(run,attendance)
    elseif attendance then attendance() end
end
local function count(e)
    local n=0
    for _,a in ipairs(e.sign) do if a.status=="Confirmed" then n=n+1 end end
    return F.ui.color(n,green).." / "..e.size
end
local reveal=false
local function openEvent(e,i)
    day,month,year,eventIndex=e.day,12,2026,i
    selectedMonth,selectedYear=month,year
    reveal=true
    H.go(3)
end
local function canEdit()
    return H.officer or S.groups[group].leader==1
end
local function memberCard(s,p,x,y,w,bench)
    s:box(x,y,w,29,H.classTint(p))
    local buttons=canEdit() and 49 or 0
    local badges=(p.off and 80 or 40)+buttons
    local label=s:label(x+6,y,w-badges-10,29,H.name(p),white,H.measure(p.name,11,true)>w-badges-19 and 9 or 11,true)
    local badgeX=x+math.min(w-badges,19+label:GetStringWidth())
    s:role(badgeX,y+6,p.main)
    s:role(badgeX+40,y+6,p.off,true)
    if canEdit() then
        s:button(x+w-47,y+5,20,19,bench and "+" or "−",H.demo,bench and "primary" or "bad")
        s:button(x+w-24,y+5,20,19,"×",function() remove(p) end,"nav")
    end
end
local function coreGrid(s,g)
    local groups={TANK={},HEAL={},MDD={},RDD={}}
    for _,id in ipairs(g.core) do
        local p=S.people[id]
        table.insert(groups[p.main],p)
    end
    local top=126
    local width=math.floor((s.w-10)/2)
    for _,pair in ipairs({{"TANK","HEAL"},{"MDD","RDD"}}) do
        local rows=math.max(1,#groups[pair[1]],#groups[pair[2]])
        local height=36+rows*33
        for col,r in ipairs(pair) do
            local x=(col-1)*(width+10)
            local people=groups[r]
            s:box(x,top,width,height,"0d111a","21293d")
            s:label(x+9,top+3,120,22,r,H.roleStyle(r)[3],11,true)
            s:label(x+width-55,top+3,45,22,#people,muted,11,true,"RIGHT")
            if #people==0 then s:label(x+9,top+26,190,24,T("Empty"),muted,11) end
            for i,p in ipairs(people) do memberCard(s,p,x+7,top+29+(i-1)*33,width-14,false) end
        end
        top=top+height+10
    end
    return top
end
local function has(list,id)
    for _,v in ipairs(list) do if v==id then return true end end
end
local function roster(s,g)
    local w=s.w
    local title=s:label(0,0,w-270,25,T(names[group]),gold,16,true)
    local heart=math.min(w-268,title:GetStringWidth()+10)
    s:button(heart,0,25,25,"",function() favorites[group]=not favorites[group] H.redraw() end,
        favorites[group] and "bad" or "nav",12)
    s:badge(heart+32,3,86,20,T("Format").." "..g.size,gold,"1a2133","654b27")
    s:label(0,28,w-10,20,T("RL").."   "..S.people[g.leader].name,white,12,true)
    s:label(0,49,w,21,T(times[group]),muted,12)
    if canEdit() then s:button(w-146,0,146,29,T("Create event"),eventModal,"primary",3,true) end
    s:box(0,80,w,1,"252d42","252d42")
    s:label(0,91,w,24,T("Core team"),gold,13,true)
    local y=coreGrid(s,g)
    s:box(0,y,w,1,"252d42","252d42")
    s:label(0,y+9,w,24,T("Bench / Unassigned").."   ("..#g.bench..")","7dd3fc",12,true)
    y=y+40
    if #g.bench==0 then s:label(0,y,w,22,T("Empty"),muted,11) y=y+25 end
    local cols=math.max(1,math.floor((w+6)/250))
    local width=math.floor((w+6)/cols)-6
    for i,id in ipairs(g.bench) do
        memberCard(s,S.people[id],(i-1)%cols*(width+6),y+math.floor((i-1)/cols)*35,width,true)
    end
    y=y+math.ceil(#g.bench/cols)*35+9
    local events={}
    for i,e in ipairs(S.events) do if e.group==group then events[#events+1]=i end end
    s:box(0,y,w,1,"252d42","252d42")
    s:label(0,y+8,w,26,T("Roster events").."   ("..#events..")",gold,12,true)
    y=y+40
    for _,i in ipairs(events) do
        local e=S.events[i]
        local tw=w-(e.lock and 245 or 104)
        s:box(0,y,w,61,"0e121b","242d42")
        s:label(10,y+4,tw,22,eventTitle(e),white,12,true)
        s:label(10,y+28,tw,24,F.ui.color("2026-12-"..e.day.."  •  "..e.time,gold).."    "..T("Confirmed").."  "..count(e),muted,10)
        if e.lock then
            local rows=S.lockouts[e.lock]
            local label=e.lock..(rows and " ("..#rows..")" or "")
            s:button(w-224,y+17,132,27,label,function()
                if rows then participants(e) else eventHistory(e) end
            end,"on",nil,false,11)
        end
        s:button(w-85,y+17,76,27,T("Open"),function() openEvent(e,i) end,"plain")
        y=y+68
    end
    return y
end
local function guildRow(list,id,g,y)
    local p,w=S.people[id],list.w
    local offset=filter~="All" and p.main~=filter
    local card=list:box(0,y,w,75,offset and "101420" or "0e121b","242d42")
    local right=w-8
    if canEdit() then
        if not has(g.bench,id) then
            right=right-54
            list:button(right,y+7,54,20,T("+ Bench"),H.demo,H.roleStyle("TANK"),nil,false,10)
        end
        if not has(g.core,id) then
            right=right-59
            list:button(right,y+7,54,20,T("+ Core"),H.demo,"good",nil,false,10)
        end
    end
    local available=right-(p.off and 81 or 40)-22
    list:label(8,y+5,10,23,"•",p.online and green or "475569",15,true)
    local name=list:label(20,y+5,available,23,H.name(p),white,11,true)
    local rx=math.min(available+20,33+name:GetStringWidth())
    list:role(rx,y+9,p.main)
    list:role(rx+40,y+9,p.off,true)
    list:label(10,y+28,w-20,19,p.classID:sub(1,1)..p.classID:sub(2):lower().."   •   "..p.spec,muted,11)
    local x,top=10,y+52
    for i,r in ipairs(S.groups) do
        if has(r.core,id) or has(r.bench,id) then
            local text=T(names[i])
            local width=H.measure(text,11,true)+14
            if x+width>w-7 then x,top=10,top+21 end
            list:badge(x,top,width,17,text,"cbd5e1","182033","2a3550")
            x=x+width+5
        end
    end
    card:SetHeight(top-y+25)
    return top+33
end
H.builders[2]=function(s)
    local w,h=s.w,s.h
    local step=math.floor((w+7)/6)
    for i,g in ipairs(S.groups) do
        local x=(i-1)*step
        s:card(x,0,step-7,52,group==i,function() group=i s.scrolls.roster.offset=0 H.redraw() end)
        local pad=10
        if favorites[i] then s:button(x+step-37,27,20,20,"",nil,"bad",12) end
        s:label(x+pad,5,step-pad-43,21,T(names[i]),group==i and gold or white,11,true)
        s:badge(x+step-40,7,25,17,g.size,gold,"0c1018","644721")
        s:label(x+10,26,step-28,20,T("Members").."  "..(#g.core+#g.bench),muted,11)
    end
    s:button(5*step,5,w-5*step,41,"+   "..T("Create roster"),rosterModal,"soft")
    local left=math.floor((w-15)*7/12)
    local x=left+15
    local width=w-x
    local g=S.groups[group]
    s:box(0,67,left,h-67)
    local pane=s:scroll("roster",12,80,left-19,h-93)
    pane:finish(roster(pane,g))
    s:box(x,67,width,h-67)
    local people={}
    local q=query:match("^%s*(.-)%s*$"):lower()
    for id,p in ipairs(S.people) do
        if (filter=="All" or p.main==filter or p.off==filter) and (p.name.." "..p.classID.." "..p.spec):lower():find(q,1,true) then
            people[#people+1]=id
        end
    end
    if filter~="All" then
        table.sort(people,function(a,b)
            local p,r=S.people[a],S.people[b]
            if (p.main==filter)~=(r.main==filter) then return p.main==filter end
            return p.name<r.name
        end)
    end
    s:label(x+14,76,width-28,24,T("Guild members").."  ("..#people..")",gold,13,true)
    s:search(x+14,109,width-28,T("Search name, class or spec..."),query,function(v)
        query=v s.scrolls.guild.offset=0 H.filter()
    end)
    local bw=math.floor((width-23)/5)
    for i,r in ipairs({"All","TANK","RDD","MDD","HEAL"}) do
        s:button(x+14+(i-1)*bw,149,bw-5,26,T(r),function()
            filter=r s.scrolls.guild.offset=0 H.redraw()
        end,filter==r and "primary" or "plain")
    end
    local list=s:scroll("guild",x+13,187,width-21,h-200)
    local y=0
    for _,id in ipairs(people) do y=guildRow(list,id,g,y) end
    list:finish(y)
end


local sizes={[10]=H.roleStyle("HEAL"),[20]=H.roleStyle("TANK"),[40]=H.roleStyle("MDD")}
local function invited(e)
    for _,a in ipairs(e.sign) do if a.player==1 then return a end end
end
local function earlier(i,j)
    local a,b=S.events[i],S.events[j]
    local function rank(e)
        return (favorites[e.group] and 2 or 0)+(invited(e) and 1 or 0)
    end
    if rank(a)~=rank(b) then return rank(a)>rank(b) end
    return a.time<b.time
end
local function move(delta)
    month=month+delta
    if month>12 then year,month=year+1,1 elseif month<1 then year,month=year-1,12 end
    H.redraw()
end
-- Only refresh day cards when a saved or newly synced lockout changes their summary.
local displayed={}
local function lootSummary(e)
    local run=F.Loot.eventRun(e)
    if not run then return nil,0 end
    local drops=0
    for _,boss in ipairs(run.bosses) do drops=drops+#boss.drops end
    return run,drops
end
function H.refreshCalendar()
    if H.section~=3 or not F.mainVisible() then return end
    for e,last in pairs(displayed) do
        local run,drops=lootSummary(e)
        if run~=last.run or drops~=last.drops or (run and #run.bosses~=last.count) then
            local content=H.dialog.content
            if content and last.run and last.run~=run and content.state.view==last.run then
                if run then eventHistory(e) else H.close() end
            end
            H.redraw()
            return
        end
    end
end
local function eventCard(list,index,y)
    local e=S.events[index]
    local w=list.w
    local card=list:card(0,y,w,1,index==eventIndex,function()
        eventIndex=index reveal=true H.redraw()
    end)
    if index==eventIndex then F.ui.style(card,"1b1810","d4af37") end
    local fav=favorites[e.group]
    local x=fav and 35 or 11
    if fav then list:button(8,y+8,21,21,"",nil,"bad",12) end
    list:label(x,y+7,w-x-48,31,eventTitle(e),gold,12,true):SetWordWrap(true)
    list:badge(w-39,y+11,28,18,e.size,gold,"182033","745424")
    list:label(11,y+39,96,18,e.time,white,11)
    list:label(107,y+39,w-118,18,T("RL").."  "..S.people[S.groups[e.group].leader].name,white,10,true,"RIGHT")
    list:label(11,y+59,w-125,20,T("Confirmed").."  "..count(e),muted,11)
    local run,drops=lootSummary(e)
    displayed[e]={run=run,drops=drops,count=run and #run.bosses}
    local lock=e.lock or (e.lockID and "Raid ID #"..e.lockID)
    if lock then
        local open=(run or S.lockouts[lock]) and function() eventHistory(e) end
        list:button(w-121,y+59,110,20,lock,open,"on",nil,false,10)
    end
    list:box(11,y+85,w-22,1,"22293c","22293c")
    local mine=invited(e)
    if run then
        local title=T("Loot Table").."    •    "..string.format(T("Bosses %d   /   Items %d"),#run.bosses,drops)
        list:button(11,y+95,w-22,27,title,function() eventHistory(e) end,"on",nil,false,11)
    elseif mine and mine.origin~="OUTSIDE" then
        local half=(w-29)/2
        list:button(11,y+95,half,27,T("Confirm"),H.demo,mine.status=="Confirmed" and {"126745","4ade80","ffffff"} or "good")
        list:button(18+half,y+95,half,27,T("Decline"),H.demo,mine.status=="Declined" and {"95283f","fb7185","ffffff"} or "bad")
    else
        list:button(11,y+95,w-22,27,T(mine and "Cancel signup" or "Sign up"),H.demo,mine and "bad" or "soft")
    end
    local inside,outside={},{}
    for _,a in ipairs(e.sign) do table.insert(a.origin=="OUTSIDE" and outside or inside,a) end
    local top=y+131
    local function section(label,rows,guests)
        if #rows==0 and guests then return end
        list:label(11,top,w-22,20,T(label).."  ("..#rows..")",guests and gold or muted,11,true)
        top=top+24
        for _,a in ipairs(rows) do
            list:box(11,top,w-22,25,guests and "251e16" or "131826",guests and "594327" or "222a3e")
            local name=list:label(18,top,w-156,25,H.name(a),white,11,true)
            list:role(math.min(w-137,30+name:GetStringWidth()),top+4,a.role)
            local tint=a.status=="Confirmed" and green or a.status=="Declined" and "fb7185" or gold
            list:label(w-100,top,82,25,T(guests and "Outside roster" or a.status=="Confirmed" and "Accepted" or a.status),guests and gold or tint,10,false,"RIGHT")
            top=top+29
        end
        top=top+6
    end
    section("Roster",inside)
    section("Outside roster",outside,true)
    card:SetHeight(top-y+3)
    return top+15
end
H.builders[3]=function(s)
    displayed={}
    local w,h=s.w,s.h
    s:box(0,0,w,52,"131722","262e42")
    s:button(12,11,30,30,"‹",function() move(-1) end)
    s:label(46,10,160,32,T(months[month]).." "..year,gold,15,true,"CENTER")
    s:button(212,11,30,30,"›",function() move(1) end)
    for i,n in ipairs({10,20,40}) do
        local t=sizes[n]
        s:badge(w-274+(i-1)*88,14,80,24,raidSize(n),t[3],t[1],t[2])
    end
    local left=math.floor((w-15)*2/3)
    local x0=left+15
    local right=w-x0
    s:box(0,66,left,h-66)
    s:box(0,66,left,32,"171c2b","262e42")
    local cellW=left/7
    for i,v in ipairs(weekdays) do
        s:label((i-1)*cellW,66,cellW,32,T(v),i>5 and gold or muted,12,true,"CENTER")
    end
    local first=mondayIndex(calendarDate(year,month,1))-1
    local days=calendarDate(year,month+1,0).day
    local byDay={}
    local selected=month==selectedMonth and year==selectedYear and day
    for i,e in ipairs(S.events) do
        byDay[e.day]=byDay[e.day] or {}
        table.insert(byDay[e.day],i)
    end
    for _,entries in pairs(byDay) do table.sort(entries,earlier) end
    local weeks=math.ceil((first+days)/7)
    local cellH=(h-98)/weeks
    for k=0,weeks*7-1 do
        local d=k-first+1
        local x,y=(k%7)*cellW,98+math.floor(k/7)*cellH
        if d<1 or d>days then
            s:box(x,y,cellW,cellH,"0c0f17","1d2436")
        else
            local entries=year==2026 and month==12 and byDay[d] or {}
            local function choose(index)
                selectedMonth,selectedYear=month,year
                day,eventIndex,reveal=d,index,true
                H.redraw()
            end
            local today=d==24 and month==12 and year==2026
            local base=selected==d and "1e1b12" or today and "151c2c" or "10141f"
            local b=s:card(x,y,cellW,cellH,selected==d,function() choose(entries[1]) end)
            F.ui.style(b,base,selected==d and "d4af37" or "1f2638")
            if today then
                s:badge(x+5,y+4,24,16,tostring(d),"0b0e16","d4af37","d4af37")
            else
                s:label(x+8,y+3,30,18,tostring(d),selected==d and gold or white,12,true)
            end
            if #entries>0 then s:label(x+cellW-29,y+4,21,16,#entries,muted,10,false,"RIGHT") end
            local lines=math.min(2,#entries)
            local step=math.min(22,math.floor((cellH-23-(#entries>2 and 14 or 0))/math.max(1,lines)))
            local top=y+cellH-4-lines*step-(#entries>2 and 14 or 0)
            for j=1,lines do
                local index=entries[j]
                local e=S.events[index]
                local t=sizes[e.size]
                local label=eventTitle(e)
                local available=cellW-(favorites[e.group] and 25 or 12)
                if H.measure(label,10,true)>available then label=e.raid end
                if H.measure(label,9,true)>available-(s.frame:GetScale()<.9 and 7 or 0) then
                    label=({["Blackwing Lair + MC"]="BWL + MC",["Zul'Gurub + AQ20"]="ZG + AQ20",
                        ["Karazhan Crypts"]="Kara Crypts",["Onyxia's Lair"]="Onyxia",["Barrow Deeps"]="Barrow",["Ruins of AQ20"]="AQ20"})[label] or label
                end
                local btn=s:button(x+4,top+(j-1)*step,cellW-8,step-2,label,function() choose(index) end,
                    {t[1],index==eventIndex and gold or t[2],t[3]},nil,false,10,true)
                F.ui.font(btn.label,H.measure(label,10,true)>available-6 and 9 or 10,true)
                if favorites[e.group] then
                    H.symbol(btn,12,2,(step-14)/2,12,"fb7185")
                    btn.label:ClearAllPoints()
                    F.ui.place(btn.label,15,0,cellW-25,step-2)
                end
            end
            if #entries>2 then
                s:button(x+4,y+cellH-18,cellW-8,15,"+"..(#entries-2).." "..T("more"),
                    function() choose(entries[3]) end,{base,base,gold},nil,false,10,true)
            end
        end
    end
    local entries=selectedYear==2026 and selectedMonth==12 and byDay[day] or {}
    s:box(x0,66,right,h-66)
    s:label(x0+13,66,right-56,40,T("Day events").."   •   "..string.format("%04d-%02d-%02d",selectedYear,selectedMonth,day),gold,13,true)
    s:label(w-43,66,30,40,#entries,muted,11,true,"RIGHT")
    s:box(x0,106,right,1,"22293c","22293c")
    local list=s:scroll("day",x0+10,117,right-14,h-125)
    local y,target=0,0
    for _,index in ipairs(entries) do
        if index==eventIndex then target=y end
        y=eventCard(list,index,y)
    end
    if #entries==0 then list:label(0,30,list.w,36,T("No events on this day."),muted,12,false,"CENTER") end
    list:finish(y)
    if reveal then list:reveal(target) end
    reveal=false
end
