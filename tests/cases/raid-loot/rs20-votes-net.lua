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
-- Votes and rolls between five clients on a bad network.
fresh()
kill("Chillhowl", { X, Y, Z })
S.start(a) S.tick(2)
for _, x in ipairs({ b, c, d, e }) do S.vote(x, 1, 2) end S.tick(2)
local D = S.boss(a).drops[1]
local ok = true for _, n in ipairs({ N[2], N[3], N[4], N[5] }) do ok = ok and D.rows[n].answer == 2 end
S.check("RS20-1", ok, "four votes at the leader")
local logs = #D.log
local v = last("V") inject(a, v.from, v.text:sub(3)) inject(a, v.from, v.text:sub(3))
S.check("RS20-2", #D.log == logs, "a duplicated V changes nothing")
local p = last("P") inject(b, N[1], p.text:sub(3)) 
S.check("RS20-3", #S.boss(b).drops == 3 and S.boss(b).drops[1].rows[N[2]].answer == 2, "a duplicated P adds no drops and keeps answers")
-- change, note, roll
S.vote(b, 1, 3, "note one") S.tick(1)
S.check("RS20-4", D.rows[N[2]].answer == 3 and D.rows[N[2]].note == "note one" and S.boss(e).drops[1].rows[N[2]].answer == 3, "a changed answer and its note reach all")
S.vote(b, 1, 3, "") S.tick(1)
S.check("RS20-5", D.rows[N[2]].note == nil, "an emptied note is removed")
S.roll(a, 1) S.tick(1)
local r1 = D.rows[N[2]].roll
S.vote(b, 1, 2) S.tick(1)
S.check("RS20-6", D.rows[N[2]].answer == 3 and D.rows[N[2]].roll == r1 and S.boss(b).drops[1].rows[N[2]].answer == 3, "the roll closes the answers")
v = last("V") inject(a, N[2], v.text:sub(3):gsub("^(V:%d+:)(.....).", function(h, i) return h .. i .. a.F.encode(2 * 4, 1) end)) S.tick(1)
S.check("RS20-6b", D.rows[N[2]].answer == 3, "also for an answer of an earlier version that still arrives")
S.roll(a, 1) S.tick(1)
S.check("RS20-7", D.rows[N[2]].roll ~= nil and count("R") == 1, "a second Roll press sends nothing (no re-roll)")
-- votes after award
S.loot(N[2], X) S.tick(2)
S.check("RS20-8", S.vote(c, 1, 4) == nil and S.boss(a).drops[1].rows[N[3]].answer == 2, "no answer after the award")
-- lost R
S.drop = function(from, to, tag, t) return to == N[5] and tag == "FWL1" and t:sub(3, 3) == "R" end
S.roll(a, 2) S.tick(2) S.drop = nil
S.tick(60)
S.check("RS20-9", S.boss(e).drops[2].rolled ~= nil, "a lost R is repaired without anybody's action within 60 s")
S.as(a, a.F.Loot.sendRoll, S.boss(a), S.boss(a).drops[2], false) S.tick(1)
S.check("RS20-10", S.boss(e).drops[2].rolled ~= nil, "Share rolls repeats R")
-- lost V
S.drop = function(from, to, tag, t) return from == N[4] and tag == "FWL1" end
S.vote(d, 3, 2) S.tick(2) S.drop = nil S.tick(60)
S.check("RS20-11", S.boss(a).drops[3].rows[N[4]].answer == 2, "a lost V is repaired by itself within 60 s")
S.vote(d, 2, 2) S.tick(1)
S.check("RS20-12", S.boss(a).drops[3].rows[N[4]].answer == 2, "the next answer repeats the lost one")
-- outsiders
local before = #S.boss(b).drops
inject(b, "Some Stranger", p.text:sub(3)) inject(b, N[3], p.text:sub(3):gsub("^P:%d+", "P:" .. (GetServerTime())))
S.check("RS20-13", #S.boss(b).drops == before, "P of a stranger and of a raid mate who does not lead is ignored")
local w = S.boss(a).wire
inject(b, N[1], ("P:%d:3"):format(w - 50000) .. p.text:match(":%d(%w+)$")) 
S.check("RS20-14", S.boss(b).wire == w, "a P older than 12 h is ignored")
