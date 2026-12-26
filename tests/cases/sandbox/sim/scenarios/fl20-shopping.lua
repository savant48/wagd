-- FL-20: the Shopping module. A cart button by each recipe, the list window with crafts,
-- what the bags hold, totals, Clear; both views and both languages. SHOP-01…SHOP-05.
wait(3)
local sim = require("sim")
local F = addon()
local H = F.hub
local now = G.GetServerTime()
-- The simulator has no recipe data: these calls stand in for the game.
local names = { [2329] = "Elixir of Lion's Strength", [2330] = "Minor Healing Potion", [3170] = "Weak Troll's Blood Potion", [7179] = "Elixir of Water Breathing" }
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
local bags = {}
G.C_Item.GetItemCount = function(id) return bags[id] or 0 end
local function texts(s)
    local out = {}
    for i = 1, s.used.label or 0 do out[#out + 1] = s.pool.label[i]:GetText() end
    return table.concat(out, " | ")
end
local function carts(s)
    local out = {}
    for _, b in ipairs(s.pool.button or {}) do
        if b:IsVisible() and b.picture and b.picture:IsShown() then out[#out + 1] = b end
    end
    return out
end
local function list() return F.hub.body.scrolls.personal end
click("By player")
wait(1)
click("Drunk Wolf")
wait(1)
expect(#carts(list()) == 4, "a cart button per recipe: " .. #carts(list()))
expect(#carts(H.body) >= 1, "the Show cart button")
local add = carts(list())[1]
hover(add)
wait(.3)
expect(G.GameTooltip:IsShown(), "the cart tooltip")
saveScene("button-tooltip")
click(add)
click(add)
wait(.5)
click(carts(list())[2])
wait(.5)
local window = G.RaidManagerForeverShoppingWindow
expect(window and window:IsShown(), "the window")
local saved = G.RaidManagerForeverShoppingDB
expect(#saved.items == 2 and saved.items[1].count == 2, "two presses, two crafts")
saveScene("list")
saved.items[1].open, saved.items[2].open = true, true
bags[765], bags[3371] = 8, 1
sim.fireEvent("BAG_UPDATE_DELAYED")
wait(.5)
saveScene("expanded")
-- A soulbound reagent is the crafter's own: not in the list to buy.
local info = G.C_Item.GetItemInfo
G.C_Item.GetItemInfo = function(id)
    if id == 2449 then return "Earthroot", "|cffffffff|Hitem:2449|h[Earthroot]|h|r", 1, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 1 end
    return info(id)
end
F.shop.refresh()
wait(.5)
local shown = {}
local function read(f)
    for _, r in ipairs({ f:GetRegions() }) do
        if r:IsVisible() and r:GetObjectType() == "FontString" then shown[#shown + 1] = r:GetText() end
    end
    for _, c in ipairs({ f:GetChildren() }) do if c:IsVisible() then read(c) end end
end
read(window)
shown = table.concat(shown, " | ")
expect(shown:find("Silverleaf", 1, true) and not shown:find("Earthroot", 1, true), "soulbound is listed: " .. shown)
saveScene("soulbound")
G.C_Item.GetItemInfo = info
F.shop.refresh()
-- The game's own auction window; only what it asks the server for is watched.
local query
local send = G.C_AuctionHouse.SendBrowseQuery
G.C_AuctionHouse.SendBrowseQuery = function(q) query = q return send and send(q) end
sim.fireEvent("AUCTION_HOUSE_SHOW")
wait(.5)
local lens
local function look(f)
    for _, c in ipairs({ f:GetChildren() }) do
        if c:IsVisible() then
            if not lens and c:GetObjectType() == "Button" and c:GetWidth() == 18 and c.glyph and c.glyph:IsShown() then lens = c end
            look(c)
        end
    end
end
look(window)
expect(lens, "no search button at the auction house")
hover(lens)
wait(.3)
saveScene("auction")
-- From the Sell page, where the search box is hidden and is emptied when shown again.
G.AuctionHouseFrame:SetDisplayMode(G.AuctionHouseFrameDisplayMode.ItemSell)
click(lens)
wait(.5)
local house = G.AuctionHouseFrame
expect(house and house:IsShown(), "the game's auction window")
local name = query and query.searchString
expect(name == "Earthroot" or name == "Silverleaf" or name == "Empty Vial", "searched: " .. tostring(name))
-- The same query as the game's Search button sends.
local asked = query
query = nil
house.SearchBar:StartSearch()
expect(query and query.searchString == asked.searchString and #query.filters == #asked.filters, "differs from the Search button")
for _, filter in ipairs(asked.filters) do expect(filter ~= G.Enum.AuctionHouseFilter.ExactMatch, "exact match asked") end
query = asked
-- Opening the reagent in the results: the game's buy page with one lot on sale.
local wantedName = asked.searchString
local wantedId = wantedName == "Earthroot" and 2449 or wantedName == "Silverleaf" and 765 or 3371
bags[wantedId] = 0
G.C_AuctionHouse.GetItemKeyInfo = function() return { itemName = wantedName, isCommodity = true, quality = 1, iconFileID = 134400, itemID = wantedId } end
G.C_AuctionHouse.GetCommoditySearchResultsQuantity = function() return 200 end
G.C_AuctionHouse.HasFullCommoditySearchResults = function() return true end
G.C_AuctionHouse.HasSearchResults = function() return true end
G.C_AuctionHouse.GetNumCommoditySearchResults = function() return 1 end
G.C_AuctionHouse.GetCommoditySearchResultInfo = function() return { itemID = wantedId, quantity = 200, numOwnerItems = 0, unitPrice = 25, owners = {}, auctionID = 1, containsOwnerItem = false } end
local buy = house.CommoditiesBuyFrame
buy:SetItemIDAndPrice(wantedId, 25)
house:SetDisplayMode(G.AuctionHouseFrameDisplayMode.CommoditiesBuy)
sim.fireEvent("COMMODITY_SEARCH_RESULTS_RECEIVED")
wait(.5)
local amount = buy.BuyDisplay.QuantityInput:GetQuantity()
expect(amount == 2, "the amount still missing: " .. tostring(amount))
saveScene("amount")
expect(house.SearchBar.SearchBox:GetText() == name, "the search box: " .. tostring(house.SearchBar.SearchBox:GetText()))
saveScene("searched")
G.AuctionHouseFrame:Hide()
sim.fireEvent("AUCTION_HOUSE_CLOSED")
wait(.5)
lens = nil
look(window)
expect(lens and lens:GetAlpha() < .6, "after the auction house the button stays, dim")
hover("Settings")
wait(.3)
hover(lens)
wait(.3)
saveScene("auction-closed")
-- A long list scrolls inside the window.
for _, b in ipairs(carts(list())) do click(b) wait(.2) end
for _, it in ipairs(saved.items) do it.open = true end
F.shop.refresh()
wait(.5)
saveScene("long")
F.shop.close()
click("By profession")
wait(1)
click("Alchemy")
wait(1)
expect(#carts(H.body) == 2, "Show cart and the button by the chosen recipe: " .. #carts(H.body))
saveScene("by-profession")
click(carts(H.body)[2])
wait(.5)
expect(window:IsShown(), "opens from By profession")
F.language = "uk"
H.redraw()
F.shop.refresh()
wait(1)
saveScene("uk")
click("Очистити")
wait(.5)
expect(#G.RaidManagerForeverShoppingDB.items == 0, "cleared")
saveScene("empty")
F.language = "en"
H.redraw()
noErrors()
