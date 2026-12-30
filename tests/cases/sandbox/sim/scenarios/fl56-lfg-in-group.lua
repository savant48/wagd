-- FL-56: already in the leader's group. The card offers no request, the leader gets none, and the
-- request window never stays with dead buttons. LFG-20..LFG-22.
openAddon("Looking for Group")
local F = addon()
local LFG = F.guild.lfg
local me, lyra, wolf = "Test Hero", "Lyra Dawnwhisper", "Drunk Wolf"
-- The simulator knows raids only: here the same people are a party of five.
local party
local raidName = G.UnitName
local function unit(u) local i = type(u) == "string" and tonumber(u:match("^party(%d)$") or "") return i and party and party[i] end
G.UnitName = function(u)
    if unit(u) then return unit(u):match("^(%S+) (.+)$") end
    return raidName(u)
end
G.UnitNameUnmodified = G.UnitName
local raidClass = G.UnitClass
G.UnitClass = function(u) if unit(u) then return "Priest", "PRIEST", 5 end return raidClass(u) end
local leads = true
G.IsInRaid = function() return false end
G.IsInGroup = function(category) return party ~= nil and category ~= 2 end
G.GetNumSubgroupMembers = function() return party and #party or 0 end
G.UnitIsGroupLeader = function(u) return u == "player" and leads end
local function group(list, lead)
    party, leads = list, lead
    require("sim").fireEvent("GROUP_ROSTER_UPDATE")
    wait(3)
end
local function shown(name) local f = G[name] return f ~= nil and f:IsShown() end
local function popup() return shown("RaidManagerForeverLFGPopup") end
local function icon(kind) local f = F.notify.button(kind) return f ~= nil and f:IsShown() end

-- A member's side: the leader of my group lists it while my window is closed.
group({ lyra, "Kind Stranger" }, false)
click("No") -- a mage in a group is asked about handing out food; the window would cover the form
slash("/rmf")
wait(.5)
local now = G.GetServerTime()
receive(lyra, { c = "LFG_SET", id = 7, a = { { id = 1, n = "Ragefire Chasm" } }, need = { TANK = 0, HEAL = 0, DPS = 2 }, left = { TANK = 0, HEAL = 0, DPS = 2 },
    m = { { n = lyra, r = "HEAL", c = "PRIEST" }, { n = me, r = "DPS", c = "MAGE" }, { n = "Kind Stranger", r = "TANK", c = "WARRIOR" } }, at = now + 600 })
receive(wolf, { c = "LFG_SET", id = 8, a = { { id = 1, n = "Ragefire Chasm" } }, need = { TANK = 1, HEAL = 1, DPS = 2 }, left = { TANK = 1, HEAL = 1, DPS = 2 },
    m = { { n = wolf, r = "DPS", c = "WARRIOR" } }, at = now + 900 })
wait(1)
expect(icon("lfg"), "somebody else's group is news")
LFG.open()
wait(1)
expectText("You are in this group")
expectText("Want to join")
expectText("Only the group leader can post.")
saveScene("member")
F.language = "uk" F.hub.redraw() wait(.2)
expectText("Ви в цій групі")
saveScene("member-uk")
F.language = "en" F.hub.redraw() wait(.2)
receive(wolf, { c = "LFG_END", id = 8 })
wait(1)
expectNoText("Want to join")
click("You are in this group")
wait(1)
expect(#sentPackets("LFG_JOIN") == 0, "nothing is asked")
-- Out of the group, with the listing still naming me.
group(nil, true)
expectText("Want to join")
expectNoText("You are in this group")
saveScene("left")
receive(lyra, { c = "LFG_END", id = 7 })
wait(1)

-- The leader's side: a member on an earlier version asks.
group({ lyra }, true)
click("Create group")
wait(.5)
click("Weekly quest")
click("Post")
wait(2)
local id = LFG.mine().id
receive(lyra, { c = "LFG_JOIN", id = id, role = "DPS", v = 1 }, "WHISPER")
wait(3)
expect(not popup() and not icon("request"), "no window and no icon")
expectNoText("Requests")
local replies = sentPackets("LFG_REPLY")
expect(#replies == 1 and replies[1].r == "INVITED" and replies[1].target == lyra, "the request is ended at the player")
saveScene("leader")

-- A real request, then the player joins by an ordinary invite.
receive(wolf, { c = "LFG_JOIN", id = id, role = "DPS", v = 1 }, "WHISPER")
wait(2)
expect(popup() and icon("request"), "a real request is shown")
saveScene("request")
group({ lyra, wolf }, true)
expect(not popup() and not icon("request"), "both go once the player is in")
saveScene("joined")

-- The buttons of a request that is still there work.
group({ lyra }, true)
receive(wolf, { c = "LFG_JOIN", id = id, role = "DPS", v = 1 }, "WHISPER")
wait(2)
slash("/rmf") -- the open main window lies over the small one
wait(.5)
saveScene("popup")
click(G.RaidManagerForeverLFGPopup.no)
wait(1)
replies = sentPackets("LFG_REPLY")
expect(not popup() and replies[#replies].r == "DECLINED" and replies[#replies].target == wolf, "declined")
noErrors()
