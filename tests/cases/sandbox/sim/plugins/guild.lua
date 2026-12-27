-- The simulator knows no guild, raid or surname. This plugin answers those game calls from one
-- table, `world`, before the addon loads, and adds steps for a scripted guildmate.
-- It imitates the game's API, not the game: rights, limits and timing stay for the real client.
local sim = require("sim")
local plugins = require("plugins")
local G = sim.G

-- A /reload boots again in the same process: the world stays, as the server would.
rmfWorld = rmfWorld or {
    me = "Test Hero",
    guild = "Sandbox Guild",
    faction = "Horde",
    raid = nil,          -- list of full names, me first, while in a raid
    leader = true,
    locked = false,      -- the game blocks addon messages
    code = 0,            -- SendAddonMessage result
    sent = {},           -- everything the addon sent
    whispers = {},
    ranks = { "Guild Master", "Officer", "Out of Meta", "Raider", "Expedition", "Raid Lead" },
    members = {
        { name = "Test Hero", rank = 0, rankName = "Guild Master", class = "MAGE", online = true, level = 60 },
        { name = "Lyra Dawnwhisper", rank = 1, rankName = "Officer", class = "PRIEST", online = true, level = 60 },
        { name = "Drunk Wolf", rank = 3, rankName = "Raider", class = "WARRIOR", online = true, level = 60 },
        { name = "Drunk Bear", rank = 3, rankName = "Raider", class = "DRUID", online = false, level = 58 },
    },
}
local world = rmfWorld

local function split(name) return name:match("^(%S+) (.+)$") end
local function unitName(unit)
    if unit == "player" then return split(world.me) end
    local i = type(unit) == "string" and tonumber(unit:match("^raid(%d+)$") or "")
    if i and world.raid and world.raid[i] then return split(world.raid[i]) end
end
local function member(name)
    for _, m in ipairs(world.members) do if m.name == name then return m end end
end
local function guild() return world.guild end

-- After the simulator's own functions and the interface, before the addons.
plugins.onBoot(function()
    local old = { name = G.UnitName, exists = G.UnitExists, class = G.UnitClass, sub = G.GetNumSubgroupMembers }
    G.UnitName = function(unit)
        local first, last = unitName(unit)
        if first then return first, last end
        return old.name(unit)
    end
    G.UnitNameUnmodified = G.UnitName
    G.UnitFactionGroup = function() return world.faction, world.faction end
    G.UnitClass = function(unit)
        local first, last = unitName(unit)
        local m = first and member(first .. " " .. last)
        if m then return m.class:sub(1, 1) .. m.class:sub(2):lower(), m.class, 1 end
        return old.class(unit)
    end
    G.UnitExists = function(unit) return unitName(unit) ~= nil or old.exists(unit) end
    G.IsInRaid = function(category) return world.raid ~= nil and category ~= 2 end -- 2: an instance group
    G.IsInGroup = function(category) return world.raid ~= nil and category ~= 2 end
    G.UnitGroupRolesAssigned = function() return "NONE" end
    G.GetNumGroupMembers = function() return world.raid and #world.raid or 0 end
    G.GetNumSubgroupMembers = function() return world.raid and math.min(4, #world.raid - 1) or 0 end
    G.UnitIsConnected = function() return true end
    G.UnitIsGroupLeader = function(unit)
        if not world.raid then return false end
        local first, last = unitName(unit)
        return first ~= nil and (first .. " " .. last) == (world.leader and world.me or world.raid[2])
    end

    G.GetRaidRosterInfo = function(i)
        local name = world.raid and world.raid[i]
        if not name then return end
        local m = member(name) or { class = "WARRIOR", level = 60 }
        local leads = world.leader and i == 1 or not world.leader and i == 2
        return name, leads and 2 or 0, math.ceil(i / 5), m.level, m.class, m.class, "Orgrimmar", true, false, nil, false, "NONE"
    end

    G.IsInGuild = function() return guild() ~= nil end
    G.GetGuildInfo = function() if guild() then return guild(), "Guild Master", 0 end end
    G.GetNumGuildMembers = function()
        if not guild() then return 0, 0, 0 end
        local on = 0
        for _, m in ipairs(world.members) do if m.online then on = on + 1 end end
        return #world.members, on, on
    end
    G.GetGuildRosterShowOffline = function() return true end
    G.SetGuildRosterShowOffline = function() end
    G.GetGuildRosterInfo = function(i)
        local m = world.members[i]
        if not m then return end
        return m.name, m.rankName, m.rank, m.level, m.class, "Orgrimmar", "", "", m.online, 0, m.class,
            0, 0, false, false, 0, "Player-1-0000000" .. i
    end
    G.GuildControlGetNumRanks = function() return #world.ranks end
    G.GuildControlGetRankName = function(i) return world.ranks[i] end
    G.C_GuildInfo = G.C_GuildInfo or {}
    G.C_GuildInfo.GuildRoster = function() end

    G.C_ChatInfo.RegisterAddonMessagePrefix = function() return 0 end
    G.C_ChatInfo.InChatMessagingLockdown = function() return world.locked end
    G.C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
        if world.locked then return 11 end
        if world.code ~= 0 then return world.code end
        world.sent[#world.sent + 1] = { prefix = prefix, text = text, channel = channel, target = target }
        return 0
    end
    G.C_ChatInfo.SendChatMessage = function(text, kind)
        world.whispers[#world.whispers + 1] = { text = text, kind = kind }
    end
end)

plugins.addSteps(function(steps)
    -- The addon's decoded FGH1 packets of one command (or one domain), oldest first.
    function steps.sentPackets(command)
        local E, open, out = G.C_EncodingUtil, {}, {}
        for _, m in ipairs(world.sent) do
            local id, i, n, data = m.text:match("^1~(%d+)~(%d+)~(%d+)~(.+)$")
            if m.prefix == "FGH1" and id then
                open[id] = (tonumber(i) == 1 and "" or open[id] or "") .. data
                if i == n then
                    local p = E.DeserializeCBOR(E.DecompressString(E.DecodeBase64(open[id])))
                    p.channel, p.target = m.channel, m.target
                    if not command or p.c == command or p.d == command then out[#out + 1] = p end
                end
            end
        end
        return out
    end
    -- A packet arriving from a guildmate, encoded as the addon itself encodes it.
    local serial = 0
    function steps.receive(sender, packet, channel)
        local E = G.C_EncodingUtil
        local data = type(packet) == "string" and packet
            or E.EncodeBase64(E.CompressString(E.SerializeCBOR(packet)))
        serial = serial + 1
        local n = math.ceil(#data / 230)
        for i = 1, n do
            sim.fireEvent("CHAT_MSG_ADDON", "FGH1", ("1~%d~%d~%d~%s"):format(9000 + serial, i, n,
                data:sub((i - 1) * 230 + 1, i * 230)), channel or "GUILD", sender, "")
        end
    end
    -- A saved record signed by its author.
    function steps.record(author, domain, key, value, command)
        value.by, value.rev = author, value.rev or G.GetServerTime() * 1000 + serial
        steps.receive(author, { c = command or "SYNC_DATA", d = domain, k = key, v = value })
    end
    function steps.lockdown(on)
        world.locked = on
        sim.fireEvent("ADDON_RESTRICTION_STATE_CHANGED")
    end
    function steps.formRaid(names, leader)
        world.raid, world.leader = names, leader ~= false
        sim.fireEvent("GROUP_ROSTER_UPDATE")
    end
    function steps.guildChanged() sim.fireEvent("PLAYER_GUILD_UPDATE", "player") sim.fireEvent("GUILD_ROSTER_UPDATE") end
    -- The Guild Master promotes or demotes a member (rank from 0); also mine.
    function steps.setRank(name, rank)
        local m = member(name)
        m.rank, m.rankName = rank, world.ranks[rank + 1]
        sim.fireEvent("GUILD_ROSTER_UPDATE")
    end
    -- The addon's private table, to look up names and state; actions go through clicks.
    function steps.addon() return require("addons").byName["raidmanagerforever"].private end
    -- Opens the window in English, whatever the language was.
    function steps.openAddon(section)
        steps.wait(1)
        -- The first-time guide would cover the window; fl27-guide walks through it itself.
        if G.RaidManagerForeverDB then G.RaidManagerForeverDB.guideSeen = true end
        if not (G.RaidManagerForeverWindow and G.RaidManagerForeverWindow:IsShown()) then steps.slash("/rmf") end
        steps.wait(1)
        if steps.addon().language ~= "en" then
            steps.click("Налаштування")
            steps.wait(.5)
            steps.click("English")
            steps.wait(.5)
        end
        if section then steps.nav(section) end
    end
    -- A click on the left menu, by the caption the player sees.
    function steps.nav(caption)
        local win, found = G.RaidManagerForeverWindow, nil
        local function look(frame)
            for _, child in ipairs({ frame:GetChildren() }) do
                if child:IsVisible() then
                    if child:GetObjectType() == "Button" and child:GetLeft() < win:GetLeft() + 60 then
                        for _, r in ipairs({ child:GetRegions() }) do
                            if r:GetObjectType() == "FontString" and r:GetText() == caption then found = child end
                        end
                    end
                    look(child)
                end
            end
        end
        look(win)
        steps.expect(found ~= nil, "no menu entry " .. caption)
        if found then steps.click(found) steps.wait(.6) end
    end
    -- Types into the nth visible edit box (top to bottom, left to right) of the topmost dialog or page.
    function steps.fill(n, text, frame)
        local boxes = {}
        local function look(f)
            for _, child in ipairs({ f:GetChildren() }) do
                if child:IsVisible() then
                    if child:GetObjectType() == "EditBox" then boxes[#boxes + 1] = child end
                    look(child)
                end
            end
        end
        look(frame or steps.addon().hub.dialog.frame)
        table.sort(boxes, function(a, b)
            if math.abs(a:GetTop() - b:GetTop()) > 4 then return a:GetTop() > b:GetTop() end
            return a:GetLeft() < b:GetLeft()
        end)
        local box = boxes[n]
        steps.expect(box ~= nil, "no edit box " .. n)
        if not box then return end
        steps.click(box)
        box:SetText(text)
        local typed = box:GetScript("OnTextChanged")
        if typed then typed(box, true) end
        steps.wait(.2)
    end
    function steps.noErrors()
        local log = G.RaidManagerForeverDB and G.RaidManagerForeverDB.errorLog or {}
        steps.expect(#log == 0, "the addon's error log is not empty: " .. tostring(log[1] and log[1].message))
    end
end)
