local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov", "Elena Roguelyn" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER", "ROGUE" }
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2, CL[i]) end
local a, b, c = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3])
S.tick(30)
local ev = S.eventBy(a, "Night", { invites = N })
local g = S.raid(N, N[1], N[1])
S.enter("Barrow Deeps")
-- 17966 and 18291: a bag and a recipe, everybody may Need them.
local plain = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id)
    if id == 17966 then return id, "Container", "Bag", "INVTYPE_BAG", 1, 1, 0 end
    if id == 18291 then return id, "Recipe", "Schematic", "INVTYPE_NON_EQUIP_IGNORE", 1, 9, 3 end
    return plain(id)
end
local function roster() return S.as(a, a.F.bonus.current) end
S.as(a, function() local id = a.F.bonus.current() a.F.bonus.add(N[2], 15, id) a.F.bonus.add(N[3], -10, id) end)
S.tick(30)
S.kill(3001, "Chillhowl", 4711) S.open(a, { 17966, 18291 }) S.tick(1) S.start(a) S.tick(2)
local function ready(x) return S.as(x, x.F.bonus.ready, x.name) end
S.check("RS36-1", ready(b) == 15 and ready(c) == -10, "raiders know their balance when the cards open (" .. tostring(ready(b)) .. ", " .. tostring(ready(c)) .. ")")
local function vote(x, i, n, use) local boss = S.boss(x) return S.as(x, x.F.Loot.vote, boss, boss.drops[i], n, nil, use) end
local function row(i, x) return S.boss(a).drops[i].rows[x.name] end
vote(b, 1, 1, true) S.tick(1)
S.check("RS36-2", row(1, b).use == true, "the tick travels with the vote")
vote(b, 2, 1, true) S.tick(1)
S.check("RS36-3", row(2, b).use == true and not row(1, b).use, "ticking the second item takes it off the first")
vote(c, 1, 1) vote(c, 2, 1) S.tick(1)
S.roll(a, 1) S.tick(2)
S.check("RS36-4", not row(1, b).bonus and row(1, c).bonus == -10, "the first roll takes the penalty, not the unticked points")
S.check("RS36-5", S.boss(b).drops[1].rows[N[3]].bonus == -10 and ready(c) == 0, "the raiders see it and the penalty is gone")
S.roll(a, 2) S.tick(2)
S.check("RS36-6", row(2, b).bonus == 15 and not row(2, c).bonus and ready(b) == 0, "the ticked item takes the points, once")
C_Item.GetItemInfoInstant = plain
