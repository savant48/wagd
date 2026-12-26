-- RL-41: one fight, several corpses (Council of Thorns), and adds that keep the raid in combat after the kill.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local ev = raidEvent("Hyjal Summit", { core = raid })
enterRaid("Hyjal Summit", 2981)
lockout("Hyjal Summit", 2981, 4711)
-- 1. Two of the four bosses drop an item each, the same one, and a third corpse another one.
bossDies(3347, "Council of Thorns")
openLoot({ 279488 }, 101) closeLoot()
openLoot({ 279488 }, 102) closeLoot()
openLoot({ 279490 }, 103)
local b = L.run.bosses[1]
expect(#L.run.bosses == 1 and b.name == "Council of Thorns", "one fight is one boss: " .. #L.run.bosses)
expect(#b.drops == 3, "items of every corpse are in its table: " .. #b.drops)
expect(b.drops[1].copy == 1 and b.drops[2].copy == 2, "the same item from two corpses is two copies")
closeLoot() openLoot({ 279488 }, 101)
expect(#b.drops == 3, "a corpse opened again adds nothing: " .. #b.drops)
expect(L.bindings[b.drops[1]] and not L.bindings[b.drops[2]], "and it gives its own copy")
L.open() wait(.3) saveScene("01-council")
receivesLoot(raid[2], 279488, 1) closeLoot()
-- The first corpse is empty now; the second one still has its copy.
openLoot({ 279488 }, 102)
expect(#b.drops == 3 and L.bindings[b.drops[2]], "the second copy is still in the second corpse")
receivesLoot(raid[3], 279488, 1) closeLoot()
openLoot({ 279490 }, 103) receivesLoot(raid[4], 279490, 1) closeLoot() wait(24)
local l = F.guild.db.EVENTS["l:" .. ev]
expect(l and #l.run.bosses == 1 and #l.run.bosses[1].drops == 3, "one boss with three items on the event")
expect(l and l.run.bosses[1].drops[1].winner == raid[2] and l.run.bosses[1].drops[2].winner == raid[3], "each copy has its own recipient")
-- 2. The next boss is dead, its adds are not: cards wait for the end of combat.
bossDies(3348, "Nythus the Dreambound")
G.InCombatLockdown = function() return true end
fire("PLAYER_REGEN_DISABLED")
openLoot({ 278475 }, 104)
local c = L.run.bosses[2]
click("Start all") wait(.5)
expect(c.drops[1].started and not (G.RaidManagerForeverLootVote and G.RaidManagerForeverLootVote:IsShown()), "voting is on, no card over the fight")
G.InCombatLockdown = function() return false end
fire("PLAYER_REGEN_ENABLED") wait(1.5)
expect(G.RaidManagerForeverLootVote and G.RaidManagerForeverLootVote:IsShown(), "the card opens when combat ends")
receivesLoot(raid[2], 278475, 1) closeLoot()
-- 3. The same with chat shut by the game: Start waits by itself.
bossDies(3338, "Old Gloomlurker")
G.InCombatLockdown = function() return true end
local locked = F.locked
F.locked = function() return true end
openLoot({ 278426 }, 105)
local d = L.run.bosses[3]
click("Start all") wait(.3) click("Start all") wait(.5)
expect(not d.drops[1].started, "nothing starts while chat is shut")
saveScene("02-start-waits")
F.locked = locked
G.InCombatLockdown = function() return false end
fire("PLAYER_REGEN_ENABLED") wait(1.5)
expect(d.drops[1].started, "it starts by itself after combat")
expect(G.RaidManagerForeverLootVote and G.RaidManagerForeverLootVote:IsShown(), "with the card")
saveScene("03-after-combat")
noErrors()
