-- The quick panel. Runs after the smoke.lua stubs.
local raid,lead,fight=false,false,false
function IsInRaid() return raid end
local party=false
function IsInGroup(category) return category==nil and (raid or party) end
function UnitIsGroupLeader() return lead end
function UnitIsGroupAssistant() return false end
function InCombatLockdown() return fight end
function GetNumSubgroupMembers() return 0 end
function GetNumGroupMembers() return 1 end
local ready,pulled=0,nil
C_PartyInfo=C_PartyInfo or {}
C_PartyInfo.DoReadyCheck=function() ready=ready+1 end
C_PartyInfo.DoCountdown=function(seconds) pulled=seconds end

event("PLAYER_LOGIN")
advance(2)
local Q=F.quick
local function panel() return RaidManagerForeverQuickPanel end
local function shown() return panel()~=nil and panel():IsShown() end
local function tile(key) return panel().buttons[key] end
local function press(b) b.scripts.OnClick(b,"LeftButton") end
assert(not shown(),"closed by default outside a raid")

-- By hand, outside a raid.
SlashCmdList.RAIDMANAGERFOREVER("bar")
assert(shown() and Q.size()=="grid")
for _,key in ipairs({"window","settings"}) do assert(tile(key):IsShown(),key) end
for _,key in ipairs({"loot","bonus","summon","water"}) do assert(not tile(key):IsShown(),key.." needs a group") end
assert(not tile("ready"):IsShown() and not tile("pull"):IsShown() and not tile("invites"):IsShown())
-- In a party: all but Summon, which is a raid's; what would do nothing stays greyed out.
local function off(key) return tile(key).enabled==false and tile(key).reason end
assert(not off("window") and not off("settings"))
party=true Q.update()
for _,key in ipairs({"loot","bonus","water"}) do assert(tile(key):IsShown(),key) end
assert(not tile("summon"):IsShown(),"no summons in a party")
assert(not off("loot"))
assert((off("bonus") or nil)==(not F.bonus.available() and "Roll bonuses need a guild." or nil))
-- A repaint never hides a button that stays: the game would drop the click on it.
local hidden=0
for _,b in ipairs({panel().close,panel().shrink,tile("window"),tile("loot")}) do
    local hide=b.Hide
    b.Hide=function(...) hidden=hidden+1 return hide(...) end
end
Q.update() Q.update()
assert(hidden==0,"a repaint hid a button")
party=false Q.update()
assert(not tile("loot"):IsShown())
SlashCmdList.RAIDMANAGERFOREVER("bar")
assert(not shown())

-- Entering a raid shows it; closing keeps it away until the next raid.
raid=true event("GROUP_ROSTER_UPDATE") advance(1)
assert(shown(),"auto in raid")
assert(tile("water"):IsShown())
assert(not Q.raised(),"on its own it stays under the windows")
F.toggle(true)
press(F.hub.quickButton)
assert(shown() and Q.raised(),"the header button brings it up, not closes it unseen")
F.toggle(true)
assert(not tile("ready"):IsShown(),"a raider has no ready check")
press(panel().close)
assert(not shown())
event("GROUP_ROSTER_UPDATE") advance(1)
assert(not shown(),"stays closed in this raid")
raid=false event("GROUP_LEFT") advance(1)
assert(not shown())
raid=true event("GROUP_ROSTER_UPDATE") advance(1)
assert(shown(),"back in the next raid")
raid=false event("GROUP_LEFT") advance(1)
assert(not shown(),"an automatic panel leaves with the raid")

-- The setting turns the automatic one off.
Q.setAuto(false)
raid=true event("GROUP_ROSTER_UPDATE") advance(1)
assert(not shown())
Q.setAuto(true)
assert(shown())

-- The leader's actions.
lead=true event("PARTY_LEADER_CHANGED")
assert(tile("ready"):IsShown() and tile("pull"):IsShown())
press(tile("ready"))
press(tile("pull"))
assert(ready==1 and pulled==10)

-- Three sizes, remembered.
local wide=panel().width
press(panel().shrink)
assert(Q.size()=="strip" and panel().width>wide and RaidManagerForeverDB.quick.view=="strip")
press(panel().tiny)
assert(Q.size()=="mini" and panel().icon:IsShown() and not tile("window"):IsShown())
press(panel().widen)
assert(Q.size()=="strip" and tile("window"):IsShown())
press(panel().grow)
assert(Q.size()=="grid")

-- A fight hides it whole, whatever the size, and gives it back.
fight=true event("PLAYER_REGEN_DISABLED")
assert(not shown())
Q.update() event("GROUP_ROSTER_UPDATE") advance(1)
assert(not shown())
fight=false event("PLAYER_REGEN_ENABLED")
assert(shown() and Q.size()=="grid")

-- Drops waiting to be handed out are counted on Loot and on the small button.
local L=F.Loot
local run,leader=L.run,L.leader
L.run={bosses={{drops={{},{},{winner="Somebody"}}}}}
L.leader=function() return true end
Q.update()
assert(tile("loot").badge:IsShown() and tile("loot").badge.text.value=="2")
Q.view("mini")
assert(panel().icon.badge.text.value=="2")
L.run,L.leader=run,leader
Q.view("grid")
assert(not tile("loot").badge:IsShown())

-- Both languages draw it; the minimap button and the header open and close it.
F.language="uk" Q.update()
assert(tile("window").label.value==F.T("Window") and tile("ready").label.value=="Готові?")
F.language="en" Q.update()
local map=RaidManagerForeverMinimapButton
map.scripts.OnClick(map,"RightButton")
assert(not shown())
map.scripts.OnClick(map,"RightButton")
assert(shown())
F.toggle(true)
press(F.hub.quickButton)
assert(not shown())
press(F.hub.quickButton)
assert(shown())
print("quick panel: raid auto show, close until next raid, combat, three sizes, leader actions, badges and entry points OK")
