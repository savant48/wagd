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
-- Loot rules: group loot rolls, free for all, a Master Looter who does not lead, a leader who opens nothing.
fresh() g.master = nil
local rolls = {}
GetLootRollItemLink = function(r) return rolls[r] and S.link(rolls[r]) end
local function roll(r, id) rolls[r] = id for _, x in ipairs({ a, b, c, d, e }) do S.event(x, "START_LOOT_ROLL", r, 60000) end S.tick(.5) end
kill("Chillhowl")
roll(1, X) roll(2, Y) roll(3, X)
S.check("RS31-1", #S.boss(a).drops == 3, "group loot: three rolls make three drops at the leader (" .. #S.boss(a).drops .. ")")
S.open(a, { X, Y, X }) S.tick(1)
S.check("RS31-2", #S.boss(a).drops == 3, "opening the corpse too adds nothing")
S.start(a) S.tick(1)
S.check("RS31-3", S.boss(c).drops[3] and S.boss(c).drops[3].started ~= nil, "votes work in group loot")
local ok, why = S.as(a, a.F.Loot.candidate, S.boss(a), S.boss(a).drops[1], N[2])
S.check("RS31-4", not ok and why == "Requires Master Looter", "Give is refused: " .. tostring(why))
S.loot(N[2], X) S.loot(N[3], Y) S.loot(N[4], X) S.tick(4)
S.check("RS31-5", S.history(b, ev) and #S.history(b, ev).bosses[1].drops == 3, "and the boss reaches the event")
-- the leader opens nothing, no rolls: everyone just loots
kill("Khalith the Dreadspinner")
S.loot(N[2], 279496) S.loot(N[3], 278664) S.tick(4)
local got for _, x in ipairs(S.history(b, ev).bosses) do if x.name == "Khalith the Dreadspinner" then got = x end end
S.check("RS31-6", got and #got.drops == 2, "leader opened nothing: items from the chat reach the event (" .. (got and #got.drops or 0) .. " of 2)")
-- a boss with nothing tracked
kill("Elder Tangleclaw") S.tick(5)
got = nil for _, x in ipairs(S.history(b, ev).bosses) do if x.name == "Elder Tangleclaw" then got = x end end
S.check("RS31-7", got, "a killed boss without tracked loot still counts on the event")
-- Master Looter b, leader a; b opens
g.master = N[2]
kill("Well of Sorrow", { 279495, 278661 }, b)
S.check("RS31-8", #S.boss(b).drops > 0, "a Master Looter who is not the leader gets the table on opening the corpse")
S.open(a, { 279495, 278661 }) S.start(a) S.tick(1)
ok, why = S.as(a, a.F.Loot.candidate, S.boss(a), S.boss(a).drops[1], N[3])
S.check("RS31-9", ok, "the leader who is not the Master Looter can give: " .. tostring(why))
S.given = nil S.open(b, { 279495, 278661 }) S.as(b, b.F.Loot.give, S.boss(b), S.boss(b).drops[1], N[3])
S.check("RS31-10", S.given ~= nil, "or the Master Looter can give from the addon")
S.loot(N[3], 279495) S.loot(N[4], 278661) S.tick(4)
got = nil for _, x in ipairs(S.history(b, ev).bosses) do if x.name == "Well of Sorrow" then got = x end end
S.check("RS31-11", got and got.drops[1].winner == N[3], "given by the game's own menu, it still reaches the event")
-- nobody wants an item and it stays on the corpse
g.master = N[1]
kill("Amethrax", { 279494, 278614 }) S.start(a) S.tick(1) S.loot(N[2], 279494) S.tick(5)
got = nil for _, x in ipairs(S.history(b, ev).bosses) do if x.name == "Amethrax" then got = x end end
S.check("RS31-12", not got, "(one item left on the corpse: nothing goes out by itself)")
S.finish(a) S.tick(3)
for _, x in ipairs(S.history(b, ev).bosses) do if x.name == "Amethrax" then got = x end end
S.check("RS31-13", got and got.drops[2].winner == nil, "Finish Distribution sends it")
S.loot(N[3], 278614) S.tick(3)
for _, x in ipairs(S.history(b, ev).bosses) do if x.name == "Amethrax" then got = x end end
S.check("RS31-14", got.drops[2].winner == N[3], "an item given after Finish Distribution is added")
