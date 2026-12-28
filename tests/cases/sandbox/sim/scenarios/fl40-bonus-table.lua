-- LOOT-62, LOOT-94: the roll bonus in the loot table: a tick before the bonus of everybody who can win
-- the item, one in the header for the whole raid, grey numbers for those who cannot; a lower
-- wishlist priority within the same answer keeps points and penalty.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(5, { master = me })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
local names = { unpack(raid) }
for i = #names, 1, -1 do if names[i] == me then table.remove(names, i) end end
table.sort(names)
local plus, minus, idle, low = names[1], names[2], names[3], names[4]
expect(F.guild.put("ROSTERS", "test:1", { owner = me, core = raid, bench = {}, size = 10, name = "Evening Ten" }, "ROSTER_UPD"), "roster")
F.bonus.add(plus, 10, "test:1")
F.bonus.add(minus, -5, "test:1")
F.bonus.add(idle, 8, "test:1")
F.bonus.add(low, 6, "test:1")
bossDies(3001, "Chillhowl")
openLoot({ 279493, 279493 })
click("Loot Table") wait(.5)
click("Start all") wait(1)
local b = L.run.bosses[1]
-- { item, copy, answer, priority + 32 for the "use my bonus" box }. The second copy: an
-- Upgrade of P2 against one of P3.
voteFrom(plus, b.wire, { { 279493, 1, 1, 33 }, { 279493, 2, 2, 2 } })
voteFrom(minus, b.wire, { { 279493, 1, 1, 1 }, { 279493, 2, 2, 3 } })
voteFrom(idle, b.wire, { { 279493, 1, 1, 1 } })
voteFrom(low, b.wire, { { 279493, 1, 2, 34 } })
wait(.8)
local win = G.RaidManagerForeverLootWindow
local function rowOf(name)
    local function look(f)
        for _, child in ipairs({ f:GetChildren() }) do
            if child:IsVisible() then
                if child.use and child.entry and child.entry.name == name then return child end
                local found = look(child)
                if found then return found end
            end
        end
    end
    return look(win)
end
local d = b.drops[1]
expect(win.all:IsShown(), "the header tick")
expect(rowOf(minus).use:IsShown(), "a tick for the penalty")
expect(not rowOf(plus).use:IsShown(), "no tick over points the player chose")
expect(not rowOf(idle).use:IsShown(), "no tick without the player's own box")
expect(not rowOf(low).use:IsShown(), "no tick below a Need")
saveScene("01-ticks")
click(rowOf(minus).use) wait(.3)
expect(F.bonus.skipped(d, minus), "left out")
saveScene("02-one-off")
click(win.all) wait(.3)
expect(F.bonus.off(), "off for the raid")
saveScene("03-all-off")
click(win.all) wait(.3)
expect(not F.bonus.off(), "on again")
click("Roll") wait(.5)
expect(d.rows[plus].bonus == 10, "the ticked points are spent")
expect(not d.rows[minus].bonus and F.bonus.balance(minus, "test:1") == -5, "the unticked penalty stays")
expect(F.bonus.balance(idle, "test:1") == 8 and F.bonus.balance(low, "test:1") == 6, "the others keep theirs")
expect(not rowOf(plus).use:IsShown() and not win.all:IsShown(), "no ticks after the roll")
saveScene("04-rolled")
-- The second copy: both Upgrade, only P2 can win, so P3 keeps the penalty.
F.bonus.add(plus, 4, "test:1") wait(.3)
L.select(L.run, b, b.drops[2]) wait(.5)
expect(not rowOf(minus).use:IsShown(), "no tick for the lower priority")
saveScene("05-priority")
click("Roll") wait(.5)
d = b.drops[2]
expect(not d.rows[minus].bonus and F.bonus.balance(minus, "test:1") == -5, "P3 keeps the penalty")
noErrors()
