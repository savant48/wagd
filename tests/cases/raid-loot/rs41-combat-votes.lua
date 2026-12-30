-- Answers given in combat: chat open, chat shut, a reload in between, a leader who rolled first.
local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova" }
local CL = { "MAGE", "WARRIOR", "PRIEST" }
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2, CL[i]) end
local a, b, c = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3])
S.tick(30)
S.eventBy(a, "Night", { invites = N })
S.raid(N, N[1], N[1]) S.enter("Barrow Deeps")
local no = 3000
local function kill(name, items) no = no + 1 S.kill(no, name, 4711) S.open(a, items) S.tick(1) end
local function lock(on, list) for _, x in ipairs(list or { a, b, c }) do x.locked = on S.event(x, "ADDON_RESTRICTION_STATE_CHANGED") end end
local function answer(x) local r = S.boss(x).drops[1].rows[N[2]] return r and r.answer end
local peace = InCombatLockdown
InCombatLockdown = function() return true end
kill("Chillhowl", { 279493 }) S.start(a) S.tick(1)
S.vote(b, 1, 2) S.tick(2)
S.check("RS41-1", answer(a) == 2 and answer(c) == 2, "in combat with chat open the answer arrives at once")
kill("Khalith the Dreadspinner", { 279496 }) S.start(a) S.tick(1)
lock(true) S.vote(b, 1, 2) S.tick(5)
S.check("RS41-2", answer(a) == nil and answer(b) == 2, "chat shut: the answer is kept by its player")
S.reload(b) S.tick(5) lock(false) S.tick(12)
S.check("RS41-3", answer(a) == 2, "after /reload it arrives by itself, still in combat")
kill("Elder Tangleclaw", { 279497 }) S.start(a) S.tick(1)
lock(true, { b }) S.vote(b, 1, 2) S.tick(1)
local before = UnitAffectingCombat
UnitAffectingCombat = function() return true end
local fighting S.as(a, function() local _, n = a.F.Loot.unanswered(S.boss(a).drops[1]) fighting = n end)
UnitAffectingCombat = before
S.check("RS41-4", (fighting or 0) > 0, "the leader sees that silent players are in combat")
S.roll(a, 1) S.tick(1) lock(false, { b }) S.tick(30)
S.check("RS41-5", answer(a) == nil and answer(b) == nil, "the leader rolled first: the late answer counts nowhere")
InCombatLockdown = peace
