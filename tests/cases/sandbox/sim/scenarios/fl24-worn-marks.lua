-- FL-24: green ticks on worn wished items: Demand's player list, Gear Check and another player's paper doll,
-- without any "got" report; a set piece for its token and the Onyxia reward for its head. PRIO-05, GEAR-07.
wait(3)
local F = addon()
local now = G.GetServerTime()
local class = F.tierClasses.PRIEST
local token, piece = F.tierTokens[class.family][1], class[1][1]
local head, chest, legs = F.hints.HEAD[2], F.hints.CHEST[1], F.hints.LEGS[1]
local reward, onyxia = F.questRewards[1], F.questHeads.Horde
local worn = { [1] = head }
G.GetInventoryItemID = function(unit, slot) if unit == "player" then return worn[slot] end end
F.assign(head, "HEAD", 1)
F.assign(chest, "CHEST", 1)
fire("PLAYER_EQUIPMENT_CHANGED", 1, true)
local name = "Lyra Dawnwhisper"
local function wish(slot, p, link) return { slot = slot, p = p, at = now, link = link } end
record(name, "WISHLIST", name, { class = "PRIEST", main = "HEAL", updatedAt = now, tier = "000000", rev = now * 1000,
    equip = { [1] = piece, [2] = reward, [5] = chest },
    wishlist = { [token] = wish("HEAD", 1), [head] = wish("HEAD", 2), [chest] = wish("CHEST", 1),
        [legs] = wish("LEGS", 1), [reward] = wish("NECK", 1, onyxia), [onyxia] = wish("OTHER", 1, reward) } }, "WISH_UPD")
wait(1)
expect(F.db[name] and not F.db[name].got, "the guildmate never reported what they received")
for _, id in ipairs({ token, chest, reward, onyxia }) do expect(F.owned.has(F, name, id), "worn is ticked: " .. id) end
for _, id in ipairs({ head, legs }) do expect(not F.owned.has(F, name, id), "not worn is not ticked: " .. id) end
openAddon("Raids & Wishlist")
click("Demand")
local function demand(id, shot)
    F.showLoot("Selected item", { id }, id)
    wait(1)
    draw()
    saveScene(shot)
end
demand(chest, "demand")
demand(token, "demand-token")
demand(head, "demand-own")
demand(onyxia, "demand-head")
click("Gear Check")
wait(1)
click(name)
wait(1)
draw()
saveScene("gear")
F.showCharacter(name) -- the same player from Demand or a chat link
wait(1)
draw()
saveScene("doll")
noErrors()
