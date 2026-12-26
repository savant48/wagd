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
-- P that did not arrive, V before P, a late client, /reload in the middle.
fresh({ N[1], N[2], N[3], N[4] })
kill("Chillhowl", { X, Y })
S.drop = function(from, to, tag, t) return to == N[3] and tag == "FWL1" and t:sub(3, 3) == "P" end
S.start(a) S.tick(1) S.drop = nil
S.vote(b, 1, 2) S.tick(60)
S.check("RS21-1", #S.boss(c).drops == 2 and S.boss(c).drops[1] and S.boss(c).drops[1].started ~= nil, "a raider whose P was lost gets the vote within 60 s")
S.as(a, a.F.Loot.start, S.boss(a)) S.tick(1)
S.check("RS21-2", S.boss(c).drops[1] ~= nil, "the leader can press Start again for the one who missed it")
-- reload of a raider mid-vote
S.vote(b, 2, 3) S.tick(1)
S.reload(b) b.saved = b.saved S.tick(3)
local bb = S.boss(b)
S.check("RS21-3", bb and not bb.closed and bb.drops[1] and bb.drops[1].rows[N[2]].answer == 2, "a raider's /reload keeps the vote and his answers")
S.check("RS21-4", S.vote(b, 1, 3) == true, "and he can change the answer")
S.tick(1)
S.check("RS21-5", S.boss(a).drops[1].rows[N[2]].answer == 3, "which reaches the leader")
-- somebody votes while b loads
S.logout(b) S.vote(d, 1, 2) S.tick(2) S.reload(b) S.tick(30)
S.check("RS21-6", S.boss(b).drops[1].rows[N[4]].answer == 2, "votes sent during my loading screen are caught up")
-- leader reload
S.reload(a) S.tick(3)
local A = S.boss(a)
S.check("RS21-7", A and A.drops[1].started and A.drops[1].rows[N[4]].answer == 2 and S.as(a, a.F.Loot.leader, A), "the leader's /reload keeps drops and answers")
S.open(a, { X, Y }) S.tick(1)
S.check("RS21-8", #S.boss(a).drops == 2, "reopening the corpse after /reload adds no duplicates")
S.roll(a, 1) S.tick(1)
S.check("RS21-9", S.boss(d).drops[1].rolled ~= nil, "and the roll works after it")
-- a latecomer: the addon starts during the vote
e.group = nil
g.members[#g.members + 1] = N[5] e.group = g S.changed(g)
e.instance = { name = "Barrow Deeps", map = 1 } S.event(e, "PLAYER_ENTERING_WORLD", false, false) S.tick(20)
S.check("RS21-10", S.boss(e) and #S.boss(e).drops > 0, "somebody who joined after Start sees the vote")
S.check("RS21-11", S.boss(a).drops[2].rows[N[5]] ~= nil, "and has a row in the leader's table")
kill("Khalith the Dreadspinner", { 279496 }) S.start(a) S.tick(1)
S.check("RS21-12", S.boss(e).drops[1] and S.boss(e).drops[1].started ~= nil, "the next boss works for him")
