-- FL-58: the scheme of the GearScore: Settings, My Character and Gear Check in TacoTip, GearScoreLite and Forever
-- Leveling BiS. The last one is absent without the addon, then a stand-in for its API; with RMF_FLB the real addon. CHAR-07.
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
        if text and (text:find("GearScore ", 1, true) or text:find("GS ", 1, true) or text:find("Score ", 1, true) or text:find("~%d")) then
            expect(line:GetUnboundedStringWidth() <= line:GetWidth(), "GearScore is cut: " .. name)
        end
    end
end
local function shot(name) wait(.6) H.flush() F.refresh() wait(.4) draw() whole(name) saveScene(name) end


local function guildmate(name, class, main, equip)
    record(name, "WISHLIST", name, { class = class, main = main, updatedAt = now, tier = "000000", rev = now * 1000,
        equip = equip, wishlist = {} }, "WISH_UPD")
    wait(1)
end
local real = G.ForeverLevelingBiS_API
openAddon("Raids & Wishlist")
gear(mage.ids)
guildmate("Drunk Wolf", "WARRIOR", "MDD", raid.ids)
guildmate("Lyra Dawnwhisper", "PRIEST", "HEAL", mage.ids)
local function settings(name) F.openSettings() wait(.5) draw() saveScene(name) end
local function pages(name)
    F.showCharacter(F.name) shot(name .. "-own")
    F.showCharacter("Drunk Wolf") shot(name .. "-other")
    click("Gear Check") wait(.5) click("Drunk Wolf") wait(.5) shot(name .. "-gear-check")
end

if not real then
    settings("settings-without-flb")
    expectText("TacoTip") expectText("GearScoreLite")
    expect(#S.schemes() == 2, "no Forever Leveling BiS, no option")
    click("GearScoreLite")
    expect(G.RaidManagerForeverDB.gearScore == "lite", "the choice is saved")
    pages("lite")
    expect(S.of(F.db["Drunk Wolf"], "WARRIOR") < 990, "the original gives epics less")
    G.ForeverLevelingBiS_API = { version = 9, ScoreItem = function() end, GetGain = function() end,
        GetSpec = function() return "frost", "twohand" end, OnChanged = function() end, OnWishListChanged = function() end,
        GetTotals = function() return { worn = 412.4, best = 429.6 } end,
        GetWeights = function() return { str = 2, sta = 1, int = 1, dps = 6 }, {} end }
    G.C_Item.GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 12, ITEM_MOD_STAMINA_SHORT = 10 } end
end
settings("settings")
click("Forever Leveling BiS")
expect(S.scheme().key == "flb", "Forever Leveling BiS is picked")
settings("settings-flb")
pages("flb")
local own, _, share = S.of(F.me)
local other, _, spec = S.of(F.db["Drunk Wolf"], "WARRIOR", 60)
print("own", own, share, "Drunk Wolf", other, spec)
expect(own and own > 0, "the own number is the Total of Forever Leveling BiS")
if not real then expect(other == 16 * 34 and spec == "arms", "16 items by the weights") expectText("~544") end
F.showCharacter(F.name)
F.ThemeManager.setTextSize("big") H.setLanguage("uk") wait(.5)
G.RaidManagerForeverDB.layout = { width = 980, height = 500, chat = 190 }
H.w, H.h, H.chatW, H.chat = 980, 500, 190, true
H.close() H.draw() F.fitMain() wait(.5)
F.showCharacter(F.name) shot("small-uk-big-own")
F.showCharacter("Drunk Wolf") shot("small-uk-big-other")
click("Огляд гіру") wait(.5) shot("small-uk-big-gear-check")
settings("small-uk-big-settings")
F.ThemeManager.setTextSize("normal") H.setLanguage("en") wait(.5)
settings("small-settings")
if not real then
    G.ForeverLevelingBiS_API = nil
    gear(mage.ids)
    F.showCharacter(F.name) shot("flb-gone")
    expect(S.scheme().key == "taco", "TacoTip counts when the addon is gone")
    expectText("771")
end
noErrors()
