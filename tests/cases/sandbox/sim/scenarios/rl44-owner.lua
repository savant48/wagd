-- RL-44: an item traded after the boss, and a recipient corrected in the event's history.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local ev = raidEvent("Barrow Deeps", { core = raid })
enterRaid("The Barrow Deeps", 3052)
lockout("The Barrow Deeps", 3052, 4711)
bossDies(3491, "Chillhowl")
openLoot({ 279493, 278555 })
receivesLoot(me, 279493, 1) receivesLoot(raid[3], 278555, 2) closeLoot()
local b = L.run.bosses[1]
tradeAway(raid[4], 279493)
expect(b.drops[1].winner == raid[4], "the trade moves the item to its new owner: " .. tostring(b.drops[1].winner))
expect(#sentRaid("T") == 1, "the raid is told")
raidPacket(raid[5], "T:" .. GetServerTime() .. ":278555:" .. raid[6])
expect(b.drops[2].winner == raid[3], "nobody gives away somebody else's item")
raidPacket(raid[3], "T:" .. GetServerTime() .. ":278555:" .. raid[6])
expect(b.drops[2].winner == raid[6], "its owner does")
wait(21)
if G.RaidManagerForeverLootNotice then G.RaidManagerForeverLootNotice:Hide() end
if not F.mainVisible() then slash("/rmf") end
nav("Calendar") wait(1)
click("Loot Table") wait(.5)
local run = F.guild.db.EVENTS["l:" .. ev].run
expectText("RECEIVED BY") expectText(raid[4])
click(raid[4]) wait(.3) -- the item's row in the list opens its own table
expectText("traded by") expectText("Select the new recipient")
saveScene("01-traded")
click(raid[7]) wait(.3)
expectText("New recipient: " .. raid[7])
click("New recipient: " .. raid[7]) wait(.3)
expectText("Confirm: " .. raid[7]) saveScene("02-confirm")
click("Confirm: " .. raid[7]) wait(.5)
local drop = F.guild.db.EVENTS["l:" .. ev].run.bosses[1].drops[1]
expect(drop.winner == raid[7] and drop.log[#drop.log].by == me, "corrected, with who did it")
expectText("changed by") saveScene("03-changed")
click("Back") wait(.3)
expectText("RECEIVED BY") expectText(raid[7]) saveScene("04-list")
noErrors()
