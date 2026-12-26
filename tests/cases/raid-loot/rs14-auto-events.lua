-- After the raid: automatic events, a second evening of the same Raid ID, logs from players without rights.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, R1, X, Y, Z = "Lena Leaderson", "Bohdan Ownerenko", "Petro Raiderchuk", "Olha Raiderova", "Taras Zelenko"
local RL = "Raid Leader"
local function autos(c) local out = {} for k, v in pairs(c.F.guild.db.EVENTS) do if v.auto and not v.deleted then out[#out + 1] = k end end table.sort(out) return out end
local function events(c) local n = 0 for k, v in pairs(c.F.guild.db.EVENTS) do if v.startTs and not v.deleted then n = n + 1 end end return n end
local function disband(g) for i = #g.members, 1, -1 do S.leave(g, g.members[i]) end end
local function loot(c, id) return S.as(c, c.F.guild.eventLoot, id) end
local raid = { L, X, Y, Z }

-- An RL leads, no event at all.
do
    local w = E.world({ people = { { L, 2, role = RL }, { R1, 1 }, { X, 2 }, { Y, 2 }, { Z, 2 } } })
    local all = { L, R1, X, Y, Z }
    local g = S.raid({ unpack(all) }, L) S.enter("The Barrow Deeps", nil, 3052)
    E.boss(w[L], 3491, "Chillhowl", 4711, X) E.boss(w[L], 3489, "Khalith the Dreadspinner", 4711, Y, { 279496 })
    S.tick(120)
    S.check("RS14-1", #autos(w.gm) == 0, "рейд триває: автоматичного івенту ще немає")
    disband(g) S.tick(240)
    local ids = autos(w.gm)
    local run, text = nil, "немає" if ids[1] then run, text = E.seen(w, ids[1]) end
    S.check("RS14-2", #ids == 1 and run and #run.bosses == 2 and w.gm.F.guild.db.EVENTS[ids[1]].raid == BD, "рейд розійшовся: один автоматичний івент з обома босами (" .. #ids .. "): " .. text)
    local v = S.as(w.gm, w.gm.F.guild.view)
    local shown for _, e in ipairs(v.events) do if e.id == ids[1] then shown = e end end
    S.check("RS14-3", shown and shown.auto and #shown.sign == 5, "у календарі він видимий без ростера, у списку ті, хто був (" .. (shown and #shown.sign or 0) .. ")")
    -- Three days later the same Raid ID goes on.
    S.now = S.now + 3 * 86400 S.tick(20)
    g = S.raid({ unpack(all) }, L) S.enter("The Barrow Deeps", nil, 3052) S.as(w[L], RequestRaidInfo) S.tick(3)
    E.boss(w[L], 3486, "Elder Tangleclaw", 4711, X, { 279497 })
    disband(g) S.tick(240)
    ids = autos(w.gm)
    local n = {} for _, id in ipairs(ids) do n[#n + 1] = #loot(w.gm, id).bosses end table.sort(n)
    S.check("RS14-4", #ids == 2 and n[1] == 1 and n[2] == 2, "інший вечір того самого ID: окремий івент лише з новим босом (" .. table.concat(n, "+") .. ")")
    -- The officer deletes one: it does not come back.
    S.as(w.gm, w.gm.F.guild.delete, "EVENTS", ids[2]) S.tick(5)
    S.reload(w[L]) S.tick(260)
    S.check("RS14-5", #autos(w.gm) == 1 and #autos(w[L]) == 1, "видалений автоматичний івент не повертається (" .. #autos(w.gm) .. ")")
end
-- The RL logs out inside, the event comes at the next login. Progress of two evenings counts together.
do
    local w = E.world({ people = { { L, 2, role = RL }, { X, 2 }, { Y, 2 }, { Z, 2 } } })
    local home = S.eventBy(w[L], "Old", { invites = raid, from = -900000, to = -800000 })
    local rid = w.gm.F.guild.db.EVENTS[home].roster
    local r = S.deep(w.gm.F.guild.db.ROSTERS[rid]) r.core = { L, X, Y, Z } S.put(w[L], "ROSTERS", rid, r, "ROSTER_UPD") S.tick(3)
    local g = S.raid({ unpack(raid) }, L) S.enter("The Barrow Deeps", nil, 3052)
    E.boss(w[L], 3491, "Chillhowl", 4711, X)
    S.logout(w[L]) disband(g) S.now = S.now + 7200 S.tick(5) S.reload(w[L]) S.tick(400)
    local ids = autos(w.gm)
    S.check("RS14-6", #ids == 1 and w.gm.F.guild.db.EVENTS[ids[1]].roster == rid, "РЛ вийшов із гри: івент з'явився після наступного входу, ростер упізнано (" .. #ids .. ")")
    S.now = S.now + 86400 S.tick(20)
    g = S.raid({ unpack(raid) }, L) S.enter("The Barrow Deeps", nil, 3052) S.as(w[L], RequestRaidInfo) S.tick(3)
    E.boss(w[L], 3489, "Khalith the Dreadspinner", 4711, X, { 279496 }) disband(g) S.tick(240)
    local best = S.as(w.gm, w.gm.F.guild.progress, rid)
    S.check("RS14-7", best[BD] == 2, "прогрес двох вечорів одного КД рахується разом (" .. tostring(best[BD]) .. ")")
end
-- A pickup raid: two of five are from the guild.
do
    local w = E.world({ people = { { L, 2, role = RL }, { X, 2 } } })
    local g = S.raid({ L, X, "Pug One", "Pug Two", "Pug Three" }, L) S.enter("The Barrow Deeps", nil, 3052)
    E.boss(w[L], 3491, "Chillhowl", 4711, X) disband(g) S.tick(260)
    S.check("RS14-8", #autos(w.gm) == 0, "збірна, менше половини гільдійців: автоматичного івенту немає")
end
-- Nobody with rights in the raid; the event is an officer's who stayed home.
local function players(addon)
    local w = E.world({ people = { { L, 2, addon = addon[L] }, { X, 2, addon = addon[X] }, { Y, 2, addon = addon[Y] }, { Z, 2, addon = addon[Z] } } })
    local ev = S.eventBy(w.gm, "Night", { invites = raid })
    local g = S.raid({ unpack(raid) }, L) S.enter("The Barrow Deeps", nil, 3052)
    E.boss(addon[L] ~= false and w[L] or nil, 3491, "Chillhowl", 4711, X)
    S.tick(60)
    local early = loot(w.gm, ev)
    disband(g) S.tick(420)
    local sent = 0 for k, v in pairs(w.gm.F.guild.db.EVENTS) do if v.author then sent = sent + 1 end end
    return w, ev, sent, early
end
do
    local w, ev, sent, early = players({})
    local run = loot(w[Y], ev)
    S.check("RS14-9", not early and run and #run.bosses == 1 and run.bosses[1].drops[1].winner == X, "немає ні РЛа, ні офіцера: після рейду запис є в усіх")
    S.check("RS14-10", sent == 2, "надіслали двоє, решта не повторює (" .. sent .. " із 4)")
end
do
    local w, ev, sent = players({ [L] = false, [X] = false, [Y] = false })
    local _, wait = loot(w.gm, ev)
    S.check("RS14-11", sent == 1 and not loot(w[Z], ev) and wait, "аддон лише в одного: гравцям не видно, ГМ бачить і може підтвердити")
    S.as(w.gm, w.gm.F.guild.confirmLoot, ev) S.tick(25)
    local run, still = loot(w[Z], ev)
    S.check("RS14-12", run and #run.bosses == 1 and not select(2, loot(w.gm, ev)), "після підтвердження запис видно всім")
end
-- A forged log: one player's word against another's.
do
    local w, ev = players({})
    local bad = S.deep(w[Y].F.guild.db.EVENTS["p:" .. ev .. ":" .. L] or w[Y].F.guild.db.EVENTS["p:" .. ev .. ":" .. X] or {})
    bad.author = Y bad.run.bosses[1].drops[1].winner = Y
    S.put(w[Y], "EVENTS", "p:" .. ev .. ":" .. Y, bad, "EVENT_RAID_ID_UPD") S.tick(5)
    local run = loot(w.gm, ev)
    S.check("RS14-13", run.bosses[1].drops[1].winner == X, "запис одного з іншим отримувачем нічого не змінює")
    bad.author = X
    S.check("RS14-14", not S.put(w[Y], "EVENTS", "p:" .. ev .. ":" .. X, bad, "EVENT_RAID_ID_UPD"), "за іншого гравця запис не надіслати")
end
