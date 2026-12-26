-- RL-20: green armour and grey weapons from trash after a boss, and before the first one.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local ev = raidEvent("Barrow Deeps", { core = raid })
-- The sandbox has no equip slot for these; the game answers INVTYPE_CHEST for a green vest.
local instant = G.C_Item.GetItemInfoInstant
G.C_Item.GetItemInfoInstant = function(id)
    local a = { instant(id) }
    if id == 60 or id == 799 then a[4] = "INVTYPE_CHEST" end
    return unpack(a, 1, 7)
end
W.colors = { [60] = "1eff00", [799] = "ffffff" }
enterRaid("Barrow Deeps", 2900)
print("tracked: green", L.track(60), "white", L.track(799), "schematic 18291", L.track(18291), "linen 2589", L.track(2589), "token", L.track(279031))
lockout("Barrow Deeps", 2900, 4711)
openLoot({ 799 }) wait(.5)
expect(not L.run or #L.run.bosses == 0, "trash before the first boss leaves nothing")
receivesLoot(raid[5], 799, 1) wait(3)
closeLoot() later(60)
bossDies(3001, "Chillhowl")
expect(#L.run.bosses == 1 and #L.run.bosses[1].drops == 0, "only the boss itself")
openLoot({ 278666, 278656 }) wait(.3)
receivesLoot(raid[2], 278666, 1) receivesLoot(raid[3], 278656, 2) wait(2)
closeLoot()
local function onEvent() local l = F.guild.db.EVENTS["l:" .. ev] local x = l and l.run.bosses[#l.run.bosses] return x and x.name .. " " .. #x.drops end
print("1 the boss is done:", onEvent())
if G.RaidManagerForeverLootNotice then G.RaidManagerForeverLootNotice:Hide() end
slash("/rmf") wait(1)
expect(F.mainVisible(), "reading the calendar")
later(300)
openLoot({ 60, 2589 }) wait(.5)
local b = L.run.bosses[#L.run.bosses]
expect(#b.drops == 2 and F.mainVisible() and not (G.RaidManagerForeverLootNotice and G.RaidManagerForeverLootNotice:IsVisible()), "a green vest: no drop, no invitation, the calendar stays")
saveScene("01-notice-for-trash")
receivesLoot(raid[6], 799) receivesLoot(raid[4], 60, 1) wait(2)
expect(#b.drops == 2, "what raiders pick up from trash is not the boss's: " .. #b.drops)
wait(20) expect(onEvent() == "Chillhowl 2", "nor on the event: " .. tostring(onEvent()))
noErrors()
