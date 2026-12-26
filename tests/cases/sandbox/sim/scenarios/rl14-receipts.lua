-- RL-14: receipts: somebody else gets the item, the chosen one went offline or left the group, a trade afterwards.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local ev = raidEvent("Barrow Deeps", { core = raid })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
openLoot({ 279493, 278555, 278666, 278607 })
click("Loot Table") wait(.3)
local b = L.run.bosses[1]
-- 1. asked for raid[2], the chat says raid[3] got it
click(raid[2]) click("Give Loot") wait(.2) click("Confirm give") wait(.2)
receivesLoot(raid[3], 279493, 1) wait(.3)
print("1 winner", b.drops[1].winner, "pending", L.pending and L.pending.name)
expect(b.drops[1].winner == raid[3], "the real recipient is recorded")
wait(9)
-- 2. offline winner: the row stays
W.offline = { [raid[4]] = true }
L.select(L.run, b, b.drops[2]) wait(.2)
click(raid[4]) wait(.2)
print("2 offline candidate", L.candidate(b, b.drops[2], raid[4]))
saveScene("01-offline-looks-alike")
W.offline = nil
-- 3. the winner leaves the group after getting the item
receivesLoot(raid[4], 278555, 2) wait(.3)
leaveGroup(raid[4])
expect(b.drops[2].winner == raid[4], "a winner who left stays the winner")
-- 4. chosen, then left: no candidate
local gone = raid[5]
L.select(L.run, b, b.drops[3]) wait(.2)
leaveGroup(gone) wait(.2)
print("4 gone candidate", L.candidate(b, b.drops[3], gone), "still listed", b.drops[3].rows[gone] ~= nil)
-- 5. the leader takes an item to trade it later
receivesLoot(me, 278666, 3) wait(.3)
lootChat(raid[6] .. " receives item: " .. itemLink(278666) .. ".", raid[6]) wait(.3)
print("5 after the trade the winner is", b.drops[3].winner)
-- 6. bank/disenchant: the leader keeps the last one
receivesLoot(me, 278607, 4) wait(2)
local l = F.guild.db.EVENTS["l:" .. ev]
print("6 on the event", l and #l.run.bosses, l and l.run.bosses[1].drops[3].winner)
L.select(L.run, b, b.drops[3]) wait(.3)
saveScene("02-traded")
noErrors()
