-- FL-17: guild teams: an officer picks ranks, a roster and an event of a team, the switcher, "Show only", a member's move, my own move. TEAM-01, 02, 04..07, 09, 16.
wait(3)
local F = addon()
local GF = F.guild
local now = G.GetServerTime()
setRank("Drunk Wolf", 2)
setRank("Drunk Bear", 4)
openAddon("Settings")
expect(#GF.teams() == 0, "no teams yet")
saveScene("settings-before")
click("Guild teams")
wait(.5)
saveScene("ranks-empty")
-- The boxes have no caption: the first column marks teams, the second raid leader ranks.
local function box(rank, column)
    local index
    for i, r in ipairs(rmfWorld.ranks) do if r == rank then index = i end end
    local boxes = {}
    for _, b in ipairs(F.hub.dialog.scrolls.ranks.pool.button) do if b:IsShown() then boxes[#boxes + 1] = b end end
    click(boxes[(index - 1) * 2 + column])
    wait(.3)
end
box("Out of Meta", 1)
box("Expedition", 1)
box("Raid Lead", 2)
saveScene("ranks-picked")
click("Save")
wait(2)
expect(#GF.teams() == 2, "two teams saved")
expect(GF.teamName(GF.team("Drunk Wolf")) == "Out of Meta", "Wolf's team comes from the rank")
local M, X = GF.team("Drunk Wolf"), GF.team("Drunk Bear")
saveScene("settings-after")

-- Members send their wishlists, so they are listed as addon users; Bear has two rosters of his own team.
for _, n in ipairs({ "Drunk Wolf", "Drunk Bear" }) do
    record(n, "WISHLIST", n, { class = "WARRIOR", main = "MDD", updatedAt = now, equip = {}, tier = "000000", wishlist = {} }, "WISH_UPD")
end
wait(1)

-- The same names stand in both lists of the team window: take the one under "My team".
local function pick(name)
    for _, b in ipairs(F.hub.dialog.scrolls.myteam.pool.button) do
        if b:IsShown() and (b.label:GetText() or ""):find(name, 1, true) then return click(b) end
    end
    expect(false, "no team " .. name)
end
-- I am the Guild Master, in no team: I choose one.
nav("Rosters & Members")
click("Create roster")
wait(.5)
saveScene("roster-form-no-team")
click("Cancel")
wait(.3)
F.hub.teamWindow()
wait(.5)
saveScene("choose-team")
pick("Out of Meta")
wait(1)
expect(GF.team("Test Hero") == M, "I chose Out of Meta")

-- A roster of my team with Wolf, and one of the other team made by an officer.
nav("Rosters & Members")
click("Create roster")
wait(.5)
saveScene("roster-form")
fill(1, "Meta evening")
click("Create")
wait(4)
record("Lyra Dawnwhisper", "ROSTERS", "lyra1", { owner = "Lyra Dawnwhisper", core = { "Drunk Bear" }, bench = {}, size = 10,
    name = "Expedition night", team = X }, "ROSTER_UPD")
wait(1)
local id
for key, r in pairs(GF.db.ROSTERS) do if r.name == "Meta evening" then id = key end end
expect(id and GF.db.ROSTERS[id].team == M, "the new roster belongs to my team")
click("+ Core")
wait(4)
draw()
saveScene("members-all")
click("Show only Out of Meta")
wait(.5)
saveScene("members-only-mine")
expect(GF.settings.onlyMyTeam == true, "the first box filters by my team")
click("Show only Out of Meta")
wait(.5)
GF.move(id, "Drunk Wolf", "core")
wait(4)

-- An event of my roster.
click("Create event")
wait(.5)
saveScene("event-form")
click("Create event and notify players")
wait(2)
local ev
for key, e in pairs(GF.db.EVENTS) do if e.roster == id then ev = key end end
expect(ev and GF.db.EVENTS[ev].invites["Drunk Wolf"], "Wolf is invited")

-- The switcher: the other team, then all.
F.hub.teamWindow()
wait(.5)
saveScene("switch")
click("All teams")
wait(1)
nav("Rosters & Members")
saveScene("rosters-all-teams")
GF.viewTeam = X
F.hub.draw()
wait(.5)
saveScene("rosters-other-team")
GF.viewTeam = nil
F.hub.draw()
wait(.5)

-- Wolf's rank changes: gone at once, history untouched.
setRank("Drunk Wolf", 4)
wait(1)
local function listed(name)
    local s = GF.view()
    for _, g in ipairs(s.groups) do
        if g.id == id then for _, p in ipairs(g.core) do if s.people[p].name == name then return true end end end
    end
    for _, e in ipairs(s.events) do
        if e.id == ev then for _, a in ipairs(e.sign) do if a.name == name then return true end end end
    end
    return false
end
expect(not listed("Drunk Wolf"), "Wolf left the roster and the event at once")
nav("Rosters & Members")
saveScene("after-wolf-left")
nav("Calendar")
saveScene("calendar")

-- My own move, with a confirmation.
F.hub.teamWindow()
wait(.5)
pick("Expedition")
wait(.5)
saveScene("move-confirm")
expect(GF.team("Test Hero") == M, "asks first")
click("Move")
wait(3)
expect(GF.team("Test Hero") == X, "moved")
expect(not listed("Test Hero"), "I left the old roster and event")
nav("Rosters & Members")
saveScene("after-my-move")

-- Ukrainian, and the narrowest window.
nav("Settings")
click("Українська")
wait(1)
saveScene("settings-uk")
F.hub.teamWindow()
wait(.5)
saveScene("switch-uk")
F.hub.close()
F.hub.guildTeams()
wait(.5)
saveScene("ranks-uk")
F.hub.close()
F.hub.go(2)
wait(1)
saveScene("rosters-uk")
noErrors()
