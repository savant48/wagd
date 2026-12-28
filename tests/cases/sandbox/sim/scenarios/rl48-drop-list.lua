-- RL-48 (LOOT-95): a raider under Master Loot gets the drop list silently and reads all of it with /rmf loot.
openAddon()
rmfWorld.members[1].rank, rmfWorld.members[1].rankName = 3, "Raider"
local F = addon()
local L = F.Loot
local raid = raidOf(10, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
enterRaid("Onyxia's Lair", 249)
lockout("Onyxia's Lair", 249, 4711)
bossDies(1084, "Onyxia")
local parts = {}
for _, v in ipairs({ { 17966 }, { 18813 }, { 279033, 1 }, { 279033, 2 }, { 279033, 3 }, { 279033, 4 }, { 18423 } }) do
    parts[#parts + 1] = F.encode(v[1], 4) .. F.encode(v[2] or 1, 1)
end
local b = L.run.bosses[1]
raidPacket(rl, "D:" .. b.at .. ":" .. table.concat(parts))
wait(1)
expect(#b.drops == 7, "the whole list is on record: " .. #b.drops)
for _, name in ipairs({ "RaidManagerForeverLootVote", "RaidManagerForeverLootAlert", "RaidManagerForeverLootNotice", "RaidManagerForeverLootWindow" }) do
    expect(not (G[name] and G[name]:IsShown()), "nothing shows by itself: " .. name)
end
slash("/rmf loot")
wait(.5)
expectText("Live   /   Read only")
expectText("Onyxia")
expectNoText("Start all")
saveScene("01-raider-table")
receivesLoot(raid[3], 279033)
receivesLoot(raid[4], 279033)
expect(b.drops[3].winner == raid[3] and b.drops[4].winner == raid[4] and #b.drops == 7, "recipients land on their copies")
saveScene("02-two-given")
noErrors()
