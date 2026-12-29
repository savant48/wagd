-- RL-35: every button of the /rmf dev panel, without a group; every boss of every raid can be killed; nothing is sent or saved.
openAddon()
slash("/rmf")
local F = addon()
local L = F.Loot
local sentBefore = #rmfWorld.sent
slash("/rmf dev")
wait(1)
local panel = G.RaidManagerForeverDeveloper
expect(panel and panel:IsShown(), "the panel opens without a group")
-- The nth button of the panel with this text, from the top.
local function dev(text, n)
    local found = {}
    for _, c in ipairs({ panel:GetChildren() }) do
        if c.label and c:IsVisible() and c.label:GetText() == text then found[#found + 1] = c end
    end
    table.sort(found, function(a, b) return a:GetTop() > b:GetTop() end)
    return found[n or 1]
end
local function press(text, n) click(dev(text, n)) wait(.15) end
local function boss() return F.preview.run and F.preview.run.bosses[#F.preview.run.bosses] end
saveScene("01-panel")
-- No drops chosen: no kill.
press("Clear")
expect(not dev("Kill boss"):IsEnabled(), "Clear switches Kill boss off")
press("Random 3")
press("Kill boss")
expect(F.preview.killed and #boss().drops == 3, "Random 3: three drops")
expectText("Loot Table")
-- Every boss of every raid.
local killed, trash = 0, 0
for r = 1, #F.raids do
    local count = 0
    for _, b in ipairs(F.raids[r].bosses) do if not b.group then count = count + 1 else trash = trash + 1 end end
    for i = 1, count do
        press("Random 3")
        press("Kill boss")
        if F.preview.killed and F.preview.boss.name == boss().name and #boss().drops >= 1 then killed = killed + 1 end
        press(">", 2)
    end
    expect(F.preview.boss == F.raids[r].bosses[1], "the bosses go round, Trash is passed over")
    press(">", 1)
end
expect(killed == 23, "bosses killed: " .. killed)
expect(trash == 2, "Trash cannot be chosen in the panel: " .. trash .. " lists")
-- Two copies of one item (Chillhowl again).
press("Clear")
click("[Item 18204]") -- a cloak: the tester, a mage, can use it
press("+ Copy")
press("+ Copy")
press("Kill boss")
expect(#boss().drops == 3 and boss().drops[3].copy == 3, "+ Copy: three copies")
press("Loot Table")
wait(.3)
local d = boss().drops[1]
-- Raid Leader's view.
click("Start all")
wait(.3)
expect(d.started and boss().drops[3].started, "started")
saveScene("02-leader")
press("Re-roll / Simulate votes")
expect(d.rolled, "votes and rolls")
press("Award loot")
expect(d.winner ~= nil, "awarded")
press("Undo award")
expect(d.winner == nil, "undone")
press(">", 3) -- the second copy
press(">", 4) -- another candidate
press("Award loot")
expect(boss().drops[2].winner ~= nil and not d.winner, "the item picker moves to the second copy")
saveScene("03-awarded")
-- Raider's view.
press("View as: Raid Leader")
wait(.3)
expectText("View as: Raider")
press("Kill boss")
wait(.3)
expect(not boss().drops[1].started, "a raider waits")
expectNoText("Give Loot")
press("Start vote (RL)")
wait(.3)
expect(boss().drops[1].started, "the pretended leader starts")
expect(G.RaidManagerForeverLootVote:IsShown(), "a card for the raider")
press("Roll (RL)")
expect(boss().drops[1].rolled, "and rolls")
click("Offspec")
saveScene("04-raider")
-- The simulated raiders roll one after another, I by the button.
press("Loot Table") wait(.2)
local own = boss().drops[3]
L.select(F.preview.run, boss(), own) wait(.2)
if not L.wants(own.rows[F.preview.name]) then expect(L.vote(boss(), own, 2), "an answer") end
press("Players roll (RL)")
expect(own.calling and L.canRoll(boss(), own), "the button is there")
expect(L.rollMine(boss(), own) == nil and own.rows[F.preview.name].roll, "my roll counts")
wait(4)
expect(L.rolledCount(own) >= 2, "others rolled too")
saveScene("04-raider-rolls")
press("Test views")
wait(.5)
expect(F.mainVisible(), "Test views opens the wishlist pages")
saveScene("05-test-views")
press("Reset test")
wait(.3)
expect(not F.preview.killed and not F.preview.run, "Reset test clears the history")
press("Exit test")
wait(.5)
expect(not F.preview and not panel:IsShown(), "Exit test")
expect(next(L.history) == nil, "no raid history is saved")
for i = sentBefore + 1, #rmfWorld.sent do expect(rmfWorld.sent[i].prefix ~= "FWL1", "nothing about loot is sent") end
expect(#sentPackets("LOOT_FINAL") == 0, "no final either")
noErrors()
