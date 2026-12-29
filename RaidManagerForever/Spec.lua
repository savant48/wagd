local _,F=...
-- The raid role by the talents. GetSpecialization is of no use in this client: a class has one
-- specialization there and it is always DAMAGER. The game's own talent window counts the points
-- of each of the three trees with C_Traits, and so does this file.
local R={}
F.spec=R
local H=F.hub
-- By the skill line of the tree: the same in every language.
local TREE={
    [26]="MDD",[256]="MDD",[257]="TANK",        -- Warrior: Arms, Fury, Protection
    [594]="HEAL",[267]="TANK",[184]="MDD",      -- Paladin: Holy, Protection, Retribution
    [50]="RDD",[163]="RDD",[51]="RDD",          -- Hunter
    [253]="MDD",[38]="MDD",[39]="MDD",          -- Rogue
    [613]="HEAL",[56]="HEAL",[78]="RDD",        -- Priest: Discipline, Holy, Shadow
    [375]="RDD",[373]="MDD",[374]="HEAL",       -- Shaman: Elemental, Enhancement, Restoration
    [237]="RDD",[8]="RDD",[6]="RDD",            -- Mage
    [355]="RDD",[354]="RDD",[593]="RDD",        -- Warlock
    [574]="RDD",[134]="MDD",[573]="HEAL",       -- Druid: Balance, Feral (a bear chooses TANK), Restoration
}
-- Classes with one possible role.
R.only={MAGE="RDD",WARLOCK="RDD",HUNTER="RDD",ROGUE="MDD"}
-- These have no ranged damage. Before 1.4.44 an unset role was sent as RDD.
local MELEE={WARRIOR=true,PALADIN=true,ROGUE=true}
function R.can(class,role) return role~="RDD" or not MELEE[class] end
-- The role in a player's record, or nil when it says nothing.
function R.known(class,main)
    if not H.roleStyle(main) or main=="off" then return end
    return R.can(class,main) and main or "MDD"
end
-- Always a role, because every player needs a place; the second value says it is only a guess.
function R.of(class,main)
    local known=R.known(class,main) or R.only[class]
    if known then return known,false end
    return class=="PRIEST" and "HEAL" or class and class~="UNKNOWN" and "MDD" or "RDD",true
end
function R.badge(p) return p.unsure and "?" or p.main end

local function number(v) return type(v)=="number" and F.readable(v) and v or 0 end
-- The tree with the most points of a talent group: its role.
local function read(group)
    local config=C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
    local info=config and C_Traits.GetConfigInfo(config)
    local tree=info and info.treeIDs and info.treeIDs[1]
    if not tree then return end
    local lines,ids={},{}
    for _,d in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(tree) or {}) do
        lines[d.groupID]=d.skillLineID
        ids[#ids+1]=d.groupID
    end
    if #ids==0 then return end
    local role,most,tie=nil,0,false
    for _,g in ipairs(C_Traits.GetGroupCurrencyInfo(config,ids) or {}) do
        local currency=g.currencyInfos and g.currencyInfos[1]
        local spent=number(currency and currency.spent)
        if spent>most then role,most,tie=TREE[lines[g.traitNodeGroupID]],spent,false
        elseif spent==most then tie=true end
    end
    if most>0 and not tie then return role end
end
-- The first talent group is the main one.
function R.detect()
    if not (C_Traits and C_Traits.GetGroupCurrencyInfo and C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetConfigInfo
        and C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup) then return end
    local function group(n)
        local ok,role=pcall(read,n)
        return ok and role or nil
    end
    return group(1) or group(2)
end

-- RaidManagerForeverDB.roleSet[name]: true once the role is settled, by the talents or by hand.
-- The talents set it one time only: no later login and no respec changes it.
local function store()
    local db=RaidManagerForeverDB
    if type(db.roleSet)~="table" then db.roleSet={} end
    return db.roleSet
end
function R.settle() store()[F.name]=true end
function R.settled() return store()[F.name]==true end
function R.show()
    H.main,H.unsure=R.of(F.me.class,F.me.main)
    H.off=F.me.off
end
-- "asked": the player pressed By talents.
function R.apply(asked)
    if not F.me or R.settled() and not asked then return end
    -- RDD of an older version may be its default and not a choice; any other role was chosen.
    if not asked and F.me.main and F.me.main~="RDD" then return R.settle() end
    -- Not loaded yet, or a character without talents: the one time is still ahead.
    local role=R.detect()
    if not role then return end
    R.settle()
    if F.me.main==role then return end
    F.me.main=role
    if F.me.off==role then F.me.off=nil end
    R.show()
    F.guild.profile("PROFILE_UPD")
    if H.win and H.win:IsShown() then H.draw() end
    F.guild.refresh()
end
-- Talents arrive some time after the login, in a burst of events.
local waiting
function R.soon()
    if waiting or F.me and R.settled() then return end
    waiting=true
    C_Timer.After(3,function() waiting=nil R.apply() end)
end
local frame=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TALENT_UPDATE","TRAIT_CONFIG_LIST_UPDATED","TRAIT_CONFIG_UPDATED"}) do
    pcall(frame.RegisterEvent,frame,event)
end
frame:SetScript("OnEvent",R.soon)
