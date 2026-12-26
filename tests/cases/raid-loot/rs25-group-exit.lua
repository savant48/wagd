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
-- A raider drops out of the group and is invited back; a disconnect.
fresh()
kill("Chillhowl", { X, Y }) S.start(a) S.tick(1)
S.leave(g, N[2]) S.tick(3)
g.members[#g.members + 1] = N[2] b.group = g S.changed(g) S.tick(3)
S.check("RS25-1", S.boss(b) and S.as(b, b.F.Loot.canAnswer, S.boss(b), S.boss(b).drops[1]) == true, "a raider invited back can answer")
S.check("RS25-2", S.boss(a).drops[1].rows[N[2]] ~= nil, "his row stays at the leader")
-- disconnect with the client closed: same as /reload
S.logout(c) S.tick(20) S.reload(c) S.tick(4)
S.check("RS25-3", S.boss(c) and S.vote(c, 1, 2) == true, "after a disconnect the vote is still there")
S.tick(1)
S.check("RS25-4", S.boss(a).drops[1].rows[N[3]].answer == 2, "and the answer arrives")
-- logging in, the group is known only a moment after entering the world
S.logout(d) local keep = d.group d.group = nil S.reload(d) S.tick(1) d.group = keep S.event(d, "GROUP_ROSTER_UPDATE") S.tick(3)
S.check("RS25-5", S.boss(d) and S.as(d, d.F.Loot.canAnswer, S.boss(d), S.boss(d).drops[1]) == true, "the group arriving after login does not close the vote")
S.event(d, "UPDATE_INSTANCE_INFO") S.tick(1)
S.check("RS25-6", S.boss(d) and S.as(d, d.F.Loot.canAnswer, S.boss(d), S.boss(d).drops[1]) == true, "the next UPDATE_INSTANCE_INFO brings it back")
