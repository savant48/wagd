-- FL-62: a raider answers in combat. Cards open by themselves; an answer leaves at once, or by
-- itself when the game opens chat. The leader sees who is silent because of a fight.
openAddon()
local F, me = addon(), rmfWorld.me
local L = F.Loot
local raid = raidOf(10, { leader = "Garr Stoneward" })
local rl = raid[2]
rmfWorld.master = rl
local function card(n) return G["RaidManagerForeverLootVote" .. (n == 1 and "" or n)] end
local function shown(n) local f = card(n) return f and f:IsShown() or false end
local function fight(on) G.InCombatLockdown = function() return on end fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end
-- 1. The raid's cards are built ahead, but not in a fight.
fight(true)
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
wait(3)
expect(not card(1), "nothing is built ahead in a fight")
-- 2. The vote starts in that same fight: unbuilt cards come a piece a frame.
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
startFrom(rl, b.at, { 278615, 278664 }, 1)
wait(1)
expect(shown(1) and shown(2) and not shown(3), "both cards open by themselves in combat")
expect(not F.mainVisible(), "and nothing else covers the fight")
saveScene("01-cards-in-combat")
click(card(1).actions[4]) wait(.5)
expect(not shown(1) and shown(2), "an answered card goes")
expect(#sentRaid("V") == 1, "chat is open: the answer leaves in combat")
-- 3. The game shuts chat: the answer is kept.
lockdown(true)
L.prompt(b, b.drops[2]) wait(.3)
expectText("Saved answers go to the raid leader when the fight ends.")
saveScene("02-chat-shut")
click(card(2).actions[4]) wait(.5)
expect(b.drops[2].rows[me].answer == 4 and #sentRaid("V") == 1, "kept, not sent")
lockdown(false) wait(10)
expect(#sentRaid("V") == 2, "it leaves by itself while the fight goes on: " .. #sentRaid("V"))
fight(false) wait(2)
expect(not shown(1) and not shown(2), "answered cards do not come back after the fight")
-- 4. After the fight the rest is built ahead; the next vote opens four cards at once.
expect(card(4) ~= nil, "four cards are ready")
bossDies(3002, "Khalith the Dreadspinner")
fight(true)
local first = b.wire
b = L.run.bosses[2]
-- The scenario may kill both within one second of the clock; the stamp of a vote must differ.
startFrom(rl, math.max(b.at, first + 1), { 278659, 278664, 278615, 278934 }, 3)
expect(shown(1) and shown(4), "ready cards open at once")
saveScene("03-four-in-combat")
click(card(2).close) wait(.2)
fight(false) wait(2)
expect(not shown(2) and shown(1), "a card closed with X stays closed")
-- 5. The leader's side.
rmfWorld.master = me
setLeader(me)
local affecting = G.UnitAffectingCombat
G.UnitAffectingCombat = function(u) return u ~= "player" end
F.guild.usesAddon = function() return true end
slash("/rmf loot") wait(.5)
click("Roll") wait(.3)
local n, busy = L.unanswered(L.drop)
expect(n > 1 and busy > 0, "silent players in combat are counted: " .. n .. " " .. busy)
expectText(("No answer yet: %d, in combat: %d. Click again to roll."):format(n, busy))
saveScene("04-leader")
G.UnitAffectingCombat = affecting
noErrors()
