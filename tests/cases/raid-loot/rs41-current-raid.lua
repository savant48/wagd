-- /rmf loot shows only the raid that goes on; past raids, with their corrections, are in the calendar.
local N = { "Anna Leaderson", "Boris Officerenko", "Clara Priestova", "Denis Hunterov" }
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2) end
local a, b, c, d = S.client(N[1]), S.client(N[2]), S.client(N[3]), S.client(N[4])
S.tick(30)
local X, Y = 279493, 279496
local BD = "Barrow Deeps"
local ev = S.eventBy(a, "Night", { invites = N })
local g = S.raid({ unpack(N) }, N[1], N[1]) S.enter(BD)
local function hide(x) S.as(x, x.F.Loot.hideTable) end
local function shown(x)
    local L = x.F.Loot
    S.as(x, L.open)
    local list = {}
    if L.visible() and L.view then for _, q in ipairs(S.as(x, L.tonight, L.view)) do list[#list + 1] = q.name end end
    return L.visible(), L.view, table.concat(list, ","), L.boss and L.boss.name
end
-- Denis is far away and hears nothing of the first boss's receipts.
S.kill(3001, "Chillhowl", 4711) S.open(a, { X, X }) S.start(a) S.tick(2)
S.drop = function(_, to) return to == N[4] end
S.loot(N[2], X, { a, b, c }) S.tick(4) S.loot(N[3], X, { a, b, c }) S.tick(4) S.drop = nil
S.kill(3002, "Khalith the Dreadspinner", 4711) S.open(a, { Y }) S.start(a) S.tick(2) S.loot(N[2], Y) S.tick(40)
S.as(a, function() local q = S.byName[N[1]].F.guild.db.EVENTS["l:" .. ev].run.bosses[2] a.F.guild.correctLoot(ev, q, q.drops[1], N[4]) end)
S.tick(30)
local h = S.history(d, ev)
S.check("RS41-1", h.bosses[1].drops[1].winner == N[2] and h.bosses[1].drops[2].winner == N[3] and h.bosses[2].drops[1].winner == N[4],
    "the calendar of a player who missed receipts has every recipient and the correction")
local _, run, list = shown(d)
S.check("RS41-2", list == "Chillhowl,Khalith the Dreadspinner", "during the raid the table has both bosses (" .. list .. ")")
-- Out for a moment, the same people
hide(d) S.exit({ d })
local _, v = shown(d)
S.check("RS41-3", v == run, "outside for a moment: the same raid")
S.enter(BD, { d })
-- /reload
S.reload(d) S.tick(5)
_, v, list = shown(d)
S.check("RS41-4", list == "Chillhowl,Khalith the Dreadspinner", "/reload changes nothing (" .. list .. ")")
-- What waits for its owner stays, also after another boss
S.kill(3003, "Elder Tangleclaw", 4711) S.open(a, { 279497 }) S.tick(2)
S.kill(3004, "Well of Sorrow", 4711) S.open(a, { 279495 }) S.tick(2)
_, v, list = shown(a)
S.check("RS41-5", list:find("Elder Tangleclaw", 1, true) and S.as(a, a.F.Loot.live, v.bosses[3]), "an item not given on an earlier boss can still be given")
S.loot(N[3], 279497) S.loot(N[3], 279495) S.tick(4)
-- The table is open when the raid ends
shown(d) S.leave(g, N[4]) S.tick(1)
S.check("RS41-6", not d.F.Loot.visible(), "leaving the raid closes the table")
S.check("RS41-7", not shown(d), "and it does not open outside a raid")
-- The next day under the same lockout
S.exit() for _, n in ipairs({ N[3], N[2], N[1] }) do S.leave(g, n) end
S.now = S.now + 20 * 3600
g = S.raid({ unpack(N) }, N[1], N[1]) S.enter(BD)
_, v, list = shown(d)
S.check("RS41-8", v and v.lockID == "0-4711" and list == "" and not d.F.Loot.boss, "the next day of the lockout starts empty (" .. list .. ")")
S.kill(3005, "Amethrax", 4711) S.open(a, { 279494 }) S.tick(2)
_, v, list = shown(d)
S.check("RS41-9", list == "Amethrax" and #v.bosses == 5, "then only that evening's boss; the record keeps all five (" .. list .. ", " .. #v.bosses .. ")")
S.loot(N[2], 279494) S.tick(40)
-- A week later: a new lockout
S.exit() for _, n in ipairs({ N[4], N[3], N[2], N[1] }) do S.leave(g, n) end
S.now = S.now + 7 * 86400
for _, x in ipairs({ a, b, c, d }) do x.saved = {} end
g = S.raid({ unpack(N) }, N[1], N[1]) S.enter(BD)
local open
open, v, list = shown(d)
S.check("RS41-10", open and not v and list == "", "a new raid before its first kill: no loot of the last one")
S.kill(3001, "Chillhowl", 4999) S.tick(2)
S.check("RS41-11", d.F.Loot.view and d.F.Loot.view.lockID == "0-4999" and d.F.Loot.boss.name == "Chillhowl", "the open table follows to the first kill")
-- Straight on to another raid with the table open
S.exit() S.enter("Hyjal Summit", nil, 2981)
S.check("RS41-12", d.F.Loot.visible() and not d.F.Loot.view, "another raid the same evening: the open table leaves the first one")
