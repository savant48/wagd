local addon, F = ...
-- The load-on-demand RaidManagerForever_Dev module has its own private table.
_G.RaidManagerForever = F

local DEV = "RaidManagerForever_Dev"
function F.developerWidth() return F.dev and F.dev.width() or 0 end
function F.refreshDeveloper() if F.dev and F.dev.refresh then F.dev.refresh() end end
function F.exitPreview() if F.dev and F.dev.exit then F.dev.exit() end end
function F.hasDevModule()
    if F.dev then return true end
    if not (C_AddOns and C_AddOns.DoesAddOnExist) then return false end
    if not C_AddOns.DoesAddOnExist(DEV) then return false end
    if C_AddOns.GetAddOnEnableState then
        return C_AddOns.GetAddOnEnableState(DEV, (UnitName("player"))) > 0
    end
    return true
end
function F.toggleDeveloper()
    if not F.dev then
        local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
        if load then load(DEV) end
    end
    if F.dev and F.dev.toggle then F.dev.toggle() else F.say("Dev module is not installed.") end
end

F.slots = {
    HEAD={1}, NECK={2}, SHOULDER={3}, BACK={15}, CHEST={5}, WRIST={9},
    HANDS={10}, WAIST={6}, LEGS={7}, FEET={8}, FINGER={11,12}, TRINKET={13,14},
    WEAPON_MAIN={16}, WEAPON_OFF={17}, RANGED={18}, OTHER={},
}
F.labels = {
    HEAD="Head", NECK="Neck", SHOULDER="Shoulder", BACK="Back", CHEST="Chest",
    WRIST="Wrist", HANDS="Hands", WAIST="Waist", LEGS="Legs", FEET="Feet",
    FINGER="Rings", TRINKET="Trinkets", WEAPON_MAIN="Main hand",
    WEAPON_OFF="Off hand", RANGED="Ranged", OTHER="Other",
}
local locations = {
    INVTYPE_ROBE="CHEST", INVTYPE_CLOAK="BACK", INVTYPE_WEAPON="ONE",
    INVTYPE_2HWEAPON="TWO", INVTYPE_WEAPONMAINHAND="WEAPON_MAIN",
    INVTYPE_WEAPONOFFHAND="WEAPON_OFF", INVTYPE_SHIELD="WEAPON_OFF",
    INVTYPE_HOLDABLE="WEAPON_OFF", INVTYPE_RANGEDRIGHT="RANGED",
    INVTYPE_THROWN="RANGED", INVTYPE_RELIC="RANGED",
}
for slot in pairs(F.slots) do locations["INVTYPE_"..slot] = slot end

F.catalog, F.index, F.hint = {}, {}, {}
for hint, ids in pairs(F.hints) do
    for _, id in ipairs(ids) do
        F.hint[id] = hint
        table.insert(F.catalog, id)
    end
end
table.sort(F.catalog)
for i, id in ipairs(F.catalog) do F.index[id] = i end
-- Quest rewards are wishable but have no catalog position.
F.questReward, F.questHead = {}, {}
for _, id in ipairs(F.questRewards) do
    F.questReward[id] = true
    F.hint[id] = F.questRewardHints[id]
end
for _, id in pairs(F.questHeads) do F.questHead[id] = true end

function F.kind(id)
    local loc = select(4, C_Item.GetItemInfoInstant(id))
    return locations[loc] or F.hint[id] or "OTHER"
end

function F.slot(id, off)
    local kind = F.kind(id)
    if kind == "ONE" and off then return "WEAPON_OFF" end
    if kind == "ONE" or kind == "TWO" then return "WEAPON_MAIN" end
    return kind
end

function F.capacity(slot,p)
    return (slot == "FINGER" or slot == "TRINKET") and 2 or (p or 1)
end

-- One map entry per ID. A two-hander reserves both hands in its own tier.
function F.occupants(list, slot, p, skip)
    local ids = {}
    for id, w in pairs(list) do
        if id ~= skip and w.p == p and (w.slot == slot or
            (slot == "WEAPON_OFF" and F.kind(id) == "TWO")) then
            ids[#ids+1] = id
        end
    end
    table.sort(ids)
    return ids
end

function F.conflicts(list, id, slot, p)
    local full = F.occupants(list, slot, p, id)
    -- Each two-hander consumes one alternative on each side.
    if #full < F.capacity(slot,p) then full = {} end
    if F.kind(id)=="TWO" then
        local off=F.occupants(list,"WEAPON_OFF",p,id)
        if #off>=F.capacity("WEAPON_OFF",p) then
            local seen={}
            for _,other in ipairs(full) do seen[other]=true end
            for _,other in ipairs(off) do
                if not seen[other] then full[#full+1]=other end
            end
        end
    end
    return full
end

function F.readable(value)
    return not issecretvalue or not issecretvalue(value)
end

function F.itemName(id)
    local data=F.englishItems[id]
    if data then return data[1] end
    if not GetLocale or GetLocale():match("^en") then
        local name=C_Item.GetItemInfo(id)
        if F.readable(name) and type(name)=="string" and name~="" then return name end
    end
    return "Item #"..id
end

-- The head this character's faction can loot; nil while the faction is unknown.
function F.head()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if F.readable(faction) and faction then return F.questHeads[faction] end
end
-- The other faction's head stays in the catalog but is never offered.
function F.hiddenItem(id)
    local head = F.head()
    return F.questHead[id] ~= nil and head ~= nil and id ~= head
end

function F.wishable(id)
    return F.questReward[id] or F.index[id] ~= nil and not F.hiddenItem(id)
end

function F.hasReward(list)
    for _, id in ipairs(F.questRewards) do
        if list[id] then return true end
    end
    return false
end

-- A head and its reward are two wishes pointing at each other through the
-- optional field `link`. A half that lost its partner is an ordinary wish.
function F.partner(list, id)
    local w = list and list[id]
    local other = w and w.link and list[w.link]
    if other and other.link == id then return w.link end
end

-- Removing one wish of a pair removes the other.
function F.unwish(list, id)
    local other = F.partner(list, id)
    list[id] = nil
    if other then list[other] = nil end
end

function F.assign(id, slot, p, replace)
    local list = F.me.wishlist
    local partner = F.partner(list, id)
    if p then
        if F.questReward[id] or partner then
            -- Both halves of a pair move together.
            local head = F.questReward[id] and partner or id
            local reward = F.questReward[id] and id or partner
            if not head then return false end
            return F.assignPair(head, reward, p, replace and {[replace]=true})
        end
        if not F.index[id] or F.hiddenItem(id) or slot ~= F.slot(id, slot == "WEAPON_OFF")
            or (p ~= 1 and p ~= 2 and p ~= 3) then return false end
        local conflicts = F.conflicts(list, id, slot, p)
        if #conflicts > 0 then
            if not replace then return false, conflicts end
            local found=false
            for _,old in ipairs(conflicts) do if old==replace then found=true end end
            if not found then return false,conflicts end
            F.unwish(list,replace)
            -- A full two-hand tier may need one replacement in each column.
            for _,old in ipairs(F.conflicts(list,id,slot,p)) do
                if list[old] then
                    F.unwish(list,old)
                    if #F.conflicts(list,id,slot,p)==0 then break end
                end
            end
        end
        list[id] = {slot=slot, p=p}
    else
        F.unwish(list, id)
    end
    F.changed()
    return true
end

-- Writes the head and the chosen reward, or nothing. `replaced` holds the wishes
-- the player agreed to give up. On failure returns the conflicts and which half
-- ran out of room.
function F.assignPair(head, reward, p, replaced)
    if not F.questHead[head] or F.hiddenItem(head) or not F.questReward[reward]
        or (p ~= 1 and p ~= 2 and p ~= 3) then return false end
    local list, trial = F.me.wishlist, {}
    for id, w in pairs(list) do trial[id] = w end
    -- The quest pays out once: any earlier pair or reward goes.
    F.unwish(trial, head)
    for _, id in ipairs(F.questRewards) do F.unwish(trial, id) end
    local wanted = {{id=reward, slot=F.slot(reward), link=head}, {id=head, slot=F.slot(head), link=reward}}
    for _, item in ipairs(wanted) do
        for _, old in ipairs(F.conflicts(trial, item.id, item.slot, p)) do
            if replaced and replaced[old] then F.unwish(trial, old) end
        end
        local conflicts = F.conflicts(trial, item.id, item.slot, p)
        if #conflicts > 0 then return false, conflicts, item.id end
        trial[item.id] = {slot=item.slot, p=p, link=item.link}
    end
    for id in pairs(list) do if not trial[id] then list[id] = nil end end
    for id, w in pairs(trial) do list[id] = w end
    F.changed()
    return true
end

-- "owned" once the reward is on the player, "head" once only the head is.
-- Only worn gear and this session's loot are known about other players.
function F.pairState(state, name, head, reward)
    local acquired = state.acquired[name] or {}
    local record, live = state.db[name], state.inspected[name]
    if live and GetServerTime() - live.at > 300 then live = nil end
    local equip = (live and live.equip) or (record and record.equip) or {}
    local own = state == F and name == F.name
    local count = own and (C_Item.GetItemCount or GetItemCount)
    local function has(id)
        return id and (acquired[id] or count and (count(id, true) or 0) > 0)
    end
    for _, worn in pairs(equip) do
        if reward and worn == reward then return "owned" end
    end
    if has(reward) then return "owned" end
    if has(head) then return "head" end
end

-- Forever may return a given name and surname separately. Never create a
-- persistent key from the given name while the surname is still loading.
local function fullName(first,last)
    if not F.readable(first) or type(first)~="string" or first=="" then return end
    if first:find(" ",1,true) then return F.guild.name(first) end
    if F.readable(last) and type(last)=="string" and last~="" then
        return F.guild.name(first.." "..last)
    end
end

function F.unitName(unit)
    if C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret and C_Secrets.ShouldUnitIdentityBeSecret(unit) then return end
    local name=fullName(UnitName(unit))
    if not name and UnitNameUnmodified then name=fullName(UnitNameUnmodified(unit)) end
    if not name and GetUnitName then name=fullName(GetUnitName(unit,true)) end
    return name
end

-- One list for the slash handler's help in Settings; the prefix is defined once.
F.slash = "/rmf"
F.commands = {
    {"", "Open or close the window"},
    {"loot", "Raid Loot table"},
    {"bar", "Quick panel"},
    {"settings", "Settings"},
    {"lootsettings", "Loot buttons (raid leader)"},
    {"roll", "Roll bonus"},
    {"summon", "Warlock summons"},
    {"water", "Mage water and food"},
    {"guide", "Quick tour"},
    {"errors", "Error log"},
    {"log", "Debug log to copy"},
    {"mark", "Mark this moment in the debug log"},
    {"dev", "Dev simulator", dev=true},
}

function F.say(text)
    local prefix=F.ThemeManager and F.ThemeManager.text("chatPrefix") or "ffd57a"
    DEFAULT_CHAT_FRAME:AddMessage("|cff"..prefix.."RaidManagerForever|r  "..F.T(text))
end

function F.equipment(unit)
    local equip = {}
    for i=1,19 do
        local id = GetInventoryItemID(unit, i)
        if not F.readable(id) then return end
        equip[i] = id or 0
    end
    return equip
end

function F.changed()
    F.me.updatedAt = math.max(GetServerTime(), F.me.updatedAt + 1)
    F.me.pendingSync = true
    if F.guild.live then F.guild.profile() else F.announceSoon() end
    F.refresh()
end

local function equipmentChanged(force)
    local equip = F.equipment("player")
    if not equip then return end
    for i=1,19 do
        if force or equip[i] ~= F.me.equip[i] then
            F.me.equip = equip
            F.changed()
            return
        end
    end
end

-- Tier codes describe the bag or manual source. Equipped pieces are already
-- in the normal gear snapshot. Only one piece can count for each slot.
-- 0 absent, 1 class token, 2..5 class variants, 6 manually banked.
local tierByID = {}
for _,class in pairs(F.tierClasses) do
    class.lookup = {}
    for slot,id in ipairs(F.tierTokens[class.family]) do
        class.lookup[id] = {slot=slot,code=1}
        tierByID[id] = true
    end
    for variant,items in ipairs(class) do
        for slot,id in ipairs(items) do
            class.lookup[id] = {slot=slot,code=variant+1}
            tierByID[id] = true
        end
    end
end

-- The set piece a wished token turns into for this character. A class with several
-- sets is decided by the piece already held for that slot, then by the set held
-- most. nil when nothing tells them apart.
function F.tierPiece(token,className,record)
    local class=F.tierClasses[className]
    local info=class and class.lookup[token]
    if not info or info.code~=1 then return end
    local slot=info.slot
    if #class==1 then return class[1][slot] end
    local held={}
    for i=1,#F.tierSlots do
        local code=tonumber(record.tier and record.tier:sub(i,i))
        if code and class[code-1] then held[i]=code-1 end
    end
    for _,id in pairs(record.equip or {}) do
        local piece=class.lookup[id]
        if piece and piece.code>1 then held[piece.slot]=piece.code-1 end
    end
    if held[slot] then return class[held[slot]][slot] end
    local count,best,most,tied={},nil,0,false
    for _,variant in pairs(held) do count[variant]=(count[variant] or 0)+1 end
    for variant,n in pairs(count) do
        if n>most then best,most,tied=variant,n,false
        elseif n==most then tied=true end
    end
    if best and not tied then return class[best][slot] end
end

function F.scanTier()
    local class = F.tierClasses[F.me.class]
    if not class or not C_Container then return end
    local codes = {0,0,0,0,0,0}
    for bag=0,NUM_BAG_SLOTS or 4 do
        local size = C_Container.GetContainerNumSlots(bag)
        if not F.readable(size) or not size or (bag == 0 and size == 0) then return end
        for cell=1,size do
            local id = C_Container.GetContainerItemID(bag,cell)
            if not F.readable(id) then return end
            local info = class.lookup[id]
            if info then codes[info.slot] = math.max(codes[info.slot],info.code) end
        end
    end
    for i,slot in ipairs(F.tierSlots) do
        if codes[i] == 0 and F.bank[slot] then codes[i] = 6 end
    end
    local tier = table.concat(codes)
    if tier ~= F.me.tier then
        F.me.tier = tier
        F.changed()
    end
end

function F.toggleBank(slot)
    F.bank[slot] = not F.bank[slot] or nil
    F.scanTier()
    F.refresh()
end

F.acquired, F.roster, F.inspected, F.tierLoot = {}, {}, {}, {}

function F.tierRow(name, filterSlot, state)
    state = state or F
    local member, record = state.roster[name], state.db[name]
    local className = (member and member.class) or (record and record.class)
    local class = F.tierClasses[className]
    local row = {name=name, class=className, family=class and class.family, count=0, cells={},
        known=record ~= nil and record.tier ~= nil and class ~= nil, updatedAt=record and record.updatedAt}
    local live = state.inspected[name]
    if live and GetServerTime()-live.at > 300 then live = nil end
    local equip = (live and live.equip) or (record and record.equip) or {}
    for i,slot in ipairs(F.tierSlots) do
        local token = class and F.tierTokens[class.family][i]
        local wish = record and record.wishlist[token]
        local cell = {token=token, p=wish and wish.p}
        local worn = equip[F.slots[slot][1]]
        local code = row.known and tonumber(record.tier:sub(i,i)) or 0
        local loot = state.tierLoot[name] and state.tierLoot[name][i]
        if class and class.lookup[worn] and class.lookup[worn].slot == i then
            cell.source,cell.id = "Worn",worn
        elseif code == 1 then
            cell.source,cell.id = "Token",token
        elseif code == 6 then
            cell.source = "Bank"
        elseif code >= 2 and class[code-1] then
            cell.source,cell.id = "Bag",class[code-1][i]
        elseif loot and class and class.lookup[loot] then
            cell.source,cell.id = "Loot",loot
        end
        if cell.source then row.count = row.count+1 end
        row.cells[i] = cell
        if i == filterSlot then row.p = cell.p end
    end
    return row
end

-- Outside the group the lists follow the team shown in the menu.
local function teammate(name,state)
    return state~=F or not F.guild.active() or F.guild.personShown(name)
end
function F.tierRows(all, family, slot, most, state)
    state = state or F
    local rows = {}
    local function add(name)
        local row = F.tierRow(name,slot,state)
        if family and row.family ~= family then return end
        if slot and (not row.known or row.cells[slot].source) then return end
        rows[#rows+1] = row
    end
    for name in pairs(state.roster) do add(name) end
    if all then
        for name in pairs(state.db) do if not state.roster[name] and teammate(name,state) then add(name) end end
    end
    table.sort(rows,function(a,b)
        if a.known ~= b.known then return a.known end
        if a.p ~= b.p then return (a.p or 4) < (b.p or 4) end
        if a.count == b.count then return a.name < b.name end
        if most then return a.count > b.count end
        return a.count < b.count
    end)
    return rows
end

local function roster()
    F.roster = {}
    local function add(unit)
        local name = unit=="player" and F.name or F.unitName(unit)
        local _, class = UnitClass(unit)
        if F.readable(name) and name and F.readable(class) then
            F.roster[name] = {unit=unit, class=class}
        end
    end
    add("player")
    if IsInRaid() then
        for i=1,GetNumGroupMembers() do add("raid"..i) end
    else
        for i=1,GetNumSubgroupMembers() do add("party"..i) end
    end
end

function F.candidates(id, all, state)
    state = state or F
    local rows = {}
    for name, record in pairs(state.db) do
        local member = state.roster[name]
        local wish = record.wishlist[id]
        if wish and (member or all and teammate(name,state)) then
            local reward = F.questHead[id] and F.partner(record.wishlist,id) or nil
            local live = state.inspected[name]
            if live and GetServerTime() - live.at > 300 then live = nil end
            rows[#rows+1] = {
                name=name, p=wish.p, slot=wish.slot, class=member and member.class or record.class,
                equip=live and live.equip or record.equip, updatedAt=record.updatedAt,
                live=live and live.at, acquired=state.acquired[name] and state.acquired[name][id],
                reward=reward, pair=F.questHead[id] and F.pairState(state,name,id,reward) or nil,
            }
        end
    end
    table.sort(rows, function(a,b)
        if a.p == b.p then return a.name < b.name end
        return a.p < b.p
    end)
    return rows
end

-- The class set slot a token stands for.
local function tierSlot(state,name,id)
    local class = F.tierClasses[(state.roster[name] or state.db[name] or {}).class]
    local info = class and class.lookup[id]
    return info and (state ~= F or name ~= F.name) and info.slot
end
local function noteLoot(state,name,id)
    if not F.index[id] and not tierByID[id] and not F.questReward[id] then return end
    local slot = tierSlot(state,name,id)
    if slot then
        state.tierLoot[name] = state.tierLoot[name] or {}
        state.tierLoot[name][slot] = id
    end
    state.acquired[name] = state.acquired[name] or {}
    state.acquired[name][id] = GetServerTime()
end
function F.recordLoot(state,name,id,link,source,when)
    if not F.readable(name) or not F.readable(id) or not name or not id then return end
    if state==F then F.Loot.received(name,id,link,source,when) end
    noteLoot(state,name,id)
    F.refresh()
end
-- An item traded after the boss.
function F.moveLoot(from,to,id)
    if from and F.acquired[from] then F.acquired[from][id] = nil end
    local slot = from and tierSlot(F,from,id)
    if slot and F.tierLoot[from] and F.tierLoot[from][slot]==id then F.tierLoot[from][slot] = nil end
    noteLoot(F,to,id)
    F.refresh()
end

-- Only the client's own "receives loot" lines count: choices, passes, rolls and items
-- handed over by trade or a quest name the item too.
local lootLines
local function lootLine(format,own)
    if type(format)~="string" then return end
    local order,n = {},0
    local pattern = format:gsub("([%^%$%(%)%.%[%]%*%+%-%?])","%%%1")
    pattern = pattern:gsub("%%(%d?)%%?%$?([sd])",function(index,kind)
        n = n+1
        order[n] = tonumber(index) or n
        return kind=="d" and "(%d+)" or "(.-)"
    end)
    lootLines[#lootLines+1] = {pattern="^"..pattern.."$",order=order,own=own}
end
local function lootChat(msg, sender)
    if not F.readable(msg) or not F.readable(sender) then return end
    if not lootLines then
        lootLines = {}
        -- With a count first: the shorter line would take "x2" for the link's end.
        for _,key in ipairs({"LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_SELF","LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE","LOOT_ITEM_BONUS_ROLL_SELF"}) do
            lootLine(_G[key],true)
        end
        for _,key in ipairs({"LOOT_ITEM_MULTIPLE","LOOT_ITEM_WHILE_PLAYER_INELIGIBLE","LOOT_ITEM","LOOT_ITEM_BONUS_ROLL_MULTIPLE","LOOT_ITEM_BONUS_ROLL"}) do
            lootLine(_G[key],false)
        end
    end
    for _,line in ipairs(lootLines) do
        local found = {msg:match(line.pattern)}
        if found[1] then
            local part = {}
            for i,index in ipairs(line.order) do part[index] = found[i] end
            local link = part[line.own and 1 or 2]
            local id = tonumber(link:match("item:(%d+)"))
            if not id then return end
            local name = F.name
            if not line.own then
                name = F.guild.name(part[1]:match("|Hplayer:([^:|]+)") or part[1])
                -- A line can carry the first name only; its sender is the whole one.
                if not F.roster[name] and sender and sender~="" then name = F.guild.name(sender) end
            end
            return F.recordLoot(F,name,id,link,"chat")
        end
    end
end

-- Inspections are session-only. Never advance another player's sync clock.
local queue, pending, lastInspect = {}, nil, 0
-- "since": only those not looked at after that moment.
function F.queueInspect(since)
    queue = {}
    if F.preview or not F.Loot.canConfigure() then return end
    for name, member in pairs(F.roster) do
        local seen = since and F.inspected[name]
        if name ~= F.name and not (seen and seen.at >= since) then queue[#queue+1] = member.unit end
    end
end

local function nearby(unit)
    local can = CanInspect(unit)
    if not F.readable(can) or not can then return false end
    if not CheckInteractDistance then return true end
    local ok, near = pcall(CheckInteractDistance,unit,1)
    return not ok or not F.readable(near) or near ~= false
end

local function inspectTick()
    if not pending and #queue == 0 then
        -- Whoever was out of reach after the kill is tried again.
        local since = F.Loot.inspectSince()
        if not since or GetTime() - lastInspect < 20 then return end
        F.queueInspect(since)
        if #queue == 0 then return end
    end
    if F.preview or not (F.lootVisible() or F.Loot.inspectActive()) or not F.Loot.canConfigure() then
        queue, pending = {}, nil
        return
    end
    if InCombatLockdown() or (InspectFrame and InspectFrame:IsShown()) then return end
    local elapsed = GetTime() - lastInspect
    if elapsed < 1.7 or (pending and elapsed < 5) then return end
    pending = nil
    while #queue > 0 do
        local unit = table.remove(queue,1)
        local guid, name = UnitGUID(unit), F.unitName(unit)
        if F.readable(guid) and guid and F.readable(name) and name and name ~= F.name
            and nearby(unit) then
            lastInspect = GetTime()
            pending = {guid=guid, unit=unit, name=name}
            NotifyInspect(unit)
            return
        end
    end
end

local function inspectReady(guid)
    if not pending or not F.readable(guid) or pending.guid ~= guid then return end
    local request = pending
    C_Timer.After(0.3, function()
        if pending ~= request then return end
        pending = nil
        local current = UnitGUID(request.unit)
        if not F.readable(current) or current ~= guid then return end
        local equip = F.equipment(request.unit)
        if equip then
            for _, id in ipairs(equip) do
                if id ~= 0 then
                    F.Loot.inspect(request.name,equip)
                    F.inspected[request.name] = {equip=equip, at=GetServerTime()}
                    F.refresh()
                    break
                end
            end
        end
        if not (InspectFrame and InspectFrame:IsShown()) then ClearInspectPlayer() end
    end)
end

-- Before 0.7.5 the local record could use only the first return of UnitName,
-- while its own synced snapshot was stored under the full sender name.
function F.migrateLocalName(db,name,class)
    local short=name:match("^(%S+) ")
    local players=db.playerDB
    local old=short and players[short]
    if not old or old.class~=class then return end
    local bank,history=db.tierBank,db.raidHistory
    if old.pendingSync==nil and not (bank and bank[short]) and not (history and history[short]) then return end
    local current=players[name]
    if current then
        -- Only coalesce a verified duplicate, including its version and wishes.
        if current.class~=class or current.updatedAt~=old.updatedAt
            or (old.tier and current.tier and old.tier~=current.tier)
            or F.pack(current)~=F.pack(old) then return end
    else
        -- No echo in the cache. Require matching live gear and no other owner.
        local gear=F.equipment("player")
        if not gear then return end
        local worn=false
        for i=1,19 do
            if gear[i]~=old.equip[i] then return end
            if gear[i]~=0 then worn=true end
        end
        if not worn then return end
        for key in pairs(players) do
            if key:sub(1,#short+1)==short.." " then return end
        end
    end
    local function canMove(records)
        if not records or not records[short] then return true end
        local dest=records[name] or {}
        for k,v in pairs(records[short]) do
            if dest[k]~=nil and dest[k]~=v then return false end
        end
        return true
    end
    -- Do not overwrite conflicting bank flags or raid histories.
    if not canMove(bank) or not canMove(history) then return end
    for _,records in pairs({bank,history}) do
        if records[short] then
            if records[name] then
                for k,v in pairs(records[short]) do records[name][k]=v end
            else
                records[name]=records[short]
            end
            records[short]=nil
        end
    end
    if current then
        old.tier=old.tier or current.tier
        old.pendingSync=old.pendingSync or current.pendingSync or false
    end
    players[name],players[short]=old,nil
end

local events = {}
function events.PLAYER_LOGIN()
    if F.me then return end
    local name=F.unitName("player")
    if not name then
        C_Timer.After(1,function()
            events.PLAYER_LOGIN()
            if F.me then F.announceSoon(3) end
        end)
        return
    end
    RaidManagerForeverDB = RaidManagerForeverDB or {}
    -- English by default. Who played before that and never chose keeps the Ukrainian they had.
    -- Saved at once: the next login has a playerDB and must not take a new player for an old one.
    RaidManagerForeverDB.language = RaidManagerForeverDB.language or RaidManagerForeverDB.playerDB and "uk" or "en"
    F.language = RaidManagerForeverDB.language == "uk" and "uk" or "en"
    RaidManagerForeverDB.playerDB = RaidManagerForeverDB.playerDB or {}
    local _,class=UnitClass("player")
    F.migrateLocalName(RaidManagerForeverDB,name,class)
    F.db, F.name = RaidManagerForeverDB.playerDB, name
    F.me = F.db[F.name] or {updatedAt=0, equip={}, wishlist={}}
    F.db[F.name] = F.me
    F.me.class = class
    RaidManagerForeverDB.tierBank = RaidManagerForeverDB.tierBank or {}
    F.bank = RaidManagerForeverDB.tierBank[F.name] or {}
    RaidManagerForeverDB.tierBank[F.name] = F.bank
    roster()
    F.Loot.init()
    F.guild.init()
    F.guild.bind()
    F.startComms()
    F.summon.init()
    F.food.init()
    F.quick.init()
    F.rolls.init()
    equipmentChanged()
    F.scanTier()
    C_Timer.NewTicker(0.6, inspectTick)
    SLASH_RAIDMANAGERFOREVER1 = F.slash
    SlashCmdList.RAIDMANAGERFOREVER = function(msg)
        local cmd=(msg or ""):lower():match("^%s*(.-)%s*$")
        -- What follows "mark" is the player's own text, kept as typed.
        if cmd=="mark" or cmd:match("^mark%s") then
            F.markLog(msg:match("^%s*%S+%s*(.-)%s*$"))
            return
        end
        F.log("UI","command",cmd=="" and "window" or cmd)
        if cmd=="loot" then F.Loot.open()
        elseif cmd=="settings" then F.openSettings()
        elseif cmd=="lootsettings" then F.hub.lootSettings()
        elseif cmd=="roll" then F.Loot.openBonus()
        elseif cmd=="dev" then F.toggleDeveloper()
        elseif cmd=="errors" then F.showErrors()
        elseif cmd=="log" then F.openDebugLog()
        elseif cmd=="summon" then F.summon.toggle()
        elseif cmd=="water" then F.food.toggle()
        elseif cmd=="guide" then F.guide.open()
        elseif cmd=="bar" then F.quick.toggle()
        else F.toggle() end
    end
    F.createMinimapButton()
    F.applyHotkey()
    F.prewarm()
end
function events.PLAYER_ENTERING_WORLD()
    roster()
    equipmentChanged()
    F.scanTier()
    F.announceSoon(3)
end
function events.ZONE_CHANGED_NEW_AREA()
    F.announceSoon(2)
    F.refresh()
end
function events.GROUP_ROSTER_UPDATE()
    roster()
    if F.guild.invites then F.guild.invites.roster() end
    F.refresh()
    if F.lootVisible() or F.Loot.inspectActive() then F.queueInspect() end
    if F.wasRaid ~= IsInRaid() then
        F.wasRaid = IsInRaid()
        F.announceSoon(2)
    end
end
function events.PARTY_LEADER_CHANGED() F.refresh() end
function events.UNIT_NAME_UPDATE(unit)
    if F.readable(unit) and unit and (unit=="player" or unit:match("^raid%d+$") or unit:match("^party%d+$")) then
        roster()
        F.refresh()
    end
end
function events.PLAYER_EQUIPMENT_CHANGED() equipmentChanged(true) end
function events.PLAYER_REGEN_ENABLED() equipmentChanged() F.scanTier() F.applyHotkey() end
function events.UPDATE_BINDINGS() F.applyHotkey() end
events.BAG_UPDATE_DELAYED = F.scanTier
function events.CHAT_MSG_ADDON(...) F.receive(...) end
function events.ENCOUNTER_LOOT_RECEIVED(_, id, link, _, name) F.recordLoot(F,F.guild.name(name),id,link,"event") end
events.CHAT_MSG_LOOT = lootChat
events.INSPECT_READY = inspectReady
local frame = CreateFrame("Frame")
for event in pairs(events) do
    if event == "ENCOUNTER_LOOT_RECEIVED" then
        pcall(frame.RegisterEvent, frame, event)
    else
        frame:RegisterEvent(event)
    end
end
for event in pairs(F.Loot.events) do
    if not events[event] then pcall(frame.RegisterEvent,frame,event) end
end
frame:SetScript("OnEvent", function(_, event, ...)
    if not F.me and event~="PLAYER_LOGIN" then return end
    if events[event] then events[event](...) end
    if F.Loot.events[event] then F.Loot.events[event](...) end
end)
