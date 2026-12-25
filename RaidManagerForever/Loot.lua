local _, F = ...
local L = {bindings={}, labels={"Need","Upgrade","Offspec","Pass"}}
F.Loot = L
local now = GetServerTime
function F.instanceGroup()
    return LE_PARTY_CATEGORY_INSTANCE~=nil and not not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
end
-- A home raid or a matchmade instance group.
function F.raiding() return IsInRaid() or F.instanceGroup() end
local tokens, sources = {}, {}
for _,ids in pairs(F.tierTokens) do
    for slot,id in ipairs(ids) do tokens[id] = F.tierSlots[slot] end
end
for _,raid in ipairs(F.raids) do
    for _,boss in ipairs(raid.bosses) do
        for _,id in ipairs(boss.items) do
            if not sources[id] then sources[id] = boss.name
            elseif sources[id] ~= boss.name then sources[id] = "" end
        end
    end
end

local armor = {MAGE=1,PRIEST=1,WARLOCK=1,DRUID=2,ROGUE=2,HUNTER=3,SHAMAN=3,PALADIN=4,WARRIOR=4}
local weapons = {
    MAGE={7,10,15,19}, PRIEST={4,10,15,19}, WARLOCK={7,10,15,19},
    DRUID={4,5,6,10,13,15}, ROGUE={2,3,4,7,13,15,16,18},
    HUNTER={0,1,2,3,6,7,8,10,13,15,18}, SHAMAN={0,1,4,5,10,13,15},
    PALADIN={0,1,4,5,6,7,8}, WARRIOR={0,1,2,3,4,5,6,7,8,10,13,15,16,18},
}
function L.unusable(id,class,self)
    if not armor[class] then return false end
    if tokens[id] then return not F.tierClasses[class].lookup[id] end
    local _,_,_,loc,_,kind,sub = C_Item.GetItemInfoInstant(id)
    if self and loc and loc ~= "" and C_PlayerInfo and C_PlayerInfo.CanUseItem and C_Item.GetItemInfo(id) then
        local ok,can = pcall(C_PlayerInfo.CanUseItem,id)
        if ok and F.readable(can) and type(can)=="boolean" then return not can end
    end
    if kind == 4 and sub then
        if sub == 6 then return class~="WARRIOR" and class~="SHAMAN" and class~="PALADIN" end
        if sub >= 1 and sub <= 4 and loc ~= "INVTYPE_CLOAK" then return armor[class]<sub end
    elseif kind == 2 and sub and sub ~= 14 and sub ~= 20 then
        for _,v in ipairs(weapons[class]) do if v == sub then return false end end
        return true
    end
    return false
end

local function gear(slot,equip)
    local p = F.slots[slot] or {}
    return {equip[p[1]] or 0,equip[p[2]] or 0}
end
local function snapshot(s,name,class,id)
    local record = s.db[name] or {}
    local wish = record.wishlist and record.wishlist[id]
    local slot = tokens[id] or (wish and wish.slot) or F.slot(id)
    local inspected=s.inspected[name]
    local equip = (inspected and now()-inspected.at<300 and inspected or record).equip or {}
    local auto = L.unusable(id,class,s==F and name==F.name)
    -- For the quest head: which reward this player wants it for.
    local reward = F.questHead[id] and F.partner(record.wishlist,id) or nil
    return {name=name,class=class,p=wish and wish.p,slot=slot,gear=gear(slot,equip),
        auto=auto,answer=auto and 4 or nil,updated=now(),reward=reward}
end
function L.rows(drop)
    local rows = {}
    for _,row in pairs(drop.rows) do rows[#rows+1]=row end
    table.sort(rows,function(a,b)
        if a.answer~=b.answer then return (a.answer or 5)<(b.answer or 5) end
        if a.p~=b.p then return (a.p or 4)<(b.p or 4) end
        if a.roll~=b.roll then return (a.roll or 0)>(b.roll or 0) end
        return a.name<b.name
    end)
    return rows
end

-- The lockout ID can arrive after the first kill. Never use a map ID alone as a save.
local function instance()
    if not GetInstanceInfo then return "Raid",0,0 end
    local name,kind,diff,_,_,_,_,map = GetInstanceInfo()
    if kind=="raid" and F.readable(name) and F.readable(map) then return name,map or 0,diff or 0 end
end
local function lockout(raid,map,diff)
    for i=1,GetNumSavedInstances and GetNumSavedInstances() or 0 do
        local name,id,reset,d,locked,_,high,isRaid,_,_,_,_,_,zone=GetSavedInstanceInfo(i)
        if isRaid and locked and id and reset and reset>0 and (name==raid or (map~=0 and zone==map))
            and (not d or d==diff or diff==0) then
            return tostring(high or 0).."-"..id,now()+reset
        end
    end
end
local function detach()
    if L.run then
        L.run.ended=now()
        local last=L.run.bosses[#L.run.bosses]
        if last then last.closed=now() end
    end
    L.run,L.bindings,L.pending=nil,{},nil
    if not F.preview then L.closeVote() end
end
function L.resolve(create)
    local raid,map,diff=instance()
    if not raid or not F.raiding() then detach() return end
    local base=raid.."/"..map.."/"..diff.."/"
    local id,expires=lockout(raid,map,diff)
    local run=L.run
    if run and (run.base~=base or (run.expires and run.expires<=now()) or
        (id and run.lockID and id~=run.lockID)) then detach() run=nil end
    local key=id and base..id
    if not run and key then run=L.history[key] end
    if not run then
        for _,r in pairs(L.history) do
            if r.base==base and not r.ended and not r.lockID and now()-r.started<43200 then run=r end
        end
    end
    if not run and create then
        local pending=base.."pending-"..now()
        while L.history[pending] do pending=pending.."+" end
        run={raid=raid,base=base,map=map,difficulty=diff,started=now(),bosses={},key=pending}
        L.history[run.key]=run
    end
    if run and id then
        local saved=L.history[key]
        if run.key~=key then
            L.history[run.key]=nil
            if saved then
                for _,b in ipairs(run.bosses) do saved.bosses[#saved.bosses+1]=b end
                if L.view==run then L.view=saved end
                run=saved
            end
        end
        run.key,run.lockID,run.expires=key,id,expires
        L.history[key]=run
    end
    L.run=run
    return run
end
-- A synced event may carry its own run, or reference this character's saved lockout.
-- Never substitute the most recent run, a map alone, or an ambiguous short ID.
function L.eventRun(event)
    local id=event.lockID or (event.lock and event.lock:match("^Raid ID #([%d%-]+)$"))
    if not id then return end
    id=tostring(id)
    local function matches(run)
        if not run or not run.lockID or not run.bosses or #run.bosses==0 then return false end
        if event.map and run.map~=event.map or event.difficulty and run.difficulty~=event.difficulty then return false end
        if not event.map and run.raid~=event.raid then return false end
        local lock=tostring(run.lockID)
        return lock==id or lock:match("^%d+%-(%d+)$")==id
    end
    local attached=matches(event.loot) and event.loot or nil
    if attached and not attached.demo then return attached end
    local found
    for _,run in pairs(L.history) do
        if matches(run) then
            if found then return end
            found=run
        end
    end
    return found or attached
end

function L.init()
    local db=RaidManagerForeverDB
    db.raidHistory=db.raidHistory or {}
    db.raidHistory[F.name]=db.raidHistory[F.name] or {}
    L.history=db.raidHistory[F.name]
    db.lootOptions=db.lootOptions or {}
    L.options=db.lootOptions
    L.options.scale=nil -- loot windows follow the addon-wide uiScale
    L.options.responses=L.options.responses or 3
end
local function newBoss(run,s,id,title)
    run.ended=nil
    local previous=run.bosses[#run.bosses]
    if previous then previous.closed=previous.closed or now() end
    local b={id=id,name=title,at=now(),drops={},players={}}
    for name,m in pairs(s.roster) do b.players[name]=m.class or "UNKNOWN" end
    run.bosses[#run.bosses+1]=b
    return b
end
local function kill(id,title)
    if not F.readable(title) or not F.readable(id) or not title then return end
    local run=L.resolve(true)
    if not run then return end
    local last=run.bosses[#run.bosses]
    if last and not last.closed and now()-last.at<30 and (last.id==id or last.name==title or last.inferred) then
        last.id,last.name,last.inferred=id,title,nil
        F.refresh()
        return
    end
    local boss=newBoss(run,F,id,title)
    L.bindings={}
    if not F.preview then L.select(run,boss) L.closeVote() end
    if RequestRaidInfo then RequestRaidInfo() end
    F.refresh()
end

local loading={}
local function addDrop(b,s,id,copy)
    if not copy then
        copy=1
        for _,other in ipairs(b.drops) do
            if other.id==id then copy=math.max(copy+1,(other.copy or 0)+1) end
        end
    end
    local d={id=id,copy=copy,at=now(),rows={},log={},index=#b.drops+1}
    for name,m in pairs(s.roster) do d.rows[name]=snapshot(s,name,m.class,id) end
    b.drops[d.index]=d
    -- Recheck local class restrictions once the client has the complete item.
    if s==F and Item and not C_Item.GetItemInfo(id) and not tokens[id] then
        loading[d]=true
        Item:CreateFromItemID(id):ContinueOnItemLoad(function()
            loading[d]=nil
            local row=d.rows[F.name]
            if not row or b.closed or d.winner or row.reported then return end
            local updated=snapshot(F,F.name,row.class,id)
            d.rows[F.name]=updated
            if d.started and L.live(b) then
                if updated.auto then L.sendVotes(b,false) else L.present(b,{d}) end
            end
            F.refresh()
        end)
    end
    return d
end
function L.inspect(name,equip)
    local b=L.run and L.run.bosses[#L.run.bosses]
    if not b or b.closed then return end
    for _,d in ipairs(b.drops) do
        local r=d.rows[name]
        if r and not r.reported and not d.winner then r.gear=gear(r.slot,equip) end
    end
end
function L.live(b)
    local run=L.run
    if F.preview then run=F.preview.run end
    return b and not b.closed and run and b==run.bosses[#run.bosses] and not run.ended
        and (F.preview~=nil or (F.raiding() and not run.simulated and (not run.expires or now()<run.expires)))
end
function L.inspectActive()
    local b=L.run and L.run.bosses[#L.run.bosses]
    return not F.preview and L.live(b) and #b.drops>0
end
function L.leader(b)
    if not L.live(b) then return false end
    if F.preview then return not F.preview.asRaider end
    return UnitIsGroupLeader("player")
end
function L.canConfigure()
    if F.preview then return not F.preview.asRaider end
    return F.raiding() and UnitIsGroupLeader("player")
end
function L.enabled(mask,n)
    if n==1 or n==4 then return true end
    return (n==2 and mask%2==1) or (n==3 and mask>=2)
end
function L.toggleResponse(i)
    if not L.canConfigure() or (i~=2 and i~=3) then return end
    local flag=i==2 and 1 or 2
    local mask=L.options.responses
    L.options.responses=mask+(L.enabled(mask,i) and -flag or flag)
    F.refresh()
end
function L.canStart(b,d)
    return L.leader(b) and d and b.drops[d.index]==d and not d.started and not d.winner
        and not (L.pending and L.pending.drop==d)
end
function L.canAnswer(b,d)
    if not L.live(b) or not d or loading[d] or b.drops[d.index]~=d or not d.started or d.winner then return false end
    local r=d.rows[(F.preview or F).name]
    return r and not r.auto
end
-- A single answer including its note must fit one raid chat message.
L.noteBytes=150
function L.cleanNote(value)
    if not F.readable(value) or type(value)~="string" then return end
    local note=value:gsub("%c"," "):gsub("|","/"):match("^%s*(.-)%s*$")
    if #note>L.noteBytes then
        local stop=L.noteBytes+1
        while stop>1 and note:byte(stop)>=128 and note:byte(stop)<192 do stop=stop-1 end
        note=note:sub(1,stop-1)
    end
    if note~="" then return note end
end
local function record(d,name,answer,auto,p,g,note)
    local r=d.rows[name]
    if not r or not d.started or d.winner or not L.enabled(d.rules,answer) or (answer==1 and not p) then return end
    note=not auto and L.cleanNote(note) or nil
    -- Votes carry no reward: it comes from the voter's synced wishlist.
    if F.questHead[d.id] then
        local own=(F.preview or F).db[name]
        r.reward=own and F.partner(own.wishlist,d.id) or r.reward
    end
    if r.reported and r.answer==answer and r.auto==auto and r.p==p and r.note==note
        and r.gear[1]==g[1] and r.gear[2]==g[2] then return end
    r.answer,r.auto,r.p,r.gear,r.reported,r.updated=answer,auto,p,g,true,now()
    r.note=note
    d.log[#d.log+1]={at=now(),player=name,answer=answer,auto=auto,p=p,gear=g,note=note}
end
function L.vote(b,d,n,note)
    local s=F.preview or F
    if not L.canAnswer(b,d) then return end
    local row=snapshot(s,s.name,d.rows[s.name].class,d.id)
    if row.auto or n<1 or n>4 or (n==1 and not row.p) or not L.enabled(d.rules,n) then return end
    record(d,s.name,n,false,row.p,row.gear,note)
    if s==F then L.sendVotes(b,false) end
    return true
end
function L.roll(b,d)
    if not L.leader(b) or not d or b.drops[d.index]~=d or d.winner or not d.started or d.rolled then return end
    for _,r in pairs(d.rows) do r.roll=math.random(1,100) end
    d.rolled,d.roller=now(),(F.preview or F).name
    if not F.preview then L.sendRoll(b,d,false) end
    F.refresh()
end

-- IDs plus occurrence numbers distinguish duplicate drops, even after a slot clears.
local function findDrop(b,id,n,openOnly)
    local seen=0
    for _,d in ipairs(b.drops) do
        if d.id==id and (not openOnly or not d.winner) then
            seen=seen+1
            if (openOnly and seen or d.copy or seen)==n then return d end
        end
    end
end
local function numberOf(b,d)
    if d.copy then return d.copy end
    local n=0
    for _,v in ipairs(b.drops) do
        if v.id==d.id then n=n+1 end
        if v==d then return n end
    end
end
local function publish(b,drops,mask,leader)
    local opened={}
    for _,d in ipairs(drops) do
        if not d.started and not d.winner then
            d.started,d.rules,d.startedBy=now(),mask,leader
            opened[#opened+1]=d
        end
    end
    if #opened>0 then
        if F.preview and F.dev and F.dev.onPublish then F.dev.onPublish(b,opened,mask) end
        L.present(b,opened)
        if not F.preview then L.sendVotes(b,false) end
        F.refresh()
    end
end
-- Lets the optional Dev module answer for simulated raiders.
function L.recordSimVote(d,name,answer,p,g,note) record(d,name,answer,false,p,g,note) end
local function source(slot)
    if not GetLootSourceInfo then return end
    local guid=GetLootSourceInfo(slot)
    if F.readable(guid) then return guid end
end
local function itemAt(i)
    local link=GetLootSlotLink(i)
    return F.readable(link) and link and tonumber(link:match("item:(%d+)"))
end
function L.track(id)
    if not id or type(id)~="number" or id<=0 or id>=16777216 then return false end
    if F.index[id] then return true end
    local _,_,_,loc,_,kind=C_Item.GetItemInfoInstant(id)
    return loc and loc~="" and (kind==2 or kind==4)
end
local function collect(ids,slots,stamp,copies,mask,sender)
    if not ids[1] or (not stamp and not UnitIsGroupLeader("player")) then return end
    local run=L.resolve(true)
    if not run then return end
    if F.preview then F.exitPreview() end
    local b=run.bosses[#run.bosses]
    local title=sources[ids[1]]
    if stamp then
        for _,past in ipairs(run.bosses) do
            if past.closed and past.wire==stamp then return end
        end
        if b and not b.inferred and stamp<b.at-60 then return end
    end
    if not b or b.closed or (stamp and b.wire and stamp>b.wire) or (not stamp and b.inferred and title and title~="" and title~=b.name) then
        b=newBoss(run,F,0,title and title~="" and title or "Current loot")
        b.inferred=true
        if RequestRaidInfo then RequestRaidInfo() end
    end
    if stamp and b.wire and b.wire~=stamp then return end
    local fresh,seen,requested={},{},{}
    -- A reopened corpse can still list a just-awarded slot. Only switch to
    -- numbering the remaining copies after the awarded slots disappear.
    local counts,remaining={},{}
    for _,id in ipairs(ids) do counts[id]=(counts[id] or 0)+1 end
    for _,d in ipairs(b.drops) do
        if not d.winner then remaining[d.id]=(remaining[d.id] or 0)+1 end
    end
    for i,id in ipairs(ids) do
        seen[id]=(seen[id] or 0)+1
        local copy=copies and copies[i]
        local compact=not stamp and counts[id]<=(remaining[id] or 0)
        local d=findDrop(b,id,copy or seen[id],compact)
        if not d then
            d=addDrop(b,F,id,copy)
            fresh[#fresh+1]=d
        end
        requested[#requested+1]=d
        if slots and not d.winner then L.bindings[d]={slot=slots[i],source=source(slots[i])} end
    end
    b.wire=stamp or b.wire or b.at
    if #fresh>0 then
        L.select(run,b,fresh[1])
        if not stamp then
            F.queueInspect()
            L.offer(b)
        end
    elseif slots and L.leader(b) then F.queueInspect() end
    if stamp then publish(b,requested,mask,sender) end
    F.refresh()
    return b
end
local function opened()
    L.bindings={}
    local ids,slots={},{}
    for i=1,GetNumLootItems() do
        local id=itemAt(i)
        if L.track(id) then
            ids[#ids+1],slots[#slots+1]=id,i
        end
    end
    collect(ids,slots)
end

local function master()
    if not GiveMasterLoot or not GetMasterLootCandidate then return false end
    if IsMasterLooter then
        local ok,masterLoot=pcall(IsMasterLooter)
        if ok and F.readable(masterLoot) then return masterLoot end
    end
    if not C_PartyInfo or not C_PartyInfo.GetLootMethod then return false end
    local method,party,raid=C_PartyInfo.GetLootMethod()
    local masterMethod=Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter
    return (method=="master" or (masterMethod and method==masterMethod))
        and (party==0 or (raid and raid>0 and UnitIsUnit("player","raid"..raid)))
end
function L.candidate(b,d,name)
    if not L.leader(b) or not d or b.drops[d.index]~=d or d.winner or (not F.preview and L.pending) then return end
    if not name or not d.rows[name] then return nil,"Select a player" end
    if F.preview then return true end
    if not master() then return nil,"Requires Master Looter" end
    local ref=L.bindings[d]
    if not ref or itemAt(ref.slot)~=d.id or source(ref.slot)~=ref.source then return nil,"Open the boss loot" end
    for i=1,GetNumGroupMembers() do
        local ok,target=pcall(GetMasterLootCandidate,ref.slot,i)
        if not ok then return nil,"Loot candidates unavailable" end
        if F.readable(target) and target==name then return i end
    end
    return nil,"Not a loot candidate"
end
local function award(d,name)
    d.winner,d.awarded=name,now()
    d.log[#d.log+1]={at=now(),winner=name}
    L.bindings[d]=nil
    if L.pending and L.pending.drop==d then L.pending=nil end
    F.refresh()
end
function L.give(b,d,name)
    local index=L.candidate(b,d,name)
    if not index then return end
    if F.preview then
        F.preview.awards[d.id]=name
        award(d,name)
        F.recordLoot(F.preview,name,d.id)
        return
    end
    local pending={drop=d,name=name}
    L.pending=pending
    d.log[#d.log+1]={at=now(),requestedBy=F.name,target=name}
    local ok=pcall(GiveMasterLoot,L.bindings[d].slot,index)
    if not ok then L.pending=nil F.say("The client blocked Master Loot.") end
    C_Timer.After(8,function()
        if L.pending==pending then L.pending=nil F.say("No loot receipt. Verify the recipient.") F.refresh() end
    end)
    F.refresh()
end
function L.received(name,id)
    local b=L.run and L.run.bosses[#L.run.bosses]
    if not b or b.closed then return end
    local d=findDrop(b,id,1,true)
    if L.pending and L.pending.drop.id==id and L.pending.name==name then d=L.pending.drop end
    if not d and L.track(id) and F.roster[name] and not findDrop(b,id,1) and now()-b.at<900 then
        d=addDrop(b,F,id)
        if L.boss==b and not L.drop then L.select(L.run,b,d) end
    end
    if not d or not d.rows[name] then return end
    for _,v in ipairs(b.drops) do
        if v.id==id and v.winner==name and now()-v.awarded<=2 and not (L.pending and L.pending.drop==d) then return end
    end
    award(d,name)
    F.guild.finish(b,false)
end

-- Raid wire protocol. Only the leader can publish a batch or roll results.
local function send(packet,label,manual,onCommit)
    if F.preview or not F.raiding() then return end
    if #packet>245 then F.say("Loot packet too large.") return end
    if manual then F.lootDraft(packet,label,onCommit)
    elseif not F.locked() then F.raidPacket(packet) end
end
-- Publish only selected copies. No other item IDs leave the leader's client.
function L.start(b,selected)
    if not L.leader(b) then return end
    local mask=L.options.responses
    local drops,parts={},{}
    for _,d in ipairs(b.drops) do
        if (not selected or d==selected) and L.canStart(b,d) then
            drops[#drops+1]=d
            parts[#parts+1]=F.encode(d.id,4)..F.encode(numberOf(b,d),1)
        end
    end
    if #drops==0 then return end
    b.wire=b.wire or b.at
    local function commit()
        for _,d in ipairs(drops) do
            if not L.canStart(b,d) then return false end
        end
        publish(b,drops,mask,(F.preview or F).name)
        return true
    end
    if F.preview then return commit() end
    local packet="P:"..b.wire..":"..mask..table.concat(parts)
    if #packet>245 then F.say("Too many drops. Start individual items.") return end
    if F.locked() then
        send(packet,"start vote",true,commit)
    else
        send(packet,"start vote",false)
        commit()
    end
end
local function rosterKey(d)
    local names,code={},0
    for name in pairs(d.rows) do names[#names+1]=name end
    table.sort(names)
    local str=table.concat(names,":")
    for i=1,#str do code=(code*31+str:byte(i))%1000000007 end
    return names,code
end
function L.sendRoll(b,d,manual)
    if not L.leader(b) or F.preview or not d.rolled then return end
    local names,code=rosterKey(d)
    local rolls={}
    for i,name in ipairs(names) do rolls[i]=("%02d"):format(d.rows[name].roll%100) end
    send(table.concat({"R",b.wire or b.at,d.id,numberOf(b,d),code,table.concat(rolls)},":"),"rolls",manual)
end
-- Encode UTF-8 bytes with the wishlist alphabet so chat cannot expand markup,
-- replace player macros or change the length of a note.
local function packNote(note)
    local parts={}
    for i=1,#note,3 do
        local a,b,c=note:byte(i,i+2)
        local group=F.encode(a*65536+(b or 0)*256+(c or 0),4)
        parts[#parts+1]=group:sub(1,math.min(4,#note-i+2))
    end
    return table.concat(parts)
end
local function unpackNote(data)
    local parts={}
    for i=1,#data,4 do
        local group=data:sub(i,i+3)
        local n=F.decode(group.."000",1,4)
        parts[#parts+1]=string.char(math.floor(n/65536),math.floor(n/256)%256,n%256):sub(1,#group-1)
    end
    return table.concat(parts)
end
local function votePackets(b)
    local packets,notes={},false
    for _,d in ipairs(b.drops) do
        local r=d.rows[F.name]
        if d.started and r and r.answer and r.note and not d.winner then notes=true break end
    end
    local header=(notes and "N:" or "V:")..b.wire..":"
    local packet=header
    for _,d in ipairs(b.drops) do
        local r=d.rows[F.name]
        if d.started and r and r.answer and not d.winner then
            local part=F.encode(d.id,4)..F.encode(numberOf(b,d),1)
                ..F.encode((r.auto and 5 or r.answer)*4+(r.p or 0),1)
                ..F.encode(r.gear[1],4)..F.encode(r.gear[2],4)
            if notes then
                local data=packNote(r.note or "")
                part=part..F.encode(#data,2)..data
            end
            if #packet+#part>245 then
                packets[#packets+1]=packet
                packet=header
            end
            packet=packet..part
        end
    end
    if packet~=header then packets[#packets+1]=packet end
    return packets
end
local batch
function L.answerBatch(b)
    local packets=votePackets(b)
    local key=table.concat(packets,";")
    if not batch or batch.key~=key then batch={key=key,packets=packets,page=1} end
    return batch
end
function L.sendVotes(b,manual)
    if not L.live(b) or F.preview then return end
    if not b.wire then
        if manual then F.say("Waiting for the raid leader to share drops.") end
        return
    end
    if not manual then
        if not F.locked() then
            for _,packet in ipairs(votePackets(b)) do send(packet,"answers",false) end
        end
        return
    end
    local current=L.answerBatch(b)
    local page,total=current.page,#current.packets
    if total==0 then return end
    local label=total>1 and F.T("answers %d/%d"):format(page,total) or "answers"
    send(current.packets[page],label,true,function()
        current.page=page%total+1
        F.refresh()
    end)
end

function L.receive(sender,packet)
    local member=F.roster[sender]
    if sender==F.name or not F.raiding() or not member or #packet>245 then return end
    local kind,stamp,body=packet:match("^([PVRN]):(%d+):(.+)$")
    stamp=tonumber(stamp)
    if not stamp or stamp>now()+60 or stamp<now()-43200 then return end
    local leader=UnitIsGroupLeader(member.unit)
    if kind=="P" then
        if not leader or not body:match("^[0-3][%w_%-]+$") or (#body-1)%5~=0 then return end
        local ids,copies={},{}
        for pos=2,#body,5 do
            local id,n=F.decode(body,pos,4),F.decode(body,pos+4,1)
            if not L.track(id) or n<1 then return end
            ids[#ids+1],copies[#copies+1]=id,n
        end
        return collect(ids,nil,stamp,copies,tonumber(body:sub(1,1)),sender)
    end
    local b=L.run and L.run.bosses[#L.run.bosses]
    if not b or b.closed or b.wire~=stamp then return end
    if kind=="R" and leader then
        local id,n,key,rolls=body:match("^(%d+):(%d+):(%d+):(%d+)$")
        if not id then return end
        local d=findDrop(b,tonumber(id),tonumber(n))
        if not d or not d.started or d.rolled then return end
        local names,code=rosterKey(d)
        if code~=tonumber(key) or #rolls~=#names*2 then return end
        for i,name in ipairs(names) do
            local roll=tonumber(rolls:sub(i*2-1,i*2))
            d.rows[name].roll=roll==0 and 100 or roll
        end
        d.rolled,d.roller=now(),sender
    elseif kind=="V" or kind=="N" then
        if body:find("[^%w_%-]") then return end
        local pos,entries=1,{}
        while pos<=#body do
            if pos+13>#body then return end
            local start=pos
            pos=pos+14
            local note
            if kind=="N" then
                if pos+1>#body then return end
                local size=F.decode(body,pos,2)
                pos=pos+2
                if size>200 or size%4==1 or pos+size-1>#body then return end
                note=unpackNote(body:sub(pos,pos+size-1))
                pos=pos+size
            end
            entries[#entries+1]={pos=start,note=note}
        end
        for _,entry in ipairs(entries) do
            local pos=entry.pos
            local id,n,code=F.decode(body,pos,4),F.decode(body,pos+4,1),F.decode(body,pos+5,1)
            local a,p=math.floor(code/4),code%4
            local d=findDrop(b,id,n)
            if d and d.rows[sender] and a>=1 and a<=5 then
                local auto=a==5 or (tokens[id] and L.unusable(id,d.rows[sender].class)) or false
                local g={F.decode(body,pos+6,4),F.decode(body,pos+10,4)}
                record(d,sender,auto and 4 or a,auto,p>0 and p or nil,g,entry.note)
            end
        end
    end
    F.refresh()
end

function L.simulate(s,simulation)
    s.run=simulation or {raid="Simulation",bosses={},started=now(),simulated=true}
    local b=newBoss(s.run,s,0,s.boss.name)
    for _,id in ipairs(s.items) do addDrop(b,s,id) end
    L.select(s.run,b,b.drops[1])
    L.offer(b)
end
local function update()
    L.resolve(false)
    if L.run and L.run.awaitingID and L.run.lockID then F.guild.recordRun(L.run) end
    F.refresh()
end
local rolls={}
local function startRoll(roll)
    if not GetLootRollItemLink or not F.readable(roll) or rolls[roll] then return end
    local link=GetLootRollItemLink(roll)
    local id=F.readable(link) and link and tonumber(link:match("item:(%d+)"))
    if not L.track(id) then return end
    local last=L.run and L.run.bosses[#L.run.bosses]
    local ids={id}
    for _,v in pairs(rolls) do
        if v.boss==last and v.id==id then ids[#ids+1]=id end
    end
    rolls[roll]={id=id,boss=collect(ids)}
end
L.events={
    PLAYER_ENTERING_WORLD=function()
        update()
        if instance() and RequestRaidInfo then RequestRaidInfo() end
    end,
    GROUP_ROSTER_UPDATE=function() if not F.raiding() then detach() end end,
    UPDATE_INSTANCE_INFO=update, ZONE_CHANGED_NEW_AREA=update,
    BOSS_KILL=kill,
    ENCOUNTER_END=function(id,name,_,_,success)
        if F.readable(success) and success==1 then kill(id,name) end
    end,
    LOOT_OPENED=opened, START_LOOT_ROLL=startRoll,
    LOOT_CLOSED=function() L.bindings={} F.refresh() end,
    LOOT_SLOT_CLEARED=function(slot)
        if not F.readable(slot) then return end
        for d,ref in pairs(L.bindings) do if ref.slot==slot then L.bindings[d]=nil end end
        F.refresh()
    end,
}
