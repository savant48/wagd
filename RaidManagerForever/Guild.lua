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
local G=F.guild
local samples,demoNames,demoTimes,demoFav=S,names,times,favorites
local selectedId,firstCard,live,reveal_card=nil,1,false,false
function G.reset()
    selectedId,firstCard,live=nil,1,false
end
local function view()
    if not G.active() then
        S,names,times,favorites=samples,demoNames,demoTimes,demoFav
        if live then group,month,year,day,selectedMonth,selectedYear=1,12,2026,24,12,2026 end
        live=false
        return
    end
    if not live then
        local t=date("*t",GetServerTime())
        day,month,year,selectedMonth,selectedYear,eventIndex=t.day,t.month,t.year,t.month,t.year,nil
    end
    live=true
    S,names,times,favorites,group=G.view(),{},{},{},1
    -- Rosters of other teams follow the shown ones: they only name an event.
    if S.shown==0 then group=0 end
    for i,g in ipairs(S.groups) do
        names[i],times[i],favorites[i]=g.name,g.schedule or "",G.db.favorites[g.id]
        if g.id==selectedId and i<=S.shown then group=i end
    end
    firstCard=math.min(firstCard,math.max(1,S.shown-4))
    if reveal_card then
        reveal_card=false
        if group<firstCard or group>firstCard+4 then firstCard=math.max(1,math.min(group,S.shown-4)) end
    end
end
function G.openRoster(id)
    F.nav.step(function()
        selectedId,reveal_card=id,true
        local team=G.active() and G.rosterTeam(id)
        if team and not G.teamShown(team) then G.viewTeam=team end
        local pane=H.body.scrolls and H.body.scrolls.roster
        if pane then pane.offset=0 end
        H.go(2)
    end)
end
H.places[2]={
    save=function()
        return {id=selectedId,group=group,first=firstCard,filter=filter,query=query,team=G.viewTeam,guild=live and G.key}
    end,
    load=function(p)
        selectedId,group,firstCard,filter,query,reveal_card=p.id,p.group,p.first,p.filter,p.query,false
        if p.guild and p.guild==G.key then G.viewTeam=p.team end
    end,
    -- Only a roster the player picked: without one the page shows the first there is.
    gone=function(p) return p.guild and p.id and not (G.db and G.db.ROSTERS and G.db.ROSTERS[p.id]) end,
}
-- Best kill count in the raids of this size, and in any other the roster has run.
function G.raidProgress(size,best)
    local result={}
    for _,raid in ipairs(F.raids) do
        local down=best and (best[raid.name] or raid.size==size and 0)
        if down then
            local total=0
            for _,boss in ipairs(raid.bosses) do if not boss.group then total=total+1 end end
            result[#result+1]={name=raid.name,down=down,total=total}
        end
    end
    return result
end
local function eventTitle(e)
    if e.title then return e.title end
    return e.raid.." ("..T(e.note or names[e.group])..")"
end
-- A roster's schedule is one line of text, "Tue / Thu 20:00–23:00  •  description".
-- Every version syncs and shows that line, so the form only writes it in this shape
-- and reads it back; text of any other shape is a description without a schedule.
local function parseSchedule(text)
    text=(text or ""):gsub("—","-"):gsub("–","-")
    local head,h1,m1,h2,m2,note=text:match("^(.-)%s*(%d%d?):(%d%d)%s*%-%s*(%d%d?):(%d%d)(.*)$")
    if not head then return end
    local order,days={},{}
    for word in head:gmatch("[^%s/,]+") do
        local found
        for i,v in ipairs(weekdays) do
            if word==v or word==T(v) then found=i end
        end
        if not found then return end
        order[#order+1],days[found]=found,true
    end
    if #order==0 then return end
    note=note:gsub("^%s+",""):gsub("^•",""):gsub("^%s+","")
    return {order=order,days=days,note=note,from=("%02d:%s"):format(h1,m1),to=("%02d:%s"):format(h2,m2)}
end
local function scheduleText(text)
    local plan=parseSchedule(text)
    if not plan then return T(text) end
    local days={}
    for _,i in ipairs(plan.order) do days[#days+1]=T(weekdays[i]) end
    return table.concat(days," / ").." "..plan.from.."–"..plan.to..(plan.note~="" and "  •  "..plan.note or "")
end
local function clock(text)
    local h,m=text:match("^%s*(%d%d?):(%d%d)%s*$")
    if h and tonumber(h)<24 and tonumber(m)<60 then return tonumber(h),tonumber(m) end
end
-- The line to save from the form; nil when a picked day has no usable times.
local function composeSchedule(chosen,from,to,note)
    note=note:match("^%s*(.-)%s*$")
    local days={}
    for i,v in ipairs(weekdays) do if chosen[i] then days[#days+1]=v end end
    if #days==0 then return note end
    local h1,m1=clock(from)
    local h2,m2=clock(to)
    if not h1 or not h2 or h1==h2 and m1==m2 then return end
    return ("%s %02d:%02d–%02d:%02d"):format(table.concat(days," / "),h1,m1,h2,m2)..(note~="" and "  •  "..note or "")
end
G.schedule={parse=parseSchedule,compose=composeSchedule}
-- Buttons that change who is in a roster do nothing in a fight: grey, and they say why.
local COMBAT="Rosters cannot be changed in combat."
local function hideTip() GameTooltip:Hide() end
local function peaceful(b)
    if not G.fighting() then return b end
    b:SetEnabled(false)
    -- Without this the game sends no mouse events to a disabled button.
    if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
    b.enter=function()
        GameTooltip:SetOwner(b,"ANCHOR_TOPLEFT")
        GameTooltip:SetText(T(COMBAT),1,.5,.5,1,true)
        GameTooltip:Show()
    end
    b:SetScript("OnLeave",hideTip)
    return b
end
-- An open window with such a button is brought up to date when a fight starts or ends.
local windowFight
local function onFight(fn) windowFight={id=H.modalID,fn=fn} fn() end
local function fight(on)
    G.setFighting(on)
    if on then H.cancelDrag() end
    if not G.active() or not F.mainVisible() or H.section~=2 and H.section~=H.BOARD then return end
    if H.overlay.frame:IsShown() then
        H.stale=true
        if windowFight and windowFight.id==H.modalID then windowFight.fn() end
    else H.redraw() end
end
function G.events.PLAYER_REGEN_DISABLED() fight(true) end
local wake=G.events.PLAYER_REGEN_ENABLED
function G.events.PLAYER_REGEN_ENABLED() wake() fight(false) end
local eventPopup
-- A button that opens a list of {value, text} under or above itself.
local function dropdown(s,x,y,w,height,options,current,change)
    local picker
    local function caption()
        for _,o in ipairs(options) do if o[1]==current then return o[2] end end
        return options[1] and options[1][2] or ""
    end
    picker=s:button(x,y,w,32,caption(),function()
        local menu,dismiss=eventPopup(s,height,"pickMenu")
        local h=math.min(6,#options)*31
        local top=y+34
        if top+h+8>height then top=y-h-10 end
        local box=menu:box(x,top,w,h+8,"popup")
        box:SetFrameLevel(menu.frame:GetFrameLevel()+3)
        local list=menu:scroll("options",x+4,top+4,w-8,h)
        for i,o in ipairs(options) do
            list:button(0,(i-1)*31,list.w,30,o[2],function()
                current=o[1]
                picker.label:SetText(o[2])
                change(current)
                dismiss()
            end,o[1]==current and "on" or "dark",nil,true)
        end
        list:finish(#options*31,0)
    end,"dark",nil,true)
    picker.label:SetWidth(w-36)
    H.symbol(picker,11,w-24,8,16,gold)
end
-- A form stays open while officers keep syncing. Saving starts from the record as it is
-- now and changes only what was changed in the window.
local function changedMeanwhile(again)
    F.say(T("Someone else changed this while the window was open. Check and save again."))
    H.close() H.redraw() again()
end
local function gone(message)
    H.close() F.say(T(message)) G.refresh()
end
local rosterModal
-- Giving a roster to another raid leader happens at once, apart from the form's Save.
local function transferModal(id)
    local r=G.db.ROSTERS[id]
    if not r or r.deleted then return gone("This roster was deleted.") end
    if not G.transferable(r) then return H.close() end
    local from,heir=r.owner,false
    local options={{false,T("Choose a raid leader")}}
    for _,n in ipairs(G.sorted(G.members)) do
        if G.heir(r,n) then options[#options+1]={n,H.nick(n)} end
    end
    local s=H.modal(466,330,T("Transfer ownership"))
    s:label(18,46,430,22,G.plain(r.name).."   •   "..T("Raid Leader").."  "..H.nick(from),white,12,true)
    local note=s:label(18,72,430,54,T("The new raid leader gets this roster and its coming events. Changes not saved in the form are lost."),muted)
    note:SetWordWrap(true)
    if #options==1 then
        local none=s:label(18,140,430,44,T("No one to give it to: an officer or a raid leader of this team is needed."),"negative")
        none:SetWordWrap(true)
    else
        dropdown(s,18,140,430,330,options,false,function(n) heir=n end)
    end
    local why=s:label(18,246,430,20,"","negative",10,false,"CENTER")
    s:button(180,276,128,34,T("Cancel"),function() H.close() rosterModal(id) end)
    s:button(318,276,130,34,T("Transfer"),function()
        local current=G.db.ROSTERS[id]
        if not current or current.deleted then return gone("This roster was deleted.") end
        if current.owner~=from then return changedMeanwhile(function() transferModal(id) end) end
        if not heir then why:SetText(T("Choose a raid leader")) return end
        if G.transfer(id,heir) then H.close() H.redraw() end
    end,#options>1 and "primary" or "plain")
end
function rosterModal(existing)
    local original=existing and G.db.ROSTERS[existing]
    if existing and (not original or original.deleted) then return gone("This roster was deleted.") end
    local sizeChoice=original and original.size or 10
    local s=H.modal(466,464,T(original and "Edit roster" or "Create new roster"))
    s:label(18,46,240,25,T("Roster name"),muted)
    -- Teams exist only once an officer marks guild ranks as teams.
    local teams=live and G.teams() or {}
    local team,startTeam="guild",nil
    if #teams>0 then
        local mine=G.team(F.name)
        team=original and G.validTeam(original.team) or not original and (G.shownTeam() or mine) or "guild"
        local options={}
        for _,t in ipairs(teams) do
            if G.admin(F.name) or t.id==mine or t.id==team then options[#options+1]={t.id,t.name} end
        end
        options[#options+1]={"guild",T("Whole guild")}
        s:label(288,46,160,25,T("Team"),muted)
        dropdown(s,288,74,160,464,options,team,function(v) team=v end)
    end
    startTeam=team
    local title=s:field(18,74,#teams>0 and 262 or 430,32,T("Evening group"),original and original.name,nil,true)
    s:label(18,116,420,24,T("Raid size"),muted)
    local buttons={}
    for i,size in ipairs({10,20,40}) do
        buttons[i]=s:button(18+(i-1)*146,144,138,32,raidSize(size),function()
            sizeChoice=size
            for j,b in ipairs(buttons) do
                local variant=i==j and "primary" or "dark"
                F.ui.style(b,variant)
                F.ui.tint(b.label,F.ThemeManager.ink(variant))
            end
        end,size==sizeChoice and "primary" or "dark")
    end
    local old=original and original.schedule or ""
    local plan=parseSchedule(old)
    local chosen={}
    s:label(18,186,130,24,T("Raid days"),muted)
    for i,v in ipairs(weekdays) do
        chosen[i]=plan and plan.days[i] or nil
        local b
        b=s:button(18+(i-1)*62,214,58,32,T(v),function()
            chosen[i]=not chosen[i] or nil
            local variant=chosen[i] and "primary" or "dark"
            F.ui.style(b,variant)
            F.ui.tint(b.label,F.ThemeManager.ink(variant))
        end,chosen[i] and "primary" or "dark")
    end
    s:label(18,252,211,24,T("Raid start"),muted)
    s:label(237,252,211,24,T("Raid end"),muted)
    local from=s:field(18,278,211,32,"20:00",plan and plan.from or "20:00",nil,true)
    local to=s:field(237,278,211,32,"23:00",plan and plan.to or "23:00",nil,true)
    s:label(18,318,240,24,T("Description"),muted)
    local gives=live and original and G.transferable(original)
    if gives then
        local who=s:label(258,318,190,24,T("Raid Leader").."  "..H.nick(original.owner),muted)
        who:SetWordWrap(false)
        s:button(258,344,190,32,T("Transfer ownership"),function() transferModal(existing) end,"soft")
    end
    local about=s:field(18,344,gives and 232 or 430,32,T("For example: evening raids"),plan and plan.note or not plan and old or "",nil,true)
    local function days()
        local out={}
        for i=1,#weekdays do out[i]=chosen[i] and "1" or "0" end
        return table.concat(out)
    end
    local seen={title=title:GetText(),size=sizeChoice,days=days(),from=from:GetText(),to=to:GetText(),about=about:GetText()}
    local why=s:label(18,446,430,16,"","negative",10,false,"CENTER")
    if original then
        local delete=s:button(18,410,128,34,T("Delete"),function()
            if G.fighting() then return F.say(COMBAT) end
            -- Raids that have not started go with their roster; past ones keep their loot.
            local planned={}
            for id,v in pairs(G.db.EVENTS) do
                if v.roster==existing and v.startTs and not v.deleted and not v.auto and v.startTs>GetServerTime()
                    and G.manages(v) then planned[#planned+1]=id end
            end
            local text=#planned>0 and string.format(T("Delete roster and planned events (%d)?"),#planned) or T("Delete roster?")
            G.confirm(text,function()
                if G.fighting() then return F.say(COMBAT) end
                for _,id in ipairs(planned) do G.delete("EVENTS",id) end
                G.delete("ROSTERS",existing)
            end)
        end,"bad")
        onFight(function() delete:SetEnabled(true) delete.enter=nil peaceful(delete) end)
    end
    s:button(180,410,128,34,T("Cancel"),H.close)
    s:button(318,410,130,34,T(original and "Save" or "Create"),function()
        if not live then return H.demo() end
        local current=original and G.db.ROSTERS[existing]
        if original and (not current or current.deleted) then return gone("This roster was deleted.") end
        local r=original and G.pruneRoster(current) or {owner=F.name,core={F.name},bench={}}
        local function refuse(message) why:SetText(message) F.say(message) end
        if not title:GetText():find("%S") then return refuse(T("Enter a roster name.")) end
        local moved=team~=startTeam
        local named=not original or title:GetText()~=seen.title
        local sized=not original or sizeChoice~=seen.size
        local timed=not original or days()~=seen.days or from:GetText()~=seen.from
            or to:GetText()~=seen.to or about:GetText()~=seen.about
        local schedule
        if timed then
            schedule=composeSchedule(chosen,from:GetText(),to:GetText(),about:GetText())
            if not schedule then return refuse(T("Check the raid times.")) end
        end
        if original and current~=original then
            local function clash(mine,field,value)
                return mine and current[field]~=original[field] and current[field]~=value
            end
            if clash(named,"name",title:GetText()) or clash(sized,"size",sizeChoice) or clash(timed,"schedule",schedule)
                or clash(moved,"team",team) then
                return changedMeanwhile(function() rosterModal(existing) end)
            end
        end
        if named then r.name=title:GetText() end
        if sized then r.size=sizeChoice end
        if timed then r.schedule=schedule end
        if #teams>0 and (moved or not original) then r.team=team end
        -- Whoever is on the list now stays on it, from whichever team they are.
        for _,key in ipairs({"core","bench"}) do
            for _,n in ipairs(r[key]) do G.welcome(r,G.validTeam(r.team),n) end
        end
        local best=G.progress(existing)
        if next(best) then r.progress=best end
        selectedId=existing or G.id()
        local saved
        local function save() saved=G.put("ROSTERS",selectedId,r,"ROSTER_UPD",3) end
        -- Its coming events change team with it and must not lose anyone either.
        if original and moved then G.retain(save) else save() end
        if saved then H.close() H.redraw() end
    end,"primary")
end
eventPopup=function(s,height,key)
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
    s.selectDate=selectDate
    local function open()
        local menu,dismiss=eventPopup(s,height,"dateMenu")
        if not menu.calendar then
            menu.calendar=H.surface(menu.frame,18,223,318,310,5)
            F.ui.style(menu.calendar.frame,"popup")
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
            cal:box(12,43,294,1,"divider")
            for i,v in ipairs(weekdays) do
                cal:label(13+(i-1)*42,46,40,20,T(v),i>5 and gold or muted,12,true,"CENTER")
            end
            local first=2-mondayIndex(page)
            local outside={"calOutside","calOutsideText"}
            local weekend={"calDay","calWeekendText"}
            local normal={"calDay","calDayText"}
            local rows=math.ceil((calendarDate(page.year,page.month+1,0).day-first+1)/7)
            -- Leave the form actions visible even in a six-week month at minimum height.
            -- A short dialog raises the calendar over the fields rather than
            -- squeezing the days below a clickable height.
            local rowHeight=math.max(24,math.min(32,math.floor((height-54-8-223-118)/rows)))
            local footer=72+rows*rowHeight
            cal.frame:ClearAllPoints()
            F.ui.place(cal.frame,18,math.max(8,math.min(223,height-62-118-rows*rowHeight)),318,footer+46)
            for k=0,rows*7-1 do
                local d=calendarDate(page.year,page.month,first+k)
                local col=k%7
                local style=sameDate(d,picker.raidDate) and "primary" or sameDate(d,today) and "on"
                    or d.month~=page.month and outside or col>=5 and weekend or normal
                cal:button(13+col*42,68+math.floor(k/7)*rowHeight,40,rowHeight-3,tostring(d.day),function() choose(d) end,style)
            end
            cal:box(12,footer,294,1,"divider")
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
    picker.glyph:SetVertexColor(F.ui.rgb("pickerGlyph"))
    s:button(184,194,18,18,"",nil,{"chromeless",gold},11,nil,nil,true)
    local now=raidToday()
    selectDate(calendarDate(now.year,now.month,now.day+1))
end

-- The short leader name is a title suggestion only. Roster keys retain the surname.
local function eventFields(s,g,height,original)
    local leader=S.people[g.leader]
    local prefix=leader.name:match("^%S+").." "..g.size
    s:label(18,42,354,22,T("Event name"),muted)
    local title=s:field(18,65,354,32,T("Event name"),prefix,nil,true)
    s:label(384,42,248,22,T("Raid").."  "..F.ui.color("("..raidSize(g.size)..")",gold),muted)
    local options={}
    for _,raid in ipairs(F.raids) do
        if raid.size==g.size then options[#options+1]=raid.name end
    end

    local selected,automatic=nil,prefix
    local function selectRaid(name)
        selected=name
        s.raidPicker.label:SetText(name)
        if title:GetText()==automatic or title:GetText()=="" then
            automatic=prefix.." — "..name
            title:SetText(automatic)
        end
    end
    local function showOptions()
        local menu,dismiss=eventPopup(s,height,"raidMenu")
        local h=math.min(6,#options)*31
        local box=menu:box(384,100,248,h+8,"popup")
        box:SetFrameLevel(menu.frame:GetFrameLevel()+3)
        local list=menu:scroll("raids",388,104,240,h)
        for i,name in ipairs(options) do
            list:button(0,(i-1)*31,list.w,30,name,function()
                selectRaid(name)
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
    -- Nothing to choose between: the only raid of this size is already the choice.
    if not original and #options==1 then selectRaid(options[1]) end
    s:label(18,103,614,22,T("Short comment"),muted)
    local comment=s:field(18,126,614,32,T("Instructions for the raid group..."),original and original.comment,nil,true)
    s:label(18,164,194,22,T("Raid date"),muted)
    eventDatePicker(s,height)
    local plan=parseSchedule(g.schedule)
    if plan and not clock(plan.from) then plan=nil end
    if live then s:label(126,164,86,22,T("Local time"),gold,10,false,"RIGHT") end
    for i,label in ipairs({"Raid start","Raid end"}) do
        local x=18+i*208
        s:label(x,164,194,22,T(label),muted)
        local usual=plan and (i==1 and plan.from or plan.to) or i==1 and "20:00" or "23:00"
        s:field(x,187,194,32,"",original and date("%H:%M",i==1 and original.startTs or original.endTs) or usual,nil,true)
    end
    -- A new event starts on the roster's next raid day; today counts until it begins.
    if plan and not original then
        local today=raidToday()
        local hour,minute=clock(plan.from)
        for ahead=0,7 do
            local d=calendarDate(today.year,today.month,today.day+ahead)
            if plan.days[mondayIndex(d)] and (ahead>0 or
                time({year=d.year,month=d.month,day=d.day,hour=hour,min=minute,sec=0})>GetServerTime()) then
                s.selectDate(d)
                break
            end
        end
    end
    if original then
        selected=original.raid
        picker.label:SetText(selected)
        title:SetText(original.title)
        s.selectDate(date("*t",original.startTs))
    end
    return function()
        local dt=s.datePicker.raidDate
        local function stamp(field)
            local h,m=field:GetText():match("^(%d%d?):(%d%d)$")
            if h and tonumber(h)<24 and tonumber(m)<60 then
                return time({year=dt.year,month=dt.month,day=dt.day,hour=tonumber(h),min=tonumber(m),sec=0})
            end
        end
        local a,b=stamp(s.pool.field[3]),stamp(s.pool.field[4])
        if not a or not b or a==b or not selected or not title:GetText():find("%S") then
            F.say(T("Check event name, raid and times.")) return
        end
        if b<a then
            local t=date("*t",b)
            t.day,t.isdst=t.day+1,nil
            b=time(t)
        end
        return {title=title:GetText(),comment=comment:GetText(),raid=selected,size=g.size,roster=g.id,
            startTs=a,endTs=b,owner=original and original.owner or F.name}
    end
end
-- Where a player of the page's roster stands; the demo and guests go by the profile.
local function placeOf(g,p) return g.roles and g.roles[S.index[p.name]] or p.main end
local function eventModal(event)
    local original=event and G.db.EVENTS[event.id]
    if event and (not original or original.deleted) then return gone("This event was deleted.") end
    local g=S.groups[event and event.group or group]
    local height=H.h-22
    local s=H.modal(650,height,T(original and "Edit event" or "Create raid event").."   •   "..T(g.name or names[group]))
    local read=eventFields(s,g,height,original)
    local heading=s:label(18,231,580,24,"",white,12,true)
    -- An event of a team's roster may still be for everyone.
    local everyone=original and original.team or nil
    if live and G.rosterTeam(g.id) then
        local function toggle(b)
            local variant=everyone=="guild" and "on" or "plain"
            F.ui.style(b,variant)
            F.ui.tint(b.label,F.ThemeManager.ink(variant))
        end
        local b
        b=s:button(462,230,170,25,T("For the whole guild"),function()
            everyone=everyone~="guild" and "guild" or nil
            toggle(b)
        end,everyone=="guild" and "on" or "plain",nil,false,11)
    end
    local bottom=height-106
    local bench=bottom-(#g.bench>0 and 39 or 0)
    local list=s:scroll("invites",18,259,614,bench-269)
    local invited,rows={},0
    local function updateCount()
        local n=0
        for _ in pairs(invited) do n=n+1 end
        heading:SetText(T("Event roster").."   ("..n..")")
        F.ui.tint(heading,n>g.size and "negative" or white)
    end
    local function add(p,source)
        if invited[p.name] then return end
        invited[p.name]=true
        local y=rows*33
        rows=rows+1
        updateCount()
        local bg=list:box(0,y,list.w,29,"inset")
        local label=list:label(10,y,237,29,H.name(p),white,12,true)
        local main,off,kept
        -- The saved role stays until a role is clicked, also when the profile no longer has it.
        -- Whoever is new here starts with their role in the roster.
        local saved=original and original.invites[p.name] or placeOf(g,p)
        local function paint(role)
            local style=H.roleStyle(p.main)
            F.ui.style(main,style[1],role==p.main and "found" or nil)
            main:SetAlpha(role==p.main and 1 or .5)
            if off then
                F.ui.style(off,"role_off",role==p.off and "found" or nil)
                off:SetAlpha(role==p.off and 1 or .55)
            end
            if kept then
                F.ui.style(kept,"role_off",role==saved and "found" or nil)
                kept:SetAlpha(role==saved and 1 or .55)
            end
        end
        local function selectRole(role)
            invited[p.name]=role
            paint(role)
        end
        main=list:button(255,y+5,46,19,p.main,function() selectRole(p.main) end,H.roleStyle(p.main),nil,false,10)
        if p.off then off=list:button(307,y+5,46,19,p.off,function() selectRole(p.off) end,"plain",nil,false,10) end
        if saved and saved~=p.main and saved~=p.off then
            kept=list:button(359,y+5,46,19,saved,function() selectRole(saved) end,"plain",nil,false,10)
        end
        selectRole(saved or p.main)
        local roleSource=list:label(363,y,list.w-(live and 401 or 375),29,T(source),muted,11,false,"RIGHT")
        if live and p.name~=(original and original.owner or F.name) then
            local remove
            remove=list:button(list.w-25,y+4,22,21,"×",function()
                invited[p.name]=nil
                main:Hide() label:Hide() roleSource:Hide() bg:Hide() remove:Hide()
                if off then off:Hide() end
                if kept then kept:Hide() end
                updateCount()
            end,"bad")
        end
    end
    if original then
        for _,n in ipairs(G.sorted(original.invites)) do
            if not G.leftEvent(event.id,original,n) then add(S.people[S.index[n]] or {name=n,main=original.invites[n]},"Core team") end
        end
    else
        for _,id in ipairs(g.core) do add(S.people[id],"Core team") end
    end
    list:finish(rows*33,0)
    local function append(p,source)
        add(p,source)
        list:finish(rows*33,rows*33)
    end
    if #g.bench>0 then s:label(18,bench,78,30,T("Bench"),muted) end
    local choices=#g.bench>3 and s:scroll("bench",92,bench,545,30) or s
    for i,id in ipairs(g.bench) do
        local p=S.people[id]
        local b
        b=choices:button((choices==s and 92 or 0)+(i-1)%3*177,choices==s and bench or math.floor((i-1)/3)*30,174,28,"+ "..p.name.." ("..placeOf(g,p)..")",function()
            append(p,"Bench") b:Hide()
        end,H.roleStyle("TANK"),nil,false,10)
    end
    if choices~=s then choices:finish(math.ceil(#g.bench/3)*30,0) end
    local guest=s:field(18,bottom,473,32,T("Add a guest by name..."),nil,nil,true)
    s:button(502,bottom,130,32,T("+ Add"),function()
        local name=guest:GetText():match("^%s*(.-)%s*$")
        if name=="" then return end
        append(live and S.people[S.index[name]] or {name=name,main="RDD",unsure=true,classID="UNKNOWN"},"Outside roster")
        guest:SetText("")
    end,"soft")
    -- What the form showed when it opened.
    local initial=original and read()
    local shown={}
    for n,role in pairs(invited) do shown[n]=role end
    local everyoneAtStart=everyone
    -- The record as it is now, with only what was changed here; nil when both changed one thing.
    local function merge(current,v)
        local out,clash=G.copy(current),false
        for _,k in ipairs({"title","comment","raid","startTs","endTs"}) do
            if v[k]~=initial[k] then
                if current[k]~=original[k] and current[k]~=v[k] then clash=true end
                out[k]=v[k]
            end
        end
        if everyone~=everyoneAtStart then
            if current.team~=original.team and current.team~=everyone then clash=true end
            out.team=everyone
        end
        local names={}
        for n in pairs(shown) do names[n]=true end
        for n in pairs(invited) do names[n]=true end
        for n in pairs(names) do
            if invited[n]~=shown[n] then
                if current.invites[n]~=original.invites[n] and current.invites[n]~=invited[n] then clash=true end
                out.invites[n]=invited[n]
            end
        end
        for n in pairs(current.invites) do
            if not invited[n] and G.leftEvent(event.id,original,n) then out.invites[n]=nil end
        end
        if clash or out.endTs<=out.startTs then return end
        return out
    end
    s:button(18,height-54,135,36,T("Cancel"),H.close)
    s:button(166,height-54,466,36,T(original and "Save" or "Create event and notify players"),function()
        if not live then return H.demo() end
        local current=original and G.db.EVENTS[event.id]
        if original and (not current or current.deleted) then return gone("This event was deleted.") end
        local v=read()
        if not v then return end
        if original and current~=original and initial then
            v=merge(current,v)
            if not v then return changedMeanwhile(function() eventModal(event) end) end
        else
            invited[v.owner]=invited[v.owner] or H.main
            v.invites,v.team=invited,everyone
            v.guests=original and G.copy(original.guests) or nil
        end
        for n in pairs(v.invites) do G.welcome(v,G.eventTeam(v),n) end
        if G.put("EVENTS",event and event.id or G.id(),v,event and "EVENT_UPD" or "EVENT_CREATE") then
            H.close() H.redraw()
        end
    end,"primary")
end
local function remove(p)
    local s=H.modal(406,166,T("Remove player"))
    s:label(18,48,372,48,string.format(T("Remove %s from %s?"),H.name(p),T(names[group]))):SetWordWrap(true)
    s:button(117,110,130,34,T("Cancel"),H.close)
    local id=S.groups[group].id
    local b=s:button(257,110,130,34,T("Remove"),function() if not live then return H.demo() end G.move(id,p.name) H.close() end,"bad")
    onFight(function() b:SetEnabled(true) b.enter=nil peaceful(b) end)
end
-- "over": opened from the loot history, which stays underneath.
local function participants(e,over)
    local rows=e.present or S.lockouts[e.lock]
    if not rows then return end
    local run=not over and F.Loot.eventRun(e)
    local s=(over and H.popup or H.modal)(480,run and 408 or 362,e.lock.."   •   "..e.raid)
    if run then
        s:button(14,357,452,34,T("Loot Table"),function()
            F.Loot.openEvent(run,function() participants(e,true) end,e.id)
        end,"on")
    end
    local list=s:scroll("attendance",14,51,452,294)
    for i,a in ipairs(rows) do
        local p,y=S.people[a[1]],(i-1)*33
        list:box(0,y,list.w,29,"inset")
        list:label(8,y,163,29,H.name(p),white,11,true)
        list:label(176,y,45,29,a[2],muted,10)
        if type(a[3])=="table" then
            local bosses,n=e.loot.bosses,0
            for _ in pairs(a[3]) do n=n+1 end
            list:label(225,y,list.w-235,29,F.ui.color(n.." / "..#bosses,n<#bosses and gold or green),white,11,true,"RIGHT")
            local hover=list:playerHover(0,y,list.w,29,p.name)
            hover.enter=function()
                GameTooltip:SetOwner(hover,"ANCHOR_RIGHT")
                GameTooltip:SetText(p.name,1,1,1)
                for k,boss in ipairs(bosses) do
                    local was=a[3][k]
                    GameTooltip:AddLine(boss.name,was and .3 or .5,was and .85 or .5,was and .5 or .5)
                end
                GameTooltip:Show()
            end
        else list:label(225,y,list.w-235,29,T(a[3]),muted,10,false,"RIGHT") end
    end
    list:finish(#rows*33,0)
end
local function eventHistory(e)
    local run=F.Loot.eventRun(e)
    local attendance=(e.present or S.lockouts[e.lock]) and function() participants(e,true) end
    if run then F.Loot.openEvent(run,attendance,e.id)
    elseif attendance then participants(e) end
end
local function count(e)
    local n=0
    for _,a in ipairs(e.sign) do if a.status=="Confirmed" or a.status=="Showed up" then n=n+1 end end
    return F.ui.color(n,n>e.size and "negative" or green).." / "..e.size
end
local reveal=false
local function openEvent(e,i)
    F.nav.step(function()
        day,month,year,eventIndex=e.day,e.month or 12,e.year or 2026,i
        selectedMonth,selectedYear=month,year
        reveal=true
        H.go(3)
    end)
end
H.places[3]={
    save=function()
        local e=S.events[eventIndex or 0]
        return {day=day,month=month,year=year,pickedMonth=selectedMonth,pickedYear=selectedYear,
            index=eventIndex,id=live and e and e.id,live=live}
    end,
    load=function(p)
        view()
        if p.live~=live then return end
        day,month,year,selectedMonth,selectedYear=p.day,p.month,p.year,p.pickedMonth,p.pickedYear
        eventIndex,reveal=p.index,false
        if not live then return end
        eventIndex=nil
        for i,e in ipairs(S.events) do if p.id and e.id==p.id then eventIndex=i end end
    end,
}
local function canEdit()
    if live then return S.groups[group] and G.manages(G.db.ROSTERS[S.groups[group].id]) end
    return H.officer or S.groups[group].leader==1
end
-- Where a player of a roster is: "bench", or "core" and the role, or nothing.
local function has(list,id)
    for _,v in ipairs(list) do if v==id then return true end end
end
local function spot(g,id)
    return has(g.core,id) and "core"..placeOf(g,S.people[id]) or has(g.bench,id) and "bench" or nil
end
-- The copy of a player's card that follows the mouse.
local function carried(p)
    return function(ghost,w,h)
        F.ui.style(ghost:box(0,0,w,h,H.classTint(p)),H.classTint(p),"found")
        local room=w-(p.off and 90 or 50)
        local label=ghost:label(6,0,room,h,H.name(p),white,H.measure(p.name,11)>room and 9 or 11)
        local x=math.min(room,label:GetStringWidth())+14
        ghost:role(x,7,F.spec.badge(p))
        ghost:role(x+40,7,p.off,true)
    end
end
-- Lets a player's card be dragged. "from" is the list it is taken out of.
local function draggable(s,box,g,p,from,at)
    if not canEdit() or G.fighting() then return end
    s:grab(box,{roster=g.id,name=p.name,main=p.main,from=from,at=at,h=29,paint=carried(p)})
end
-- The roster and the rights are looked up again: both may have changed under the hand.
local function changeable(id)
    local r=G.db.ROSTERS[id]
    if not r or r.deleted then F.say("This roster was deleted.") return false end
    if not G.manages(r) then F.say("You can no longer change this roster.") return false end
    return true
end
local function drop(item,dest,role)
    if not live then return H.demo() end
    if not changeable(item.roster) then return end
    if dest and not G.members[item.name] then return end
    G.move(item.roster,item.name,dest,role)
end
-- Dropped on Core team past every cell: the player goes to the role of their own profile.
local function ownRole(item) return live and G.person(item.name).main or item.main end
-- What the roster board (Board.lua) shares with this tab.
G.desk={ownRole=ownRole,place=placeOf,schedule=scheduleText,carried=carried,changeable=changeable,peaceful=peaceful,edit=function(id) rosterModal(id) end,
    view=function() view() return S,names,times,live end}
local function memberCard(s,g,p,x,y,w,bench)
    draggable(s,s:glow(s:box(x,y,w,29,H.classTint(p))),g,p,bench and "bench" or "core",bench and "bench" or "core"..placeOf(g,p))
    local buttons=canEdit() and 49 or 0
    local badges=(p.off and 80 or 40)+buttons
    local label=s:label(x+6,y,w-badges-10,29,H.name(p),white,H.measure(p.name,11)>w-badges-19 and 9 or 11)
    s:playerHover(x+6,y,math.min(w-badges-10,label:GetStringWidth()),29,p.name)
    local badgeX=x+math.min(w-badges,19+label:GetStringWidth())
    s:role(badgeX,y+6,F.spec.badge(p))
    s:role(badgeX+40,y+6,p.off,true)
    if canEdit() then
        peaceful(s:button(x+w-47,y+5,20,19,bench and "+" or "–",function() if live then G.move(S.groups[group].id,p.name,bench and "core" or "bench") else H.demo() end end,bench and "primary" or "bad"))
        peaceful(s:button(x+w-24,y+5,20,19,"×",function() remove(p) end,"nav"))
    end
end
local function coreGrid(s,g,top)
    local groups={TANK={},HEAL={},MDD={},RDD={}}
    for _,id in ipairs(g.core) do
        local p=S.people[id]
        table.insert(groups[placeOf(g,p)],p)
    end
    -- Two columns only while they leave room for a full name.
    local two=s.w>=520
    local width=two and math.floor((s.w-10)/2) or s.w
    local layout=two and {{"TANK","HEAL"},{"MDD","RDD"}} or {{"TANK"},{"HEAL"},{"MDD"},{"RDD"}}
    for _,pair in ipairs(layout) do
        local rows=math.max(1,#groups[pair[1]],pair[2] and #groups[pair[2]] or 0)
        local height=36+rows*33
        for col,r in ipairs(pair) do
            local x=(col-1)*(width+10)
            local people=groups[r]
            s:box(x,top,width,height,"inset")
            s:label(x+9,top+3,120,22,r,H.roleStyle(r)[2],11,true)
            s:label(x+width-55,top+3,45,22,#people,muted,11,true,"RIGHT")
            if #people==0 then s:label(x+9,top+26,190,24,T("Empty"),muted,11) end
            for i,p in ipairs(people) do memberCard(s,g,p,x+7,top+29+(i-1)*33,width-14,false) end
            s:target(x,top,width,height,{accepts=function(item) return item.at~="core"..r end,
                drop=function(item) drop(item,"core",r) end})
        end
        top=top+height+10
    end
    return top
end
local function roster(s,g)
    local w=s.w
    local title=s:label(0,0,w-270,25,T(names[group]),gold,16,true)
    s:full(title,0,0,w-270,25)
    local heart=math.min(w-268,title:GetStringWidth()+10)
    s:button(heart,0,25,25,"",function() favorites[group]=not favorites[group] if live then G.db.favorites[g.id]=favorites[group] end H.redraw() end,
        favorites[group] and "bad" or "nav",12)
    s:badge(heart+32,3,86,20,T("Format").." "..g.size,gold,"badgeGold")
    -- The leader is written the way the member list writes people.
    local leader=S.people[g.leader]
    local caption=s:label(0,28,150,20,T("Raid Leader"),muted,12)
    local lx=math.min(150,caption:GetStringWidth())+10
    s:label(lx,27,10,21,"•",leader.online and "onlineDot" or "offlineDot",15,true)
    local room=w-155-lx-12-(leader.off and 81 or 40)
    local name=s:label(lx+12,28,room,20,H.name(leader),white,12)
    local width=math.min(room,name:GetStringWidth())
    s:playerHover(lx+12,28,width,20,leader.name)
    s:role(lx+width+20,30,F.spec.badge(leader))
    s:role(lx+width+60,30,leader.off,true)
    s:full(s:label(0,49,w-155,21,scheduleText(times[group]),muted,12),0,49,w-155,21)
    if live and canEdit() then s:button(w-146,36,146,26,T("Edit roster"),function() rosterModal(g.id) end) end
    if canEdit() then s:button(w-146,0,146,29,T("Create event"),eventModal,"primary",3,true) end
    local progress={}
    for _,raid in ipairs(G.raidProgress(g.size,g.progress)) do
        progress[#progress+1]=raid.name.." "..F.ui.color(raid.down.."/"..raid.total,raid.down>0 and green or muted)
    end
    local lower=#progress>0 and 22 or 0
    if lower>0 then s:label(0,70,w,21,T("Progress").."   "..table.concat(progress,"   •   "),muted,12) end
    s:box(0,80+lower,w,1,"divider")
    -- More players than the raid size is allowed, but stands out.
    s:label(0,91+lower,w,24,T("Core team").."   ("..T("%d of %d"):format(#g.core,g.size)..")",#g.core>g.size and "negative" or gold,13,true)
    local y=coreGrid(s,g,126+lower)
    local coreTop,coreEnd=85+lower,y
    s:box(0,y,w,1,"divider")
    s:label(0,y+9,w,24,T("Bench / Unassigned").."   ("..#g.bench..")","info",12,true)
    local benchTop=y+5
    y=y+40
    if #g.bench==0 then s:label(0,y,w,22,T("Empty"),muted,11) y=y+25 end
    local cols=math.max(1,math.floor((w+6)/250))
    local width=math.floor((w+6)/cols)-6
    for i,id in ipairs(g.bench) do
        memberCard(s,g,S.people[id],(i-1)%cols*(width+6),y+math.floor((i-1)/cols)*35,width,true)
    end
    y=y+math.ceil(#g.bench/cols)*35+9
    s:target(0,benchTop,w,y-benchTop-5,{accepts=function(item) return item.at~="bench" end,
        drop=function(item) drop(item,"bench") end})
    -- After its cells: the first target under the mouse takes the card.
    s:target(0,coreTop,w,coreEnd-coreTop-4,{accepts=function(item) return item.at~="core"..item.main end,
        drop=function(item) drop(item,"core",ownRole(item)) end})
    local events={}
    for i,e in ipairs(S.events) do if e.group==group then events[#events+1]=i end end
    s:box(0,y,w,1,"divider")
    s:label(0,y+8,w,26,T("Roster events").."   ("..#events..")",gold,12,true)
    y=y+40
    for _,i in ipairs(events) do
        local e=S.events[i]
        local tw=w-(e.lock and 245 or 104)
        s:glow(s:box(0,y,w,61,"card"))
        s:full(s:label(10,y+4,tw,22,eventTitle(e),white,12,true),10,y+4,tw,22)
        s:label(10,y+28,tw,24,F.ui.color(("%02d.%02d.%04d"):format(e.day,e.month or 12,e.year or 2026).."  •  "..e.time,gold).."    "..T("Confirmed").."  "..count(e),muted,10)
        if e.lock then
            local rows=e.present or S.lockouts[e.lock]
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
-- Where everything in each member's card goes. The list draws only the cards in view,
-- but needs every height to lay them out.
local function guildLayouts(list,people,g)
    local w,edit=list.w,g and canEdit()
    local rosters,widths,heights={},{},{}
    for i,r in ipairs(S.groups) do
        if i<=(S.shown or i) then
            for _,members in ipairs({r.core,r.bench}) do
                for _,id in ipairs(members) do
                    local of=rosters[id] or {}
                    rosters[id]=of
                    if of[#of]~=i then of[#of+1]=i end
                end
            end
        end
    end
    local cards,tops={},{0}
    for n,id in ipairs(people) do
        local p=S.people[id]
        local c={bench=edit and not has(g.bench,id),core=edit and not has(g.core,id),badges={}}
        local reserve=(c.bench and 54 or 0)+(c.core and 59 or 0)
        local roles=p.off and 81 or 40
        -- A narrow list gives the name a full line and moves roles and buttons down.
        c.narrow=w-8-reserve-roles-22<120
        c.available=c.narrow and w-28 or w-8-reserve-roles-22
        local base,buttonY=50,7
        if c.narrow then
            buttonY=47
            if reserve>0 and w-8-reserve<10+roles+6 then buttonY=73 end
            base=buttonY+26
        end
        -- An alt says whose it is on its own row under the class line; what lies below moves down.
        c.extra=0
        if p.altOf then
            c.altOf=T("Alt of %s"):format(H.nick(p.altOf))
            heights[c.altOf]=heights[c.altOf] or list:textHeight(c.altOf,w-20,11)
            c.extra=heights[c.altOf]+2
            base=base+c.extra
            if c.narrow then buttonY=buttonY+c.extra end
        end
        c.buttonY=buttonY
        local x,top=10,base+2
        for _,i in ipairs(rosters[id] or {}) do
            local text=T(names[i])
            -- A long name is cut at the card's edge; hovering shows it whole.
            widths[i]=widths[i] or H.measure(text,11,true)+14
            local width=math.min(widths[i],w-17)
            if x+width>w-7 then x,top=10,top+21 end
            c.badges[#c.badges+1]={x=x,top=top,width=width,text=text,cut=widths[i]>width}
            x=x+width+5
        end
        c.height=x==10 and base or top+25
        cards[n],tops[n+1]=c,tops[n]+c.height+8
    end
    return cards,tops
end
local function guildRow(list,id,g,y,c)
    local p,w=S.people[id],list.w
    local offset=filter~="All" and p.main~=filter
    -- The card takes the class colour; a match by the off spec only is paler.
    local tint=H.classColors[p.classID] and H.classTint(p)
    local card=list:glow(list:box(0,y,w,50,tint and (offset and tint.."_dim" or tint) or offset and "rowAlt" or "card"))
    if g then draggable(list,card,g,p,"guild",spot(g,id)) end
    local narrow,available,extra,buttonY=c.narrow,c.available,c.extra,y+c.buttonY
    if c.altOf then
        local line=list:label(10,y+47,w-20,19,c.altOf,muted,11)
        line:SetWordWrap(true)
        line:SetHeight(extra)
    end
    local right=w-8
    if c.bench then
        right=right-54
        peaceful(list:button(right,buttonY,54,20,T("+ Bench"),function() if live then G.move(g.id,p.name,"bench") else H.demo() end end,H.roleStyle("TANK"),nil,false,10))
    end
    if c.core then
        right=right-59
        peaceful(list:button(right,buttonY,54,20,T("+ Core"),function() if live then G.move(g.id,p.name,"core") else H.demo() end end,"good",nil,false,10))
    end
    list:label(8,y+5,10,23,"•",p.online and "onlineDot" or "offlineDot",15,true)
    local name=list:label(20,y+5,available,23,H.name(p),white,11)
    list:playerHover(20,y+5,math.min(available,name:GetStringWidth()),23,p.name)
    local rx=narrow and 10 or math.min(available+20,33+name:GetStringWidth())
    local roleY=narrow and y+49+extra or y+9
    list:role(rx,roleY,F.spec.badge(p))
    list:role(rx+40,roleY,p.off,true)
    local team=live and G.teamName(G.team(p.name))
    local about=list:label(10,y+28,w-20,19,p.classID:sub(1,1)..p.classID:sub(2):lower().."   •   "..p.spec..(team and "   •   "..team or "")..(p.note and "   •   "..p.note or ""),muted,11)
    list:full(about,10,y+28,w-20,19)
    for _,b in ipairs(c.badges) do
        local label=list:badge(b.x,y+b.top,b.width,17,b.text,"cbd5e1","badge")
        if b.cut then list:full(label,b.x,y+b.top,b.width,17) end
    end
    card:SetHeight(c.height)
end
H.builders[2]=function(s)
    view()
    local w,h=s.w,s.h
    local step=math.floor((w+7)/6)
    local total=S.shown or #S.groups
    for i=firstCard,math.min(firstCard+4,total) do
        local g=S.groups[i]
        local x=(i-firstCard)*step
        local function pick() group=i selectedId=g.id s.scrolls.roster.offset=0 H.redraw() end
        local card=s:card(x,0,step-7,52,group==i,pick)
        if has(g.core,1) or has(g.bench,1) then F.ui.style(card,group==i and "myStaticSelected" or "myStatic") end
        local pad=10
        if favorites[i] then s:button(x+step-37,27,20,20,"",nil,"bad",12) end
        local title=s:label(x+pad,5,step-pad-43,21,T(names[i]),group==i and gold or white,11,true)
        s:full(title,x+pad,5,step-pad-43,21,pick)
        s:badge(x+step-40,7,25,17,g.size,gold,"badgeGold")
        s:label(x+10,26,step-28,20,T("Members").."  "..(#g.core+#g.bench),muted,11)
    end
    -- Every roster of one size side by side.
    local sideW=w-5*step
    local third=math.floor((sideW-8)/3)
    for i,size in ipairs({10,20,40}) do
        local any=false
        for n=1,total do any=any or S.groups[n].size==size end
        local b=s:button(5*step+(i-1)*(third+4),0,third,24,T("All %ds"):format(size),function() G.board.open(size) end,"plain",nil,false,10)
        b:SetEnabled(any)
        b:SetAlpha(any and 1 or .4)
        b.enter=function()
            GameTooltip:SetOwner(b,"ANCHOR_BOTTOM")
            GameTooltip:SetText(T("Open all %d-player rosters"):format(size),1,1,1)
            GameTooltip:Show()
        end
        b:SetScript("OnLeave",hideTip)
    end
    local arrows=total>5 and 44 or 0
    if not live or G.edit() then
        s:button(5*step,28,sideW-arrows,24,(arrows>0 and "+ " or "+   ")..T("Create roster"),rosterModal,"soft",nil,false,arrows>0 and 10 or nil)
    end
    if arrows>0 then
        s:button(w-40,28,18,24,"‹",function() firstCard=math.max(1,firstCard-1) H.redraw() end)
        s:button(w-18,28,18,24,"›",function() firstCard=firstCard+1 H.redraw() end)
    end
    local left=math.floor((w-15)*7/12)
    local x=left+15
    local width=w-x
    local g=S.groups[group]
    s:box(0,67,left,h-67)
    local pane=s:scroll("roster",12,80,left-19,h-93)
    if g then pane:finish(roster(pane,g)) else pane:begin() pane:label(12,10,320,28,T("Empty"),muted) pane:finish(42) end
    s:box(x,67,width,h-67)
    -- Bringing a player back among the guild members takes them off the roster.
    if g then
        s:target(x,67,width,h-67,{danger=true,label=T("Remove from roster"),
            accepts=function(item) return item.from~="guild" end,drop=function(item) drop(item) end},true)
    end
    local people={}
    local mine=live and G.team(F.name)
    local only=mine and G.settings.onlyMyTeam
    local q=query:match("^%s*(.-)%s*$"):lower()
    for id,p in ipairs(S.people) do
        local listed=not live or G.members[p.name] and (G.settings.showMembersWithoutAddon or G.usesAddon(p.name))
            and (not only or G.team(p.name)==mine)
        if listed and (filter=="All" or p.main==filter or p.off==filter) and (p.name.." "..p.classID.." "..p.spec.." "..(p.altOf or "")):lower():find(q,1,true) then
            people[#people+1]=id
        end
    end
    -- Whoever is online comes first; then the role filter's main specs, then the usual order.
    table.sort(people,function(a,b)
        local p,r=S.people[a],S.people[b]
        if (not p.online)~=(not r.online) then return not r.online end
        if filter=="All" then return a<b end
        if (p.main==filter)~=(r.main==filter) then return p.main==filter end
        return p.name<r.name
    end)
    s:label(x+14,76,width-28,24,T("Guild members").."  ("..#people..")",gold,13,true)
    local offset=0
    local function tick(key,label)
        local check=s:get("check",x+12,100+offset,24,24)
        check.label:SetWidth(width-52)
        check.label:SetWordWrap(false)
        check.label:SetText(label)
        -- The whole line is the box, not only its square.
        check:SetHitRectInsets(0,52-width,0,0)
        check:SetChecked(G.settings[key] and true or false)
        check.action=function()
            G.settings[key]=not G.settings[key]
            s.scrolls.guild.offset=0
            H.redraw()
        end
        offset=offset+24
    end
    -- The player's own team, whatever team the left menu shows.
    if mine then tick("onlyMyTeam",T("Show only %s"):format(G.teamName(mine))) end
    if live then tick("showMembersWithoutAddon",T("Show players without the addon")) end
    s:search(x+14,109+offset,width-28,T("Search name, class or spec..."),query,function(v)
        query=v s.scrolls.guild.offset=0 H.filter()
    end)
    local bw=math.floor((width-23)/5)
    for i,r in ipairs({"All","TANK","RDD","MDD","HEAL"}) do
        s:button(x+14+(i-1)*bw,149+offset,bw-5,26,T(r),function()
            filter=r s.scrolls.guild.offset=0 H.redraw()
        end,filter==r and "primary" or "plain")
    end
    local list=s:scroll("guild",x+13,187+offset,width-21,h-200-offset)
    local cards,tops=guildLayouts(list,people,g)
    list:window(tops,function(i,y) guildRow(list,people[i],g,y,cards[i]) end)
end


local sizes={[10]={"event10","event10Text"},[20]={"event20","event20Text"},[40]={"event40","event40Text"}}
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
    local function pick() eventIndex=index reveal=true H.redraw() end
    local card=list:card(0,y,w,1,index==eventIndex,pick)
    card.glows=nil
    if index==eventIndex then F.ui.style(card,"cardSelected") end
    local fav=favorites[e.group]
    local x=fav and 35 or 11
    if fav then list:button(8,y+8,21,21,"",nil,"bad",12) end
    list:label(x,y+7,w-x-48,31,eventTitle(e),gold,12,true):SetWordWrap(true)
    list:badge(w-39,y+11,28,18,e.size,gold,"badgeGold")
    -- A narrow day panel stacks everything that otherwise shares a line.
    local narrow=w<250
    list:label(11,y+39,96,18,e.time,white,11)
    local leader=e.auto and T("Auto-created") or e.orphan and T("Roster deleted")
        or T("RL").."  "..H.name(S.people[S.groups[e.group].leader])
    if narrow then list:label(11,y+57,w-22,18,leader,white,10,true)
    else list:label(107,y+39,w-118,18,leader,white,10,true,"RIGHT") end
    list:label(11,y+(narrow and 75 or 59),narrow and w-22 or w-125,20,T("Confirmed").."  "..count(e),muted,11)
    local rule=y+85
    local run,drops=lootSummary(e)
    displayed[e]={run=run,drops=drops,count=run and #run.bosses}
    local lock=e.lock or (e.lockID and "Raid ID #"..e.lockID)
    if lock then
        local open=(run or e.present or S.lockouts[lock]) and function() eventHistory(e) end
        list:button(narrow and 11 or w-121,y+(narrow and 97 or 59),narrow and w-22 or 110,20,lock,open,"on",nil,false,10)
    end
    if narrow then rule=y+(lock and 123 or 99) end
    list:box(11,rule,w-22,1,"divider")
    local action,below=rule+10,rule+46
    local mine=invited(e)
    -- Answers close when the raid starts.
    local closed=live and G.raidStarted(G.db.EVENTS[e.id])
    local function answer(status)
        if not live then return H.demo end
        if not closed then return function() G.rsvp(e,status) end end
    end
    if run then
        local title=T("Loot Table").."    •    "..string.format(T("Bosses %d   /   Items %d"),#run.bosses,drops)
        list:button(11,action,w-22,27,title,function() eventHistory(e) end,"on",nil,false,11)
    elseif mine and mine.origin~="OUTSIDE" then
        local half=narrow and w-22 or (w-29)/2
        list:button(11,action,half,27,T("Confirm"),answer("Confirmed"),mine.status=="Confirmed" and "goodActive" or closed and "plain" or "good")
        list:button(narrow and 11 or 18+half,narrow and action+31 or action,half,27,T("Decline"),answer("Declined"),mine.status=="Declined" and "badActive" or closed and "plain" or "bad")
    else
        list:button(11,action,w-22,27,T(mine and "Cancel signup" or "Sign up"),answer(mine and "Cancelled" or "Confirmed"),closed and "plain" or mine and "bad" or "soft")
    end
    local inside,outside={},{}
    for _,a in ipairs(e.sign) do table.insert(a.origin=="OUTSIDE" and outside or inside,a) end
    if narrow and not run and mine and mine.origin~="OUTSIDE" then below=below+31 end
    local top=below
    if live then
        top=G.invites.card(list,e.id,top,w)
        if e.comment and e.comment~="" then
            local note=list:label(11,top,w-22,1,e.comment,white,11)
            note:SetWordWrap(true) note:SetHeight(0)
            local h=math.max(20,note:GetStringHeight()+5)
            note:SetHeight(h) top=top+h
        end
        -- Only one player's addon saw this loot: a raid leader or an officer looks and accepts.
        if e.unconfirmed then
            list:button(11,top,w-22,24,T("Confirm loot record"),function() G.confirmLoot(e.id) end,"good")
            top=top+31
        end
        if run and G.edit() then
            local names,open=G.absent.list(e.id)
            if #names>0 then
                list:button(11,top,w-22,24,T("Did not come").."  ("..#names..")",function() G.absent.show(e.id) end,open>0 and "soft" or "plain")
                top=top+31
            end
        end
        if G.manages(G.db.EVENTS[e.id]) then
            local fixed=e.auto or e.orphan
            if not fixed then list:button(11,top,(w-30)/2,24,T("Edit event"),function() eventModal(e) end) end
            list:button(fixed and 11 or 19+(w-30)/2,top,fixed and w-22 or (w-30)/2,24,T("Delete"),function()
                G.confirm(T("Delete event?"),function() G.delete("EVENTS",e.id) end)
            end,"bad")
            top=top+31
        end
    end
    local function section(label,rows,guests)
        if #rows==0 and guests then return end
        list:label(11,top,w-22,20,T(label).."  ("..#rows..")",guests and gold or muted,11,true)
        top=top+24
        for _,a in ipairs(rows) do
            list:glow(list:box(11,top,w-22,narrow and 46 or 25,guests and "rowGuest" or "inset"),card)
            local name=list:label(18,top,narrow and w-32 or w-156,25,H.name(a),white,11,true)
            list:playerHover(18,top,math.min(narrow and w-32 or w-156,name:GetStringWidth()),25,
                a.name,pick)
            if narrow then list:role(18,top+23,a.role)
            else list:role(math.min(w-137,30+name:GetStringWidth()),top+4,a.role) end
            local tint=(a.status=="Confirmed" or a.status=="Showed up") and green or (a.status=="Declined" or a.status=="No-show") and "negative" or gold
            list:label(narrow and 60 or w-100,narrow and top+21 or top,narrow and w-78 or 82,25,T(guests and "Outside roster" or a.status=="Confirmed" and "Accepted" or a.status),guests and gold or tint,10,false,"RIGHT")
            top=top+(narrow and 50 or 29)
        end
        top=top+6
    end
    section("Roster",inside)
    section("Outside roster",outside,true)
    card:SetHeight(top-y+3)
    return top+15
end
H.builders[3]=function(s)
    view()
    local now=live and date("*t",GetServerTime()) or {day=24,month=12,year=2026}
    displayed={}
    local w,h=s.w,s.h
    s:box(0,0,w,52,"panel")
    s:button(12,11,30,30,"‹",function() move(-1) end)
    s:label(46,10,160,32,T(months[month]).." "..year,gold,15,true,"CENTER")
    s:button(212,11,30,30,"›",function() move(1) end)
    for i,n in ipairs({10,20,40}) do
        local t=sizes[n]
        s:badge(w-274+(i-1)*88,14,80,24,raidSize(n),t[2],t[1])
    end
    local left=math.floor((w-15)*2/3)
    local x0=left+15
    local right=w-x0
    s:box(0,66,left,h-66)
    s:box(0,66,left,32,"panel")
    local function edge(i) return math.floor(i*left/7+.5) end
    for i,v in ipairs(weekdays) do
        local x=edge(i-1)
        s:label(x,66,edge(i)-x,32,T(v),i>5 and gold or muted,12,true,"CENTER")
    end
    local first=mondayIndex(calendarDate(year,month,1))-1
    local days=calendarDate(year,month+1,0).day
    local byDay={}
    local selected=month==selectedMonth and year==selectedYear and day
    for i,e in ipairs(S.events) do
        if year==(e.year or 2026) and month==(e.month or 12) then
            byDay[e.day]=byDay[e.day] or {}
            table.insert(byDay[e.day],i)
        end
    end
    for _,entries in pairs(byDay) do table.sort(entries,earlier) end
    local weeks=math.ceil((first+days)/7)
    local function rowEdge(i) return 98+math.floor(i*(h-98)/weeks+.5) end
    for k=0,weeks*7-1 do
        local d=k-first+1
        local col,row=k%7,math.floor(k/7)
        local x,y=edge(col),rowEdge(row)
        local cellW,cellH=edge(col+1)-x,rowEdge(row+1)-y
        if d<1 or d>days then
            s:box(x,y,cellW,cellH,"calOutside")
        else
            local entries=byDay[d] or {}
            local function choose(index)
                selectedMonth,selectedYear=month,year
                day,eventIndex,reveal=d,index,true
                H.redraw()
            end
            local today=d==now.day and month==now.month and year==now.year
            local b=s:card(x,y,cellW,cellH,selected==d,function() choose(entries[1]) end)
            F.ui.style(b,selected==d and "calSelected" or today and "calToday" or "calDay")
            if today then
                s:badge(x+5,y+4,24,16,tostring(d),"calTodayText","calBadge")
            else
                s:label(x+8,y+3,30,18,tostring(d),selected==d and gold or "calDayText",12,true)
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
                local btn=s:button(x+4,top+(j-1)*step,cellW-8,step-2,label,function() choose(index) end,
                    t,nil,false,10,true)
                btn.enter=function() F.ui.fullTip(btn,btn.label) end
                btn:SetScript("OnLeave",function() GameTooltip:Hide() end)
                if index==eventIndex then F.ui.style(btn,t[1],"found") end
                F.ui.font(btn.label,H.measure(label,10,true)>available-6 and 9 or 10,true)
                if favorites[e.group] then
                    H.symbol(btn,12,2,(step-14)/2,12,"favorite")
                    btn.label:ClearAllPoints()
                    F.ui.place(btn.label,15,0,cellW-25,step-2)
                end
            end
            if #entries>2 then
                s:button(x+4,y+cellH-18,cellW-8,15,"+"..(#entries-2).." "..T("more"),
                    function() choose(entries[3]) end,{"dark",gold},nil,false,10,true)
            end
        end
    end
    local entries=selected and byDay[day] or {}
    s:box(x0,66,right,h-66)
    s:label(x0+13,66,right-56,40,T("Day events").."   •   "..string.format("%02d.%02d.%04d",day,selectedMonth,selectedYear),gold,13,true):SetWordWrap(true)
    s:label(w-43,66,30,40,#entries,muted,11,true,"RIGHT")
    s:box(x0,106,right,1,"divider")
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
