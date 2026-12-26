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
-- What the client writes to CHAT_MSG_LOOT (GlobalStrings of build 1.60.1.71037), group loot on.
fresh() g.master = nil
local H = "|HlootHistory:12|h[Loot]|h: "
local function L(id) return S.link(id) end
local function case(id, text, sender, item, want, what)
    kill("Boss " .. id, { item or X }) S.start(a) S.tick(1)
    S.chat(text, sender)
    S.tick(1)
    local w = S.boss(a).drops[1] and S.boss(a).drops[1].winner
    S.check(id, w == want, what .. " (winner: " .. tostring(w) .. ")")
end
case("RS28-1", H .. N[2] .. " has selected Need for: " .. L(X), "", nil, nil, "choosing Need is not receiving")
case("RS28-2", H .. N[2] .. " has selected Greed for: " .. L(X), "", nil, nil, "choosing Greed is not receiving")
case("RS28-3", H .. N[2] .. " passed on: " .. L(X), "", nil, nil, "passing is not receiving")
case("RS28-4", H .. "Need Roll - 87 for " .. L(X) .. " by " .. N[3], "", nil, nil, "a rolled number is not receiving")
case("RS28-5", H .. "You have selected Need for: " .. L(X), N[1], nil, nil, "my own Need is not receiving (sender filled)")
case("RS28-6", H .. "You have selected Need for: " .. L(X), "", nil, nil, "my own Need is not receiving (sender empty)")
case("RS28-7", N[2] .. " automatically passed on: " .. L(X) .. " because he cannot loot that item.", "", nil, nil, "an automatic pass is not receiving")
case("RS28-8", L(X) .. " was disenchanted for loot by " .. N[4] .. ".", "", nil, nil, "disenchanting is not receiving the item")
case("RS28-9", N[4] .. " receives loot: " .. L(X) .. ".", "", nil, N[4], "receives loot, empty sender")
case("RS28-10", N[4] .. " receives loot: " .. L(X) .. "x2.", N[4], nil, N[4], "receives loot x2")
case("RS28-11", H .. "Everyone passed on: " .. L(X), "", nil, nil, "everyone passed")
-- a whole group roll in order
kill("Roll boss", { X }) S.start(a) S.tick(1)
S.chat(H .. N[2] .. " has selected Need for: " .. L(X)) S.chat(H .. N[3] .. " has selected Need for: " .. L(X))
S.chat(H .. N[3] .. " won: " .. L(X)) S.tick(3) S.chat(N[3] .. " receives loot: " .. L(X) .. ".", N[3]) S.tick(3)
local d0 = S.boss(a).drops[1]
S.check("RS28-12", d0.winner == N[3], "a full group roll ends with the real recipient (table: " .. tostring(d0.winner) .. ")")
local h = S.history(b, ev)
local w for _, x in ipairs(h and h.bosses or {}) do if x.name == "Roll boss" then w = x.drops[1].winner end end
S.check("RS28-13", w == N[3], "and the guild's history (" .. tostring(w) .. ")")
-- trade and mail: "receives item"
g.master = N[1] kill("Trade boss", { X, Y }) S.start(a) S.tick(1)
S.loot(N[1], X) S.tick(1)
S.trade(a, N[2], X, true)
S.check("RS28-16", S.boss(a).drops[1].winner == N[1], "a cancelled trade changes nothing")
S.trade(a, N[2], X)
local good = 0 for _, x in ipairs({ a, b, c, d, e }) do if S.boss(x).drops[1].winner == N[2] then good = good + 1 end end
S.check("RS28-14", good == 5, "an item the leader took and traded shows its last owner on every client (" .. good .. " of 5)")
S.trade(b, N[4], X)
S.check("RS28-17", S.boss(a).drops[1].winner == N[4], "traded on by its next owner")
S.chat(N[3] .. " receives item: " .. L(Y) .. ".", N[3]) S.tick(1)
S.trade(c, N[4], Y)
S.check("RS28-15", S.boss(a).drops[2].winner == nil, "an old copy traded between raiders is not the boss's drop")
S.tick(30) h = S.history(b, ev)
for _, x in ipairs(h and h.bosses or {}) do if x.name == "Trade boss" then w = x.drops[1] end end
S.check("RS28-18", type(w) == "table" and w.winner == N[4] and w.log[#w.log].from == N[2], "the event's history has the last owner and who traded")
-- somebody else cannot give away what is not theirs
inject(a, N[3], "T:" .. GetServerTime() .. ":" .. X .. ":" .. N[5])
S.check("RS28-19", S.boss(a).drops[1].winner == N[4], "a report from someone who does not own the item is ignored")
-- a raid leader corrects the history
local boss for _, x in ipairs(S.as(a, a.F.guild.eventLoot, ev).bosses) do if x.name == "Trade boss" then boss = x end end
S.as(a, a.F.guild.correctLoot, ev, boss, boss.drops[2], N[5]) S.tick(3)
local function fixed(x) for _, q in ipairs(S.history(x, ev).bosses) do if q.name == "Trade boss" then return q.drops[2] end end end
S.check("RS28-20", fixed(e).winner == N[5] and fixed(e).log[#fixed(e).log].by == N[1], "a corrected recipient reaches everybody with the name of who changed it")
S.loot(N[2], 278992) S.tick(30)
S.check("RS28-21", fixed(e).winner == N[5], "and later loot of the same raid does not undo it")
S.check("RS28-22", S.as(d, d.F.guild.correctLoot, ev, boss, boss.drops[2], N[4]) == nil, "a raider cannot correct")
