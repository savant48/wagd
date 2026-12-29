-- FL-34: stale roster and event forms, a saved role the profile lost, deleting a roster with
-- planned and past raids, a card of a deleted event, more players than the raid size, a raid that has
-- started, the 30-day cleanup and a forged bonus spend. Cases ROS-12, CAL-10..CAL-12, SYNC-14.
openAddon("Rosters & Members")
local F = addon()
local db = function() return F.guild.db end
local now = G.GetServerTime
local peer, me = "Lyra Dawnwhisper", "Test Hero"

local function roster(core, extra)
    local r = {owner=me, name="Night Ten", size=10, core=core, bench={}, team="guild", schedule=""}
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
end
local function event(title, at, roles)
    return {title=title, comment="c", raid=F.raids[1].name, size=F.raids[1].size, roster="R1",
        startTs=at, endTs=at+3600, owner=me, invites=roles or {[me]="TANK"}}
end

-- More players than the chosen size: saved, and the counter says so.
local many = {me}
for i = 1, 11 do many[#many+1] = "Raider " .. string.char(64+i) end
record(peer, "ROSTERS", "R2", roster(many, {name="Big", size=40}), "ROSTER_UPD")
wait(1)
nav("Calendar") nav("Rosters & Members")
click("Edit roster") wait(.5)
for i = 2, #many do F.guild.members[many[i]] = {rank=3, rankName="Member", class="MAGE", level=60} end
click("10-player") click("Save") wait(.5)
expect(db().ROSTERS.R2.size == 10 and #db().ROSTERS.R2.core == 12, "the smaller size is saved")
expectText("Core team   (12 of 10)")
saveScene("34-size")
F.guild.delete("ROSTERS", "R2") wait(1)
for i = 2, #many do F.guild.members[many[i]] = nil end

-- A roster changed by an officer while the form is open: both changes stay.
record(peer, "ROSTERS", "R1", roster({me}), "ROSTER_UPD")
wait(1)
nav("Calendar") nav("Rosters & Members")
click("Night Ten") wait(.5)
click("Edit roster") wait(.5)
record(peer, "ROSTERS", "R1", roster({me, "Drunk Wolf"}, {bench={"Drunk Bear"}}), "ROSTER_UPD")
wait(1)
fill(1, "Night Ten B")
click("Save") wait(1)
local r = db().ROSTERS.R1
expect(r.name == "Night Ten B", "my name change is saved")
expect(#r.core == 2 and #r.bench == 1, "the officer's players stay")

-- The same field changed by both: nothing is written and the form comes back.
click("Edit roster") wait(.5)
local theirs = F.guild.copy(db().ROSTERS.R1) theirs.name, theirs.rev = "Theirs", theirs.rev + 1000
record(peer, "ROSTERS", "R1", theirs, "ROSTER_UPD")
wait(1)
fill(1, "Mine")
click("Save") wait(1)
expect(db().ROSTERS.R1.name == "Theirs", "a clash keeps the newer name")
expectChat("Someone else changed this")
expectText("Edit roster")
click("Cancel") wait(.5)

-- A saved role that the profile does not have survives Save, and so does a new comment.
record(peer, "EVENTS", "E1", event("Barrow", now()+600, {[me]="TANK", ["Drunk Wolf"]="HEAL"}), "EVENT_CREATE")
wait(1)
nav("Calendar") wait(1)
click("Edit event") wait(.5)
saveScene("34-kept-role")
local v = F.guild.copy(db().EVENTS.E1) v.comment, v.rev = "bring fire resist", v.rev + 1000
record(peer, "EVENTS", "E1", v, "EVENT_UPD")
wait(1)
click("Save") wait(1)
expect(db().EVENTS.E1.comment == "bring fire resist", "the officer's comment stays")
expect(db().EVENTS.E1.invites["Drunk Wolf"] == "HEAL", "the saved role stays")

-- A card of an event deleted under a dialog is redrawn; an answer to it raises nothing.
record(peer, "EVENTS", "E2", event("Gone night", now()+900), "EVENT_CREATE")
wait(1)
F.guild.confirm("x?", function() end) wait(.3)
local gone = F.guild.copy(db().EVENTS.E2) gone.deleted, gone.rev = true, gone.rev + 1000 gone.deletedAt = now()
record(peer, "EVENTS", "E2", gone, "EVENT_DELETE")
wait(1) click("Cancel") wait(1)
F.guild.rsvp({id="E2"}, "Confirmed")
expectChat("This event was deleted")

-- A raid that has started takes no answers, also from an older client.
record(peer, "EVENTS", "E3", event("Earlier raid", now()-90), "EVENT_CREATE")
wait(1)
F.guild.rsvp({id="E3"}, "Declined") wait(2)
expect(not db().EVENTS["r:E3:" .. me], "my late answer is not written")
expectChat("answers are closed")
record("Drunk Wolf", "EVENTS", "r:E3:Drunk Wolf",
    {event="E3", ts=now()-90, player="Drunk Wolf", role="MDD", status="Declined"}, "EVENT_RSVP")
wait(1)
expect(not db().EVENTS["r:E3:Drunk Wolf"], "their late answer is refused")

-- Deleting a roster takes the planned raids with it; the past one stays.
nav("Rosters & Members")
click("Theirs") wait(.5)
click("Edit roster") wait(.5)
click("Delete") wait(.5)
expectText("Delete roster and planned events (1)?")
saveScene("34-delete-roster")
click("Confirm") wait(2)
expect(db().EVENTS.E1.deleted, "the planned raid is deleted")
expect(not db().EVENTS.E3.deleted, "the past raid stays")
nav("Calendar") wait(1)
expectText("Earlier raid")
expectText("Roster deleted")
saveScene("34-past-raid")

-- The deletion is remembered past the 30-day cleanup.
db().ROSTERS.R1.deletedAt = now() - 2678400
fire("GUILD_ROSTER_UPDATE") wait(1)
expect(db().ROSTERS.R1 and db().ROSTERS.R1.deleted, "the tombstone stays")

-- A roll record claiming more than there was only takes the balance to zero.
record(peer, "ROSTERS", "R3", roster({me}, {name="Bonus"}), "ROSTER_UPD")
wait(1)
record(peer, "BONUS", "grant", {roster="R3", player=me, n=10, at=now()-10}, "BONUS_ADD")
record("Drunk Wolf", "BONUS", "s:R3:1:2:1:" .. me, {roster="R3", player=me, n=-999, at=now(), item=2}, "BONUS_ADD")
record("Drunk Wolf", "BONUS", "s:R3:1:3:1:" .. me, {roster="R3", player=me, n=999, at=now(), item=3}, "BONUS_ADD")
record("Drunk Wolf", "BONUS", "s:R3:1:4:1:Someone", {roster="R3", player=me, n=-5, at=now(), item=4}, "BONUS_ADD")
wait(1)
expect(db().BONUS.grant ~= nil, "the grant is stored")
expect(F.bonus.balance(me, "R3") == 0, "a forged spend cannot create a balance")
expect(not db().BONUS["s:R3:1:4:1:Someone"], "a key for another player is refused")
noErrors()
