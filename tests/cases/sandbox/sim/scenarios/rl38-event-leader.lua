-- RL-38: the leader's event before and after the loot; the history window for 12 bosses and a boss with 18 drops; the Raid ID; attendance; a long title.
openAddon()
local F = addon()
local L, me = F.Loot, rmfWorld.me
local raid = raidOf(40, { master = me })
local ev = raidEvent("Barrow Deeps", { invites = raid, core = raid, size = 40, title = "Дуже довга назва рейду на суботу ввечері з двома групами і Onyxia після нього" })
local ev2 = raidEvent("Onyxia's Lair", { n = 2, invites = raid, core = raid, size = 40, title = "Onyxia", from = -540 }) -- a minute later: events with the same start have no fixed order (FINDING D-10)
nav("Calendar")
wait(1)
expectText("Decline")
saveScene("01-before")
enterRaid("Barrow Deeps", 2900, { size = 40 })
lockout("Barrow Deeps", 2900, 1234567)
local bosses = {}
for _, b in ipairs(F.raids[1].bosses) do if not b.group then bosses[#bosses + 1] = b end end
expect(#bosses > 5, "bosses: " .. #bosses)
local names = {}
for i = 1, 12 do names[i] = bosses[i] and bosses[i].name or "Extra Boss " .. i end
local all = {}
for _, b in ipairs(bosses) do for _, id in ipairs(b.items) do if #all < 60 then all[#all + 1] = id end end end
for i, name in ipairs(names) do
    later(400)
    bossDies(3000 + i, name)
    local ids = {}
    local own = bosses[i] and bosses[i].items or all -- items of the boss itself: others would join their own boss
    for k = 1, i == 2 and 18 or 2 do ids[k] = own[(k - 1) % #own + 1] end
    openLoot(ids)
    closeLoot()
    local b = L.run.bosses[i]
    for _, d in ipairs(b.drops) do receivesLoot(raid[d.index % 40 + 1], d.id) end
end
wait(2)
local l = F.guild.db.EVENTS["l:" .. ev]
expect(l and #l.run.bosses == 12, "twelve bosses on the event: " .. tostring(l and #l.run.bosses))
expect(not F.guild.db.EVENTS["l:" .. ev2], "nothing on the other event")
expect(#l.run.bosses[2].drops == 18, "eighteen drops: " .. #l.run.bosses[2].drops)
local parts, bytes = 0, 0
for _, p in ipairs(rmfWorld.sent) do if p.prefix ~= "FWL1" and p.c == nil then parts = parts + 1 bytes = bytes + #(p.text or p.msg or "") end end
rmfWorld.note = ("guild parts for 12 bosses, 40 players, no votes: %d, bytes %d, record packets %d"):format(parts, bytes, #sentPackets("EVENT_RAID_ID_UPD"))
slash("/rmf loot")
slash("/rmf")
wait(1)
if not G.RaidManagerForeverWindow:IsShown() then slash("/rmf") wait(1) end
nav("Home")
nav("Calendar")
wait(1)
expectText("Raid ID #0-1234567")
-- FINDING D-4: the event is still going on, the answer must stay changeable; correct: both buttons are here.
saveScene("02-after")
click("Raid ID #0-1234567")
wait(.5)
expectText("History")
saveScene("03-history")
local board = F.hub.dialog.content
local list = board.list.scrolls.raid
expect(list.limit > 0, "twelve bosses and their items scroll: " .. list.limit)
list:scrollTo(120) wait(.2)
saveScene("04-scrolled")
click(raid[5]) wait(.3) -- an item of the second boss
expect(board.state.drop ~= nil and board.state.boss.name == names[2], "the row opens its item")
saveScene("05-eighteen-drops")
click("Back") wait(.3)
expect(not board.state.drop and list.offset == 120, "Back keeps the place: " .. list.offset)
click("Attendance")
wait(.5)
saveScene("06-attendance")
noErrors()
