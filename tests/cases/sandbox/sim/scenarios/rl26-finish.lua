-- RL-26: items left in the corpse: the boss is on the event at once and the corpse reopens the same boss.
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
receivesLoot(raid[2], 279493, 1) wait(24)
expectNoText("Finish Distribution")
expect(onEvent() == "Chillhowl 1/3", "the boss is on the event with items left: " .. onEvent())
saveScene("01-on-event")
closeLoot() wait(.3)
openLoot({ 278555, 278666 }, W.corpse) wait(.5)
expect(#L.run.bosses == 1 and #L.run.bosses[1].drops == 3, "the same corpse is the same boss, no new items")
L.open() wait(.3) saveScene("02-same-corpse")
receivesLoot(raid[3], 278555, 1) receivesLoot(raid[4], 278666, 2) wait(24)
expect(onEvent() == "Chillhowl 3/3", "everything given is on the event: " .. onEvent())
noErrors()
