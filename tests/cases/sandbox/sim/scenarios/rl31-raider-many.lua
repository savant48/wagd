-- RL-31: a raider with 10 cards at once, two copies, a token and the quest head, small screens, 40 players, both themes, Ukrainian.
openAddon()
slash("/rmf")
local F = addon()
local L, me = F.Loot, rmfWorld.me
expect(F.assignPair(18422, 18403, 1), "head and ring wished")
F.assign(279034, F.slot(279034), 1)
local raid = raidOf(40, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
enterRaid("Onyxia's Lair", 249, { size = 40 })
lockout("Onyxia's Lair", 249, 99)
bossDies(1084, "Onyxia")
local b = L.run.bosses[1]
startFrom(rl, b.at, { 18422, 279034, 279034, 278615, 278664, 278659, 18204, 278934, 278962, 278664 }, 3)
wait(.5)
expect(#b.drops == 10, "ten drops")
local function cards()
    local n, off = 0, 0
    local w, h = G.UIParent:GetWidth(), G.UIParent:GetHeight()
    for i = 1, 16 do
        local c = G["RaidManagerForeverLootVote" .. (i == 1 and "" or i)]
        if c and c:IsShown() then
            n = n + 1
            local k = c:GetEffectiveScale() / G.UIParent:GetEffectiveScale()
            if c:GetLeft() * k < -1 or c:GetRight() * k > w + 1 or c:GetTop() * k > h + 1 or c:GetBottom() * k < -1 then off = off + 1 end
        end
    end
    return n, off
end
local n, off = cards()
expect(n == 10 and off == 0, ("cards %d, off screen %d"):format(n, off))
saveScene("01-ten-cards")
click("Loot Table")
wait(.5)
n, off = cards()
expect(n == 10 and off == 0, ("with the table: cards %d, off screen %d"):format(n, off))
saveScene("02-ten-cards-table")
local c = G.RaidManagerForeverLootVote
expect(c:GetEffectiveScale() > 0, "scale " .. c:GetEffectiveScale())
screen(1366, 768)
wait(.5)
L.refresh()
n, off = cards()
expect(n == 10 and off == 0, ("1366x768: cards %d, off screen %d, scale %.2f"):format(n, off, c:GetScale()))
saveScene("03-small-screen")
rmfScale = c:GetScale()
slash("/rmf settings")
wait(.5)
click("115%")
wait(.3)
slash("/rmf")
wait(.5)
n, off = cards()
expect(n == 10 and off == 0, ("1366x768 at 115%%: cards %d, off screen %d"):format(n, off))
slash("/rmf loot")
screen(1920, 1080)
wait(.5)
for i = 2, 40 do voteFrom(raid[i], b.wire, { { 279034, 1, 2 }, { 279034, 2, 3 }, { 18422, 1, i % 3 + 2, 0 } }) end
wait(.5)
local d1, d2 = b.drops[2], b.drops[3]
expect(d1.rows[raid[10]].answer ~= d2.rows[raid[10]].answer or d1.rows[raid[10]].auto, "copies are answered apart")
L.select(L.run, b, d2)
for i = 1, 16 do local k = G["RaidManagerForeverLootVote" .. (i == 1 and "" or i)] if k and k:IsShown() then k:Hide() end end
wait(.3)
saveScene("04-table-40")
L.select(L.run, b, b.drops[1])
wait(.3)
saveScene("05-head")
click("Settings")
wait(1)
click("Українська")
wait(.5)
F.ThemeManager.apply("modern")
wait(.5)
slash("/rmf")
wait(.5)
expect(G.RaidManagerForeverLootWindow:IsShown(), "the loot table is back after Settings")
click("Моя відповідь")
wait(.5)
expectText("Потрібно")
saveScene("06-uk-modern")
-- One copy goes out: only one is closed.
receivesLoot(raid[3], 279034)
receivesLoot(raid[4], 279034)
expect(d1.winner == raid[3] and d2.winner == raid[4], "two copies, two owners: " .. tostring(d1.winner) .. "/" .. tostring(d2.winner))
noErrors()
