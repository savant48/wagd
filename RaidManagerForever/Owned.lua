-- Which tracked items each character has ever had. Only the player's own client
-- writes this: F.me.got[itemID]=first time seen, published with the WISHLIST record.
local _, F = ...
local O = {}
F.owned = O

-- A set piece counts as the token it came from.
local token = {}
for _,class in pairs(F.tierClasses) do
    for slot,id in ipairs(F.tierTokens[class.family]) do
        token[id] = id
        for _,set in ipairs(class) do token[set[slot]] = id end
    end
end

-- The ID to remember: wearable raid gear, quest rewards, the quest head and tier
-- tokens. Everything else in the bags is ignored.
function O.track(id)
    if token[id] then return token[id] end
    if F.questHead[id] or F.questReward[id] then return id end
    if F.index[id] and F.kind(id) ~= "OTHER" then return id end
end

-- Equipped items and bags; the bank is not tracked. nil while any of it is unknown.
local function held()
    if not C_Container then return end
    local found = {}
    local function add(id)
        local key = id and O.track(id)
        if key then found[key] = true end
    end
    local equip = F.equipment("player")
    if not equip then return end
    for i=1,19 do add(equip[i]) end
    for bag=0,NUM_BAG_SLOTS or 4 do
        local size = C_Container.GetContainerNumSlots(bag)
        if not F.readable(size) or not size or (bag == 0 and size == 0) then return end
        for cell=1,size do
            local id = C_Container.GetContainerItemID(bag,cell)
            if not F.readable(id) then return end
            add(id)
        end
    end
    return found
end

-- A raid drop can still be traded to the right player for two hours of play, so
-- a trade takes a mark back only while it is this young.
local RECENT = 12*3600
local offered, closedAt = {}, nil
-- The other side of the trade, and how many of each item I had before it.
local partner, before
local wasInside = false

-- Marks made inside an instance are provisional (F.me.gotRaid). The first scan
-- outside keeps only what the player still has, and that record replaces the
-- one published during the run.
function O.scan()
    if not F.me then return end
    local found = held()
    if not found then return end
    local me, inside, at = F.me, IsInInstance() and true or false, GetServerTime()
    local changed = not me.got
    me.got, me.gotRaid = me.got or {}, me.gotRaid or {}
    for id in pairs(found) do
        if not me.got[id] then
            me.got[id], changed = at, true
            if inside then me.gotRaid[id] = true end
        end
    end
    if closedAt and GetTime()-closedAt > 10 then offered, closedAt = {}, nil end
    if closedAt then
        for id in pairs(offered) do
            if not found[id] and me.got[id] and at-me.got[id] < RECENT then
                me.got[id], me.gotRaid[id], changed = nil, nil, true
            end
        end
    end
    if not inside then
        for id in pairs(me.gotRaid) do
            if not found[id] and me.got[id] then me.got[id], changed = nil, true end
            me.gotRaid[id] = nil
        end
    end
    if changed then
        F.changed()
        F.refresh()
    end
end

-- Whether an equipment snapshot holds the item; a set piece counts as its token.
function O.wears(equip, id)
    local key = O.track(id)
    if not key then return false end
    for _, worn in pairs(equip or {}) do
        if O.track(worn) == key then return true end
    end
    return false
end

-- Whether to tick an item for a character. Worn gear always counts, and for a
-- quest head so does the reward paired with it. Otherwise the owner's own list
-- wins; what this client saw looted counts only until the owner reports after
-- that moment.
function O.has(state, name, id)
    local key = O.track(id)
    if not key then return false end
    local own = state == F and name == F.name
    local record = own and F.me or state.db[name]
    local got = record and type(record.got) == "table" and record.got
    if record then
        if O.wears(record.equip, key) then return true end
        local reward = F.questHead[key] and F.partner(record.wishlist, key)
        if reward and O.wears(record.equip, reward) then return true end
    end
    if got and got[key] then return true end
    if own then return false end
    for seen,at in pairs(state.acquired[name] or {}) do
        if O.track(seen) == key and (not got or type(at) ~= "number" or (record.updatedAt or 0) < at) then
            return true
        end
    end
    return false
end

-- What this player puts into the trade. A cancelled trade leaves the items in
-- the bags, so the scan after it changes nothing.
local function offer()
    if not GetTradePlayerItemLink then return end
    offered, closedAt, before = {}, nil, {}
    for slot=1,6 do
        local link = GetTradePlayerItemLink(slot)
        local id = F.readable(link) and link and tonumber(link:match("item:(%d+)"))
        local key = id and O.track(id)
        if key then offered[key] = true end
        local count = id and C_Item.GetItemCount and C_Item.GetItemCount(id)
        if count and F.readable(count) then before[id] = count end
    end
end
-- A completed trade takes the items out of the bags; a cancelled one does not.
local function handOver()
    local to, had = partner, before
    partner, before = nil, nil
    if not to then return end
    for id,count in pairs(had or {}) do
        local left = C_Item.GetItemCount(id)
        if F.readable(left) then
            for _=1,count-(left or count) do F.Loot.gave(to,id) end
        end
    end
end

local function enteredWorld()
    local inside = IsInInstance() and true or false
    local left = wasInside and not inside
    wasInside = inside
    -- Bags and gear can still be loading on the first frame after a zone change.
    C_Timer.After(3, function()
        O.scan()
        -- Pull what the others reported while this client was inside.
        local G = F.guild
        if left and G.settings and G.settings.autoUpdate ~= false then G.sync() end
    end)
end

O.events = {
    PLAYER_ENTERING_WORLD = enteredWorld,
    BAG_UPDATE_DELAYED = O.scan,
    PLAYER_EQUIPMENT_CHANGED = O.scan,
    PLAYER_REGEN_ENABLED = O.scan,
    TRADE_SHOW = function() partner, before = F.unitName("NPC"), nil end,
    TRADE_PLAYER_ITEM_CHANGED = offer,
    TRADE_ACCEPT_UPDATE = offer,
    TRADE_CLOSED = function()
        closedAt = GetTime()
        C_Timer.After(1, function() handOver() O.scan() end)
    end,
}
local frame = CreateFrame("Frame")
for event in pairs(O.events) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent", function(_, event, ...)
    if F.me then O.events[event](...) end
end)
