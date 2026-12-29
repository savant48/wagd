-- A raid for the loot scenarios (rl*): the instance, its lockout, a corpse, loot rules and raid mates.
-- Loaded after guild.lua, whose `world` it shares. It imitates game calls and events, not the server's rules.
local sim = require("sim")
local plugins = require("plugins")
local G = sim.G
local world = rmfWorld
world.offset = world.offset or 0 -- seconds the server's clock is ahead of this computer's

local first = { "Garr", "Iris", "Thorn", "Rook", "Sera", "Finn", "Orin", "Nyx", "Luna", "Bram" }
local last = { "Stoneward", "Vale", "Ashwood-less", "Blackwell", "Stormcallerson", "Wildheart", "Brightshield", "Duskveil" }
last[3] = "Ashwood"
local classes = { "WARRIOR", "PRIEST", "DRUID", "ROGUE", "SHAMAN", "HUNTER", "PALADIN", "WARLOCK", "MAGE" }

local function full(unit)
    local a, b = G.UnitName(unit)
    return a and (b and a .. " " .. b or a)
end
local function link(id)
    local name = G.C_Item.GetItemNameByID and G.C_Item.GetItemNameByID(id) or "Item " .. id
    local color = world.colors and world.colors[id] or "a335ee" -- epic unless a scenario says otherwise
    return "|cff" .. color .. "|Hitem:" .. id .. "::::::::60:::::|h[" .. tostring(name) .. "]|h|r"
end
local function leaderName()
    return world.leaderName or world.raid and (world.leader and world.me or world.raid[2])
end

plugins.onBoot(function()
    local old = { inInstance = G.IsInInstance, info = G.GetInstanceInfo, num = G.GetNumLootItems, slot = G.GetLootSlotLink,
        slotInfo = G.GetLootSlotInfo, source = G.GetLootSourceInfo, slotType = G.GetLootSlotType, has = G.LootSlotHasItem }
    G.GetServerTime = function() return os.time() + world.offset end
    G.UnitIsGroupLeader = function(unit) return world.raid ~= nil and full(unit) == leaderName() end
    G.GetRaidRosterInfo = function(i)
        local name = world.raid and world.raid[i]
        if not name then return end
        local class = "WARRIOR"
        for _, m in ipairs(world.members) do if m.name == name then class = m.class end end
        return name, name == leaderName() and 2 or 0, math.ceil(i / 5), 60, class, class, "Raid",
            not (world.offline and world.offline[name]), false, nil, name == world.master, "NONE"
    end
    G.UnitIsConnected = function(unit) return not (world.offline and world.offline[full(unit)]) end
    G.UnitIsUnit = function(a, b) return full(a) ~= nil and full(a) == full(b) end
    G.IsInInstance = function()
        if world.instance then return true, world.instance.kind or "raid" end
        return old.inInstance()
    end
    G.GetInstanceInfo = function()
        local i = world.instance
        if not i then return old.info() end
        return i.name, i.kind or "raid", i.diff or 0, i.diffName or "", i.size or 10, 0, false, i.map or 0, world.raid and #world.raid or 1, 0
    end
    G.RequestRaidInfo = function()
        world.asked = (world.asked or 0) + 1
        if not world.mute then sim.addTimer(world.infoDelay or .2, function() sim.fireEvent("UPDATE_INSTANCE_INFO") end) end
    end
    G.GetNumSavedInstances = function() return world.saved and #world.saved or 0 end
    G.GetSavedInstanceInfo = function(n)
        local s = world.saved and world.saved[n]
        if s then return s.name, s.id, s.reset, s.diff or 0, s.reset > 0, false, s.high or 0, true, s.size or 10, "", 1, 0, false, s.map or 0 end
    end
    -- A corpse. A taken slot keeps its number and answers nothing, as in the game.
    G.GetNumLootItems = function() return world.loot and #world.loot or old.num() end
    G.GetLootSlotLink = function(i)
        if not world.loot then return old.slot(i) end
        return world.loot[i] and link(world.loot[i]) or nil
    end
    G.GetLootSlotInfo = function(i)
        if not world.loot then return old.slotInfo(i) end
        if world.loot[i] then return 134400, "Item " .. world.loot[i], 1, nil, 4, false, false, nil, false, false end
    end
    G.GetLootSlotType = function(i) if world.loot then return world.loot[i] and 1 or 0 end return old.slotType(i) end
    G.LootSlotHasItem = function(i) if world.loot then return world.loot[i] and true or false end return old.has(i) end
    G.GetLootSourceInfo = function(i)
        if not world.loot then return old.source(i) end
        return world.loot[i] and "Creature-0-1-1-1-" .. (world.corpse or 1), 1
    end
    -- Master Looter
    G.Enum.LootMethod = G.Enum.LootMethod or { Freeforall = 0, Roundrobin = 1, Masterlooter = 2, Group = 3, Needbeforegreed = 4, Personal = 5 }
    G.IsMasterLooter = function() return world.master ~= nil and world.master == world.me end
    G.C_PartyInfo.GetLootMethod = function()
        if not world.master then return G.Enum.LootMethod.Group end
        for i, n in ipairs(world.raid or {}) do if n == world.master then return G.Enum.LootMethod.Masterlooter, nil, i end end
        return G.Enum.LootMethod.Masterlooter
    end
    G.GetMasterLootCandidate = function(slot, i)
        local n = world.raid and world.raid[i]
        if world.loot and world.loot[slot] and n and not (world.away and world.away[n]) then return n end
    end
    G.GiveMasterLoot = function(slot, i)
        world.given = world.given or {}
        world.given[#world.given + 1] = { slot = slot, id = world.loot[slot], to = world.raid[i] }
    end
    -- My /roll: world.dice, else a random number.
    G.RandomRoll = function(low, high)
        world.rolled = (world.rolled or 0) + 1
        sim.fireEvent("CHAT_MSG_SYSTEM", G.RANDOM_ROLL_RESULT:format(world.me, world.dice or math.random(low, high), low, high),
            "", "", "", "", "", 0, 0, "", 0, 1, nil, 0, false, false, false, false)
    end
    G.GetLootRollItemLink = function(roll) return world.rolls and world.rolls[roll] and link(world.rolls[roll]) end
end)

plugins.addSteps(function(steps)
    -- n raid mates of the guild with long full names, me first. opts: leader, master, strangers = { names outside the guild }.
    function steps.raidOf(n, opts)
        opts = opts or {}
        local names = { world.me }
        for i = 1, n - 1 - #(opts.strangers or {}) do
            local name = first[(i - 1) % 10 + 1] .. " " .. last[(i - 1 + math.floor((i - 1) / 10)) % 8 + 1]
            names[#names + 1] = name
            local known
            for _, m in ipairs(world.members) do known = known or m.name == name end
            if not known then
                world.members[#world.members + 1] = { name = name, rank = 3, rankName = "Raider", class = classes[(i - 1) % 9 + 1], online = true, level = 60 }
            end
        end
        for _, s in ipairs(opts.strangers or {}) do names[#names + 1] = s end
        world.raid, world.leaderName, world.master = names, opts.leader or world.me, opts.master
        sim.fireEvent("GUILD_ROSTER_UPDATE")
        sim.fireEvent("GROUP_ROSTER_UPDATE")
        steps.wait(.3)
        return { unpack(names) } -- a copy: leaveGroup changes the group itself
    end
    function steps.setLeader(name)
        world.leaderName = name
        sim.fireEvent("PARTY_LEADER_CHANGED")
        sim.fireEvent("GROUP_ROSTER_UPDATE")
        steps.wait(.3)
    end
    function steps.leaveGroup(name) -- nobody named: I leave
        if not name then world.raid = nil
        else for i, n in ipairs(world.raid) do if n == name then table.remove(world.raid, i) break end end end
        sim.fireEvent("GROUP_ROSTER_UPDATE")
        steps.wait(.3)
    end
    -- lock: the lockout the game lists once a boss is dead (steps.lockout), or already now when `saved`.
    function steps.enterRaid(name, map, opts)
        opts = opts or {}
        world.instance = { name = name, map = map, diff = opts.diff or 0, size = opts.size or 10 }
        sim.fireEvent("PLAYER_ENTERING_WORLD", false, false)
        sim.fireEvent("ZONE_CHANGED_NEW_AREA")
        steps.wait(1)
    end
    function steps.exitRaid()
        world.instance = nil
        sim.fireEvent("PLAYER_ENTERING_WORLD", false, false)
        sim.fireEvent("ZONE_CHANGED_NEW_AREA")
        steps.wait(1)
    end
    function steps.lockout(name, map, id, opts)
        opts = opts or {}
        world.saved = { { name = name, map = map, id = id, reset = opts.reset or 259200, diff = opts.diff or 0, high = opts.high or 0 } }
    end
    function steps.bossDies(id, name)
        sim.fireEvent("ENCOUNTER_END", id, name, 0, #(world.raid or {}), 1)
        sim.fireEvent("BOSS_KILL", id, name)
        steps.wait(.5)
    end
    function steps.openLoot(items, corpse)
        world.loot, world.corpse = items, corpse or (world.corpse or 0) + 1
        sim.fireEvent("LOOT_READY", false)
        sim.fireEvent("LOOT_OPENED", false, false)
        steps.wait(.5)
    end
    function steps.closeLoot()
        world.loot = nil
        sim.fireEvent("LOOT_CLOSED")
        steps.wait(.2)
    end
    -- The slot empties and everybody reads "<name> receives loot: <link>." (the client's LOOT_ITEM string).
    function steps.receivesLoot(name, id, slot)
        if slot and world.loot then world.loot[slot] = false sim.fireEvent("LOOT_SLOT_CLEARED", slot) end
        local text = name == world.me and G.LOOT_ITEM_SELF:format(link(id)) or G.LOOT_ITEM:format(name, link(id))
        steps.lootChat(text, name)
    end
    function steps.lootChat(text, sender)
        sim.fireEvent("CHAT_MSG_LOOT", text, sender or "", "", "", sender or "", "", 0, 0, "", 0, 1, nil, 0, false, false, false, false)
        steps.wait(.1)
    end
    function steps.itemLink(id) return link(id) end
    -- /roll of anybody: the game's own line, in the client's language.
    function steps.rolls(name, n, low, high)
        local text = G.RANDOM_ROLL_RESULT:format(name, n, low or 1, high or 100)
        sim.fireEvent("CHAT_MSG_SYSTEM", text, "", "", "", "", "", 0, 0, "", 0, 1, nil, 0, false, false, false, false)
        steps.wait(.1)
    end
    -- I hand one item to a raid mate through the trade window.
    function steps.tradeAway(name, id)
        local old = { G.UnitName, G.C_Item.GetItemCount, G.GetTradePlayerItemLink }
        local left = 1
        G.UnitName = function(unit) if unit == "NPC" then return name:match("^(%S+) (.+)$") end return old[1](unit) end
        G.C_Item.GetItemCount = function(item) return item == id and left or 0 end
        G.GetTradePlayerItemLink = function(slot) return slot == 1 and link(id) or nil end
        sim.fireEvent("TRADE_SHOW") sim.fireEvent("TRADE_PLAYER_ITEM_CHANGED", 1) sim.fireEvent("TRADE_ACCEPT_UPDATE", 1, 1)
        left = 0
        sim.fireEvent("TRADE_CLOSED")
        steps.wait(1.5)
        G.UnitName, G.C_Item.GetItemCount, G.GetTradePlayerItemLink = old[1], old[2], old[3]
    end
    -- A raid packet of the loot protocol, as a raid mate's addon sends it.
    function steps.raidPacket(sender, body, channel)
        sim.fireEvent("CHAT_MSG_ADDON", "FWL1", "L:" .. body, channel or "RAID", sender, "")
        steps.wait(.1)
    end
    -- A vote packet: { {id, copy, answer 1-4 (5 auto pass), p or nil, gear1, gear2}, ... } of the boss's stamp.
    function steps.voteFrom(sender, stamp, list)
        local F, out = steps.addon(), {}
        for _, v in ipairs(list) do
            out[#out + 1] = F.encode(v[1], 4) .. F.encode(v[2] or 1, 1) .. F.encode((v[3] or 4) * 4 + (v[4] or 0), 1)
                .. F.encode(v[5] or 0, 4) .. F.encode(v[6] or 0, 4)
        end
        steps.raidPacket(sender, "V:" .. stamp .. ":" .. table.concat(out))
    end
    -- The leader's "start" packet: ids in order, copies numbered per id. mask: 0-3 (1 Upgrade, 2 Offspec).
    function steps.startFrom(sender, stamp, ids, mask)
        local F, out, seen = steps.addon(), {}, {}
        for _, id in ipairs(ids) do
            seen[id] = (seen[id] or 0) + 1
            out[#out + 1] = F.encode(id, 4) .. F.encode(seen[id], 1)
        end
        steps.raidPacket(sender, "P:" .. stamp .. ":" .. (mask or 3) .. table.concat(out))
    end
    -- Text of the raid packets sent so far, without the "L:".
    function steps.sentRaid(kind)
        local out = {}
        for _, m in ipairs(world.sent) do
            if m.prefix == "FWL1" and (not kind or m.text:sub(3, 3) == kind) then out[#out + 1] = m.text:sub(3) end
        end
        return out
    end
    -- The server's clock jumps ahead by so many seconds, one second of game time passing.
    function steps.later(seconds) world.offset = world.offset + seconds steps.wait(1) end
    -- A guild roster and an event around now, saved as mine or as `owner`'s. Returns the event's key.
    function steps.raidEvent(raid, opts)
        opts = opts or {}
        local F = steps.addon()
        local g, now, owner = F.guild, G.GetServerTime(), opts.owner or world.me
        local rid, id = opts.roster or owner .. ":r" .. (opts.n or 1), owner .. ":e" .. (opts.n or 1)
        local roster = { owner = owner, core = opts.core or { owner }, bench = {}, size = opts.size or 10, name = opts.name or "Core " .. (opts.n or 1), team = opts.team }
        local invites = {}
        for _, n in ipairs(opts.invites or roster.core) do invites[n] = "RDD" end
        local ev = { owner = owner, roster = rid, raid = raid, size = roster.size, title = opts.title or raid .. " " .. (opts.n or 1),
            startTs = now + (opts.from or -600), endTs = now + (opts.to or 10800), invites = invites }
        if owner == world.me then
            g.put("ROSTERS", rid, roster, "ROSTER_UPD")
            g.put("EVENTS", id, ev, "EVENT_CREATE")
        else
            steps.record(owner, "ROSTERS", rid, roster, "ROSTER_UPD")
            steps.record(owner, "EVENTS", id, ev, "EVENT_CREATE")
        end
        steps.wait(1)
        return id
    end
end)
