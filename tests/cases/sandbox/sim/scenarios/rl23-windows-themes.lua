-- RL-23: the main window next to the loot, Esc, and both themes.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
openLoot({ 278913, 278933, 279493 })
click("Loot Table") wait(.3) click("Start all") wait(.5)
local function state(tag) print(tag, "table", L.visible(), "card", G.RaidManagerForeverLootVote:IsVisible(), "main", F.mainVisible()) end
state("1 voting")
slash("/rmf") wait(1) state("2 /rmf") saveScene("01-main-over-loot")
slash("/rmf") wait(.7) state("3 /rmf again")
slash("/rmf loot") wait(.5) state("4 /rmf loot")
F.ThemeManager.apply("modern") wait(.5) saveScene("02-modern")
F.ThemeManager.apply("hybrid") wait(.5) saveScene("03-hybrid")
key("ESCAPE") wait(.3) state("5 one Esc")
key("ESCAPE") wait(.3) state("6 two Esc")
voteFrom(raid[2], L.run.bosses[1].wire, { { 278913, 1, 2 } })
slash("/rmf loot") wait(.3)
click("My answer") wait(.3) state("7 My answer")
expect(G.RaidManagerForeverLootVote:IsVisible(), "a closed card comes back with My answer")
reload() wait(3)
F = addon() L = F.Loot
-- FINDING C-11: an unanswered card should come back by itself after /reload.
local c = G.RaidManagerForeverLootVote
print("8 after /reload: live", L.live(L.run.bosses[1]), "card", c and c:IsVisible(), "notice", G.RaidManagerForeverLootNotice and G.RaidManagerForeverLootNotice:IsVisible())
slash("/rmf loot") wait(.3) click("My answer") wait(.3)
expect(G.RaidManagerForeverLootVote:IsVisible(), "My answer brings the card back after /reload")
noErrors()
