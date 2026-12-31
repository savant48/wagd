local addon,F=...
-- Debug log: what happened and why nothing happened. Loads right after ErrorLog.lua and needs no
-- other module, so F.log and F.logNet are there for every file. Kept in RaidManagerForeverLog, a
-- per-character file of its own: never synced, never sent to chat.
-- F.log("CODE",what,who,...): short plain values only. No chat text, whispers or notes.
local D={}
F.DebugLog=D

-- Two rings, so that chatty sync never pushes out loot and trades.
local SIZE={main=4000,net=2000}
local REPORT,JOIN,FIELD=1500,50,160
local store={v=1,main={at=0},net={at=0}}
local on=true
local buf={}
local base
local latest=0

-- The server clock is in whole seconds. The game clock fills in tenths: the base rises to
-- the moment the second changes, so two players' logs line up.
local function stamp()
    local uptime=GetTime()
    local offset=GetServerTime()-uptime
    if not base or offset>base and offset<=base+1 or offset>base+1.5 or offset<base-1.5 then base=offset end
    local at=math.floor((base+uptime)*10)
    -- A small correction of the clock never puts a later line before an earlier one.
    if at<latest and latest-at<600 then at=latest end
    latest=at
    return at
end

local function clean(v)
    if issecretvalue and issecretvalue(v) then return "<secret>" end
    if v==nil then return "-" end
    if type(v)~="string" then return tostring(v) end
    if #v>FIELD then
        local n=FIELD
        while n>0 and v:byte(n+1)>=128 and v:byte(n+1)<192 do n=n-1 end
        v=v:sub(1,n)
    end
    if v:find("[|%z\1-\31]") then v=v:gsub("[|%z\1-\31]","/") end
    return v
end

local function line(code,...)
    local n=select("#",...)
    while n>0 and select(n,...)==nil do n=n-1 end
    -- A simulated raid is marked: it never happened.
    buf[1],buf[2]=stamp(),F.preview and code.."*" or code
    for i=1,n do buf[i+2]=clean((select(i,...))) end
    return table.concat(buf,"|",1,n+2)
end
local function append(name,text)
    local r=store[name]
    r.at=r.at%SIZE[name]+1
    r[r.at]=text
    return r.at
end
local function log(...) append("main",line(...)) end

-- Repeats of one exchange within five seconds share a line: "x42 9600B".
local open,opened={},0
local function net(code,what,who,bytes,...)
    local key=table.concat({code,tostring(what),tostring(who)},"|")
    for i=1,select("#",...) do key=key.."|"..tostring((select(i,...))) end
    local r,e,t=store.net,open[key],GetTime()
    if e and t-e.t<JOIN/10 and r[e.slot]==e.text then
        e.n,e.bytes=e.n+1,e.bytes+(bytes or 0)
        e.text=e.head.."|x"..e.n.."|"..e.bytes.."B"
        r[e.slot]=e.text
        return
    end
    if opened>=200 then open,opened={},0 end
    if not open[key] then opened=opened+1 end
    local head=line(code,what,who,...)
    e={t=t,n=1,bytes=bytes or 0,head=head,text=bytes and head.."|"..bytes.."B" or head}
    e.slot=append("net",e.text)
    open[key]=e
end

local function off() end
-- What another player or a broken state puts into a line must never break the caller.
local function safe(fn) return function(...) if not pcall(fn,...) then return end end end
local safeLog,safeNet=safe(log),safe(net)
local function switch()
    F.log,F.logNet=on and safeLog or off,on and safeNet or off
end
switch()

-- Data ------------------------------------------------------------------------
-- Oldest first: a full ring starts right after its last written line.
local function ordered(r)
    local list,n={},#r
    if n==0 then return list end
    local from=r.at<n and r.at or 0
    for i=1,n do list[i]=r[(from+i-1)%n+1] end
    return list
end
function D.attach()
    local saved=RaidManagerForeverLog
    if saved==store then return end
    if type(saved)~="table" then saved={} end
    local early=store
    local fresh={v=1}
    for name,size in pairs(SIZE) do
        local lines={}
        local old=type(saved[name])=="table" and saved[name] or {}
        old.at=type(old.at)=="number" and old.at or #old
        for _,text in ipairs(ordered(old)) do if type(text)=="string" then lines[#lines+1]=text end end
        for _,text in ipairs(ordered(early[name])) do lines[#lines+1]=text end
        local r,skip={},math.max(0,#lines-size)
        for i=skip+1,#lines do r[#r+1]=lines[i] end
        r.at=#r
        fresh[name]=r
    end
    store,RaidManagerForeverLog,open,opened=fresh,fresh,{},0
    on=not (RaidManagerForeverDB and RaidManagerForeverDB.debugLog==false)
    switch()
end
function D.enabled() return on end
function D.setEnabled(value)
    if on==value then return end
    if not value then F.log("LOG","off") end
    on=value and true or false
    -- Only "off" is saved: a missing value means on.
    if on then RaidManagerForeverDB.debugLog=nil else RaidManagerForeverDB.debugLog=false end
    switch()
    if on then F.log("LOG","on") end
end
function D.clear()
    for name in pairs(SIZE) do
        local r=store[name]
        for i=#r,1,-1 do r[i]=nil end
        r.at=0
    end
    open,opened={},0
end
function D.count() return #store.main+#store.net end
-- ago: seconds since the moment the player means, when the words came later.
function D.mark(text,ago)
    if not on then return false end
    ago=math.floor(ago or 0)
    F.log("MARK",text and text~="" and text or "here",ago>0 and "noticed "..ago.."s before this line" or nil)
    return true
end

local function metadata()
    local get=C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    return get and get(addon,"Version") or "?"
end
function D.version() return metadata() end
local function client()
    if not GetBuildInfo then return "?" end
    local release,build=GetBuildInfo()
    return tostring(release).."."..tostring(build)
end
local function timeOf(text) return tonumber(text:match("^(%d+)|")) or 0 end
-- "12-30 18:41:42.0  TRADE  open  Anna Reed". UTC, so that logs of two players can be merged.
local function readable(text)
    local at,rest=text:match("^(%d+)|(.*)$")
    if not at then return text end
    at=tonumber(at)
    return date("!%m-%d %H:%M:%S",math.floor(at/10)).."."..(at%10).."  "..rest:gsub("|","  ")
end
-- The last minutes as text, and how many lines it has. The newest lines win over the limit.
function D.report(minutes,limit)
    local cutoff=minutes and stamp()-minutes*600 or 0
    local a,b,all=ordered(store.main),ordered(store.net),{}
    local i,j=1,1
    while a[i] or b[j] do
        local first=not b[j] or a[i] and timeOf(a[i])<=timeOf(b[j])
        local text=first and a[i] or b[j]
        if first then i=i+1 else j=j+1 end
        if timeOf(text)>=cutoff then all[#all+1]=text end
    end
    limit=limit or REPORT
    local skip=math.max(0,#all-limit)
    local t=GetServerTime()
    local out={"=== RaidManagerForever Debug Log ===",
        "Player: "..tostring(F.name or "?").."  Addon: "..metadata().."  Client: "..client().."  Language: "..tostring(F.language or "?"),
        "Times are UTC: "..date("!%m-%d %H:%M",t).." is "..date("%m-%d %H:%M",t).." for this player",
        "Lines: "..(#all-skip)..(skip>0 and "  Older lines left out: "..skip or ""),""}
    for k=skip+1,#all do out[#out+1]=readable(all[k]) end
    return table.concat(out,"\n"),#all-skip
end

-- The surroundings: zone, group, combat, chat ------------------------------------
local function plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local members,grouping={},false
local function listed(names)
    table.sort(names)
    local text=table.concat(names,", ",1,math.min(#names,6))
    return #names>6 and text..", +"..(#names-6) or text
end
local function group()
    grouping=false
    local now,came,gone={}, {}, {}
    for name in pairs(F.roster or {}) do
        if name~=F.name then
            now[name]=true
            if not members[name] then came[#came+1]=name end
        end
    end
    for name in pairs(members) do if not now[name] then gone[#gone+1]=name end end
    members=now
    if came[1] or gone[1] then
        F.log("GROUP",IsInRaid() and "raid" or IsInGroup() and "party" or "alone",GetNumGroupMembers and GetNumGroupMembers() or "-",
            (came[1] and "+"..listed(came).." " or "")..(gone[1] and "-"..listed(gone) or ""))
    end
end
local zone
local function place()
    local _,kind=IsInInstance()
    local name,inside=plain(GetRealZoneText and GetRealZoneText()) or "?",plain(kind) or "none"
    if zone==name..inside then return end
    zone=name..inside
    F.log("ZONE",name,inside)
end
local shut
local function chat()
    local locked=F.locked and F.locked() and true or false
    if shut==nil and not locked then shut=false end
    if locked~=shut then
        shut=locked
        F.log("CHAT",locked and "locked: addon messages wait" or "open")
    end
end

local events={
    PLAYER_ENTERING_WORLD=function(login,reload)
        if login or reload or not D.started then
            D.started,zone=true,nil
            F.log("START",reload and "reload" or "login",F.name,"v"..metadata(),client(),F.language)
        end
        place()
    end,
    ZONE_CHANGED_NEW_AREA=place,
    GROUP_ROSTER_UPDATE=function()
        if grouping then return end
        grouping=true
        C_Timer.After(1,group)
    end,
    PARTY_LEADER_CHANGED=function()
        for name,m in pairs(F.roster or {}) do
            if m.unit and UnitIsGroupLeader and plain(UnitIsGroupLeader(m.unit)) then F.log("GROUP","leader",name) return end
        end
    end,
    PLAYER_REGEN_DISABLED=function() F.log("FIGHT","start") chat() end,
    PLAYER_REGEN_ENABLED=function() F.log("FIGHT","end") chat() end,
    ENCOUNTER_START=function(id,name) F.log("BOSS","pull",id,name) end,
    ENCOUNTER_END=function(id,name,_,_,success) F.log("BOSS","end",id,name,plain(success)==1 and "killed" or "wipe") end,
    TRADE_SHOW=function() F.log("TRADE","open",F.unitName and F.unitName("NPC") or "no name") end,
    TRADE_CLOSED=function() F.log("TRADE","closed") end,
    UI_INFO_MESSAGE=function(_,message)
        if type(plain(message))=="string" and message==ERR_TRADE_COMPLETE then F.log("TRADE","complete") end
    end,
    PLAYER_LOGOUT=function() F.log("END","logout or reload") end,
}
local frame=CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
for event in pairs(events) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,...)
    if event=="ADDON_LOADED" then
        if ...==addon then
            D.attach()
            C_Timer.NewTicker(1,function() if on then pcall(chat) end end)
        end
    elseif on then pcall(events[event],...) end
end)
