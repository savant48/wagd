-- The event during a raid: leadership passed on, lockdown, unfinished loot, losses.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, R1, X, Y = "Lena Leaderson", "Bohdan Ownerenko", "Petro Raiderchuk", "Olha Raiderova"
local RL = "Raid Leader"
local raid = { L, R1, X, Y }
local both = { { L, 2, role = RL }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } }
local raider = { { L, 2 }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 } } -- L leads without a role
local B1, B2, B3 = "Chillhowl", "Khalith the Dreadspinner", "Elder Tangleclaw"
local function night(people, owner, opts)
    local w = E.world({ people = people })
    w.l, w.r = w[L], w[R1]
    opts = opts or {} opts.invites = opts.invites or raid
    w.ev = S.eventBy(w[owner], "Night", opts)
    w.g = S.raid(raid, L)
    S.enter(BD)
    return w
end
local function has(run, ...)
    if not run then return false end
    local set = {} for _, b in ipairs(run.bosses) do set[b.name] = true end
    for _, n in ipairs({ ... }) do if not set[n] then return false end end
    return true
end
local function show(id, w, text, ...) local run, t = E.seen(w, w.ev) S.check(id, has(run, ...), text .. " → " .. t) return run end

do local w = night(raider, R1)
    S.lead(w.g, R1) E.boss(w.r, 1, B1, 4711, X)
    S.lead(w.g, L) E.boss(w.l, 2, B2, 4711, Y)
    show("RS12-1", w, "РЛ-власник передав лідерство звичайному гравцю", B1, B2)
    S.lead(w.g, R1) E.boss(w.r, 3, B3, 4711, Y)
    show("RS12-2", w, "…і забрав назад", B1, B2, B3)
end
do local w = night(both, R1)
    S.lead(w.g, R1) E.boss(w.r, 1, B1, 4711, X)
    S.lead(w.g, L) E.boss(w.l, 2, B2, 4711, Y)
    show("RS12-3", w, "РЛ-власник передав лідерство іншому РЛу (без складів)", B1, B2)
    S.lead(w.g, R1) E.boss(w.r, 3, B3, 4711, Y)
    show("RS12-4", w, "…і забрав назад: бос, якого роздав інший РЛ, на івенті", B1, B2, B3)
end
do local w = night(raider, R1)
    S.lead(w.g, R1) S.kill(1, B1, 4711) S.open(w.r, { 279493, 278555 }) S.tick(1) S.start(w.r) S.tick(2) S.loot(X, 279493)
    S.lead(w.g, L) S.tick(1) S.loot(Y, 278555) S.tick(30)
    show("RS12-5", w, "лідерство передано посеред роздачі, річ 2 віддано вже за нового лідера", B1)
end
do local w = night(raider, R1)
    w.l.locked = true
    E.boss(w.l, 1, B1, 4711, X)
    local during = E.seen(w, w.ev)
    w.l.locked = false S.event(w.l, "ADDON_RESTRICTION_STATE_CHANGED") S.tick(15)
    show("RS12-6", w, "лідер-Raider у локдауні на роздачі, потім локдаун знято (під час: " .. (during and "є" or "немає") .. ")", B1)
end
do local w = night(raider, R1)
    w.l.locked = true E.boss(w.l, 1, B1, 4711, X)
    S.reload(w.l) w.l.locked = false S.event(w.l, "ADDON_RESTRICTION_STATE_CHANGED") S.tick(30)
    show("RS12-7", w, "лідер-Raider: локдаун, /reload, локдаун знято", B1)
end
do local w = night(both, L)
    w.l.locked = true E.boss(w.l, 1, B1, 4711, X)
    S.reload(w.l) w.l.locked = false S.event(w.l, "ADDON_RESTRICTION_STATE_CHANGED") S.event(w.l, "GUILD_ROSTER_UPDATE") S.tick(30)
    show("RS12-8", w, "лідер-РЛ: локдаун, /reload, локдаун знято", B1)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.open(w.l, { 279493 }) S.tick(1) S.start(w.l) S.tick(2)
    S.kill(2, B2, 4711) S.loot(X, 279493) S.tick(5)
    S.open(w.l, { 279496 }) S.tick(1) S.loot(Y, 279496) S.tick(30)
    show("RS12-9", w, "лут боса 1 віддано вже після смерті боса 2", B1, B2)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.open(w.l, { 279493, 278555 }) S.tick(1) S.loot(X, 279493) S.tick(5)
    E.boss(w.l, 2, B2, 4711, Y, { 279496 })
    show("RS12-10", w, "одну річ боса 1 ніхто не взяв, Finish не натиснуто, вбито боса 2", B1, B2)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.open(w.l, { 279493, 278555 }) S.tick(1) S.loot(X, 279493) S.tick(5)
    local before = E.seen(w, w.ev) S.finish(w.l) S.tick(10)
    local run = show("RS12-11", w, "річ ніхто не взяв, натиснуто Finish Distribution (до того: " .. (before and "є" or "немає") .. ")", B1)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.open(w.l, { 279493 }) S.tick(1) S.start(w.l) S.tick(2)
    S.exit({ w.l }) S.enter(BD, { w.l }) S.as(w.l, RequestRaidInfo) S.tick(3)
    S.loot(X, 279493) S.tick(20)
    show("RS12-12", w, "лідер вийшов з інстансу (дух, портал) посеред роздачі, повернувся й віддав", B1)
    E.boss(w.l, 2, B2, 4711, Y, { 279496 })
    show("RS12-13", w, "…після наступного боса", B1, B2)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.open(w.l, { 279493 }) S.tick(1) S.start(w.l) S.tick(2)
    S.reload(w.l) S.tick(5) S.loot(X, 279493) S.tick(20)
    show("RS12-14", w, "/reload лідера посеред роздачі", B1)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.tick(5) E.boss(w.l, 2, B2, 4711, Y, { 279496 })
    show("RS12-15", w, "з боса 1 нічого відстежуваного не впало (лише золото, рецепт)", B1, B2)
end
do local w = night(both, L)
    S.kill(1, B1, 4711) S.loot(X, 279493) S.tick(3) S.loot(Y, 278555) S.tick(30)
    local run, t = E.seen(w, w.ev)
    S.check("RS12-16", run and #run.bosses[1].drops == 2, "труп обшукав інший (лут із чату), веде РЛ: обидві речі на івенті → " .. t)
end
do local w = night(raider, R1)
    S.kill(1, B1, 4711) S.loot(X, 279493) S.tick(3) S.loot(Y, 278555) S.tick(30)
    local run, t = E.seen(w, w.ev)
    S.check("RS12-17", run and #run.bosses[1].drops == 2, "те саме, веде Raider: обидві речі на івенті → " .. t)
end
do local w = night(raider, R1)
    E.boss(w.l, 1, B1, 4711, X)
    -- Every packet to the raid leaders' clients is lost while boss 2 is reported (loading screen).
    S.drop = function(from, to) return from == L and to == R1 end
    E.boss(w.l, 2, B2, 4711, Y)
    S.drop = nil S.tick(60)
    show("RS12-18", w, "LOOT_FINAL останнього боса загубився (РЛ на екрані завантаження)", B1, B2)
    E.boss(w.l, 3, B3, 4711, Y)
    show("RS12-19", w, "…після наступного боса", B1, B2, B3)
end
do -- An officer with rights on the same event comes late and takes over with a log of one boss.
    local w = E.world({ people = both }) w.l, w.r = w[L], w[R1]
    local tmp = S.eventBy(w.l, "Roster", { invites = raid, from = -900000, to = -800000 })
    local rid = w.gm.F.guild.db.EVENTS[tmp].roster
    w.ev = S.as(w.r, w.r.F.guild.id)
    S.role(w.gm, w.r, "Officer")
    S.put(w.r, "EVENTS", w.ev, { owner = R1, roster = rid, raid = BD, size = 10, title = "Two hands", startTs = GetServerTime() - 60,
        endTs = GetServerTime() + 9000, invites = { [L] = "RDD", [R1] = "RDD", [X] = "RDD" } }, "EVENT_CREATE") S.tick(3)
    local g = S.raid({ L, X, Y }, L) S.enter(BD)
    S.open(w.l, { 278992 }) S.tick(1) S.loot(X, 278992) S.tick(60)
    E.boss(w.l, 1, B1, 4711, X)
    g.members[4] = R1 w.r.group = g S.changed(g) S.enter(BD, { w.r })
    S.lead(g, R1) E.boss(w.r, 2, B2, 4711, Y)
    show("RS12-20", w, "офіцер перейняв рейд із коротшою історією: старі боси лишилися", "Trash", B1, B2)
    S.exit({ w.r }) S.enter(BD, { w.r }) S.as(w.r, RequestRaidInfo) S.tick(3) -- closes the current boss, so trash starts its own entry
    S.open(w.r, { 279511 }) S.tick(1) S.loot(Y, 279511) S.tick(10)
    local run, t = E.seen(w, w.ev)
    local kept = {} for _, b in ipairs(run and run.bosses or {}) do for _, d in ipairs(b.drops) do kept[d.id] = true end end
    S.check("RS12-21", kept[278992] and kept[279511], "два записи з однаковою назвою (Trash) від двох лідерів не затирають один одного → " .. t)
end
do local w = night(both, L, { invites = { L, X, Y } })
    E.boss(w.l, 1, B1, 4711, X)
    local rows = w.gm.F.guild.db.EVENTS["l:" .. w.ev].run
    local before = rows and rows.bosses[1].drops[1].winner
    S.check("RS12-22", before == X, "отримувач видно гільдії")
    S.role(w.gm, w.l, "Raider") S.tick(3)
    E.boss(w.l, 2, B2, 4711, Y)
    show("RS12-23", w, "у РЛа-власника посеред рейду забрали роль; у рейді є інший РЛ (R1)", B1, B2)
end
