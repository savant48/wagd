local _,F=...
-- A character's own data, found again in the guild. SavedVariables stay on one PC, but
-- guild members keep the last WISHLIST record they got. After a login our own record is
-- held back until the guild was asked for a newer copy of it: an empty PC must not
-- overwrite the good copies. Nothing is taken from a copy until the player presses Import.
local H,G,U,T=F.hub,F.guild,F.ui,F.T
local R={}
F.restore=R

local ANSWERS,SYNC,FETCH,RETURNED=5,20,8,8
local asked={}          -- as the one answering: name -> best revision someone already named
local hold,start        -- the check under way; our revision when this guild was entered
local popup

local function filled(v)
    return type(v)=="table" and (type(v.wishlist)=="table" and next(v.wishlist)~=nil
        or type(v.note)=="string" and v.note~="" or v.off~=nil or v.team~=nil) and true or false
end
R.filled=filled
local function count(t) local n=0 for _ in pairs(type(t)=="table" and t or {}) do n=n+1 end return n end
-- Everything here is kept per character next to the guild data:
-- ownBase: our revision before a check that is not answered yet, it survives /reload.
-- ownSeen: the last revision of ours that was published with something in it.
-- ownCopy: {rev, from, v}: the copy that was declined; without `v` it was imported.
local function saved(name) return G.db[name] and G.db[name][F.name] end
local function save(name,value)
    G.db[name]=G.db[name] or {}
    G.db[name][F.name]=value
    if not next(G.db[name]) then G.db[name]=nil end
end
local function empty() return not filled({wishlist=F.me.wishlist,note=F.me.note,off=F.me.off,team=G.teamChoice()}) end

-- Whether our own record waits. Sync.lua asks before every packet that carries it.
function R.holding() return hold~=nil and hold.key==G.key end
function R.blank() return R.holding() and empty() end
-- A copy older than this is no news: we wrote it, or the player has answered for it.
local function floor()
    local copy=saved("ownCopy")
    return math.max(copy and copy.rev or 0,empty() and (saved("ownSeen") or 0) or start or 0)
end

function R.enter()
    hold=nil
    R.close()
    if not G.key then start=nil return end
    local mine=G.db.WISHLIST[F.name]
    start=saved("ownBase") or mine and mine.rev or 0
    if G.entered then R.begin() end
end
function R.begin(reload)
    if not G.key or hold or not G.live then return end
    -- After /reload nothing can have changed elsewhere, unless the check was not over.
    if reload and not saved("ownBase") and not empty() then return end
    save("ownBase",start)
    hold={key=G.key,high=0,offers={},revs={}}
    F.log("RESTORE","own record waits for a check",empty() and "nothing here" or "data here",start)
end
-- Every record of ours that goes to the guild with something in it.
function R.signed(v)
    if G.entered and not R.holding() and filled(v) then save("ownSeen",v.rev) end
end

-- What a copy would change ----------------------------------------------------------
local function wishes(v)
    local out={}
    local ids={}
    for id in pairs(v.wishlist) do ids[#ids+1]=id end
    table.sort(ids)
    for _,id in ipairs(ids) do
        local w=v.wishlist[id]
        -- A real list never breaks these rules; a made up one loses what does not fit.
        if F.wishable(id) and #F.conflicts(out,id,w.slot,w.p)==0 then
            out[id]={slot=w.slot,p=w.p,link=type(w.link)=="number" and w.link or nil}
        end
    end
    return out
end
local function sameWishes(a,b)
    for id,w in pairs(a) do
        local o=b[id]
        if not o or o.slot~=w.slot or o.p~=w.p or o.link~=w.link then return false end
    end
    for id in pairs(b) do if not a[id] then return false end end
    return true
end
local function received(v)
    local out={}
    for id,at in pairs(type(v.got)=="table" and v.got or {}) do
        if type(id)=="number" and type(at)=="number" and not (F.me.got and F.me.got[id]) then out[id]=at end
    end
    return out
end
-- Bank flags set by hand: only for slots this PC knows nothing about.
local function banked(v)
    local out={}
    for i,slot in ipairs(F.tierSlots) do
        local mine=F.me.tier and F.me.tier:sub(i,i) or "0"
        if type(v.tier)=="string" and v.tier:sub(i,i)=="6" and mine=="0" and not F.bank[slot] then out[#out+1]=slot end
    end
    return out
end
local function team(v)
    local id=G.validTeam(v.team)
    local _,byRank=G.team(F.name)
    if id and not byRank and id~=G.teamChoice() then return id end
end
local function text(s) return type(s)=="string" and s~="" and s or nil end
local function mainRole(v) return H.roleStyle(v.main) and v.main~="off" and v.main or nil end
local function differs(v)
    return not sameWishes(wishes(F.me),wishes(v)) or mainRole(v)~=nil and mainRole(v)~=F.me.main or v.off~=F.me.off
        or text(v.note)~=text(F.me.note) or team(v)~=nil or next(received(v))~=nil or #banked(v)>0
end
local function useful(v) return filled(v) and v.rev>floor() and differs(v) end

-- Exchange --------------------------------------------------------------------------
-- Sync.lua hands over every checked copy of our own record, whoever relayed it.
function R.offer(v,from)
    if not R.holding() then return end
    hold.answered=true
    hold.high=math.max(hold.high,v.rev)
    hold.revs[v.rev]=true
    if hold.fetch and hold.fetch.from==from then hold.fetch=nil end
    F.log("RESTORE","copy",from,v.rev,useful(v) and "newer" or "no news")
    if not useful(v) or hold.best and hold.best.v.rev>=v.rev then return end
    hold.best={v=G.copy(v),from=from}
    if hold.phase=="question" then R.close() end
end
-- Our record was left out of a manifest, so that member does not know what we have.
function R.omitted() hold.omitted=true end
function R.expects(n) return R.holding() and hold.fetch~=nil and hold.fetch.from==n end
-- Three small messages that released versions skip as unknown:
-- OWN_ASK {r=our revision, e=nothing here}, OWN_HAVE {o=whose, r=revision, w=not empty}, OWN_GET.
-- The copy itself comes back as OWN_COPY and passes the checks of any record.
function R.receive(p,n,ch)
    if p.c=="OWN_ASK" then
        if ch~="GUILD" or type(p.r)~="number" then return end
        local db=G.db
        asked[n]=0
        C_Timer.After(.3+math.random()*2.5,function()
            if G.db~=db then return end
            local v=db.WISHLIST[n]
            if not v or v.by~=n or v.rev<=(asked[n] or 0) then return end
            local good=filled(v)
            if v.rev<=p.r and not (p.e and good) then return end
            G.message({c="OWN_HAVE",o=n,r=v.rev,w=good or nil},nil,"own:"..n)
        end)
    elseif p.c=="OWN_HAVE" then
        if ch~="GUILD" or type(p.r)~="number" or type(p.o)~="string" then return end
        if p.o~=F.name then
            if p.w and asked[p.o] then asked[p.o]=math.max(asked[p.o],p.r) end
        elseif R.holding() and p.r<=(GetServerTime()+300)*1000 then
            hold.answered=true
            hold.high=math.max(hold.high,p.r)
            if p.w then hold.offers[n]=p.r end
            F.log("RESTORE","has a copy",n,p.r,not p.w and "empty" or nil)
        end
    elseif p.c=="OWN_GET" then
        local v=G.db.WISHLIST[n]
        if ch=="WHISPER" and v and v.by==n then
            G.message({c="OWN_COPY",d="WISHLIST",k=n,v=v},n,"owncopy:"..n)
        end
    end
end
-- Someone came online while nobody could say anything about an empty record.
function R.arrived()
    if R.holding() and hold.phase=="idle" then hold.phase,hold.wait=nil,GetTime()+RETURNED end
end

-- Lets our record out again, newer than anything the guild may hold.
local function finish()
    local key="WISHLIST:"..F.name
    local db,high,behind=G.db,hold.high,hold.omitted and hold.revs or nil
    F.log("RESTORE","check over",hold.answered and "answered" or "no answer",hold.best and "copy seen" or "no copy")
    hold=nil
    save("ownBase",nil)
    local mine=db.WISHLIST[F.name]
    db.clock=math.max(db.clock or 0,high)
    if not mine or high>=mine.rev then
        db.WISHLIST[F.name],db.dirty[key]=nil,nil
        F.changed()
    else
        R.signed(mine)
        if db.dirty[key] then G.release("WISHLIST",F.name)
        elseif behind and not behind[mine.rev] then G.push("WISHLIST",F.name) end
    end
    F.refresh()
    G.refresh()
end

-- Once a second, from Sync.lua.
function R.poll()
    if not R.holding() or F.preview then return end
    local now=GetTime()
    if F.locked() then
        -- Nothing can be asked now; the time does not count.
        if hold.at then hold.at=hold.at+(now-(hold.seen or now)) end
        if hold.fetch then hold.fetch.at=now end
        hold.seen=now
        return
    end
    hold.seen=now
    if hold.phase=="question" then
        if not InCombatLockdown() and not (popup and popup.frame:IsShown()) then R.show(hold.best) end
        return
    end
    if hold.phase=="idle" then
        if not empty() then finish() end
        return
    end
    if not hold.phase then
        if not G.online or not G.members[F.name] or not G.started or now<(hold.wait or 0) then return end
        hold.phase,hold.at,hold.offers="ask",now,{}
        G.message({c="OWN_ASK",r=start or 0,e=empty() or nil},nil,"ownask")
        -- The login sync also brings copies from versions that do not know OWN_ASK.
        hold.sync=G.settings.autoUpdate~=false or empty()
        if hold.sync and (hold.again or G.settings.autoUpdate==false) then G.sync() end
        hold.again=true
        return
    end
    local passed=now-hold.at
    if hold.fetch and now-hold.fetch.at>FETCH then
        F.log("RESTORE","copy did not come",hold.fetch.from)
        hold.fetch=nil
    end
    if passed<ANSWERS then return end
    if not hold.fetch then
        local from
        for n,rev in pairs(hold.offers) do
            if rev>floor() and rev>(hold.best and hold.best.v.rev or 0) and (not from or rev>hold.offers[from]) then from=n end
        end
        if from then
            hold.offers[from]=nil
            hold.fetch={from=from,at=now}
            G.message({c="OWN_GET"},from,"ownget")
        end
    end
    if hold.fetch then return end
    local synced=not hold.sync or G.synced or not G.asking() and passed>=SYNC
    if not synced then return end
    if hold.best and useful(hold.best.v) then
        hold.phase="question"
        F.log("RESTORE","asking the player",hold.best.from,hold.best.v.rev)
    elseif empty() and not hold.answered and not G.synced then
        hold.phase="idle"
        F.log("RESTORE","nobody answered, waiting")
    else finish() end
end

-- Answers ---------------------------------------------------------------------------
function R.import(copy)
    local v,me=copy.v,F.me
    F.log("RESTORE","imported",copy.from,v.rev)
    local list=wishes(v)
    for id in pairs(me.wishlist) do me.wishlist[id]=nil end
    for id,w in pairs(list) do me.wishlist[id]=w end
    if mainRole(v) then me.main=v.main F.spec.settle() end
    me.off,me.note=v.off,text(v.note)
    me.got=me.got or {}
    for id,at in pairs(received(v)) do me.got[id]=at end
    for _,slot in ipairs(banked(v)) do F.bank[slot]=true end
    local id=team(v)
    if id then
        G.db.teamChoice=G.db.teamChoice or {}
        G.db.teamChoice[F.name]=id
    end
    G.restoreAlts(v.account)
    save("ownCopy",{rev=math.max(v.rev,(saved("ownCopy") or {}).rev or 0)})
    F.spec.show()
    F.scanTier()
    if R.holding() then finish() else F.changed() end
    R.close()
    if F.mainVisible() then H.draw() end
end
function R.decline(copy)
    F.log("RESTORE","not now",copy.from,copy.v.rev)
    save("ownCopy",{rev=copy.v.rev,from=copy.from,v=copy.v})
    if R.holding() then finish() end
    R.close()
end
-- The copy that was put off, for Settings.
function R.kept()
    if not G.active() or not G.key or R.holding() then return end
    local copy=saved("ownCopy")
    return copy and type(copy.v)=="table" and copy or nil
end

-- Window ----------------------------------------------------------------------------
function R.stamp(rev) return date("%d.%m.%Y %H:%M",math.floor(rev/1000)) end
function R.close() if popup then popup.frame:Hide() end end
local W,PAD=460,14
local function build()
    local frame=CreateFrame("Frame","RaidManagerForeverRestorePopup",UIParent)
    frame:SetSize(W,300)
    frame:SetPoint("TOP",UIParent,"TOP",0,-230)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    U.style(frame,"modal")
    return {frame=frame,surface=H.surface(frame,0,0,W,300,1)}
end
local function wishText(list,fade)
    local tiers={0,0,0}
    for _,w in pairs(list) do tiers[w.p]=tiers[w.p]+1 end
    local n=count(list)
    if n==0 then return T("restore_empty") end
    local out=n.."  "
    for p=1,3 do
        local part="P"..p.." "..tiers[p]
        out=out.." "..(fade and part or U.color(part,"p"..p))
    end
    return out
end
-- {label, here, copy} for what the two sides have.
function R.rows(v)
    local me,rows=F.me,{}
    local function add(label,mine,theirs,always)
        if always or theirs~=mine then rows[#rows+1]={T(label),mine or "-",theirs or "-",mine~=theirs} end
    end
    add("Wishlist",wishText(me.wishlist,true),wishText(wishes(v)),true)
    rows[1][4]=not sameWishes(wishes(me),wishes(v))
    add("Main role",me.main,mainRole(v) or me.main,true)
    add("Offspec",me.off,v.off)
    add("Note",text(me.note) and G.plain(me.note),text(v.note) and G.plain(v.note))
    local id=team(v)
    if id then add("Team",G.plain(G.teamName(G.teamChoice())),G.plain(G.teamName(id))) end
    local got=count(received(v))
    if got>0 then add("Received items",tostring(count(me.got)),tostring(count(me.got)+got)) end
    local bank=#banked(v)
    if bank>0 then add("Tier 1 in bank",tostring(count(F.bank)),tostring(count(F.bank)+bank)) end
    return rows
end
function R.show(copy)
    popup=popup or build()
    local v,muted=copy.v,H.muted
    local rows=R.rows(v)
    local old=not empty() and start and start>0
    local top=old and 90 or 72
    local tableH=#rows*20+28
    local total=top+tableH+88
    popup.frame:SetSize(W,total)
    popup.frame:SetScale((G.settings.uiScale or 85)/100)
    local m=popup.surface
    m.frame:SetSize(W,total)
    m.w,m.h=W,total
    local inner=W-PAD*2
    local fromSettings=not R.holding()
    local function later() if fromSettings then R.close() else R.decline(copy) end end
    m:begin()
    m:label(PAD,8,inner-40,22,T("Restore my data"),H.gold,U.M.fontMd,true)
    m:button(W-36,8,24,22,"X",later,"plain")
    m:label(PAD,32,inner,18,T(old and "restore_newer" or "restore_found"),H.white)
    m:label(PAD,50,inner,16,T("restore_from"):format(G.plain(copy.from),R.stamp(v.rev)),muted,U.M.fontSm)
    if old then m:label(PAD,67,inner,16,T("restore_here"):format(R.stamp(start)),muted,U.M.fontSm) end
    m:box(PAD,top,inner,tableH,"card")
    local a,b,c=PAD+10,PAD+130,PAD+282
    m:label(b,top+4,146,18,T("This PC"),muted,U.M.fontSm)
    m:label(c,top+4,142,18,T("Saved copy"),muted,U.M.fontSm)
    for i,row in ipairs(rows) do
        local y=top+4+i*20
        m:label(a,y,116,18,row[1],muted,U.M.fontSm)
        m:label(b,y,146,18,row[2],muted,U.M.fontSm)
        m:label(c,y,142,18,row[3],row[4] and H.white or muted,U.M.fontSm)
    end
    local y=top+tableH+6
    m:label(PAD,y,inner,16,T("restore_gear"),muted,U.M.fontSm)
    m:label(PAD,y+17,inner,16,T("restore_later"),muted,U.M.fontSm)
    m:button(PAD,total-40,130,28,T("Not now"),later,"plain")
    m:button(W-PAD-130,total-40,130,28,T("Import"),function() R.import(copy) end,"primary")
    popup.frame:Show()
end
