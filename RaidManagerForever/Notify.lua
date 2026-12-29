local _,F=...
-- Every notification is a small icon left of the minimap: it is animated for five seconds, then
-- stays. Left click opens what it is about, right click takes it off the screen. One icon per
-- kind, in one row that can be dragged.
local T=F.T
local N={}
F.notify=N

local BLINK,SIZE,KEEP=5,44,60*86400
-- Left to right from the minimap outwards; the names are the frames' global names.
local order={"demo","invite","summon","queue","water","waterQueue","request","start","loot","reply","lfg","debt","team","sync"}
local names={demo="Demo",invite="Invite",summon="Summon",queue="Queue",water="Water",waterQueue="WaterQueue",request="Request",start="Start",loot="Loot",reply="Reply",lfg="LFG",debt="Debt",team="Team",sync="Sync"}
local states,anchor={},nil

local function settings() return F.guild.settings or {} end

-- Sound --------------------------------------------------------------------------------
-- The game plays a file at the volume it was made with, so every sound ships once per step.
N.sounds={
    {"marimba","Marimba"},{"harp","Harp"},{"lute","Lute"},{"horn","Watchman horn"},{"fanfare","Fanfare"},
    {"rune-gong","Rune gong"},{"sonar","Sonar"},{"coins","Coins"},{"bird","Little bird"},{"pipe","Pipe"},
    {"bubbles","Bubbles"},{"music-box","Music box"},{"cuckoo","Cuckoo"},
}
N.volumeStep,N.volumeMax=20,100
-- What rings: its default and which one wins when several arrive at once. Other icons are silent.
N.groups={
    {key="summon",name="Summon sound",sound="horn",rank=3},
    {key="invite",name="Raid assembly sound",sound="fanfare",rank=2},
    {key="lfg",name="Looking for Group sound",sound="sonar",rank=1},
    {key="water",name="Water sound",sound="bubbles",rank=1},
}
local groupOf={summon="summon",queue="summon",water="water",waterQueue="water",invite="invite",lfg="lfg",request="lfg",start="lfg",reply="lfg"}
local QUIET,GAP=10,3
local born,rung,rank=GetTime(),nil,0

local function group(key) for _,g in ipairs(N.groups) do if g.key==key then return g end end end
function N.soundOn() return settings().sound~=false end
function N.setSoundOn(on) settings().sound=on and true or false end
-- "" is silence; a name no longer shipped falls back to the default.
function N.pick(key)
    local chosen=(settings().soundPick or {})[key]
    if chosen=="" then return "" end
    for _,s in ipairs(N.sounds) do if s[1]==chosen then return chosen end end
    return group(key).sound
end
function N.setPick(key,id)
    settings().soundPick=settings().soundPick or {}
    settings().soundPick[key]=id
end
function N.volume()
    local v=tonumber(settings().soundVolume) or N.volumeMax
    v=math.floor(v/N.volumeStep+.5)*N.volumeStep
    return math.max(N.volumeStep,math.min(N.volumeMax,v))
end
function N.setVolume(v) settings().soundVolume=v end
-- Master: heard with sound effects switched off; the game's master volume still applies.
function N.play(id)
    if id=="" or not PlaySoundFile then return end
    PlaySoundFile("Interface\\AddOns\\RaidManagerForever\\Media\\Sounds\\"..id.."-"..N.volume()..".ogg","Master")
end
local function ring(kind)
    local key=groupOf[kind]
    if not key or not N.soundOn() then return end
    local now=GetTime()
    -- Icons that already waited at login stay silent.
    if now-born<QUIET then return end
    local g=group(key)
    if rung and now-rung<GAP and g.rank<=rank then return end
    local id=N.pick(key)
    if id=="" then return end
    rung,rank=now,g.rank
    N.play(id)
end
local function state(kind)
    local s=states[kind]
    if not s then
        s={keys={},known={},dismissed={},till=0}
        states[kind]=s
    end
    return s
end

-- Animation ----------------------------------------------------------------------------
-- What an icon does while it is news. Driven by hand: the game's animation groups cannot
-- move the parts of a button independently.
N.styles={{"rays","Rays and waves"},{"jump","Jump and flash"}}
function N.style() return settings().alertStyle=="jump" and "jump" or "rays" end
function N.setStyle(id) settings().alertStyle=id end

local MEDIA="Interface\\AddOns\\RaidManagerForever\\Media\\"
local function effect(owner,layer,file,size,r,g,b,level)
    local t=owner:CreateTexture(nil,layer,nil,level)
    t:SetTexture(MEDIA..file..".tga")
    t:SetSize(size,size)
    t:SetPoint("CENTER")
    t:SetVertexColor(r,g,b)
    t:SetBlendMode("ADD")
    t:Hide()
    return t
end
local function arc(t,from,to) return t>from and t<to and math.sin((t-from)/(to-from)*math.pi) or 0 end
-- The icon's own parts move with `face`; rays and rings lie behind it on the button.
local function animator(f,face)
    local a={}
    local burst=effect(f,"BACKGROUND","Burst",92,1,.82,.15,-2)
    local rings={}
    for i=1,3 do rings[i]=effect(f,"BACKGROUND","Wave",44,1,.85,.3,-1) end
    local flash=effect(face,"OVERLAY","Flash",60,1,1,1,7)
    local driver=CreateFrame("Frame",nil,f)
    a.driver=driver
    driver:Hide()
    local function rest()
        burst:Hide()
        flash:Hide()
        for _,ring in ipairs(rings) do ring:Hide() end
        face:ClearAllPoints()
        face:SetPoint("CENTER",f,"CENTER",0,0)
        f.icon:SetRotation(0)
    end
    local function rays(t)
        burst:SetRotation(t*1.4)
        burst:SetAlpha(.7+.3*math.sin(t*9))
        burst:Show()
        for i,ring in ipairs(rings) do
            local p=(t/1.2+(i-1)/3)%1
            local size=40+52*p
            ring:SetSize(size,size)
            ring:SetAlpha(1-p)
            ring:Show()
        end
    end
    -- Every 1.6 s: a jump, a flash on landing, a shake with a second flash.
    local function jump(t)
        local p=t%1.6
        local shake=p>.45 and p<1.05 and math.sin((p-.45)*40)*(1.05-p)/.6 or 0
        face:ClearAllPoints()
        face:SetPoint("CENTER",f,"CENTER",shake*5,arc(p,0,.35)*18)
        f.icon:SetRotation(shake*.45)
        local light=math.max(arc(p,.3,.55),arc(p,.7,.95))
        local size=48+34*light
        flash:SetSize(size,size)
        flash:SetAlpha(light)
        flash:Show()
    end
    driver:SetScript("OnUpdate",function(_,dt)
        a.t=a.t+dt
        if a.style=="jump" then jump(a.t) else rays(a.t) end
    end)
    function a:Play()
        rest()
        self.on,self.t,self.style=true,0,N.style()
        driver:Show()
    end
    function a:Stop()
        self.on=nil
        driver:Hide()
        rest()
    end
    function a:IsPlaying() return self.on==true end
    return a
end

local function place()
    anchor=CreateFrame("Frame",nil,UIParent)
    anchor:SetSize(SIZE,SIZE)
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    -- A position dragged for the earlier LFG icon is kept.
    local at=settings().notifyIcon or settings().lfgIcon
    if at then anchor:SetPoint(at.point,UIParent,at.relative,at.x,at.y)
    elseif Minimap then anchor:SetPoint("TOPRIGHT",Minimap,"TOPLEFT",-28,0)
    else anchor:SetPoint("TOP",UIParent,"TOP",220,-130) end
end
local function layout()
    local n=0
    for _,kind in ipairs(order) do
        local s=states[kind]
        if s and #s.keys>0 then
            s.button:ClearAllPoints()
            s.button:SetPoint("TOPRIGHT",anchor,"TOPRIGHT",-n*(SIZE+2),0)
            n=n+1
        end
    end
end

local function hide(s)
    s.keys,s.till={},0
    if s.button then
        s.button.pulse:Stop()
        s.button:Hide()
        layout()
    end
end
-- Read or dismissed: these keys never show again, a new one brings the icon back.
function N.mark(kind)
    local s=state(kind)
    local read
    if s.info and s.info.persist then
        read=settings().notifyRead or {}
        settings().notifyRead=read
        for key,at in pairs(read) do if GetServerTime()-at>KEEP then read[key]=nil end end
    end
    for _,key in ipairs(s.keys) do
        s.dismissed[key]=true
        if read then read[key]=GetServerTime() end
    end
    hide(s)
end

local function tooltip(self,s)
    GameTooltip:SetOwner(self,"ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText(T(s.info.title))
    for _,line in ipairs(s.info.lines and s.info.lines() or {}) do GameTooltip:AddLine(line,1,1,1) end
    GameTooltip:AddLine(T("Click to open. Right click to dismiss."),.6,.6,.6)
    GameTooltip:Show()
end

local function build(kind,s)
    if not anchor then place() end
    local f=CreateFrame("Button","RaidManagerForever"..names[kind].."Alert",UIParent)
    f:SetSize(SIZE,SIZE)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local face=CreateFrame("Frame",nil,f)
    face:SetSize(SIZE,SIZE)
    face:SetPoint("CENTER")
    f.back=face:CreateTexture(nil,"BACKGROUND")
    f.back:SetSize(36,36)
    f.back:SetPoint("CENTER")
    f.icon=face:CreateTexture(nil,"ARTWORK")
    f.icon:SetSize(28,28)
    f.icon:SetPoint("CENTER")
    if face.CreateMaskTexture and f.icon.AddMaskTexture then
        local mask=face:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(f.icon)
        f.icon:AddMaskTexture(mask)
    end
    local rim=face:CreateTexture(nil,"OVERLAY")
    rim:SetTexture(136430)
    rim:SetSize(73,73)
    rim:SetPoint("TOPLEFT")
    f.count=face:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f.count:SetPoint("BOTTOMRIGHT",-2,2)
    f.pulse=animator(f,face)
    f:SetScript("OnDragStart",function() GameTooltip:Hide() anchor:StartMoving() end)
    f:SetScript("OnDragStop",function()
        anchor:StopMovingOrSizing()
        local point,_,relative,x,y=anchor:GetPoint()
        settings().notifyIcon={point=point,relative=relative,x=x,y=y}
    end)
    f:SetScript("OnClick",function(_,key)
        GameTooltip:Hide()
        local info=s.info
        if key=="RightButton" then
            N.mark(kind)
            if info.dismiss then info.dismiss() end
        else
            -- `keep` marks what still waits for an answer after it was looked at.
            if not info.keep then N.mark(kind) end
            info.open()
        end
    end)
    f:SetScript("OnEnter",function(self) tooltip(self,s) end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f:Hide()
    s.button=f
    return f
end

local demos=0
-- An icon that shows the chosen animation and goes away by itself.
function N.demo()
    demos=demos+1
    local mine=demos
    N.set("demo",{"demo:"..mine},{title="Icon animation",icon="Interface\\Icons\\INV_Misc_Bell_01",open=function() end})
    N.button("demo").pulse:Play()
    C_Timer.After(BLINK,function() if mine==demos then N.mark("demo") end end)
end

function N.button(kind) return states[kind] and states[kind].button end

-- The whole state of one kind: `keys` name what waits now (empty hides the icon), so callers
-- may repeat it on every repaint. A key never seen before is animated.
-- info: title, lines(), icon or paint(button), open(), dismiss(), keep, persist.
function N.set(kind,keys,info)
    local s=state(kind)
    s.info=info or s.info
    local read=s.info and s.info.persist and settings().notifyRead
    local shown,fresh,loud={},false,false
    for _,key in ipairs(keys or {}) do
        if not s.dismissed[key] and not (read and read[key]) then
            shown[#shown+1]=key
            if not s.known[key] then
                s.known[key],fresh=true,true
                -- The player's own summon or water request, and a still empty queue, are silent.
                local text=tostring(key)
                if not (text:find("^mine:") or text:find("^on:")) then loud=true end
            end
        end
    end
    if #shown==0 then return hide(s) end
    local f=s.button or build(kind,s)
    s.keys=shown
    if not f:IsShown() then
        if s.info.paint then s.info.paint(f) else f.icon:SetTexture(s.info.icon) end
        f:Show()
    end
    -- The game's font, scaled by "Text size" only when it is not Normal.
    local factor=F.ui.textFactor()
    if factor~=(f.factor or 1) and f.count.GetFont then
        f.was=f.was or {f.count:GetFont()}
        local was=f.was
        f.count:SetFont(was[1],was[2]*factor,was[3] or "")
        f.factor=factor
    end
    f.count:SetText(#shown>1 and tostring(#shown) or "")
    if fresh then
        s.till=GetTime()+BLINK
        f.pulse:Play()
        if loud then ring(kind) end
        C_Timer.After(BLINK,function()
            if GetTime()<s.till then return end
            f.pulse:Stop()
            f:SetAlpha(1)
        end)
    elseif GetTime()>=s.till then
        f.pulse:Stop()
        f:SetAlpha(1)
    end
    layout()
end
