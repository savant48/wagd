-- RL-39: a raider's calendar: loot synced from the leader, sign-up after loot, own lockout with another ID, two events with one ID.
openAddon()
local F = addon()
local L, me = F.Loot, rmfWorld.me
rmfWorld.members[1].rank, rmfWorld.members[1].rankName = 3, "Raider"
local lead = "Garr Stoneward"
-- A visible button of the main window with exactly this caption.
local function button(caption)
    local found
    local function look(f)
        for _, c in ipairs({ f:GetChildren() }) do
            if c:IsVisible() then
                if c:GetObjectType() == "Button" then
                    for _, r in ipairs({ c:GetRegions() }) do if r:GetObjectType() == "FontString" and r:GetText() == caption then found = c end end
                end
                look(c)
            end
        end
    end
    look(G.RaidManagerForeverWindow)
    return found
end
local raid = raidOf(10, { leader = lead })
setRank(lead, 1)
local ev = raidEvent("Barrow Deeps", { owner = lead, invites = raid, core = raid, title = "Core night" })
expect(F.guild.db.EVENTS[ev], "the leader's event is here")
nav("Calendar")
wait(1)
expect(button("Confirm") and button("Decline"), "both answers are offered")
-- My own kill, before the lockout is known, then with an ID other than the one the leader has.
enterRaid("Barrow Deeps", 2900)
slash("/rmf") -- a loading screen closes the window
wait(1)
lockout("Barrow Deeps", 2900, 777)
bossDies(3001, "Chillhowl")
receivesLoot(raid[3], 278615)
wait(1)
expect(G.RaidManagerForeverWindow:IsShown(), "a kill and a receipt leave a raider's window alone")
nav("Home")
nav("Calendar")
expectNoText("Raid ID #0-777")
expect(button("Confirm") and button("Decline"), "both answers are offered")
-- The leader's history.
local now = G.GetServerTime()
local function row(name, class, answer, note) return { name = name, class = class, gear = { 0, 0 }, answer = answer, reported = true, note = note, roll = 50 } end
local function boss(name, at, id, winner)
    local rows, players = {}, {}
    for i, n in ipairs(raid) do rows[n] = row(n, ({ "MAGE", "PRIEST" })[i % 2 + 1], i % 3 + 2) players[n] = true end
    players[me] = nil
    return { name = name, id = 1, at = at, players = players, distributed = true, guildKey = F.guild.key,
        drops = { { id = id, copy = 1, index = 1, at = at, started = at, rules = 3, rows = rows, log = {}, winner = winner, awarded = at + 60 } } }
end
local run = { started = now - 500, raid = "Barrow Deeps", lockID = "0-4711", bosses = { boss("Chillhowl", now - 400, 278615, raid[3]), boss("Khalith the Dreadspinner", now - 100, 278659, raid[4]) } }
local start = F.guild.db.EVENTS[ev].startTs
record(lead, "EVENTS", "l:" .. ev, { event = ev, ts = start, run = run }, "EVENT_RAID_ID_UPD")
wait(1)
expect(F.guild.db.EVENTS["l:" .. ev], "the raider accepts the leader's history")
nav("Home")
wait(.5)
saveScene("01-home-progress")
nav("Calendar")
wait(.5)
expectText("Raid ID #0-4711")
expectText("Bosses 2   /   Items 2")
saveScene("02-calendar")
-- FINDING D-4: the invitation was never answered and the raid still goes on; correct: Confirm and Decline are here.
expect(not button("Confirm") and not button("Decline"), "no way to answer")
click("Raid ID #0-4711")
wait(.5)
expectText("Received by")
saveScene("03-history")
click("Attendance")
wait(.3)
saveScene("04-attendance")
key("ESCAPE")
wait(.3)
-- A second event on the same lockout: the raid goes on tomorrow.
local ev2 = raidEvent("Barrow Deeps", { owner = lead, n = 2, invites = raid, core = raid, title = "Night two", from = 60, to = 9000 })
local more = F.guild.copy(run)
more.bosses = { boss("Elder Tangleclaw", now + 100, 278668, raid[5]) }
more.bosses[1].players = { [raid[2]] = true, [raid[3]] = true }
record(lead, "EVENTS", "l:" .. ev2, { event = ev2, ts = F.guild.db.EVENTS[ev2].startTs, run = more }, "EVENT_RAID_ID_UPD")
wait(1)
local view = F.guild.view()
local n = #view.lockouts["Raid ID #0-4711"]
-- FINDING D-5: attendance is kept per Raid ID; correct: 9 people for the first event and 2 for the second.
local locks = 0
for _ in pairs(view.lockouts) do locks = locks + 1 end
expect(locks == 1, "one list for two events: " .. locks)
expect(n == 2 or n == 9, "people in it: " .. n)
nav("Home")
nav("Calendar")
wait(.5)
saveScene("05-two-events")
noErrors()
