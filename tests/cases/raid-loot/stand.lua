-- A stand of several addon clients for the raid loot: each has its own SavedVariables, frames, timers,
-- instance and lockouts; groups, guild and the network are shared and can lose packets.
-- Run by run.py after the frame stubs of ../../smoke.lua. See README.md.
local S = { clients = {}, byName = {}, guild = {}, now = 1000, log = {}, lost = 0 }
STAND = S
local addonName = "RaidManagerForever"
local current -- the client whose code runs

local function deep(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k, v in pairs(t) do r[deep(k)] = deep(v) end
    return r
end
S.deep = deep
-- Runs fn as one client: its globals (SavedVariables) go in and out with it.
function S.as(c, fn, ...)
    local back = current
    if back then back.db = RaidManagerForeverDB end
    current, RaidManagerForeverDB = c, c.db
    local r = { pcall(fn, ...) }
    c.db = RaidManagerForeverDB
    current = back
    if back then RaidManagerForeverDB = back.db end
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2, table.maxn(r))
end
local function me() return current end

-- Clock and timers. S.tick(seconds) runs both for everyone.
local queue = {}
function GetTime() return S.now end
function GetServerTime() return 1800000000 + math.floor(S.now) end
C_Timer = {
    After = function(d, fn) queue[#queue + 1] = { at = S.now + d, fn = fn, c = current } end,
    NewTicker = function(d, fn)
        local t = { at = S.now + d, every = d, fn = fn, c = current }
        t.Cancel = function() t.dead = true end
        queue[#queue + 1] = t
        return t
    end,
}
function S.tick(seconds)
    local stop = S.now + seconds
    while S.now < stop - 1e-6 do
        S.now = S.now + .25
        local due, keep = {}, {}
        for _, t in ipairs(queue) do
            if not t.dead and not t.c.gone then if t.at <= S.now then due[#due + 1] = t else keep[#keep + 1] = t end end
        end
        queue = keep
        for _, t in ipairs(due) do
            -- Fast tickers (the sender's 0.04 s) run as often as in the game.
            local n = t.every and math.max(1, math.floor(.25 / t.every)) or 1
            for _ = 1, n do if not t.dead and not t.c.gone then S.as(t.c, t.fn) end end
            if t.every and not t.dead then t.at = S.now + t.every queue[#queue + 1] = t end
        end
    end
end

-- The guild. S.member(name, rank, class): rank 0 GM, 1 Officer, 2 Raider.
local rankNames = { "Guild Master", "Officer", "Raider", "Team A", "Team B" }
function S.member(name, rank, class) S.guild[#S.guild + 1] = { name = name, rank = rank, class = class or "MAGE", online = true } end
local function inGuild(n) for _, m in ipairs(S.guild) do if m.name == n then return m end end end
function GetGuildInfo() if inGuild(me().name) then return "Alpha", "", 0 end end
function IsInGuild() return inGuild(me().name) ~= nil end
function UnitFactionGroup() return "Horde" end
function GetNumGuildMembers() return #S.guild, #S.guild, #S.guild end
function GetGuildRosterInfo(i)
    local m = S.guild[i]
    if m then return m.name, rankNames[m.rank + 1], m.rank, 60, nil, nil, nil, nil, m.online, nil, m.class end
end
function GuildControlGetNumRanks() return #rankNames end
function GuildControlGetRankName(i) return rankNames[i] end

-- Raid groups: { members = {names}, leader = name, master = name }.
local function group() return me().group end
local function nameOf(unit)
    if unit == "player" then return me().name end
    if unit == "NPC" then return me().trading end
    local i = type(unit) == "string" and tonumber(unit:match("^raid(%d+)$") or "")
    return i and group() and group().members[i]
end
local function classOf(n)
    local m = inGuild(n)
    return m and m.class or S.byName[n] and S.byName[n].class or "MAGE"
end
function UnitName(u) local n = nameOf(u) if n then return n:match("^(%S+) (.+)$") end end
function UnitClass(u) local c = classOf(nameOf(u) or me().name) return c, c, 1 end
function UnitGUID(u) return nameOf(u) and "guid" .. nameOf(u) end
function UnitIsGroupLeader(u) return group() ~= nil and nameOf(u) == group().leader end
function UnitIsConnected(u) local c = S.byName[nameOf(u)] return not (c and c.gone) and not (group().offline or {})[nameOf(u)] end
function UnitIsUnit(a, b) return nameOf(a) == nameOf(b) end
function IsInRaid(cat) return group() ~= nil and cat ~= 2 end
function IsInGroup(cat) return group() ~= nil and cat ~= 2 end
function GetNumGroupMembers() return group() and #group().members or 0 end
function GetNumSubgroupMembers() return 0 end
function CanInspect() return false end
function GetInventoryItemID(_, slot) return 100 + slot end
C_Container = { GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end, GetContainerItemID = function() end }

-- Instance, lockout and corpse of the running client.
function IsInInstance() return me().instance ~= nil, me().instance and "raid" or "none" end
function GetInstanceInfo()
    local i = me().instance
    if i then return i.name, "raid", i.diff or 0, "", 10, 0, false, i.map or 1 end
    return "Azeroth", "none", 0, "", 0, 0, false, 0
end
function RequestRaidInfo() C_Timer.After(.5, function() S.event(me(), "UPDATE_INSTANCE_INFO") end) end
function GetNumSavedInstances() return me().saved and #me().saved or 0 end
function GetSavedInstanceInfo(n)
    local s = me().saved[n]
    return s.name, s.id, s.reset or 200000, s.diff or 0, true, false, s.high or 0, true, 10, "", 1, 0, false, s.map or 1
end
local function link(id) return (id >= 900000 and id < 900010 and "|cff1eff00" or "|cffa335ee") .. "|Hitem:" .. id .. "::::::::60:::::|h[Gear " .. id .. "]|h|r" end
S.link = link
function GetNumLootItems() return me().corpse and #me().corpse or 0 end
function GetLootSlotLink(i) local id = me().corpse and me().corpse[i] return id and link(id) or nil end
function GetLootSourceInfo(i) return me().corpse and me().corpse[i] and me().corpseID end
function IsMasterLooter() return group() ~= nil and group().master == me().name end
Enum = Enum or {}
Enum.LootMethod = { Masterlooter = 2, Group = 3 }
C_PartyInfo = { GetLootMethod = function()
    if not group() or not group().master then return 3 end
    for i, n in ipairs(group().members) do if n == group().master then return 2, nil, i end end
    return 2
end }
-- Bags matter only for trades: S.trade(from, to, id, cancelled).
C_Item.GetItemCount = function(id) return (me().bags or {})[id] or 0 end
function GetTradePlayerItemLink(slot) return slot == 1 and me().offers and link(me().offers) or nil end
function GetMasterLootCandidate(slot, i) return me().corpse and me().corpse[slot] and group().members[i] or nil end
function GiveMasterLoot(slot, i) S.given = { slot = slot, id = me().corpse[slot], to = group().members[i] } end
local oldInstant = C_Item.GetItemInfoInstant
-- 900000 and up: plain leather chests from trash (not in the catalog).
C_Item.GetItemInfoInstant = function(id)
    if id >= 900000 then return id, "Armor", "Leather", "INVTYPE_CHEST", 123, 4, 2 end
    return oldInstant(id)
end

-- The network. Packets are copied. S.drop(from, to, tag, text, channel) returning true loses one.
local packets = {}
local function pass(x) return x end
C_EncodingUtil = {
    -- S.pad: filler per packet, so that long records travel in many parts.
    SerializeCBOR = function(p) packets[#packets + 1] = deep(p) return #packets .. "Z" .. ("A"):rep(S.pad and S.pad(p) or 0) end,
    DeserializeCBOR = function(x) return deep(packets[tonumber(x:match("^%d+"))]) end,
    CompressString = pass, DecompressString = pass, EncodeBase64 = pass, DecodeBase64 = pass,
}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return 0 end,
    InChatMessagingLockdown = function() return me().locked and true or false end,
    SendAddonMessage = function(tag, text, ch, to)
        local from = me()
        assert(#text <= 255, "too long")
        if from.locked then return 11 end
        S.log[#S.log + 1] = { from = from.name, tag = tag, text = text, channel = ch, to = to, at = S.now }
        for _, c in ipairs(S.clients) do
            local reach = c ~= from and not c.gone and (to and c.name == to
                or ch == "GUILD" and inGuild(c.name) and inGuild(from.name)
                or ch == "RAID" and c.group and c.group == from.group)
            if reach and S.drop and S.drop(from.name, c.name, tag, text, ch) then reach, S.lost = false, S.lost + 1 end
            -- The game hides addon messages from a client under lockdown.
            if reach and not c.locked then S.event(c, "CHAT_MSG_ADDON", tag, text, ch, from.name) end
        end
        return 0
    end,
}

function S.event(c, name, ...)
    if c.gone then return end
    S.as(c, function(...)
        for i = c.from, c.to do
            local f = S.frames[i]
            if f.scripts.OnEvent and f.events and f.events[name] then f.scripts.OnEvent(f, name, ...) end
        end
    end, ...)
end
local function boot(c)
    local F = {}
    c.F, c.from = F, #S.frames + 1
    S.as(c, function()
        local root = c.old and S.release or addonName
        for file in io.lines(root .. "/" .. addonName .. ".toc") do
            file = file:gsub("\r", "")
            if file:match("%.lua$") then assert(loadfile(root .. "/" .. file))(addonName, F) end
        end
        c.to = #S.frames
    end)
    -- Frames made later (windows) carry no game events the loot needs.
    S.event(c, "PLAYER_LOGIN")
    S.event(c, "PLAYER_ENTERING_WORLD", true, false)
    return c
end
-- A logged-in client. Returns { name, F (the addon's table), db, group, instance, saved, corpse, locked }.
-- old: runs the released version from S.release (see run.py) instead of the working copy.
function S.client(name, class, old)
    local c = { name = name, class = class, old = old, db = { language = "en", settings = {} } }
    S.clients[#S.clients + 1], S.byName[name] = c, c
    return boot(c)
end
-- /reload, or logging in again: only SavedVariables stay.
function S.reload(c)
    if not c.gone then S.event(c, "PLAYER_LOGOUT") end
    for _, t in ipairs(queue) do if t.c == c then t.dead = true end end
    c.db, c.gone = deep(c.db), nil
    return boot(c)
end
function S.logout(c) S.event(c, "PLAYER_LOGOUT") c.gone = true end

-- Game actions. `who`: a list of clients, all in the group by default.
local function crowd(who, g)
    if who then return who end
    local out = {}
    for _, c in ipairs(S.clients) do if c.group and (not g or c.group == g) then out[#out + 1] = c end end
    return out
end
-- Without a given Master Looter the leader is one, also after S.lead. Group Loot: g.master = nil.
function S.raid(names, leader, master)
    local g = { members = names, leader = leader or names[1], master = master or leader or names[1], follows = not master }
    for _, n in ipairs(names) do if S.byName[n] then S.byName[n].group = g end end
    for _, c in ipairs(crowd(nil, g)) do S.event(c, "GROUP_ROSTER_UPDATE") end
    return g
end
function S.changed(g) for _, c in ipairs(crowd(nil, g)) do S.event(c, "GROUP_ROSTER_UPDATE") end end
function S.lead(g, name)
    g.leader = name
    if g.follows then g.master = name end
    for _, c in ipairs(crowd(nil, g)) do S.event(c, "PARTY_LEADER_CHANGED") S.event(c, "GROUP_ROSTER_UPDATE") end
end
function S.leave(g, name)
    for i, n in ipairs(g.members) do if n == name then table.remove(g.members, i) end end
    if S.byName[name] then S.byName[name].group = nil S.event(S.byName[name], "GROUP_ROSTER_UPDATE") end
    S.changed(g)
end
function S.enter(raid, who, map)
    for _, c in ipairs(crowd(who)) do
        c.instance = { name = raid, map = map or 1 }
        S.event(c, "PLAYER_ENTERING_WORLD", false, false)
    end
    S.tick(1)
end
function S.exit(who)
    for _, c in ipairs(crowd(who)) do c.instance = nil S.event(c, "PLAYER_ENTERING_WORLD", false, false) end
    S.tick(1)
end
-- A boss dies: everyone gets both events, then the lockout `id` (nil: none listed yet).
function S.kill(id, name, lock, who)
    S.killed = id
    for _, c in ipairs(crowd(who)) do
        if lock and c.instance then c.saved = { { name = c.instance.name, id = lock, map = c.instance.map } } end
        S.event(c, "ENCOUNTER_END", id, name, 0, 10, 1)
        S.event(c, "BOSS_KILL", id, name)
    end
    S.tick(1)
end
-- corpse: whose loot it is; the latest boss killed by default.
function S.open(c, items, corpse) c.corpse, c.corpseID = items, "Creature-" .. (corpse or S.killed or 1) S.event(c, "LOOT_OPENED", false) end
-- "<name> receives loot" in everyone's chat; the slot empties for whoever has the corpse open.
function S.loot(name, id, who)
    for _, c in ipairs(crowd(who)) do
        for i, item in ipairs(c.corpse or {}) do
            if item == id then c.corpse[i] = false S.event(c, "LOOT_SLOT_CLEARED", i) break end
        end
        local text = name == c.name and "You receive loot: " .. link(id) or name .. " receives loot: " .. link(id) .. "."
        S.event(c, "CHAT_MSG_LOOT", text, name)
    end
end
function S.trade(from, to, id, cancelled)
    from.bags = from.bags or {} from.bags[id] = math.max(1, from.bags[id] or 0)
    from.trading, from.offers = to, id
    S.event(from, "TRADE_SHOW") S.event(from, "TRADE_PLAYER_ITEM_CHANGED", 1) S.event(from, "TRADE_ACCEPT_UPDATE", 1, 1)
    if not cancelled then from.bags[id] = from.bags[id] - 1 end
    S.event(from, "TRADE_CLOSED") from.trading, from.offers = nil, nil
    S.tick(2)
end
function S.chat(text, sender, who) for _, c in ipairs(crowd(who)) do S.event(c, "CHAT_MSG_LOOT", text, sender or "") end end
-- GlobalStrings of build 1.60.1.
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s", "You receive loot: %sx%d"
LOOT_ITEM, LOOT_ITEM_MULTIPLE = "%s receives loot: %s.", "%s receives loot: %sx%d."

-- /roll: the whole group reads the line, except those whose chat is shut. S.dice: the next number.
RANDOM_ROLL_RESULT = "%s rolls %d (%d-%d)"
function S.say(name, roll, low, high)
    local text = RANDOM_ROLL_RESULT:format(name, roll, low or 1, high or 100)
    for _, c in ipairs(crowd()) do if not c.locked then S.event(c, "CHAT_MSG_SYSTEM", text) end end
end
function RandomRoll(low, high) S.say(me().name, S.dice or math.random(low, high), low, high) end

-- Loot actions of a client, on its current boss.
function S.boss(c) local r = c.F.Loot.run return r and r.bosses[#r.bosses], r end
function S.start(c, d) S.as(c, c.F.Loot.start, S.boss(c), d) end
function S.vote(c, i, n, note) local b = S.boss(c) return S.as(c, c.F.Loot.vote, b, b.drops[i], n, note) end
function S.roll(c, i) local b = S.boss(c) S.as(c, c.F.Loot.roll, b, b.drops[i]) end
-- Guild records.
function S.put(c, ...) return S.as(c, c.F.guild.put, ...) end
function S.role(by, who, role) S.put(by, "ROSTERS", "@" .. who.name, { role = role }, "ROSTER_UPD") S.tick(3) end
-- A roster and an event around now. opts: invites (names), from, to (seconds), team, evTeam, raid, size.
function S.eventBy(c, title, opts)
    opts = opts or {}
    local rid, id = S.as(c, c.F.guild.id), S.as(c, c.F.guild.id)
    local core = opts.invites or { c.name }
    local invites = {}
    for _, n in ipairs(core) do invites[n] = "RDD" end
    assert(S.put(c, "ROSTERS", rid, { owner = c.name, core = core, bench = {}, size = opts.size or 10, name = title, team = opts.team }, "ROSTER_UPD"), "roster refused")
    assert(S.put(c, "EVENTS", id, { owner = c.name, roster = rid, raid = opts.raid or "Barrow Deeps", size = opts.size or 10, title = title,
        startTs = GetServerTime() + (opts.from or -60), endTs = GetServerTime() + (opts.to or 10800), invites = invites, team = opts.evTeam }, "EVENT_CREATE"), "event refused")
    S.tick(3)
    return id
end
-- The loot history an event has in a client's guild data.
-- Waits first: the log leaves 20 s after the last item.
function S.history(c, event) S.tick(22) local l = c.F.guild.db.EVENTS["l:" .. event] return l and l.run, l end

-- Results. ok: the behaviour is as it should be. A false one is a finding, not a crash of the stand.
S.results = {}
function S.check(id, ok, text)
    S.results[#S.results + 1] = { id = id, ok = ok and true or false, text = text }
    print((ok and "  ok   " or "  FAIL ") .. id .. "  " .. text)
end
