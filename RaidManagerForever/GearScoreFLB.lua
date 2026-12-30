local _, F = ...
-- GearScore by Forever Leveling BiS, through its public API only (F.flb). The own number is
-- the one its window shows. The API scores nobody else, but gives the weights of every class
-- and spec: other players are counted here from those and the stats the game tells of an item.
local S = F.score
local B = {}
S.flb = B

function B.available()
    local api = F.flb and F.flb.available() and F.flb.api()
    return type(api)=="table" and (tonumber(api.version) or 0)>=6
        and type(api.GetTotals)=="function" and type(api.GetWeights)=="function"
end

local function number(v) return F.readable(v) and type(v)=="number" and v or nil end

-- The own Total, and which share of the best list's it is.
function B.own()
    local totals = F.flb.call("GetTotals")
    if type(totals)~="table" then return end
    local worn,best = number(totals.worn),number(totals.best)
    return worn,worn and best and best>0 and worn/best or nil
end

-- Nobody sends their spec: it is taken from the class, the raid role and the weapons.
local specs = {
    WARRIOR={TANK="protection",MDD="fury"}, PALADIN={TANK="protection",HEAL="holy",MDD="retribution"},
    HUNTER={RDD="marksmanship",MDD="survivalmelee"}, ROGUE={MDD="combat"},
    PRIEST={HEAL="holy",RDD="shadow"}, SHAMAN={HEAL="restoration",RDD="elemental",MDD="enhancement"},
    MAGE={RDD="frost"}, WARLOCK={RDD="affliction"},
    DRUID={TANK="bear",HEAL="restoration",RDD="balance",MDD="feral"},
}
local function loc(id)
    if (id or 0)==0 then return end
    local _,_,where = S.info(id)
    return where and where:gsub("^INVTYPE_","")
end
function B.spec(equip,class,role)
    local list = specs[class]
    if not list then return end
    local spec = list[(F.spec.of(class,role))] or list.MDD or list.RDD
    if spec=="fury" and loc(equip[16])=="2HWEAPON" and (equip[17] or 0)==0 then spec = "arms" end
    return spec
end
local function setup(equip,class)
    local off = loc(equip[17])
    if not off then return loc(equip[16])=="2HWEAPON" and "twohand" or nil end
    if off=="SHIELD" or off=="HOLDABLE" then
        return (class=="WARRIOR" or class=="PALADIN" or class=="SHAMAN") and "shield" or "held"
    end
    return "dualwield"
end

-- The game's names of the stats, and the API's.
local plain = {
    STRENGTH="str",AGILITY="agi",STAMINA="sta",INTELLECT="int",SPIRIT="spi",
    ATTACK_POWER="atkpwr",RANGED_ATTACK_POWER="rgdatkpwr",FERAL_ATTACK_POWER="feratkpwr",
    SPELL_POWER="splpwr",SPELL_DAMAGE_DONE="spldmg",SPELL_HEALING_DONE="splheal",SPELL_PENETRATION="splpen",
    ARCANE_DAMAGE_DONE="arcsplpwr",FIRE_DAMAGE_DONE="firsplpwr",FROST_DAMAGE_DONE="frosplpwr",
    HOLY_DAMAGE_DONE="holsplpwr",NATURE_DAMAGE_DONE="natsplpwr",SHADOW_DAMAGE_DONE="shasplpwr",
    DEFENSE_SKILL_RATING="defrtng",BLOCK_VALUE="block",MANA_REGENERATION="manargn",POWER_REGEN0="manargn",
    HEALTH_REGEN="healthrgn",
}
-- The game gives these as rating: how much of it is 1% at level 60.
local rating = {
    HIT_RATING={"hitPct",10},EXPERTISE_RATING={"expPct",10},HASTE_RATING={"hastePct",10},CRIT_RATING={"critPct",14},
    DODGE_RATING={"dodgePct",12},PARRY_RATING={"parryPct",15},BLOCK_RATING={"blockPct",5},
}
-- A weapon's speed and a shield's own block are only in the tooltip.
local function tooltip(link,find)
    if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return end
    local ok,data = pcall(C_TooltipInfo.GetHyperlink,link)
    for _,line in ipairs(ok and type(data)=="table" and data.lines or {}) do
        local left,right = line.leftText,line.rightText
        local value = find(F.readable(left) and left or "",F.readable(right) and right or "")
        if value then return value end
    end
end
local function speed(left,right)
    local whole,part = right:match("(%d+)[.,](%d+)%s*$")
    return whole and left:find("%d") and tonumber(whole.."."..part) or nil
end
local function block(left)
    local pattern = (SHIELD_BLOCK_TEMPLATE or "%s Block"):gsub("%%[sd]","\1"):gsub("%p","%%%0"):gsub("\1","(%%d+)")
    return tonumber((left:match("^"..pattern.."$")))
end

local items = {}
local function item(id)
    if items[id] then return items[id] end
    local link = select(2,C_Item.GetItemInfo(id))
    local read = C_Item.GetItemStats or GetItemStats
    if not (read and F.readable(link) and link) then return end
    local ok,raw = pcall(read,link)
    if not ok then return end
    local stats,dps = {},nil
    for key,value in pairs(type(raw)=="table" and raw or {}) do
        value = number(value) or 0
        local name = key:match("^ITEM_MOD_(.+)_SHORT$")
        local percent = rating[name]
        if key=="RESISTANCE0_NAME" then stats.armor = value
        elseif name=="DAMAGE_PER_SECOND" then dps = value
        elseif percent then stats[percent[1]] = value/percent[2]
        elseif plain[name] then stats[plain[name]] = (stats[plain[name]] or 0)+value end
    end
    local where = loc(id)
    if where=="SHIELD" then stats.block = (stats.block or 0)+(tooltip(link,block) or 0) end
    items[id] = {stats=stats,dps=dps,loc=where,speed=dps and tooltip(link,speed),
        kind=dps and C_Item.GetItemInfoInstant and select(7,C_Item.GetItemInfoInstant(id)) or nil}
    return items[id]
end

-- What a weapon scores for being faster or slower than the reference speed.
local function pace(weights,key,thing,reference)
    if not thing.speed then return 0 end
    local over = thing.speed-(weights[key.."Ref"] or reference)
    local side = key..(over<0 and "Fast" or "Slow")
    local a,b,c = weights[side.."A"],weights[side.."B"],weights[side.."C"]
    if not (a and b and c) then return over*10*(weights[key] or 0) end
    local far = math.abs(over)/.4
    if far<=1 then return a*far end
    if far<=2 then return a+(b-a)*(far-1) end
    return b+(c-b)*(far-2)
end
-- Some specs also value the kind of a weapon, by its item subclass.
local kinds = {[16]={[8]="thSword",[1]="thAxe",[6]="thAxe",[15]="dagger"},
    [17]={[15]="ohDagger",[0]="ohAxeSword",[7]="ohAxeSword"}}
local function weapon(weights,slot,thing)
    if not thing.dps then return 0 end
    local dps,key,reference = weights.dps or 0,"speed",thing.loc=="2HWEAPON" and 3.3 or 2.4
    if slot==17 then dps,key = weights.ohDps or dps/2,"ohSpeed"
    elseif slot==18 then dps,key,reference = weights.rangedDps or 0,"rangedSpeed",2.8 end
    local kind = kinds[slot] and kinds[slot][thing.kind]
    return math.max(0,thing.dps*dps+pace(weights,key,thing,reference)+(kind and weights[kind] or 0))
end
-- Hit and expertise are worth less past the first cap and nothing past the second.
local function capped(total,caps,first,over)
    first,over = first or 0,over or 0
    local one,two = caps and caps[1] and caps[1].cap,caps and caps[2] and caps[2].cap
    if not one or total<=one then return total*first end
    return one*first+(math.min(total,two or total)-one)*over
end

local cache = {}
function B.reset() cache = {} end
local function weigh(class,spec,level,hands)
    local key = class..spec..level..tostring(hands)
    if cache[key]==nil then
        local weights,info = F.flb.call("GetWeights",class,spec,level,hands)
        cache[key] = type(weights)=="table" and {weights,type(info)=="table" and info or {}} or false
    end
    if cache[key] then return cache[key][1],cache[key][2] end
end

-- Without enchants, set bonuses, item effects and random suffixes: an item ID does not tell them.
function B.estimate(equip,class,spec,level)
    local weights,info = weigh(class,spec,level or 60,setup(equip,class))
    if not weights then return false end
    local total,hit,expertise,known = 0,0,0,false
    for slot=1,18 do
        local id = equip[slot] or 0
        local thing = slot~=4 and id~=0 and item(id)
        if thing then
            for stat,value in pairs(thing.stats) do
                known = true
                if stat=="hitPct" then hit = hit+value
                elseif stat=="expPct" then expertise = expertise+value
                else total = total+value*(weights[stat] or 0) end
            end
            total = total+weapon(weights,slot,thing)
        end
    end
    -- A client that tells no stats gives no number.
    if not known then return false end
    return total+capped(hit,info.hitCaps,weights.hitPct,weights.hitPctOver)
        +capped(expertise,info.expertiseCaps,weights.expPct,weights.expPctOver)
end
