-- The leader is an RL with the addon; which event gets the loot.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, R1, X, Y = "Lena Leaderson", "Bohdan Ownerenko", "Petro Raiderchuk", "Olha Raiderova"
local RL = "Raid Leader"
local raid = { L, X, Y }
local people = { { L, 2, role = RL }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }
local function night(o)
    local w = E.world({ people = people, teams = o and o.teams })
    w.l = w[L]
    return w
end
local function go(w, name, map) S.raid({ unpack(raid) }, L) S.enter(name or BD, nil, map) end

do local w = night() go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    local n = 0 for k in pairs(w.gm.F.guild.db.EVENTS) do n = n + 1 end
    local ran = select(2, S.boss(w.l))
    S.check("RS11-1", n == 0 and ran.bosses[1].distributed and ran.lockID == "0-4711", "немає івенту: історія лише в лідера, у гільдію нічого не пішло")
    -- The event is made after the kill, still the same evening.
    local ev = S.eventBy(w.l, "Late", { invites = raid, from = -3600 })
    S.tick(60)
    S.check("RS11-2", E.seen(w, ev), "івент створено після вбивства: лут підхоплено сам собою")
    S.event(w.l, "PLAYER_ENTERING_WORLD", false, true) S.tick(60)
    local late = E.seen(w, ev)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    local run, text = E.seen(w, ev)
    S.check("RS11-3", late or run and #run.bosses == 2, "…після наступного боса на івенті є обидва: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid }) local b = S.eventBy(w.l, "B", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    local choice = w.l.F.guild.lootChoice
    S.check("RS11-4", choice and #choice.list == 2 and not E.seen(w, a) and not E.seen(w, b), "два однаково підхожі івенти: аддон просить вибрати")
    S.as(w.l, w.l.F.guild.chooseEvent, b) S.tick(30)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y, { 279496 })
    local run = E.seen(w, b)
    S.check("RS11-4a", run and #run.bosses == 2 and not E.seen(w, a) and not w.l.F.guild.lootChoice, "…після вибору цей і наступні боси йдуть туди")
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid }) local b = S.eventBy(w.l, "B", { invites = { L, "Hanna Elsewhere", "Ivan Elsewhere" } })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.check("RS11-5", E.seen(w, a) and not E.seen(w, b), "два івенти РЛа, але рейд складається з людей першого")
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid }) local b = S.eventBy(w[R1], "B", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.check("RS11-6", E.seen(w, a) and not E.seen(w, b), "два івенти різних власників: береться івент лідера")
end
do local w = night()
    local a = S.eventBy(w.l, "Hyjal", { invites = raid, raid = "Hyjal Summit" })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.check("RS11-7", not E.seen(w, a), "івент на інший рейд лут не отримує")
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid })
    go(w, "The Barrow Deeps") E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.check("RS11-8", E.seen(w, a), "гра називає рейд інакше (The Barrow Deeps): лут усе одно на івенті")
end
-- As the game has it (client data 1.60.1.71619): map 3052, encounter 3485; then a client in another language.
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid })
    go(w, "The Barrow Deeps", 3052) E.boss(w.l, 3485, "Torment of the Sayaad", 4711, X)
    local run, text = E.seen(w, a)
    S.check("RS11-8a", run and run.raid == BD and run.bosses[1].name == "Ravus and Darlissa", "справжні назви з гри стають назвами каталогу: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid })
    go(w, "Die Grabhügeltiefen", 3052) E.boss(w.l, 3491, "Frostheuler", 4711, X)
    local run, text = E.seen(w, a)
    S.check("RS11-8b", run and run.bosses[1].name == "Chillhowl", "клієнт іншою мовою: рейд і бос упізнані за номерами: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid, from = 1200 })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    local before = E.seen(w, a)
    S.tick(1300)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    local run, text = E.seen(w, a)
    S.check("RS11-9", before, "перший бос за 20 хв до початку івенту: лут одразу на івенті")
    S.check("RS11-10", run and #run.bosses == 2, "…і доїжджає з наступним босом: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "A", { invites = raid, from = -3600, to = 600 })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.tick(600 + 2000)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    local run, text = E.seen(w, a)
    S.check("RS11-11", run and #run.bosses == 2, "рейд затягнувся на 35 хв після кінця івенту: " .. text)
end
do local w = night()
    -- 22:00-01:30 around a real midnight of the test's time zone.
    local t = os.date("*t", GetServerTime()) local mid = os.time({ year = t.year, month = t.month, day = t.day + 1, hour = 0 })
    S.tick(1) local jump = mid - GetServerTime() - 600
    S.now = S.now + jump S.tick(20)
    local a = S.eventBy(w.l, "Midnight", { invites = raid, from = -7200, to = 5400 })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.tick(1200)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    local run, text = E.seen(w, a)
    S.check("RS11-12", run and #run.bosses == 2 and os.date("%d", run.bosses[1].at) ~= os.date("%d", run.bosses[2].at), "через північ: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "Night 1", { invites = raid, to = 7200 })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X) E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    S.exit() S.now = S.now + 86400 S.tick(30)
    local b = S.eventBy(w.l, "Night 2", { invites = raid, to = 7200 })
    S.enter(BD) S.as(w.l, RequestRaidInfo) S.tick(3)
    E.boss(w.l, 3003, "Elder Tangleclaw", 4711, X)
    local ra, ta = E.seen(w, a) local rb, tb = E.seen(w, b)
    S.check("RS11-13", ra and #ra.bosses == 2, "один КД на два вечори, вечір 1: " .. ta)
    S.check("RS11-14", rb and #rb.bosses == 1, "один КД на два вечори, вечір 2 має лише свого боса: " .. tb)
end
do local w = night()
    local a = S.eventBy(w.l, "Two locks", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.exit() S.tick(5) w.l.saved = nil S.enter(BD)
    E.boss(w.l, 3001, "Chillhowl", 4999, Y)
    local run, text = E.seen(w, a)
    local locks = {} for _, r in pairs(w.l.F.Loot.history) do locks[#locks + 1] = r.lockID end
    S.check("RS11-15", #locks == 2, "новий КД того ж вечора: у лідера два окремі записи")
    S.leave(w.l.group, L) S.tick(200)
    local other for k, v in pairs(w.gm.F.guild.db.EVENTS) do if v.auto then other = k end end
    local second, t2 = nil, "немає" if other then second, t2 = E.seen(w, other) end
    S.check("RS11-16", run and #run.bosses == 1 and second and #second.bosses == 1, "…на івенті лише перший КД, другий має свій автоматичний: " .. text .. " | " .. t2)
end
do local w = night()
    local a = S.eventBy(w.l, "Gone", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.as(w.l, w.l.F.guild.delete, "EVENTS", a) S.tick(5)
    S.check("RS11-17", w.gm.F.guild.db.EVENTS[a].deleted and not S.history(w.gm, a), "івент видалено посеред рейду: історія івенту зникла разом із ним")
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y, { 279496 })
    S.check("RS11-18", not S.history(w.gm, a) and #S.boss(w.l).drops == 1, "…наступний бос не воскрешає видалений івент")
    local b = S.eventBy(w.l, "Again", { invites = raid })
    E.boss(w.l, 3003, "Elder Tangleclaw", 4711, X)
    local run, text = E.seen(w, b)
    S.check("RS11-19", run and #run.bosses == 3, "…новий івент замість нього збирає всіх босів КД: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "Edit", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    local ev = S.deep(w.l.F.guild.db.EVENTS[a]) ev.title, ev.endTs = "Edited", ev.endTs + 1800
    S.put(w.l, "EVENTS", a, ev, "EVENT_UPD") S.tick(3)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    local run, text = E.seen(w, a)
    S.check("RS11-20", run and #run.bosses == 2 and w.gm.F.guild.db.EVENTS[a].title == "Edited", "редагування посеред рейду: " .. text)
end
-- Teams.
do local w = night({ teams = true })
    local a = S.eventBy(w.l, "Mine for all", { invites = raid, team = w["Team A"], evTeam = "guild" })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.check("RS11-21", E.seen(w, a), "team=guild, івент самого лідера")
end
do local w = night({ teams = true })
    local a = S.eventBy(w[R1], "Other team", { invites = raid, team = w["Team A"] })
    go(w) E.boss(w.l, 3001, "Chillhowl", 4711, X)
    S.check("RS11-22", not E.seen(w, a), "івент чужого складу, власника в рейді немає: лут не чіпляється")
end
-- The lockout ID.
do local w = night()
    local a = S.eventBy(w.l, "No ID", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", nil, X)
    S.check("RS11-23", not E.seen(w, a), "ID КД ще невідомий: на івент нічого не пішло")
    for _, c in ipairs({ w.l, w[X] }) do c.saved = { { name = BD, id = 4711, map = 1 } } end
    S.as(w.l, RequestRaidInfo) S.tick(5)
    local run, text = E.seen(w, a)
    S.check("RS11-24", run and #run.bosses == 1, "ID прийшов пізніше: лут доїхав: " .. text)
end
do local w = night()
    local a = S.eventBy(w.l, "ID after exit", { invites = raid })
    go(w) E.boss(w.l, 3001, "Chillhowl", nil, X)
    S.exit()
    w.l.saved = { { name = BD, id = 4711, map = 1 } }
    S.as(w.l, RequestRaidInfo) S.tick(5) S.enter(BD) S.as(w.l, RequestRaidInfo) S.tick(5)
    E.boss(w.l, 3002, "Khalith the Dreadspinner", 4711, Y)
    local run, text = E.seen(w, a)
    local n = 0 for _ in pairs(w.l.F.Loot.history) do n = n + 1 end
    S.check("RS11-25", run and #run.bosses == 2 and n == 1, "вийшов до появи ID, повернувся: " .. text .. "; записів у лідера " .. n)
end
for i, size in ipairs({ 20, 40 }) do local w = night()
    local name = size == 20 and "Hyjal Summit" or "Onyxia's Lair"
    local a = S.eventBy(w.l, name, { invites = raid, raid = name, size = size })
    go(w, name, 2) w.l.instance.diff = 9
    S.kill(3010, size == 20 and "Bandalar" or "Onyxia", nil)
    w.l.saved = { { name = name, id = 77, map = 2, diff = 9 } } S.as(w.l, RequestRaidInfo) S.tick(2)
    S.open(w.l, { 278496 }) S.loot(X, 278496) S.tick(30)
    local run, text = E.seen(w, a)
    S.check("RS11-" .. (25 + i), run and #run.bosses == 1, name .. " на " .. size .. ", складність 9: " .. text)
end
