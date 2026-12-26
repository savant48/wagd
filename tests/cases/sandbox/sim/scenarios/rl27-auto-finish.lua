-- RL-27: the leader is not the Master Looter: the first receipt finishes a boss whose other items nobody has seen.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10)
W.master = raid[2]
local ev = raidEvent("Barrow Deeps", { core = raid })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
receivesLoot(raid[3], 279493) wait(1)
receivesLoot(raid[4], 278555) wait(3)
receivesLoot(raid[5], 278666) wait(1)
local b = L.run.bosses[1]
local l = F.guild.db.EVENTS["l:" .. ev]
print("the leader's boss: drops", #b.drops, "distributed", b.distributed, "on the event: drops", l and #l.run.bosses[1].drops)
-- Two copies to one player within two seconds.
bossDies(3002, "Khalith the Dreadspinner")
openLoot({ 279496, 279496 }) wait(.3)
receivesLoot(raid[3], 279496, 1) wait(.5) receivesLoot(raid[3], 279496, 2) wait(1)
b = L.run.bosses[2]
-- FINDING C-8: both copies should have a winner.
print("two copies to one player at once: winners", b.drops[1].winner, b.drops[2].winner)
slash("/rmf loot") wait(.4) saveScene("01-second-copy")
noErrors()
