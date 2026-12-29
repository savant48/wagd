-- FL-42: signing up ahead. The leader accepts, a held place shows on every card, a full list, Invite all,
-- Remove, the narrowest window, Ukrainian. LFG-13..LFG-18.
local F, H
openAddon("Looking for Group")
F = addon()
H = F.hub
local LFG = F.guild.lfg
local lyra, wolf, bear = "Lyra Dawnwhisper", "Drunk Wolf", "Drunk Bear"
local invited = {}
-- The simulator's server clock stands still; this one follows wait().
local base, begun = G.GetServerTime(), G.GetTime()
G.GetServerTime = function() return base + math.floor(G.GetTime() - begun) end
G.C_PartyInfo = G.C_PartyInfo or {}
G.C_PartyInfo.InviteUnit = function(name) invited[#invited + 1] = name end
rmfWorld.members[#rmfWorld.members + 1] = { name = "Grim Oakheart", rank = 3, rankName = "Raider", class = "WARLOCK", online = true, level = 60 }
require("sim").fireEvent("GUILD_ROSTER_UPDATE")
wait(1)

-- My listing starts in an hour: two are accepted, one asks.
click("Create group")
wait(.5)
click("Weekly quest")
click("60")
saveScene("form")
click("Post")
wait(2)
local id = LFG.mine().id
-- With the main window closed: the small request window comes first.
slash("/rmf")
wait(.5)
receive(lyra, { c = "LFG_JOIN", id = id, role = "HEAL", v = 1 }, "WHISPER")
wait(1)
expect(G.RaidManagerForeverLFGPopup:IsShown(), "the request window")
saveScene("popup")
click(G.RaidManagerForeverLFGPopup.yes)
wait(2)
LFG.open()
wait(1)
expect(#invited == 0, "accepting sends no game invite")
expect(#LFG.mine().s == 1, "the place is held")
expectText("Invite all (1)")
receive(bear, { c = "LFG_JOIN", id = id, role = "TANK" }, "WHISPER")
wait(1)
LFG.accept(bear)
wait(2)
local told = rmfWorld.whispers[#rmfWorld.whispers]
expect(told and told.kind == "WHISPER" and told.text:find("TANK"), "a player on an earlier version is told in the chat")
receive(wolf, { c = "LFG_JOIN", id = id, role = "DPS", v = 1 }, "WHISPER")
wait(1)
G.RaidManagerForeverLFGPopup.close:Click()
wait(1)
local sets = sentPackets("LFG_SET")
expect(#sets[#sets].s == 2, "both names travel with the listing")
expectText("Requests")
saveScene("leader")

-- Two listings of others: one holds my place, one is full.
local now = G.GetServerTime()
local function theirs(leader, class, role, id, left, signed)
    receive(leader, { c = "LFG_SET", id = id, a = { { id = 1, n = "Ragefire Chasm" } }, need = { TANK = 1, HEAL = 0, DPS = 0 },
        left = left, s = signed, m = { { n = leader, r = role, c = class } }, t = "bring water", at = now + 2400 })
end
theirs(lyra, "PRIEST", "HEAL", 7, { TANK = 1, HEAL = 0, DPS = 2 },
    { { n = "Test Hero", r = "DPS", c = "MAGE" } })
theirs(wolf, "WARRIOR", "TANK", 8, { TANK = 0, HEAL = 0, DPS = 0 },
    { { n = "Grim Oakheart", r = "DPS", c = "WARLOCK" }, { n = bear, r = "HEAL", c = "DRUID" },
        { n = "Silent Stormcaller", r = "DPS", c = "SHAMAN" }, { n = "Swift Shadowstep", r = "DPS", c = "ROGUE" } })
wait(1)
expect(LFG.count() == 3, "a full listing is shown, not hidden")
expectText("You are signed up")
expectText("Group is full")
local own = F.guild.db.lfg["Test Hero"]
F.guild.db.lfg["Test Hero"] = nil
H.redraw()
wait(.2)
saveScene("others")
F.language = "uk" H.redraw() wait(.2)
saveScene("others-uk")
F.language = "en"
F.guild.db.lfg["Test Hero"] = own
H.redraw()

-- The same in Ukrainian and in the narrowest window.
F.language = "uk" H.redraw() wait(.2)
saveScene("leader-uk")
local w, h = H.w, H.h
H.w, H.h = 980, 560
H.draw() wait(.2)
saveScene("narrow-uk")
F.language = "en"
H.w, H.h = w, h
H.draw() wait(.2)

-- Ten minutes before the start both the leader and those signed up get the icon.
expect(not (G.RaidManagerForeverStartAlert and G.RaidManagerForeverStartAlert:IsShown()), "no reminder yet")
LFG.mine().at = G.GetServerTime() + 590
wait(2)
expect(G.RaidManagerForeverStartAlert and G.RaidManagerForeverStartAlert:IsShown(), "the reminder")

-- One button calls everybody.
click("Invite all (2)")
wait(1)
expect(#invited == 2 and invited[1] == lyra and invited[2] == bear, "both are invited in order")
expectText("invited")
saveScene("invited")
wait(61)
expectText("did not join")

-- Leaving and taking off.
receive(lyra, { c = "LFG_LEAVE", id = id }, "WHISPER")
wait(1)
expect(#LFG.mine().s == 1, "whoever leaves frees the place")
LFG.remove(bear)
wait(1)
expect(#LFG.mine().s == 0, "taken off")
noErrors()
