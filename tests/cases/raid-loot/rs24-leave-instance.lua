local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov", "Elena Roguelyn", "Fedir Mageson" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER", "ROGUE", "WARLOCK" }
local X, Y, Z = 279493, 278555, 278666
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2, CL[i]) end
local a, b, c, d, e, f = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3]), S.client(N[4], CL[4]), S.client(N[5], CL[5])
S.tick(30)
local ev = S.eventBy(a, "Night", { invites = { N[1], N[2], N[3], N[4], N[5] } })
local g
local function fresh(names, leader, master)
    g = S.raid(names or { N[1], N[2], N[3], N[4], N[5] }, leader or N[1], master or N[1])
    S.enter("Barrow Deeps")
end
local bossNo = 3000
local function kill(name, items, who)
    bossNo = bossNo + 1
    S.kill(bossNo, name, 4711)
    if items then S.open(who or a, items) S.tick(1) end
end
local function last(kind) for i = #S.log, 1, -1 do local m = S.log[i] if m.tag == "FWL1" and m.text:sub(3, 3) == kind then return m end end end
local function count(kind, from) local n = 0 for _, m in ipairs(S.log) do if m.tag == "FWL1" and m.text:sub(3, 3) == kind and (not from or m.from == from) then n = n + 1 end end return n end
local function inject(to, from, body, ch) S.event(to, "CHAT_MSG_ADDON", "FWL1", "L:" .. body, ch or "RAID", from) end
-- Leaving the instance or the group in the middle of a distribution: released spirit, hearthstone, summon, disconnect.
fresh()
-- 1. a raider releases and runs back
kill("Chillhowl", { X, Y, Z })
S.start(a, S.boss(a).drops[1]) S.start(a, S.boss(a).drops[2]) S.tick(1)
S.vote(b, 2, 2) S.tick(1)
S.exit({ b }) S.tick(20) S.enter("Barrow Deeps", { b }) S.tick(5)
local bb = S.boss(b)
S.check("RS24-1", bb and not bb.closed and S.as(b, b.F.Loot.canAnswer, bb, bb.drops[1]) == true, "a raider who ran back can still answer")
S.start(a, S.boss(a).drops[3]) S.tick(1)
bb = S.boss(b)
S.check("RS24-2", bb and #bb.drops == 3 and bb.drops[3].started ~= nil, "and gets the next item of the same boss")
S.loot(N[3], X) S.tick(2)
S.check("RS24-3", S.boss(b).drops[1].winner == N[3], "and his own history has who received what")
S.check("RS24-4", S.boss(a).drops[1].winner == N[3], "(the leader who stayed has it)")
S.loot(N[4], Y) S.loot(N[5], Z) S.tick(4)
S.check("RS24-5", S.history(c, ev) and #S.history(c, ev).bosses == 1, "(the event got the boss)")
-- 2. the leader leaves (wipe on trash with two items undistributed)
kill("Khalith the Dreadspinner", { 279496, 278664, 278659 })
S.start(a) S.tick(1) S.vote(b, 1, 2) S.vote(c, 2, 2) S.tick(1)
S.loot(N[2], 279496) S.tick(1)
S.exit({ a }) S.tick(30) S.enter("Barrow Deeps", { a }) S.tick(5)
local A = S.boss(a)
S.check("RS24-6", S.as(a, a.F.Loot.leader, A) == true, "the leader who ran back still leads the unfinished boss")
S.open(a, { false, 278664, 278659 }) S.tick(1)
S.roll(a, #S.boss(a).drops) S.tick(1)
S.check("RS24-7", #S.boss(a).drops == 3 and #S.boss(a).drops[1].rows and S.select == nil and #(a.F.Loot.run and a.F.Loot.run.bosses or {}) == 2, "reopening the corpse continues the same boss (bosses in the run: " .. #a.F.Loot.run.bosses .. ")")
S.check("RS24-8", S.boss(a).name == "Khalith the Dreadspinner", "under its name (now " .. S.boss(a).name .. ")")
S.check("RS24-9", S.boss(b).name == "Khalith the Dreadspinner" and S.boss(b).drops[2] and S.boss(b).drops[2].rows[N[3]].answer == 2, "raiders keep their answers")
S.start(a) S.tick(1)
S.loot(N[3], 278664) S.loot(N[4], 278659) S.tick(5)
local h = S.history(c, ev)
local found, winners = 0, 0
for _, x in ipairs(h and h.bosses or {}) do if x.name == "Khalith the Dreadspinner" then found = found + 1 for _, q in ipairs(x.drops) do if q.winner then winners = winners + 1 end end end end
S.check("RS24-10", found == 1 and winners == 3, ("the event has the boss with three winners (bosses %d, winners %d)"):format(found, winners))
-- 3. the leader leaves with everything undistributed and never reopens: items given from the bags outside
kill("Elder Tangleclaw", { 279497 }) S.start(a) S.tick(1)
S.exit() S.tick(3)
S.loot(N[2], 279497) S.tick(3)
S.check("RS24-11", (function() for _, x in ipairs(S.history(c, ev).bosses) do if x.name == "Elder Tangleclaw" then return true end end end)(), "a boss handed out outside the instance reaches the event")
S.enter("Barrow Deeps") S.tick(3)
local run = a.F.Loot.run
S.check("RS24-12", run and run.ended == nil, "the run is open again after re-entering")
S.check("RS24-13", S.as(a, a.F.Loot.leader, run.bosses[#run.bosses]) == true, "and Finish Distribution can still be pressed for the last boss")
-- 4. Start by the leader after his return: answers given before
kill("Amethrax", { 279494, 278614 }) S.start(a) S.tick(1) S.vote(b, 1, 2) S.vote(c, 1, 3) S.tick(1)
S.exit({ a }) S.tick(5) S.enter("Barrow Deeps", { a }) S.open(a, { 279494, 278614 }) S.tick(1) S.start(a) S.tick(2)
S.check("RS24-14", S.boss(a).drops[1].rows[N[2]].answer == 2, "raiders need not answer again after the leader ran back")
S.check("RS24-15", #b.F.Loot.run.bosses == #a.F.Loot.run.bosses - 0 and b.F.Loot.run.bosses[#b.F.Loot.run.bosses - 1].name ~= "Amethrax", "and the boss is not doubled in a raider's history")
