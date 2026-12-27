-- FL-25: a warlock is asked to take summons, sees the raid's queue and casts through the secure button. SUM-01, SUM-04, SUM-05.
openAddon("Home")
slash("/rmf")
local me, lyra, zed, wolf = addon().name, "Lyra Dawnwhisper", "Zed Hollow", "Drunk Wolf"
local W = rmfWorld
W.members[1].class = "WARLOCK"
W.members[#W.members + 1] = { name = zed, rank = 3, rankName = "Raider", class = "WARLOCK", online = true, level = 60 }
local function heard(sender, text) require("sim").fireEvent("CHAT_MSG_ADDON", "RMFSum", text, "RAID", sender, "") end
local function said(sender, text) require("sim").fireEvent("CHAT_MSG_RAID", text, sender) end

formRaid({ me, lyra, zed, wolf }, true)
wait(2)
local ask = G.RaidManagerForeverSummonAsk
expect(ask and ask:IsShown(), "the warlock is asked")
expect(ask and math.abs((ask:GetLeft() + ask:GetRight()) / 2 * ask:GetScale() - G.UIParent:GetWidth() / 2) < 2, "the popup is in the middle")
expect(ask and math.abs(G.UIParent:GetHeight() - ask:GetTop() * ask:GetScale() - G.UIParent:GetHeight() / 4) < 8, "its top is a quarter down the screen")
saveScene("ask")
click(G.RaidManagerForeverSummonAssist)
click("Yes")
wait(1)
local window = G.RaidManagerForeverSummonWindow
expect(window and window:IsShown(), "the queue window opens")
saveScene("empty")

local t = G.GetServerTime()
heard(zed, "W:1")
heard(lyra, "R:" .. (t - 20))
said(wolf, "sum")
wait(2)
local popup = G.RaidManagerForeverSummonPopup
expect(not (popup and popup:IsShown()), "no request popup over the warlock's own queue")
saveScene("queue")
click("Summon next: " .. lyra)
wait(.5)
heard(zed, "C:" .. wolf)
wait(1)
saveScene("claimed")

local sim = require("sim")
G.UnitChannelInfo = function() local ms = G.GetTime() * 1000 return "Ritual of Summoning", "", 136223, ms, ms + 10000, false, false, 698 end
local unitName = G.UnitName
G.UnitName = function(unit) if unit == "target" then return "Lyra", "Dawnwhisper" end return unitName(unit) end
sim.fireEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "cast", 698)
wait(1)
saveScene("casting")
local line
for _, w in ipairs(rmfWorld.whispers) do if w.kind == "RAID" then line = w.text end end
expect(line and line:find(lyra, 1, true), "the raid chat asks for helpers")

sim.fireEvent("PLAYER_REGEN_DISABLED")
expect(not window:IsShown(), "combat hides the window")
sim.fireEvent("PLAYER_REGEN_ENABLED")
wait(1)
expect(window:IsShown(), "and it comes back")
addon().language = "uk"
wait(2)
saveScene("queue-uk")
noErrors()
