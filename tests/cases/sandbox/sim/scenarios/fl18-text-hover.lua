-- FL-18: text with a tooltip does not light up under the mouse, the card under it does and stays lit; tooltips stay. ROS-11, CAL-09, SET-12.
wait(3)
local F = addon()
local GF, H = F.guild, F.hub
local now = G.GetServerTime()
local me = "Test Hero"
openAddon("Rosters & Members")
GF.put("ROSTERS", "r1", { owner = me, core = { me, "Drunk Wolf" }, bench = { "Lyra Dawnwhisper" }, size = 10, name = "Evening Ten",
    schedule = "Tue 20:00–23:00  •  Bring flasks" }, "ROSTER_UPD")
GF.put("EVENTS", "e1", { owner = me, roster = "r1", raid = "Barrow Deeps", size = 10, title = "Barrow night", startTs = now + 60,
    endTs = now + 7200, invites = { [me] = "RDD", ["Drunk Wolf"] = "MDD" } }, "EVENT_CREATE")
wait(1)
-- Every hover area over a text, on the page and in its lists.
local function areas()
    local out = {}
    local function look(s)
        for _, b in ipairs(s.pool.name or {}) do if b:IsVisible() then out[#out + 1] = b end end
        for _, l in pairs(s.scrolls or {}) do look(l) end
    end
    look(H.body)
    return out
end
local function quiet(page, least)
    local list = areas()
    expect(#list >= least, page .. ": only " .. #list .. " hover areas")
    for _, b in ipairs(list) do
        expect(b.hover.alpha == 0 and b.press.alpha == 0, page .. ": a text lights up")
        expect(b:IsMouseEnabled(), page .. ": the tooltip area is gone")
    end
end
nav("Rosters & Members")
quiet("Rosters", 9)
hover("Lyra Dawnwhisper")
wait(.3)
expect(G.GameTooltip:IsShown(), "the player's tooltip still opens")
saveScene("rosters")
-- A card stays lit while the mouse is anywhere on it, its names and buttons included.
local function lit(s)
    local out
    for _, b in ipairs(s.pool.box) do
        if b.lit and b.lit:IsShown() and b:IsVisible() then expect(not out, "two cards are lit") out = b end
    end
    return out
end
local function over(s, area, what)
    hover(area)
    wait(.2)
    local card = lit(s)
    expect(card, what .. ": the card is dark")
    expect(not card or card:GetLeft() <= area:GetLeft() and card:GetBottom() <= area:GetBottom(), what .. ": another card is lit")
    return card
end
local function dark(s, what)
    hover("Settings")
    wait(.2)
    expect(not lit(s), what .. ": lit after the mouse left")
end
local function named(s, text)
    for _, b in ipairs(s.pool.button or {}) do if b:IsVisible() and b.label:GetText() == text then return b end end
end
nav("Rosters & Members")
dark(H.body, "tile")
local tile = over(H.body, H.body.pool.name[1], "tile name")
expect(over(H.body, tile, "tile") == tile, "the same tile")
dark(H.body, "tile")
local people = H.body.scrolls.guild
local row = over(people, people.pool.name[1], "member name")
expect(over(people, people.pool.name[2], "member line") == row, "the same member")
expect(over(people, named(people, "+ Bench"), "+ Bench") == row, "the button lies on the same member")
saveScene("member-button")
dark(people, "member")
local pane = H.body.scrolls.roster
local core = over(pane, named(pane, "–"), "core row")
expect(core and core:GetHeight() < 40, "the row, not the whole group")
for _ = 1, 20 do wheel(pane.frame, -1) end
wait(.5)
over(pane, named(pane, "+"), "bench row")
over(pane, named(pane, "Open"), "roster event")
dark(pane, "roster event")
nav("Calendar")
quiet("Calendar", 2)
saveScene("calendar")
local day
for _, l in pairs(H.body.scrolls) do if named(l, "Confirm") then day = l end end
-- The event itself stays dark: only the row under the mouse lights up, and the buttons.
local first = over(day, day.pool.name[1], "first participant")
expect(first and first:GetHeight() < 50, "the row, not the whole event")
local second = over(day, day.pool.name[2], "second participant")
expect(first ~= second, "each participant has a row of its own")
hover("Accepted")
wait(.2)
expect(lit(day), "the right end of a row is dark")
saveScene("event-row")
hover("Barrow night")
wait(.2)
expect(not lit(day), "the event lights up over its title")
hover(named(day, "Confirm"))
wait(.2)
expect(not lit(day), "the event lights up over a button")
saveScene("event-button")
click("Decline")
wait(1)
expect(not lit(day), "the event lights up after a click")
over(day, day.pool.name[1], "participant after a redraw")
dark(day, "event")
-- Looking for Group: the title, the names and the comment of a listing.
nav("Looking for Group")
receive("Lyra Dawnwhisper", { c = "LFG_SET", id = 7, a = { { id = 1, n = "Ragefire Chasm" } }, wq = true,
    need = { TANK = 1, HEAL = 0, DPS = 2 }, m = { { n = "Lyra Dawnwhisper", r = "HEAL", c = "PRIEST" } }, t = "be nice", at = now })
wait(1)
quiet("LFG", 4)
hover("Ragefire Chasm")
wait(.3)
saveScene("lfg-title")
hover("be nice")
wait(.3)
local function anyLit()
    for _, l in pairs(H.body.scrolls) do if lit(l) then return true end end
end
expect(anyLit(), "the listing is dark")
saveScene("lfg-comment")
-- Usury: the comment of a debt.
nav("Usury")
click("+ Record debt")
wait(.5)
click("Drunk Wolf")
wait(.5)
fill(1, "12")
fill(3, "Mount loan")
click("Create")
wait(1)
quiet("Usury", 1)
hover("Mount loan")
wait(.3)
expect(anyLit(), "the debt is dark")
saveScene("usury-comment")
-- Professions: a crafter.
nav("Professions")
record("Drunk Wolf", "PROFS", "Drunk Wolf", { jobs = { [171] = { skill = 300, recipes = { [2329] = true } } }, updatedAt = now }, "PROFS_UPD")
click("By profession")
wait(1)
click("Alchemy")
wait(1)
for key, l in pairs(H.body.scrolls) do
    local b = l.pool.button and l.pool.button[1]
    if key ~= "makers" and b and b:IsVisible() and b:GetLeft() > H.body.frame:GetLeft() + 200 then click(b) break end
end
wait(1)
local makers = H.body.scrolls.makers
over(makers, makers.pool.button[1], "crafter")
-- Settings: captions that only explain themselves.
nav("Settings")
wait(.5)
for _ = 1, 30 do wheel(H.body.scrolls.settings.viewport, -1) end
wait(.5)
for i, name in ipairs({ "Show tab", "Data exchange" }) do
    local found
    local function look(s)
        for _, b in ipairs(s.pool.button or {}) do
            if b:IsVisible() and b.label:GetText() == name then found = b end
        end
        for _, l in pairs(s.scrolls or {}) do look(l) end
    end
    look(H.body)
    expect(found, "no caption " .. name)
    expect(found.hover.alpha == 0 and found.press.alpha == 0 and not found.glow:IsShown(), name .. " lights up")
    hover(found)
    wait(.3)
    expect(G.GameTooltip:IsShown(), name .. ": the explanation still opens")
    saveScene("settings-" .. i)
end
-- A real button keeps its light.
nav("Rosters & Members")
wait(.5)
local edit
for _, s in ipairs({ H.body, H.body.scrolls.roster }) do
    for _, b in ipairs(s.pool.button or {}) do if b:IsVisible() and b.label:GetText() == "Edit roster" then edit = b end end
end
expect(edit and edit.hover.alpha > 0 and edit.glow:IsShown(), "a button still lights up")
noErrors()
