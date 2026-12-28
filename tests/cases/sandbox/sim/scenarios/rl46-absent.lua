-- RL-46: statuses by attendance and the raid leader's window about those who did not come.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local G2 = F.guild
local raid = raidOf(8, { master = me })
local home = {}
for _, m in ipairs(W.members) do
    local there = false
    for _, n in ipairs(raid) do there = there or n == m.name end
    if not there and #home < 2 then home[#home + 1] = m.name end
end
local everyone = { home[1], home[2] } for _, n in ipairs(raid) do everyone[#everyone + 1] = n end
local ev = raidEvent("Barrow Deeps", { core = everyone, invites = everyone })
for _, n in ipairs({ raid[2], home[1], home[2] }) do
    local start = G2.db.EVENTS[ev].startTs
    record(n, "EVENTS", "r:" .. ev .. ":" .. n, { event = ev, ts = start, rev = (start - 60) * 1000, player = n, role = "RDD", status = "Confirmed" }, "EVENT_RSVP")
end
enterRaid("The Barrow Deeps", 3052)
lockout("The Barrow Deeps", 3052, 4711)
bossDies(3491, "Chillhowl")
openLoot({ 279493, 278555 }) receivesLoot(raid[2], 279493, 1) receivesLoot(raid[3], 278555, 2) closeLoot()
later(5)
W.raid = { me, raid[2], raid[3] } fire("GROUP_ROSTER_UPDATE") wait(1)
bossDies(3489, "Khalith the Dreadspinner") wait(21)
if G.RaidManagerForeverLootNotice then G.RaidManagerForeverLootNotice:Hide() end
G2.synced = true
G2.settleRaids()
expect(not G.RaidManagerForeverAbsentPopup, "the raid goes on: no question")
exitRaid() W.raid = nil fire("GROUP_ROSTER_UPDATE") wait(1)
G.InCombatLockdown = function() return true end
G2.settleRaids()
expect(not G.RaidManagerForeverAbsentPopup, "not in a fight")
G.InCombatLockdown = function() return false end
G2.settleRaids() wait(.5)
local popup = G.RaidManagerForeverAbsentPopup
expect(popup and popup:IsShown(), "the group is gone: the raid leader is asked")
expectText("Accepted but did not come") expectText(home[1]) expectText(home[2])
saveScene("01-window")
G2.absent.mark(ev, home[1], "Agreed") G2.absent.mark(ev, home[2], "No-show") wait(.5)
saveScene("02-decided")
click("Done") wait(.3)
G2.settleRaids() wait(.3)
expect(not popup:IsShown(), "it does not come back by itself")
if not F.mainVisible() then slash("/rmf") end
nav("Calendar") wait(1)
expectText("Showed up") expectText("Agreed") expectText("No-show") expectText("Did not come")
saveScene("03-statuses")
click("Did not come") wait(.3)
expect(popup:IsShown(), "the button opens it again")
G2.absent.show(ev, true) wait(.3)
expectText("Barrow Deeps") saveScene("04-after-login")
G2.absent.hide()
click("Raid ID #0-4711") wait(.5)
click("Attendance") wait(.5)
expectText("1 / 2") expectText("2 / 2")
saveScene("05-attendance")
noErrors()
