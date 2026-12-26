-- RL-45: a vote missed under a chat lockdown or on a loading screen comes by itself.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(10, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
enterRaid("The Barrow Deeps", 3052)
lockout("The Barrow Deeps", 3052, 4711)
wait(8)
bossDies(3491, "Chillhowl")
-- 1. I am the raider: the start and the rolls passed while my chat was shut.
lockdown(true) wait(1)
local asked = #sentRaid("Q")
lockdown(false) wait(8)
expect(#sentRaid("Q") == asked + 1, "chat opens again: one question to the raid")
local b = L.run.bosses[1]
startFrom(rl, b.at, { 278659, 278664 }) wait(4)
expect(G.RaidManagerForeverLootVote and G.RaidManagerForeverLootVote:IsVisible(), "the answer brings the cards")
saveScene("01-cards-after-lockdown")
-- An answer clicked under a lockdown needs no Send button.
lockdown(true) wait(.5)
L.vote(b, b.drops[1], 2) wait(1)
local votes = #sentRaid("V")
lockdown(false) wait(8)
expect(#sentRaid("V") > votes, "the answer leaves by itself")
-- 2. I run the vote and somebody comes back from a loading screen.
W.master = me setLeader(me)
openLoot({ 278659, 278664 }) wait(.5)
click("Loot Table") L.select(L.run, b, b.drops[1]) wait(.3) click("Roll") wait(20)
local p, r = #sentRaid("P"), #sentRaid("R")
raidPacket(raid[4], "Q:" .. GetServerTime() .. ":1") raidPacket(raid[5], "Q:" .. GetServerTime() .. ":1") wait(3)
expect(#sentRaid("P") == p + 1 and #sentRaid("R") == r + 1, "two questions, one answer: the vote and its rolls")
noErrors()
