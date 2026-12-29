-- FL-45: rows tinted by wish priority: Raid Browser, then the Raid Loot drop field and its list
-- in the Dev simulation. WL-13, LOOT-93.
openAddon("Raids & Wishlist")
local F = addon()
click("Raid Browser")
wait(1)
local ids = F.raids[1].bosses[1].items
local shown = {}
for p, id in ipairs({ ids[1], ids[2], ids[3] }) do
    shown[p] = id
    F.assign(id, F.slot(id), p)
end
wait(1)
draw()
saveScene("browser")
slash("/rmf dev")
wait(1)
click("Random 3")
wait(.3)
click("Kill boss")
wait(2)
click("Loot Table")
wait(1)
local drops = F.Loot.boss.drops
-- One drop for each colour and one nobody needs.
for i, d in ipairs(drops) do
    local n = 0
    for _, row in pairs(d.rows) do
        n = n + 1
        row.p, row.auto = i < 3 and i or nil, nil
    end
    expect(n > 0, "the drop has players")
end
F.refresh()
wait(1)
expect(F.Loot.need(drops[1]) == 1 and F.Loot.need(drops[2]) == 2 and not F.Loot.need(drops[3]), "priorities of the drops")
draw()
saveScene("loot")
-- The second drop shown: its field turns blue, and the list marks it with a bright edge.
F.Loot.select(F.Loot.view, F.Loot.boss, drops[2])
wait(1)
click(G.RaidManagerForeverLootWindow.item)
wait(1)
draw()
saveScene("loot-list")
noErrors()
