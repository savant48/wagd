-- Release install: RaidManagerForever_Dev is absent. Runs after the smoke.lua stubs.
C_AddOns={
    DoesAddOnExist=function() return false end,
    LoadAddOn=function() return false,"MISSING" end,
}
event("PLAYER_LOGIN")
assert(not F.dev and not F.hasDevModule())
for _,cmd in ipairs({"","loot","loot"}) do SlashCmdList.RAIDMANAGERFOREVER(cmd) end
if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
advance(1)
assert(RaidManagerForeverWindow and not RaidManagerForeverWindow.devButton)
assert(F.assign(279493,F.slot(279493),2))
advance(1)
assert(F.me.wishlist[279493].p==2)
for section=1,8 do F.hub.go(section) advance(1) end
local said
F.say=function(msg) said=msg end
SlashCmdList.RAIDMANAGERFOREVER("dev")
advance(1)
assert(said=="Dev module is not installed." and not F.preview and not RaidManagerForeverDeveloper)
assert(F.developerWidth()==0)
F.refreshDeveloper()
F.exitPreview()
-- A matchmade raid group keeps the loot session alive without a home raid.
IsInRaid=function() return false end
IsInGroup=function() return true end
assert(F.raiding() and F.instanceGroup())
print("release without Dev module: windows, wishlist, tabs and /rmf dev notice OK")
