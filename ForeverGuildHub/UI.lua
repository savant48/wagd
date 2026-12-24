local addon, F = ...
local T = F.T
local win, tabs, pages, status, dialog, render, selectTab, edit
local test, savedView
local tab, viewed, selected = 1, nil, F.raids[1].bosses[1]
local raid = F.raids[1]
local lootTitle, drops, focus, all = selected.name, selected.items, selected.items[1], false
local gold, muted = "f5d77f", "94a3b8"
local tier = {"fbbf24","38bdf8","cbd5e1"}
local function color(value,hex) return "|cff"..hex..value.."|r" end
local function priority(p) return color("P"..p,tier[p]) end

local M={headerH=38,classicHeaderH=54,sidebarW=160,btnH=24,btnSmH=20,btnLgH=28,
    inputH=24,subTabH=24,bottomTabH=28,roleW=36,roleH=15,iconMd=30,iconSm=22,
    fontXs=9,fontSm=10,fontMd=11,fontLg=13}
local round=function(n) return math.floor(n+.5) end
local placements,raidLists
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
    return tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255
end
local function fill(t,hex)
    local r,g,b=rgb(hex)
    t:SetColorTexture(r,g,b,1)
end
local function border(frame)
    local edges={}
    for i,anchors in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},{"TOPRIGHT","BOTTOMRIGHT"}}) do
        local edge=frame:CreateTexture(nil,"BORDER")
        edge:SetPoint(anchors[1],frame,anchors[1],0,0)
        edge:SetPoint(anchors[2],frame,anchors[2],0,0)
        if i<3 then edge:SetHeight(1) else edge:SetWidth(1) end
        edges[i]=edge
    end
    frame.edges=edges
end
local function style(frame,bg,edge,role)
    local native,transparent
    if F.ThemeManager then bg,edge,native,transparent=F.ThemeManager.paint(frame,bg,edge,role) end
    if not frame.bg then frame.bg=background(frame,0,0,0) end
    fill(frame.bg,bg)
    if not frame.edges then border(frame) end
    frame.bg:SetShown(not native and not transparent)
    for _,t in ipairs(frame.edges) do
        fill(t,edge or bg)
        t:SetShown(not native and not transparent)
    end
end
local function font(line,size,bold)
    local manager=F.ThemeManager
    local theme=manager and manager.theme or "modern"
    if manager then manager.fonts[line]={size,bold} end
    local path=theme=="classic" and (STANDARD_TEXT_FONT or GameFontNormal and GameFontNormal:GetFont())
    line:SetFont(path or "Interface\\AddOns\\ForeverGuildHub\\Media\\NotoSans-"..(bold and "Bold" or "Regular")..".ttf",size,"")
    local shadow=theme=="modern" and 0 or 1
    line:SetShadowColor(0,0,0,1)
    line:SetShadowOffset(shadow,-shadow)
end
local function text(parent,x,y,w,h,label,fontName,align)
    local line = place(parent:CreateFontString(nil,"OVERLAY",fontName or "GameFontHighlight"),x,y,w,h)
    line:SetJustifyH(align or "LEFT")
    line:SetWordWrap(false)
    font(line,fontName=="GameFontNormalLarge" and M.fontLg or fontName=="GameFontHighlightSmall" and M.fontSm or M.fontMd,fontName=="GameFontNormalLarge" or fontName=="GameFontNormal")
    if fontName=="GameFontNormal" or fontName=="GameFontNormalLarge" then line:SetTextColor(rgb(gold)) end
    F.caption(line,label or "")
    return line
end
local function button(parent,x,y,w,h,label,action,noTemplate)
    local b
    if not noTemplate then
        local ok,native=pcall(CreateFrame,"Button",nil,parent,"UIPanelButtonTemplate")
        if ok and native.GetRegions then
            b=native
            b.skinTemplate={}
            for _,r in ipairs({b:GetRegions()}) do
                if r:IsObjectType("Texture") then table.insert(b.skinTemplate,r) end
            end
            if b.NineSlice then table.insert(b.skinTemplate,b.NineSlice) end
            if #b.skinTemplate==0 then b.skinTemplate=nil end
        elseif ok then b=native end
    end
    b=place(b or CreateFrame("Button",nil,parent),x,y,w,h)
    b.skinButton=true
    style(b,"161c2b","29324a",noTemplate and "item" or "btn_secondary")
    local hover = b:CreateTexture(nil,"HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(0.6,0.75,1,0.09)
    local press = b:CreateTexture(nil,"OVERLAY")
    press:SetAllPoints()
    press:SetColorTexture(0.97,0.82,0.45,0.12)
    press:Hide()
    b:SetScript("OnMouseDown",function() press:Show() end)
    b:SetScript("OnMouseUp",function() press:Hide() end)
    b:SetScript("OnHide",function() press:Hide() end)
    b.label = text(b,4,0,w-8,h,label,nil,"CENTER")
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",action)
    return b
end
local function active(b,on)
    style(b,on and "262013" or "121722",on and "987632" or "252d42",b.skinRole=="item" and "item" or on and "btn_primary" or "btn_secondary")
    b.label:SetTextColor(rgb(on and gold or "cbd5e1"))
end
local function tooltip(b)
    if b.id and b.id > 0 then
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:SetItemByID(b.id)
        GameTooltip:Show()
    end
end
local function tipTarget(b)
    b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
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
        local tint=link and link:match("|cff(%x%x%x%x%x%x)") or "c084fc"
        link=name and color("["..name.."]",tint)
    end
    if name then names[id] = lower(name) end
    if not link then loadName(id) end
    return link or name or color("Item #"..id,muted), texture or C_Item.GetItemIconByID(id) or 134400
end
local function icon(parent,x,y,size,action)
    local b = button(parent,x,y,size,size,"",action,true)
    b.tex = place(b:CreateTexture(nil,"ARTWORK"),1,1,size-2,size-2)
    b.tex:SetTexCoord(0.07,0.93,0.07,0.93)
    tipTarget(b)
    return b
end
local function setIcon(b,id)
    b.id = id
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
local function list(parent,x,y,w,h,count,setup,draw)
    local area = panel(parent,x,y,w,h)
    local step = math.floor((h-30)/count)
    local visible=count
    local rows, data, offset = {}, {}, 0
    local footer = text(area,35,h-26,w-70,24,"","GameFontHighlightSmall","CENTER")
    local function paint()
        offset = math.min(math.max(offset,0),math.max(0,#data-visible))
        for i,row in ipairs(rows) do
            local entry = i<=visible and data[offset+i]
            row:SetShown(entry and true or false)
            if entry then
                row.entry = entry
                draw(row,entry)
                if row:IsMouseOver() and row.id then tooltip(row) end
            end
        end
        footer:SetText(#data == 0 and "" or color(("%d - %d  /  %d"):format(offset+1,math.min(offset+visible,#data),#data),muted))
    end
    local function move(delta)
        GameTooltip:Hide()
        offset = offset+delta
        paint()
    end
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel",function(_,delta) move(-delta*3) end)
    for i=1,count do
        local row = button(area,0,(i-1)*step,w,step-2,"")
        rows[i] = row
        setup(row,w,step-2)
    end
    local prev=button(area,0,h-26,30,M.btnH,"<",function() move(-visible) end)
    local nextPage=button(area,w-30,h-26,30,M.btnH,">",function() move(visible) end)
    if raidLists then
        raidLists[#raidLists+1]=function(ratio,delta)
            local width=w*ratio
            local height=h+delta
            visible=math.max(1,math.min(#rows,math.floor((height-28)/step)))
            area:SetHeight(height)
            prev:ClearAllPoints()
            place(prev,0,height-24,30,M.btnH)
            nextPage:ClearAllPoints()
            place(nextPage,width-30,height-24,30,M.btnH)
            footer:ClearAllPoints()
            place(footer,35,height-24,width-70,M.btnH)
            paint()
        end
    end
    function area:update(entries,reset)
        data = entries
        if reset then offset = 0 end
        paint()
    end
    function area:reveal(i)
        if i <= offset or i > offset+visible then offset = i-1 end
    end
    return area
end

F.ui={M=M,style=style,rgb=rgb,font=font,place=place,panel=panel,background=background,text=text,button=button,list=list,active=active,
    item=item,tipTarget=tipTarget,icon=icon,setIcon=setIcon,color=color,priority=priority}

local function buildEditor()
    dialog = panel(win,0,0,F.hub.w,F.hub.h)
    dialog:SetFrameLevel(win:GetFrameLevel()+40)
    dialog:EnableMouse(true)
    dialog:EnableMouseWheel(true)
    background(dialog,0.01,0.015,0.025,0.8)
    local box = panel(dialog,362,162,474,342)
    box:ClearAllPoints()
    box:SetPoint("CENTER")
    style(box,"141926","967739")
    local pic = icon(box,18,16,42)
    local title = text(box,72,14,380,25,"","GameFontNormalLarge")
    local note = text(box,72,39,380,20,"","GameFontHighlightSmall")
    local tiers, choices = {}, {}
    local id, slot, replaceP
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
    for p=1,3 do
        local level = p
        tiers[p] = button(box,18+(p-1)*148,108,142,36,"",function() choose(level) end)
    end
    local prompt = text(box,18,150,438,24,"","GameFontHighlightSmall")
    for i=1,6 do
        local b = button(box,18+((i-1)%2)*222,176+math.floor((i-1)/2)*32,216,29,"",function(self)
            if replaceP then choose(replaceP,self.id) end
        end)
        tipTarget(b)
        choices[i] = b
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
        setIcon(pic,id)
        title:SetText((item(id)))
        note:SetText(F.labels[slot]..(F.kind(id) == "TWO" and "  /  "..T("Both hands") or "")..
            (w and "    "..T("Current").."  "..priority(w.p).."  "..F.labels[w.slot] or ""))
        hand:SetShown(F.kind(id) == "ONE")
        hand.label:SetText(F.labels[slot].."    /    "..T("Switch hand"))
        for p=1,3 do
            local used = #F.occupants(list,slot,p)
            tiers[p].label:SetText(priority(p).."     "..used.."/"..F.capacity(slot,p))
            active(tiers[p],p == replaceP or (not replaceP and w and w.p == p))
        end
        local ids = replaceP and F.conflicts(list,id,slot,replaceP) or {}
        if replaceP then
            prompt:SetText(color(#ids==2 and replaceP==1 and F.kind(id)=="TWO" and
                T("Both items will be removed. Click either to confirm.") or T("Click an item below to replace it."),gold))
        else
            prompt:SetText(color(T("Select a priority to add or move this item."),muted))
            for p=1,3 do
                for _,other in ipairs(F.occupants(list,slot,p)) do ids[#ids+1] = other end
            end
        end
        for i,b in ipairs(choices) do
            b.id = ids[i]
            b:SetShown(b.id ~= nil)
            if b.id then b.label:SetText(priority(list[b.id].p).."   "..item(b.id)) end
        end
    end
    edit = function(itemID)
        id, replaceP = itemID, nil
        slot = F.me.wishlist[id] and F.me.wishlist[id].slot or F.slot(id)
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

local function buildBrowser(page)
    local previous, query, results = nil, "", {}
    local frame=panel(page,270,0,714,488)
    frame:SetFrameLevel(page:GetFrameLevel())
    style(frame,"121621","262e42")
    style(panel(page,0,44,258,444),"111520","232b3f")
    local heading = text(page,284,25,233,24,"","GameFontNormal")
    font(heading,13,true)
    local count = text(page,520,27,450,20,"","GameFontHighlightSmall")
    local picker
    local dropdown=button(page,0,0,258,M.inputH,"",function() picker:SetShown(not picker:IsShown()) end)
    active(dropdown,true)
    F.hub.symbol(dropdown,11,226,4,16,gold)
    local field = panel(page,520,0,258,M.inputH)
    style(field,"0d111a","2b354f")
    F.hub.symbol(field,9,8,4,16,muted)
    local search = place(CreateFrame("EditBox",nil,field),30,0,190,M.inputH)
    search:SetAutoFocus(false)
    font(search,12)
    search:SetMaxLetters(100)
    local placeholder = text(field,30,0,190,M.inputH,color("Search all raids by name or ID",muted),"GameFontHighlightSmall")
    local function clear()
        search:SetText("")
        search:ClearFocus()
    end
    local reset = button(field,218,0,28,M.inputH,"X",clear,true)
    style(reset,"0d111a",nil,"chromeless")
    search:SetScript("OnEscapePressed",clear)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    search:SetScript("OnHide",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",function(self)
        local raw = self:GetText()
        query = lower(raw:match("|Hitem:(%d+)") or raw:match("^%s*(.-)%s*$"))
        placeholder:SetShown(raw == "")
        reset:SetShown(raw ~= "")
        if query ~= "" and not query:match("^%d+$") and nextItem == 1 then indexNames() end
        render()
    end)
    reset:Hide()
    local function demand(id)
        search:ClearFocus()
        if query == "" then F.showLoot(selected.name,selected.items,id)
        elseif #results > 0 then F.showLoot("Search results",results,id) end
    end
    local view = button(page,788,0,184,M.btnH,"View boss demand",function() demand() end)
    local empty = text(page,276,180,708,34,"","GameFontHighlight","CENTER")
    local nav = list(page,8,52,242,430,12,function(row,w,h)
        row.title=text(row,10,0,w-20,h)
        row:SetScript("OnClick",function(self)
            selected=self.entry
            clear()
            if IsShiftKeyDown() then F.showLoot(selected.name,selected.items) return end
            render()
        end)
    end,function(row,boss)
        local on=query=="" and boss==selected
        active(row,on)
        if not on then style(row,"111520") end
        row.title:SetText(color("•   "..boss.name,on and gold or muted))
    end)
    picker=panel(page,0,26,258,8+26*#F.raids)
    picker:SetFrameLevel(page:GetFrameLevel()+15)
    style(picker,"141926","796332")
    local function choose(r)
        raid,selected=r,r.bosses[1]
        picker:Hide()
        nav:update(r.bosses,true)
        clear()
        render()
    end
    for i,r in ipairs(F.raids) do
        button(picker,4,4+26*(i-1),250,M.btnH,r.name.." ("..r.size..")",function() choose(r) end)
    end
    local native
    if MenuUtil then
        native=place(CreateFrame("DropdownButton",nil,page,"WowStyle1DropdownTemplate"),0,0,258,M.inputH)
        native:SetupMenu(function(_,root)
            for _,r in ipairs(F.raids) do
                root:CreateRadio(r.name.." ("..r.size..")",function() return raid==r end,function() choose(r) end)
            end
        end)
        native:Hide()
    end
    picker:Hide()
    page:SetScript("OnHide",function() picker:Hide() end)
    local items = list(page,282,56,690,426,8,function(row,w,h)
        row.pic = place(row:CreateTexture(nil,"ARTWORK"),7,7,M.iconMd,M.iconMd)
        row.pic:SetTexCoord(.07,.93,.07,.93)
        row.title = text(row,48,2,420,21)
        font(row.title,12,true)
        row.source = text(row,48,22,586,20,"","GameFontHighlightSmall")
        row.slot = text(row,477,3,111,20,"","GameFontHighlightSmall","RIGHT")
        row.priority=text(row,597,2,85,21,"","GameFontNormal","CENTER")
        tipTarget(row)
        row:SetScript("OnClick",function(self)
            search:ClearFocus()
            if IsShiftKeyDown() then demand(self.id) else edit(self.id) end
        end)
    end,function(row,id)
        local link, texture = item(id)
        local wish, info = F.me.wishlist[id], F.englishItems[id]
        row.id=id
        row.pic:SetTexture(texture)
        row.title:SetText(link)
        local stats=info and info[3] or ""
        row.source:SetText(query~="" and color(table.concat(sources[id].labels,"; "),muted) or color(stats~="" and stats or "#"..id,"52dbaa"))
        local slot = F.labels[wish and wish.slot or F.slot(id)]
        if F.kind(id)=="TWO" then slot="Two-hand" end
        if F.kind(id)=="ONE" and not wish then slot="One-hand" end
        row.slot:SetText(color(slot..(info and info[2]~="" and "   ilvl "..info[2] or ""),muted))
        row.priority:SetText(wish and priority(wish.p)..(wish.slot=="WEAPON_OFF" and " OH" or "") or "")
        style(row,wish and "1c1a16" or "0e121b",wish and "776135" or "20283b")
    end)
    page.render = function()
        local classic=native and F.ThemeManager.theme=="classic"
        dropdown:SetShown(not classic)
        dropdown.label:SetText(raid.name.." ("..raid.size..")")
        if native then
            native:SetShown(classic and true or false)
            if classic then
                picker:Hide()
                if native.OverrideText then native:OverrideText(dropdown.label:GetText()) end
            end
        end
        local searching = query ~= ""
        local pending = false
        results = selected.items
        if searching then
            results = {}
            local numeric = query:match("^%d+$")
            for _,id in ipairs(order) do
                local key = numeric and tostring(id) or names[id]
                if not key then pending = loading
                elseif key:find(query,1,true) then results[#results+1] = id end
            end
        end
        heading:SetText(searching and T("All raids") or selected.name)
        local unit = searching and (#results == 1 and " "..T("match") or " "..T("matches")) or (#results == 1 and " "..T("drop") or " "..T("drops"))
        count:SetText(color((searching and "" or raid.name.."   /   ")..#results..unit..(pending and "  /  "..T("Loading...") or ""),muted))
        view.label:SetText(searching and T("View results demand") or T("View boss demand"))
        view:SetEnabled(#results > 0)
        empty:SetText(#results == 0 and color(pending and T("Loading item names...") or T("No matching loot in any raid."),muted) or "")
        nav:update(raid.bosses)
        local key = searching and query or selected
        items:update(results,previous ~= key)
        previous = key
    end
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
    s:label(18,43,700,24,"CSV    /    "..count.." "..T("wishes"),muted)
    s:box(18,74,704,306,"0d111a","2b354f")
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
        box:SetTextColor(rgb("e2e8f0"))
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

local function buildCharacter(page)
    local slots={
        "HEAD","NECK","SHOULDER","BACK","CHEST","WRIST","WEAPON_MAIN","WEAPON_OFF",
        "HANDS","WAIST","LEGS","FEET","FINGER","TRINKET","RANGED","OTHER",
    }
    local cards={}
    local center=panel(page,0,0,1,1)
    style(center,"10141f","273047","panel")
    local model=place(CreateFrame("PlayerModel",nil,center),0,24,124,250)
    local rotate={}
    for i,delta in ipairs({-1,1}) do
        rotate[i]=button(center,i==1 and 4 or 96,275,24,M.btnH,i==1 and "<" or ">",function()
            if model.SetFacing then model:SetFacing(model:GetFacing()+delta*.4) end
        end,true)
    end
    local title=text(page,0,0,310,M.btnH,"","GameFontNormal")
    local stats=text(page,315,0,210,M.btnH,"","GameFontHighlightSmall")
    local totals=text(page,540,0,160,M.btnH,"",nil,"CENTER")
    local back=button(page,744,0,240,M.btnH,"My character",function()
        if test then selectTab(3) else F.showCharacter(F.name) end
    end)
    local function change(b,mouse)
        if not b.id then return end
        if mouse=="RightButton" and not test and viewed==F.name then edit(b.id)
        elseif IsShiftKeyDown() then F.showLoot("Selected item",{b.id},b.id) end
    end
    local geometry=placements
    placements=nil
    local viewport=CreateFrame("ScrollFrame",nil,page)
    local grid=panel(viewport,0,0,1,360)
    viewport:SetScrollChild(grid)
    viewport:EnableMouseWheel(true)
    local limit,offset=0,0
    viewport:SetScript("OnMouseWheel",function(_,delta)
        offset=math.max(0,math.min(limit,offset-delta*45))
        viewport:SetVerticalScroll(offset)
    end)
    for _,slot in ipairs(slots) do
        local card=panel(grid,0,0,1,1)
        cards[slot]=card
        style(card,"121621","262e42","card")
        text(card,5,0,125,13,F.labels[slot],"GameFontHighlightSmall")
        card.gear,card.wishes={},{}
        for j=1,#F.slots[slot] do
            card.gear[j]=icon(card,5+(j-1)*32,13,M.iconMd)
        end
        local x=math.max(41,9+#card.gear*32)
        card.empty=text(card,x,14,25,24,"")
        for j=1,6 do
            local chip=icon(card,x+(j-1)*32,13,M.iconMd,change)
            chip.mark=text(chip,0,0,M.iconMd,13,"",nil,"RIGHT")
            card.wishes[j]=chip
        end
    end
    placements=geometry
    function page.resize(w,h)
        local height=h-130
        viewport:ClearAllPoints()
        place(viewport,0,28,w,height)
        grid:SetWidth(w)
        limit=math.max(0,360-height)
        offset=math.min(offset,limit)
        viewport:SetVerticalScroll(offset)
        local showModel=w>=840
        local gap=showModel and 140 or 8
        local width=math.floor((w-gap)/2)
        center:ClearAllPoints()
        place(center,width+8,31,124,352)
        center:SetShown(showModel)
        for i,slot in ipairs(slots) do
            local card=cards[slot]
            card:ClearAllPoints()
            place(card,i<=8 and 0 or width+gap,((i-1)%8)*45,width,44)
        end
    end
    local currentUnit
    page.render = function()
        local state = test or F
        local record = state.db[viewed] or F.me
        local count = 0
        local sums={0,0,0}
        for _,wish in pairs(record.wishlist) do count=count+1 sums[wish.p]=sums[wish.p]+1 end
        totals:SetText(priority(1).."  "..sums[1].."    "..priority(2).."  "..sums[2].."    "..priority(3).."  "..sums[3])
        title:SetText(viewed)
        stats:SetText(count.. " "..T("wishes").."   /   "..date("%d %b %H:%M",record.updatedAt))
        back:SetShown(test ~= nil or viewed ~= F.name)
        back.label:SetText(test and T("Back to loot") or T("My character"))
        local unit = state.roster[viewed] and state.roster[viewed].unit
        model:SetShown(unit ~= nil)
        for _,arrow in ipairs(rotate) do arrow:SetShown(unit and F.ThemeManager.theme~="modern") end
        if unit and unit ~= currentUnit then model:SetUnit(unit) end
        currentUnit = unit
        for slot,card in pairs(cards) do
            for j,b in ipairs(card.gear) do
                local index=F.slots[slot][j]
                setIcon(b,record.equip[index])
                if not test and viewed==F.name and GetInventoryItemTexture then
                    local tex=GetInventoryItemTexture("player",index)
                    if not tex and GetInventorySlotInfo then
                        local keys={"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands","Finger0","Finger1","Trinket0","Trinket1","Back","MainHand","SecondaryHand","Ranged","Tabard"}
                        tex=select(2,GetInventorySlotInfo(keys[index].."Slot"))
                    end
                    if tex then b.tex:SetTexture(tex) b.tex:Show() b.label:SetText("") end
                end
            end
            local count=0
            for p=1,3 do
                for _,id in ipairs(F.occupants(record.wishlist,slot,p)) do
                    count=count+1
                    local chip=card.wishes[count]
                    setIcon(chip,id)
                    chip.mark:SetText(priority(p))
                end
            end
            for j,chip in ipairs(card.wishes) do chip:SetShown(j<=count) end
            card.empty:SetText(count==0 and "—" or "")
        end
    end
    page:SetScript("OnShow",function() currentUnit = nil end)
end

local function buildLoot(page)
    local previous, previousDrops, previousScope
    local title = text(page,0,0,290,30,"","GameFontNormalLarge")
    local target = text(page,304,0,380,30)
    local scope = button(page,690,0,156,28,"",function() all = not all render() end)
    local inspect = button(page,854,0,130,28,"Inspect nearby",function()
        if test then
            test.empty = not test.empty
            render()
            return
        end
        if UnitIsGroupLeader("player") then F.queueInspect() else F.say("Only the group leader can refresh nearby gear.") end
    end)
    local menu = list(page,0,40,292,448,11,function(row,w,h)
        row.pic = place(row:CreateTexture(nil,"ARTWORK"),4,3,29,29)
        row.title = text(row,40,0,w-46,h,"","GameFontHighlightSmall")
        tipTarget(row)
        row:SetScript("OnClick",function(self) focus = self.id render() end)
    end,function(row,id)
        local label, texture = item(id)
        row.id = id
        row.pic:SetTexture(texture)
        row.title:SetText(label)
        active(row,id == focus)
    end)
    local function header(x,w,label)
        text(page,x,37,w,26,color(label,muted),"GameFontHighlightSmall")
    end
    header(316,190,"PLAYER")
    header(514,70,"PRIORITY")
    header(600,130,"EQUIPPED")
    header(746,214,"LAST SYNC   /   STATUS")
    local empty = text(page,305,172,677,34,"","GameFontHighlight","CENTER")
    local candidates = list(page,304,66,680,422,9,function(row,w,h)
        row.name = text(row,12,0,190,h)
        row.p = text(row,220,0,68,h)
        row.gear = {icon(row,296,7,M.iconSm),icon(row,334,7,M.iconSm)}
        row.stamp = text(row,442,0,231,h,"","GameFontHighlightSmall")
        row:SetScript("OnClick",function(self) F.showCharacter(self.entry.name) end)
    end,function(row,entry)
        local c = entry.class and RAID_CLASS_COLORS[entry.class]
        row.name:SetText(entry.name)
        row.name:SetTextColor(c and c.r or 1,c and c.g or 1,c and c.b or 1)
        row.p:SetText(priority(entry.p))
        local slots = F.slots[entry.slot]
        if F.kind(focus) == "TWO" then slots = {16,17} end
        for j,b in ipairs(row.gear) do
            b:SetShown(slots[j] ~= nil)
            if slots[j] then setIcon(b,entry.equip[slots[j]]) end
        end
        local stamp = date("%d %b  %H:%M",entry.updatedAt)
        if entry.live then stamp = stamp..color("   "..T("Live"),"77e2cf") end
        if entry.acquired then stamp = stamp..color("   "..T("Acquired"),gold) end
        row.stamp:SetText(stamp)
    end)
    page.render = function()
        title:SetText(T(lootTitle))
        scope.label:SetText(all and T("All cached players") or T("Current group"))
        inspect.label:SetText(test and (test.empty and T("Show wishes") or T("Empty list")) or T("Inspect nearby"))
        local rows = test and test.empty and {} or F.candidates(focus,all,test)
        target:SetText(color(#rows.."  /  ",gold)..item(focus))
        if previousDrops ~= drops or previous ~= focus then
            for i,id in ipairs(drops) do if id == focus then menu:reveal(i) break end end
        end
        menu:update(drops)
        candidates:update(rows,focus ~= previous or previousDrops ~= drops or all ~= previousScope)
        if #rows == 0 then
            empty:SetText(color(all and T("No cached player has selected this item.") or
                T("No matching wishes in this group. Click Current group to see all cached players."),muted))
        else empty:SetText("") end
        previous, previousDrops, previousScope = focus, drops, all
    end
end

local sourceColors = {Worn="77e2cf", Bag="a5bfff", Token="ffd36b", Bank="d5aaff", Loot="ffa576"}
local function tierLabel(cell,known)
    if cell.source then return color(T(cell.source),sourceColors[cell.source]) end
    if not known then return color("?",muted) end
    if cell.p then return priority(cell.p) end
    return color("-",muted)
end

local function buildSets(page)
    local family, filterSlot, most, cached, reset = nil, nil, false, false, true
    local function update()
        reset = true
        render()
    end
    local mine = panel(page,0,0,984,68)
    style(mine,"121621","262e42")
    local summary = text(mine,12,7,182,23,"","GameFontNormalLarge")
    local group = text(mine,12,33,182,22,"","GameFontHighlightSmall")
    local bank, headers, families = {}, {}, {}
    for i,slot in ipairs(F.tierSlots) do
        local key, index = slot, i
        local x = 196+(i-1)*131
        local b = button(mine,x,34,124,26,"",function() if not test then F.toggleBank(key) end end)
        b.item=icon(mine,x,6,M.iconSm)
        b.state = text(mine,x+23,3,101,29,"","GameFontHighlightSmall","CENTER")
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
                if self.token then F.showLoot("Tier 1 token",{self.token},self.token) end
            end)
            cell.tex=place(cell:CreateTexture(nil,"ARTWORK"),3,7,M.iconSm,M.iconSm)
            cell.label:ClearAllPoints()
            place(cell.label,24,0,55,h-2)
            tipTarget(cell)
            row.cells[i] = cell
        end
    end,function(row,entry)
        active(row,entry.name == (test or F).name)
        local c = entry.class and RAID_CLASS_COLORS[entry.class]
        row.player:SetText(entry.name)
        row.player:SetTextColor(c and c.r or 1,c and c.g or 1,c and c.b or 1)
        row.family:SetText(entry.family or "?")
        local total = entry.known and entry.count.."/6" or (entry.count > 0 and entry.count.."+/6" or "?")
        row.total:SetText(color(total,entry.count == 6 and "77e2cf" or gold))
        row.last:SetText(color(entry.updatedAt and date("%d %b %H:%M",entry.updatedAt) or T("No sync"),muted))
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
            b.label:SetText(marked and color(T("[x] Bank"),"d5aaff") or T("[ ] Bank"))
            active(b,marked)
            active(headers[i],i == filterSlot)
        end
        for i,b in ipairs(families) do active(b,(i == 1 and not family) or b.label:GetText() == family) end
        missing.label:SetText(filterSlot and T("Missing").." "..F.labels[F.tierSlots[filterSlot]].."   x" or T("All slots"))
        active(missing,filterSlot)
        sort.label:SetText(most and T("Most pieces first") or T("Fewest pieces first"))
        scope.label:SetText(cached and T("All cached players") or T("Current group"))
        local rows = F.tierRows(cached,family,filterSlot,most,test)
        players:SetText(T("PLAYERS").."   "..#rows)
        empty:SetText(#rows == 0 and T("No matching players. Clear a filter or check for missing sync data.") or "")
        grid:update(rows,reset)
        reset = false
    end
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
    "Click a drop to set priority. Shift-click a boss or item to view demand.",
    "Right-click a wish to edit it. Shift-click to view demand.",
    "Click a player to view their wishlist. Hover equipment for item details.",
    "Click a slot header for missing pieces, P1 first. Click a cell for token demand. ? = incomplete data. Bank flags are manual.",
}
render = function()
    if not win or not win:IsShown() then return end
    pages[tab].render()
    local hint = tab == 2 and viewed ~= F.name and T("Viewing a shared wishlist. Shift-click an item to see demand.") or hints[tab]
    status:SetText(color(T(hint),muted))
    local locked=F.locked()
    win.sync:SetShown(not F.guild.live or test~=nil)
    win.sync:SetText(locked and color(F.me.pendingSync and T("Paused  /  pending") or T("Chat only"),gold)
        or color(F.me.pendingSync and T("Sync pending") or T("Sync enabled"),"77e2cf"))
    win.share:SetShown(not test and (F.guild.live and IsInGuild() and not locked or not F.guild.live and locked))
    win.export:SetShown(tab==2 and (test or F).db[viewed]~=nil)
    win.closeTest:SetShown(test~=nil)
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

local function build()
    win = CreateFrame("Frame","ForeverGuildHubWindow",UIParent)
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
    table.insert(UISpecialFrames,"ForeverGuildHubWindow")
    local area=F.hub.build(win)
    local geometry,lists={},{}
    placements,raidLists=geometry,lists
    tabs,pages={},{}
    local labels={"Raid Browser","My Character","Demand","Set Priority"}
    local widths={128,120,96,136}
    local x=0
    for _,index in ipairs({1,2,4,3}) do
        tabs[index]=button(area,x,0,widths[index],M.subTabH,labels[index],function()
            if test and index==1 then return end
            if index==2 then viewed=(test or F).name end
            selectTab(index)
        end)
        x=x+widths[index]+6
    end
    win.closeTest=button(area,804,0,180,M.btnH,"Close preview",function() F.closeTestView() end)
    win.share=button(area,780,0,204,M.btnH,"Share in Chat",function()
        if F.guild.live ~= F.locked() then F.share() else render() end
    end)
    style(win.share,"1a2133","806831")
    F.hub.symbol(win.share,10,12,7,18,gold)
    win.share.label:SetTextColor(rgb(gold))
    win.share.label:ClearAllPoints()
    place(win.share.label,27,0,166,M.btnH)
    style(panel(area,0,29,984,1),"252d42")
    for i=1,4 do
        pages[i]=panel(area,0,37,984,488)
        pages[i]:Hide()
    end
    status=text(area,0,542,984,20,"","GameFontHighlightSmall")
    win.sync=text(area,0,564,230,M.btnH,"","GameFontHighlightSmall")
    win.export=button(area,242,564,195,M.btnH,"Export Wish List",exportWishlist)
    button(area,448,564,172,M.btnH,"Loot settings",function() F.Loot.settings() end)
    button(area,631,564,198,M.btnH,"Raid Loot",function() F.Loot.open() end)
    win.devButton=button(area,840,564,144,M.btnH,"Dev",function() F.toggleDeveloper() end)
    buildBrowser(pages[1])
    buildCharacter(pages[2])
    buildLoot(pages[3])
    buildSets(pages[4])
    placements,raidLists=nil,nil
    function F.resizeRaids(w,h)
        local ratio=w/984
        for _,g in ipairs(geometry) do
            local f=g.frame
            local parent=f:GetParent()
            local childRatio=parent.raidFixedWidth and 1 or ratio
            f.raidFixedWidth=g.w==g.h and g.w<=44 or parent.raidFixedWidth
            local width=f.raidFixedWidth and g.w or g.w*childRatio
            local y=g.y>=542 and parent==area and g.y+h-590 or g.y
            local height=parent==area and g.h==488 and h-102 or g.h
            f:ClearAllPoints()
            place(f,g.x*childRatio,y,width,height)

        end
        for _,layout in ipairs(lists) do layout(ratio,h-590) end
        if pages[2].resize then pages[2].resize(w,h) end
        if dialog then dialog:SetSize(F.hub.w,F.hub.h) end
    end
    buildEditor()
    win:SetScript("OnHide",function()
        F.hub.close()
        dialog:Hide()
        GameTooltip:Hide()
        F.Loot.showSurface(true)
        if test then F.closeTestView() end
    end)
end

selectTab = function(index)
    if not win then build() end
    F.Loot.showSurface(false)
    tab = index
    dialog:Hide()
    F.hub.go(1)
    win:Show()
    for i,b in pairs(tabs) do active(b,tab == i) end
    for i=1,4 do
        pages[i]:SetShown(tab == i)
    end
    if tab == 4 and not test then F.scanTier() end
    if F.lootVisible() then F.queueInspect() end
    render()
end

-- Only reserve the left margin when both windows were opened explicitly.
local original
function F.fitMain()
    if not win then return end
    local left=F.developerWidth()
    if left>0 and not original then original={win:GetPoint(1)} end
    local h=F.hub
    local extraBottom=F.ThemeManager.theme~="modern" and 32 or 0
    local userScale=(F.guild.settings.uiScale or 85)/100
    local fit=math.min((UIParent:GetWidth()-left-20)/h.w,(UIParent:GetHeight()-20)/(h.h+extraBottom))
    local scale=math.max(.5,math.min(userScale,fit))
    win:SetScale(scale)
    if left>0 then
        win:ClearAllPoints()
        win:SetPoint("CENTER",UIParent,"CENTER",left/(2*scale),0)
    elseif original then
        win:ClearAllPoints()
        win:SetPoint(unpack(original))
        original=nil
    end
end

function F.mainVisible()
    return win and win:IsShown()
end

function F.hideForLoot()
    if F.mainVisible() then win:Hide() end
end

function F.showLoot(title,ids,id)
    lootTitle,drops,focus=title,ids,id or ids[1]
    selectTab(3)
end
function F.showCharacter(name)
    if test and not test.db[name] then F.closeTestView() end
    viewed = name
    selectTab(2)
end
function F.openSettings()
    if dialog then dialog:Hide() end
    if not F.mainVisible() then F.toggle() end
    F.hub.go(6)
end
function F.toggle()
    if F.mainVisible() then win:Hide() else
        local section=F.hub.section
        selectTab(tab)
        if section~=1 then F.hub.go(section) end
    end
end

-- The optional wish/gear preview is only entered by an explicit Test views click.
function F.openTestView(state,id)
    if not win then build() end
    if not savedView then
        savedView={filters=pages[4].filters({}),tab=tab,viewed=viewed,all=all,title=lootTitle,drops=drops,focus=focus}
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
    pages[4].filters(old.filters)
    if win:IsShown() then win:Hide() end
end

function F.createMinimapButton()
    if not Minimap or ForeverGuildHubMinimapButton then return end
    local b = CreateFrame("Button","ForeverGuildHubMinimapButton",Minimap)
    b:SetSize(32,32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+10)
    b:SetHighlightTexture(136477)
    local base = b:CreateTexture(nil,"BACKGROUND")
    base:SetTexture(136467)
    base:SetSize(25,25)
    base:SetPoint("CENTER")
    b.icon = b:CreateTexture(nil,"ARTWORK")
    b.icon:SetTexture("Interface\\AddOns\\ForeverGuildHub\\Media\\Icon")
    b.icon:SetSize(20,20)
    b.icon:SetPoint("CENTER")
    local rim = b:CreateTexture(nil,"OVERLAY")
    rim:SetTexture(136430)
    rim:SetSize(53,53)
    rim:SetPoint("TOPLEFT")

    local function position()
        -- Button collectors own the layout after reparenting.
        if b:GetParent() ~= Minimap then return end
        local angle = ForeverGuildHubDB.minimapAngle or math.rad(225)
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
        ForeverGuildHubDB.minimapAngle = math.atan2(y/scale-cy,x/scale-cx)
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
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick",function() GameTooltip:Hide() F.toggle() end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("ForeverGuild Hub")
        GameTooltip:AddLine(T("Click to open or close."),1,1,1)
        if self:GetParent() == Minimap then GameTooltip:AddLine(T("Drag to move around the minimap."),1,1,1) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    Minimap:HookScript("OnSizeChanged",position)
    position()
end
