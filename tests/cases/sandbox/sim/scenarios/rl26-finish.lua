-- RL-26: Finish Distribution with items left in the corpse, and a click while an item is being given.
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
openLoot({ 279493, 278555, 278666 })
click("Loot Table") wait(.3) click("Start all") wait(.5)
local b = L.run.bosses[1]
click(raid[2]) click("Give Loot") wait(.2) click("Confirm give") wait(.2)
click("Finish Distribution") wait(.3)
print("1 Finish while an item is being given: closed", b.closed, "distributed", b.distributed)
receivesLoot(raid[2], 279493, 1) wait(2)
click("Finish Distribution") wait(1)
-- FINDING C-2: two items are left; it should ask, and the corpse should reopen the same boss.
print("2 one click on Finish with 2 items left: closed", b.closed ~= nil, "event", onEvent())
expect(b.closed, "the boss is finished")
expectNoText("Finish Distribution")
saveScene("01-finished")
openLoot({ 278555, 278666 }, W.corpse) wait(.5)
print("3 the same corpse again: bosses", #L.run.bosses, L.run.bosses[#L.run.bosses].name, "drops", #L.run.bosses[#L.run.bosses].drops)
L.open() wait(.3) saveScene("02-same-corpse")
receivesLoot(raid[3], 278555, 1) receivesLoot(raid[4], 278666, 2) wait(1)
print("4 event", onEvent())
noErrors()
