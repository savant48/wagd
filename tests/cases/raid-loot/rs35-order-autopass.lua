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
-- Auto pass, reordered packets, repeated kill events, raiders without the addon, a boss killed twice.
fresh()
local token for _, id in ipairs(a.F.tierTokens.Sentinel) do token = token or id end -- paladin, priest, rogue (see LootData)
kill("Chillhowl", { token, X }) S.start(a) S.tick(2)
local D = S.boss(a).drops[1]
local wrong = {}
for i = 1, 5 do local can = a.F.tierClasses[CL[i]].lookup[token] ~= nil if (D.rows[N[i]].auto and true or false) == can then wrong[#wrong + 1] = N[i] end end
S.check("RS35-1", #wrong == 0, "a token: classes that cannot use it pass by themselves, the others do not (wrong: " .. table.concat(wrong, ", ") .. ")")
S.check("RS35-2", not S.vote(a, 1, 2), "and cannot vote")
-- P of two single starts in reverse order
kill("Copies", { X, X, Y })
local held = {}
S.drop = function(from, to, tag, t) if to == N[2] and tag == "FWL1" and t:sub(3, 3) == "P" then held[#held + 1] = t:sub(3) return true end end
S.start(a, S.boss(a).drops[1]) S.tick(1) S.start(a, S.boss(a).drops[2]) S.tick(1) S.drop = nil
S.vote(c, 1, 2) S.tick(1) -- an answer before b knows the drops
inject(b, N[1], held[2]) inject(b, N[1], held[1]) S.tick(1)
S.vote(b, 1, 3) S.tick(1)
S.check("RS35-3", #S.boss(b).drops == 2 and S.boss(a).drops[S.boss(b).drops[1].copy].rows[N[2]].answer == 3, "copies started in reverse order keep their numbers")
S.tick(20)
local r = S.boss(b).drops[2].rows[N[3]].answer or S.boss(b).drops[1].rows[N[3]].answer
S.check("RS35-4", r == 2, "an answer that came before P is not lost for a raider")
S.vote(c, 1, 3) S.tick(1)
S.check("RS35-5", (S.boss(b).drops[2].rows[N[3]].answer or S.boss(b).drops[1].rows[N[3]].answer) == 3, "(his next answer brings it)")
-- events once more, 5 s later
S.kill(bossNo, "Khalith the Dreadspinner", 4711) S.tick(1)
S.check("RS35-6", #a.F.Loot.run.bosses == 2, "a repeated kill event within 30 s adds no boss")
S.tick(40) S.event(a, "BOSS_KILL", bossNo, "Khalith the Dreadspinner") S.tick(1)
S.check("RS35-7", #a.F.Loot.run.bosses == 2, "nor 40 s later")
S.tick(1200) S.kill(bossNo, "Khalith the Dreadspinner", 4711) S.tick(1)
S.check("RS35-11", #a.F.Loot.run.bosses == 2 and #b.F.Loot.run.bosses == 2, "nor 20 minutes later, at anybody")
-- R before the last answer; the old boss's P after the next kill
kill("Amethrax", { 279494 }) S.start(a) S.tick(1) local old = last("P").text:sub(3)
kill("Well of Sorrow", { 279495 }) S.start(a) S.tick(1) inject(b, N[1], old)
S.check("RS35-8", S.boss(b).name == "Well of Sorrow" and #S.boss(b).drops == 1, "a late P of the previous boss changes nothing")
