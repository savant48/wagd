-- FL-23, LOOT-91: the calendar history of a whole raid: bosses with their items, a bonus roll, an item
-- nobody got, a boss without loot, one item's table and Back, in both languages.
openAddon()
slash("/rmf")
local F = addon()
local L = F.Loot
local raid = raidOf(10, { master = rmfWorld.me })
local classes = { "WARRIOR", "PRIEST", "DRUID", "ROGUE", "SHAMAN", "HUNTER", "PALADIN", "WARLOCK", "MAGE" }
local now = G.GetServerTime()
local names = { "Chillhowl", "Elder Tangleclaw", "Amethrax", "Khalith the Dreadspinner", "Well of Sorrow", "Ravus and Darlissa", "Del'lynar Songwood", "Sonya Darkhallow" }
local ids = { { 279493, 278555 }, { 278666, 278656 }, { 278668, 278615 }, { 278659, 278913 }, {}, { 278933, 278649 }, { 278555, 278666 }, { 278656, 278668 } }
local run = { started = now - 7000, raid = "Barrow Deeps", lockID = "524550144-21271679", bosses = {} }
for i, name in ipairs(names) do
    local b = { name = name, id = i, at = now - 7000 + i * 600, players = {}, drops = {} }
    for k, n in ipairs(raid) do b.players[n] = classes[(k - 1) % 9 + 1] end
    for k, id in ipairs(ids[i]) do
        local who = raid[(i + k * 3) % 10 + 1]
        local rows = {}
        for r, n in ipairs(raid) do rows[n] = { name = n, class = b.players[n], gear = { 0, 0 }, answer = r % 3 + 1, roll = 20 + (r * 7 + i) % 60 } end
        if (i + k) % 3 == 0 then rows[who].roll, rows[who].bonus = 73, 10 end
        if (i + k) % 4 == 0 then rows[who].roll, rows[who].answer = nil, nil end
        b.drops[k] = { id = id, copy = 1, index = k, at = b.at, started = b.at, rules = 15, rows = rows, log = {},
            winner = not (i == 2 and k == 2) and who or nil, awarded = b.at + 60 }
    end
    run.bosses[i] = b
end
if not F.mainVisible() then slash("/rmf") end
nav("Calendar") wait(1)
L.openEvent(run, function() end) wait(.5)
local board = F.hub.dialog.content
local list = board.list.scrolls.raid
for _, text in ipairs({ "Chillhowl", "Elder Tangleclaw", "RECEIVED BY", "Not given", "Bosses 8   /   Items 14" }) do expectText(text) end
expectText("83  (") -- the winner's roll with the bonus
saveScene("01-list")
list:scrollTo(list.limit) wait(.3)
expectText("Sonya Darkhallow")
saveScene("02-end")
list:scrollTo(150) wait(.2)
click(raid[(3 + 3) % 10 + 1]) wait(.3)
expect(board.state.drop ~= nil, "a row opens its item")
expectText("Received by") expectText("Back")
saveScene("03-item")
click("Back") wait(.3)
expect(not board.state.drop and list.offset == 150, "Back keeps the place: " .. list.offset)
expectText("No drops recorded")
saveScene("04-back")
F.hub.close()
F.language, G.RaidManagerForeverDB.language = "uk", "uk" F.relabel()
F.refresh() wait(.5) L.openEvent(run, function() end) wait(.5)
saveScene("05-ukrainian")
noErrors()
