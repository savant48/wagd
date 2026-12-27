-- FL-30: the theme editor: every group, a colour, a copy of a built-in theme. SET-20..SET-27.
openAddon("Settings")
local F = addon()
local T = F.ThemeManager
click("Theme editor") wait(.5)
expectText("Built-in theme: the first change makes your own copy.")
draw() saveScene("00-editor")
for _, name in ipairs({ "Buttons", "Tabs", "Text", "Priorities", "Classes", "Roles", "Item quality", "Calendar", "States", "Chat and tips", "Window" }) do
    click(name) wait(.3)
    draw() saveScene("group-" .. name:gsub("%W", ""))
end
F.themeEditor.select("windowBg", "Main window", "Fill") wait(.3)
F.themeEditor.set("301020") wait(.5)
expect(T.theme:match("^custom"), "a copy of the built-in was made and chosen")
expect(T.palette.windowBg == "301020", "the window took the colour")
expect(T.themes.hybrid.windowBg == "141210", "the built-in is untouched")
draw() saveScene("01-picker")
noErrors()
-- Ukrainian captions and the ready presets, for the eye.
F.language = "uk" F.hub.redraw() wait(.5)
expectText("Редактор тем")
draw() saveScene("02-uk")
for _, id in ipairs({ "frost", "fel", "crimson", "alliance", "arcane", "contrast", "modern" }) do
    T.apply(id) wait(.3)
    draw() saveScene("theme-" .. id)
end
T.apply("hybrid") F.language = "en" F.hub.redraw() wait(.3)
noErrors()
-- Share, Copy and Delete open their windows; a copy is made with the offered name.
click("Theme editor") wait(.5)
T.use(T.list()[#T.list()].id) F.hub.redraw() wait(.3)
click("Share") wait(.3)
expectText("Share theme")
key("ESCAPE") wait(.3)
local before = #T.list()
click("Copy") wait(.3)
expectText("New theme")
click("Done") wait(.3)
expect(#T.list() == before + 1, "a second own theme")
click("Delete") wait(.3)
expectText("will be deleted")
draw() saveScene("03-delete")
key("ESCAPE") wait(.3)
noErrors()
