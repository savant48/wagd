-- FL-19: By profession, the reagents of the chosen recipe above its crafters: names, counts, late name,
-- no data, a long list, the smallest window, both languages. PROF-11, PROF-12.
wait(3)
local F = addon()
local H = F.hub
local now = G.GetServerTime()
-- The simulator has no recipe data: these calls stand in for the game.
local names = { [2329] = "Elixir of Lion's Strength", [2330] = "Minor Healing Potion", [3170] = "Weak Troll's Blood Potion", [7179] = "Elixir of Water Breathing" }
local mats = { [2449] = "Earthroot", [765] = "Silverleaf", [3371] = "Empty Vial", [2447] = "Peacebloom", [118] = "Minor Healing Potion" }
local made = { [2329] = 2454, [2330] = 118, [3170] = 3382, [7179] = 5996 }
local takes = { [2329] = { { 2449, 1 }, { 765, 1 }, { 3371, 1 } }, [2330] = { { 2447, 1 }, { 765, 1 }, { 3371, 1 } }, [3170] = {} }
for i = 1, 12 do takes[3170][i] = { 9100 + i, i * 5 } end
local late = true
local spell, item = G.C_Spell.GetSpellName, G.C_Item.GetItemInfo
G.C_Spell.GetSpellName = function(id) return names[id] or spell(id) end
G.C_Item.GetItemInfo = function(id)
    if id == 3371 and late then return end
    local name = mats[id] or id > 9100 and id < 9200 and "A Reagent With A Very Long Name Number " .. (id - 9100)
    if name then return name, "|cffffffff|Hitem:" .. id .. "|h[" .. name .. "]|h|r", 1 end
    return item(id)
end
G.C_TradeSkillUI = G.C_TradeSkillUI or {}
G.C_TradeSkillUI.GetRecipeOutputItemData = function(id) return { itemID = made[id] } end
G.C_TradeSkillUI.GetRecipeSchematic = function(id)
    local slots = {}
    for _, e in ipairs(takes[id] or {}) do
        slots[#slots + 1] = { reagentType = 1, quantityRequired = e[2], reagents = { { itemID = e[1] } } }
    end
    return { recipeType = 1, outputItemID = made[id], quantityMin = 1, quantityMax = 1, reagentSlotSchematics = slots }
end
openAddon("Professions")
for _, who in ipairs({ "Drunk Wolf", "Lyra Dawnwhisper", "Drunk Bear" }) do
    record(who, "PROFS", who, { jobs = { [171] = { skill = 300, recipes = { [2329] = true, [2330] = true, [3170] = true, [7179] = true } } },
        updatedAt = now }, "PROFS_UPD")
end
click("By profession")
wait(1)
click("Alchemy")
wait(1)
local function texts(s)
    local out = {}
    for i = 1, s.used.label or 0 do out[#out + 1] = s.pool.label[i]:GetText() end
    return table.concat(out, " | ")
end
local function choose(name)
    local list = H.body.scrolls.crafts
    for _, b in ipairs(list.pool.button or {}) do
        if b:IsVisible() and b.label:GetText():find(name, 1, true) then click(b) wait(1) return b end
    end
    expect(false, "no recipe " .. name)
end
-- The box ends above the crafter list, and the list keeps room for a card.
local function fits(what)
    local r, m = H.body.scrolls.reagents, H.body.scrolls.makers
    if r and r.viewport:IsVisible() then
        expect(r.viewport:GetBottom() >= m.viewport:GetTop(), what .. ": the reagents cover the crafters")
    end
    expect(m.viewport:GetHeight() >= 90, what .. ": no room for crafters " .. m.viewport:GetHeight())
end
choose("Lion")
local rows = H.body.scrolls.reagents
expect(texts(rows):find("Earthroot", 1, true) and texts(rows):find("#3371", 1, true), texts(rows))
expect(texts(H.body):find("Reagents", 1, true), "no header")
fits("three reagents")
saveScene("reagents")
late = false
H.redraw()
wait(1)
expect(texts(H.body.scrolls.reagents):find("Empty Vial", 1, true), "the late name")
hover(H.body.scrolls.reagents.pool.item[1])
wait(.3)
expect(G.GameTooltip:IsShown(), "the reagent tooltip")
saveScene("tooltip")
hover("Settings")
choose("Water")
expect(texts(H.body):find("The game gave no reagent data.", 1, true), "no data line")
fits("no data")
saveScene("no-data")
choose("Weak")
rows = H.body.scrolls.reagents
expect(rows.limit > 0, "a long list scrolls")
for _ = 1, 20 do wheel(rows.frame, -1) end
wait(.5)
expect(texts(rows):find("Number 12", 1, true), "the last reagent: " .. texts(rows))
fits("twelve reagents")
saveScene("long")
-- The smallest window with the widest chat.
H.w, H.h, H.chatW = 980, 500, 220
nav("Home")
nav("Professions")
wait(1)
choose("Weak")
fits("smallest window")
saveScene("smallest")
F.language = "uk"
H.redraw()
wait(1)
expect(texts(H.body):find("Реагенти", 1, true), "Ukrainian header")
saveScene("smallest-uk")
F.language = "en"
H.redraw()
noErrors()
