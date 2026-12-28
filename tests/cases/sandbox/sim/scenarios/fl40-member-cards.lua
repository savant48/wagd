-- FL-40: Guild members cards take the class colour; an alt's card names the main, the main's card
-- lists nothing. Search by the main's name, off-spec matches, themes, text sizes, Ukrainian. ROS-15.
local sim = require("sim")
wait(3)
local F = addon()
local GF, H = F.guild, F.hub
local now = G.GetServerTime()
for i, m in ipairs({ { "Sly Fox", "ROGUE" }, { "Holy Ram", "PALADIN" }, { "Dark Owl", "WARLOCK" },
    { "Storm Elk", "SHAMAN" }, { "Keen Hawk", "HUNTER" }, { "Odd One", "DEATHKNIGHT" } }) do
    rmfWorld.members[#rmfWorld.members + 1] = { name = m[1], rank = 3, rankName = "Raider", class = m[2],
        online = i < 4, level = 60 }
end
sim.fireEvent("GUILD_ROSTER_UPDATE")
wait(2)
openAddon("Rosters & Members")
local account = { main = "Drunk Wolf", at = now, chars = { "Drunk Wolf", "Drunk Bear", "Sly Fox" } }
local specs = { ["Drunk Wolf"] = { "WARRIOR", "TANK", "MDD" }, ["Drunk Bear"] = { "DRUID", "HEAL" },
    ["Sly Fox"] = { "ROGUE", "MDD" }, ["Lyra Dawnwhisper"] = { "PRIEST", "HEAL", "RDD" } }
for name, v in pairs(specs) do
    record(name, "WISHLIST", name, { class = v[1], main = v[2], off = v[3], updatedAt = now, equip = {},
        tier = "000000", wishlist = {}, note = name == "Drunk Bear" and "bank and food" or nil,
        account = name ~= "Lyra Dawnwhisper" and account or nil }, "WISH_UPD")
end
record("Lyra Dawnwhisper", "ROSTERS", "cards1", { owner = "Test Hero", core = { "Test Hero" }, bench = {}, size = 10,
    name = "Monday" }, "ROSTER_UPD")
wait(1)
click("Show players without the addon")
wait(2)

local list = H.body.scrolls.guild
local function plain(text) return (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
local function lines(part)
    local out = {}
    for _, l in ipairs(list.pool.label) do
        if l:IsShown() and plain(l:GetText()):find(part, 1, true) then out[#out + 1] = plain(l:GetText()) end
    end
    return out
end
-- Cards are the full-width boxes of the list; role chips and badges are narrower.
local function cards()
    local out = {}
    for _, box in ipairs(list.pool.box) do
        if box:IsShown() and box.rect.w == list.w then out[#out + 1] = box end
    end
    table.sort(out, function(a, b) return a.rect.y < b.rect.y end)
    return out
end
local function variants()
    local seen = {}
    for _, box in ipairs(cards()) do seen[box.variant] = (seen[box.variant] or 0) + 1 end
    return seen
end
local function apart(label)
    local all = cards()
    for i = 2, #all do
        expect(all[i].rect.y >= all[i - 1].rect.y + all[i - 1].rect.h, label .. ": card " .. i .. " overlaps")
    end
end

local seen = variants()
for _, class in ipairs({ "MAGE", "WARRIOR", "DRUID", "PRIEST", "ROGUE" }) do
    expect(seen["class_" .. class], "a card of " .. class)
end
list:scrollTo(list.limit) wait(.3)
expect(variants().card == 1, "an unknown class keeps the plain card")
list:scrollTo(0) wait(.3)
expect(#lines("Alt of Drunk Wolf") >= 1, "an alt names the main")
expect(#lines("Alts:") == 0, "no list of alts on the main's card")
apart("en")
saveScene("cards")

-- Search by the main's name finds the main and the alts.
local box
local function search(text)
    for _, child in ipairs({ H.body.frame:GetChildren() }) do
        if child:IsVisible() and child:GetObjectType() == "EditBox" then box = child end
    end
    box:SetText(text)
    local typed = box:GetScript("OnTextChanged")
    if typed then typed(box, true) end
    wait(1)
end
search("drunk wolf")
expect(#cards() == 3, "the main and two alts, got " .. #cards())
expect(#lines("Alt of Drunk Wolf") == 2, "both alts name the main")
apart("search")
saveScene("search")
search("sly")
expect(#cards() == 1 and #lines("Alt of Drunk Wolf") == 1, "the alt alone still says whose it is")
search("")

-- A role filter: a match by the off spec only is a paler card of the same class.
-- The filter buttons of the list, not the role groups of the roster beside it.
local function filter(role)
    for _, b in ipairs(H.body.pool.button) do
        if b:IsShown() and b.label:GetText() == role then click(b) wait(1) return end
    end
    expect(false, "no filter button " .. role)
end
filter("MDD")
expect(variants().class_WARRIOR_dim == 1, "the warrior matches MDD by the off spec")
apart("filter")
saveScene("filter")
filter("All")

for _, size in ipairs({ "big", "small", "normal" }) do
    F.ThemeManager.setTextSize(size) wait(.5) H.redraw() wait(.5)
    apart(size)
    saveScene("size-" .. size)
end
for _, theme in ipairs({ "modern", "frost", "contrast", "alliance", "hybrid" }) do
    F.ThemeManager.apply(theme) wait(.3) H.redraw() wait(.5)
    saveScene("theme-" .. theme)
end

F.language = "uk" H.redraw() wait(1)
expect(#lines("Альт персонажа Drunk Wolf") >= 1, "the Ukrainian line")
apart("uk")
saveScene("uk")
F.language = "en"
-- Pictures: the list scrolled down, then the main with the alts in other themes and in Ukrainian.
list:scrollTo(list.limit) wait(.5)
saveScene("end")
search("drunk wolf")
for _, theme in ipairs({ "modern", "contrast", "frost" }) do
    F.ThemeManager.apply(theme) wait(.3) H.redraw() wait(.5)
    saveScene("alts-" .. theme)
end
F.ThemeManager.apply("hybrid")
F.language = "uk" H.redraw() wait(1)
saveScene("alts-uk")
F.language = "en" H.redraw()
noErrors()
