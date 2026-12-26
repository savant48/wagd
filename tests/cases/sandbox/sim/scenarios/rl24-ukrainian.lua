-- RL-24: the table and the cards in Ukrainian: what does not fit its place.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
F.language, G.RaidManagerForeverDB.language = "uk", "uk" F.relabel()
local raid = raidOf(10, { master = me, strangers = { "Maximilianus Thunderbrewer" } })
enterRaid("Hyjal Summit", 2950, { size = 20 })
lockout("Hyjal Summit", 2950, 4711)
bossDies(3001, "Khalith the Dreadspinner")
openLoot({ 278913, 278933, 279493 })
L.open() wait(.5)
local function tight(tag)
    local seen, most, what = {}, 0, ""
    local function look(f)
        for _, r in ipairs({ f:GetRegions() }) do
            if r:GetObjectType() == "FontString" and r:IsVisible() and r:GetText() and r:GetText() ~= "" and r:GetWidth() > 0 then
                local need = r.GetUnboundedStringWidth and r:GetUnboundedStringWidth() or r:GetStringWidth()
                if r:GetHeight() < 34 and need / r:GetWidth() > most then most, what = need / r:GetWidth(), r:GetText() end
                if need > r:GetWidth() + 1 and r:GetHeight() < 34 and not seen[r:GetText()] then seen[r:GetText()] = true print(tag .. " TIGHT", string.format("%.0f of %.0f", need, r:GetWidth()), r:GetText()) end
            end
        end
        for _, c in ipairs({ f:GetChildren() }) do if c:IsVisible() then look(c) end end
    end
    look(G.RaidManagerForeverLootWindow)
    if G.RaidManagerForeverLootVote then look(G.RaidManagerForeverLootVote) end
    if G.RaidManagerForeverLootNotice then look(G.RaidManagerForeverLootNotice) end
    print(tag, string.format("fullest line %.0f%%", most * 100), what)
end
saveScene("01-uk-not-started") tight("not started")
L.start(L.run.bosses[1]) wait(.5)
L.roll(L.run.bosses[1], L.run.bosses[1].drops[1]) wait(.2)
click("Maximilianus") wait(.3)
saveScene("02-uk-voting") tight("voting")
click("Видати лут") wait(.2) saveScene("03-uk-confirm") tight("confirm")
W.master = nil L.refresh() wait(.2) tight("no ML") saveScene("04-uk-no-ml") W.master = me
receivesLoot("Maximilianus Thunderbrewer", 278913, 1) wait(.3) tight("given") saveScene("05-uk-given")
lockdown(true) wait(.3) L.prompt(L.run.bosses[1], L.run.bosses[1].drops[2]) wait(.3) tight("lockdown") saveScene("06-uk-lockdown") lockdown(false)
F.language, G.RaidManagerForeverDB.language = "en", "en" F.relabel() L.refresh() wait(.2) tight("english")
noErrors()
