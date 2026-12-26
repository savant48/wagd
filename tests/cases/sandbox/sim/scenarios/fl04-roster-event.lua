-- FL-04: the roster form (blank name, bad times, good), then an event with bad and good times, then /reload.
-- Cases ROS-02..ROS-04, CAL-02..CAL-04, SYNC-01.
openAddon("Rosters & Members")
local F = addon()
local function records(domain, field)
    local n = 0
    for _, v in pairs(F.guild.db[domain]) do if v[field] and not v.deleted then n = n + 1 end end
    return n
end
click("Create roster")
wait(.5)
fill(1, "   ")
click("Create")
wait(.5)
expect(records("ROSTERS", "core") == 0, "a blank name creates nothing")
expectText("Create new roster")
fill(1, "Evening Ten")
click("Tue")
click("Thu")
fill(2, "25:00")
click("Create")
wait(.5)
expect(records("ROSTERS", "core") == 0, "25:00 creates nothing")
expectChat("Check the raid times")
fill(2, "20:00")
fill(4, "Bring flasks")
saveScene("roster-form")
click("Create")
wait(6) -- it leaves a few seconds later
expect(records("ROSTERS", "core") == 1, "the roster is created")
expectText("Evening Ten")
expect(#sentPackets("ROSTER_UPD") > 0, "and sent to the guild")
saveScene("roster")

click("Create event")
wait(1)
local function events() return records("EVENTS", "startTs") end
fill(1, " ") -- the only 10-player raid had filled the name in
click("Create event and notify players")
wait(.5)
expect(events() == 0, "no event name: nothing is created")
expectChat("Check event name, raid and times")
fill(1, "Barrow night")
fill(4, "20:00") -- the end equals the start
click("Create event and notify players")
wait(.5)
expect(events() == 0, "equal times: nothing is created")
fill(4, "01:30") -- past midnight
saveScene("event-form")
click("Create event and notify players")
wait(6)
expect(events() == 1, "the event is created")
for id, e in pairs(F.guild.db.EVENTS) do
    if e.startTs then expect(e.endTs - e.startTs == 5.5 * 3600, "an earlier end is the next day") end
end
expect(#sentPackets("EVENTS") > 0, "and sent to the guild")
nav("Calendar")
draw()
saveScene("calendar")
reload()
wait(2)
F = addon()
expect(events() == 1 and records("ROSTERS", "core") == 1, "both survive /reload")
noErrors()
