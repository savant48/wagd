-- RL-21: earlier bosses and earlier lockouts in the menus of the table.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { master = me })
local names = { "Chillhowl", "Khalith the Dreadspinner", "Elder Tangleclaw", "Well of Sorrow", "Amethrax", "Del'lynar Songwood", "Ravus and Darlissa", "Sonya Darkhallow", "Umbrinoth" }
for week = 1, 12 do
    enterRaid("Barrow Deeps", 2900)
    lockout("Barrow Deeps", 2900, 4700 + week)
    for i, n in ipairs(names) do
        if week == 12 or i <= 2 then bossDies(3000 + i, n) openLoot({ 278913, 278933 }) receivesLoot(raid[2], 278913, 1) receivesLoot(raid[3], 278933, 2) closeLoot() later(400) end
    end
    if week < 12 then exitRaid() later(604800) end
end
local n = 0 for _ in pairs(L.history) do n = n + 1 end
expect(n == 12, "twelve lockouts, one record each: " .. n)
slash("/rmf loot") wait(.5)
click("Barrow Deeps") wait(.3) saveScene("01-lockouts")
click(">") wait(.3) saveScene("02-lockouts-page-2")
click("0-4701") wait(.3)
expectText("History   /   Read only") saveScene("03-old-raid")
L.open() L.select(L.run, L.run.bosses[9], L.run.bosses[9].drops[1]) wait(.2)
click("Umbrinoth") wait(.3) saveScene("04-bosses")
key("ESCAPE") wait(.3)
L.open() L.select(L.run, L.run.bosses[9], L.run.bosses[9].drops[2]) wait(.2)
click("#2   ") wait(.3) saveScene("05-drops")
key("ESCAPE") wait(.3)
print("Esc with a menu open: table", L.visible())
noErrors()
