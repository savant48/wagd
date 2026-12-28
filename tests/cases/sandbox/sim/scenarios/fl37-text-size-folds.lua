-- FL-37: "Text size" in Settings and folding professions. SET-09, PROF-11.
-- Every page is drawn Normal and then Big, at the smallest and at the default window:
-- a written line that is cut on Big but not on Normal fails the run.
wait(3)
local now = G.GetServerTime()
openAddon("Settings")
local F = addon()
local H = F.hub

-- Every shown line of the addon, in any of its windows, that does not fit its room.
local function cuts()
    local out = {}
    for r in pairs(F.ThemeManager.fonts) do
        if r.fits and r:IsVisible() and r:GetAlpha() > 0 then
            local value = r:GetText()
            if value and value ~= "" then
                local width, height, cut = r:GetWidth(), r:GetHeight()
                if r.wraps then cut = height > 0 and r:GetStringHeight() > height + 1
                else cut = width > 1 and r:GetUnboundedStringWidth() > width + 1 end
                if cut then out[(value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))] = true end
            end
        end
    end
    return out
end

local function size(name)
    F.ThemeManager.setTextSize(name)
    wait(.5)
end

record("Drunk Wolf", "PROFS", "Drunk Wolf", { jobs = {
    [197] = { skill = 300, recipes = { [2329] = true, [2330] = true, [3170] = true, [7179] = true, [2331] = true, [2332] = true, [2333] = true, [2334] = true, [2335] = true, [2336] = true, [2337] = true, [3171] = true, [3172] = true, [3173] = true, [3174] = true, [3175] = true, [3176] = true, [3177] = true, [3188] = true, [3230] = true, [3447] = true, [3448] = true, [3449] = true, [3450] = true } },
    [333] = { skill = 290, recipes = { [7418] = true, [7420] = true, [7426] = true, [7428] = true } } },
    updatedAt = now }, "PROFS_UPD")

local shots = { settings = true, byPlayer = true }
local pages = {
    { "settings", function() H.go(7) end },
    { "home", function() H.go(9) end },
    { "raids", function() H.go(1) end },
    { "rosters", function() H.go(2) end },
    { "calendar", function() H.go(3) end },
    { "byPlayer", function() H.go(4) click(F.T("By player")) wait(.3) click("Drunk Wolf") end },
    { "byProfession", function() H.go(4) click(F.T("By profession")) end },
    { "bank", function() H.go(5) end },
    { "usury", function() H.go(6) end },
    { "lfg", function() H.go(8) end },
}
local found = {}
local function tour(label, save)
    for _, page in ipairs(pages) do
        local seen = {}
        for _, name in ipairs({ "normal", "big", "small" }) do
            size(name)
            page[2]()
            wait(.6)
            H.flush()
            draw()
            seen[name] = cuts()
            if save and (shots[page[1]] or name == "big") then saveScene(label .. "-" .. page[1] .. "-" .. name) end
        end
        for value in pairs(seen.big) do
            if not seen.normal[value] then found[#found + 1] = label .. " " .. page[1] .. ": " .. value end
        end
    end
end

tour("default", true)

-- Folding a profession in By player: the second one comes right under the first header.
size("normal")
H.go(4)
click("By player")
wait(.3)
click("Drunk Wolf")
wait(.5)
click("Tailoring (300)")
wait(.5)
draw()
expectText("Enchanting (290)")
saveScene("folded")
H.go(7)
H.go(4)
wait(.5)
draw()
saveScene("folded-back")
click("Tailoring (300)")
wait(.5)

-- The smallest window, the chat beside it, at the ends of the UI scale.
local function smallest(scale)
    F.guild.settings.uiScale = scale
    G.RaidManagerForeverDB.layout = { width = 980, height = 500, chat = 190 }
    H.w, H.h, H.chatW = 980, 500, 190
    H.chat = true
    H.close()
    H.draw()
    F.fitMain()
    wait(.5)
end
smallest(65)
tour("min65", true)
smallest(115)
tour("min115", true)
smallest(85)
H.setLanguage("uk")
wait(.5)
tour("uk", true)
for _, name in ipairs({ "normal", "big" }) do
    size(name)
    H.go(7)
    wait(.6)
    H.flush()
    draw()
    saveScene("uk-settings-" .. name)
end
H.setLanguage("en")
wait(.5)

-- The addon's other windows: Raid Loot in the Dev simulation, Roll bonus, summons, the cart.
H.go(1)
slash("/rmf dev")
wait(1)
click("Random 3")
wait(.3)
click("Kill boss")
wait(2)
click("Loot Table")
wait(1)
click("Start all")
wait(1)
local windows = {
    { "loot", function() end },
    { "bonus", function() slash("/rmf roll") end },
    { "summon", function() slash("/rmf summon") end },
    { "quick", function() slash("/rmf bar") end },
    { "cart", function() F.shop.add(2329, "Elixir of Lion's Strength") end },
}
for _, w in ipairs(windows) do
    local seen = {}
    size("normal")
    w[2]()
    wait(.6)
    for _, name in ipairs({ "normal", "big", "small" }) do
        size(name)
        wait(.6)
        draw()
        seen[name] = cuts()
        if name ~= "small" then saveScene("window-" .. w[1] .. "-" .. name) end
    end
    for value in pairs(seen.big) do
        if not seen.normal[value] then found[#found + 1] = w[1] .. ": " .. value end
    end
end

expect(#found == 0, "cut on Big only:\n" .. table.concat(found, "\n"))
expect(F.guild.settings.uiScale == 85, "the text size leaves the UI scale alone")
size("big")
reload()
wait(3)
expect(addon().guild.settings.textSize == "big", "the text size survives /reload")
addon().ThemeManager.setTextSize("normal")
expect(G.RaidManagerForeverDB.settings.textSize == nil, "Normal is not stored")
noErrors()
