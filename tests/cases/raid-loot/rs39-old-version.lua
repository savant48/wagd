-- The released 1.4.31 (S.release) beside this version: rolls, Restart and returned bonuses.
local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER" }
for i, n in ipairs(N) do S.member(n, i < 3 and 0 or 2, CL[i]) end
-- A leads with this version, B is an officer with the old one, C is new, D is old.
local a, b, c, d = S.client(N[1], CL[1]), S.client(N[2], CL[2], true), S.client(N[3], CL[3]), S.client(N[4], CL[4], true)
C_ChatInfo.SendChatMessage = function() end
S.tick(30)
S.eventBy(a, "Night", { invites = N })
local g = S.raid(N, N[1], N[1])
S.enter("Barrow Deeps")
local plain = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id)
    if id == 17966 then return id, "Container", "Bag", "INVTYPE_BAG", 1, 1, 0 end
    return plain(id)
end
local id = S.as(a, a.F.bonus.current)
S.as(a, function() a.F.bonus.add(N[3], 20, id) a.F.bonus.add(N[4], 10, id) end)
S.tick(30)
local function vote(x, n, use) local boss = S.boss(x) return S.as(x, x.F.Loot.vote, boss, boss.drops[1], n, nil, use) end
local function drop(x) return S.boss(x).drops[1] end
local function row(x, who) return drop(x).rows[who.name] end
local function balances(who, n)
    for _, x in ipairs({ a, b, c, d }) do if S.as(x, x.F.bonus.balance, who.name, id) ~= n then return false end end
    return true
end
S.kill(3001, "Chillhowl", 4711) S.open(a, { 17966 }) S.tick(1) S.start(a) S.tick(2)
vote(b, 2) vote(c, 1, true) vote(d, 1, true) S.tick(1)
S.roll(a, 1) S.tick(25)
S.check("RS39-1", row(b, c).roll == row(a, c).roll and row(d, d).bonus == 10 and balances(c, 0) and balances(d, 0), "a new leader's roll reads the same everywhere")
-- The old version lets its player answer after the roll; the new ones do not take it.
vote(b, 1) S.tick(2)
S.check("RS39-2", row(a, b).answer == 2 and row(c, b).answer == 2, "a late answer of an old client changes nothing")
S.as(a, a.F.Loot.restart, S.boss(a), drop(a)) S.tick(25)
S.check("RS39-3", balances(c, 20) and balances(d, 10), "the returned points are counted by old clients too")
vote(c, 1, true) S.tick(1)
S.roll(a, 1) S.tick(25)
S.check("RS39-4", balances(c, 0) and balances(d, 0), "and the second roll spends them once")
print("  old client after the second roll: answer " .. tostring(row(a, d).answer) .. ", same roll as the leader: " .. tostring(row(d, c).roll == row(a, c).roll))
S.loot(N[3], 17966) S.tick(3)
S.check("RS39-5", drop(b).winner == N[3] and drop(d).winner == N[3], "old clients get the award")
-- The other way round: an old leader, new raiders.
g.leader, g.master = N[2], N[2] S.changed(g)
S.kill(3002, "Elder Tangleclaw", 4711) S.open(b, { 17966 }) S.tick(1) S.start(b) S.tick(2)
vote(a, 2) vote(c, 1) vote(d, 3) S.tick(1)
S.roll(b, 1) S.tick(3)
S.check("RS39-6", drop(a).rolled and row(a, c).roll == row(b, c).roll and row(c, d).answer == 3, "an old leader's roll reaches new clients")
S.check("RS39-7", not vote(c, 4), "and closes their answers")
S.loot(N[3], 17966) S.tick(3)
S.check("RS39-8", drop(a).winner == N[3] and drop(d).winner == N[3], "the award too")
