-- RL-12: twelve drops: the cards beside the table and alone, on several screens and at UI scales 65 and 115.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
for i, id in ipairs({ 278204, 278272, 279503 }) do F.me.wishlist[id] = { slot = F.slot(id), p = 1 } end
enterRaid("Hyjal Summit", 2950, { size = 20 })
lockout("Hyjal Summit", 2950, 88)
bossDies(4001, "Bandalar")
-- Cloaks, rings, necks: nothing a mage would pass automatically.
openLoot({ 18205, 278271, 278298, 278323, 278453, 278475, 278495, 278504, 278538, 278546, 278913, 278933 })
click("Loot Table") wait(.3)
click("Start all") wait(1)
local function inside(tag)
    draw()
    local n, out = 0, 0
    local w, h = G.UIParent:GetWidth(), G.UIParent:GetHeight()
    for i = 1, 20 do
        local c = G["RaidManagerForeverLootVote" .. (i == 1 and "" or i)]
        if c and c:IsVisible() then
            n = n + 1
            local s = c:GetEffectiveScale() / G.UIParent:GetEffectiveScale()
            if c:GetLeft() * s < -1 or c:GetRight() * s > w + 1 or c:GetBottom() * s < -1 or c:GetTop() * s > h + 1 then out = out + 1 end
            if i == 1 then print(tag, "screen", math.floor(w), math.floor(h), "card scale", string.format("%.2f", c:GetScale()), "height px", string.format("%.0f", c:GetHeight() * s)) end
        end
    end
    print(tag, "cards", n, "outside", out)
    expect(out == 0, tag .. ": every card is on the screen")
    return n
end
expect(inside("default+table") == 12)
saveScene("01-table-and-12-cards")
key("ESCAPE") wait(.3)
print("after Esc: table", L.visible(), "cards", inside("default after Esc"))
saveScene("02-after-esc")
L.present(L.run.bosses[1], L.run.bosses[1].drops)
wait(.3)
inside("cards again") saveScene("03-cards-alone")
for _, v in ipairs({ { 1366, 768 }, { 1280, 720 }, { 1920, 1080 }, { 2560, 1440 } }) do
    screen(v[1], v[2]) wait(.3) L.refresh() inside(v[1] .. "x" .. v[2])
    if v[1] == 1366 then saveScene("04-1366") end
    if v[1] == 1366 then slash("/rmf loot") wait(.3) inside("1366 with table") saveScene("05-1366-table") L.hideTable() wait(.2) end
end
screen(1920, 1080)
for _, s in ipairs({ 65, 115 }) do F.guild.settings.uiScale = s wait(.2) L.refresh() inside("uiScale " .. s) saveScene("06-scale-" .. s) end
screen(1280, 720) wait(.3) L.refresh() inside("1280x720 at 115, cards")
slash("/rmf loot") wait(.4) inside("1280x720 at 115, with the table") saveScene("07-1280-115")
noErrors()
