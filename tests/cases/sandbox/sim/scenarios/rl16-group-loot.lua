-- RL-16: Group Loot: the addon leaves the items to the game and only remembers who received them.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10)
local ev = raidEvent("Barrow Deeps", { core = raid })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
G.GetLootRollTimeLeft = function() return 30000 end
W.rolls = { [1] = 279493, [2] = 278555, [3] = 278555 }
for i = 1, 3 do fire("START_LOOT_ROLL", i, 60) end
openLoot({ 279493, 278555, 278555 }) wait(.5)
local b = L.run.bosses[1]
local function up(n) local f = G[n] return f and f:IsVisible() or false end
expect(#b.drops == 0 and not up("RaidManagerForeverLootNotice"), "neither rolls nor the corpse open the addon's invitation")
slash("/rmf loot") wait(.3)
expectText("Not Master Loot: only received items are recorded.")
expectNoText("Start all") expectNoText("Give Loot")
saveScene("01-group-loot")
lootChat(G.LOOT_ROLL_NEED:format(5, raid[3], itemLink(279493)), "")
lootChat(G.LOOT_ROLL_PASSED:format(6, raid[5], itemLink(278555)), "") wait(.2)
lootChat(G.LOOT_ROLL_WON:format(6, raid[7], itemLink(278555)), "") wait(.2)
expect(#b.drops == 0, "a choice, a pass and a won roll are no receipt yet")
receivesLoot(raid[7], 278555, 2) receivesLoot(raid[2], 279493, 1) receivesLoot(raid[4], 278555, 3) wait(.3)
expect(#b.drops == 3 and b.drops[1].winner == raid[7] and b.drops[2].winner == raid[2] and b.drops[3].winner == raid[4], "three items, three owners")
expect(not F.acquired[raid[3]] and not F.acquired[raid[5]], "nobody else is marked")
saveScene("02-received")
wait(21) expect(#G.RaidManagerForeverDB and F.guild.db.EVENTS["l:" .. ev] and #F.guild.db.EVENTS["l:" .. ev].run.bosses[1].drops == 3, "and they are on the event")
closeLoot() setLeader(raid[2]) later(5)
bossDies(3003, "Elder Tangleclaw")
startFrom(raid[2], L.run.bosses[2].at, { 278913, 278933 }) wait(4)
expect(not up("RaidManagerForeverLootVote") and #L.run.bosses[2].drops == 0 and #sentRaid("P") == 0, "nobody's vote runs under Group Loot")
noErrors()
