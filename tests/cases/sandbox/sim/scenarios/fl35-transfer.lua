-- FL-35: Edit roster → Transfer ownership: the roster and its coming event go to another raid
-- leader, the past event stays, and a choice is required. Case ROS-13.
openAddon("Rosters & Members")
local F = addon()
local db = function() return F.guild.db end
local now = G.GetServerTime
local peer, me = "Lyra Dawnwhisper", "Test Hero"
record(peer, "ROSTERS", "R1", {owner=me, name="Night Ten", size=10, core={me,"Drunk Wolf"}, bench={}, team="guild", schedule=""}, "ROSTER_UPD")
local function event(title, at)
    return {title=title, comment="", raid=F.raids[1].name, size=F.raids[1].size, roster="R1",
        startTs=at, endTs=at+3600, owner=me, invites={[me]="TANK"}}
end
record(peer, "EVENTS", "E1", event("Coming", now()+86400), "EVENT_CREATE")
record(peer, "EVENTS", "E2", event("Past", now()-7200), "EVENT_CREATE")
wait(1)
nav("Calendar") nav("Rosters & Members")
click("Edit roster") wait(.5)
saveScene("35-edit")
click("Transfer ownership") wait(.5)
saveScene("35-transfer")
click("Transfer") wait(.5)
expectText("Choose a raid leader")
expect(db().ROSTERS.R1.owner == me, "nothing moves without a choice")
click("Choose a raid leader") wait(.3)
saveScene("35-list")
click("Lyra") wait(.3)
click("Transfer") wait(5)
expect(db().ROSTERS.R1.owner == peer, "the roster is theirs")
expect(db().EVENTS.E1.owner == peer, "and the coming event")
expect(db().EVENTS.E2.owner == me, "the past one stays")
expect(db().EVENTS["r:E1:" .. me].status == "Confirmed", "I am still coming")
expect(#sentPackets("ROSTER_UPD") > 0, "sent to the guild")
saveScene("35-done")

-- The same window in Ukrainian.
F.language, G.RaidManagerForeverDB.language = "uk", "uk" F.relabel() slash("/rmf") wait(.2) slash("/rmf") wait(.3)
nav("Календар") nav("Ростери & Склад")
click("Змінити ростер") wait(.5)
click("Передати ростер") wait(.5)
saveScene("35-uk")
noErrors()
