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
-- A pending run (no ID) and leaving; another raid the same evening; an old pending run.
local function list(c) local ids = {} for k, r in pairs(c.F.Loot.history) do ids[#ids + 1] = r.raid .. "/" .. tostring(r.lockID) .. ":" .. #r.bosses end table.sort(ids) return table.concat(ids, " ") end
fresh()
S.kill(3001, "Chillhowl") S.open(a, { X }) S.start(a) S.tick(1) S.loot(N[2], X) S.tick(2)
S.exit() S.tick(5)
for _, x in ipairs({ a, b, c, d, e }) do x.saved = { { name = "Barrow Deeps", id = 4711, map = 1 } } end
S.enter("Barrow Deeps") S.tick(3)
S.kill(3002, "Khalith the Dreadspinner", 4711) S.open(a, { 279496 }) S.start(a) S.tick(1) S.loot(N[3], 279496) S.tick(5)
S.check("RS27-1", #a.F.Loot.run.bosses == 2, "left before the ID came: both bosses in one run (" .. list(a) .. ")")
local h = S.history(a, ev)
S.check("RS27-2", h and #h.bosses == 2, "both on the event (" .. (h and #h.bosses or 0) .. ")")
-- another raid the same evening
S.exit() S.tick(5)
local ony = S.eventBy(a, "Ony", { invites = N, raid = "Onyxia's Lair", size = 40 })
for _, x in ipairs({ a, b, c, d, e }) do x.instance = nil end
for _, x in ipairs({ a, b, c, d, e }) do x.instance = { name = "Onyxia's Lair", map = 249 } S.event(x, "PLAYER_ENTERING_WORLD") end S.tick(2)
for _, x in ipairs({ a, b, c, d, e }) do x.saved[2] = { name = "Onyxia's Lair", id = 88, map = 249 } S.event(x, "ENCOUNTER_END", 1084, "Onyxia", 0, 5, 1) S.event(x, "BOSS_KILL", 1084, "Onyxia") end S.tick(2)
S.open(a, { 18422 }) S.start(a) S.tick(1) S.loot(N[2], 18422) S.tick(5)
S.check("RS27-3", S.history(b, ony) and S.history(b, ony).lockID == "0-88" and #S.history(b, ony).bosses == 1, "a second raid the same evening goes to its own event")
S.check("RS27-4", #S.history(b, ev).bosses >= 1 and S.history(b, ev).raid == "Barrow Deeps", "and does not touch the first")
-- never an ID: next evening, 13 h later, the same raid
for _, x in ipairs({ a, b, c, d, e }) do x.saved = nil end
S.exit() S.enter("Barrow Deeps", nil, 7) S.kill(3001, "Chillhowl") S.tick(1)
local first = a.F.Loot.run
S.logout(a) S.now = S.now + 13 * 3600 S.reload(a) S.tick(1)
S.kill(3001, "Chillhowl") S.tick(1)
S.check("RS27-5", a.F.Loot.run.started ~= first.started, "a login and a kill 13 h later without any ID: another run")
