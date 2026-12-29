-- FL-42: the mage's queue names the water of every player's level, and what the bags lack. MF-10..MF-13.
openAddon("Home")
slash("/rmf")
local me, lyra, anna = addon().name, "Lyra Dawnwhisper", "Anna Stormvale"
local bjorn, drunk = "Bjorn Ashe", "Drunk Wolf"
local W, sim = rmfWorld, require("sim")
local levels = { [lyra] = 60, [anna] = 42, [bjorn] = 22, [me] = 60 }
for _, n in ipairs({ anna, bjorn }) do
    W.members[#W.members + 1] = { name = n, rank = 3, rankName = "Raider", class = "PRIEST", online = true, level = levels[n] }
end
for _, m in ipairs(W.members) do if m.name == me then m.class = "MAGE" elseif m.name == lyra then m.class = "PRIEST" end end
local function full(unit) local a, b = G.UnitName(unit) return b and a .. " " .. b or a end
G.UnitLevel = function(unit) return levels[full(unit)] or 60 end
G.C_SpellBook.IsSpellKnown = function() return true end
G.IsSpellKnown, G.IsPlayerSpell = G.C_SpellBook.IsSpellKnown, G.C_SpellBook.IsSpellKnown
local near = {}
G.CheckInteractDistance = function(unit) return near[full(unit)] or false end
local asked
G.InitiateTrade = function(unit) asked = full(unit) end
local bags = { { 8079, 20 }, { 8079, 20 }, { 2136, 20 }, { 8075, 20 } }
G.C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end
G.C_Container.GetContainerItemInfo = function(bag, slot)
    local s = bag == 0 and bags[slot]
    return s and { itemID = s[1], stackCount = s[2] } or nil
end
local function heard(sender, text) sim.fireEvent("CHAT_MSG_ADDON", "RMFEat", text, "RAID", sender, "") end

formRaid({ me, lyra, anna, bjorn }, true)
wait(2)
click("Yes")
wait(1)
saveScene("ranks-empty")
local t = G.GetServerTime()
heard(lyra, "R:" .. (t - 30) .. ":2:0")
heard(anna, "R:" .. (t - 20) .. ":1:1")
sim.fireEvent("CHAT_MSG_RAID", "ВОДА", bjorn)
sim.fireEvent("CHAT_MSG_RAID", "Вода", bjorn)
near[lyra] = true
wait(2)
expectText("Crystal Water: 2 of 2")
expectText("Purified Water: 1 of 2")
saveScene("ranks-queue")
click("Give water: " .. lyra)
expect(asked == lyra, "the trade opens on a click")
addon().language = "uk"
wait(2)
saveScene("ranks-queue-uk")
addon().language = "en"
-- Closed by hand it stays closed when somebody else comes near.
local queue = G.RaidManagerForeverFoodQueue
click(queue.close)
wait(.5)
near[anna] = true
wait(2)
expect(not queue:IsShown(), "closed stays closed")
-- The bags hold nothing for level 22: the strip under the trade says it.
bags = { { 8079, 20 } }
local unitName = G.UnitName
G.UnitName = function(unit) if unit == "NPC" then return "Bjorn", "Ashe" end return unitName(unit) end
sim.fireEvent("TRADE_SHOW")
wait(2)
expectText("Level 22 needs Purified Water ×2: not in your bags.")
saveScene("ranks-trade")
noErrors()
