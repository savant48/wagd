-- LOOT-104, LOOT-106: the raider's side: the card turns into Roll, the same button in the table, the result; an unseen roll; a fight; Restart.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
F.assign(279034, F.slot(279034), 1)
local raid = raidOf(10, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
expect(F.guild.put("ROSTERS", "test:1", { owner = me, core = raid, bench = {}, size = 10, name = "Evening Ten" }, "ROSTER_UPD"), "roster")
F.bonus.add(me, 10, "test:1")
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
startFrom(rl, b.at, { 279034 }, 3) wait(.5)
local d = b.drops[1]
local card = G.RaidManagerForeverLootVote
voteFrom(raid[10], b.wire, { { 279034, 1, 1, 1 } })
click(card.boxLabel) wait(.2)
click(card.actions[1]) wait(.3)
expect(d.rows[me].answer == 1 and not card:IsShown(), "Need, the card is gone")
-- The leader's table as the packet C carries it. rolls: name -> number.
local names = {}
for name in pairs(d.rows) do names[#names + 1] = name end
table.sort(names)
local str, code = table.concat(names, ":"), 0
for i = 1, #str do code = (code * 31 + str:byte(i)) % 1000000007 end
local function tableFrom(rolled, round)
    local out = {}
    for i, name in ipairs(names) do out[i] = rolled[name] and ("%02d"):format(rolled[name] % 100) or "--" end
    local extra = ""
    for i, name in ipairs(names) do if name == me and rolled[me] then extra = ":" .. F.encode(i, 1) .. F.encode(10 + 2048, 2) end end
    raidPacket(rl, ("C:%d:279034:1:%d:%d:%s%s"):format(b.wire, round or 0, code, table.concat(out), extra))
end
raidPacket(raid[10], ("C:%d:279034:1:0:%d:%s"):format(b.wire, code, ("--"):rep(#names)))
expect(not d.calling, "only the leader opens the rolls")
tableFrom({}) wait(.5)
expect(card:IsShown() and card.roll:IsShown() and card.roll:IsEnabled(), "the card is back with Roll")
expect(not card.actions[1]:IsShown(), "without the answers")
G.GameTooltip:Hide() if G.RaidManagerForeverQuickPanel then G.RaidManagerForeverQuickPanel:Hide() end saveScene("pr-7-raider-card")
click("Loot Table") wait(.5)
local win = G.RaidManagerForeverLootWindow
expect(win.reply:IsShown() and not win.call:IsShown() and not win.roll:IsShown(), "in the table only the player's own Roll")
tableFrom({ [raid[10]] = 48 }) wait(.3)
G.GameTooltip:Hide() if G.RaidManagerForeverQuickPanel then G.RaidManagerForeverQuickPanel:Hide() end saveScene("pr-8-raider-table")
F.language = "uk" F.relabel() L.refresh() wait(.3)
G.GameTooltip:Hide() if G.RaidManagerForeverQuickPanel then G.RaidManagerForeverQuickPanel:Hide() end saveScene("pr-9-raider-table-uk")
F.language = "en" F.relabel() L.refresh() wait(.3)
W.dice = 83
click(card.roll) wait(.3)
expect(W.rolled == 1, "the game's own roll, once")
expect(not card.roll:IsEnabled() and not win.reply:IsShown(), "no second click")
tableFrom({ [raid[10]] = 48, [me] = 83 }) wait(.3)
expect(d.rows[me].roll == 83 and L.total(d.rows[me]) == 93 and L.rollState(b, d) == "done", "in the leader's table")
G.GameTooltip:Hide() if G.RaidManagerForeverQuickPanel then G.RaidManagerForeverQuickPanel:Hide() end saveScene("pr-10-raider-rolled")
-- Restarted: the answers are back on the card; then the leader misses a roll.
raidPacket(rl, ("X:%d:279034:1:1"):format(b.wire)) wait(.3)
expect(card.actions[1]:IsShown() and not card.roll:IsShown() and not d.rows[me].roll, "answers again")
tableFrom({}, 1) wait(.3)
rolls(me, 20) wait(.3)
expect(L.rollState(b, d) == "sent", "typed /roll counts for the button too")
wait(9) tableFrom({}, 1) wait(.3)
expect(L.rollState(b, d) == "lost" and card.roll:IsEnabled(), "not seen: roll again")
G.GameTooltip:Hide() if G.RaidManagerForeverQuickPanel then G.RaidManagerForeverQuickPanel:Hide() end saveScene("pr-11-raider-lost")
lockdown(true) wait(1.5) L.refresh() wait(.2)
expect(not card.roll:IsEnabled(), "chat is shut: the button waits")
lockdown(false) wait(1.5)
expect(card.roll:IsEnabled(), "and works again")
receivesLoot(raid[10], 279034) wait(.5)
expect(not card:IsShown() and not win.reply:IsShown(), "given: nothing to roll for")
noErrors()
