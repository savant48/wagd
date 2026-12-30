local _, F = ...
-- GearScore of worn gear, with the numbers the GearScoreLite family shows: an item counts
-- by its item level, quality and slot, the character is the sum of the items.
local S = {}
F.score = S

local SCALE = 1.8618
local MELEE, BOW = 0.3164, 5.3224 -- a hunter's melee weapons and ranged weapon
local STEP = 200 -- points of one colour at level 60
local SETTLE = 0.3 -- a change of set is one count

local weights = {
    HEAD=1, CHEST=1, ROBE=1, LEGS=1, SHOULDER=.75, HAND=.75, WAIST=.75, FEET=.75,
    NECK=.5625, CLOAK=.5625, WRIST=.5625, FINGER=.5625, TRINKET=.5625,
    WEAPON=1, WEAPONMAINHAND=1, WEAPONOFFHAND=1, SHIELD=1, HOLDABLE=1, ["2HWEAPON"]=2,
    RANGED=.3164, RANGEDRIGHT=.3164, THROWN=.3164, RELIC=.3164,
}
-- By quality: the item level that is worth nothing, and the levels in one point.
local curves = { [2]={8,2}, [3]={.75,1.8}, [4]={26,1.2} }
-- Epics under 100, which is all of level 60: the plain curve puts them below blue items.
local early = {.25,1.6275}
-- Items above level 60: from this item level on, another curve.
local late = { [2]={138,73,1}, [3]={148,81.375,.8125}, [4]={168,91.45,.65} }

function S.item(quality,level,loc)
    local weight = weights[(loc or ""):gsub("^INVTYPE_","")]
    if not weight then return 0 end
    local factor = 1
    if quality==5 or quality==6 then quality,factor = 4,1.3
    elseif quality==7 then quality = 3
    elseif quality<=1 then quality,factor = 2,.005 end
    local curve = curves[quality]
    if not curve then return 0 end
    local high = late[quality]
    local base,per = curve[1],curve[2]
    if quality==4 and level<100 then base,per = early[1],early[2]
    elseif level>=high[1] then base,per = high[2],high[3] end
    return math.max(0,math.floor((level-base)/per*weight*SCALE*factor))
end

-- Quality, item level and slot of an ID or a link; nil until the client has the item.
local function info(what)
    local _,_,quality,level,_,_,_,_,loc = C_Item.GetItemInfo(what)
    if not (F.readable(quality) and F.readable(level) and F.readable(loc)) then return end
    if not (quality and level and loc) then return end
    if C_Item.GetDetailedItemLevelInfo then
        local ok,exact = pcall(C_Item.GetDetailedItemLevelInfo,what)
        if ok and F.readable(exact) and type(exact)=="number" and exact>0 then level = exact end
    end
    return quality,level,loc
end

local awaited = {}
-- The sum over the slots; nil while an item is not loaded.
local function count(equip,class,links)
    local points,two = {},false
    local waiting
    for slot=1,18 do
        local id = equip[slot]
        if slot~=4 and id and id~=0 then
            local quality,level,loc = info(links and links[slot] or id)
            if quality then
                points[slot] = S.item(quality,level,loc)
                if slot>=16 and slot<=17 and loc=="INVTYPE_2HWEAPON" then two = true end
            else
                awaited[id],waiting = true,true
            end
        end
    end
    if waiting then return end
    local half = two and points[16] and points[17] and .5 or 1
    local total = 0
    for slot,value in pairs(points) do
        if slot==16 or slot==17 then
            value = value*half*(class=="HUNTER" and MELEE or 1)
        elseif slot==18 and class=="HUNTER" then value = value*BOW end
        total = total+value
    end
    return math.floor(total)
end

-- The own number is counted by events only; drawing a page reads it.
local own,ownKey,planned,hidden
local function recount()
    planned = false
    if not F.me then return end
    local equip = F.equipment("player")
    -- The client may hide the gear in a fight: the last number stays until its end.
    if not equip then hidden = true return end
    local links,key = {},{}
    for slot=1,18 do
        local link = GetInventoryItemLink and GetInventoryItemLink("player",slot)
        links[slot] = F.readable(link) and link or nil
        key[slot] = links[slot] or equip[slot]
    end
    hidden = false
    key = table.concat(key,"|")
    if key==ownKey and own then return end
    ownKey,own = key,count(equip,F.me.class,links)
    F.refresh()
end
local function plan()
    if planned then return end
    planned = true
    C_Timer.After(SETTLE,recount)
end

-- A record keeps its gear table until newer gear arrives, so the table is the key.
local others = setmetatable({},{__mode="k"})
-- The number, or nil: then "true" says the items are still loading, and false that
-- nobody knows what the player wears.
function S.of(record,class)
    if record==F.me then return own,own==nil end
    local equip = record.equip
    local worn = false
    for slot=1,19 do worn = worn or (equip and equip[slot] or 0)~=0 end
    if not worn then return nil,false end
    if not others[equip] then others[equip] = count(equip,class) end
    return others[equip],others[equip]==nil
end

local tiers = {"quality0","textPrimary","bankUncommon","bankRare","bankEpic","quality5"}
function S.color(score)
    return tiers[math.max(1,math.min(#tiers,math.ceil(score/STEP)))]
end

local arriving = false -- the items of one player come together
local events = {
    PLAYER_LOGIN = plan,
    PLAYER_ENTERING_WORLD = plan,
    PLAYER_EQUIPMENT_CHANGED = plan,
    PLAYER_REGEN_ENABLED = function() if hidden then plan() end end,
    GET_ITEM_INFO_RECEIVED = function(id,success)
        if not F.readable(id) or not awaited[id] then return end
        awaited[id] = nil
        -- An item the server does not know would be asked for again without end.
        if success==false or arriving then return end
        arriving = true
        C_Timer.After(SETTLE,function()
            arriving = false
            if own==nil then recount() end
            F.refresh()
        end)
    end,
}
local frame = CreateFrame("Frame")
for event in pairs(events) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,...) events[event](...) end)
