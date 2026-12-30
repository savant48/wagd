local _,F=...
local G={members={},peers={},versions={},events={},prefix="FGH1",live=type(GetGuildInfo)=="function"}
F.guild=G
local H=F.hub
local domains={"ROSTERS","BONUS","EVENTS","WISHLIST","PROFS","BANK","DEBTS"}
local queue,parts,cached,claims,serving,cool={}, {}, {}, {}, {}, {}
-- Who can be whispered: the last packet from a player, when the guild list saw them leave,
-- when the game said they are not in it, and the grants asked of each author.
local heard,left,missing,asked={}, {}, {}, {}
-- Parts whispered to a player and not confirmed yet (SYNC_ACK), oldest first. Only for those
-- whose version confirms: the game may tell that somebody left seconds later, or never.
local flow={}
local WINDOW,SILENCE,SPACE=3,10,.3
local spaced=0
-- When this addon, and when the player, last wrote to a name (HIDE and ASKED seconds).
local whispered,byHand={}, {}
local HIDE,ASKED=30,10
-- Set from Log Out until the player leaves or cancels it: no exchange starts meanwhile.
local leaving
local ticker,paused,session
local watchdog
local serial,tokens,last,wait,backoff=0,9,0,0,0
local function copy(x)
    if type(x)~="table" then return x end
    local r={}
    for k,v in pairs(x) do r[k]=copy(v) end
    return r
end
G.copy=copy
function G.name(n)
    if F.readable(n) and type(n)=="string" then return (n:gsub("%-.*$","")) end
end
function G.active() return G.live and not F.preview end
-- Only the domains behind optional tabs can be switched off. An absent setting
-- means exchange is on. A switched-off domain is left out of hashes and manifests,
-- which every released version already reads as "nothing to do here".
local optional={PROFS=true,BANK=true,DEBTS=true,LFG=true}
function G.shares(d)
    local off=G.settings and G.settings.noSync
    return not (optional[d] and off and off[d])
end
-- Text another player wrote, shown as it is: "|" would start a colour or a link.
function G.plain(s) return type(s)=="string" and (s:gsub("|","||")) or s end
function G.usesAddon(n)
    return G.members[n] and (n==F.name or G.peers[n] or G.db.WISHLIST[n] or G.db.PROFS[n]) and true or false
end
function G.role(n)
    local m=G.members[n]
    if not m then return "Raider" end
    if m.rank==0 then return "Guild Master" end
    local a=G.db.ROSTERS["@"..n]
    if a then return a.role end
    return m.rank==1 and "Officer" or G.rankLeads(m.rankName) and "Raid Leader" or "Raider"
end
function G.admin(n)
    local role=G.role(n)
    return role=="Guild Master" or role=="Officer"
end
function G.edit(owner,n)
    n=n or F.name
    return G.admin(n) or G.role(n)=="Raid Leader" and (not owner or owner==n)
end
function G.refresh()
    if G.redrawing then return end
    G.redrawing=true
    C_Timer.After(.08,function()
        G.redrawing=nil
        if G.db and F.usury then F.usury.notify() end
        if G.absent then G.absent.refresh() end
        if G.active() and H.win and H.win:IsShown() then
            -- The guild arrives after login and can change; the header is sized to it.
            if H.titleShown~=H.title() then H.draw() end
            H.guildRank()
            H.refreshNav()
            if G.picker then G.picker() end
            if not H.overlay.frame:IsShown() then
                H.redraw()
                F.refresh()
            else H.stale=true end
        end
    end)
end
-- What the player made and has not left yet, by feature: saved records in dirty,
-- and the queued messages that have no saved record behind them.
function G.waiting()
    local has={}
    for _,row in pairs(G.db and G.db.dirty or {}) do
        -- Our own record that holds nothing yet is no change the player waits for.
        local blank=row.d=="WISHLIST" and row.k==F.name and F.restore.blank()
        if row.by==F.name and not row.held and not blank and G.shares(row.d) then has[row.d]=true end
    end
    for _,q in ipairs(queue) do
        if q.c=="LOOT_FINAL" then has.LOOT=true
        -- LFG_ASK only asks others for their listings: nothing of the player's.
        elseif q.c and q.c:sub(1,4)=="LFG_" and q.c~="LFG_ASK" then has.LFG=true end
    end
    local list={}
    for _,d in ipairs({"WISHLIST","ROSTERS","BONUS","EVENTS","PROFS","BANK","DEBTS","LFG","LOOT"}) do
        if has[d] then list[#list+1]=d end
    end
    return list
end
-- While the game blocks addon messages: "Queue" with something to send, else "Paused".
function G.status()
    if G.key and F.locked() then return (next(queue) or #G.waiting()>0) and "Queue" or "Paused" end
    return paused and next(queue) and "Queue" or (next(queue) or session) and "Syncing" or nil
end
local function status()
    if H.syncStatus then H.syncStatus() end
end
local function stop()
    if ticker then ticker:Cancel() ticker=nil end
    status()
end
local function cancel(key)
    for i=#queue,1,-1 do if queue[i].key==key then table.remove(queue,i) end end
    if not next(queue) then stop() end
end
local rosterAsked=-100
local function askRoster()
    if GetTime()-rosterAsked<15 then return end
    rosterAsked=GetTime()
    if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
end
-- Everybody with the addon publishes a wishlist record at login, and it is passed on.
local function known(n) return heard[n]~=nil or G.usesAddon(n) end
-- Whether a whisper to them would only print "No player named ... is currently playing."
-- The guild list is a cache: a player who has just written to us is here, whatever it says.
-- `direct`: a single message (LFG, invites), given until a missed heartbeat of the leader.
local function away(n,direct)
    -- Nobody without the addon is ever written to.
    if G.members[n] and not known(n) then return true end
    if missing[n] and GetTime()-missing[n]<600 then return true end
    local member=G.members[n]
    if not member or member.online then return false end
    local at=heard[n]
    if not at then return true end
    return GetTime()-at>(at>(left[n] or 0) and 180 or direct and 75 or 5)
end
-- The player left: nothing more goes to them and nothing here waits for them. Records for
-- the guild stay queued; the player gets all of it with the sync after the next login.
local function lost(n,all)
    local before=#queue
    for i=#queue,1,-1 do
        local q=queue[i]
        if q.target==n and (all or not G.members[n] or away(n,q.direct)) then table.remove(queue,i) end
    end
    if #queue<before or serving[n] then
        F.logNet("SYNC","stopped sending",n,nil,(missing[n] and "left the game" or all and "no confirmation" or "offline").." "..(before-#queue).." parts dropped")
    end
    if not next(queue) then stop() end
    serving[n],parts[n],flow[n]=nil,nil,nil
    cool[n.."SYNC_CHECK"],cool[n.."BANK_REQ"]=nil,nil
    for id,who in pairs(claims) do if who==n then claims[id]=nil end end
    local s=session
    if not s then return end
    if s.peer==n and not s.finished then
        s.last=-100
        watchdog(s)
    elseif s.grants then
        s.asks[n]=nil
        for k,author in pairs(s.grants) do if author==n then s.grants[k]=nil end end
        if s.finished and not next(s.grants) then session=nil status() G.refresh() end
    end
end
-- The game itself said so, which is newer than the guild list.
local function gone(n)
    if not n or n==F.name or not G.members[n] then return end
    missing[n]=GetTime()
    lost(n)
    askRoster()
end
local function pump()
    if not next(queue) then stop() return end
    if F.locked() then paused=true stop() return end
    local t=GetTime()
    if t<wait then return end
    -- The first urgent part, else the first one. A player who still owes a confirmation is
    -- skipped, and so is one who cannot confirm until a moment has passed.
    local i
    for j,q in ipairs(queue) do
        local f=q.target and flow[q.target]
        if f and #f>=WINDOW then
            if t-f.at>SILENCE then lost(q.target,true) return end
        elseif not q.target or f or t>=spaced then
            if not q.bulk then i=j break end
            i=i or j
        end
    end
    if not i then return end
    local q=queue[i]
    if q.target and away(q.target,q.direct) then lost(q.target) return end
    tokens=math.min(9,tokens+(t-last)*(q.bulk and 3 or 5)/(1+backoff))
    last=t
    if tokens<1 then return end
    if q.target then whispered[q.target]=t end
    local result=C_ChatInfo.SendAddonMessage(q.prefix,q.text,q.channel,q.target)
    if result~=0 then F.logNet("SEND","refused by the game",q.target or q.channel,nil,q.c or q.prefix,"code "..tostring(result)) end
    if result==11 then
        G.pausedUntil=t+2
        C_Timer.After(2.1,function() G.wake() F.refresh() end)
        F.refresh()
        paused=true
        stop()
        return
    end
    -- 3 and 8 are throttles: the part stays in the queue and is sent again.
    if result==3 or result==8 then
        backoff=math.min(4,backoff+1)
        tokens,wait,last=0,t+1.6*2^(backoff-1),t+1.6*2^(backoff-1)
        return
    end
    tokens=tokens-1
    table.remove(queue,i)
    if result~=0 then
        q.batch.failed=true
        local codes=Enum and Enum.SendAddonMessageResult
        if q.target and codes and codes.TargetOffline and result==codes.TargetOffline then gone(q.target) end
    else
        backoff=math.max(0,backoff-.25)
        local f=q.target and flow[q.target]
        if f then
            if #f==0 then f.at=t end
            f[#f+1]=q.part
        elseif q.target then spaced=t+SPACE end
        if q.done and not q.batch.failed then q.done() end
    end
    if #queue==0 then stop() end
end
function G.wake()
    if F.locked() then paused=true stop() return end
    paused=false
    if #queue>0 and not ticker then ticker=C_Timer.NewTicker(.04,pump) end
    status()
end
function G.raid(text)
    if #text>255 then return end
    F.logNet("OUT","RAID "..text:sub(1,3),"raid",#text,F.locked() and "waits: chat locked" or nil)
    queue[#queue+1]={prefix="FWL1",channel="RAID",text=text,batch={}}
    G.wake()
end
local E=C_EncodingUtil
local function encode(packet)
    return E.EncodeBase64(E.CompressString(E.SerializeCBOR(packet)))
end
local function decode(data)
    return E.DeserializeCBOR(E.DecompressString(E.DecodeBase64(data)))
end
local function send(packet,target,bulk,done,key,cacheKey,version,direct)
    if not G.key or not G.ready or not E then return end
    local hit=cacheKey and cached[cacheKey]
    local data=hit and hit.rev==version and hit.data
    if not data then
        data=encode(packet)
        if cacheKey then cached[cacheKey]={rev=version,data=data} end
    end
    if key then cancel(key) end
    local domain=packet.d
    F.logNet("OUT",packet.c..(domain and " "..domain or ""),target or "guild",#data)
    serial=(serial+1)%1000000
    local n=math.ceil(#data/230)
    local batch={}
    for i=1,n do
        local text=("1~%d~%d~%d~"):format(serial,i,n)..data:sub((i-1)*230+1,i*230)
        queue[#queue+1]={prefix=G.prefix,text=text,bulk=bulk,key=key,batch=batch,d=domain,
            target=target,channel=target and "WHISPER" or "GUILD",done=i==n and done or nil,c=packet.c,direct=direct,part=serial..":"..i}
    end
    G.wake()
end
local function version(d,k)
    local v=G.db[d][k]
    return v and v.rev or 0
end
local function seq()
    G.db.clock=math.max((G.db.clock or 0)+1,GetServerTime()*1000)
    return G.db.clock
end
function G.id() return F.name..":"..seq() end
-- Log Out was pressed: tell those we exchange data with, past the queue, for there may be no
-- time left. What the player made still goes to the guild while the game counts down.
local function bye()
    if leaving or not G.key or not G.ready or not E then return end
    leaving="quiet"
    if not session and not next(serving) and not next(claims) then return end
    leaving="told"
    for i=#queue,1,-1 do if queue[i].target then table.remove(queue,i) end end
    session,serving,claims,flow=nil,{},{},{}
    if not next(queue) then stop() end
    if F.locked() then return end
    serial=(serial+1)%1000000
    local data=encode({c="SYNC_BYE"})
    if #data<=230 then C_ChatInfo.SendAddonMessage(G.prefix,("1~%d~1~1~"):format(serial)..data,"GUILD") end
    status()
end
-- `relayed`: a copy passed on during a sync. Its author may have left or lost the role
-- since, which does not undo what they did, so only the shape of it is checked.
local function allowed(d,k,v,n,old,relayed)
    local kept=relayed and (d=="ROSTERS" or d=="BONUS" or d=="EVENTS" and not v.player)
    if not G.members[n] and not kept or old and old.deleted and not v.deleted then return false end
    if d=="DEBTS" then return F.usury.allowed(k,v,n,old) end
    if d=="BONUS" then
        -- One operation of the roll bonus journal, never changed afterwards (Bonus.lua).
        if type(v.roster)~="string" or type(v.player)~="string" or type(v.at)~="number"
            or type(v.n)~="number" or v.n==0 or v.n%1~=0 or math.abs(v.n)>2*F.bonus.limit then return false end
        if old and (old.roster~=v.roster or old.player~=v.player or old.n~=v.n) then return false end
        if v.item~=nil then
            -- Spent by a roll: written by whoever rolls, the Master Looter without rights too.
            local head,tail="s:"..v.roster..":",":"..v.player
            return type(v.item)=="number" and k:sub(1,#head)==head and k:sub(-#tail)==tail
                and math.abs(v.n)<=F.bonus.limit
        end
        local roster=G.db.ROSTERS[v.roster]
        return kept or roster~=nil and not roster.deleted and G.canWrite(roster.owner,G.validTeam(roster.team),n)
    end
    if d=="BANK" then
        if k~="snapshot" or type(v.tabs)~="table" or type(v.at)~="number" or v.gold and type(v.gold)~="number" then return false end
        for index,tab in pairs(v.tabs) do
            if type(index)~="number" or index<1 or index>12 or not tab.touched and type(tab.rev)~="number" then return false end
            for slot,item in pairs(tab.slots) do
                if type(slot)~="number" or slot<1 or slot>98 or type(item.id)~="number" or type(item.n)~="number" then return false end
            end
        end
        return true
    end
    if d=="PROFS" then
        if k~=n or type(v.jobs)~="table" then return false end
        for _,job in pairs(v.jobs) do
            if type(job.skill)~="number" or type(job.recipes)~="table" then return false end
            for id in pairs(job.recipes) do if type(id)~="number" then return false end end
        end
        return true
    end
    if d=="WISHLIST" then
        if k~=n or type(v.wishlist)~="table" or type(v.equip)~="table" or type(v.updatedAt)~="number" or type(v.class)~="string" then return false end
        if v.main and (not H.roleStyle(v.main) or v.main=="off") or v.off and (not H.roleStyle(v.off) or v.off=="off") then return false end
        if v.team and type(v.team)~="string" then return false end
        if v.tier and (type(v.tier)~="string" or #v.tier~=6 or v.tier:find("[^0-6]")) then return false end
        for id,w in pairs(v.wishlist) do
            if type(id)~="number" or not F.slots[w.slot] or not (w.p==1 or w.p==2 or w.p==3) then return false end
        end
        return true
    end
    if d=="ROSTERS" then
        if k==G.teamsKey then return G.admin(n) and v.deleted==true and G.validTeams(v) end
        if k:sub(1,1)=="@" then
            local who=k:sub(2)
            return G.members[n] and G.members[who] and G.members[who].rank~=0 and
                (v.role=="Raider" or v.role=="Officer" or v.role=="Raid Leader") and
                (G.members[n].rank==0 or G.admin(n) and v.role~="Officer" and not G.admin(who))
        end
        if not v.deleted then
            for _,list in ipairs({v.core,v.bench}) do
                for _,member in ipairs(list) do if type(member)~="string" then return false end end
            end
        end
        return (kept or G.canWrite(old and old.owner or v.owner,G.validTeam(v.team) or old and old.team,n)) and (v.deleted or
            (v.size==10 or v.size==20 or v.size==40) and type(v.core)=="table" and type(v.bench)=="table" and type(v.owner)=="string" and type(v.name)=="string")
    end
    if d~="EVENTS" or v.event and G.db.EVENTS[v.event] and G.db.EVENTS[v.event].deleted then return false end
    if k:sub(1,2)=="i:" then
        local ev=v.event and G.db.EVENTS[v.event]
        return ev~=nil and not ev.deleted and k=="i:"..v.event and type(v.active)=="boolean"
            and type(v.rl)=="string" and type(v.ts)=="number" and type(v.expiresAt)=="number"
            and (not v.active or v.rl==n) and G.canWrite(ev.owner,G.eventTeam(ev),n)
    end
    -- Agreed or No-show for those who accepted and did not come.
    if v.marks then
        if type(v.marks)~="table" or not v.event or k~="n:"..v.event or type(v.ts)~="number" or not kept and not G.edit(nil,n) then return false end
        for name,mark in pairs(v.marks) do
            if type(name)~="string" or mark~="Agreed" and mark~="No-show" then return false end
        end
        return true
    end
    if v.player then
        -- An answer given after the raid started changes nothing. Both times must have
        -- passed, so an answer survives an event that was moved.
        local ev=v.event and G.db.EVENTS[v.event]
        if ev and ev.startTs and v.rev and v.rev/1000>=math.max(tonumber(v.ts) or 0,ev.startTs)+60 then return false end
        return (not v.role or H.roleStyle(v.role)) and type(v.status)=="string" and k=="r:"..v.event..":"..n and v.player==n and v.ts
    end
    if v.run then
        -- "p:": what a player without rights saw. It counts once two players agree (G.eventLoot).
        local offer=type(v.author)=="string"
        if offer and (k~="p:"..v.event..":"..v.author or not kept and v.author~=n)
            or not offer and (k~="l:"..v.event or not kept and not G.edit(nil,n)) or type(v.ts)~="number" or not v.run.lockID or type(v.run.started)~="number" then return false end
        for _,boss in ipairs(v.run.bosses) do
            if type(boss.name)~="string" or type(boss.players)~="table" then return false end
            for _,drop in ipairs(boss.drops) do
                if type(drop.id)~="number" or type(drop.rows)~="table" or type(drop.at)~="number" then return false end
            end
        end
        return true
    end
    if k:match("^[rlpn]:") then return false end
    if not v.deleted then
        if not (v.size==10 or v.size==20 or v.size==40) or type(v.invites)~="table" then return false end
        for name,role in pairs(v.invites) do
            if type(name)~="string" or not H.roleStyle(role) then return false end
        end
    end
    local roster=G.db.ROSTERS[v.roster or ""]
    return (kept or G.canWrite(old and old.owner or roster and roster.owner or v.owner,G.eventTeam(v) or old and G.eventTeam(old),n)) and (v.deleted or
        type(v.startTs)=="number" and type(v.endTs)=="number" and v.endTs>v.startTs and
        type(v.invites)=="table" and type(v.raid)=="string" and type(v.title)=="string" and type(v.owner)=="string")
end
local function diff(old,new)
    local ops={}
    for k,v in pairs(new) do
        if type(v)=="table" and type(old[k])=="table" then
            local sub=diff(old[k],v)
            if next(sub) then ops[k]={sub=sub} end
        elseif old[k]~=v then ops[k]={set=v} end
    end
    for k in pairs(old) do if new[k]==nil then ops[k]={del=true} end end
    return ops
end
local function patch(t,ops)
    for k,op in pairs(ops) do
        if op.sub then patch(t[k],op.sub) else t[k]=op.set end
    end
end
local function commit(d,k,v,base)
    local db=G.db
    local old=db[d][k]
    local key=d..":"..k
    if d=="BANK" and old then
        for tab,data in pairs(old.tabs) do
            if not v.tabs[tab] or v.tabs[tab].rev<data.rev then v.tabs[tab]=data end
        end
        if (old.goldRev or 0)>(v.goldRev or 0) then v.gold,v.goldRev=old.gold,old.goldRev end
    end
    if d=="BANK" or d=="PROFS" or d=="WISHLIST" then
        local log=db.log[key] or {}
        if base and old then
            log[#log+1]={baseRev=old.rev,rev=v.rev,ops=diff(old,v)}
            if #log>(d=="WISHLIST" and 1 or 20) then table.remove(log,1) end
        else log={} end
        db.log[key]=log
    end
    db[d][k]=v
    db.clock=math.max(db.clock or 0,v.rev)
    if d=="WISHLIST" and k~=F.name then F.db[k]=v end
    if d=="EVENTS" and v.deleted then
        for sub,record in pairs(db.EVENTS) do
            if record.event==k then
                db.EVENTS[sub],db.dirty["EVENTS:"..sub]=nil,nil
                cancel("EVENTS:"..sub)
            end
        end
    end
    if d=="ROSTERS" and k:sub(1,1)=="@" then
        H.officer=G.admin(F.name)
        if k=="@"..F.name and G.active() and F.mainVisible() then H.close() H.draw() end
    end
    if d=="ROSTERS" and k==G.teamsKey then
        C_Timer.After(1,function() if G.db==db then G.trackTeam() G.refresh() end end)
    elseif d=="WISHLIST" then G.cleanSoon() end
    G.refresh()
    if d=="EVENTS" and G.invites then G.invites.update() end
    if (d=="BONUS" or d=="ROSTERS" or d=="EVENTS") and F.Loot.refreshBonus then F.Loot.refreshBonus() end
end
local function transmit(d,k,target,base,cmd,dirty)
    local key=d..":"..k
    local v=G.db[d][k]
    if not v or not G.shares(d) or d=="WISHLIST" and k==F.name and F.restore.holding() then return end
    local packet={c=cmd or "SYNC_DATA",d=d,k=k,v=v}
    local cacheKey=packet.c..key
    local function packed(tag,body)
        local hit=cached[tag]
        if not hit or hit.rev~=v.rev then
            hit={rev=v.rev,data=encode(body)}
            cached[tag]=hit
        end
        return hit.data
    end
    local done=dirty and function()
        if G.db.dirty[key]==dirty then
            G.db.dirty[key]=nil
            if d=="WISHLIST" then F.me.pendingSync=false end
            if d=="PROFS" then G.refresh() end
        end
    end
    if base and base>0 and base<v.rev then
        local chain,at={},base
        for _,op in ipairs(G.db.log[key] or {}) do
            if op.baseRev==at then chain[#chain+1]=op at=op.rev end
        end
        if at==v.rev then
            local delta={c=packet.c,d=d,k=k,chain=chain,rev=v.rev}
            if #packed(cacheKey..":"..base,delta)<#packed(cacheKey,packet) then packet=delta end
        end
    end
    send(packet,target,d=="BANK" or d=="PROFS" or not dirty,done,dirty and key,
        cacheKey..(packet.chain and ":"..base or ""),v.rev)
end
local function publish(row)
    if row.by~=F.name or G.db.dirty[row.d..":"..row.k]~=row then return end
    -- Stays dirty until the player turns this exchange back on.
    if not G.shares(row.d) then row.held=true return end
    -- Until the guild was asked for a newer copy of our own record (Restore.lua).
    if row.d=="WISHLIST" and row.k==F.name and F.restore.holding() then row.due=nil return end
    if not G.online then return end
    row.queued=true
    transmit(row.d,row.k,nil,row.base,row.cmd,row)
end
-- What waited leaves now; a row that is not due yet has its own timer.
function G.release(d,k)
    local row=G.db.dirty[d..":"..k]
    if row and (row.due or 0)<=GetServerTime() then publish(row) end
end
function G.put(d,k,value,cmd,delay)
    if not G.key or (F.preview and d~="WISHLIST" and d~="BANK") then return end
    local db=G.db
    local v=copy(value)
    local old=db[d][k]
    v.rev,v.by=seq(),F.name
    if not allowed(d,k,v,F.name,old) then return end
    if d=="BANK" then
        for _,tab in pairs(v.tabs) do if tab.touched then tab.rev,tab.touched=v.rev,nil end end
        if v.gold~=nil and (not old or v.gold~=old.gold) then v.goldRev=v.rev end
    end
    local key=d..":"..k
    local prev=db.dirty[key]
    if prev then cancel(key) end
    local row={d=d,k=k,cmd=cmd,by=F.name,dirtyLocal=true,base=prev and prev.base or old and old.rev or 0,
        held=prev and prev.held}
    -- Keep the original revision through a burst, including across /reload.
    if d=="WISHLIST" and old then
        local origin=prev and prev.origin or not prev and old
        if origin and (not prev or not prev.queued) then
            local changes=diff(origin,v)
            changes.rev,changes.updatedAt=nil,nil
            if not next(changes) then
                db.dirty[key],db[d][k]=nil,origin
                F.me.updatedAt,F.me.pendingSync=origin.updatedAt,false
                return origin
            end
            row.origin=origin
            db[d][k]=origin
        end
        if prev and prev.due and not prev.queued then
            delay=math.max(0,prev.due-GetServerTime())
        end
    end
    db.dirty[key]=row
    commit(d,k,v,true)
    if d=="WISHLIST" and k==F.name then F.restore.signed(v) end
    if delay then
        row.due=GetServerTime()+delay
        C_Timer.After(delay,function() if db==G.db then publish(row) end end)
    else publish(row) end
    return v
end
-- Pull what was missed. A running session or the 15 s cooldown only delays it.
local function catchUp()
    if G.catching then return end
    local db=G.db
    G.catching=true
    local function try(left)
        if G.db~=db then return end
        if G.sync() or left==0 then G.catching=nil
        else C_Timer.After(5,function() try(left-1) end) end
    end
    C_Timer.After(1,function() try(6) end)
end
function G.setShares(d,on)
    if not optional[d] or G.shares(d)==(on and true or false) then return end
    G.settings.noSync=G.settings.noSync or {}
    G.settings.noSync[d]=not on or nil
    -- LFG has no saved records to hold back or catch up on.
    if d=="LFG" then if G.lfg then G.lfg.shares(on) end return end
    if not G.live or not G.db then return end
    local rows={}
    for _,key in ipairs(G.sorted(G.db.dirty)) do
        if G.db.dirty[key].d==d then rows[#rows+1]=G.db.dirty[key] end
    end
    if on then
        -- Own changes leave first; "1:" debt records sort before the "2:" answers.
        for _,row in ipairs(rows) do publish(row) end
        catchUp()
    else
        for i=#queue,1,-1 do if queue[i].d==d then table.remove(queue,i) end end
        if not next(queue) then stop() end
        for _,row in ipairs(rows) do row.held,row.queued=true,nil end
        status()
    end
    G.refresh()
end
function G.profile(cmd)
    if not G.key then return end
    local m=F.me
    G.put("WISHLIST",F.name,{class=m.class,wishlist=m.wishlist,tier=m.tier,equip=m.equip,got=m.got,
        updatedAt=m.updatedAt,main=m.main,off=m.off,note=m.note,account=G.accountLink(),team=G.teamChoice()},cmd or "WL_OPS",cmd and 3 or 10)
end
function G.delete(d,k)
    local old=G.db[d][k]
    -- The team stays on it: a raid leader's right to delete may come from there.
    if old then return G.put(d,k,{deleted=true,id=k,owner=old.owner,team=old.team,roster=old.roster,deletedAt=GetServerTime(),deletedBy=F.name},
        d=="EVENTS" and "EVENT_DELETE" or "ROSTER_DELETE") end
end
local function manifest(d)
    local m={}
    for k,v in pairs(G.db[d]) do m[k]=v.rev end
    -- Left out, our own record looks unknown here, and any version sends its copy of it.
    if d=="WISHLIST" and F.restore.holding() then m[F.name]=nil F.restore.omitted() end
    return m
end
local function bankVersion(v)
    if not v then return "" end
    local revisions={"gold:"..(v.goldRev or 0)}
    for tab,info in pairs(v.tabs) do revisions[#revisions+1]=tab..":"..info.rev end
    table.sort(revisions)
    return table.concat(revisions,";")
end
local function digest(d)
    local keys={}
    for k,v in pairs(G.db[d]) do keys[#keys+1]=k..":"..v.rev end
    table.sort(keys)
    local str,h=table.concat(keys,";"),5381
    if d=="BANK" then str=str..";"..bankVersion(G.db.BANK.snapshot) end
    for i=1,#str do h=(h*33+str:byte(i))%4294967296 end
    return h
end
-- Whether data is moving now, and whether this login has seen what others have.
-- A sync this client asked for is under way.
function G.asking() return session~=nil end
function G.exchanging() return session~=nil or next(serving)~=nil end
local function peerOnline()
    for n in pairs(G.peers) do if G.members[n] and G.members[n].online then return true end end
    return false
end
watchdog=function(s)
    if session~=s then return end
    if paused or GetTime()-s.last<(s.bank and 4 or 9) then
        C_Timer.After(1,function() watchdog(s) end)
        return
    end
    if s.bank and not s.peer then F.say("No players online with current data") end
    F.log("SYNC",s.peer and "broke off" or "no answer: nobody online has other data",s.peer)
    if s.peer then parts[s.peer]=nil end
    -- Nobody had anything different to send.
    if not s.peer and not s.bank and peerOnline() then G.synced=true end
    session=nil
    status()
    G.refresh()
    if s.peer and s.attempt<3 then
        C_Timer.After(3*2^s.attempt,function()
            if G.db==s.db and not session then G.sync(s.bank,s.attempt+1,s.peer) end
        end)
    end
end
function G.sync(bank,attempt,exclude)
    if not G.key or F.preview or session or leaving or not G.ready or not G.members[F.name] then return end
    if bank and not G.shares("BANK") then return end
    local key=bank and "bankDue" or "syncDue"
    if not attempt and GetTime()<(G[key] or 0) then return end
    G[key]=GetTime()+15
    local s={id=G.id(),bank=bank,db=G.db,last=GetTime(),attempt=attempt or 0}
    session=s
    F.log("SYNC","start",bank and "bank" or "all",s.attempt>0 and "try "..(s.attempt+1) or nil)
    local hashes={}
    for _,d in ipairs(domains) do if (not bank or d=="BANK") and G.shares(d) then hashes[d]=digest(d) end end
    send({c=bank and "BANK_REQ" or "SYNC_CHECK",id=s.id,h=hashes,b=G.shares("BANK") and version("BANK","snapshot") or 0,
        w=version("WISHLIST",F.name),p=G.shares("PROFS") and version("PROFS",F.name) or 0,exclude=exclude,
        -- For the debug log only: earlier versions do not read it, and nothing depends on it.
        av=F.DebugLog.version()})
    C_Timer.After(bank and 4 or 9,function() watchdog(s) end)
    return true
end
local function request(p,n)
    if p.exclude==F.name or serving[n] or paused or leaving then return end
    if p.c=="BANK_REQ" and not G.shares("BANK") then return end
    local ds,partial={},false
    for _,d in ipairs(domains) do
        if p.h[d] then
            if not G.shares(d) then partial=true
            elseif digest(d)~=p.h[d] then ds[#ds+1]=d end
        end
    end
    if p.c=="BANK_REQ" and not G.db.BANK.snapshot then return end
    if #ds==0 and p.c=="BANK_REQ" and G.db.BANK.snapshot then ds[1]="BANK" end
    if #ds==0 then return end
    local db=G.db
    claims[p.id]=n
    -- Only an officer can pass on a role whose author is offline. If this one holds
    -- a role for the asker, it claims the request before anyone else.
    local vouch=(db.ROSTERS["@"..n] or db.ROSTERS[G.teamsKey]) and G.admin(F.name) and p.h.ROSTERS and digest("ROSTERS")~=p.h.ROSTERS
    -- A peer that shares everything asked for should answer before a partial one.
    local delay=vouch and .1+math.random()*.3 or partial and 2.2+math.random()*.8 or .5+math.random()*1.5
    C_Timer.After(delay,function()
        if db~=G.db or claims[p.id]~=n then return end
        claims[p.id]=nil
        local count=0
        for _ in pairs(serving) do count=count+1 end
        if count>=2 or paused or leaving then return end
        serving[n]=p
        send({c="SYNC_CLAIM",id=p.id,target=n,ds=ds,a=1})
        C_Timer.After(45,function() if serving[n]==p then serving[n]=nil end end)
    end)
end
-- Rights before what needs them: officers, the teams with their leader ranks, raid
-- leaders, rosters.
local function rosterKeys(keys)
    local out={}
    for pass=1,4 do
        for _,key in ipairs(keys) do
            local v=G.db.ROSTERS[key]
            local group=key==G.teamsKey and 2 or key:sub(1,1)~="@" and 4 or v and v.role=="Officer" and 1 or 3
            if group==pass then out[#out+1]=key end
        end
    end
    return out
end
-- Grants to confirm, one GET per record. The rest wait until the author answers the first:
-- an author without the addon says nothing, one who is offline costs a single line in chat.
local function ask(s,author)
    local list=s.asks[author]
    if session~=s or not list then return end
    list.started=true
    local all=GetTime()-(heard[author] or -100)<60
    repeat
        local k=table.remove(list,1)
        if not k then s.asks[author]=nil return end
        asked[author][k]=GetTime()
        send({c="GET",d="ROSTERS",k=k},author)
    until not all
    C_Timer.After(2,function() if s.asks[author]==list then ask(s,author) end end)
end
local function receive(p,n,ch)
    local c,d,k=p.c,p.d,p.k
    local s=session
    if c=="SYNC_CHECK" or c=="BANK_REQ" then
        local id=n..c
        if ch~="GUILD" or (cool[id] or 0)>GetTime() then return end
        cool[id]=GetTime()+15
        if type(p.av)=="string" and #p.av<=16 and G.versions[n]~=p.av then
            G.versions[n]=p.av
            F.log("SYNC","version of "..n,p.av)
        end
        request(p,n)
    elseif c=="SYNC_CLAIM" then
        if ch~="GUILD" then return end
        if claims[p.id]==p.target then claims[p.id]=nil end
        if not s or s.id~=p.id or p.target~=F.name or s.peer then return end
        s.peer,s.last,s.acks=n,GetTime(),p.a
        F.log("SYNC","answered by",n,p.a and "1.4.48 or later" or "before 1.4.48")
        local m={}
        for _,domain in ipairs(domains) do
            for _,diffDomain in ipairs(p.ds) do
                if diffDomain==domain and G.shares(domain) and (not s.bank or domain=="BANK") then m[domain]=domain=="BANK" and {} or manifest(domain) end
            end
        end
        send({c="SYNC_MANIFEST",id=p.id,m=m,a=1},n)
    elseif c=="SYNC_MANIFEST" then
        local check=serving[n]
        if not check or check.id~=p.id or check.started then return end
        check.started=true
        flow[n]=p.a and {at=GetTime()} or nil
        local need={}
        for _,domain in ipairs(domains) do
            local m=p.m[domain]
            if m and G.shares(domain) then
                if domain=="BANK" then
                    if G.db.BANK.snapshot and check.h.BANK~=digest("BANK") then
                        transmit(domain,"snapshot",n)
                    end
                    m.snapshot=check.b
                end
                local ordered=G.sorted(G.db[domain])
                if domain=="EVENTS" then
                    local events,records={},{}
                    for _,key in ipairs(ordered) do
                        local list=key:match("^%a:") and records or events
                        list[#list+1]=key
                    end
                    for _,key in ipairs(records) do events[#events+1]=key end
                    ordered=events
                end
                if domain=="ROSTERS" then ordered=rosterKeys(ordered) end
                if domain~="BANK" then
                    for _,key in ipairs(ordered) do
                        if version(domain,key)>(m[key] or 0) then transmit(domain,key,n,m[key]) end
                    end
                end
                -- A lender's record must arrive before the borrower's answer to it.
                local wanted=G.sorted(m)
                if domain=="ROSTERS" then wanted=rosterKeys(wanted) end
                for _,key in ipairs(wanted) do
                    local rev=m[key]
                    local current=version(domain,key)
                    if rev>current then need[#need+1]={domain,key,current} end
                end
            end
        end
        if #need>0 then send({c="SYNC_NEED",id=p.id,keys=need},n) end
        send({c="SYNC_DONE",id=p.id},n,true,function() serving[n],flow[n]=nil,nil end)
    elseif c=="SYNC_BYE" then
        -- Logging out: whatever is under way with them stops. A minute, unless they write
        -- again, is for a logout that takes its time.
        if ch~="GUILD" then return end
        missing[n]=GetTime()-540
        lost(n,true)
    elseif c=="SYNC_ACK" then
        -- Everything up to the named part has arrived.
        local f=ch=="WHISPER" and flow[n]
        for j=1,f and #f or 0 do
            if f[j]==p.p then
                for _=1,j do table.remove(f,1) end
                f.at=GetTime()
                break
            end
        end
    elseif c=="SYNC_NEED" then
        if not s or n~=s.peer or p.id~=s.id then return end
        for _,r in ipairs(p.keys) do
            local v=G.db[r[1]][r[2]]
            if v and v.by==F.name then transmit(r[1],r[2],nil,r[3],"SYNC_PUSH") end
        end
    elseif c=="SYNC_DONE" then
        if s and s.peer==n and p.id==s.id then
            if not s.bank then G.synced=true end
            for author,list in pairs(s.asks or {}) do
                if known(author) then
                    if not list.started then ask(s,author) end
                else
                    s.asks[author]=nil
                    for key,by in pairs(s.grants) do if by==author then s.grants[key]=nil end end
                end
            end
            local function done()
                if session==s then F.log("SYNC","done",n) session=nil status() G.refresh() end
            end
            if s.grants and next(s.grants) then
                if not s.finished then
                    s.finished=true
                    s.last=GetTime()
                    C_Timer.After(8,done)
                end
            else done() end
        end
    elseif c=="GET" then
        local key=n..d..k
        if (cool[key] or 0)>GetTime() then return end
        cool[key]=GetTime()+15
        local v=G.db[d][k]
        if v and v.by==F.name then transmit(d,k,n,nil,"SNAPSHOT") end
    elseif c=="INV_REQ" then
        if ch=="WHISPER" and G.invites then G.invites.request(n,p.e) end
    elseif c=="INV_ERR" then
        if ch=="WHISPER" and G.invites then G.invites.refused(n,p.e,p.r) end
    elseif c=="LOOT_FINAL" then
        if G.delegate then G.delegate(n,p.run) end
    elseif c:sub(1,4)=="LFG_" then
        if G.lfg then G.lfg.receive(p,n,ch) end
    elseif c:sub(1,4)=="OWN_" and c~="OWN_COPY" then
        F.restore.receive(p,n,ch)
    else
        if type(k)~="string" or #k>250 or not (d=="WISHLIST" or d=="EVENTS" or d=="ROSTERS" or d=="BANK" or d=="PROFS" or d=="DEBTS" or d=="BONUS") then return end
        if not G.shares(d) then return end
        local old=G.db[d][k]
        local v=p.v
        if p.chain then
            if version(d,k)>=p.rev then return end
            if not old or old.rev~=p.chain[1].baseRev then send({c="GET",d=d,k=k},n) return end
            v=copy(old)
            for _,op in ipairs(p.chain) do
                if v.rev~=op.baseRev then return end
                patch(v,op.ops)
                if v.rev~=op.rev then return end
            end
        end
        if not v or type(v.rev)~="number" or v.rev>(GetServerTime()+300)*1000 then return end
        local relay=c=="SYNC_DATA" and ch=="WHISPER" and s and s.peer==n
            or c=="OWN_COPY" and ch=="WHISPER" and d=="WISHLIST" and k==F.name and F.restore.expects(n)
        if not relay and v.by~=n then return end
        -- Counts even when the leader resends a beacon we already have.
        if G.invites and d=="EVENTS" and v.by==n and k:sub(1,2)=="i:" then G.invites.heard(n) end
        -- Relayed copies never replace what we signed ourselves.
        if d=="DEBTS" and (F.usury.stale(v) or v.by==F.name and old) then return end
        if d=="EVENTS" and (v.startTs or v.ts or v.deletedAt or 0)<GetServerTime()-2592000 then return end
        -- The list of teams names leader ranks, so it is a grant too.
        if d=="ROSTERS" and (k:sub(1,1)=="@" or k==G.teamsKey) and v.by~=n then
            if old and old.rev>=v.rev then return end
            -- A cache does not authenticate the author of a grant. Ask the author directly.
            if not G.admin(n) or not allowed(d,k,v,n,old) then
                local by=v.by
                -- An author we know nothing of waits for the end of this sync: their wishlist
                -- comes after the roles and shows that they have the addon.
                if G.members[by] and (not known(by) and G.members[by].online or not away(by)) then
                    asked[by]=asked[by] or {}
                    -- An author not heard since login may have no addon any more.
                    if GetTime()-(asked[by][k] or -1000)>=(heard[by] and 15 or 300) then
                        s.grants,s.asks=s.grants or {},s.asks or {}
                        s.grants[k]=by
                        local list=s.asks[by]
                        if list then list[#list+1]=k
                        else
                            s.asks[by]={k}
                            if known(by) then ask(s,by) end
                        end
                    end
                end
                return
            end
        end
        if not allowed(d,k,v,v.by,old,relay) then
            F.logNet("SYNC","record refused: no rights or bad form",v.by,nil,d.." "..k,relay and "relayed by "..n or nil)
            if relay and s.grants and (d=="ROSTERS" or d=="EVENTS") then
                s.deferred=s.deferred or {}
                if #s.deferred<200 then s.deferred[#s.deferred+1]=p end
            end
            return
        end
        if d=="BANK" then
            for _,tab in pairs(v.tabs) do if tab.touched then return end end
        end
        -- Never taken by itself: Restore.lua asks the player.
        if d=="WISHLIST" and k==F.name then F.restore.offer(v,n) return end
        if old and (v.rev<old.rev or v.rev==old.rev and v.by<=old.by) then
            if d~="BANK" then return end
            local merged=copy(old)
            local changed=false
            for tab,info in pairs(v.tabs) do
                if not merged.tabs[tab] or info.rev>merged.tabs[tab].rev then merged.tabs[tab]=info changed=true end
            end
            if (v.goldRev or 0)>(merged.goldRev or 0) then
                merged.gold,merged.goldRev=v.gold,v.goldRev
                changed=true
            end
            if not changed then return end
            v=merged
        end
        local key=d..":"..k
        local mine,resend=G.db.dirty[key]
        if mine and (d~="BANK" or not old or old.rev~=v.rev) then
            -- Bank tabs captured while exchange was off must survive a newer snapshot
            -- arriving first: sign the merged result again.
            if d=="BANK" and mine.held and mine.by==F.name and old then
                for tab,info in pairs(old.tabs) do
                    if not v.tabs[tab] or v.tabs[tab].rev<info.rev then resend=true end
                end
                if (old.goldRev or 0)>(v.goldRev or 0) then resend=true end
            end
            cancel(key) G.db.dirty[key]=nil
        end
        if old and old.rev==v.rev then cached={} end
        commit(d,k,v,p.chain)
        if d=="ROSTERS" and not v.deleted and old and old.owner and old.owner~=v.owner and v.owner==F.name then
            F.say(string.format(F.T("The roster %s is yours now."),G.plain(v.name)))
        end
        if resend and G.put(d,k,G.db[d][k],"BANK_UPD") and G.db.dirty[key] then G.db.dirty[key].held=true end
        if s and s.grants and s.grants[k]==n and d=="ROSTERS" and v.by==n then
            s.grants[k]=nil
            local deferred=s.deferred
            s.deferred=nil
            for _,record in ipairs(deferred or {}) do receive(record,s.peer,"WHISPER") end
            if s.finished and not next(s.grants) then session=nil status() G.refresh() end
        end
    end
end
function G.receive(msg,ch,sender)
    if not G.key or not F.readable(msg) or not F.readable(ch) or (ch~="GUILD" and ch~="WHISPER") then return end
    local n=G.name(sender)
    if not n or n==F.name or not G.members[n] then return end
    local id,i,total,data=msg:match("^1~(%d+)~(%d+)~(%d+)~([%w+/=]+)$")
    if not id then return end
    i,total=tonumber(i),tonumber(total)
    if total>1024 or i<1 or i>total or #data>230 then return end
    heard[n],missing[n]=GetTime(),nil
    if session and session.peer==n then session.last=GetTime() end
    if session and session.asks and session.asks[n] then ask(session,n) end
    if session and session.acks and session.peer==n and ch=="WHISPER" then
        session.got=(session.got or 0)+1
        if session.got%2==0 then send({c="SYNC_ACK",id=session.id,p=tonumber(id)..":"..i},n,nil,nil,"ack") end
    end
    if not G.members[n].online then askRoster() end
    local buffers=parts[n] or {}
    parts[n]=buffers
    local b=buffers[id]
    if not b then
        local count=0
        for _ in pairs(buffers) do count=count+1 end
        if count>=8 then return end
        b={n=total,count=0,ch=ch}
        buffers[id]=b
        if total>1 then C_Timer.After(120,function() if buffers[id]==b then buffers[id]=nil end end) end
    end
    if b.n~=total or b.ch~=ch or b[i] then return end
    b[i],b.count=data,b.count+1
    if b.count==total then
        buffers[id]=nil
        local size=0
        for j=1,total do size=size+#b[j] end
        local p
        local ok=xpcall(function() p=decode(table.concat(b)) end,F.captureError)
        if ok and type(p)=="table" and type(p.c)=="string" then
            F.logNet("IN",p.c..(type(p.d)=="string" and " "..p.d or ""),n,size,ch=="GUILD" and "guild" or nil)
            local handled=xpcall(function() receive(p,n,ch) end,F.captureError)
            if handled and not G.peers[n] then
                local known=G.usesAddon(n)
                G.peers[n]=true
                if not known then G.refresh() end
            end
        end
    end
end
function G.forward(run) send({c="LOOT_FINAL",run=run}) end
-- A key drops what is still queued under it: only the latest state leaves.
function G.message(packet,target,key) send(packet,target,nil,nil,key,nil,nil,true) end
function G.push(d,k,target) transmit(d,k,target) end
local function switch(key)
    stop()
    queue,parts,cached,claims,serving,cool={}, {}, {}, {}, {}, {}
    heard,left,missing,asked,flow={}, {}, {}, {}, {}
    session,paused,G.online,G.syncDue,G.bankDue,G.catching=nil,false,false,nil,nil,nil
    G.key,G.members,G.peers=key,{},{}
    G.started,G.synced,G.viewTeam=nil,nil,nil
    G.pausedUntil=nil
    H.officer=false
    local root=RaidManagerForeverDB
    root.guilds=root.guilds or {}
    local db=key and root.guilds[key] or nil
    db=db or {log={},dirty={},favorites={},crafters={}}
    if key then root.guilds[key]=db end
    for _,d in ipairs(domains) do db[d]=db[d] or {} end
    G.db=db
    F.db={[F.name]=F.me}
    for n,v in pairs(db.WISHLIST) do if n~=F.name then F.db[n]=v end end
    if H.win then H.close() end
    if G.lfg then G.lfg.reset() end
    H.draft,H.clubDraft=nil,nil
    if G.reset then G.reset() end
    F.restore.enter()
end
local function removeMember(n)
    local db=G.db
    G.forgetAlt(n)
    G.members[n],G.peers[n],F.db[n],db.crafters[n]=nil,nil,nil,nil
    for d,k in pairs({ROSTERS="@"..n,PROFS=n,WISHLIST=n}) do
        local key=d..":"..k
        db[d][k],db.log[key],db.dirty[key]=nil,nil,nil
        cancel(key)
    end
end

local function guildMessageName(msg,format)
    if not format then return end
    local position
    local pattern=format:gsub("([%%%^%$%(%)%.%[%]%*%+%-%?])","%%%1")
    pattern=pattern:gsub("%%%%(%d+%%%$)s",function(index)
        position=position or tonumber(index:match("%d+"))
        return "(.+)"
    end):gsub("%%%%s","(.+)")
    local first,second=msg:match("^"..pattern.."$")
    return G.name(position==2 and second or first)
end
-- "No player named ..." for a whisper the player never wrote is not shown. After their own
-- whisper or invite to that name it stays: then it is the answer they are waiting for.
function G.hidesLine(msg)
    if not G.key or not F.readable(msg) or type(msg)~="string" then return false end
    local n=guildMessageName(msg,ERR_CHAT_PLAYER_NOT_FOUND_S)
    if not n or GetTime()-(whispered[n] or -HIDE)>=HIDE then return false end
    return GetTime()-(byHand[n:lower()] or -ASKED)>=ASKED
end
function G.wroteByHand(name)
    local n=G.name(name)
    if n then byHand[n:lower()]=GetTime() end
end
function G.events.CHAT_MSG_SYSTEM(msg)
    if not F.readable(msg) then return end
    if not G.key or type(msg)~="string" then return end
    local absent=guildMessageName(msg,ERR_CHAT_PLAYER_NOT_FOUND_S)
    if absent then
        local own=whispered[absent]
        F.log("SYNC","no player named",absent,own and "the addon wrote "..math.floor(GetTime()-own).."s ago" or "not from the addon",
            G.hidesLine(msg) and "line hidden" or "line shown")
    end
    gone(guildMessageName(msg,ERR_CHAT_PLAYER_NOT_FOUND_S) or guildMessageName(msg,ERR_FRIEND_OFFLINE_S))
    local n=guildMessageName(msg,ERR_GUILD_LEAVE_S) or guildMessageName(msg,ERR_GUILD_REMOVE_SS)
    if n and n~=F.name and (G.members[n] or G.db.WISHLIST[n] or G.db.PROFS[n] or G.db.ROSTERS["@"..n]) then
        removeMember(n)
        G.refresh()
    end
end
function G.scan()
    local name=GetGuildInfo("player")
    if not F.readable(name) or not name and IsInGuild() then return end
    local key=name and (UnitFactionGroup("player")..":"..name)
    if key~=G.key or not G.db then switch(key) end
    if not key then H.officer=false G.trackAlts() G.refresh() return end
    local total,_,numOnline=GetNumGuildMembers()
    local showOffline=not GetGuildRosterShowOffline or GetGuildRosterShowOffline()
    local members,online,readCount={},false,0
    for i=1,(not showOffline and numOnline or total) do
        local raw,rankName,rank,level,_,_,_,_,on,_,class=GetGuildRosterInfo(i)
        local n=G.name(raw)
        if n and F.readable(rank) and F.readable(on) and F.readable(class) and type(rank)=="number" then
            if not members[n] then readCount=readCount+1 end
            local readableRank=F.readable(rankName) and type(rankName)=="string" and rankName~="" and rankName
            local previous=G.members[n]
            members[n]={rank=rank,rankName=readableRank or previous and previous.rank==rank and previous.rankName,
                class=class,online=on,level=F.readable(level) and type(level)=="number" and level or nil}
            if n~=F.name and on then online=true end
        end
    end
    if not members[F.name] then return end
    local db=G.db
    local complete=showOffline and total>0 and readCount==total
    if complete then
        for n in pairs(G.members) do if not members[n] then removeMember(n) end end
        for _,d in ipairs({"PROFS","WISHLIST","ROSTERS"}) do
            for k in pairs(db[d]) do
                local n=d~="ROSTERS" and k or k:match("^@(.+)$")
                if n and not members[n] then removeMember(n) end
            end
        end
        for n in pairs(db.crafters) do if not members[n] then removeMember(n) end end
    else
        for n,member in pairs(G.members) do
            if not members[n] then
                members[n]={rank=member.rank,rankName=member.rankName,class=member.class,level=member.level,online=false}
            end
        end
    end
    local was=G.online
    local arrived={}
    for n,member in pairs(members) do
        local before=G.members[n] and G.members[n].online
        if member.online then
            left[n]=nil
            if n~=F.name and not before then arrived[#arrived+1]=n missing[n]=nil end
        elseif before then left[n]=GetTime() end
    end
    G.members,G.online=members,online
    H.officer=G.admin(F.name)
    G.trackAlts(complete)
    if not IsInInstance() and not InCombatLockdown() then
        local cutoff=GetServerTime()-2592000
        for _,d in ipairs({"ROSTERS","EVENTS"}) do
            for k,v in pairs(db[d]) do
                -- A deleted roster is remembered for good, or an old copy would bring it back.
                if not (d=="ROSTERS" and v.deleted) and (v.deletedAt or v.startTs or v.ts or math.huge)<cutoff then
                    db[d][k],db.dirty[d..":"..k]=nil,nil
                end
            end
        end
    end
    if not IsInInstance() and not InCombatLockdown() then
        for _,id in ipairs(F.usury.expired(db.DEBTS,members,complete)) do
            for _,k in ipairs({"1:"..id,"2:"..id}) do
                db.DEBTS[k],db.dirty["DEBTS:"..k]=nil,nil
                cancel("DEBTS:"..k)
            end
        end
    end
    local waiting={}
    for _,q in ipairs(queue) do if q.target then waiting[q.target]=true end end
    for n in pairs(serving) do waiting[n]=true end
    if session and session.peer then waiting[session.peer]=true end
    for n in pairs(waiting) do if not members[n] or away(n) then lost(n) end end
    if next(arrived) then F.restore.arrived() end
    if online and not was then
        for _,row in pairs(db.dirty) do
            if (row.due or 0)<=GetServerTime() then publish(row)
            else C_Timer.After(row.due-GetServerTime(),function() if db==G.db then publish(row) end end) end
        end
    end
    -- Recipes learned before the guild roster was ready.
    if G.shareLearned then G.shareLearned() end
    G.rankStamp()
    G.trackLeft(members,complete)
    G.trackTeam()
    local mine=db.WISHLIST[F.name]
    if not mine or mine.updatedAt~=F.me.updatedAt or mine.main~=F.me.main or mine.team~=G.teamChoice() or not G.accountPublished(mine.account) then G.profile() end
    if G.entered and not G.started then
        G.started=true
        if G.lfg then G.lfg.login() end
        C_Timer.After(5+math.random()*3,function()
            if G.db==db and G.settings.autoUpdate~=false then G.sync() end
        end)
    end
    G.refresh()
    if G.invites then
        for _,n in ipairs(arrived) do G.invites.arrived(n) end
        G.invites.update()
    end
end
-- A block can start or end without any event this addon hears, so look once a
-- second: the header follows it, and a paused queue cannot stay stuck.
local seen
local beat=0
local function watch()
    beat=beat+1
    if beat%20==0 then G.settleRaids() end
    F.restore.poll()
    if paused and not F.locked() then G.wake() end
    local state=G.status()
    -- A held state is redrawn every time: its tooltip follows combat and the queue.
    if state~=seen or state=="Queue" or state=="Paused" then seen=state status() end
end
function G.init()
    local root=RaidManagerForeverDB
    root.settings=root.settings or {autoUpdate=true}
    G.settings=root.settings
    G.loginAt=GetTime()
    local scale=tonumber(G.settings.uiScale) or 85
    G.settings.uiScale=math.max(65,math.min(115,math.floor(scale/5+.5)*5))
    F.ThemeManager.load(G.settings,root)
    G.initAlts(root)
    if not G.live then return end
    local result=C_ChatInfo.RegisterAddonMessagePrefix(G.prefix)
    G.ready=result==0 or result==3
    F.spec.show()
    switch(nil)
    G.scan()
    C_Timer.NewTicker(1,watch)
    if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
end
function G.events.PLAYER_ENTERING_WORLD(_,reload)
    if not G.entered then F.restore.begin(reload) end
    G.entered,leaving=true,nil
    G.scan()
end
G.events.PLAYER_CAMPING=bye
G.events.PLAYER_QUITING=bye
G.events.PLAYER_LOGOUT=bye
function G.events.LOGOUT_CANCEL()
    local told=leaving=="told"
    leaving=nil
    if told then catchUp() end
end
G.events.GUILD_ROSTER_UPDATE=G.scan
G.events.PLAYER_GUILD_UPDATE=G.scan
local function wake()
    G.pausedUntil=nil
    G.wake()
    F.refresh()
end
G.events.ADDON_RESTRICTION_STATE_CHANGED=wake
G.events.PLAYER_REGEN_ENABLED=wake
G.events.ZONE_CHANGED_NEW_AREA=wake
local frame=CreateFrame("Frame")
function G.bind()
    for e in pairs(G.events) do pcall(frame.RegisterEvent,frame,e) end
    frame:SetScript("OnEvent",function(_,e,...)
        if F.me and G.live then G.events[e](...) end
    end)
end
