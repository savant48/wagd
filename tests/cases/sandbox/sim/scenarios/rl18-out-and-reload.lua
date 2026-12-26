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
L.open() wait(.3) saveScene("02-outside")
enterRaid("Barrow Deeps", 2900) wait(2)
b = L.run and L.run.bosses[1]
expect(b and #L.run.bosses == 1 and L.live(b) and b.drops[1].rows[raid[2]].answer == 2, "back inside the same boss is open with its votes")
L.open() wait(.3) saveScene("03-back-inside")
openLoot({ 278666, 278656 }, W.corpse) wait(.5)
expect(#L.run.bosses == 1 and #b.drops == 2, "the corpse is the same boss")
saveScene("04-corpse-reopened")
receivesLoot(raid[2], 278666, 1) receivesLoot(raid[3], 278656, 2) wait(24)
local l = F.guild.db.EVENTS["l:" .. ev]
expect(l and #l.run.bosses == 1 and l.run.bosses[1].drops[1].winner == raid[2] and l.run.bosses[1].drops[2].winner == raid[3], "one boss with both recipients on the event")
noErrors()
