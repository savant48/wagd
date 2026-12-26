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
-- Names inside names, two copies, and quick receipts.
N[2], N[3] = "Ana Stone", "Ana Stoneward"
b = S.client(N[2], "WARRIOR") c = S.client(N[3], "PRIEST") S.member(N[2], 2, "WARRIOR") S.member(N[3], 2, "PRIEST") S.tick(20)
fresh()
local bad = 0
for i = 1, 6 do
    kill("Name " .. i, { X }) S.start(a) S.tick(1)
    S.chat(N[3] .. " receives loot: " .. S.link(X) .. ".", "") S.tick(1)
    if S.boss(a).drops[1].winner ~= N[3] then bad = bad + 1 end
    S.boss(d) 
end
local wrong = 0 for _, x in ipairs({ a, b, c, d, e }) do if S.boss(x).drops[1].winner ~= N[3] then wrong = wrong + 1 end end
S.check("RS29-1", bad == 0 and wrong == 0, ("empty sender, one name begins another: recipient right on every client (leader wrong %d of 6, clients wrong %d of 5)"):format(bad, wrong))
kill("Sender", { X }) S.start(a) S.tick(1) S.chat(N[3] .. " receives loot: " .. S.link(X) .. ".", N[3])
S.check("RS29-2", S.boss(a).drops[1].winner == N[3], "with the sender filled it is right")
-- copies
kill("Twins", { X, X }) S.start(a) S.tick(1)
S.vote(b, 1, 2) S.vote(b, 2, 4) S.tick(1)
S.check("RS29-3", S.boss(a).drops[1].rows[N[2]].answer == 2 and S.boss(a).drops[2].rows[N[2]].answer == 4, "two copies have separate answers")
S.loot(N[2], X) S.loot(N[3], X) S.tick(1)
local t = S.boss(a).drops
S.check("RS29-4", t[1].winner == N[2] and t[2].winner == N[3], "two people, two copies, within one second")
kill("Twins two", { X, X }) S.start(a) S.tick(1)
S.loot(N[2], X) S.tick(1) S.loot(N[2], X) S.tick(1)
t = S.boss(a).drops
S.check("RS29-5", t[1].winner == N[2] and t[2].winner == N[2], "both copies to one person within 2 s")
kill("Twins three", { X, X }) S.start(a) S.tick(1)
S.loot(N[2], X) S.tick(3) S.loot(N[2], X) S.tick(1) t = S.boss(a).drops
S.check("RS29-6", t[1].winner == N[2] and t[2].winner == N[2], "the same with 3 s between")
-- awarding the second copy first through Master Loot
kill("Twins four", { X, X }) S.start(a) S.tick(1)
S.as(a, a.F.Loot.give, S.boss(a), S.boss(a).drops[2], N[3]) S.tick(.5)
S.check("RS29-7", S.given and S.given.slot == 2 and S.given.to == N[3], "Give of the second copy takes its own slot")
S.loot(N[3], X) S.tick(1) t = S.boss(a).drops
S.check("RS29-8", t[2].winner == N[3] and not t[1].winner, "and marks the second copy at the leader")
S.check("RS29-9", S.boss(d).drops[2].winner == N[3] and not S.boss(d).drops[1].winner, "and at the raiders")
