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
kill("Trade boss", { X, Y }) S.start(a) S.tick(1)
S.chat("You receive loot: " .. L(X), N[1]) S.tick(1)
S.chat(N[2] .. " receives item: " .. L(X) .. ".", N[2]) S.tick(1)
S.check("RS28-14", S.boss(a).drops[1].winner == N[2], "an item the leader took and traded shows its last owner (" .. tostring(S.boss(a).drops[1].winner) .. ")")
S.chat(N[3] .. " receives item: " .. L(Y) .. ".", N[3]) S.tick(1)
S.check("RS28-15", S.boss(a).drops[2].winner == nil, "an old copy traded between raiders is not the boss's drop")
