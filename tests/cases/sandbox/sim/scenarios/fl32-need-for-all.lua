-- LOOT-60: a bag, a mount and a recipe: Need is open without a wishlist priority.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
enterRaid("Onyxia's Lair", 249)
lockout("Onyxia's Lair", 249, 4712)
bossDies(1084, "Onyxia")
openLoot({ 17966, 280603, 18291 })
click("Loot Table") wait(.3) click("Start all") wait(.5)
local b = L.run.bosses[1]
expect(#b.drops == 3, "bag, mount and recipe are on the boss")
local card = G.RaidManagerForeverLootVote
for _, d in ipairs(b.drops) do expect(d.rows[me] and not d.rows[me].auto and not d.rows[me].p, "no auto pass, no priority: " .. d.id) end
click(card.letter) wait(.3)
expectText("Everyone can Need this item")
saveScene("01-need-card")
click(card.actions[1]) wait(.5)
expect(b.drops[1].rows[me].answer == 1, "Need is recorded")
noErrors()
