-- RL-17: items left: Finish Distribution, and the next boss killed before the last item is given.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local ev = raidEvent("Barrow Deeps", { core = raid })
local function onEvent()
    local l, out = F.guild.db.EVENTS["l:" .. ev], {}
    for _, b in ipairs(l and l.run.bosses or {}) do local n = 0 for _, d in ipairs(b.drops) do if d.winner then n = n + 1 end end out[#out + 1] = b.name .. " " .. n .. "/" .. #b.drops end
    return table.concat(out, ", ")
end
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
openLoot({ 279493, 278555 })
click("Loot Table") wait(.3) click("Start all") wait(.5)
receivesLoot(raid[2], 279493, 1) wait(2)
print("1 one of two given, no Finish:", onEvent())
closeLoot()
-- The pull goes on, the second item waits in the corpse.
bossDies(3002, "Khalith the Dreadspinner")
wait(1)
receivesLoot(raid[3], 278555) wait(1)
print("2 next boss dead, then the old item is given: old", L.run.bosses[1].drops[2].winner, "new boss drops", #L.run.bosses[2].drops, "event:", onEvent())
-- FINDING C-4: Chillhowl should be on the event.
L.open() L.select(L.run, L.run.bosses[1], L.run.bosses[1].drops[2]) wait(.3)
saveScene("01-old-boss-closed")
expectNoText("Finish Distribution")
openLoot({ 279496, 278664, 278659 }, 77)
L.select(L.run, L.run.bosses[2], L.run.bosses[2].drops[1]) wait(.2)
receivesLoot(raid[4], 279496, 1) wait(.5)
local shown
shown = G.RaidManagerForeverLootWindow and L.leader(L.run.bosses[2]) and not L.run.bosses[2].distributed
-- FINDING C-1: two items are still in the corpse, so the button should be there.
print("3a Finish button on the new boss", shown, "distributed", L.run.bosses[2].distributed)
wait(1.5)
print("3 finished with items left:", onEvent())
saveScene("02-no-finish-button")
receivesLoot(raid[5], 278664, 2) wait(1)
print("4 an item given after Finish:", L.run.bosses[2].drops[2].winner, onEvent())
key("ESCAPE") wait(.2)
if not F.mainVisible() then slash("/rmf") end wait(1) nav("Calendar") wait(1) saveScene("03-event-without-first-boss")
noErrors()
