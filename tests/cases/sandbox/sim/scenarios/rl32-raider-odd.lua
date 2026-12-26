-- RL-32: a leader without the addon, no guild, combat, the notice icon, becoming the leader in the middle of a vote.
rmfWorld.guild = nil
openAddon()
local F = addon()
local L, me = F.Loot, rmfWorld.me
slash("/rmf")
local raid = raidOf(10, { leader = "Garr Stoneward" })
local rl = raid[2]
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
-- 1. Group Loot, the leader has no addon: only the loot lines of the chat.
receivesLoot(raid[3], 278615)
receivesLoot(raid[4], 278659)
receivesLoot(raid[5], 4306) -- cloth, not gear
expect(#b.drops == 2 and b.drops[1].winner == raid[3] and b.drops[2].winner == raid[4], "receipts alone fill my own history: " .. #b.drops)
receivesLoot(raid[6], 278659) -- the second of two identical drops
-- FINDING D-2: correct is 3 drops, the last one with raid[6].
expect(#b.drops == 2, "the second identical item: " .. #b.drops)
-- Group loot: somebody presses Need, nobody has the item yet.
lootChat(raid[7] .. " has selected Need for: " .. itemLink(278664), raid[7])
-- A finding of findings/B-sync.md: correct is no drop with an owner.
expect(#b.drops == 3 and b.drops[3].winner == raid[7], "a choice in group loot counts as a receipt: " .. #b.drops)
expect(not b.drops[1].started and not b.distributed, "without votes")
expectNoText("Dismiss")
slash("/rmf loot")
wait(.5)
expectText("Assigned")
saveScene("01-leader-without-addon")
slash("/rmf loot")
click(G.RaidManagerForeverLootWindow.close)
-- 2. Master Loot, the next boss, in combat, with the icon.
rmfWorld.master = rl
bossDies(3002, "Khalith the Dreadspinner")
b = L.run.bosses[2]
G.InCombatLockdown = function() return true end
fire("PLAYER_REGEN_DISABLED")
startFrom(rl, b.at, { 278659, 278664 }, 1)
wait(.5)
expect(not (G.RaidManagerForeverLootVote and G.RaidManagerForeverLootVote:IsShown()), "no cards over a fight")
expect(G.RaidManagerForeverLootAlert and G.RaidManagerForeverLootAlert:IsShown(), "the icon by the minimap")
hover(G.RaidManagerForeverLootAlert)
wait(.2)
expectText("Khalith the Dreadspinner")
saveScene("02-combat-icon")
G.InCombatLockdown = function() return false end
fire("PLAYER_REGEN_ENABLED")
wait(.5)
expect(G.RaidManagerForeverLootVote:IsShown(), "cards open when the fight is over")
expectNoText("Offspec")
expectText("Upgrade")
click("Dismiss")
wait(.2)
expect(G.RaidManagerForeverLootVote:IsShown() and G.RaidManagerForeverLootAlert:IsShown(), "Dismiss leaves the cards and the icon")
click(G.RaidManagerForeverLootAlert, "RightButton")
wait(.2)
expect(not G.RaidManagerForeverLootAlert:IsShown(), "a right click takes the icon away")
voteFrom(raid[6], b.wire, { { 278659, 1, 2 } })
-- 3. I become the leader and Master Looter.
rmfWorld.master = me
setLeader(me)
slash("/rmf loot")
wait(.5)
expectText("Raid leader")
expectText("Give Loot")
expect(b.drops[1].rows[raid[6]].answer == 2, "the answers given to the old leader are here")
saveScene("03-new-leader")
click("Roll")
wait(.3)
expect(#sentRaid("R") == 1, "the new leader rolls")
openLoot({ 278659, 278664, 278934 })
expect(#b.drops == 3 and L.canStart(b, b.drops[3]), "the drop the old leader never shared: " .. #b.drops)
click("Start all")
wait(.3)
local p = sentRaid("P")
expect(#p == 1 and p[1]:match("^P:(%d+)") == tostring(b.wire), "started under the same stamp")
click(raid[6])
click("Give Loot")
click("Confirm give")
expect(rmfWorld.given and rmfWorld.given[1].to == raid[6], "and gives")
-- 4. And loses it again: the buttons go.
setLeader(rl)
expectNoText("Give Loot")
expect(not F.guild.key, "no guild")
expect(#rmfWorld.sent > 0, "raid packets go without a guild")
noErrors()
