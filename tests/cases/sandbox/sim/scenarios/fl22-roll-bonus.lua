-- FL-22: roll bonus: /rmf roll, a balance added up, used by a Need roll, shown in the table. LOOT-50.
openAddon()
slash("/rmf")
local F = addon()
local raid = raidOf(5, { master = rmfWorld.me })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
slash("/rmf roll")
wait(.5)
expectText("Roll bonus")
local window = F.Loot.bonusWindow
-- Rows go by name: the first one is the raider the bonus is for.
local names = { unpack(raid) }
table.sort(names)
local who = names[1]
if who == rmfWorld.me then who = names[2] end
local index = names[1] == who and 1 or 2
fill(index, "5", window)
local function press(caption)
    local found = {}
    local function look(f)
        for _, child in ipairs({ f:GetChildren() }) do
            if child:IsVisible() then
                if child:GetObjectType() == "Button" and child.label and child.label:GetText() == caption then found[#found + 1] = child end
                look(child)
            end
        end
    end
    look(window)
    table.sort(found, function(a, b) return a:GetTop() > b:GetTop() end)
    click(found[index])
    wait(.3)
end
press("+")
expect(F.Loot.balance(who) == 5, "plus adds: " .. F.Loot.balance(who))
fill(index, "15", window)
press("−")
expect(F.Loot.balance(who) == -10, "minus subtracts: " .. F.Loot.balance(who))
fill(index, "30", window)
press("+")
expect(F.Loot.balance(who) == 20, "values add up: " .. F.Loot.balance(who))
saveScene("01-window")
bossDies(3001, "Chillhowl")
openLoot({ 279493 })
click("Loot Table")
wait(.5)
click("Start all")
wait(1)
local run = F.Loot.run
local b = run.bosses[1]
voteFrom(who, b.wire, { { 279493, 1, 1, 1 } })
wait(.5)
click("Roll")
wait(.5)
local row = b.drops[1].rows[who]
expect(row.bonus == 20 and F.Loot.balance(who) == 0, "a Need roll takes the balance")
expectText("+20")
expectText(tostring(row.roll + 20))
expect(sentRaid("R")[1]:match("^R:%d+:%d+:%d+:%d+:%d+:[%w_%-]+$") ~= nil, "the bonus travels with the rolls")
saveScene("02-table")
noErrors()
