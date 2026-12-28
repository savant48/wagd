-- FL-38: water and food from a mage: the player orders through six slots, then a mage sees the queue. MF-01..MF-04.
openAddon("Home")
slash("/rmf")
local me, lyra, anna = addon().name, "Lyra Dawnwhisper", "Anna Stormvale"
local W = rmfWorld
W.members[#W.members + 1] = { name = anna, rank = 3, rankName = "Raider", class = "PRIEST", online = true, level = 60 }
local function class(name, value) for _, m in ipairs(W.members) do if m.name == name then m.class = value end end end
class(lyra, "MAGE")
class(me, "PRIEST")
local sim = require("sim")
local function heard(sender, text) sim.fireEvent("CHAT_MSG_ADDON", "RMFEat", text, "RAID", sender, "") end
local near = false
G.CheckInteractDistance = function() return near end
local asked = 0
G.InitiateTrade = function() asked = asked + 1 end

formRaid({ me, lyra, anna }, true)
wait(2)
heard(lyra, "W:1")
wait(1)
slash("/rmf water")
wait(1)
local order = G.RaidManagerForeverFoodOrder
expect(order and order:IsShown(), "the order window opens")
saveScene("order")
click("+ Food")
click("+ Water")
wait(.5)
saveScene("order-three")
click("Order (stacks: 3)")
wait(1)
saveScene("waiting")
near = true
wait(2)
saveScene("near")
click("Get your order")
expect(asked == 1, "a click opens the trade")
click("Cancel request")
wait(1)
slash("/rmf bar")
wait(.5)
saveScene("panel")
slash("/rmf bar")

-- The same group, now I am the mage.
rmfWorld.raid = nil
sim.fireEvent("GROUP_ROSTER_UPDATE")
wait(1)
class(me, "MAGE")
class(lyra, "PRIEST")
formRaid({ me, lyra, anna }, true)
wait(2)
local ask = G.RaidManagerForeverFoodAsk
expect(ask and ask:IsShown(), "the mage is asked")
saveScene("ask")
click("Yes")
wait(1)
local t = G.GetServerTime()
heard(lyra, "R:" .. (t - 30) .. ":2:1")
heard(anna, "R:" .. (t - 10) .. ":1:0")
wait(2)
local queue = G.RaidManagerForeverFoodQueue
expect(queue and queue:IsShown(), "the queue window opens")
saveScene("queue")
addon().language = "uk"
wait(2)
saveScene("queue-uk")
noErrors()
