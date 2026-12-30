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
-- Opened from chat or Demand and not in the list by themselves: they stay until /reload.
local guests={}
-- Addon users and guests whose full name contains the query, in name order.
function R.search(query)
    local G=F.guild
    local q=R.lower((query or ""):match("^%s*(.-)%s*$"))
    local found={}
    for name in pairs(G.members) do
        folded[name]=folded[name] or R.lower(name)
        if G.usesAddon(name) and G.personShown(name) and folded[name]:find(q,1,true) then found[#found+1]=name end
    end
    for name in pairs(guests) do
        folded[name]=folded[name] or R.lower(name)
        if F.db[name] and not (G.usesAddon(name) and G.personShown(name)) and folded[name]:find(q,1,true) then found[#found+1]=name end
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

-- Gear comes only from the player's own addon: the wishlist snapshot of the guild
-- exchange, or a newer one shared in chat.
function R.record(name)
    local db=F.guild.db
    if name==F.name and worn(F.me.equip) then return {equip=F.me.equip,source="own"} end
    local shared=F.db[name]
    local own=db and db.WISHLIST[name]
    if name~=F.name and shared and worn(shared.equip) and shared.updatedAt>(own and own.updatedAt or 0) then
        return {equip=shared.equip,source="chat",at=shared.updatedAt}
    end
    if own and worn(own.equip) then return {equip=own.equip,source="self",at=own.updatedAt} end
end

function R.age(at)
    local seconds=math.max(0,GetServerTime()-at)
    if seconds<60 then return T("just now") end
    if seconds<3600 then return T("%d min ago"):format(math.floor(seconds/60)) end
    if seconds<86400 then return T("%d h ago"):format(math.floor(seconds/3600)) end
    return T("%d d ago"):format(math.floor(seconds/86400))
end

-- Race and sex as the guild roster's GUID gives them, or the group; the client numbers sex 2
-- for male and 3 for female.
local function identity(name)
    for i=1,GetGuildRosterInfo and GetPlayerInfoByGUID and GetNumGuildMembers() or 0 do
        local row={GetGuildRosterInfo(i)}
        if F.guild.name(row[1])==name then
            local guid=row[17]
            if not (F.readable(guid) and guid) then return end
            local _,_,_,race,sex=GetPlayerInfoByGUID(guid)
            if not (F.readable(race) and F.readable(sex) and race) then return end
            return race,sex
        end
    end
    -- Not in the guild: the group knows its own members, near or not.
    for i=1,40 do
        for _,unit in ipairs({"raid"..i,i<5 and "party"..i or nil}) do
            if F.unitName(unit)==name and UnitRace and UnitSex then
                local _,race=UnitRace(unit)
                local sex=UnitSex(unit)
                if F.readable(race) and F.readable(sex) and race then return race,sex end
                return
            end
        end
    end
end

-- The last resort: the untextured base display of the race and sex.
local bodies={Human={49,50},Orc={51,52},Dwarf={53,54},NightElf={55,56},
    Scourge={57,58},Tauren={59,60},Gnome={1563,1564},Troll={1478,1479}}
local races={"Human","Orc","Dwarf","NightElf","Scourge","Tauren","Gnome","Troll"}
local raceIDs={}
for id,race in ipairs(races) do raceIDs[race]=id end

-- The client textures a body only from a player it can see, but can redraw that
-- one as another race. The sex stays, so the stand-in must have the same one.
local function fits(unit,sex)
    if not (UnitSex and UnitIsPlayer) then return false end
    local player,own=UnitIsPlayer(unit),UnitSex(unit)
    if not (F.readable(player) and player and F.readable(own) and own==sex) then return false end
    if unit=="player" or not UnitIsVisible then return true end
    local seen=UnitIsVisible(unit)
    return F.readable(seen) and seen and true or false
end
local stand={"player","target","mouseover","focus"}
for _,group in ipairs({{"party",4},{"raid",40},{"nameplate",40}}) do
    for i=1,group[2] do stand[#stand+1]=group[1]..i end
end
local function standIn(sex)
    for _,unit in ipairs(stand) do
        if fits(unit,sex) then return unit end
    end
end

-- Shirt, tabard, cloak, armour and the two hands; the rest is not visible.
local visible={1,3,4,5,6,7,8,9,10,15,19,16,17}
local hands={[16]="MAINHANDSLOT",[17]="SECONDARYHANDSLOT"}
-- Enum.ItemTryOnReason.DataPending: the item's data was not loaded yet.
local PENDING=3

-- A scene per race and sex, made when first needed and kept: its actor keeps the
-- body it was loaded with, so the unit it was copied from may walk away. A body
-- holds worn items only, with a face that is not the player's.
local function dresser()
    local looks,captured={},{}
    local holder,host,current,drawn,broken
    local token=0
    local function dress(look)
        if not (look.items and look.scene:IsVisible()) then return end
        pcall(look.actor.Undress,look.actor)
        for _,item in ipairs(look.items) do
            local ok,result=pcall(look.actor.TryOn,look.actor,"item:"..item.id,item.hand)
            if ok and result==PENDING and C_Item and C_Item.RequestLoadItemDataByID then
                C_Item.RequestLoadItemDataByID(item.id)
            end
        end
    end
    -- Bodies are loaded before there is a window, so a scene starts in a hidden
    -- frame of its own and moves to the doll when it is first shown.
    local function create(race,sex)
        if not holder then
            holder=CreateFrame("Frame",nil,UIParent)
            holder:SetSize(168,300)
            holder:SetPoint("CENTER")
            holder:Hide()
        end
        local ok,frame=pcall(CreateFrame,"ModelScene",nil,holder,"ModelSceneMixinTemplate")
        if not (ok and frame and frame.TransitionToModelSceneID) then return end
        frame:Hide()
        frame:SetAllPoints(holder)
        frame:EnableMouse(false)
        frame:EnableMouseWheel(false)
        -- 596 is the dressing room's scene: immediately, discarding the camera.
        if not pcall(frame.TransitionToModelSceneID,frame,596,1,1,true) then return end
        -- The scene has an actor per race and sex, each with its own scale. Left to
        -- itself it gives the viewer's, which cuts a tall race down to its legs.
        local found,actor=pcall(frame.GetPlayerActor,frame,nil,false,race,sex)
        if not (found and actor and actor.SetModelByUnit) then return end
        return {scene=frame,actor=actor,race=race,sex=sex}
    end
    -- A client that can't give a scene is asked once, not on every draw.
    local function get(race,sex)
        local key=race..sex
        if not (looks[key] or broken) then
            looks[key]=create(race,sex)
            broken=not looks[key]
        end
        return looks[key]
    end
    -- The stand-in loads in its own clothes: dress when it arrives.
    local function load(look,unit)
        local actor=look.actor
        local ok,result=pcall(actor.SetModelByUnit,actor,unit,nil,nil,nil,true,nil,raceIDs[look.race])
        look.ready=ok and result~=false
        look.arrived=false
        if look.ready and actor.SetOnModelLoadedCallback then
            actor:SetOnModelLoadedCallback(function()
                if look.arrived then return end
                look.arrived=true
                dress(look)
            end)
        end
        return look.ready
    end
    local function lost(look)
        return look.actor.IsLoaded and not look.actor:IsLoaded()
    end
    local D={}
    function D.attach(model) host=model end
    function D.reset() drawn=nil end
    function D.hide()
        drawn=nil
        token=token+1
        if current then current.scene:Hide() current=nil end
    end
    -- The first player of a sex to be near gives the bodies of all eight races, so
    -- nobody has to stay near for the next player looked at.
    function D.capture()
        if broken or captured[2] and captured[3] then return end
        for sex=2,3 do
            local unit=not captured[sex] and standIn(sex)
            if unit then
                local all=true
                for _,race in ipairs(races) do
                    local look=get(race,sex)
                    if not (look and (look.ready or load(look,unit))) then all=false end
                end
                captured[sex]=all
            end
        end
    end
    function D.show(name)
        local race,sex=identity(name)
        local record=R.record(name)
        local equip=record and record.equip or F.db[name] and worn(F.db[name].equip)
        if not (host and race and raceIDs[race] and sex and equip) then return false end
        local list,key={},{name,race,sex}
        for _,slot in ipairs(visible) do
            local id=equip[slot] or 0
            if id~=0 then list[#list+1]={id=id,hand=hands[slot]} end
            key[#key+1]=id
        end
        key=table.concat(key,":")
        if key==drawn then return true end
        local look=get(race,sex)
        if not look then return false end
        -- A body made long ago may be gone; anyone of that sex gives it again.
        if not look.ready or lost(look) then
            local unit=standIn(sex)
            if unit then load(look,unit) end
            if not look.ready then return false end
        end
        D.hide()
        current,drawn=look,key
        look.items=list
        look.scene:SetParent(host:GetParent())
        look.scene:ClearAllPoints()
        look.scene:SetAllPoints(host)
        look.scene:SetFrameLevel(host:GetFrameLevel())
        look.scene:Show()
        local mine=token
        dress(look)
        -- Again shortly after, for a model or an item that was late.
        for _,delay in ipairs({0.2,1,3}) do C_Timer.After(delay,function()
            if mine~=token then return end
            dress(look)
            -- The body never arrived: forget it and draw what there is.
            if delay==3 and lost(look) then
                look.ready,drawn,captured[look.sex]=false,nil,nil
                D.redraw()
            end
        end) end
        return true
    end
    return D
end

local dressed=dresser()
-- Bodies are taken whenever a player of a sex is first met, window open or not,
-- so they are there by the time the tab is opened. Not in a fight: each sex is
-- eight models to load.
local redraw
local function watch()
    if not InCombatLockdown() then dressed.capture() end
    if redraw then redraw() end
end
local watcher=CreateFrame("Frame")
R.watcher=watcher
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED",
    "UPDATE_MOUSEOVER_UNIT","PLAYER_FOCUS_CHANGED","GROUP_ROSTER_UPDATE","NAME_PLATE_UNIT_ADDED"}) do
    watcher:RegisterEvent(event)
end
watcher:SetScript("OnEvent",function(_,event)
    -- One's own body is not there the moment the world is.
    if event=="PLAYER_ENTERING_WORLD" then C_Timer.After(5,watch) else watch() end
end)

function R.build(page)
    local ui=F.ui
    local M,color,place,panel,text,button=ui.M,ui.color,ui.place,ui.panel,ui.text,ui.button
    local muted="94a3b8"
    local query,selected,reveal="",nil,nil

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
        -- A narrow column shortens the name, not the age beside it.
        row.name=text(row,8,0,w-82,h)
        row.name.raidStretch=w
        row.age=text(row,w-74,0,68,h,"","GameFontHighlightSmall","RIGHT")
        row.age.raidShift=w
        row:SetScript("OnEnter",function(self) ui.fullTip(self,self.name) end)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end)
        row:SetScript("OnClick",function(self)
            selected=self.entry
            page.render()
            F.nav.refresh()
        end)
    end,function(row,name)
        local member=F.guild.members[name]
        row.name:SetText(name)
        ui.tint(row.name,F.hub.classHex(name,member and member.class or F.db[name] and F.db[name].class))
        local record=R.record(name)
        row.age:SetText(color(record and record.at and R.age(record.at) or record and "" or "—",muted))
        ui.active(row,name==selected)
    end)

    local empty=text(page,250,180,734,60,"","GameFontHighlight","CENTER")
    empty:SetWordWrap(true)

    -- A live model needs no note; the dressed stand-in and the bare body say
    -- what is not real about them.
    local drawn,note,line,waiting
    local doll
    local function draw(model,name)
        if not note then
            note=panel(model:GetParent(),0,0,116,66)
            note:ClearAllPoints()
            note:SetPoint("BOTTOM",model,"BOTTOM",0,8)
            note:SetFrameLevel(model:GetFrameLevel()+2)
            local shade=F.ThemeManager.shape(note,"BACKGROUND")
            local function paint()
                local r,g,b=F.ui.rgb("noteShade")
                shade:SetColorTexture(r,g,b,.6)
            end
            paint()
            F.ThemeManager.onRestyle(paint)
            line=text(note,4,3,108,60,"","GameFontHighlightSmall","CENTER")
            line:SetWordWrap(true)
        end
        local unit=F.hub.unitOf(name)
        dressed.attach(model)
        waiting=false
        if not unit and dressed.show(name) then
            model:Hide()
            drawn=nil
            F.caption(line,"The face and hair are not this player's.")
            note:Show()
            dressed.capture()
            return
        end
        dressed.hide()
        dressed.capture()
        local race,sex
        if not unit then race,sex=identity(name) end
        local body=race and bodies[race] and bodies[race][sex and sex-1]
        model:SetShown(unit~=nil or body~=nil)
        local key=(unit or body) and (unit or body).."\n"..name
        if key and key~=drawn then
            if unit then model:SetUnit(unit) else model:SetDisplayInfo(body) end
        end
        drawn=key
        if not unit then
            waiting=true
            local _,needed=identity(name)
            if needed and standIn(needed) then needed=nil end
            F.caption(line,needed==2 and "Grey until you target a male player once."
                or needed==3 and "Grey until you target a female player once."
                or "The model appears when a player of the same sex is near you.")
        end
        note:SetShown(not unit)
    end
    doll=panel(page,250,0,734,488)
    function dressed.redraw() if doll:IsVisible() then doll.render() end end
    ui.paperDoll(doll,{name=function() return selected end,draw=draw,center=.17,compact=200})
    doll:SetScript("OnShow",function() drawn=nil dressed.reset() end)
    doll.resize(734,488)
    -- A player of a missing sex may turn up at any moment: redraw without a new click.
    redraw=function() if waiting and doll:IsVisible() then doll.render() end end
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
        -- A player opened from elsewhere may stand on another page of the list.
        local at
        for i,name in ipairs(found) do if reveal and name==selected then at=i end end
        reveal=nil
        members:update(found,changed,at)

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
    -- The player on screen, for Export Wish List and the history of the window.
    function R.selected() return selected end
    function R.gone(name)
        return name and name~=F.name and not F.db[name] and not F.guild.usesAddon(name) or false
    end
    function R.open(name)
        guests[name]=true
        query,selected,reveal="",name,true
    end
    page.save=function() return {query=query,selected=selected,members=members:scrolled()} end
    page.load=function(p) query,selected=p.query,p.selected end
    page.scrolled=function(p) members:scrolled(p.members) end
    search:SetScript("OnTextChanged",function(self)
        if self:GetText()==query then return end
        query=self:GetText()
        page.render()
    end)
    page:SetScript("OnHide",function() search:ClearFocus() end)
end
