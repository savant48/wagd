-- FL-57: GearScore under the model of My Character and Gear Check: own number, a change of set, empty slots,
-- item data that comes late, another player, unknown gear, big text, Ukrainian, the smallest window. CHAR-06.
wait(3)
local F = addon()
local H, S, now = F.hub, F.score, G.GetServerTime()
local loc = { "HEAD", "NECK", "SHOULDER", "BODY", "CHEST", "WAIST", "LEGS", "FEET", "WRIST", "HAND", "FINGER", "FINGER",
    "TRINKET", "TRINKET", "CLOAK", "2HWEAPON", "WEAPON", "RANGED" }
local function build(quality, ids, levels, special)
    local set, data = { ids = {}, data = {} }
    for slot = 1, 19 do set.ids[slot] = ids[slot] or 0 end
    for slot, id in pairs(ids) do set.data[id] = { special and special[slot] or quality, levels[slot], loc[slot] } end
    return set
end
-- Real items of level 60: a blue mage, a raiding warrior and a raiding hunter.
local mage = build(3, { 16686, 12103, 16689, [5] = 16688, [6] = 16685, [7] = 16687, [8] = 16682, [9] = 16683, [10] = 16684,
    [11] = 13001, [12] = 12926, [13] = 12930, [14] = 13164, [15] = 12968, [16] = 13937, [18] = 13396 },
    { 62, 63, 60, [5] = 63, [6] = 58, [7] = 61, [8] = 59, [9] = 57, [10] = 59, [11] = 61, [12] = 61, [13] = 60, [14] = 61,
    [15] = 63, [16] = 62, [18] = 60 }, { [16] = 4 })
local raid = build(4, { 278451, 278475, 278394, [5] = 278500, [6] = 278393, [7] = 278486, [8] = 278459, [9] = 278507,
    [10] = 278537, [11] = 278395, [12] = 278498, [13] = 278476, [14] = 278487, [15] = 278412, [16] = 278478, [18] = 279273 },
    { 70, 72, 72, [5] = 75, [6] = 70, [7] = 72, [8] = 70, [9] = 75, [10] = 70, [11] = 72, [12] = 75, [13] = 72, [14] = 72,
    [15] = 70, [16] = 70, [18] = 65 })
local data, late, counted = {}, false, 0
for _, set in ipairs({ mage, raid }) do for id, d in pairs(set.data) do data[id] = d end end
local info, detail = G.C_Item.GetItemInfo, G.C_Item.GetDetailedItemLevelInfo
G.C_Item.GetItemInfo = function(what)
    local id = tonumber(what) or tonumber(tostring(what):match("item:(%d+)"))
    local d = data[id]
    if not d then return info(what) end
    counted = counted + 1
    if late then return end
    return "Item " .. id, "|cffa335ee|Hitem:" .. id .. "::::::::60|h[Item " .. id .. "]|h|r", d[1], d[2], 60, "", "", 1, "INVTYPE_" .. d[3], 135005
end
G.C_Item.GetDetailedItemLevelInfo = function(what)
    local d = data[tonumber(what) or tonumber(tostring(what):match("item:(%d+)"))]
    if d then return d[2] end
    return detail and detail(what)
end
local worn = mage.ids
local function id(slot) return worn[slot] and worn[slot] ~= 0 and worn[slot] or nil end
G.GetInventoryItemID = function(unit, slot) if unit == "player" then return id(slot) end end
G.GetInventoryItemLink = function(unit, slot) if unit == "player" and id(slot) then return "|Hitem:" .. id(slot) .. "::|h[x]|h" end end
local function gear(ids) worn = ids for slot = 1, 18 do fire("PLAYER_EQUIPMENT_CHANGED", slot, true) end wait(1) end
-- Every picture also checks that the GearScore line is whole.
local function whole(name)
    for line in pairs(F.ThemeManager.fonts) do
        local text = line:IsVisible() and line:GetText()
        if text and (text:find("GearScore ", 1, true) or text:find("GS ", 1, true)) then
            expect(line:GetUnboundedStringWidth() <= line:GetWidth(), "GearScore is cut: " .. name)
        end
    end
end
local function shot(name) wait(.6) H.flush() F.refresh() wait(.4) draw() whole(name) saveScene(name) end

for slot, ids in pairs({ HEAD = 2, CHEST = 1, LEGS = 2, SHOULDER = 1 }) do
    for p = 1, ids do F.assign(F.hints[slot][p], slot, p) end
end
openAddon("Raids & Wishlist")
click("My Character")
gear(mage.ids)
expect(S.of(F.me) == 771, "the blue set is 771")
expectText("771")
shot("own")
gear(raid.ids)
expect(S.of(F.me) == 990, "the raid set is 990")
shot("raid")

local part = {}
for slot = 1, 19 do part[slot] = (slot == 2 or slot == 18 or slot > 10 and slot < 15) and 0 or mage.ids[slot] end
gear(part)
expect(S.of(F.me) == 577, "six empty slots leave 577")
shot("empty-slots")

late = true
gear(mage.ids)
local points, loading = S.of(F.me)
expect(points == nil and loading, "no number before the items are known")
shot("loading")
late = false
for _, item in pairs(mage.ids) do if item ~= 0 then fire("GET_ITEM_INFO_RECEIVED", item, true) end end
wait(1)
expect(S.of(F.me) == 771, "the number comes by itself")

local function guildmate(name, class, equip)
    record(name, "WISHLIST", name, { class = class, main = "HEAL", updatedAt = now, tier = "000000", rev = now * 1000,
        equip = equip, wishlist = {} }, "WISH_UPD")
    wait(1)
end
guildmate("Drunk Wolf", "WARRIOR", raid.ids)
guildmate("Lyra Dawnwhisper", "PRIEST", part)
F.showCharacter("Drunk Wolf")
expectText("990")
shot("other")
local none = {} for slot = 1, 19 do none[slot] = 0 end
now = now + 5
guildmate("Lyra Dawnwhisper", "PRIEST", none)
F.showCharacter("Lyra Dawnwhisper")
expect(S.of(F.db["Lyra Dawnwhisper"], "PRIEST") == nil, "unknown gear has no number")
shot("other-unknown")
click("Gear Check") wait(.5) click("Drunk Wolf") wait(.5)
expectText("990")
shot("gear-check")

F.showCharacter(F.name)
F.ThemeManager.setTextSize("big") shot("big-text")
H.setLanguage("uk") wait(.5)
G.RaidManagerForeverDB.layout = { width = 980, height = 500, chat = 190 }
H.w, H.h, H.chatW, H.chat = 980, 500, 190, true
H.close() H.draw() F.fitMain() wait(.5)
F.showCharacter(F.name) shot("small-uk-big")
F.showCharacter("Drunk Wolf") shot("small-uk-big-other")
click("Огляд гіру") wait(.5) shot("small-uk-gear-check")
F.ThemeManager.setTextSize("normal") H.setLanguage("en") wait(.5)
F.showCharacter(F.name) shot("small")
noErrors()
