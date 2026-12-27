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
-- Limits of size and the queue.
local names = { N[1], N[2], N[3], N[4], N[5] }
for i = #names + 1, 40 do names[i] = "Raider" .. i .. " Longsurnameson" .. i S.member(names[i], 2) end
S.event(a, "GUILD_ROSTER_UPDATE") S.tick(1)
fresh(names)
local ids = {} for i = 1, 60 do ids[i] = a.F.catalog[i] end
local function many(n) local t = {} for i = 1, n do t[i] = ids[i] end return t end
kill("Big 46", many(46)) S.start(a) S.tick(3)
S.check("RS33-1", S.boss(b).drops[46] and S.boss(b).drops[46].started ~= nil, "46 items start with one press")
kill("Big 47", many(47)) S.start(a) S.tick(3)
S.check("RS33-2", S.boss(b).drops[1] and S.boss(b).drops[1].started ~= nil, "47 items: Start all splits the packet by itself")
kill("Chillhowl", many(6)) S.start(a) S.tick(3)
for i = 1, 6 do S.vote(b, i, 2, ("я"):rep(75)) end S.tick(20)
local ok = true for i = 1, 6 do local r = S.boss(a).drops[i].rows[N[2]] ok = ok and r.answer == 2 and r.note == ("я"):rep(75) end
S.check("RS33-3", ok, "six answers with 150 byte notes arrive whole")
local function clean(t) return S.as(a, a.F.Loot.cleanNote, t) end
S.check("RS33-7", clean("ясР") == "ясР" and clean("  Р А ") == "Р А" and clean("a\tb\n") == "a b", "a Cyrillic note survives whatever the locale of the machine")
local m, n = 0, 0 for _, x in ipairs(S.log) do if x.tag == "FWL1" and x.from == N[2] then n = n + 1 if #x.text > m then m = #x.text end end end
print("       longest FWL1 of the raider " .. m .. ", packets " .. n)
S.roll(a, 1) S.tick(1)
local r = last("R")
S.check("RS33-4", #r.text <= 255 and S.boss(b).drops[1].rolled, "rolls of 40 players fit one packet (" .. #r.text .. " bytes)")
-- send codes
local send, code, till = C_ChatInfo.SendAddonMessage, 0, 0
C_ChatInfo.SendAddonMessage = function(...) if S.now < till and select(1, ...) == "FWL1" then return code end return send(...) end
for i, k in ipairs({ 3, 8, 11, 9, 1 }) do
    kill("Code " .. k, { X }) S.start(a) S.tick(1)
    code, till = k, S.now + 5
    S.vote(b, 1, 2) S.tick(20)
    S.check("RS33-5." .. k, S.boss(a).drops[1].rows[N[2]].answer == 2, "SendAddonMessage result " .. k .. " for 5 s: the answer arrives afterwards")
end
till = 0
-- the history of the last boss in front of the next Start
local BYTES = 21000 -- about 20 players, 8-9 bosses of 4 drops, by the estimate in the report
S.pad = function(p) return p.v and p.v.run and BYTES or 0 end
kill("Heavy", { X }) S.start(a) S.tick(1) S.loot(N[2], X) S.tick(1)
S.kill(5001, "Next boss", 4711) S.open(a, { Y })
local t0 = S.now S.start(a)
local took for i = 1, 200 do S.tick(.5) if S.boss(b).drops[1] and S.boss(b).drops[1].started then took = S.now - t0 break end end
S.check("RS33-6", took and took < 5, "Start is not held up by the history of the previous boss, " .. BYTES .. " bytes (" .. tostring(took) .. " s)")
