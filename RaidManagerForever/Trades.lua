local _,F=...
local S,H,T=F.samples,F.hub,F.T
local gold,muted,white,green=H.gold,H.muted,H.white,H.green
local byJob,player,job,recipe=false,7,"Enchanting","Enchant Weapon - Spell Power"
local search,personal,craft,starred="","","",{}
local professions={"Tailoring","Enchanting","Alchemy","Blacksmithing","Leatherworking","Engineering","Skinning","Herbalism","Mining"}
local G=F.guild
local demoStarred=starred
local R=F.recipes
-- Recipe filters, shared by both views, and the open filter menu.
local kind,slot,menu
-- The recipe whose row was last brought into view.
local revealed
H.closers[#H.closers+1]=function()
    if H.section~=4 or not menu then return end
    menu=nil
    H.filter()
    return true
end
local purple={"whisper","whisperText"}
-- Draw the two refresh arrows once per pooled button using native UI lines.
local function refreshMark(button,primary)
    if not button.CreateLine then return end
    local mark=button.refreshMark
    if not mark then
        mark=CreateFrame("Frame",nil,button)
        button.refreshMark=mark
        mark:SetSize(16,16)
        mark:SetPoint("LEFT",button,"LEFT",10,0)
        mark.lines={}
        local function stroke(x,y,a,b)
            local line=mark:CreateLine(nil,"ARTWORK")
            line:SetThickness(1.6)
            line:SetStartPoint("CENTER",mark,x,y)
            line:SetEndPoint("CENTER",mark,a,b)
            table.insert(mark.lines,line)
        end
        for side=-1,1,2 do
            local x,y=-6*side,0
            for step=1,10 do
                local angle=step*math.pi/11
                local a,b=-side*6*math.cos(angle),side*6*math.sin(angle)
                stroke(x,y,a,b)
                x,y=a,b
            end
            stroke(x,y,side*2,y)
            stroke(x,y,x,side*5.5)
        end
    end
    for _,line in ipairs(mark.lines) do line:SetColorTexture(F.ui.rgb(F.ThemeManager.text(primary and F.ThemeManager.ink("primary") or gold))) end
    mark:Show()
end
local function matches(value,query)
    return value:lower():find(query:match("^%s*(.-)%s*$"):lower(),1,true)
end
local function favorite(s,x,y,id)
    s:button(x,y,28,28,"",function()
        starred[id]=not starred[id] or nil
        if G.active() then G.db.crafters[S.people[id].name]=starred[id] end
        if H.body.scrolls.players then H.body.scrolls.players.offset=0 end
        H.redraw()
    end,starred[id] and "bad" or "nav",12)
end
local function person(s,x,y,w,p,size)
    s:label(x,y,11,21,"•",p.online and "onlineDot" or "offlineDot",15,true)
    s:label(x+14,y,w-14,21,H.name(p),white,size or 12,true)
end
local function status(p)
    return T(p.online and "Online" or "Offline")
end
local function syncModal()
    local s=H.modal(454,282,T("Sync professions"))
    local own=G.active() and G.localJobs() or S.mine
    local draft={}
    for i,p in ipairs(own) do
        local gather=p.id and (p.id==393 or p.id==182 or p.id==186) or not p.id and i==2
        draft[i]=#S.people[1].jobs==0 and not gather
        for _,shared in ipairs(S.people[1].jobs) do if shared==p or p.id and shared.id==p.id then draft[i]=true end end
        local y=53+(i-1)*74
        local row,check
        local function paint()
            F.ui.style(row,draft[i] and "cardSelected" or "inset")
            F.ui.style(check,draft[i] and "checked" or "check")
            check.glyph:SetShown(draft[i])
        end
        row=s:card(18,y,418,64,draft[i],function() draft[i]=not draft[i] paint() end)
        check=s:box(30,y+23,18,18)
        H.symbol(check,15,1,1,16,"checkMark")
        paint()
        s:label(61,y+8,235,23,p.name.." ("..p.skill..")",white,12,true)
        s:label(61,y+32,235,19,T("Recipes").."  "..#G.recipes(p),muted,11)
        s:badge(312,y+22,110,21,T(gather and "Gathering" or "Crafting"),gather and muted or green)
    end
    if G.active() and #own==0 then s:label(18,64,418,26,T("Open the profession first"),muted) end
    s:button(126,225,140,36,T("Cancel"),H.close)
    s:button(276,225,160,36,T("Sync"),function()
        local jobs={}
        for i,p in ipairs(own) do if draft[i] then jobs[#jobs+1]=p end end
        if G.active() then
            if not G.shareJobs(jobs) then return end
        else
            S.people[1].jobs=jobs
        end
        if #jobs>0 then player=1 personal="" end
        H.close() H.redraw()
    end,"primary")
end
local function linkRecipe(id)
    local item=R.item(id)
    local link=not item and C_Spell.GetSpellLink and C_Spell.GetSpellLink(id)
    if (item or link) and ChatFrameUtil and ChatFrameUtil.LinkItem then ChatFrameUtil.LinkItem(item,link) end
end
-- The item tooltip over the name, Shift+click to link; a plain click runs "click".
-- "reagents": the cell may show the reagent box; a list with a reagent pane beside it does not.
local function recipeButton(b,name,id,click,reagents)
    b.action=function()
        if IsShiftKeyDown() then
            if id then linkRecipe(id) end
        elseif click then click() end
    end
    b:EnableMouse(true)
    -- With no "click" a plain click does nothing, so the cell does not flash as pressed.
    if not click then b.press:SetColorTexture(0,0,0,0) end
    b.recipe=id
    b.enter=function() R.hover(b,id,name,reagents) end
    b:SetScript("OnLeave",R.leave)
end
local function resetFilters()
    kind,slot,menu=nil,nil,nil
    H.filter()
end
-- Two dropdowns over a recipe list. Returns the height they take, zero when the
-- client tells nothing about these recipes.
local function filterBar(s,x,y,w,infos)
    local types,slots=R.facets(infos,kind,slot)
    local on=kind~=nil or slot~=nil
    local useful=#slots>0 or #types>1 or types[1] and types[1].value~="Other items"
    if not on and not useful then return 0 end
    local half=math.floor((w-6-(on and 28 or 0))/2)
    local function dropdown(key,bx,options,value,all,choose)
        local b=s:button(bx,y,half,F.ui.M.inputH,"",function()
            menu=menu~=key and key or nil
            if s.scrolls and s.scrolls.filtermenu then s.scrolls.filtermenu.offset=0 end
            H.filter()
        end,value and "on" or "dark",nil,true,F.ui.M.fontSm)
        b.label:SetText(T(value or all))
        -- Beside the reset button the narrowest column has no room for the arrow.
        local arrow=half>=100
        b.label:SetWidth(half-(arrow and 28 or 12))
        if arrow then H.symbol(b,11,half-16,7,10,gold) end
        if menu~=key then return end
        local choices={{label=all}}
        for _,o in ipairs(options) do choices[#choices+1]=o end
        local width=math.max(half,170)
        local height=math.min(#choices*24+8,s.h-y-32)
        return function()
            local list=s:scroll("filtermenu",math.min(bx,s.w-width),y+26,width,height)
            -- Above the recipe lists, which are scroll frames of the same page.
            if not list.raised then
                list.raised=true
                local level=s.frame:GetFrameLevel()+16
                list.viewport:SetFrameLevel(level)
                list.frame:SetFrameLevel(level+1)
                list.rail:SetFrameLevel(level+6)
            end
            local back=list:box(0,0,list.w,math.max(height,#choices*24+8),"popup")
            back:EnableMouse(true)
            for i,o in ipairs(choices) do
                local selected=(o.value and (o.value.label or o.value))==value
                list:button(4,4+(i-1)*24,list.w-8,22,T(o.label)..(o.count and "  ("..o.count..")" or ""),function()
                    menu=nil
                    choose(o.value)
                    for _,key in ipairs({"crafts","personal"}) do
                        if s.scrolls[key] then s.scrolls[key].offset=0 end
                    end
                    H.filter()
                end,selected and "on" or "nav",nil,true,F.ui.M.fontSm)
            end
            list:finish(#choices*24+8)
        end
    end
    local first=dropdown("type",x,types,kind,"All types",function(v) kind=v end)
    local second=dropdown("slot",x+half+6,slots,slot and slot.label,"All slots",function(v) slot=v end)
    if on then
        local reset=s:button(x+w-24,y,24,F.ui.M.inputH,"×",resetFilters,"nav")
        reset.enter=function() GameTooltip:SetOwner(reset,"ANCHOR_RIGHT") GameTooltip:SetText(T("Reset filters")) GameTooltip:Show() end
        reset:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    return F.ui.M.inputH+10,first or second
end
-- Folded professions of By player, per character; kept for the session only. A search
-- or a filter opens all of them so that no match stays hidden, and folding then lasts
-- only until the query changes.
local folded,searchFolded,searched={},{},nil
local function byPlayer(s)
    local people={}
    for i,p in ipairs(S.people) do if matches(p.name,search) then people[#people+1]=i end end
    local function rank(id)
        local p=S.people[id]
        return (starred[id] and 4 or 0)+(#p.jobs>0 and 2 or 0)+(p.online and 1 or 0)
    end
    table.sort(people,function(a,b)
        if rank(a)~=rank(b) then return rank(a)>rank(b) end
        return S.people[a].name<S.people[b].name
    end)
    local left=math.floor((s.w-16)*5/12)
    s:box(0,60,left,s.h-60)
    s:search(14,74,left-28,T("Search player..."),search,function(v)
        search=v s.scrolls.players.offset=0 H.filter()
    end)
    local list=s:scroll("players",14,118,left-20,s.h-130)
    local function jobLabel(v) return v.name.." ("..v.skill..")" end
    -- One row height for the whole list, so scrolling stays virtual.
    local lines=1
    for _,id in ipairs(people) do
        local total=11
        for _,v in ipairs(S.people[id].jobs) do total=total+H.measure(jobLabel(v),11,true)+21 end
        if total-5>list.w-8 and #S.people[id].jobs>1 then lines=2 break end
    end
    local extra=(lines-1)*21
    list:rows(people,68+extra,function(id,y)
        local p=S.people[id]
        local row=list:card(0,y,list.w,62+extra,player==id,function()
            player=id personal="" menu=nil
            if s.scrolls.personal then s.scrolls.personal.offset=0 end
            H.redraw()
        end)
        local shared=#p.jobs>0
        if not shared and id~=player then F.ui.style(row,"cardDim") end
        person(list,10,y+6,list.w-92,p)
        local x,top=11,y+36
        if not shared then list:badge(x,top,100,19,T("Not shared"),"69788f","badge") end
        for _,v in ipairs(p.jobs) do
            local label=jobLabel(v)
            local width=H.measure(label,11,true)+16
            if x>11 and x+width>list.w-8 then x,top=11,top+21 end
            list:badge(x,top,width,19,label,green,"good")
            x=x+width+5
        end
        list:button(list.w-72,y+5,28,28,"",function() H.whisper(p) end,"plain",7)
        favorite(list,list.w-38,y+5,id)
    end)
    local p,x,w=S.people[player],left+16,s.w-left-16
    s:box(x,60,w,s.h-60)
    person(s,x+14,72,w-105,p,13)
    s:label(x+28,94,w-122,18,status(p),muted,11)
    favorite(s,s.w-77,74,player)
    s:button(s.w-42,74,28,28,"",function() H.whisper(p) end,purple,7)
    s:box(x+14,114,w-28,1,"divider")
    if #p.jobs==0 then
        s:label(x+14,156,w-28,38,T("Professions not shared"),muted,12,false,"CENTER")
        if player==1 then s:button(x+w/2-96,206,192,32,T("Sync professions"),syncModal,"primary") end
        return
    end
    s:search(x+14,128,w-28,T("Search this player's recipes..."),personal,function(v)
        personal=v s.scrolls.personal.offset=0 H.filter()
    end)
    local query=personal:match("^%s*(.-)%s*$"):lower()
    local books,infos={},{}
    for j,v in ipairs(p.jobs) do
        local entries={}
        for _,r in ipairs(G.recipes(v)) do
            local id=G.recipeID(v,r)
            local info=R.info(id)
            entries[#entries+1]={name=r,id=id,info=info,quality=R.quality(info)}
            infos[#infos+1]=info
        end
        table.sort(entries,function(a,b)
            if a.quality~=b.quality then return a.quality>b.quality end
            return a.name<b.name
        end)
        books[j]=entries
    end
    local bar,drawMenu=filterBar(s,x+14,164,w-28,infos)
    local rows,pending,total={},0,0
    local folds=folded
    if query~="" or kind or slot then
        local key=table.concat({p.name,query,kind or "",slot and slot.label or ""},"\1")
        if key~=searched then searched,searchFolded=key,{} end
        folds=searchFolded
    else searched=nil end
    for j,v in ipairs(p.jobs) do
        local recipes={}
        for _,e in ipairs(books[j]) do
            if e.name:lower():find(query,1,true) then
                local fits,waiting=R.match(e.info,kind,slot)
                if fits then recipes[#recipes+1]=e elseif waiting then pending=pending+1 end
            end
        end
        total=total+#recipes
        local key=p.name.."\1"..v.name
        rows[#rows+1]={title=v.name.." ("..v.skill..")",count=#recipes,key=key,folded=folds[key]}
        if not folds[key] then
            for i=1,#recipes,2 do rows[#rows+1]={recipes[i],recipes[i+1]} end
            if #recipes==0 then rows[#rows+1]={empty=true} end
        end
    end
    if pending>0 then rows[#rows+1]={note=T("Still loading: %d"):format(pending)} end
    local filtered=(kind or slot) and total==0 and pending==0
    if filtered then rows={{note=T("No recipes match these filters.")},{reset=true}} end
    -- Row painters run again on scroll: never reassign the other list's variable.
    local book=s:scroll("personal",x+14,173+(bar or 0),w-20,s.h-186-(bar or 0))
    -- A grid of thin rules instead of boxes around recipes.
    book:rows(rows,30,function(row,y)
        if row.title then
            local function fold()
                folds[row.key]=not folds[row.key] or nil
                H.redraw()
            end
            local head=book:button(0,y+2,book.w,26,"",fold,{"dark",gold},nil,true,13)
            head.label:ClearAllPoints()
            F.ui.place(head.label,30,0,book.w-82,26)
            head.label:SetText(row.title)
            -- Drawn over the header without a mouse of their own: the whole row is one button.
            book:button(6,y+5,20,20,row.folded and "›" or "⌄",nil,"nav",nil,false,nil,true)
            local count=book:button(book.w-48,y+5,40,20,row.count,nil,"nav",nil,false,10,true)
            F.ui.tint(count.label,muted)
        elseif row.empty then
            book:label(8,y,book.w-16,30,T("No results"),muted)
        elseif row.note then
            book:label(8,y,book.w-16,30,row.note,muted,11,false,"CENTER"):SetWordWrap(true)
        elseif row.reset then
            book:button(math.floor(book.w/2)-80,y+2,160,26,T("Reset filters"),resetFilters,"soft")
        else
            local half=math.floor(book.w/2)
            book:box(half,y,1,30,"divider")
            book:box(0,y+29,book.w,1,"divider")
            for i,r in ipairs(row) do
                local x=i==1 and 0 or half+1
                local wide=i==1 and half or book.w-x
                local room=F.shop and 28 or 0
                local b=book:button(x,y,wide-room,30,R.paint(r.name,r.quality),nil,{"nav",white},nil,true,12)
                b.label:SetWordWrap(true)
                recipeButton(b,r.name,r.id,nil,true)
                if F.shop then F.shop.addButton(book,x+wide-27,y+3,24,r.id,r.name) end
            end
        end
    end)
    if drawMenu then drawMenu() end
end
-- What the chosen recipe takes, above its crafters. Returns the height of the box;
-- a list longer than "most" allows scrolls inside it.
local boxed
local function reagentBox(s,x,y,w,most,id)
    local list,plan
    if id then list,plan=R.reagents(id) end
    if not list then
        s:box(x,y,w,44,"inset")
        s:label(x+8,y+4,w-16,36,T("The game gave no reagent data."),muted,11,false,"CENTER"):SetWordWrap(true)
        return 44
    end
    local row=22
    local view=row*math.max(2,math.min(#list,math.floor((most-30)/row)))
    view=math.min(view,row*#list)
    s:box(x,y,w,view+30,"inset")
    local makes=R.makes(id,plan)
    local taken=makes and H.measure(T("Makes").." "..makes,11)+6 or 0
    s:label(x+8,y+4,w-16-taken,20,T("Reagents"),gold,11,true)
    if makes then s:label(x+w-8-taken,y+4,taken,20,T("Makes").." "..makes,muted,11,false,"RIGHT") end
    local rows=s:scroll("reagents",x+4,y+26,w-6,view)
    if boxed~=id then boxed,rows.offset=id,0 end
    rows:rows(list,row,function(entry,top)
        local name,icon=R.reagent(entry)
        local picture=rows:get("image",4,top+2,18,18)
        picture:SetTexture(icon or 134400)
        picture:SetTexCoord(.07,.93,.07,.93)
        F.ThemeManager.mask(rows.frame,picture)
        local count="×"..entry.count
        local wide=H.measure(count,12,true)+4
        rows:label(28,top,rows.w-34-wide,row,name,white,12)
        rows:label(rows.w-4-wide,top,wide,row,count,white,12,true,"RIGHT")
        local b=rows:button(0,top,rows.w,row,"",function() F.ui.shiftLink(entry.id) end,"chromeless",nil,false,nil,false,true)
        -- A plain click does nothing here, so the row does not light up.
        H.still(b)
        b.enter=function()
            GameTooltip:SetOwner(b,"ANCHOR_CURSOR_RIGHT")
            GameTooltip:SetItemByID(entry.id)
            GameTooltip:Show()
        end
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end)
    return view+30
end
local index
local function professionIndex()
    if index and #index.people==#S.people then
        local same=true
        for i,p in ipairs(S.people) do
            local old=index.people[i]
            if old.name~=p.name or old.jobs~=p.jobs then same=false break end
        end
        if same then return index end
    end
    local jobs,counts,seen,people={},{},{},{}
    for _,name in ipairs(professions) do jobs[name]={} counts[name]=0 seen[name]={} end
    for i,p in ipairs(S.people) do
        people[i]={name=p.name,jobs=p.jobs}
        for _,v in ipairs(p.jobs) do
            local known=seen[v.name]
            if known then
                jobs[v.name][#jobs[v.name]+1]={id=i,job=v}
                if v.recipeIDs then
                    for id in pairs(v.recipeIDs) do known[id]=true end
                else
                    for _,name in ipairs(v.recipes) do known[name]=true end
                end
            end
        end
    end
    for name,known in pairs(seen) do
        for _ in pairs(known) do counts[name]=counts[name]+1 end
    end
    index={people=people,jobs=jobs,recipes={},counts=counts}
    return index
end
local function byProfession(s)
    local data=professionIndex()
    local recipes=data.recipes[job]
    if not recipes then
        local complete=true
        recipes={}
        for _,crafter in ipairs(data.jobs[job]) do
            local names,ready=G.recipes(crafter.job)
            complete=complete and ready
            for _,r in ipairs(names) do
                local makers=recipes[r] or {}
                recipes[r]=makers
                makers[#makers+1]={id=crafter.id,skill=crafter.job.skill,job=crafter.job}
            end
        end
        if complete then data.recipes[job]=recipes end
    end
    local all,infos,made,rank={},{},{},{}
    for r,makers in pairs(recipes) do
        all[#all+1]=r
        made[r]=R.info(G.recipeID(makers[1].job,r))
        infos[#infos+1]=made[r]
        rank[r]=R.quality(made[r])
    end
    table.sort(all,function(a,b)
        if rank[a]~=rank[b] then return rank[a]>rank[b] end
        return a<b
    end)
    local names,listed,pending={},{},0
    local query=craft:match("^%s*(.-)%s*$"):lower()
    for _,r in ipairs(all) do
        if r:lower():find(query,1,true) then
            local fits,waiting=R.match(made[r],kind,slot)
            if fits then names[#names+1]=r listed[r]=true elseif waiting then pending=pending+1 end
        end
    end
    local active=listed[recipe] and recipe or names[1]
    local shown=#names
    if pending>0 then names[#names+1]=false end
    local left=math.max(150,math.floor((s.w-32)/4))
    -- The crafter column keeps enough room for a full name.
    local mid=math.min(math.floor((s.w-32)*5/12),s.w-32-left-180)
    local x=left+16
    s:box(0,60,left,s.h-60)
    for i,name in ipairs(professions) do
        local y=71+(i-1)*39
        s:button(10,y,left-20,34,name,function()
            job=name recipe=nil craft="" kind,slot,menu=nil,nil,nil s.scrolls.crafts.offset=0 H.redraw()
        end,job==name and "on" or "dark",nil,true)
        s:button(left-36,y+7,24,20,tostring(data.counts[name]),nil,"plain",nil,false,10,true)
    end
    s:box(x,60,mid,s.h-60)
    s:label(x+14,71,mid-80,25,job,gold,13,true)
    s:label(x+mid-64,71,50,25,shown<#all and shown.." / "..#all or shown,muted,11,false,"RIGHT")
    s:box(x+14,103,mid-28,1,"divider")
    s:search(x+14,116,mid-28,T("Search recipes..."),craft,function(v)
        craft=v s.scrolls.crafts.offset=0 H.filter()
    end)
    local bar,drawMenu=filterBar(s,x+14,150,mid-28,infos)
    bar=bar or 0
    local list=s:scroll("crafts",x+14,160+bar,mid-20,s.h-172-bar)
    local filtered=(kind or slot) and #names==0
    if #names==0 then
        list:label(0,28,list.w,30,T(filtered and "No recipes match these filters." or "No recipes"),muted,12,false,"CENTER"):SetWordWrap(true)
        if filtered then list:button(math.floor(list.w/2)-70,66,140,26,T("Reset filters"),resetFilters,"soft") end
    end
    local rowHeight=list.w<180 and 56 or 43
    -- Painting rows clears the surface, so an empty list keeps its message instead.
    if #names==0 then list:finish(0) else list:rows(names,rowHeight,function(r,y)
        if not r then
            list:label(0,y,list.w,rowHeight-6,T("Still loading: %d"):format(pending),muted,11,false,"CENTER")
            return
        end
        local online=0
        local makers=recipes[r]
        for _,c in ipairs(makers) do if S.people[c.id].online then online=online+1 end end
        local b=list:button(0,y,list.w,rowHeight-6,R.paint(r,rank[r]),function() recipe=r menu=nil H.redraw() end,active==r and "on" or "dark",nil,true,12)
        recipeButton(b,r,G.recipeID(makers[1].job,r),function() recipe=r menu=nil H.redraw() end)
        b.label:SetWidth(list.w-70)
        b.label:SetWordWrap(true)
        list:button(list.w-52,y+math.floor((rowHeight-27)/2),43,21,F.ui.color(online,green).."/"..#makers,nil,"plain",nil,false,10,true)
    end) end
    x=x+mid+16
    local width=s.w-x
    s:box(x,60,width,s.h-60)
    local room=F.shop and active and 34 or 0
    s:label(x+12,67,width-24-room,36,active and R.paint(active,rank[active]) or T("Select a recipe"),gold,12,true):SetWordWrap(true)
    if room>0 then F.shop.addButton(s,x+width-40,71,28,G.recipeID(recipes[active][1].job,active),active) end
    s:box(x+12,108,width-24,1,"divider")
    -- The recipe on the right may be far down the list: bring its row into view once.
    if active and revealed~=active then
        revealed=active
        for i,r in ipairs(names) do
            local top=(i-1)*rowHeight
            if r==active and (top<list.offset or top+rowHeight>list.offset+list.h) then
                list:scrollTo(top-math.floor((list.h-rowHeight)/2))
            end
        end
    end
    local crafters=recipes[active] or {}
    table.sort(crafters,function(a,b)
        local p,q=S.people[a.id],S.people[b.id]
        if p.online~=q.online then return p.online end
        if starred[a.id]~=starred[b.id] then return starred[a.id] or false end
        return p.name<q.name
    end)
    local top=119
    if active then
        -- A little over half of the pane at most: the crafters stay in view.
        local most=math.floor((s.h-128)*.55)
        top=115+reagentBox(s,x+12,115,width-24,most,G.recipeID(recipes[active][1].job,active))+8
    end
    -- A variable of its own, or the recipe rows would paint into this pane.
    local crew=s:scroll("makers",x+12,top,width-18,s.h-13-top)
    local narrow=crew.w<230
    if #crafters==0 then
        crew:label(0,28,crew.w,30,T("No crafters"),muted,12,false,"CENTER")
        crew:finish(0)
    else crew:rows(crafters,narrow and 90 or 63,function(c,y)
        local p=S.people[c.id]
        crew:glow(crew:box(0,y,crew.w,narrow and 84 or 57,"card"))
        person(crew,9,y+6,narrow and crew.w-15 or crew.w-87,p)
        crew:label(23,y+28,narrow and crew.w-29 or crew.w-106,22,F.ui.color(status(p),p.online and green or muted).."  •  "..T("Skill").." "..c.skill,muted,11)
        local buttonY=y+(narrow and 52 or 14)
        favorite(crew,crew.w-72,buttonY,c.id)
        crew:button(crew.w-38,buttonY,28,28,"",function() H.whisper(p) end,purple,7)
    end) end
    if drawMenu then drawMenu() end
end
local checking
H.onOpen[4]=function()
    menu,revealed=nil,nil
    if G.active() then checking=nil return end
    local session={}
    checking=session
    C_Timer.After(.65,function()
        if checking~=session then return end
        checking=nil
        if H.section==4 then H.filter() end
    end)
end
H.places[4]={
    save=function()
        return {byJob=byJob,player=player,name=S.people[player] and S.people[player].name,job=job,recipe=recipe,
            search=search,personal=personal,craft=craft,kind=kind,slot=slot,revealed=revealed}
    end,
    load=function(p)
        byJob,player,job,recipe=p.byJob,p.player,p.job,p.recipe
        -- The list may have been sorted anew.
        for i,person in ipairs(S.people) do if person.name==p.name then player=i end end
        search,personal,craft,kind,slot,revealed=p.search,p.personal,p.craft,p.kind,p.slot,p.revealed
    end,
}
H.builders[4]=function(s)
    if G.active() then
        local selected=S~=F.samples and S.people[player] and S.people[player].name
        S=G.trades()
        player=S.index[selected] or 1
        starred={}
        for i,p in ipairs(S.people) do starred[i]=G.db.crafters[p.name] end
    else
        if S~=F.samples then player=7 end
        S,starred=F.samples,demoStarred
    end
    local M=F.ui.M
    local tabW=math.min(140,math.floor((s.w-(F.shop and 380 or 340))/2))
    s:box(0,0,2*tabW+12,32)
    for i,label in ipairs({"By player","By profession"}) do
        s:button(4+(i-1)*(tabW+4),4,tabW,M.subTabH,T(label),function() byJob=i==2 menu,revealed=nil,nil H.redraw() end,byJob==(i==2) and "on" or "nav")
    end
    s:box(0,48,s.w,1,"divider")
    local synced=#S.people[1].jobs>0
    local off=G.active() and not G.shares("PROFS")
    -- The demo has nothing to compare with, so its button stays available.
    local state=G.active() and G.shareState() or nil
    G.drawnShare=state
    local labels={none="Not shared",changes="Changes to share",waiting="Waiting to send"}
    local status=T(off and "Exchange off" or checking and "Checking..." or labels[state] or "Up to date")
    local current=not (off or checking or labels[state])
    local syncX,y=s.w-162,4
    local chooseX=syncX-36
    local statusW=H.measure(status,M.fontMd,true)
    local cartX=chooseX-(F.shop and 36 or 0)
    if F.shop then F.shop.openButton(s,cartX,y,30,M.btnH) end
    local statusX=cartX-10-statusW
    s:label(statusX,y,statusW,M.btnH,status,current and green or gold,M.fontMd,true)
    if current then
        local size=16
        local icon=s:box(statusX-6-size,y+(M.btnH-size)/2,size,size,"chromeless")
        H.symbol(icon,15,0,0,size,green)
    end
    local choose=s:button(chooseX,y,30,M.btnH,"",syncModal,"plain",6)
    choose.enter=function() GameTooltip:SetOwner(choose,"ANCHOR_RIGHT") GameTooltip:SetText(T("Choose professions")) GameTooltip:Show() end
    choose:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local action
    if state=="changes" then action=function() G.updateJobs() H.redraw() end
    elseif state==nil or state=="none" then action=syncModal end
    local primary=action~=nil and (state~=nil or not synced)
    local sync=s:button(syncX,y,162,M.btnH,T("Sync professions"),action,
        action and (primary and "primary" or "soft") or "plain")
    sync:SetEnabled(action~=nil)
    if not action then sync:SetAlpha(.5) end
    refreshMark(sync,primary)
    if byJob then byProfession(s) else byPlayer(s) end
end


local tab,selected,query=1,nil,""
local tabNames={"Raid supplies","Materials","Enchanting & reagents","BoE gear","Raid trophies"}
local quality={COMMON={"quality_COMMON","bankCommon"},UNCOMMON={"quality_UNCOMMON","bankUncommon"},
    RARE={"quality_RARE","bankRare"},EPIC={"quality_EPIC","bankEpic"}}
local syncedAt,updated,loading,ready="18:20",false,false,0
local function remaining() return math.max(0,math.ceil(ready-GetTime())) end
local function requestLabel()
    if loading then return T("Searching...") end
    local n=remaining()
    return T("Request data")..(n>0 and " ("..n..T("s")..")" or "")
end
-- Simulate the mockup's one newer snapshot locally, with no guild traffic.
local function request()
    if remaining()>0 then return end
    loading,ready=true,GetTime()+12
    local function refresh()
        if H.section==5 then H.filter() end
    end
    local function tick()
        if remaining()==0 then refresh() return end
        if H.section==5 then H.body.request.label:SetText(requestLabel()) end
        C_Timer.After(1,tick)
    end
    refresh()
    C_Timer.After(1,tick)
    C_Timer.After(.55,function()
        loading=false
        local fresh=not updated
        if fresh then
            updated,syncedAt=true,date("%H:%M")
            S.bank[1][1].count=18
            S.bank[1][10]={name="Free Action Potion",count=15,quality="COMMON",icon=134715,
                info="Immunity to Stun and Movement Impairing for 30 sec"}
        end
        refresh()
        if H.section==5 then
            local message=H.body:button((H.body.w-360)/2,6,360,34,
                T(fresh and "Bank updated by Drunk Wolf" or "No newer snapshot"),nil,fresh and "good" or "on",nil,false,12,true)
            C_Timer.After(2,function()
                if H.section==5 and H.body.pool.top[H.body.used.top]==message then H.filter() end
            end)
        end
    end)
end
H.builders[5]=function(s)
    if G.active() then return G.bankView(s) end
    S=F.samples
    local w,h=s.w,s.h
    local M=F.ui.M
    local occupied,searching=0,query:find("%S")
    local panelW=w
    local who=updated and S.people[6] or S.people[2]
    s:badge(0,0,266,M.btnH,T("Updated by").."  "..F.ui.color(who.name,white).."  ("..syncedAt..")",muted)
    local enabled=remaining()==0
    s.request=s:button(w-178,0,178,M.btnH,requestLabel(),enabled and request or nil,enabled and "primary" or "plain",nil,false,M.fontMd)
    refreshMark(s.request,enabled)
    s:box(0,32,panelW,h-32,"panel")
    local tabW=math.floor((panelW-18)/5)
    for i=1,5 do
        local count=0
        local icon
        for _,it in pairs(S.bank[i]) do
            icon=icon or it.icon
            if i==tab then occupied=occupied+1 end
            if searching and matches(it.name,query) then count=count+1 end
        end
        local name=T(tabNames[i])
        local x,y=9+(i-1)*tabW,72
        local b=s:button(x,y,tabW-3,M.btnH,name,function() tab=i selected=nil H.redraw() end,i==tab and "on" or "plain")
        b.enter=function() GameTooltip:SetOwner(b,"ANCHOR_RIGHT") GameTooltip:SetText(name) GameTooltip:Show() end
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        if searching then
            b.label:SetWidth(tabW-27)
            s:badge(x+tabW-24,y+2,19,13,tostring(count),green,"good")
        end
    end
    local name=T(tabNames[tab])
    s:label(9,41,panelW-317,M.btnH,name.."  "..occupied.."/98",gold,M.fontLg,true)
    s:search(panelW-299,41,171,T("Search items..."),query,function(v) query=v H.filter() end)
    s:badge(panelW-121,41,112,M.btnH,(updated and "4965g" or "4820g").."  "..(updated and "80s" or "45s").."  12c",gold,"inset")
    local gridY=104
    local point,footer=H.bankGrid(s,0,gridY,panelW,h-gridY-51)
    s:box(8,footer,panelW-16,29,"inset")
    local title=s:label(16,footer,panelW*.58-20,29,"",muted,M.fontMd,true)
    local info=s:label(panelW*.58,footer,panelW*.42-16,29,"",green,M.fontSm,false,"RIGHT")
    local slots={}
    local function paint(i)
        local b=slots[i]
        if not b then return end
        local it=S.bank[tab][i]
        local found=searching and it and matches(it.name,query)
        local style=it and quality[it.quality]
        F.ui.style(b,style and style[1] or "slotEmpty",
            selected==i and "selected" or found and "found" or nil)
        b:SetAlpha(searching and not found and .25 or 1)
    end
    local function details(i)
        local prev=selected
        selected=i
        paint(prev) paint(i)
        local it=S.bank[tab][i]
        title:SetText(it and ("|T"..it.icon..":20:20|t  "..F.ui.color("["..it.name.."]",quality[it.quality][2]).."    ×"..it.count) or T("Hover over or select an item"))
        info:SetText(it and it.info or "")
    end
    for i=1,98 do
        local it=S.bank[tab][i]
        local col,row=(i-1)%14,math.floor((i-1)/14)
        local x,y,size=point(col,row)
        local b=s:button(x,y,size,size,"",function() details(it and i or nil) end,"dark",nil,false,M.fontXs,false,true)
        slots[i]=b
        paint(i)
        if not b.picture then b.picture=b:CreateTexture(nil,"ARTWORK") end
        b.picture:ClearAllPoints()
        F.ui.place(b.picture,1,1,size-2,size-2)
        b.picture:SetTexture(it and it.icon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        b.picture:SetTexCoord(.07,.93,.07,.93)
        F.ThemeManager.mask(b,b.picture)
        b.picture:Show()
        b.label:SetText(it and it.count>1 and tostring(it.count) or "")
        b.label:SetJustifyH("RIGHT")
        b.label:SetJustifyV("BOTTOM")
        if it then b.enter=function() details(i) end end
    end
    details(selected)
end
