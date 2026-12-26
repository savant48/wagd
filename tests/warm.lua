-- The window built ahead after login. Runs after the smoke.lua stubs, once per MODE.
event("PLAYER_LOGIN")
local H=F.hub
local fighting=true
InCombatLockdown=function() return fighting end
local clock=0
debugprofilestop=function() clock=clock+1 return clock end

local function inRaids(w)
    local up=w.parent
    while up and up~=H.raids do up=up.parent end
    return up~=nil
end
local written=0
local function watch()
    for _,w in ipairs(frames) do
        if inRaids(w) then w.SetText=function(self,t) written=written+1 self.value=t end end
    end
end

advance(10)
assert(not RaidManagerForeverWindow,"built in a fight")
fighting=false
advance(2.25)
local win=assert(RaidManagerForeverWindow,"never built")
assert(not win.shown and not F.mainVisible())

if MODE=="open early" then
    -- Opening before it is ready finishes the window at once.
    assert(not (H.shell.used.button),"ready too soon")
    F.toggle()
    assert(F.mainVisible() and H.shell.used.button>5 and H.section==9)
else
    fighting=true
    local made=#frames
    advance(3)
    assert(#frames==made,"went on building in a fight")
    fighting=false
    advance(10)
    assert(#frames>made and H.shell.used.button>5,"shell not drawn ahead")
    assert(not win.shown and not (H.body.used.box and H.body.used.box>0))
    watch()
    made=#frames
    F.toggle()
    assert(F.mainVisible())
    assert(written==0,"the covered raid pages were drawn: "..written)
end
-- The first frame is the shell alone, the page follows.
assert(H.drawn==nil and (H.body.used.box or 0)==0 and (H.body.used.label or 0)==0)
advance(5)
assert(H.drawn==9 and (H.body.used.box or 0)>0)
-- The raid pages catch up when they come into view.
if MODE~="open early" then
    H.go(1)
    assert(written>0,"raid pages stayed empty")
    H.go(9) advance(5)
end
-- Closed and opened again: the same, and nothing of the last page stays in view.
F.toggle()
assert(not F.mainVisible())
F.toggle()
assert(H.drawn==nil and (H.body.used.box or 0)==0)
advance(5)
assert(H.drawn==9)
F.prewarm()
advance(10)
assert(F.mainVisible())
print("window built ahead ("..MODE.."): waits out a fight, shell first, no hidden raid pages OK")
