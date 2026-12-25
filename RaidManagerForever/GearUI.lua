local _, F = ...
local T = F.T
local R = {}
F.gear = R

-- Search ignores case. The client's lower() knows only ASCII, so the two-byte
-- letters that names use (Latin-1 and Cyrillic) are mapped by hand.
local function fold(char)
    local a,b=char:byte(1,2)
    local code=(a-192)*64+b-128
    if code>=0xC0 and code<=0xDE and code~=0xD7 then code=code+32
    elseif code>=0x400 and code<=0x40F then code=code+80
    elseif code>=0x410 and code<=0x42F then code=code+32
    elseif code==0x490 then code=0x491
    else return char end
    return string.char(192+math.floor(code/64),128+code%64)
end
function R.lower(text)
    return (text:gsub("[A-Z]",string.lower):gsub("[\194-\223][\128-\191]",fold))
end

local folded={}
-- Addon users whose full name contains the query, in name order.
function R.search(query)
    local G=F.guild
    local q=R.lower((query or ""):match("^%s*(.-)%s*$"))
    local found={}
    for name in pairs(G.members) do
        folded[name]=folded[name] or R.lower(name)
        if G.usesAddon(name) and folded[name]:find(q,1,true) then found[#found+1]=name end
    end
    table.sort(found,function(a,b) return folded[a]<folded[b] end)
    return found
end

local function worn(equip)
    if not equip then return end
    for i=1,19 do
        if (equip[i] or 0)~=0 then return equip end
    end
end

-- Gear comes only from the player's own addon, through the wishlist snapshot.
function R.record(name)
    local db=F.guild.db
    if name==F.name and worn(F.me.equip) then return {equip=F.me.equip,source="own"} end
    if not db then return end
    local own=db.WISHLIST[name]
    if own and worn(own.equip) then return {equip=own.equip,source="self",at=own.updatedAt} end
end

function R.age(at)
    local seconds=math.max(0,GetServerTime()-at)
    if seconds<60 then return T("just now") end
    if seconds<3600 then return T("%d min ago"):format(math.floor(seconds/60)) end
    if seconds<86400 then return T("%d h ago"):format(math.floor(seconds/3600)) end
    return T("%d d ago"):format(math.floor(seconds/86400))
end

-- The game can only draw a player it currently sees.
local around={"target","mouseover"}
for i=1,4 do around[#around+1]="party"..i end
for i=1,40 do around[#around+1]="raid"..i end
for i=1,40 do around[#around+1]="nameplate"..i end
local function unitOf(name)
    if name==F.name then return "player" end
    for _,unit in ipairs(around) do
        if F.unitName(unit)==name and (not UnitIsVisible or UnitIsVisible(unit)) then return unit end
    end
end

-- Otherwise a bare body of the same race and sex: the base display of each.
local bodies={Human={49,50},Orc={51,52},Dwarf={53,54},NightElf={55,56},
    Scourge={57,58},Tauren={59,60},Gnome={1563,1564},Troll={1478,1479}}
local function bodyOf(name)
    if not (GetGuildRosterInfo and GetPlayerInfoByGUID) then return end
    for i=1,GetNumGuildMembers() do
        local row={GetGuildRosterInfo(i)}
        if F.guild.name(row[1])==name then
            local guid=row[17]
            if not (F.readable(guid) and guid) then return end
            local _,_,_,race,sex=GetPlayerInfoByGUID(guid)
            if not (F.readable(race) and F.readable(sex) and race) then return end
            -- The client numbers sex 2 for male and 3 for female.
            return bodies[race] and bodies[race][sex and sex-1]
        end
    end
end

function R.build(page)
    local ui=F.ui
    local M,color,place,panel,text,button=ui.M,ui.color,ui.place,ui.panel,ui.text,ui.button
    local muted="94a3b8"
    local query,selected="",nil

    local field=panel(page,0,0,240,M.inputH)
    ui.style(field,"input")
    F.hub.symbol(field,9,8,4,16,muted)
    local search=ui.pin(place(CreateFrame("EditBox",nil,field),28,0,178,M.inputH))
    search:SetAutoFocus(false)
    search:SetMaxLetters(60)
    ui.font(search,M.fontMd)
    local placeholder=ui.pin(text(field,28,0,178,M.inputH,"Search by name","GameFontHighlightSmall"))
    local function clear()
        search:SetText("")
        search:ClearFocus()
    end
    local reset=button(field,210,0,28,M.inputH,"X",clear,true)
    ui.style(reset,"chromeless")
    search:SetScript("OnEscapePressed",clear)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)

    local members=ui.list(page,0,32,240,456,12,function(row,w,h)
        row.name=text(row,8,0,w-86,h)
        row.age=text(row,w-78,0,72,h,"","GameFontHighlightSmall","RIGHT")
        row:SetScript("OnClick",function(self) selected=self.entry page.render() end)
    end,function(row,name)
        local member=F.guild.members[name]
        local c=member and RAID_CLASS_COLORS[member.class]
        row.name:SetText(name)
        row.name:SetTextColor(c and c.r or 1,c and c.g or 1,c and c.b or 1)
        local record=R.record(name)
        row.age:SetText(color(record and record.at and R.age(record.at) or record and "" or "—",muted))
        ui.active(row,name==selected)
    end)

    local empty=text(page,250,180,734,60,"","GameFontHighlight","CENTER")
    empty:SetWordWrap(true)

    -- The bare body and the live model are told apart by a note over the model.
    local drawn,note
    local function draw(model,name)
        if not note then
            note=panel(model:GetParent(),0,0,116,66)
            note:ClearAllPoints()
            note:SetPoint("BOTTOM",model,"BOTTOM",0,8)
            note:SetFrameLevel(model:GetFrameLevel()+2)
            ui.background(note,0,0,0,.6)
            local line=text(note,4,3,108,60,"","GameFontHighlightSmall","CENTER")
            line:SetWordWrap(true)
            F.caption(line,"The model appears when the player is near you or in your group.")
        end
        local unit=unitOf(name)
        local body=not unit and bodyOf(name)
        model:SetShown(unit~=nil or body~=nil)
        local key=(unit or body) and (unit or body).."\n"..name
        if key and key~=drawn then
            if unit then model:SetUnit(unit) else model:SetDisplayInfo(body) end
        end
        drawn=key
        note:SetShown(not unit)
    end
    local doll=panel(page,250,0,734,488)
    ui.paperDoll(doll,{name=function() return selected end,draw=draw,center=.17,compact=200})
    doll:SetScript("OnShow",function() drawn=nil end)
    doll.resize(734,488)
    page.resize=function(w,h) doll.resize(734*w/984,h) end

    local shownQuery
    page.render=function()
        local G=F.guild
        if search:GetText()~=query then search:SetText(query) end
        placeholder:SetShown(query=="")
        reset:SetShown(query~="")
        local found=R.search(query)
        local listed
        for _,name in ipairs(found) do if name==selected then listed=true break end end
        if not listed then
            selected=nil
            for _,name in ipairs(found) do if name==F.name and query=="" then selected=name end end
            selected=selected or found[1]
        end
        local changed=shownQuery~=query
        shownQuery=query
        members:update(found,changed)

        local known=selected and (selected==F.name or F.db[selected]) and true or false
        doll:SetShown(known)
        if known then
            doll.render()
            empty:SetText("")
        elseif selected then
            empty:SetText(T("No gear data from this player yet."))
        else
            empty:SetText(T(next(G.members) and "Nobody with the addon found." or "You are not in a guild."))
        end
    end
    search:SetScript("OnTextChanged",function(self)
        if self:GetText()==query then return end
        query=self:GetText()
        page.render()
    end)
    page:SetScript("OnHide",function() search:ClearFocus() end)
end
