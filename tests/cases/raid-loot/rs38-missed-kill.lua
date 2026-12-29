-- A raider who missed a kill while the boss before it still has loot to give: nothing mixes.
local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova" }
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or i == 2 and 1 or 2, "MAGE") end
local a, b, c = S.client(N[1]), S.client(N[2]), S.client(N[3])
S.tick(30)
local ev = S.eventBy(a, "Night", { invites = N })
S.raid(N, N[1], N[1])
S.enter("Barrow Deeps")
local function first(name) for _, r in ipairs(a.F.raids) do for _, x in ipairs(r.bosses) do if x.name == name then return x.items end end end end
local source = {}
for _, r in ipairs(a.F.raids) do for _, x in ipairs(r.bosses) do for _, i in ipairs(x.items) do source[i] = source[i] and source[i] ~= x.name and "" or x.name end end end
local function own(name, n) local out = {} for _, i in ipairs(first(name)) do if source[i] == name and i > 278000 and #out < n then out[#out + 1] = i end end return out end
local A, B = own("Chillhowl", 2), own("Elder Tangleclaw", 2)
S.kill(3001, "Chillhowl", 4711) S.open(a, { A[1], A[2] }) S.tick(8)
S.check("RS38-1", #S.boss(b).drops == 2, "the first boss is open with its loot")
local function named(x, name) for _, v in ipairs(x.F.Loot.run.bosses) do if v.name == name then return v end end end
local function clean(x)
    local one, two = named(x, "Chillhowl"), named(x, "Elder Tangleclaw")
    return one and two and #one.drops == 2 and #two.drops == 2 and one.drops[1].id == A[1] and two.drops[1].id == B[1]
end
S.tick(200)
-- B (an officer) was dead outside and did not see the second kill.
S.kill(3002, "Elder Tangleclaw", 4711, { a, c }) S.open(a, { B[1], B[2] }) S.tick(8)
S.check("RS38-2", clean(b), "the list of the second boss makes its own entry")
S.start(a) S.tick(3)
S.check("RS38-3", clean(b) and named(b, "Elder Tangleclaw").drops[1].started and not named(b, "Chillhowl").drops[1].started, "the vote opens on it")
S.loot(N[3], B[1]) S.tick(3)
S.check("RS38-4", clean(b) and named(b, "Elder Tangleclaw").drops[1].winner == N[3], "the award too")
S.tick(200)
local log = S.history(a, ev)
local ok = log ~= nil
for _, boss in ipairs(log and log.bosses or {}) do
    for _, d in ipairs(boss.drops) do ok = ok and source[d.id] == boss.name end
end
S.check("RS38-5", ok and #log.bosses == 2, "the guild's history has every item on its boss: " .. (log and #log.bosses or 0))
