-- FL-28: Gear Check model. A dwarf man looks at a night elf woman and a troll man. The client's own
-- GetPlayerActor picks the actor among the tags of scene 596; the actors are stand-ins (the simulator
-- has no 3D models). Grey with a reason until a player of that sex is targeted. GEAR-08, GEAR-09.
wait(3)
setProfile({ race = "Dwarf", sex = 2 })
local F = addon()
local now = G.GetServerTime()
local tags = { "player", "tauren-male", "gnome", "dwarf-male", "scourge-male", "goblin-male", "goblin-female",
    "orc", "tauren-female", "troll-male", "troll-female", "scourge-female" }
G.ModelSceneMixin.TransitionToModelSceneID = function(scene)
    scene.tagToActor = {}
    for _, tag in ipairs(tags) do
        local actor = { tag = tag, tried = {} }
        function actor:SetModelByUnit(unit, _, _, _, _, _, race) self.unit, self.race, self.scene = unit, race, scene return true end
        function actor:SetOnModelLoadedCallback() end
        function actor:IsLoaded() return self.unit ~= nil end
        function actor:Undress() self.tried = {} end
        function actor:TryOn(link) self.tried[#self.tried + 1] = link return 0 end
        scene.tagToActor[tag] = actor
    end
    rmfScenes = rmfScenes or {}
    rmfScenes[#rmfScenes + 1] = scene
end
local people = { ["Lyra Dawnwhisper"] = { "NightElf", 3 }, ["Drunk Wolf"] = { "Troll", 2 } }
local roster = G.GetGuildRosterInfo
G.GetGuildRosterInfo = function(i)
    local row = { roster(i) }
    if not row[1] then return end
    row[17] = "Player-" .. i
    return unpack(row, 1, 17)
end
G.GetPlayerInfoByGUID = function(guid)
    local name = G.GetGuildRosterInfo(tonumber(guid:match("%d+")))
    local who = people[name]
    if who then return "x", "x", "x", who[1], who[2] end
end
for name in pairs(people) do
    record(name, "WISHLIST", name, { class = "PRIEST", main = "HEAL", updatedAt = now, tier = "000000",
        rev = now * 1000, equip = { [1] = F.hints.HEAD[1] }, wishlist = {} }, "WISH_UPD")
end
local sexes = { player = 2 }
G.UnitSex = function(unit) return sexes[unit] end
G.UnitIsPlayer = function(unit) return sexes[unit] ~= nil end
G.UnitIsVisible = function() return true end
-- The actor that was given a model and is on the screen.
local function onScreen()
    for _, scene in ipairs(rmfScenes or {}) do
        if scene:IsShown() then
            for tag, actor in pairs(scene.tagToActor) do
                if actor.unit then return tag, actor end
            end
        end
    end
end

-- One's own sex is taken with the window still shut.
fire("PLAYER_TARGET_CHANGED")
wait(1)
expect(rmfScenes and #rmfScenes == 8, "eight bodies before the window opens: " .. tostring(rmfScenes and #rmfScenes))
openAddon("Raids & Wishlist")
click("Gear Check")
wait(1)
click("Lyra Dawnwhisper")
wait(1)
expectText("Grey until you")
expect(not onScreen(), "no body of that sex yet")
draw()
saveScene("grey")
sexes.target = 3
fire("PLAYER_TARGET_CHANGED")
wait(4)
local tag, actor = onScreen()
expect(tag == "player", "a night elf woman is drawn by the player actor, not the viewer's: " .. tostring(tag))
expect(actor and actor.race == 4 and actor.unit == "target" and #actor.tried == 1, "re-raced and dressed")
sexes.target = nil
click("Drunk Wolf")
wait(4)
tag, actor = onScreen()
expect(tag == "troll-male" and actor.race == 8, "a troll man has their own actor: " .. tostring(tag))
click("Lyra Dawnwhisper")
wait(4)
expect(onScreen() == "player", "kept after the target walked away")
-- The viewer's own actor, which the addon used for everybody before.
local own = rmfScenes[1]:GetPlayerActor()
expect(own and own.tag == "dwarf-male", "the client's default is the viewer's actor: " .. tostring(own and own.tag))
draw()
saveScene("dressed")
noErrors()
