-- The roll closes the answers; the leader may restart the vote, and spent bonuses come back.
local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER" }
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2, CL[i]) end
local a, b, c, d = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3]), S.client(N[4], CL[4])
local said = {}
C_ChatInfo.SendChatMessage = function(text, ch) said[#said + 1] = ch .. " " .. text end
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
S.as(a, function() a.F.bonus.add(N[2], -40, id) a.F.bonus.add(N[3], 20, id) end)
S.tick(30)
S.kill(3001, "Chillhowl", 4711) S.open(a, { 17966 }) S.tick(1) S.start(a) S.tick(2)
local function vote(x, n, use) local boss = S.boss(x) return S.as(x, x.F.Loot.vote, boss, boss.drops[1], n, nil, use) end
local function drop(x) return S.boss(x).drops[1] end
local function row(x, who) return drop(x).rows[who.name] end
local function balance(x, who) return S.as(x, x.F.bonus.balance, who.name, id) end
vote(b, 4) vote(c, 1, true) vote(d, 2) S.tick(1)
-- D changes the answer at the very moment of the roll: its packet is still on the way.
S.drop = function(from, to, tag, t) return from == N[4] and to == N[1] and tag == "FWL1" and t:find("^L:[VN]") end
vote(d, 1) S.tick(1)
S.drop = nil
S.check("RS37-1", row(b, d).answer == 1 and row(a, d).answer == 2, "the last answer reached the raid, not the leader")
S.roll(a, 1) S.tick(1)
local same = true
for _, x in ipairs({ b, c, d }) do for _, w in ipairs({ a, b, c, d }) do same = same and row(x, w).answer == row(a, w).answer and row(x, w).roll == row(a, w).roll end end
S.check("RS37-2", same and row(d, d).answer == 2, "everybody shows the answers the roll counted")
S.check("RS37-3", balance(a, c) == 0 and balance(a, b) == -40, "Need spent its points, Pass kept the penalty")
S.check("RS37-4", not vote(b, 1) and not vote(c, 4) and row(a, b).answer == 4 and row(a, c).answer == 1, "nobody can answer after the roll")
S.tick(30)
S.check("RS37-5", row(a, d).answer == 2 and row(b, d).answer == 2, "repeats change nothing")
-- Restart.
S.check("RS37-6", not S.as(b, b.F.Loot.restart, S.boss(b), drop(b)), "only the leader restarts")
S.as(a, a.F.Loot.restart, S.boss(a), drop(a)) S.tick(2)
local open = true
for _, x in ipairs({ a, b, c, d }) do open = open and not drop(x).rolled and drop(x).round == 1 and not row(x, c).roll and not row(x, c).bonus end
S.check("RS37-7", open and row(b, c).answer == 1 and row(b, c).use, "rolls are gone everywhere, answers and ticks stay")
S.tick(25)
S.check("RS37-8", balance(a, c) == 20 and balance(c, c) == 20, "the points are back, for the raider too: " .. balance(c, c))
S.check("RS37-9", #said == 1 and said[1]:find("^RAID Vote restarted"), "one line in the raid chat")
S.check("RS37-10", vote(b, 1) and vote(c, 4), "answers are open again") S.tick(1)
S.roll(a, 1) S.tick(25)
S.check("RS37-11", balance(a, b) == 0 and balance(a, c) == 20 and row(b, b).bonus == -40 and row(b, c).answer == 4, "the second roll counts anew")
-- A lost restart is repaired by itself; a third round keeps the journal right.
S.drop = function(from, to, tag, t) return to == N[3] and tag == "FWL1" and t:find("^L:X") end
S.as(a, a.F.Loot.restart, S.boss(a), drop(a)) S.tick(2) S.drop = nil
S.check("RS37-12", drop(c).round == 1, "C missed it")
S.tick(30)
S.check("RS37-13", drop(c).round == 2 and not drop(c).rolled and balance(a, b) == -40, "and has it within 30 s")
S.roll(a, 1) S.tick(25)
S.check("RS37-14", balance(a, b) == 0 and balance(c, b) == 0 and drop(c).rows[N[2]].roll == row(a, b).roll, "three rounds, one penalty taken")
S.loot(N[2], 17966) S.tick(2)
S.check("RS37-15", not S.as(a, a.F.Loot.restart, S.boss(a), drop(a)), "not after the award")
-- A Master Looter without rights on the roster cannot return points, so may not restart.
S.as(a, a.F.bonus.add, N[3], 5, id) S.tick(20)
g.master = N[2] S.changed(g)
S.kill(3002, "Elder Tangleclaw", 4711) S.open(b, { 17966 }) S.tick(1) S.start(b) S.tick(2)
vote(c, 1, true) S.tick(1) S.roll(b, 1) S.tick(2)
local ok, why = S.as(b, b.F.Loot.canRestart, S.boss(b), drop(b))
S.check("RS37-16", row(b, c).bonus == 25 and not ok and why ~= nil, "a looter without rights is told why")
C_Item.GetItemInfoInstant = plain
