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

-- A second boss: the highest answer spends, the rest keep; then the raid leader's switches.
S.as(a, function() local id = a.F.bonus.current() a.F.bonus.add(N[2], 8, id) a.F.bonus.add(N[3], 9, id) end)
S.tick(30)
C_Item.GetItemInfoInstant = function(id)
    if id == 17966 then return id, "Container", "Bag", "INVTYPE_BAG", 1, 1, 0 end
    if id == 18291 then return id, "Recipe", "Schematic", "INVTYPE_NON_EQUIP_IGNORE", 1, 9, 3 end
    return plain(id)
end
S.kill(3002, "Elder Tangleclaw", 4711) S.open(a, { 17966, 18291 }) S.tick(1) S.start(a) S.tick(2)
vote(b, 1, 2, true) vote(c, 1, 1) S.tick(1)
S.roll(a, 1) S.tick(2)
S.check("RS36-7", not row(1, b).bonus and not row(1, b).use and ready(b) == 8, "a ticked Upgrade below a Need keeps the points")
S.check("RS36-8", not S.boss(b).drops[1].rows[N[2]].use, "and the raider's tick comes off")
vote(b, 2, 2, true) vote(c, 2, 3, true) S.tick(1)
S.roll(a, 2) S.tick(2)
S.check("RS36-9", row(2, b).bonus == 8 and not row(2, c).bonus and ready(b) == 0 and ready(c) == 9, "with no Need the Upgrade spends, the Offspec does not")
local function off(x, name) return S.as(x, x.F.bonus.off, name) end
S.as(a, a.F.bonus.setOff, N[3], true) S.tick(3)
S.check("RS36-10", off(b, N[3]) and off(c, N[3]) and not off(c, N[2]), "a player's switch reaches the raid")
S.as(a, a.F.bonus.setOff, "*", true) S.tick(3)
S.check("RS36-11", off(c) and off(b), "so does the switch for everybody")
S.as(c, c.F.bonus.reset)
S.tick(10) S.kill(3003, "Well of Sorrow", 4711) S.open(a, { 17966 }) S.tick(1) S.start(a) S.tick(3)
S.check("RS36-12", off(c) and off(c, N[3]), "who lost them gets them again with the next vote")
vote(c, 1, 1, true) S.tick(1) S.roll(a, 1) S.tick(2)
S.check("RS36-13", row(1, c).bonus == 9 and ready(c) == 0, "switched off: chosen points are spent all the same")
S.as(a, a.F.bonus.setOff, "*", false) S.as(a, a.F.bonus.setOff, N[3], false) S.tick(3)
-- The same answer: only the better wishlist priority can win, so only it spends.
S.as(a, function() local id = a.F.bonus.current() a.F.bonus.add(N[2], 12, id) a.F.bonus.add(N[3], -16, id) end)
for x, p in pairs({ [b] = 2, [c] = 3 }) do
    x.F.db[x.name].wishlist[279493] = { p = p }
    S.as(x, x.F.changed)
end
S.tick(40) S.kill(3004, "Chillhowl Again", 4711) S.open(a, { 279493, 279493 }) S.tick(1) S.start(a) S.tick(3)
vote(b, 1, 2, true) vote(c, 1, 2) S.tick(1)
local before = ready(c)
S.check("RS36-17", before < 0, "C starts with a penalty (" .. tostring(before) .. ")")
S.roll(a, 1) S.tick(2)
S.check("RS36-15", row(1, b).bonus == 12 and not row(1, c).bonus and ready(c) == before, "P2 spends, P3 in the same answer keeps the penalty")
-- A row unticked by the roller.
vote(b, 2, 4) vote(c, 2, 2) S.tick(1)
S.as(a, a.F.bonus.skip, S.boss(a).drops[2], N[3], true)
S.roll(a, 2) S.tick(2)
S.check("RS36-16", not row(2, c).bonus and ready(c) == before, "an unticked row spends nothing")
S.leave(g, N[3]) S.tick(3)
S.check("RS36-14", not off(c) and not off(c, N[3]), "leaving the raid forgets them")
C_Item.GetItemInfoInstant = plain
