-- FL-26: a player joins a raid with an accepting warlock, asks for a summon from the popup, and a warlock who turns it on later raises only the icon. SUM-02, SUM-03.
openAddon("Home")
slash("/rmf")
local me, lyra, mort = addon().name, "Lyra Dawnwhisper", "Mort Ashveil"
local W = rmfWorld
W.members[#W.members + 1] = { name = mort, rank = 3, rankName = "Raider", class = "WARLOCK", online = true, level = 60 }
local sim = require("sim")
local function heard(sender, text) sim.fireEvent("CHAT_MSG_ADDON", "RMFSum", text, "RAID", sender, "") end

formRaid({ me, lyra, mort }, true)
wait(1)
heard(mort, "W:1")
wait(1)
local popup = G.RaidManagerForeverSummonPopup
expect(popup and popup:IsShown(), "a newcomer is offered a summon")
saveScene("offer")
click("Request summon")
wait(1)
expect(not popup:IsShown(), "the popup closes")
local icon = G.RaidManagerForeverSummonAlert
expect(icon and icon:IsShown(), "the icon keeps the request at hand")
click(icon)
wait(1)
saveScene("in-line")
click("Cancel request")
wait(1)

heard(mort, "W:0")
wait(2)
expect(not popup:IsShown() and not icon:IsShown(), "nobody accepts: nothing is left")
wait(20)
heard(mort, "W:1")
wait(1)
expect(icon:IsShown() and not popup:IsShown(), "turned on later: the icon only")
saveScene("later-icon")
click(icon)
wait(1)
click("I will walk")
wait(1)
expect(not popup:IsShown() and not icon:IsShown(), "walking: nothing is left")
noErrors()
