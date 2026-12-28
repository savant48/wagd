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

-- Clicked in a fight before the window exists (reload or reconnect mid-battleground):
-- the game cuts a long script short, so no click and no frame builds more than a part.
if MODE=="clicked in a fight" or MODE=="broken part" then
    local said,failed={},{}
    local say=F.say
    F.say=function(text) said[#said+1]=text say(text) end
    geterrorhandler=function() return function(e) failed[#failed+1]=tostring(e) end end
    if MODE=="broken part" then F.gear.build=function() error("script ran too long") end end
    local total=#frames
    F.toggle()
    assert(#frames==total and not F.mainVisible(),"the click built the window")
    F.toggle()
    local largest,parts=0,0
    for _=1,40 do
        local before=#frames
        advance(.25)
        if #frames>before then parts,largest=parts+1,math.max(largest,#frames-before) end
    end
    if MODE=="broken part" then
        assert(#failed==1 and failed[1]:find("too long"),"the failure is logged once")
        assert(not F.mainVisible() and said[#said]=="The window could not be built. Type /reload.")
        local logged=#said
        F.toggle() F.openSettings() LFGOpened=nil F.lfg.open() advance(5)
        assert(#failed==1 and #said==logged+3 and not F.mainVisible(),"a half built window was used")
        print("window build cut short: one error, /reload asked, no half built window OK")
        return
    end
    assert(#failed==0,failed[1])
    assert(parts>=7 and largest<(#frames-total)/2,"not built in parts: "..parts.." "..largest)
    assert(F.mainVisible() and H.section==9,"the queued window did not open")
    advance(5)
    assert(H.drawn==9)
    print("window clicked in a fight: "..parts.." parts, then opens OK")
    return
end
-- The last thing asked for wins, and a click out of a fight does not wait.
if MODE=="asked in a fight" then
    F.toggle() F.openSettings()
    advance(10)
    assert(F.mainVisible() and H.section==7,"settings asked in a fight")
    print("window asked twice in a fight: the last request wins OK")
    return
end
if MODE=="fight ends" then
    F.toggle()
    advance(.5)
    assert(not F.mainVisible())
    fighting=false
    F.toggle()
    assert(F.mainVisible())
    advance(10)
    assert(F.mainVisible(),"the queued click closed the window again")
    print("window asked in a fight that ended: opens once OK")
    return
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
