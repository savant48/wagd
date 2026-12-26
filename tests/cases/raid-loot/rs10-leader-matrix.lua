-- Who leads the raid x whose event it is. The guild (GM outside the raid) must see the loot on the event.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, R1, R2, X, Y = "Lena Leaderson", "Bohdan Ownerenko", "Vira Secondova", "Petro Raiderchuk", "Olha Raiderova"
local RL = "Raid Leader"
local function case(id, text, o)
    local w = E.world(o)
    local evs = {}
    for i, e in ipairs(o.events or {}) do evs[i] = S.eventBy(w[e.by], "E" .. i, { invites = e.invites or o.raid, team = e.team and w[e.team], evTeam = e.evTeam }) end
    if o.after then o.after(w) end
    S.raid(o.raid, o.leader or L)
    S.enter(BD)
    if o.offline then w[o.offline].gone = true end
    E.boss(w[o.leader or L], 3001, "Chillhowl", 4711, X)
    local got = {}
    for i, ev in ipairs(evs) do got[i] = E.seen(w, ev) ~= nil end
    local want = o.want
    local ok = true
    for i = 1, #evs do if got[i] ~= (want == i) then ok = false end end
    local s = {}
    for i = 1, #evs do s[i] = "E" .. i .. "=" .. (got[i] and "так" or "ні") end
    S.check(id, ok, text .. " → " .. table.concat(s, " "))
end
local raid = { L, R1, X, Y }
case("RS10-1", "веде РЛ, івент свій", { people = { { L, 2, role = RL }, { R1, 2 }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = L } }, want = 1 })
case("RS10-2", "веде офіцер, івент РЛа, що в рейді; складів немає", { people = { { L, 1 }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = R1 } }, want = 1 })
case("RS10-3", "веде інший РЛ, власник івенту в рейді; складів немає", { people = { { L, 2, role = RL }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = R1 } }, want = 1 })
case("RS10-4", "веде ГМ (перса GM у рейді), івент РЛа; складів немає", { people = { { L, 0 }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = R1 } }, want = 1 })
case("RS10-5", "веде звичайний Raider, РЛ-власник у рейді", { people = { { L, 2 }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = R1 } }, want = 1 })
case("RS10-6", "веде Raider, у рейді два РЛи, івент має лише другий за абеткою", { people = { { L, 2 }, { R1, 2, role = RL }, { R2, 2, role = RL }, { X, 2 } }, raid = { L, R1, R2, X }, events = { { by = R2 } }, want = 1 })
case("RS10-7", "веде Raider, у рейді два РЛи, обидва мають івент на цей час: рівні, вирішує людина", { people = { { L, 2 }, { R1, 2, role = RL }, { R2, 2, role = RL }, { X, 2 } }, raid = { L, R1, R2, X }, events = { { by = R1 }, { by = R2 } }, want = 0 })
case("RS10-8", "веде Raider, жодного РЛа в рейді, івент офіцера поза рейдом", { people = { { L, 2 }, { R1, 1 }, { X, 2 }, { Y, 2 } }, raid = { L, X, Y }, events = { { by = R1 } }, want = 1 })
case("RS10-9", "веде Raider, РЛ-власник офлайн у рейді, другий офіцер онлайн", { people = { { L, 2 }, { R1, 2, role = RL }, { R2, 1 }, { X, 2 } }, raid = { L, R1, R2, X }, events = { { by = R1 } }, offline = R1, want = 1 })
case("RS10-10", "веде Raider, перший за абеткою РЛ без аддона, власник другий", { people = { { L, 2 }, { "Alla Noaddon", 2, role = RL, addon = false }, { R1, 2, role = RL }, { X, 2 } }, raid = { L, "Alla Noaddon", R1, X }, events = { { by = R1 } }, want = 1 })
case("RS10-11", "веде Raider, РЛ у рейді, але івент створив офіцер поза рейдом", { people = { { L, 2 }, { R1, 2, role = RL }, { R2, 1 }, { X, 2 } }, raid = { L, R1, X }, events = { { by = R2 } }, want = 1 })
case("RS10-12", "лідер без аддона, РЛ-власник у рейді", { people = { { L, 2, addon = false }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = R1 } }, want = 1 })
case("RS10-13", "лідер не з гільдії (з аддоном), РЛ-власник у рейді", { people = { { L, 2, stranger = true }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }, raid = raid, events = { { by = R1 } }, want = 1 })
-- With teams (ranks Team A / Team B).
local function t(rl) return { { L, 3, role = rl and RL }, { R1, 3, role = RL }, { R2, 4, role = RL }, { X, 3 }, { Y, 3 } } end
case("RS10-15", "склади: веде РЛ складу A, івент іншого РЛа складу A", { teams = true, people = t(true), raid = raid, events = { { by = R1, team = "Team A" } }, want = 1 })
case("RS10-16", "склади: веде РЛ складу A, івент РЛа для всієї гільдії (team=guild)", { teams = true, people = t(true), raid = raid, events = { { by = R1, team = "Team A", evTeam = "guild" } }, want = 1 })
case("RS10-17", "склади: веде Raider складу A, івент РЛа складу A", { teams = true, people = t(false), raid = raid, events = { { by = R1, team = "Team A" } }, want = 1 })
case("RS10-18", "склади: веде РЛ складу A, івенти РЛів A і B одночасно", { teams = true, people = t(true), raid = { L, R1, R2, X }, events = { { by = R1, team = "Team A" }, { by = R2, team = "Team B" } }, want = 1 })
case("RS10-19", "склади: веде Raider складу A, івенти РЛів A і B, обидва власники в рейді", { teams = true, people = t(false), raid = { L, R1, R2, X }, events = { { by = R1, team = "Team A" }, { by = R2, team = "Team B" } }, want = 1 })
-- The other event is another raid's: its list holds nobody of this one.
local others = { "Hanna Elsewhere", "Ivan Elsewhere", "Jana Elsewhere" }
case("RS10-20", "веде Raider, два івенти одночасно, але в списку другого немає нікого з рейду", { people = { { L, 2 }, { R1, 2, role = RL }, { R2, 2, role = RL }, { X, 2 } },
    raid = { L, R1, R2, X }, events = { { by = R1 }, { by = R2, invites = others } }, want = 1 })
-- The event belongs to the officer who made it, the roster to the leading RL.
do
    local w = E.world({ people = { { L, 2, role = RL }, { R1, 1 }, { X, 2 } } })
    local own = S.eventBy(w[L], "Roster of the leader", { invites = { L, X }, from = -900000, to = -800000 })
    local rid = w.gm.F.guild.db.EVENTS[own].roster
    local ev = S.as(w[R1], w[R1].F.guild.id)
    S.put(w[R1], "EVENTS", ev, { owner = R1, roster = rid, raid = BD, size = 10, title = "By officer", startTs = GetServerTime() - 60,
        endTs = GetServerTime() + 9000, invites = { [L] = "RDD", [X] = "RDD" } }, "EVENT_CREATE")
    S.tick(3)
    S.raid({ L, X }, L) S.enter(BD) E.boss(w[L], 3001, "Chillhowl", 4711, X)
    S.check("RS10-14", E.seen(w, ev), "веде РЛ, івент на його ростер створив офіцер")
end
