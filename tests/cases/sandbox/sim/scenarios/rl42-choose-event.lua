-- RL-42: two events suit the raid equally: a line in chat and the Choose event button.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local a = raidEvent("Barrow Deeps", { core = raid, title = "Saturday raid" })
local b = raidEvent("Barrow Deeps", { n = 2, core = raid, title = "Reserve raid" })
enterRaid("The Barrow Deeps", 3052)
lockout("The Barrow Deeps", 3052, 4711)
bossDies(3491, "Chillhowl") wait(2)
expect(F.guild.lootChoice and #F.guild.lootChoice.list == 2, "the addon does not guess")
slash("/rmf loot") wait(.5)
expectText("Choose event")
click("Choose event") wait(.3)
expectText("Reserve raid")
saveScene("01-choose")
for _, id in ipairs(F.guild.lootChoice.list) do if id == b then F.guild.chooseEvent(id) end end
wait(1)
expectNoText("Choose event")
expect(F.guild.db.EVENTS["l:" .. b] and not F.guild.db.EVENTS["l:" .. a], "the boss is on the chosen event")
later(600)
bossDies(3489, "Khalith the Dreadspinner") wait(2)
expect(#F.guild.db.EVENTS["l:" .. b].run.bosses == 2 and not F.guild.lootChoice, "the next boss follows by the Raid ID")
-- Not chosen in time: outside the raid the table opens for the choice alone.
local choice = { n = me, run = L.run, list = { a, b } }
exitRaid() leaveGroup() wait(1)
expect(L.blocked() and not L.visible(), "outside a raid the table is closed")
F.guild.lootChoice = choice
slash("/rmf loot") wait(.5)
expectText("Choose the event for this raid. Its loot will be in the calendar.") expectText("0-4711")
expect(not L.view and not L.boss, "no loot of the raid") saveScene("02-after-the-raid")
click("Choose event") wait(.3) click("Reserve raid") wait(1)
expect(not F.guild.lootChoice and not L.visible(), "the choice closes the table")
noErrors()
