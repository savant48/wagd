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
-- The raid changes between the opened corpse and Start, or between Start and Roll.
fresh({ N[1], N[2], N[3], N[4] })
kill("Chillhowl", { X, Y })
-- N5 joins after the corpse is open; everyone's roster now has five
g.members[#g.members + 1] = N[5] e.group = g S.changed(g)
e.instance = { name = "Barrow Deeps", map = 1 } S.event(e, "PLAYER_ENTERING_WORLD", false, false) S.tick(1)
S.start(a) S.tick(2)
S.check("RS22-1", S.boss(e) and S.vote(e, 1, 2) == true, "the one who joined gets a card")
S.vote(b, 1, 2) S.tick(2)
S.check("RS22-2", (S.boss(a).drops[1].rows[N[5]] or {}).answer == 2, "his answer is in the leader's table")
S.roll(a, 1) S.tick(2)
S.check("RS22-3", S.boss(b).drops[1].rolled ~= nil, "after a join between corpse and Start the raiders see the rolls")
S.loot(N[5], X) S.tick(1)
S.check("RS22-4", S.boss(a).drops[1].winner == N[5], "an item given to him is marked as given at the leader")
-- somebody leaves between the corpse and Start
kill("Khalith the Dreadspinner", { 279496 })
S.leave(g, N[4]) S.start(a) S.tick(1) S.vote(b, 1, 2) S.tick(1)
S.roll(a, 1) S.tick(1)
S.check("RS22-5", S.boss(b).drops[1].rolled ~= nil, "after somebody left between corpse and Start the raiders see the rolls")
-- leaves after Start
kill("Elder Tangleclaw", { 279497 }) S.start(a) S.tick(1)
S.leave(g, N[5]) S.roll(a, 1) S.tick(1)
S.check("RS22-6", S.boss(b).drops[1].rolled ~= nil, "somebody leaving after Start does not break the rolls")
-- a client that has not loaded one name yet (UnitName without a surname: unit skipped)
g.members[#g.members + 1] = N[4] d.group = g S.changed(g)
kill("Well of Sorrow", { 279495 })
local real = UnitName
b.F.roster[N[4]] = nil
S.start(a) S.tick(1) S.roll(a, 1) S.tick(1)
S.check("RS22-7", S.boss(b).drops[1].rolled ~= nil, "a raider whose client has not read one name yet still gets the rolls")
S.vote(d, 1, 2) S.tick(1)
S.check("RS22-8", S.boss(b).drops[1].rows[N[4]] ~= nil, "and that player's answer")
