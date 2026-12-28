local _,F=...
-- What the game client knows about a recipe by its ID alone: what it makes, where
-- that is worn and what it takes. Nothing here is synced or saved.
local H,T=F.hub,F.T
local R={}
F.recipes=R

-- Enchants make no item and the client has no call for the slot they go on, so it
-- is listed by spell ID, which is the same in every client language.
-- Vanilla IDs as named in AtlasLootClassic's crafting data.
local enchantIDs={
    BACK="25086 25081 25082 25084 25083 20015 20014 13882 13794 13746 13657 13635 13522 7861 13421 13419 7771 7454",
    CHEST="20025 20028 20026 13941 13917 13858 13700 13663 13640 13626 13607 13538 7857 7776 7748 7426 7443 7420",
    FEET="20023 20024 20020 13935 13890 13836 13687 13644 13637 7867 7863",
    HANDS="25080 25073 25074 25072 25079 25078 20013 20012 13948 13947 13868 13887 13841 13815 13698 13617 13620 13612",
    -- Shields.
    WEAPON_OFF="20016 20017 13933 13905 13817 13689 13659 13631 13485 13464 13378",
    WRIST="23802 20011 20010 23801 20009 20008 13945 13939 13931 13846 13822 13661 13648 13646 13642 13622 13536 13501 7859 7779 7782 7766 7457 7428 7418",
    -- Any one-hander or two-hander; listed under both hands like a one-handed weapon.
    ONE="23804 20034 20032 22749 22750 23803 20031 20033 23799 23800 20029 13898 13943 13915 13693 21931 13653 13655 13503 7788 7786",
    TWO="20035 20036 20030 27837 13937 13695 13529 13380 7745 7793",
}
local enchantSlots={}
for slot,ids in pairs(enchantIDs) do
    for id in ids:gmatch("%d+") do enchantSlots[tonumber(id)]=slot end
end
-- Only for enchants missing above, and only an English client names them this way.
local englishSlots={Cloak="BACK",Chest="CHEST",Boots="FEET",Gloves="HANDS",Shield="WEAPON_OFF",
    Bracer="WRIST",Weapon="ONE",["2H Weapon"]="TWO"}

-- Filter types in menu order. Armour names stay English like slot names.
R.types={"Cloth","Leather","Mail","Plate","Shields","Accessories","Weapons","Ammunition","Bags",
    "Consumables","Explosives & devices","Materials","Enchants","Other items"}
local armorTypes={"Cloth","Leather","Mail","Plate"}
local bodySlots={HEAD=true,SHOULDER=true,CHEST=true,WRIST=true,HANDS=true,WAIST=true,LEGS=true,FEET=true}

-- The client calls gloves INVTYPE_HAND, which F.kind knows only for catalog items.
local function kindOf(id)
    local _,_,_,location=C_Item.GetItemInfoInstant(id)
    return location=="INVTYPE_HAND" and "HANDS" or F.kind(id)
end

-- Item class and subclass IDs of the client.
local function itemType(id,class,subclass)
    if class==4 then
        if subclass==6 then return "Shields" end
        return armorTypes[subclass] and bodySlots[kindOf(id)] and armorTypes[subclass] or "Accessories"
    end
    if class==2 then return "Weapons" end
    if class==6 then return "Ammunition" end
    if class==1 or class==11 then return "Bags" end
    if class==0 or class==8 then return "Consumables" end
    if class==7 and (subclass==2 or subclass==3) then return "Explosives & devices" end
    if class==7 or class==5 then return "Materials" end
    return "Other items"
end

local redraw
local tip,shown,fill,dock
-- Item data arrives one item at a time; repaint once for a batch of them.
local function loaded()
    if redraw then return end
    redraw=true
    C_Timer.After(.15,function()
        redraw=nil
        if shown and shown.box then fill() end
        if H.section==4 and F.mainVisible() then H.filter() end
        if F.shop then F.shop.refresh() end
    end)
end
local asked={}
local function load(item)
    if asked[item] or not Item or not Item.CreateFromItemID then return end
    asked[item]=true
    Item:CreateFromItemID(item):ContinueOnItemLoad(loaded)
end

local function call(name,...)
    local fn=C_TradeSkillUI and C_TradeSkillUI[name]
    if not fn then return end
    local ok,result=pcall(fn,...)
    if ok and type(result)=="table" then return result end
end
local function schematic(id) return call("GetRecipeSchematic",id,false) end

-- The crafted item when the recipe makes one, otherwise the spell itself (enchants).
function R.item(id)
    local data=call("GetRecipeOutputItemData",id)
    if data and data.itemID then return data.itemID end
    local plan=schematic(id)
    return plan and plan.outputItemID or nil
end

local known={}
-- type, slot (an F.kind key, nil when the thing is not worn) or pending while the
-- client has not described the item yet.
function R.info(id)
    if not id then return {type="Other items"} end
    if known[id] then return known[id] end
    local info
    local slot=enchantSlots[id]
    local item=not slot and R.item(id)
    if item then
        local _,_,_,location,_,class,subclass=C_Item.GetItemInfoInstant(item)
        if not class then
            load(item)
            return {pending=true,item=item}
        end
        local worn=(class==2 or class==4) and location and location~="" and location~="INVTYPE_AMMO"
        info={type=itemType(item,class,subclass),slot=worn and kindOf(item) or nil,item=item}
    else
        local plan=not slot and schematic(id)
        local kind=Enum and Enum.TradeskillRecipeType and Enum.TradeskillRecipeType.Enchant or 3
        if not slot and plan and plan.recipeType==kind then
            local name=C_Spell.GetSpellName(id)
            slot=name and englishSlots[name:match("^Enchant (.-) %- ") or ""] or "OTHER"
        end
        -- Not remembered when unknown: the client may answer later.
        if not slot then return {type="Other items"} end
        info={type="Enchants",slot=slot}
    end
    known[id]=info
    return info
end

-- Rarity of what the recipe makes. Enchants make nothing and count as common, as
-- does an item the client has not described yet.
function R.quality(info)
    if not info.item then return 1 end
    local _,_,quality=C_Item.GetItemInfo(info.item)
    if not quality then load(info.item) return 1 end
    return quality
end
-- The colour code of an item quality: the theme's when changed, else the client's.
local function rarity(quality)
    local c=quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if not c then return end
    local theme=F.ThemeManager
    if theme.changed("quality"..quality) then return "|cff"..theme.text("quality"..quality) end
    return c.hex
end
-- A recipe name in its rarity colour; common ones keep the text colour of the row.
function R.paint(name,quality)
    local hex=quality~=1 and rarity(quality)
    return hex and hex..name.."|r" or name
end

-- Whether a recipe passes both filters, and whether it still might once loaded.
function R.match(info,kind,slot)
    if not kind and not slot then return true end
    if info.pending then return false,true end
    return (not kind or info.type==kind) and (not slot or info.slot and slot.kinds[info.slot]) and true or false
end

-- The choices that would list something, given the other filter.
function R.facets(infos,kind,slot)
    local types,slots={},{}
    local count={}
    for _,info in ipairs(infos) do
        if not info.pending and R.match(info,nil,slot) then count[info.type]=(count[info.type] or 0)+1 end
    end
    for _,name in ipairs(R.types) do
        if count[name] then types[#types+1]={value=name,label=name,count=count[name]} end
    end
    for _,option in ipairs(F.slotOptions) do
        local n=0
        for _,info in ipairs(infos) do
            if not info.pending and info.slot and option.kinds[info.slot] and R.match(info,kind) then n=n+1 end
        end
        if n>0 then slots[#slots+1]={value=option,label=option.label,count=n} end
    end
    return types,slots
end

-- The basic reagents as {id,count} and the recipe plan; nil when the game tells none.
function R.reagents(id)
    local plan=schematic(id)
    if not plan then return end
    local basic=Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
    local list={}
    for _,slot in ipairs(plan.reagentSlotSchematics or {}) do
        local first=slot.reagents and slot.reagents[1]
        if slot.reagentType==basic and first and first.itemID then
            list[#list+1]={id=first.itemID,count=slot.quantityRequired or 1}
        end
    end
    if #list==0 then return end
    return list,plan
end

-- A reagent's name in its rarity colour and its icon; asks for the item if unknown.
function R.reagent(entry)
    local name,_,quality=C_Item.GetItemInfo(entry.id)
    if not name then load(entry.id) end
    local hex=rarity(quality)
    name=name and (hex and hex..name.."|r" or name) or T("Loading...").." #"..entry.id
    return name,C_Item.GetItemIconByID and C_Item.GetItemIconByID(entry.id)
end

-- How much one craft makes, as "×2–3"; nil for what makes no item.
function R.makes(id,plan)
    local low,high=plan.quantityMin,plan.quantityMax
    if R.item(id) and low and low>0 then return "×"..low..(high and high>low and "–"..high or "") end
end

-- The reagents of a recipe as tooltip lines.
function R.tooltipLines(into,id)
    into:AddLine(T("Reagents"),1,.82,0)
    local list,plan
    if id then list,plan=R.reagents(id) end
    if not list then
        into:AddLine(T("The game gave no reagent data."),.6,.65,.72,true)
        return
    end
    for _,entry in ipairs(list) do
        local name,icon=R.reagent(entry)
        into:AddDoubleLine((icon and "|T"..icon..":16:16|t " or "")..name,"×"..entry.count,1,1,1,1,1,1)
    end
    local makes=R.makes(id,plan)
    if makes then into:AddDoubleLine(T("Makes"),makes,.6,.65,.72,1,1,1) end
end

function fill()
    local owner,id=shown.owner,shown.id
    -- The addon's own box: "Text size" scales it whole, the game's fonts stay as they are.
    tip:SetScale(F.ui.textFactor())
    tip:SetOwner(owner,"ANCHOR_NONE")
    tip:ClearLines()
    dock()
    R.tooltipLines(tip,id)
    tip:Show()
end

-- Screen rectangle of a shown frame, in pixels.
local function rect(frame)
    if not frame or not frame.IsShown or not frame:IsShown() or not frame.GetRect then return end
    local x,y,w,h=frame:GetRect()
    if not x then return end
    local scale=frame:GetEffectiveScale()
    return {x*scale,y*scale,(x+w)*scale,(y+h)*scale}
end
local function overlap(a,b)
    return math.max(0,math.min(a[3],b[3])-math.max(a[1],b[1]))*math.max(0,math.min(a[4],b[4])-math.max(a[2],b[2]))
end
-- A spot for a w×h box that stays on screen and covers neither the other tooltips
-- nor the hovered name. main is the item tooltip; all are pixel rectangles.
function R.spot(w,h,screenW,screenH,button,main,others)
    local gap=4
    local taken={button,main}
    local left,right=main[1],main[3]
    for _,o in ipairs(others) do
        taken[#taken+1]=o
        left,right=math.min(left,o[1]),math.max(right,o[3])
    end
    local tries={
        {right+gap,main[4]-h},{left-gap-w,main[4]-h},
        {main[1],main[2]-gap-h},{main[1],main[4]+gap},
        {button[3]+gap,button[4]-h},{button[1]-gap-w,button[4]-h},
        {button[1],button[2]-gap-h},{button[1],button[4]+gap},
    }
    local best,cost
    for _,try in ipairs(tries) do
        local x=math.max(0,math.min(try[1],screenW-w))
        local y=math.max(0,math.min(try[2],screenH-h))
        local box,covered={x,y,x+w,y+h},0
        for _,o in ipairs(taken) do covered=covered+overlap(box,o) end
        if covered==0 then return x,y end
        if not cost or covered<cost then best,cost={x,y},covered end
    end
    return best[1],best[2]
end

-- The side of the cell its tooltips go to: the one with more of the screen.
local function beside(frame,owner)
    local left,width=owner.GetLeft and owner:GetLeft(),owner.GetWidth and owner:GetWidth()
    local screen=UIParent:GetWidth()*UIParent:GetEffectiveScale()
    frame:ClearAllPoints()
    if not left or (left*2+width)*owner:GetEffectiveScale()<screen then frame:SetPoint("TOPLEFT",owner,"TOPRIGHT",8,0)
    else frame:SetPoint("TOPRIGHT",owner,"TOPLEFT",-8,0) end
end

-- Puts the reagent box by the cell, or next to the item tooltip while that is open.
-- The latter is provisional: a frame without a point has no rectangle to measure.
function dock()
    shown.spot=nil
    if not shown.over then beside(tip,shown.owner) return end
    tip:ClearAllPoints()
    tip:SetPoint("TOPLEFT",GameTooltip,"TOPRIGHT",4,0)
end

-- Whether the mouse is on the written name: as wide as the text, not its field.
local function onName(owner)
    local label=owner.label
    -- The wrapped width is the widest line of a name broken in two.
    local text=label.GetWrappedWidth and label:GetWrappedWidth() or 0
    if text<=0 then text=label:GetStringWidth() end
    return label:IsMouseOver(0,0,0,math.min(0,text-label:GetWidth())) and true or false
end

-- The item tooltip goes beside the recipe, not under the cursor: a fixed place is
-- what lets the reagent box stay clear of it.
local function itemTip(owner,id,name)
    GameTooltip:SetOwner(owner,"ANCHOR_NONE")
    beside(GameTooltip,owner)
    local item=id and R.item(id)
    if item then GameTooltip:SetItemByID(item)
    elseif id then GameTooltip:SetSpellByID(id)
    else GameTooltip:SetText(name) end
    GameTooltip:Show()
end

-- Runs every frame: the mouse moves on and off the name without leaving the cell,
-- the item tooltip grows as data loads and comparison tooltips appear on Shift, and
-- all of these move what is free on the screen.
local function follow()
    local owner=shown and shown.owner
    -- IsVisible: closing the window fires no OnLeave on a hovered button.
    if not owner or not owner:IsVisible() or owner.recipe~=shown.id
        or shown.over and (not GameTooltip:IsShown() or GameTooltip.GetOwner and GameTooltip:GetOwner()~=owner) then
        R.leave()
        return
    end
    local over=onName(owner)
    if over~=shown.over then
        shown.over=over
        if over then itemTip(owner,shown.id,shown.name) else GameTooltip:Hide() end
        if shown.box then dock() end
    end
    if not over or not shown.box then return end
    local button,main=rect(owner),rect(GameTooltip)
    if not button or not main then return end
    local others={}
    for _,name in ipairs({"ShoppingTooltip1","ShoppingTooltip2"}) do
        local r=rect(_G[name])
        if r then others[#others+1]=r end
    end
    local own=tip:GetEffectiveScale()
    local w,h=(tip:GetWidth() or 0)*own,(tip:GetHeight() or 0)*own
    local scale=UIParent:GetEffectiveScale()
    local x,y=R.spot(w,h,UIParent:GetWidth()*scale,UIParent:GetHeight()*scale,button,main,others)
    local spot=math.floor(x+.5)..":"..math.floor(y+.5)
    if spot==shown.spot then return end
    shown.spot=spot
    tip:ClearAllPoints()
    tip:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x/own,y/own)
end

local function reagentTip()
    if tip then return tip end
    local made=CreateFrame("GameTooltip","RaidManagerForeverReagentTooltip",UIParent,"GameTooltipTemplate")
    if not made.AddDoubleLine then return end
    tip=made
    tip:SetClampedToScreen(true)
    return tip
end

-- The item tooltip belongs to the name in the cell. The reagent box belongs to the
-- whole cell, where "reagents" asks for it and only without the Shopping module,
-- whose cart button has them.
local watcher
function R.hover(owner,id,name,reagents)
    local over=onName(owner)
    if over then itemTip(owner,id,name) else GameTooltip:Hide() end
    if not watcher then
        watcher=CreateFrame("Frame","RaidManagerForeverRecipeHover",UIParent)
        watcher:SetScript("OnUpdate",follow)
    end
    local box=reagents and not F.shop and reagentTip()~=nil
    shown={owner=owner,id=id,name=name,over=over,box=box}
    watcher:Show()
    if box then fill() follow()
    elseif tip then tip:Hide() end
end
function R.leave()
    shown=nil
    if watcher then watcher:Hide() end
    if tip then tip:Hide() end
    GameTooltip:Hide()
end
