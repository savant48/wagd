-- The loot history in the guild: an offline raider, a late client, two writers, lost parts, a long record.
local N = { "Anna Leaderson", "Boris Officerenko", "Clara Priestova", "Denis Hunterov", "Elena Roguelyn" }
-- a and b lead raids of Team A; c is the Guild Master and only raids
for i, n in ipairs(N) do S.member(n, i == 3 and 0 or 3) end
local a, b, c, d = S.client(N[1]), S.client(N[2]), S.client(N[3]), S.client(N[4])
S.tick(30)
local X, Y = 279493, 278555
S.role(c, a, "Raid Leader") S.role(c, b, "Raid Leader")
assert(S.as(c, c.F.guild.saveTeams, { ["Team A"] = true }, {})) S.tick(4)
local ev = S.eventBy(a, "Night", { invites = N, team = S.as(a, a.F.guild.teams)[1].id })
local g = S.raid({ N[1], N[2], N[3] }, N[1], N[1]) S.enter("Barrow Deeps")
local function boss(l, id, name, item, to) S.kill(id, name, 4711) S.open(l, { item }) S.start(l) S.tick(1) S.loot(to, item) S.tick(4) end
S.logout(d)
boss(a, 3001, "Chillhowl", X, N[3])
S.reload(d) S.tick(40)
S.check("RS34-1", S.history(d, ev) and #S.history(d, ev).bosses == 1, "somebody offline during the raid gets the history after logging in")
S.logout(a) S.tick(1)
local e = S.client(N[5]) S.tick(40)
S.check("RS34-2", S.history(e, ev) ~= nil, "a new addon user gets it with the author offline")
S.reload(a) S.tick(30)
-- another leader of the same team takes over
S.lead(g, N[2]) g.master = N[2]
boss(b, 3002, "Khalith the Dreadspinner", 279496, N[3])
S.check("RS34-3", #S.history(a, ev).bosses == 2, "another leader of the team takes over and adds his boss, the first stays (" .. #S.history(a, ev).bosses .. ")")
S.lead(g, N[1]) g.master = N[1]
boss(a, 3003, "Elder Tangleclaw", 279497, N[3])
S.check("RS34-4", #S.history(c, ev).bosses == 3, "and back: three bosses (" .. #S.history(c, ev).bosses .. ")")
-- two writers in the same second
for _, x in ipairs({ a, b }) do S.as(x, x.F.guild.recordRun, x.F.Loot.run) end S.tick(10)
local same = true for _, x in ipairs({ a, b, c, d, e }) do local h, r = S.history(x, ev) same = same and #h.bosses == 3 and r.rev == select(2, S.history(a, ev)).rev and r.by == select(2, S.history(a, ev)).by end
S.check("RS34-5", same, "two writers at once: the same record with three bosses everywhere")
-- writers that have not seen each other: each adds a different boss at once
S.drop = function(_, _, tag) return tag == "FGH1" end
S.lead(g, N[2]) g.master = N[2] boss(b, 3004, "Well of Sorrow", 279495, N[3])
S.lead(g, N[1]) g.master = N[1] boss(a, 3005, "Amethrax", 279494, N[3]) S.drop = nil
local function names(x) local t = {} for _, q in ipairs(S.history(x, ev).bosses) do t[#t + 1] = q.name:match("^%S+") end return table.concat(t, ",") end
print("       a: " .. names(a) .. "   b: " .. names(b))
for _, x in ipairs({ a, b, c, d, e }) do S.now = S.now S.as(x, x.F.guild.sync) S.tick(25) end
S.check("RS34-6", #S.history(c, ev).bosses == 5, "two leaders whose packets were lost: after a sync nothing is lost (" .. names(c) .. ")")
-- a trash name twice
local L = a.F.Loot
-- a long record and a lost part
S.pad = function(p) return p.v and p.v.run and 21000 or 0 end
local n = 0
S.drop = function(_, to, tag, t) if to == N[4] and tag == "FGH1" then n = n + 1 return n == 30 end end
boss(a, 3006, "Sonya Darkhallow", 279503, N[3]) S.tick(40) S.drop = nil
S.check("RS34-7", #S.history(c, ev).bosses > #S.history(d, ev).bosses, "(one part of the long record was lost for d)")
S.tick(120)
S.check("RS34-8", names(d) == names(c), "he gets it within two minutes by himself")
S.as(d, d.F.guild.sync) S.tick(60)
S.check("RS34-9", names(d) == names(c), "or with the Sync button")
-- the whole catch-up of a very long record (40 players, 10 bosses)
S.pad = function(p) return p.v and p.v.run and 75000 or 0 end
S.logout(d) boss(a, 3007, "Umbrinoth", 278685, N[3]) S.tick(150)
S.reload(d) S.tick(300)
S.check("RS34-10", names(d) == names(c), "75 KB record (40 players, 10 bosses): the one who was offline gets it in 5 minutes")
