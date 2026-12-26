-- RL-15: the leader and the Master Looter are different people.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10) -- leader: me; Master Looter: raid[2]
W.master = raid[2]
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
-- The leader never opens the corpse: only the Master Looter does.
slash("/rmf loot") wait(.3)
saveScene("01-leader-no-corpse")
expectText("No drops yet. Open the boss loot.")
receivesLoot(raid[3], 279493) wait(.3)
print("drops known to the leader after a receipt", #L.run.bosses[1].drops, L.run.bosses[1].drops[1] and L.run.bosses[1].drops[1].winner)
-- The leader may look at the corpse too.
openLoot({ 278555 }) wait(.3)
click("Start all") wait(.5)
L.select(L.run, L.run.bosses[1], L.run.bosses[1].drops[2]) wait(.2)
click(raid[4]) wait(.2)
expectText("Requires Master Looter")
saveScene("02-leader-not-ml")
-- Now I am the Master Looter and somebody else leads.
closeLoot()
W.master = me
setLeader(raid[2])
later(5)
bossDies(3002, "Khalith the Dreadspinner")
openLoot({ 279496, 278664 }) wait(.5)
print("ML, not the leader: drops", #L.run.bosses[2].drops, "notice", G.RaidManagerForeverLootNotice and G.RaidManagerForeverLootNotice:IsVisible())
slash("/rmf loot") wait(.3)
saveScene("03-ml-not-leader")
startFrom(raid[2], L.run.bosses[2].at, { 279496, 278664 }) wait(.5)
print("after the leader's start: drops", #L.run.bosses[2].drops, "give button", L.candidate(L.run.bosses[2], L.run.bosses[2].drops[1], raid[3]))
L.open() wait(.3) saveScene("04-ml-after-start")
noErrors()
