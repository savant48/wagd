-- RL-16: group loot: roll windows start, the chat tells choices, rolls and winners.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10)
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
G.GetLootRollTimeLeft = function() return 30000 end -- the game's own roll window asks
W.rolls = { [1] = 279493, [2] = 278555, [3] = 278555 }
for i = 1, 3 do fire("START_LOOT_ROLL", i, 60) end
wait(.5)
local b = L.run.bosses[1]
expect(#b.drops == 3 and b.drops[3].copy == 2, "each roll is a drop: " .. #b.drops)
-- FINDING C-3 (decisions R-1, R-3): under Group Loot there must be no invitation, no cards, no table to give from.
local function up(n) local f = G[n] return f and f:IsVisible() or false end
print("roll windows of the game open the addon's invitation", up("RaidManagerForeverLootNotice"))
slash("/rmf loot") wait(.3)
saveScene("01-group-loot")
click("Start all") wait(.5)
print("a vote runs under Group Loot: packets", #sentRaid("P"), "started", b.drops[1].started ~= nil)
local function winner(n) return b.drops[n].winner end
lootChat(G.LOOT_ROLL_NEED:format(5, raid[3], itemLink(279493)), "") wait(.2)
print("after 'has selected Need for' of " .. raid[3] .. ": winner", winner(1))
-- FINDING C-3: correct is no winner until "receives loot".
lootChat(G.LOOT_ROLL_PASSED:format(6, raid[5], itemLink(278555)), "") wait(.2)
print("after 'passed on' of " .. raid[5] .. ": winner", winner(2))
L.select(L.run, b, b.drops[2]) wait(.3)
saveScene("02-passed-is-winner")
wait(3)
lootChat(G.LOOT_ROLL_WON:format(6, raid[7], itemLink(278555)), "") wait(.2)
receivesLoot(raid[7], 278555) wait(.3)
receivesLoot(raid[2], 279493) wait(.3)
print("the real winner of 279493 is " .. raid[2] .. ", recorded", winner(1))
print("acquired", F.acquired[raid[3]] and F.acquired[raid[3]][279493], F.acquired[raid[5]] and F.acquired[raid[5]][278555])
L.select(L.run, b, b.drops[1]) wait(.3)
saveScene("03-wrong-winner")
-- The corpse under Group Loot, then a vote somebody else started.
bossDies(3002, "Khalith the Dreadspinner")
if G.RaidManagerForeverLootNotice then G.RaidManagerForeverLootNotice:Hide() end
L.hideTable()
openLoot({ 278934, 278935 }) wait(.5)
print("the corpse opens the invitation", up("RaidManagerForeverLootNotice"))
saveScene("04-corpse-invitation")
closeLoot() setLeader(raid[2]) later(5) -- a boss is known by its second, and wait() does not move the clock
bossDies(3003, "Elder Tangleclaw")
startFrom(raid[2], L.run.bosses[3].at, { 278913, 278933 }) wait(4) -- a card waits until the item has loaded
local third = L.run.bosses[3]
print("somebody else's start shows cards", up("RaidManagerForeverLootVote"), "drops", #third.drops, "started", third.drops[1] and third.drops[1].started, "same second as the last boss", third.at == L.run.bosses[2].at)
saveScene("05-raider-cards")
noErrors()
