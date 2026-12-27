-- FL-21: without the Shopping module a recipe cell shows the reagent box anywhere on it; with it the reagents are only
-- on the cart button. The game tooltip only on the written name; both views, a long name, the smallest window. PROF-13.
wait(3)
local sim = require("sim")
local F = addon()
local H = F.hub
local now = G.GetServerTime()
-- The simulator has no recipe data: these calls stand in for the game.
local names = { [2329] = "Elixir of Lion's Strength", [2330] = "Minor Healing Potion", [3170] = "Weak Troll's Blood Potion", [7179] = "Elixir of Water Breathing and of an Extremely Long Name That Does Not Fit One Narrow Cell" }
local mats = { [2449] = "Earthroot", [765] = "Silverleaf", [3371] = "Empty Vial", [2447] = "Peacebloom", [118] = "Minor Healing Potion" }
local made = { [2329] = 2454, [2330] = 118, [3170] = 3382, [7179] = 5996 }
local takes = { [2329] = { { 2449, 1 }, { 765, 1 }, { 3371, 1 } }, [2330] = { { 2447, 1 }, { 765, 1 }, { 3371, 1 } }, [3170] = {} }
for i = 1, 4 do takes[3170][i] = { 9100 + i, i * 5 } end
local late = false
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
local function cell(key, part)
    for _, b in ipairs(H.body.scrolls[key].pool.button) do
        if b:IsVisible() and b.recipe and b.label:GetText():find(part, 1, true) then return b end
    end
    expect(false, "no cell " .. part)
end
-- A point of the cell, "x" units from its left edge.
local function at(b, x)
    local mx, my = find(b)
    local s = b:GetEffectiveScale() / G.UIParent:GetEffectiveScale()
    return { mx + (x - b:GetWidth() / 2) * s, my }
end
local function box() return G.RaidManagerForeverReagentTooltip end
local function away()
    hover("Settings")
    wait(.3)
    expect(not G.GameTooltip:IsShown() and not (box() and box():IsShown()), "tooltips stay after the mouse left")
end
local function check(key, part, scene)
    local b = cell(key, part)
    -- The list by profession has no reagent box: the pane beside it lists them.
    local boxed = key == "personal"
    local function shows() return (box() and box():IsShown()) and true or false end
    local text = math.min(b.label:GetStringWidth(), b.label:GetWidth())
    local pad = b.label:GetLeft() - b:GetLeft()
    expect(text > 20, part .. ": no text width " .. text)
    hover(at(b, pad + 8))
    wait(.3)
    expect(G.GameTooltip:IsShown(), part .. ": no game tooltip on the name")
    expect(shows() == boxed, part .. ": the reagent box on the name")
    saveScene(scene .. "-name")
    if b:GetWidth() - pad - text > 8 then
        hover(at(b, pad + text + 5))
        wait(.3)
        expect(not G.GameTooltip:IsShown(), part .. ": game tooltip right of the text " .. text .. "/" .. b:GetWidth())
        expect(shows() == boxed, part .. ": the reagent box right of the text")
        saveScene(scene .. "-empty")
        -- The simulator takes the offsets of IsMouseOver unscaled: stay clear of the very end.
        hover(at(b, pad + text - 30))
        wait(.3)
        expect(G.GameTooltip:IsShown(), part .. ": back onto the name")
    end
    hover(at(b, pad / 2))
    wait(.3)
    expect(not G.GameTooltip:IsShown() and shows() == boxed, part .. ": left of the text")
    away()
end
-- First as with the module switched off.
local shop = F.shop
F.shop = nil
click("By player")
wait(1)
click("Drunk Wolf")
wait(1)
check("personal", "Lion", "player")
check("personal", "Extremely", "player-long")
click("By profession")
wait(1)
click("Alchemy")
wait(1)
check("crafts", "Lion", "profession")
check("crafts", "Extremely", "profession-long")
H.w, H.h, H.chatW = 980, 500, 220
nav("Home")
nav("Professions")
wait(1)
check("crafts", "Lion", "small-profession")
check("crafts", "Extremely", "small-profession-long")
click("By player")
wait(1)
click("Drunk Wolf")
wait(1)
check("personal", "Lion", "small-player")
-- With the module: no reagent box on a cell, the cart button's tooltip has the reagents.
F.shop = shop
H.redraw()
wait(1)
local function said()
    local out = {}
    for i = 1, G.GameTooltip:NumLines() do out[#out + 1] = G["GameTooltipTextLeft" .. i]:GetText() end
    return table.concat(out, " | ")
end
local function bare(key, scene)
    local b = cell(key, "Lion")
    local pad = b.label:GetLeft() - b:GetLeft()
    hover(at(b, pad + 8))
    wait(.3)
    expect(G.GameTooltip:IsShown() and not box():IsShown(), scene .. ": the name")
    saveScene(scene .. "-name")
    hover(at(b, pad / 2))
    wait(.3)
    expect(not G.GameTooltip:IsShown() and not box():IsShown(), scene .. ": off the name")
    away()
end
local function cart(surface, scene)
    for _, b in ipairs(surface.pool.button) do
        if b:IsVisible() and b.picture and b.picture:IsShown() and b:GetWidth() < 29 and b:GetHeight() < 29 then
            hover(b)
            wait(.3)
            expect(G.GameTooltip:IsShown() and said():find("Add to Cart", 1, true) and said():find("Reagents", 1, true), scene .. ": " .. said())
            saveScene(scene)
            away()
            return
        end
    end
    expect(false, "no cart button: " .. scene)
end
bare("personal", "cart-player")
cart(H.body.scrolls.personal, "cart-player-button")
click("By profession")
wait(1)
click("Alchemy")
wait(1)
bare("crafts", "cart-profession")
cart(H.body, "cart-profession-button")
noErrors()
