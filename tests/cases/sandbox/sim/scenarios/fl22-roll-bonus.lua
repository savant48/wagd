-- FL-22: roll bonus: /rmf roll, one balance per roster kept without a time limit: who may give, the
-- roster of the raid from the calendar or by hand, a Need roll spends it, a player sees their own. LOOT-56..59.
openAddon()
slash("/rmf")
local F = addon()
local raid = raidOf(5, { master = rmfWorld.me })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
local names = { unpack(raid) }
table.sort(names)
local who = names[1]
if who == rmfWorld.me then who = names[2] end
local index = names[1] == who and 1 or 2

slash("/rmf roll")
wait(.5)
local window = F.Loot.bonusWindow
expectText("Roll bonus")
expectText("You cannot give points: you have no roster")
saveScene("01-no-roster")

local function roster(id, name, core)
    expect(F.guild.put("ROSTERS", id, { owner = rmfWorld.me, core = core, bench = {}, size = 10, name = name }, "ROSTER_UPD"), name)
    wait(.5)
end
roster("test:1", "Evening Ten", { rmfWorld.me, who })
expectText("No calendar event for this raid: your roster.")
roster("test:2", "Weekend Ten", { rmfWorld.me })
expectText("Several rosters fit this raid. Choose one.")
saveScene("02-several")

local now = F.guild.db.ROSTERS and G.GetServerTime()
expect(F.guild.put("EVENTS", "test:e", { owner = rmfWorld.me, roster = "test:1", raid = "Barrow Deeps", size = 10,
    title = "Barrow night", startTs = now - 600, endTs = now + 3600, invites = {} }, "EVENT_CREATE"), "the event")
wait(.5)
expectText("From the calendar event: Barrow night")
saveScene("03-event")

local function buttons()
    local found = {}
    local function look(f)
        for _, child in ipairs({ f:GetChildren() }) do
            if child:IsVisible() then
                if child:GetObjectType() == "Button" then found[#found + 1] = child end
                look(child)
            end
        end
    end
    look(window)
    table.sort(found, function(a, b) return a:GetTop() > b:GetTop() end)
    return found
end
local function captioned(caption)
    local out = {}
    for _, b in ipairs(buttons()) do if b.label and b.label:GetText() == caption then out[#out + 1] = b end end
    return out
end
-- Another roster by hand, then back.
local function pick(from, to)
    click(captioned(from)[1])
    wait(.3)
    if to == "Weekend Ten" then saveScene("04-picker") end
    for _, b in ipairs(buttons()) do
        if b.title and b.title:GetText() == to then click(b) break end
    end
    wait(.3)
end
pick("Evening Ten", "Weekend Ten")
expect(F.bonus.current() == "test:2", "chosen by hand: " .. tostring(F.bonus.current()))
pick("Weekend Ten", "Evening Ten")
expect(F.bonus.current() == "test:1", "and back")

local function balance() return F.bonus.balance(who, "test:1") end
local function press(caption)
    click(captioned(caption)[index])
    wait(.3)
end
fill(index, "5", window)
press("+")
expect(balance() == 5, "plus adds: " .. balance())
fill(index, "15", window)
press("−")
expect(balance() == -10, "minus subtracts: " .. balance())
fill(index, "30", window)
press("+")
expect(balance() == 20, "values add up: " .. balance())
expect(F.bonus.balance(who, "test:2") == 0, "the other roster has its own balance")
expect(#sentPackets("BONUS_ADD") >= 3, "the operations go to the guild")
expect(#sentRaid("B") > 0, "the raid hears which roster counts")
saveScene("05-balances")
-- The raid leader switches the bonus off, for one player and for everybody.
click("Roll bonus counts for this roster") wait(.3)
expect(F.bonus.off("test:1") and not F.bonus.enabled("test:1", who), "off for everybody")
saveScene("05b-off")
click("Roll bonus counts for this roster") wait(.3)
expect(F.bonus.enabled("test:1", who), "and on again")
window:Hide()

bossDies(3001, "Chillhowl")
openLoot({ 279493 })
click("Loot Table")
wait(.5)
click("Start all")
wait(1)
local run = F.Loot.run
local b = run.bosses[1]
-- 33: priority 1 and the "use my bonus" box (32).
voteFrom(who, b.wire, { { 279493, 1, 1, 33 } })
wait(.5)
click("Roll")
wait(.5)
local row = b.drops[1].rows[who]
expect(row.bonus == 20 and balance() == 0, "a Need roll takes the balance")
expectText("+20")
expectText(tostring(row.roll + 20))
expect(sentRaid("R")[1]:match("^R:%d+:%d+:%d+:%d+:%d+:[%w_%-]+$") ~= nil, "the bonus travels with the rolls")
expect(F.bonus.history(who, "test:1")[1].item == 279493, "the journal says what it was spent on")
saveScene("06-table")

-- Points wait with no time limit: a week later, outside any raid, they are still there.
F.bonus.add(who, 7, "test:1")
rmfWorld.instance = nil
formRaid(nil)
rmfWorld.offset = rmfWorld.offset + 8 * 86400
slash("/rmf roll")
wait(.8)
window = F.Loot.bonusWindow
expectText("Choose a roster.")
pick("Choose a roster", "Evening Ten")
expectText("Outside a raid")
expect(balance() == 7, "kept: " .. balance())
saveScene("07-outside")
window:Hide()

-- A Raider sees only their own balance in each roster.
F.bonus.add(rmfWorld.me, 12, "test:1")
F.bonus.add(rmfWorld.me, -4, "test:2")
setRank(rmfWorld.me, 3)
wait(.5)
slash("/rmf roll")
wait(.8)
expectText("Your balances")
expectText("+12")
expectText("-4")
expect(#captioned("+") == 0, "no controls")
saveScene("08-own")
window:Hide()

-- Ukrainian captions of the leader's window.
setRank(rmfWorld.me, 0)
F.language = "uk"
F.relabel()
slash("/rmf roll")
wait(.8)
expectText("Бонус до ролу")
saveScene("09-uk")
noErrors()
