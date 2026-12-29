-- FL-51: Raid Browser bosses are switches: two at once, All, Clear, filters over the merged
-- loot, shared items, the narrow page, Ukrainian. Cases WL-16, WL-17.
openAddon("Raids & Wishlist")
local F = addon()
click("Raid Browser")
wait(1)
local function shot(name) wait(1) draw() saveScene(name) end
local function rows()
    local list = {}
    local function look(frame)
        if frame.levels and frame:IsVisible() then list[#list + 1] = frame end
        for _, child in ipairs({ frame:GetChildren() }) do look(child) end
    end
    look(F.hub.win)
    return list
end
local function wheel(delta)
    local area = rows()[1]:GetParent()
    area:GetScript("OnMouseWheel")(area, delta)
end
-- Short captions are a part of others, so these buttons are found by their whole text;
-- of a filter button and its open menu entry the entry comes last.
local function button(text)
    local found
    local function look(frame)
        if frame.label and frame:IsVisible() and frame.GetObjectType and frame:GetObjectType() == "Button" and frame.label:GetText() == text then found = frame end
        for _, child in ipairs({ frame:GetChildren() }) do look(child) end
    end
    look(F.hub.win)
    return found
end
expect(find("11 drops"), "a raid opens on its first boss")
shot("one-boss")

click("Khalith the Dreadspinner")
wait(.5)
expect(find("22 drops") and find("/  22"), "the second boss is added to the first")
shot("two-bosses")
wheel(-3)
shot("two-bosses-scrolled")
wheel(3)

for _, text in ipairs({ "All types", "Cloth", "All slots", "Head", "Hands", "Waist", "Head, Hands, Waist" }) do
    click(button(text)) -- the last one closes the menu
end
wait(.5)
expect(find("2 drops") and #rows() == 3, "the filters work on the loot of both bosses")
shot("two-bosses-filtered")
click(button("Cloth"))
click(button("All types"))
click(button("Head, Hands, Waist"))
click(button("All slots"))
wait(.5)
expect(find("22 drops"), "All types and All slots bring everything back")

click("View bosses demand")
wait(.5)
expect(find("Selected bosses"), "Demand lists the loot of both")
shot("demand-two")
click("Raid Browser")
wait(.5)
expect(find("22 drops"), "the choice is still there")

click("Clear")
wait(.5)
expect(find("Pick one or more bosses"), "nothing ticked: a hint instead of loot")
expect(#rows() == 0, "no rows without a boss")
shot("clear")
click(button("All"))
wait(.5)
expect(find("124 drops"), "All shows the whole raid")
shot("all")
local started = debugprofilestop and debugprofilestop() or 0
for _ = 1, 20 do wheel(-1) end
print("20 wheel notches over a whole raid, ms: " .. ((debugprofilestop and debugprofilestop() or 0) - started))
shot("all-scrolled")

-- One item of three bosses: one row that names them all.
click("Barrow Deeps (10)")
click("Hyjal Summit (20)")
wait(.5)
click("Clear")
click("Sylvestris Dusksong")
click("Elder Minderel")
click("Anara Chillwind")
wait(.5)
local times = 0
for _ = 1, 15 do
    for _, row in ipairs(rows()) do
        if row.id == 266436 then times = times + 1 end
    end
    if times > 0 then break end
    wheel(-1)
end
print("rows of the shared item: " .. times)
expect(times == 1 and find("Also: "), "a shared item is one row and names the other bosses")
shot("shared-item")
F.resizeRaids(552, 426)
F.refresh()
shot("narrow")
F.resizeRaids(F.hub.body.w, F.hub.body.h)
F.language = "uk"
F.relabel()
F.refresh()
shot("ukrainian")
F.resizeRaids(552, 426)
F.refresh()
shot("ukrainian-narrow")
F.resizeRaids(F.hub.body.w, F.hub.body.h)
F.language = "en"
F.relabel()

-- The other raid kept its own choice.
click("Hyjal Summit (20)")
click("Barrow Deeps (10)")
wait(.5)
expect(find("124 drops"), "each raid remembers its bosses")
-- Big text on the narrow page.
F.ThemeManager.setTextSize("big")
F.resizeRaids(552, 426)
F.refresh()
shot("big-narrow")
noErrors()
