-- Players roll themselves: the leader listens to the game's /roll lines until the item is given.
-- S.release beside this version: old raiders under a new leader, then an old leader.
local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov", "Egor Mageson", "Fedir Roguenko" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER", "MAGE", "ROGUE" }
for i, n in ipairs(N) do S.member(n, i < 3 and 0 or 2, CL[i]) end
-- A leads; D has the released version; F has no addon at all.
local a, b, c, d, e = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3]), S.client(N[4], CL[4], true), S.client(N[5], CL[5])
local F = { name = N[6] }
local said, told = {}, {}
C_ChatInfo.SendChatMessage = function(text, ch) said[#said + 1] = ch .. " " .. text end
S.tick(30)
S.eventBy(a, "Night", { invites = N })
local g = S.raid(N, N[1], N[1])
S.enter("Barrow Deeps")
local plain = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id)
    if id == 17966 then return id, "Container", "Bag", "INVTYPE_BAG", 1, 1, 0 end
    return plain(id)
end
a.F.say = function(text) told[#told + 1] = text end
local id = S.as(a, a.F.bonus.current)
S.as(a, function() a.F.bonus.add(N[2], 10, id) a.F.bonus.add(N[4], -5, id) a.F.bonus.add(N[5], 7, id) end)
S.tick(30)
S.kill(3001, "Chillhowl", 4711) S.open(a, { 17966, 17966 }) S.tick(1) S.start(a) S.tick(2)
local function drop(x, i) return S.boss(x).drops[i or 1] end
local function row(x, who, i) return drop(x, i).rows[who.name] end
local function vote(x, n, use, i) return S.as(x, x.F.Loot.vote, S.boss(x), drop(x, i), n, nil, use) end
local function L(x, fn, i) return S.as(x, x.F.Loot[fn], S.boss(x), drop(x, i)) end
local function roll(x, n, i) S.dice = n L(x, "rollMine", i) S.dice = nil end
local function balance(who) return S.as(a, a.F.bonus.balance, who.name, id) end
local new = { a, b, c, e }
local function same(who, value, i)
    for _, x in ipairs(new) do if row(x, who, i).roll ~= value then return false end end
    return true
end
vote(b, 1, true) vote(c, 4) vote(d, 1) vote(e, 1, true) vote(a, 2) S.tick(1)
S.check("RS40-1", not L(b, "call") and L(b, "canCall") == false, "a raider cannot open the rolls")
S.check("RS40-2", L(a, "call"), "the leader can") S.tick(2)
S.check("RS40-3", #said == 1 and said[1]:find("^RAID_WARNING ") and said[1]:find("/roll", 1, true), "one raid warning: " .. tostring(said[1]))
S.check("RS40-4", drop(b).calling and drop(c).calling and not drop(d).calling and not drop(d).rolled, "new clients hear it, the released one skips it")
S.check("RS40-5", L(b, "canRoll") and L(e, "canRoll") and L(a, "canRoll") and not L(c, "canRoll"), "the button: for Need and Upgrade, not for Pass")
S.check("RS40-6", not vote(c, 1) and not vote(b, 4) and row(a, c).answer == 4, "answers are closed")
S.check("RS40-7", balance(b) == 10 and balance(d) == -5 and balance(e) == 7, "nothing is spent before a roll")
local _, why = S.as(a, a.F.Loot.canCall, S.boss(a), drop(a, 2))
S.check("RS40-8", not L(a, "call", 2) and why ~= nil and not drop(a, 2).calling, "a second item waits: " .. tostring(why))
roll(b, 57) S.tick(2)
S.check("RS40-9", same(b, 57) and row(c, b).bonus == 10 and balance(b) == 0, "B's roll, bonus and total are in every table")
S.check("RS40-10", L(b, "rollState") == "done" and not L(b, "canRoll"), "B's button is used up")
S.say(N[2], 99) S.say(N[3], 88) S.say(N[6], 77) S.say(N[4], 60, 1, 1000) S.tick(2)
S.check("RS40-11", same(b, 57) and same(c, nil) and same(F, nil) and same(d, nil), "a second roll, Pass, no answer and 1-1000 do not count")
local no = a.F.Loot.refused
S.check("RS40-12", no(drop(a), N[2]).roll == 99 and no(drop(a), N[3]) and no(drop(a), N[6]) and no(drop(a), N[4]) and balance(d) == -5, "the leader sees each and why")
S.say("Zed Outsider", 50)
S.check("RS40-13", #told == 1 and told[1]:find("Zed Outsider", 1, true), "a stranger's roll is one line to the leader")
S.say("Denis Hunterov-Realm", 40) S.tick(2)
S.check("RS40-14", same(d, 40) and row(a, d).bonus == -5 and balance(d) == 0, "the released client types /roll and counts, with its penalty")
S.check("RS40-15", row(d, b).roll == nil and not drop(d).rolled, "its own table shows no false rolls")
local rows = a.F.Loot.rows(drop(a))
S.check("RS40-16", rows[1].name == N[2] and rows[2].name == N[4] and rows[3].name == N[5] and rows[4].name == N[1], "order: total, then who has not rolled, then the lower answer")
-- The leader misses a roll while reloading; the player is told and rolls again.
S.logout(a) roll(e, 33) S.tick(3) S.reload(a) a.F.say = function(text) told[#told + 1] = text end
S.tick(25)
S.check("RS40-17", drop(a).calling and row(a, b).roll == 57 and row(a, b).bonus == 10, "after /reload the leader still listens, with the table so far")
S.check("RS40-18", row(a, e).roll == nil and L(e, "rollState") == "lost" and balance(e) == 7, "the missed roll is asked for again")
roll(e, 70) S.tick(2)
S.check("RS40-19", same(e, 70) and balance(e) == 0, "and counts now")
-- A lost table arrives with the repeat.
S.drop = function(from, to, tag, t) return to == N[3] and tag == "FWL1" and t:find("^L:C") end
roll(a, 5) S.tick(3) S.drop = nil
S.check("RS40-20", row(c, a).roll == nil, "C missed the table") S.tick(20)
S.check("RS40-21", row(c, a).roll == 5, "and has it within 20 s")
-- Restart: everything returns, the raid may answer again.
S.check("RS40-22", L(a, "restart"), "Restart cancels the rolls") S.tick(3)
local open = true
for _, x in ipairs(new) do open = open and not drop(x).calling and not row(x, b).roll and drop(x).round == 1 end
S.check("RS40-23", open and balance(b) == 10 and balance(d) == -5 and balance(e) == 7, "rolls gone, points and penalty back")
S.check("RS40-24", vote(c, 1), "answers are open again") S.tick(1)
S.roll(a, 1) S.tick(2)
S.check("RS40-25", row(a, c).roll and same(c, row(a, c).roll) and row(d, c).roll == row(a, c).roll, "the leader may roll for everybody instead; the released client has these rolls")
S.loot(N[3], 17966) S.tick(3)
-- The second copy, given before everybody rolled; B keeps the unused bonus.
S.as(a, a.F.bonus.add, N[2], 20, id) S.tick(20)
vote(b, 1, true, 2) vote(c, 1, false, 2) vote(d, 1, nil, 2) S.tick(1)
S.check("RS40-26", L(a, "call", 2), "the next item may be opened now") S.tick(2)
roll(c, 12, 2) S.loot(N[3], 17966) S.tick(3)
S.check("RS40-27", drop(a, 2).winner == N[3] and drop(d, 2).winner == N[3] and drop(b, 2).winner == N[3], "given early, the released client sees the award")
S.check("RS40-28", balance(b) == 20 and row(b, c, 2).roll == 12, "who did not roll keeps the bonus; the last roll still reached the table")
S.say(N[2], 100) S.tick(2)
S.check("RS40-29", same(b, nil, 2) and not S.as(a, a.F.Loot.called) and not L(b, "canRoll", 2), "after the award nobody listens")
-- The lead changes hands in the middle.
S.kill(3002, "Elder Tangleclaw", 4711) S.open(a, { 17966 }) S.tick(1) S.start(a) S.tick(2)
vote(b, 1, true) vote(c, 1) vote(e, 1) S.tick(1) L(a, "call") S.tick(2)
roll(b, 30) S.tick(2)
g.leader, g.master = N[2], N[2] S.changed(g) S.tick(1)
roll(c, 90) S.tick(2)
S.check("RS40-30", same(b, 30) and same(c, 90) and row(a, b).bonus == 20 and balance(b) == 0, "the next leader goes on listening, nothing is spent twice")
-- Combat shuts chat: the button waits, then works.
for _, x in ipairs({ a, b, c, e }) do x.locked = true end
S.check("RS40-31", L(e, "rollState") == "locked", "no roll into a chat nobody can read") S.tick(5)
for _, x in ipairs({ a, b, c, e }) do x.locked = nil S.event(x, "ADDON_RESTRICTION_STATE_CHANGED") end S.tick(10)
roll(e, 45) S.tick(2)
S.check("RS40-32", same(e, 45), "after the fight it counts")
S.loot(N[3], 17966) S.tick(2)
-- A looter with neither lead nor assist cannot warn the raid.
g.leader, g.master = N[1], N[5] S.changed(g)
S.kill(3003, "Third", 4711) S.open(e, { 17966 }) S.tick(1) S.start(e) S.tick(2) vote(b, 1) S.tick(1)
L(e, "call")
S.check("RS40-33", said[#said]:find("^RAID ") ~= nil, "it goes to the raid chat instead") S.tick(2)
S.check("RS40-34", drop(a).calling and L(b, "canRoll"), "the raid hears the Master Looter")
S.loot(N[2], 17966) S.tick(2)
-- A leader with the released version: as before.
g.leader, g.master = N[4], N[4] S.changed(g)
S.kill(3004, "Fourth", 4711) S.open(d, { 17966 }) S.tick(1) S.start(d) S.tick(2) vote(b, 1) vote(c, 2) S.tick(1)
S.roll(d, 1) S.tick(2)
S.check("RS40-35", drop(b).rolled and not drop(b).calling and row(b, c).roll == row(d, c).roll and not L(b, "canRoll"), "an old leader rolls for everybody, no buttons appear")
-- Another language, numbered arguments; the first name alone.
RANDOM_ROLL_RESULT = "%1$s würfelt. Ergebnis: %2$d (%3$d-%4$d)"
g.leader, g.master = N[1], N[1] S.changed(g)
S.kill(3005, "Fifth", 4711) S.open(a, { 17966 }) S.tick(1) S.start(a) S.tick(2) vote(b, 1) vote(c, 1) S.tick(1) L(a, "call") S.tick(1)
for _, x in ipairs(new) do
    S.event(x, "CHAT_MSG_SYSTEM", "Boris Raiderenko würfelt. Ergebnis: 100 (1-100)")
    S.event(x, "CHAT_MSG_SYSTEM", "Clara würfelt. Ergebnis: 7 (1-100)")
end
S.tick(2)
S.check("RS40-36", same(b, 100) and same(c, 7), "a German line, and a line with the first name only")
C_Item.GetItemInfoInstant = plain
