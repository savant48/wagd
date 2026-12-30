local addon, F = ...
-- Local error journal. Loads first, so it must not depend on any other module.
-- Records stay in RaidManagerForeverDB.errorLog: never synced, never sent to chat.
local E={}
F.ErrorLog=E

local RETENTION,LIMIT,PER_SECOND=2592000,50,10
local early={}
local store,busy=nil,false
local windowStart,windowCount=-1,0
local lastText,lastTime
local hooked,fallback

local function readable(v) return not issecretvalue or not issecretvalue(v) end
local function now() return GetServerTime() end
local function entries() return store or early end

local function cut(s,limit)
    if #s<=limit then return s end
    -- Do not split a UTF-8 character.
    while limit>0 and s:byte(limit+1)>=128 and s:byte(limit+1)<192 do limit=limit-1 end
    return s:sub(1,limit)
end

-- Our own frames would otherwise put every other addon's error on our account.
local function cleanStack(raw)
    local lines={}
    for line in raw:gmatch("[^\r\n]+") do
        if not line:find("ErrorLog.lua",1,true) and not line:find("in function 'xpcall'",1,true)
            and not (#lines==0 and line:find("in function 'pcall'",1,true)) then
            lines[#lines+1]=line
            if #lines==12 then break end
        end
    end
    return cut(table.concat(lines,"\n"),1500)
end

local function stackAt(level,top)
    if not debugstack then return "" end
    local raw=debugstack(level,top,10)
    if not readable(raw) or type(raw)~="string" then return "" end
    return cleanStack(raw)
end

local function location(text)
    for dev,file,line in text:gmatch('RaidManagerForever([_%w]*)[/\\]([^:"%]\n]+%.lua)["%]]*:(%d+)') do
        if file~="ErrorLog.lua" then return (dev=="_Dev" and "Dev/" or dev=="_Shopping" and "Shopping/" or "")..file..":"..line end
    end
end

local function version()
    local get=C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    return get and get(addon,"Version") or "?"
end

local function client()
    if not GetBuildInfo then return "?" end
    local release,_,_,toc=GetBuildInfo()
    return tostring(release).." ("..tostring(toc)..")"
end

local function context()
    local function safe(fn)
        local ok,value=pcall(fn)
        return ok and value~=nil and readable(value) and tostring(value) or "?"
    end
    return "sec="..safe(function() return F.hub.section or 1 end)
        .." theme="..safe(function() return F.ThemeManager.theme end)
        .." scale="..safe(function() return F.guild.settings.uiScale end)
        .." combat="..safe(function() return InCombatLockdown() and 1 or 0 end)
        .." inst="..safe(function() return select(2,IsInInstance()) or "none" end)
        .." lock="..safe(function() return F.locked() and 1 or 0 end)
end

local function prune(list)
    local cutoff=now()-RETENTION
    for i=#list,1,-1 do
        local v=list[i]
        if type(v)~="table" or type(v.lastSeen)~="number" or v.lastSeen<cutoff then table.remove(list,i) end
    end
    table.sort(list,function(a,b) return a.lastSeen>b.lastSeen end)
    while #list>LIMIT do table.remove(list) end
end

local function add(record)
    local list=entries()
    for _,v in ipairs(list) do
        if v.fp==record.fp then
            v.count=v.count+record.count
            v.lastSeen,v.addonVer,v.context=record.lastSeen,record.addonVer,record.context
            prune(list)
            return
        end
    end
    table.insert(list,1,record)
    prune(list)
end

local function save(kind,message,stack)
    local where=location(message) or location(stack) or "?"
    local why=message:gsub('^.-%.lua["%]]*:%d+:%s*',"")
    why=cut(why,240)
    if F.log then F.log("ERROR",kind,where,why) end
    local key=why:gsub("0x%x+","0xADDR"):gsub("table: %x+","table: 0xADDR"):gsub("function: %x+","function: 0xADDR")
    local t=now()
    add({fp=kind.."|"..where.."|"..key,kind=kind,where=where,why=why,message=cut(message,1500),stack=stack,
        addonVer=version(),devLoaded=F.dev~=nil,clientBuild=client(),context=context(),
        count=1,firstSeen=t,lastSeen=t})
end

local function allow()
    local t=GetTime()
    if t-windowStart>=1 then windowStart,windowCount=t,0 end
    windowCount=windowCount+1
    return windowCount<=PER_SECOND
end

local function capture(err)
    if not allow() then return end
    local message,stack
    if readable(err) then
        message,stack=tostring(err),stackAt(2,14)
        if not message:find("RaidManagerForever",1,true) and not stack:find("RaidManagerForever",1,true) then return end
    else
        stack=stackAt(2,12)
        if not stack:find("RaidManagerForever",1,true) then return end
        message="<Secret Value Lua Error>"
    end
    -- A second hook in the chain reports the same error within one frame.
    local t=GetTime()
    if lastText==message and lastTime==t then return end
    lastText,lastTime=message,t
    save("LUA",message,stack)
end

-- Never lets the logger raise, or re-enter itself.
local function guarded(fn,...)
    if busy then return end
    busy=true
    pcall(fn,...)
    busy=false
end

-- For xpcall around our own protected callbacks.
function F.captureError(err)
    guarded(capture,err)
    return err
end

local function blocked(culprit,func)
    if not readable(culprit) or culprit~="RaidManagerForever" and culprit~="RaidManagerForever_Dev"
        and culprit~="RaidManagerForever_Shopping" then return end
    if not allow() then return end
    save("BLOCKED","Protected action blocked: "..(readable(func) and tostring(func) or "?"),stackAt(2,10))
end

local function hook()
    if not seterrorhandler or not geterrorhandler then return end
    local previous=geterrorhandler()
    if previous==hooked then return end
    hooked=function(err)
        guarded(capture,err)
        if previous then return previous(err) end
    end
    seterrorhandler(hooked)
end

-- Data ----------------------------------------------------------------------
function E.entries() return entries() end
function E.purge() prune(entries()) end
function E.clear()
    local list=entries()
    for i=#list,1,-1 do list[i]=nil end
end

-- SavedVariables exist only after all files have run.
function E.attach()
    RaidManagerForeverDB=RaidManagerForeverDB or {}
    local db=RaidManagerForeverDB
    db.errorLog=type(db.errorLog)=="table" and db.errorLog or {}
    if store==db.errorLog then return end
    local pending=early
    store,early=db.errorLog,{}
    prune(store)
    for _,record in ipairs(pending) do add(record) end
end

local function stamp(t) return date("%Y-%m-%d %H:%M:%S",t) end
function E.report(list)
    local out={"=== RaidManagerForever Error Report ===",
        "Exported: "..stamp(now()).." | Addon: v"..version().." | Client: "..client()
            .." | Lang: "..tostring(F.language or "?").." ("..tostring(GetLocale and GetLocale() or "?")..")",
        "Entries: "..#list,""}
    for i,v in ipairs(list) do
        out[#out+1]=("[%d] %s | %s | x%d | v%s"):format(i,v.kind,v.where,v.count,v.addonVer)
        out[#out+1]="First: "..stamp(v.firstSeen).." | Last: "..stamp(v.lastSeen)
        out[#out+1]="Context: "..v.context..(v.devLoaded and " dev=1" or "")
        out[#out+1]="Message: "..v.message
        out[#out+1]="Stack:"
        for line in v.stack:gmatch("[^\n]+") do out[#out+1]="  "..line end
        out[#out+1]="----------------------------------------"
    end
    return table.concat(out,"\n")
end

-- Emergency window: plain widgets only, for when the Hub itself cannot be built.
local function showFallback(text)
    if not fallback then
        local f=CreateFrame("Frame","RaidManagerForeverErrorFallback",UIParent)
        f:SetSize(620,400)
        f:SetPoint("CENTER")
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:EnableMouse(true)
        local back=f:CreateTexture(nil,"BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(0.05,0.06,0.09,0.98)
        local hint=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
        hint:SetPoint("TOPLEFT",f,"TOPLEFT",14,-12)
        hint:SetText("RaidManagerForever  -  Ctrl+C")
        local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
        close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-2,-2)
        close:SetScript("OnClick",function() f:Hide() end)
        local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",f,"TOPLEFT",14,-40)
        scroll:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-32,12)
        local box=CreateFrame("EditBox",nil,scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetMaxLetters(0)
        box:SetFontObject("ChatFontNormal")
        box:SetWidth(570)
        box:SetScript("OnEscapePressed",function() f:Hide() end)
        box:SetScript("OnTextChanged",function(self,user)
            if user then self:SetText(self.report) self:HighlightText() end
        end)
        scroll:SetScrollChild(box)
        f.box=box
        if UISpecialFrames then table.insert(UISpecialFrames,"RaidManagerForeverErrorFallback") end
        fallback=f
    end
    fallback:Show()
    fallback.box.report=text
    fallback.box:SetText(text)
    fallback.box:SetFocus()
    fallback.box:HighlightText()
end

function F.showErrors()
    E.purge()
    if #entries()==0 then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd57aRaidManagerForever|r  "..(F.T and F.T("No errors recorded.") or "No errors recorded."))
        return
    end
    local ok=F.openErrorDialog and xpcall(function() F.openErrorDialog() end,F.captureError)
    if not ok then showFallback(E.report(entries())) end
end

hook()
-- Core replaces this at login; it keeps "/rmf errors" alive if login crashes.
SLASH_RAIDMANAGERFOREVER1="/rmf"
SlashCmdList.RAIDMANAGERFOREVER=function() F.showErrors() end

local frame=CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
pcall(frame.RegisterEvent,frame,"ADDON_ACTION_BLOCKED")
pcall(frame.RegisterEvent,frame,"ADDON_ACTION_FORBIDDEN")
frame:SetScript("OnEvent",function(_,event,first,second)
    if event=="ADDON_LOADED" then
        if first==addon then E.attach() end
    elseif event=="PLAYER_LOGIN" then
        E.attach()
        hook()
    elseif event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
        guarded(blocked,first,second)
    end
end)
