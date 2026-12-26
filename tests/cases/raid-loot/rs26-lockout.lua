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
-- The lockout ID: late, never, another one, an exit before it.
fresh()
local function runs(c) local n, ids = 0, {} for _, r in pairs(c.F.Loot.history) do n = n + 1 ids[#ids + 1] = tostring(r.lockID) .. ":" .. #r.bosses end table.sort(ids) return n, table.concat(ids, " ") end
-- no ID at the first kill, then it comes
S.kill(3001, "Chillhowl") S.open(a, { X }) S.start(a) S.tick(1)
S.loot(N[2], X) S.tick(3)
S.check("RS26-1", S.history(a, ev) == nil and a.F.Loot.run.awaitingID, "no ID yet: the boss waits")
for _, x in ipairs({ a, b, c, d, e }) do x.saved = { { name = "Barrow Deeps", id = 4711, map = 1 } } S.event(x, "UPDATE_INSTANCE_INFO") end S.tick(4)
S.check("RS26-2", S.history(b, ev) and S.history(b, ev).lockID == "0-4711", "the ID that came later attaches the boss")
S.check("RS26-3", runs(b) == 1, "one run in a raider's history: " .. select(2, runs(b)))
-- /reload; loot before UPDATE_INSTANCE_INFO
S.kill(3002, "Khalith the Dreadspinner") S.open(a, { 279496 }) S.start(a) S.tick(1)
local saved = a.saved a.saved = nil
S.reload(a) S.open(a, { 279496 }) S.tick(1) a.saved = saved S.event(a, "UPDATE_INSTANCE_INFO") S.tick(3)
local _, t = runs(a)
S.check("RS26-4", #a.F.Loot.run.bosses == 2 and #S.boss(a).drops == 1, "loot opened right after /reload, before the ID is listed, makes no second boss (" .. t .. ", last: " .. S.boss(a).name .. ")")
-- reset: another ID, the same raid
for _, x in ipairs({ a, b, c, d, e }) do x.saved = nil end
S.exit() S.tick(10)
for _, x in ipairs({ a, b, c, d, e }) do x.saved = { { name = "Barrow Deeps", id = 5000, map = 1 } } end
S.enter("Barrow Deeps") S.kill(3001, "Chillhowl") S.tick(2)
S.check("RS26-5", a.F.Loot.run.lockID == "0-5000" and #a.F.Loot.run.bosses == 1, "a new lockout starts a new run")
S.open(a, { X }) S.start(a) S.tick(1) S.loot(N[3], X) S.tick(4)
S.check("RS26-6", S.history(a, ev).lockID == "0-4711", "the event keeps its first lockout")
S.leave(a.group, N[1]) S.tick(200)
local where for k, v in pairs(a.F.guild.db.EVENTS) do if v.run and v.run.lockID == "0-5000" then where = k end end
S.check("RS26-7", where ~= nil, "loot of the second lockout inside the same event is kept somewhere in the guild")
