-- Runs after the smoke.lua stubs.
event("PLAYER_LOGIN")
assert(SLASH_RAIDMANAGERFOREVER1=="/rmf" and F.slash=="/rmf")
assert(not SlashCmdList.FOREVERGUILDHUB and not SLASH_FOREVERGUILDHUB1)
local called
F.Loot.open=function() called="loot" end
F.openSettings=function() called="settings" end
F.showErrors=function() called="errors" end
F.toggleDeveloper=function() called="dev" end
F.Loot.openBonus=function() called="roll" end
F.toggle=function() called="window" end
F.summon.toggle=function() called="summon" end
F.food.toggle=function() called="water" end
F.guide.open=function() called="guide" end
F.quick.toggle=function() called="bar" end
local expected={[""]="window",loot="loot",settings="settings",lootsettings="settings",errors="errors",dev="dev",roll="roll",summon="summon",water="water",guide="guide",bar="bar"}
assert(#F.commands==11)
for _,c in ipairs(F.commands) do
    for _,msg in ipairs({c[1],"  "..c[1]:upper().."  "}) do
        called=nil
        SlashCmdList.RAIDMANAGERFOREVER(msg)
        assert(called==expected[c[1]],c[1])
    end
end
print("/rmf: every listed command reaches its action OK")
