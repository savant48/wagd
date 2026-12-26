local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov", "Elena Roguelyn", "Fedir Mageson" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER", "ROGUE", "WARLOCK" }
local X, Y, Z = 279493, 278555, 278666
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2, CL[i]) end
local a, b, c, d, e, f = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3]), S.client(N[4], CL[4]), S.client(N[5], CL[5])
S.tick(30)
local ev = S.eventBy(a, "Night", { invites = { N[1], N[2], N[3], N[4], N[5] } })
local g
local function fresh(names, leader, master)
    g = S.raid(names or { N[1], N[2], N[3], N[4], N[5] }, leader or N[1], master or N[1]) g.follows = true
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
-- Leadership passes in the middle; two leaders' packets.
fresh()
kill("Chillhowl", { X, Y, Z })
S.start(a, S.boss(a).drops[1]) S.tick(1) S.vote(c, 1, 2) S.tick(1)
S.lead(g, N[2]) g.master = N[2] S.tick(1)
S.check("RS23-1", S.vote(d, 1, 2) == true, "the vote goes on") S.tick(1)
S.check("RS23-2", S.boss(b).drops[1].rows[N[3]].answer == 2 and S.boss(b).drops[1].rows[N[4]].answer == 2, "the new leader has the answers")
S.check("RS23-3", #S.boss(b).drops == 3, "the new leader knows the drops not started yet (without opening the corpse)")
S.open(b, { X, Y, Z }) S.tick(1)
S.check("RS23-4", #S.boss(b).drops == 3, "after opening the corpse he has all three, no duplicates")
S.start(b) S.tick(1)
S.check("RS23-5", #S.boss(d).drops == 3 and S.boss(d).drops[3].started ~= nil and S.boss(a).drops[3].started ~= nil, "his Start reaches everyone, the old leader too")
S.roll(b, 1) S.tick(1)
S.check("RS23-6", S.boss(a).drops[1].rolled and S.boss(e).drops[1].rolled, "his roll reaches everyone")
S.check("RS23-7", S.as(a, a.F.Loot.leader, S.boss(a)) == false, "the old leader cannot start or roll any more")
local n = #S.log S.roll(a, 2) S.tick(1)
S.check("RS23-8", not S.boss(a).drops[2].rolled, "his Roll does nothing")
S.loot(N[3], X) S.loot(N[4], Y) S.loot(N[5], Z) S.tick(6)
local h = S.history(d, ev)
S.check("RS23-9", h ~= nil, "a raider (not RL) leading at the end: the GM's event still gets the boss")
-- change of leader before anything was shared, each client with his own stamp
kill("Khalith the Dreadspinner", { 279496 }, b)
S.tick(5)
S.lead(g, N[1]) S.open(a, { 279496 }) S.tick(1) S.start(a) S.tick(1)
S.check("RS23-10", S.boss(b).drops[1].started and S.boss(c).drops[1] and #S.boss(b).drops == 1, "handing over before Start works too")
-- old leader is not in the instance/has a stale stamp: two starts by two leaders
S.lead(g, N[2]) S.open(b, { 279496 }) S.start(b) S.tick(1)
S.check("RS23-11", #S.boss(c).drops == 1, "no doubles after the second leader's Start")
