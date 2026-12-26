-- RL-25: the note on a card: typed before the answer, Cyrillic, too long; how the leader reads it.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
openLoot({ 278913, 278933 })
click("Loot Table") wait(.3) click("Start all") wait(.5)
local card = G.RaidManagerForeverLootVote
click(card.letter) wait(.3)
card.edit:SetText(("нотатка |cffff0000 "):rep(9)) wait(.2)
saveScene("01-typing")
click(card.actions[2]) wait(.5)
local b = L.run.bosses[1]
local note = b.drops[1].rows[me].note
print("note bytes", note and #note, note)
expect(note and #note <= 150 and not note:find("|", 1, true), "cut to 150 bytes, no codes")
expect(#sentRaid("N") >= 1, "sent with the answer")
click("My answer") wait(.3)
expect(card.edit:GetText() == note, "the note is there again")
hover(card.letter) wait(.2) saveScene("02-saved")
noErrors()
