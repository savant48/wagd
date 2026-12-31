-- RL-43: a raid without an event gets one after it ends; a record from one player waits for an officer.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local G = F.guild
local raid = raidOf(10, { master = me })
enterRaid("The Barrow Deeps", 3052)
lockout("The Barrow Deeps", 3052, 4711)
bossDies(3491, "Chillhowl")
openLoot({ 279493, 278555 })
receivesLoot(raid[2], 279493, 1) receivesLoot(raid[3], 278555, 2) closeLoot()
bossDies(3485, "Torment of the Sayaad") wait(1)
local function auto() for k, v in pairs(G.db.EVENTS) do if v.auto and not v.deleted then return k, v end end end
G.settleRaids()
expect(not auto(), "no automatic event while the raid goes on")
exitRaid() wait(1)
later(1300) G.synced = true -- nobody online to sync with: the addon would wait 3 minutes after login
G.settleRaids() wait(1)
local id, ev = auto()
expect(id and ev.raid == "Barrow Deeps" and #G.db.EVENTS["l:" .. id].run.bosses == 2, "twenty minutes outside: the event is in the calendar")
if not F.mainVisible() then slash("/rmf") end
nav("Calendar") wait(1)
expectText("Auto-created")
expectText("Loot Table")
expectNoText("Edit event")
expectNoText("Confirm loot record")
saveScene("01-auto-event")
-- Another evening: only one player's addon kept the log.
local other = raidEvent("Hyjal Summit", { core = raid, size = 20, title = "Hyjal" })
record(raid[4], "EVENTS", "p:" .. other .. ":" .. raid[4], { event = other, ts = G.db.EVENTS[other].startTs, author = raid[4], run = { lockID = "0-99", raid = "Hyjal Summit", started = GetServerTime() - 300,
    bosses = { { name = "Council of Thorns", id = 3347, at = GetServerTime() - 200, players = { [raid[4]] = "MAGE", [raid[2]] = "PRIEST" }, drops = { { id = 279488, copy = 1, index = 1, at = GetServerTime() - 190, winner = raid[2], awarded = GetServerTime() - 180, rows = {}, log = {} } } } } } }, "EVENT_RAID_ID_UPD")
wait(1)
G.delete("EVENTS", id) G.settleRaids() wait(1) -- the day list shows the other event first now
expect(not auto(), "a deleted automatic event stays deleted")
click("Hyjal") wait(.5)
expectText("Confirm loot record")
saveScene("02-confirm")
click("Confirm loot record") wait(1)
expect(G.db.EVENTS["l:" .. other] and #G.db.EVENTS["l:" .. other].run.bosses == 1, "the record is accepted")
expectNoText("Confirm loot record")
-- A raid without an event and without me or any officer: two players' logs become an event.
local at = GetServerTime() - 4000
for _, n in ipairs({ raid[4], raid[5] }) do
    local key = "a:0-55:" .. math.floor(at / 86400)
    record(n, "EVENTS", "p:" .. key .. ":" .. n, { event = key, ts = at, author = n, run = { lockID = "0-55", raid = "Barrow Deeps", started = at - 600,
        bosses = { { name = "Chillhowl", id = 3491, at = at, players = { [raid[4]] = "MAGE", [raid[5]] = "PRIEST" }, drops = { { id = 279493, copy = 1, index = 1, at = at, winner = raid[5], awarded = at + 5, rows = {}, log = {} } } } } } }, "EVENT_RAID_ID_UPD")
end
wait(1) G.settleRaids()
expect(not auto(), "not at once: another officer may be first")
later(30) G.settleRaids() wait(1)
local made, late = auto()
expect(made and late.raid == "Barrow Deeps" and #G.eventLoot(made).bosses == 1, "the event is made from the players' logs")
noErrors()
