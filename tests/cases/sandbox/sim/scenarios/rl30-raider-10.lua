-- RL-30: a raider without any rights, 10 players: the leader's start packet, cards, notes, answers, rolls, the award.
openAddon()
slash("/rmf")
rmfWorld.members[1].rank, rmfWorld.members[1].rankName = 3, "Raider"
local F = addon()
local me = rmfWorld.me
local L = F.Loot
F.assign(278615, F.slot(278615), 1)
F.assign(278664, F.slot(278664), 2)
F.assign(278659, F.slot(278659), 3)
local raid = raidOf(10, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
openLoot({ 278615, 278659 }) -- the raider opens the corpse
expect(#b.drops == 2 and not b.wire, "a raider's own look into the corpse only records it")
expectNoText("Loot Table")
closeLoot()
slash("/rmf")
wait(1)
expect(G.RaidManagerForeverWindow:IsShown(), "the main window is open")
startFrom(rl, b.at, { 278615, 278664, 278659, 204, 279493, 18203 }, 3) -- one ID is unknown
expect(#b.drops == 2, "a packet with an item nobody tracks is refused whole: " .. #b.drops)
startFrom(rl, b.at, { 278615, 278664, 278659, 18204, 279493 }, 3)
wait(.5)
expect(#b.drops == 5, "five drops: " .. #b.drops)
expect(not G.RaidManagerForeverWindow:IsShown(), "the main window steps aside")
expectText("Wishlist   /   P1")
expectText("Need requires P1 on your wishlist")
expectText("Loot Table")
expect(b.drops[5].rows[me].auto, "mail is an auto pass for a mage")
expect(#sentRaid("V") == 1, "the auto pass is sent at once: " .. #sentRaid("V"))
saveScene("01-cards")
local function card(id)
    for i = 1, 6 do
        local c = G["RaidManagerForeverLootVote" .. (i == 1 and "" or i)]
        if c and c:IsShown() and c.drop and c.drop.id == id then return c end
    end
end
-- Need is dead without a wish.
click(card(18204).actions[1])
expect(card(18204) ~= nil and not b.drops[4].rows[me].answer, "Need without a wish does nothing")
-- A note, then the answer.
click(card(278615).letter)
card(278615).edit:SetText("Закриваю сет, |cffff0000бо стара синя")
wait(.2)
saveScene("02-note")
click(card(278615).actions[1])
expect(b.drops[1].rows[me].answer == 1 and b.drops[1].rows[me].note == "Закриваю сет, /cffff0000бо стара синя", "Need with the note: " .. tostring(b.drops[1].rows[me].note))
expect(#sentRaid("N") == 1, "a note goes in an N packet")
click(card(278664).actions[2])
click(card(278659).actions[3])
expect(card(18204) and not card(278664) and not card(278659), "answered cards go")
click(card(18204).close)
wait(.2)
expect(not card(18204), "X closes a card")
expect(not b.drops[4].rows[me].answer, "and answers nothing")
saveScene("03-one-notice-left")
click("Loot Table")
wait(.5)
expectText("Live   /   Read only")
expectNoText("Give Loot")
expectNoText("Start all")
expectText("My answer")
saveScene("04-table-read-only")
-- Change an answer: Need -> Offspec.
click("My answer")
wait(.3)
expect(card(278615) ~= nil, "My answer brings the card back")
expect(card(278615).edit:GetText() == b.drops[1].rows[me].note, "with the note")
saveScene("05-change-answer")
click(card(278615).actions[3])
expect(b.drops[1].rows[me].answer == 3, "the answer is changed")
expect(b.drops[1].rows[me].note ~= nil, "the note stays")
for i = 2, 10 do voteFrom(raid[i], b.wire, { { 278615, 1, i % 3 + 2 }, { 278664, 1, 4 } }) end
wait(.3)
local names, code = {}, 0
for n in pairs(b.drops[1].rows) do names[#names + 1] = n end
table.sort(names)
local s = table.concat(names, ":")
for i = 1, #s do code = (code * 31 + s:byte(i)) % 1000000007 end
raidPacket(rl, table.concat({ "R", b.wire, 278615, 1, code, "55014200171099082376" }, ":"))
wait(.3)
expect(b.drops[1].rolled and b.drops[1].roller == rl, "rolls arrive")
expectText("Rolled by")
saveScene("06-rolls")
receivesLoot(rl, 278615)
wait(.3)
expectText("Assigned")
expectText("Received by")
expectNoText("My answer")
saveScene("07-awarded")
expect(not F.guild.db.EVENTS["l:x"] and #sentPackets("LOOT_FINAL") == 0, "a raider publishes nothing")
noErrors()
