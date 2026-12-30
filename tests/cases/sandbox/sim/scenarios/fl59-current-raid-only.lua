-- FL-59: /rmf loot shows only the raid that goes on, this evening's bosses; past raids are in the calendar.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local BD, HINT = "The Barrow Deeps", "No kills this evening. Past raids are in the calendar."
local function boss(id, n, items, to)
    bossDies(id, n) openLoot(items)
    for i, item in ipairs(items) do if to[i] then receivesLoot(raid[to[i]], item, i) end end
    closeLoot() later(400)
end
-- Last week
enterRaid(BD, 3052) lockout(BD, 3052, 4711)
boss(3491, "Chillhowl", { 279493, 278555 }, { 2, 3 }) boss(3489, "Khalith the Dreadspinner", { 279496 }, { 4 })
exitRaid() later(604800) W.saved = nil
-- A new raid before its first kill
enterRaid(BD, 3052) wait(1)
slash("/rmf loot") wait(.5)
expect(L.visible() and not L.view, "nothing of the last raid")
expectText(HINT) expectText("Barrow Deeps") expectNoText("4711") expectNoText("Khalith the Dreadspinner")
saveScene("01-before-first-kill")
click("Barrow Deeps") wait(.3)
expectNoText("4711") expect(not G.RaidManagerForeverLootWindow.menu:IsShown(), "the raid is not a list")
-- The open table follows to the first kill
lockout(BD, 3052, 4998)
bossDies(3491, "Chillhowl") wait(1)
expect(L.view == L.run and L.boss.name == "Chillhowl", "the open table turns to the kill")
openLoot({ 279493, 278555, 278666 }) receivesLoot(raid[2], 279493, 1) closeLoot() later(400)
bossDies(3489, "Khalith the Dreadspinner") openLoot({ 279496, 279497 }) wait(.5)
slash("/rmf loot") wait(.5)
click("Khalith the Dreadspinner") wait(.3)
expectText("Chillhowl  (3)") saveScene("02-bosses-of-the-evening")
click("Chillhowl  (3)") wait(.3)
expect(L.boss.name == "Chillhowl" and L.leader(L.boss), "an earlier boss with loot left can still be handed out")
-- Out and back within the hour
local run = L.run
exitRaid() wait(1) -- the game closes the window on a loading screen
slash("/rmf loot") wait(.5)
expect(L.visible() and L.view == run and #L.tonight(run) == 2, "outside for a moment it is the same raid")
saveScene("03-outside")
enterRaid(BD, 3052) wait(1)
-- The next day under the same Raid ID
exitRaid() L.hideTable() later(72000) enterRaid(BD, 3052) wait(1)
slash("/rmf loot") wait(.5)
expect(L.run == run and not L.boss and #run.bosses == 2, "yesterday's bosses are on record, not in the table")
expectText(HINT) expectText("4998") saveScene("04-next-day")
boss(3486, "Elder Tangleclaw", { 279497 }, { 5 }) wait(.3)
click("Elder Tangleclaw") wait(.3)
expect(#L.tonight(run) == 1 and #run.bosses == 3, "one boss this evening, three on record") saveScene("05-next-day-bosses")
-- Another language
F.language, G.RaidManagerForeverDB.language = "uk", "uk" F.relabel() L.refresh() wait(.5) saveScene("06-ukrainian")
noErrors()
