-- FL-12: a debt addressed to me raises its icon; a confirmed event's invite beacon raises the invite. NOTE-01, INV-01, CAL-05, USU-05.
openAddon("Home")
local F = addon()
local now = G.GetServerTime()
local lyra, me = "Lyra Dawnwhisper", F.name
record(lyra, "DEBTS", "1:" .. lyra .. ":1", { id = lyra .. ":1", lender = lyra, borrower = me, amount = 50000, createdAt = now }, "DEBT_CREATE")
wait(1)
local icon = G.RaidManagerForeverDebtAlert
expect(icon and icon:IsShown(), "the debt icon is shown")
saveScene("debt-icon")
if icon then click(icon) wait(1) end
expect(F.hub.section == 6, "a left click opens Usury, got " .. tostring(F.hub.section))
click("Reject")
wait(3)
expect(#sentPackets("DEBT_REPLY") == 1, "the answer went to the guild")
expect(not (icon and icon:IsShown()), "the icon is gone once answered")

record(lyra, "ROSTERS", lyra .. ":2", { owner = lyra, name = "Night", size = 10, core = { lyra, me }, bench = {} }, "ROSTER_UPD")
record(lyra, "EVENTS", lyra .. ":3", { owner = lyra, roster = lyra .. ":2", title = "Night raid", raid = "Barrow Deeps", size = 10,
    invites = { [lyra] = "HEAL", [me] = "RDD" }, startTs = now + 1800, endTs = now + 9000 }, "EVENT_CREATE")
wait(1)
expect(F.guild.db.EVENTS[lyra .. ":3"], "the officer's event is stored")
nav("Calendar")
draw()
saveScene("event")
if F.guild.db.EVENTS[lyra .. ":3"] then
    click("Night raid")
    wait(.5)
    click("Confirm")
    wait(2)
    local r = F.guild.db.EVENTS["r:" .. lyra .. ":3:" .. me]
    expect(r and r.status == "Confirmed", "my answer is saved: " .. tostring(r and r.status))
    record(lyra, "EVENTS", "i:" .. lyra .. ":3", { event = lyra .. ":3", active = true, rl = lyra, ts = now, expiresAt = now + 2700 }, "INVITE")
    wait(1.5)
    local shown = G.RaidManagerForeverInvitePopup and G.RaidManagerForeverInvitePopup:IsShown()
        or G.RaidManagerForeverInviteAlert and G.RaidManagerForeverInviteAlert:IsShown()
    expect(shown, "a confirmed player sees the invite")
    saveScene("invite")
end
noErrors()
