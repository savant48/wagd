-- RL-18: out of the instance and back, and /reload, in the middle of a vote.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local ev = raidEvent("Barrow Deeps", { core = raid })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
openLoot({ 278666, 278656 })
click("Loot Table") wait(.3) click("Start all") wait(.5)
local b = L.run.bosses[1]
voteFrom(raid[2], b.wire, { { 278666, 1, 2 }, { 278656, 1, 3 } }) wait(.3)
reload() wait(3)
F = addon() L = F.Loot
b = L.run and L.run.bosses[1]
expect(b and L.live(b) and b.drops[1].rows[raid[2]].answer == 2, "votes survive /reload")
slash("/rmf loot") wait(.5)
saveScene("01-after-reload")
print("1 after /reload: live", b and L.live(b), "my cards shown", G.RaidManagerForeverLootVote and G.RaidManagerForeverLootVote:IsVisible())
voteFrom(raid[3], b.wire, { { 278666, 1, 2 } }) wait(.3)
expect(b.drops[1].rows[raid[3]].answer == 2, "and new ones still count")
openLoot({ 278666, 278656 }, W.corpse) wait(.3)
expect(#b.drops == 2, "the reopened corpse adds nothing after /reload: " .. #b.drops)
closeLoot()
-- A death elsewhere, a repair, a summon: outside and back.
exitRaid() wait(1)
-- FINDING C-5: the boss should stay open and come back with its votes.
print("2 outside: live", L.live(b), "closed", b.closed, "mode", L.run)
L.open() wait(.3) saveScene("02-outside")
enterRaid("Barrow Deeps", 2900) wait(2)
print("3 back inside: run", L.run and L.run.lockID, "bosses", L.run and #L.run.bosses, "live", L.run and L.live(L.run.bosses[1]), "ended", L.run and L.run.ended)
L.open() wait(.3) saveScene("03-back-inside")
openLoot({ 278666, 278656 }, W.corpse) wait(.5)
print("4 the same corpse opened again: bosses", #L.run.bosses, L.run.bosses[#L.run.bosses].name, "drops", #L.run.bosses[#L.run.bosses].drops, "inferred", L.run.bosses[#L.run.bosses].inferred)
L.open() wait(.3) saveScene("04-corpse-reopened")
receivesLoot(raid[2], 278666, 1) receivesLoot(raid[3], 278656, 2) wait(2)
local l = F.guild.db.EVENTS["l:" .. ev]
for i, x in ipairs(l and l.run.bosses or {}) do print("5 on the event", i, x.name, #x.drops) end
noErrors()
