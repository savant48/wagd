-- A guild raid without an event, a raid leader or an officer: the first of them who comes online makes the event.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, X, Y, Z = "Lena Leaderson", "Petro Raiderchuk", "Olha Raiderova", "Taras Zelenko"
local O, O2 = "Bohdan Officerenko", "Danylo Officerenko"
local RL = "Raid Leader"
local raid = { L, X, Y, Z }
local function autos(c) local out = {} for k, v in pairs(c.F.guild.db.EVENTS) do if v.auto and not v.deleted then out[#out + 1] = k end end table.sort(out) return out end
local function loot(c, id) return S.as(c, c.F.guild.eventLoot, id) end
local function offers(c) local n = 0 for _, v in pairs(c.F.guild.db.EVENTS) do if v.author then n = n + 1 end end return n end
local function disband(g) for i = #g.members, 1, -1 do S.leave(g, g.members[i]) end end
local function run(who, w, kills)
    local g = S.raid({ unpack(who) }, who[1]) S.enter("The Barrow Deeps", nil, 3052)
    for _, k in ipairs(kills or { { 3491, "Chillhowl", 279493 }, { 3489, "Khalith the Dreadspinner", 279496 } }) do E.boss(nil, k[1], k[2], 4711, X, { k[3] }) end
    disband(g)
end

-- Group loot, four raiders, nobody with rights is even online.
do
    local w = E.world({ people = { { L, 2 }, { X, 2 }, { Y, 2 }, { Z, 2 }, { O, 2, role = RL } } })
    S.logout(w.gm) S.logout(w[O]) S.tick(5)
    run(raid, w) S.tick(600)
    S.check("RS44-1", #autos(w[X]) == 0 and offers(w[Z]) == 2, "рядові івент не створюють, запис надіслали двоє (" .. offers(w[Z]) .. ")")
    -- Hours later the raid leader, who was not there, logs in.
    S.now = S.now + 5 * 3600 S.tick(5)
    S.reload(w[O]) S.tick(420)
    local ids = autos(w[O])
    local seen = ids[1] and loot(w[Y], ids[1])
    S.check("RS44-2", #ids == 1 and #autos(w[Y]) == 1, "РЛ, якого в рейді не було, зайшов у гру: з'явився один івент (" .. #ids .. ")")
    S.check("RS44-3", seen and #seen.bosses == 2 and seen.bosses[1].drops[1].winner == X, "рядові бачать у ньому обох босів і хто що отримав")
    local v = ids[1] and w[Y].F.guild.db.EVENTS[ids[1]]
    S.check("RS44-4", v and v.raid == BD and v.owner == O and math.abs(v.startTs - seen.bosses[1].at) < 3 * 3600, "рейд і час у календарі від самого рейду, а не від входу РЛа")
    -- The Guild Master comes later: nothing doubles.
    S.reload(w.gm) S.tick(420)
    S.check("RS44-5", #autos(w.gm) == 1 and #autos(w[Y]) == 1, "ГМ зайшов пізніше: другого івенту немає")
    -- Deleted once, gone for good.
    S.as(w.gm, w.gm.F.guild.delete, "EVENTS", ids[1]) S.tick(5)
    S.reload(w[X]) S.reload(w[O]) S.tick(420)
    S.check("RS44-6", #autos(w.gm) == 0 and #autos(w[O]) == 0 and #autos(w[X]) == 0, "видалений івент не повертається")
end
-- One addon in the raid: an officer confirms, as with a planned event.
do
    local w = E.world({ people = { { L, 2, addon = false }, { X, 2 }, { Y, 2, addon = false }, { Z, 2, addon = false } } })
    run(raid, w) S.tick(600)
    local ids = autos(w.gm)
    local mine, wait = nil, nil if ids[1] then mine, wait = loot(w.gm, ids[1]) end
    S.check("RS44-7", #ids == 1 and mine and #mine.bosses == 2 and wait and not loot(w[X], ids[1]), "аддон лише в одного: івент є, лут чекає підтвердження офіцера")
    if ids[1] then S.as(w.gm, w.gm.F.guild.confirmLoot, ids[1]) S.tick(25) end
    S.check("RS44-8", ids[1] and loot(w[X], ids[1]), "після підтвердження бачать усі")
end
-- Two officers online at once.
do
    local w = E.world({ people = { { L, 2 }, { X, 2 }, { Y, 2 }, { O, 1 }, { O2, 1 } } })
    run({ L, X, Y }, w) S.tick(900)
    S.check("RS44-9", #autos(w.gm) == 1 and #autos(w[O]) == 1 and #autos(w[X]) == 1, "ГМ і два офіцери в грі: один івент (" .. #autos(w.gm) .. ")")
end
-- A pickup raid.
do
    local w = E.world({ people = { { L, 2 }, { X, 2 } } })
    run({ L, X, "Pug One", "Pug Two", "Pug Three" }, w) S.tick(600)
    S.check("RS44-10", #autos(w.gm) == 0 and offers(w[X]) == 0, "менше половини гільдійців: нічого не надсилається й не створюється")
end
-- The event was planned while the raiders did not have it yet.
do
    local w = E.world({ people = { { L, 2 }, { X, 2 }, { Y, 2 }, { Z, 2 } } })
    S.logout(w.gm)
    run(raid, w) S.tick(600)
    local key for k, v in pairs(w[X].F.guild.db.EVENTS) do if v.author then key = v.event end end
    S.reload(w.gm)
    local ev = S.eventBy(w.gm, "Night", { invites = raid, from = -7200, to = 1800 })
    S.tick(420)
    local got = loot(w[Y], ev)
    S.check("RS44-11", key and #autos(w.gm) == 0 and got and #got.bosses == 2, "є один відповідний івент: запис іде до нього, зайвого немає")
end
-- A forged log from a member: nonsense makes no event and breaks nobody.
do
    local w = E.world({ people = { { L, 2 }, { X, 2 } } })
    local at = S.now
    local function send(name, bosses, raidName)
        S.put(w[X], "EVENTS", "p:a:0-" .. name .. ":1:" .. X, { event = "a:0-" .. name .. ":1", ts = at, author = X,
            run = { lockID = "0-" .. name, raid = raidName or BD, started = at, bosses = bosses } }, "EVENT_RAID_ID_UPD")
    end
    send("1", {}) send("2", { { name = "B", players = { [X] = "MAGE" }, drops = {} } }) send("3", { { name = "B", at = at, players = { [X] = "MAGE" }, drops = {} } }, "Nowhere")
    S.tick(300)
    S.check("RS44-12", #autos(w.gm) == 0 and pcall(S.as, w.gm, w.gm.F.guild.view), "зіпсований запис не створює івенту й не ламає календар")
end
-- The released 1.4.31 (S.release) in the same guild.
do
    local w = E.world({ people = { { L, 2 }, { X, 2, addon = false }, { Y, 2, addon = false }, { Z, 2 } } })
    w[X] = S.client(X, "MAGE", true)
    w[Y] = S.client(Y, "MAGE", true)
    S.tick(30) S.logout(w.gm) S.tick(5)
    run(raid, w) S.tick(600)
    S.check("RS44-13", offers(w[X]) == offers(w[Z]) and offers(w[X]) >= 1 and pcall(S.as, w[X], w[X].F.guild.view), "стара версія приймає запис без івенту й показує календар без помилок")
    -- Only an old client keeps the log for the officer who comes later.
    S.logout(w[L]) S.logout(w[Z]) S.reload(w.gm) S.tick(420)
    local ids = autos(w.gm)
    S.check("RS44-14", #ids == 1 and #autos(w[X]) == 1 and loot(w[X], ids[1]), "і передає його ГМу: івент бачать і старі версії")
end
