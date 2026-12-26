-- RL-17: the next boss is killed before the last item of the first one is given.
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
receivesLoot(raid[2], 279493, 1) wait(24)
expect(onEvent() == "Chillhowl 1/2", "on the event with an item left: " .. onEvent())
closeLoot()
-- The pull goes on, the second item waits in the corpse.
bossDies(3002, "Khalith the Dreadspinner")
wait(1)
receivesLoot(raid[3], 278555) wait(24)
expect(L.run.bosses[1].drops[2].winner == raid[3] and #L.run.bosses[2].drops == 0, "the late item stays with its own boss")
expect(onEvent() == "Chillhowl 2/2, Khalith the Dreadspinner 0/0", "both bosses on the event: " .. onEvent())
L.open() L.select(L.run, L.run.bosses[1], L.run.bosses[1].drops[2]) wait(.3)
saveScene("01-late-item")
openLoot({ 279496, 278664, 278659 }, 77)
L.select(L.run, L.run.bosses[2], L.run.bosses[2].drops[1]) wait(.2)
receivesLoot(raid[4], 279496, 1) wait(1)
receivesLoot(raid[5], 278664, 2) wait(24)
expect(onEvent() == "Chillhowl 2/2, Khalith the Dreadspinner 2/3", "two of three given: " .. onEvent())
saveScene("02-one-item-left")
key("ESCAPE") wait(.2)
if not F.mainVisible() then slash("/rmf") end wait(1) nav("Calendar") wait(1) saveScene("03-event")
noErrors()
