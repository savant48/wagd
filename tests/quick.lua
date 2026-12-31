-- The quick panel. Runs after the smoke.lua stubs.
local raid,lead,fight=false,false,false
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
function IsInRaid() return raid end
local party=false
function IsInGroup(category) return category~=2 and (raid or party) end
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
for _,key in ipairs({"window","settings","loot","bonus","summon","water"}) do assert(tile(key):IsShown(),key) end
assert(not tile("ready"):IsShown() and not tile("pull"):IsShown() and not tile("invites"):IsShown())
-- Alone, what needs a group is greyed out and says why; the rest stays.
local function off(key) return tile(key).enabled==false and tile(key).reason end
local noLoot="The loot table works only in a raid. Past raids are in the calendar."
local noGuild=not F.bonus.available() and "Roll bonuses need a guild." or nil
assert(off("loot")==noLoot and (off("bonus") or nil)==noGuild and off("summon") and off("water"))
assert(not off("window") and not off("settings"))
party=true Q.update()
assert(off("loot")==noLoot,"a party has no loot table")
assert(off("summon")=="Summons work in a raid group, outside instances.","a party has no summons")
assert((off("bonus") or nil)==noGuild)
-- A repaint never hides a button that stays: the game would drop the click on it.
local hidden=0
for _,b in ipairs({panel().close,panel().shrink,tile("window"),tile("settings")}) do
    local hide=b.Hide
    b.Hide=function(...) hidden=hidden+1 return hide(...) end
end
Q.update() Q.update()
assert(hidden==0,"a repaint hid a button")
-- A drag that starts on a button leaves no press lit; a greyed out button shows none at all.
local window=tile("window")
window.scripts.OnMouseDown(window,"LeftButton")
assert(window.press:IsShown())
panel().StartMoving,panel().StopMovingOrSizing=function() end,function() end
window.scripts.OnDragStart(window)
assert(not window.press:IsShown(),"the press stays lit after a drag")
window.scripts.OnDragStop(window)
local dead=tile("summon")
dead.scripts.OnMouseDown(dead,"LeftButton")
assert(not dead.press:IsShown(),"a greyed out button shows a press")
party=false Q.update()
assert(off("loot"))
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

-- Closed in a raid that ended while I was offline: the next raid shows it.
raid=true event("GROUP_ROSTER_UPDATE") advance(1)
press(panel().close)
raid=false event("PLAYER_ENTERING_WORLD") advance(6)
raid=true event("GROUP_ROSTER_UPDATE") advance(1)
assert(shown(),"a login outside the raid ends the closing")
-- Still in the raid after /reload: it stays closed. Another character is not concerned.
press(panel().close)
event("PLAYER_ENTERING_WORLD") advance(6)
assert(not shown(),"/reload in the same raid keeps it closed")
RaidManagerForeverDB.quick.dismissed="Another Character" Q.update()
assert(shown(),"closed by another character")
-- A battleground is not a raid: nothing appears, and leaving it does not end the closing.
press(panel().close)
local inside=IsInInstance
IsInInstance=function() return true,"pvp" end
RaidManagerForeverDB.quick.dismissed=false Q.update()
assert(not shown(),"no panel by itself on a battleground")
Q.open() assert(shown() and off("loot")==noLoot) Q.close()
IsInInstance=inside Q.update()
assert(shown()) press(panel().close)
event("GROUP_LEFT",LE_PARTY_CATEGORY_INSTANCE or 2) advance(1)
assert(not shown(),"leaving a battleground group brought it back")
raid=false event("GROUP_LEFT") advance(1)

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

-- The bug: a few words into the debug log, without the main window. Not on the smallest size.
local D=F.DebugLog
local function last() local text=D.report(15) return text end
local function ask() return RaidManagerForeverMarkPopup end
assert(panel().bug:IsShown())
press(panel().bug)
assert(ask():IsShown() and not F.mainVisible(),"a window of its own")
ask().field:SetText("  Water was given  ")
advance(12)
fight=true event("PLAYER_REGEN_DISABLED")
assert(ask():IsShown() and ask().field:GetText()~="","a fight keeps the words")
fight=false event("PLAYER_REGEN_ENABLED")
ask().field.scripts.OnEnterPressed(ask().field)
assert(not ask():IsShown() and last():find("MARK  Water was given  noticed 12s before this line",1,true),last())
press(panel().bug)
assert(ask().field:GetText()=="","the old words are gone")
ask().field:SetText("Not to be saved")
ask().field.scripts.OnEscapePressed(ask().field)
assert(not ask():IsShown() and not last():find("Not to be saved",1,true))
press(panel().bug) press(panel().bug)
assert(not ask():IsShown(),"the second click closes it")
D.setEnabled(false) Q.update()
assert(panel().bug.enabled==false and panel().bug.reason=="The debug log is off in Settings")
D.setEnabled(true) Q.update()
assert(panel().bug.enabled~=false)
press(panel().shrink) assert(panel().bug:IsShown())
press(panel().tiny) assert(not panel().bug:IsShown())
press(panel().widen) press(panel().grow)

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
