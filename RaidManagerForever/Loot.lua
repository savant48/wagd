local _, F = ...
local L = {bindings={}, labels={"Need","Upgrade","Offspec","Pass"}}
F.Loot = L
local now = GetServerTime
function F.instanceGroup()
    return LE_PARTY_CATEGORY_INSTANCE~=nil and not not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
end
function F.battleground()
    local _,kind=IsInInstance()
    return kind=="pvp" or kind=="arena"
end
-- A home raid or a matchmade instance group.
function F.raiding() return IsInRaid() or F.instanceGroup() end
local tokens, sources, listed, home = {}, {}, {}, {}
for _,ids in pairs(F.tierTokens) do
    for slot,id in ipairs(ids) do tokens[id] = F.tierSlots[slot] end
end
for _,raid in ipairs(F.raids) do
    home[raid.name]={}
    for _,boss in ipairs(raid.bosses) do
        listed[boss.name],home[raid.name][boss.name]=true,true
        for _,id in ipairs(boss.items) do
            if not sources[id] then sources[id] = boss.name
            elseif sources[id] ~= boss.name then sources[id] = "" end
        end
    end
end

-- The boss all of these items belong to, if they agree on one.
local function owner(ids)
    local title
    for _,id in ipairs(ids) do
        local name=sources[id]
        if name and name~="" then
            if title and title~=name then return end
            title=name
        end
    end
    return title
end
-- Loot of a boss this client did not see die must not go to another one. Trash has no kill
-- of its own and stays with the boss before it.
local function foreign(run,boss,title)
    local here=home[run.raid]
    return title~=nil and title~="Trash" and here~=nil and here[title]~=nil and here[boss.name]~=nil and boss.name~=title
end

local armor = {MAGE=1,PRIEST=1,WARLOCK=1,DRUID=2,ROGUE=2,HUNTER=3,SHAMAN=3,PALADIN=4,WARRIOR=4}
local weapons = {
    MAGE={7,10,15,19}, PRIEST={4,10,15,19}, WARLOCK={7,10,15,19},
    DRUID={4,5,6,10,13,15}, ROGUE={2,3,4,7,13,15,16,18},
    HUNTER={0,1,2,3,6,7,8,10,13,15,18}, SHAMAN={0,1,4,5,10,13,15},
    PALADIN={0,1,4,5,6,7,8}, WARRIOR={0,1,2,3,4,5,6,7,8,10,13,15,16,18},
}
-- Bags, recipes and mounts: everybody may need them, wishlist priority plays no part.
function L.free(id)
    local _,_,_,_,_,kind,sub = C_Item.GetItemInfoInstant(id)
    return kind==1 or kind==9 or (kind==15 and sub==5)
end
function L.unusable(id,class,self)
    if L.free(id) then return false end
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
    return {name=name,class=class,p=not L.free(id) and wish and wish.p or nil,slot=slot,gear=gear(slot,equip),
        auto=auto,answer=auto and 4 or nil,updated=now(),reward=reward}
end
-- The highest wish priority among those who still need the drop, nil for nobody.
-- Auto Pass cannot use it, and an owner does not need it; the one who got this
-- very drop stays counted, so giving it out does not change the colour.
function L.need(drop)
    local best
    for name,row in pairs(drop.rows or {}) do
        if row.p and not row.auto and (not best or row.p<best)
            and (name==drop.winner or not F.owned.has(F.preview or F,name,drop.id)) then best=row.p end
    end
    return best
end
function L.total(row) return row.roll and row.roll+(row.bonus or 0) end
-- The highest answer that competes for the drop: 1 Need, 2 Upgrade, 3 Offspec.
function L.top(drop)
    local top
    for _,r in pairs(drop.rows) do
        if r.answer and r.answer<4 and not r.auto and (not top or r.answer<top) then top=r.answer end
    end
    return top
end
-- Whose bonus the roll of a drop touches: the highest answer and, within it, the best
-- wishlist priority. Nobody else can win the item, so they keep points and penalties.
function L.competes(drop,row)
    if not row.answer or row.auto or row.answer~=L.top(drop) then return false end
    for _,r in pairs(drop.rows) do
        if r.answer==row.answer and not r.auto and (r.p or 4)<(row.p or 4) then return false end
    end
    return true
end
function L.rows(drop)
    local rows = {}
    for _,row in pairs(drop.rows) do rows[#rows+1]=row end
    table.sort(rows,function(a,b)
        if a.answer~=b.answer then return (a.answer or 5)<(b.answer or 5) end
        if a.p~=b.p then return (a.p or 4)<(b.p or 4) end
        -- While players roll themselves, who has not rolled yet is below any total, even a negative one.
        local none=drop.calling and -math.huge or 0
        local x,y=L.total(a) or none,L.total(b) or none
        if x~=y then return x>y end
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
-- Out of the raid the loot only pauses: the same lockout goes on within an hour.
-- over: the lockout itself is gone.
local PAUSE,NIGHT=3600,43200
-- Starts pressed in combat while chat is shut.
local waiting={}
-- The catalog name of a raid: by its map, else by the name ("The Barrow Deeps" in the game).
function L.raidName(name,map)
    if F.raidMaps[map] then return F.raidMaps[map] end
    if type(name)~="string" then return name end
    local plain=name:lower():gsub("^the%s+","")
    for _,raid in ipairs(F.raids) do
        if raid.name:lower():gsub("^the%s+","")==plain then return raid.name end
    end
    return name
end
local function closeAll(run)
    for _,b in ipairs(run.bosses) do b.closed=b.closed or now() end
end
local function detach(over)
    local run=L.run
    if run then
        run.left=run.left or now()
        if over then run.ended=now() closeAll(run) end
    end
    L.run,L.bindings,L.pending=nil,{},nil
    waiting={}
    if not F.preview then L.closeVote() end
end
local function comeBack(run)
    local last=run.bosses[#run.bosses]
    if run.left and now()-run.left>PAUSE or last and now()-last.at>NIGHT then closeAll(run) end
    run.left,run.loggedOut=nil,nil
end
local function hasOpen(b)
    for _,d in ipairs(b.drops) do if not d.winner then return true end end
    return false
end
-- One kill recorded twice: before and after the lockout ID was known.
local function sameKill(a,b)
    return a.name==b.name and (a.inferred or b.inferred or math.abs(a.at-b.at)<=120)
end
L.sameKill=sameKill
-- How far apart two reports of one receipt can be.
local SAME=60
-- A trade or a correction: the later record took the place of the earlier recipient.
local function replaced(later,winner)
    for _,e in ipairs(later.log or {}) do
        if e.winner and (e.by or e.from==winner) then return true end
    end
    return false
end
-- The recipient has this receipt on another copy already, or passed it on from there.
local function placed(drops,lost)
    for _,d in ipairs(drops) do
        if d.id==lost.id then
            for _,e in ipairs(d.log or {}) do if e.from==lost.winner then return true end end
            if d.winner==lost.winner then
                if math.abs((d.awarded or 0)-lost.awarded)<=SAME then return true end
                for _,e in ipairs(d.log or {}) do if e.by and e.winner==lost.winner then return true end end
            end
        end
    end
    return false
end
-- How many copies a record holds for this receipt.
local function receipts(drops,like)
    local n=0
    for _,d in ipairs(drops) do
        if d.id==like.id and d.winner==like.winner and math.abs((d.awarded or 0)-(like.awarded or 0))<=SAME then n=n+1 end
    end
    return n
end
-- Takes from b what a lacks. Two who got the same copy on their own, not by a trade or a
-- correction, got two copies: the earlier one moves to a free copy, when there is one.
function L.mergeKill(a,b)
    local displaced,had={},{}
    for _,v in ipairs(a.drops) do had[#had+1]={id=v.id,winner=v.winner,awarded=v.awarded} end
    for name,class in pairs(b.players or {}) do a.players[name]=a.players[name] or class end
    for _,d in ipairs(b.drops) do
        local own
        for _,v in ipairs(a.drops) do if v.id==d.id and (v.copy or 1)==(d.copy or 1) then own=v break end end
        if not own then
            a.drops[#a.drops+1]=d
            d.index=#a.drops
        -- The two may number copies apart: a receipt a has on another copy is not a second one.
        elseif d.winner and (own.winner==d.winner or receipts(had,d)<receipts(b.drops,d)) then
            local newer=not own.winner or (d.awarded or 0)>(own.awarded or 0)
            if own.winner and own.winner~=d.winner then
                local first,later=own,d
                if not newer then first,later=d,own end
                if not replaced(later,first.winner) then
                    displaced[#displaced+1]={id=first.id,winner=first.winner,awarded=first.awarded or 0,
                        row=first.rows and first.rows[first.winner]}
                end
            end
            if newer then
                local index=own.index
                for k,v in pairs(d) do own[k]=v end
                own.index=index
            end
        end
    end
    -- After every recipient of b is in place: a copy that looked free may be taken by now.
    for _,lost in ipairs(displaced) do
        if not placed(a.drops,lost) then
            for _,d in ipairs(a.drops) do
                if d.id==lost.id and not d.winner then
                    d.winner,d.awarded=lost.winner,lost.awarded
                    d.log=d.log or {}
                    d.log[#d.log+1]={at=lost.awarded,winner=lost.winner}
                    d.rows[lost.winner]=d.rows[lost.winner] or lost.row
                    break
                end
            end
        end
    end
    if a.inferred and not b.inferred then a.id,a.at,a.inferred=b.id,b.at,nil end
    a.distributed,a.guildKey=a.distributed or b.distributed,a.guildKey or b.guildKey
    a.wire=a.wire or b.wire
    return a
end
-- A run without an ID joins the saved one of the lockout it turned out to be.
local function settle(run,id,expires)
    local key=run.base..id
    if run.key~=key then
        L.history[run.key]=nil
        local saved=L.history[key]
        if saved and saved~=run then
            for _,b in ipairs(run.bosses) do
                local twin
                for _,v in ipairs(saved.bosses) do if sameKill(v,b) then twin=v break end end
                if twin then
                    L.mergeKill(twin,b)
                    twin.closed=twin.closed and b.closed
                    if L.boss==b then L.boss=twin end
                else saved.bosses[#saved.bosses+1]=b end
            end
            table.sort(saved.bosses,function(a,b) return a.at<b.at end)
            for name,value in pairs(run.bonus or {}) do
                saved.bonus=saved.bonus or {}
                saved.bonus[name]=(saved.bonus[name] or 0)+value
            end
            if L.view==run then L.view=saved end
            saved.awaitingID=saved.awaitingID or run.awaitingID
            saved.unsent=saved.unsent or run.unsent
            run=saved
        end
    end
    run.key,run.lockID,run.expires=key,id,expires
    L.history[key]=run
    return run
end
function L.resolve(create)
    local raid,map,diff=instance()
    if not raid or not F.raiding() then detach() return end
    local base=raid.."/"..map.."/"..diff.."/"
    local id,expires=lockout(raid,map,diff)
    local run=L.run
    if run and (run.base~=base or (run.expires and run.expires<=now()) or
        (id and run.lockID and id~=run.lockID)) then detach(run.base==base) run=nil end
    local key=id and base..id
    if not run and key then run=L.history[key] end
    if not run then
        for _,r in pairs(L.history) do
            if r.base==base and not r.ended and not r.lockID and now()-r.started<NIGHT then run=r end
        end
    end
    if not run and create then
        local pending=base.."pending-"..now()
        while L.history[pending] do pending=pending.."+" end
        run={raid=L.raidName(raid,map),base=base,map=map,difficulty=diff,started=now(),bosses={},key=pending}
        L.history[run.key]=run
    end
    if run and id then run=settle(run,id,expires) end
    local back=run and not L.run
    L.run=run
    if back then
        comeBack(run)
        if not F.preview then L.resume() end
    end
    return run
end
-- The raid left before the game told its ID: the list of lockouts still has it.
local function settleLeft()
    local waiting={}
    for _,run in pairs(L.history) do
        if run~=L.run and not run.lockID and not run.ended and now()-run.started<NIGHT then waiting[#waiting+1]=run end
    end
    for _,run in ipairs(waiting) do
        local id,expires=lockout(run.raid,run.map,run.difficulty)
        if id then
            run=settle(run,id,expires)
            if run.awaitingID then F.guild.recordRun(run) end
        end
    end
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
        if not event.map and L.raidName(run.raid,run.map)~=L.raidName(event.raid) then return false end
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
-- For the debug log: "18814#1" is the first copy of that item.
local function tag(d) return d.id.."#"..(d.copy or d.index or "?") end
local function newBoss(run,s,id,title)
    F.log("LOOT","boss",title,id)
    run.ended=nil
    local previous=run.bosses[#run.bosses]
    -- What is still to be given stays open next to the new boss.
    if previous and not hasOpen(previous) then previous.closed=previous.closed or now() end
    local b={id=id,name=title,at=now(),drops={},players={}}
    for name,m in pairs(s.roster) do b.players[name]=m.class or "UNKNOWN" end
    run.bosses[#run.bosses+1]=b
    return b
end
local function kill(id,title)
    if not F.readable(title) or not F.readable(id) or not title then return end
    title=F.encounters[id] or title
    local run=L.resolve(true)
    if not run then return end
    local last=run.bosses[#run.bosses]
    if last and not last.closed and now()-last.at<30 and (last.id==id or last.name==title or last.inferred) then
        last.id,last.name,last.inferred=id,title,nil
        F.refresh()
        return
    end
    -- A boss dies once per raid lock: a repeated event, however late, changes nothing.
    -- Until the lock has its ID only the same outing is certain.
    for _,boss in ipairs(run.bosses) do
        if (boss.id==id or boss.name==title) and (run.lockID or now()-boss.at<6*3600) then return end
    end
    local boss=newBoss(run,F,id,title)
    L.bindings={}
    if not F.preview then L.select(run,boss) L.closeVote() end
    F.guild.finish(boss)
    if RequestRaidInfo then RequestRaidInfo() end
    -- What the raid wears now is what it wore at this kill.
    F.queueInspect()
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
    F.log("LOOT","drop",tag(d),b.name)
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
-- How long after a kill the raid is still inspected for what it wore there.
local KILL_GEAR=300
-- The kill the raid is being inspected for, if it is recent enough.
function L.inspectSince()
    local b=L.run and L.run.bosses[#L.run.bosses]
    if not F.preview and b and F.raiding() and now()-b.at<KILL_GEAR then return b.at end
end
-- The first look at a player after the kill stays: later changes of gear are not
-- what was worn there. A player not reached before the award is still filled in.
local upload
function L.inspect(name,equip)
    local run=L.run
    if not run then return end
    local changed
    for i,b in ipairs(run.bosses) do
        if now()-b.at<KILL_GEAR or i==#run.bosses and not b.closed then
            for _,d in ipairs(b.drops) do
                local r=d.rows[name]
                if r and not r.reported and not r.seen then
                    local g=gear(r.slot,equip)
                    -- The winner may wear the item already.
                    if (g[1]>0 or g[2]>0) and not (d.winner==name and (g[1]==d.id or g[2]==d.id)) then
                        r.gear,r.seen,changed=g,true,b
                    end
                end
            end
        end
    end
    -- The guild may hold the record already: send it again once the round is over.
    if changed and not upload then
        upload=true
        C_Timer.After(30,function()
            upload=nil
            F.guild.finish(changed,run)
        end)
    end
end
function L.live(b)
    local run=L.run
    if F.preview then run=F.preview.run end
    if not b or b.closed or not run or run.ended then return false end
    local listed
    for _,v in ipairs(run.bosses) do if v==b then listed=true break end end
    return listed
        and (F.preview~=nil or (F.raiding() and not run.simulated and (not run.expires or now()<run.expires)))
end
function L.inspectActive()
    local b=L.run and L.run.bosses[#L.run.bosses]
    return not F.preview and (L.live(b) and #b.drops>0 or L.inspectSince()~=nil)
end
-- Master Loot, and who the Master Looter is. nil: the client does not tell the method.
local function method()
    local mine=false
    if IsMasterLooter then
        local ok,is=pcall(IsMasterLooter)
        mine=ok and F.readable(is) and is or false
    end
    if mine then return true,F.name end
    if not C_PartyInfo or not C_PartyInfo.GetLootMethod then return nil end
    local kind,party,raid=C_PartyInfo.GetLootMethod()
    if not F.readable(kind) or kind==nil then return nil end
    if kind~="master" and kind~=(Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter) then return false end
    if F.readable(raid) and raid and raid>0 then return true,F.unitName("raid"..raid) end
    if F.readable(party) and party then return true,party==0 and F.name or F.unitName("party"..party) end
    return true
end
-- Any other loot method leaves the items to the game: only who received them is recorded.
function L.masterLoot() return F.preview~=nil or method()~=false end
-- The Master Looter runs the vote. One without the addon leaves it to the group leader.
function L.distributes()
    if not F.raiding() then return false end
    local is,name=method()
    if is==false then return false end
    if name==F.name then return true end
    return UnitIsGroupLeader("player") and not (name and F.roster[name] and F.guild.usesAddon(name))
end
function L.leader(b)
    if not L.live(b) then return false end
    if F.preview then return not F.preview.asRaider end
    if L.distributes() then return true end
    -- The method changed in the middle of a boss: a vote that runs is seen through.
    if method()==false and UnitIsGroupLeader("player") then
        for _,d in ipairs(b.drops) do if d.started and not d.winner then return true end end
    end
    return false
end
function L.canConfigure()
    if F.preview then return not F.preview.asRaider end
    return F.raiding() and (UnitIsGroupLeader("player") or L.distributes())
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
    return L.leader(b) and L.masterLoot() and d and b.drops[d.index]==d and not d.started and not d.winner
        and not (L.pending and L.pending.drop==d)
end
-- The answers of a drop are closed: it was rolled, or its players roll now.
function L.closed(d) return (d.rolled or d.calling) and true or false end
function L.canAnswer(b,d)
    if not L.live(b) or not d or loading[d] or b.drops[d.index]~=d or not d.started or L.closed(d) or d.winner then return false end
    local r=d.rows[(F.preview or F).name]
    return r and not r.auto
end
-- A single answer including its note must fit one raid chat message.
L.noteBytes=150
function L.cleanNote(value)
    if not F.readable(value) or type(value)~="string" then return end
    -- Spelled out: %c and %s follow the machine's locale, which can count bytes inside
    -- Cyrillic letters as control characters or spaces and break the note.
    local note=value:gsub("[%z\1-\31\127]"," "):gsub("|","/"):match("^ *(.-) *$")
    if #note>L.noteBytes then
        local stop=L.noteBytes+1
        while stop>1 and note:byte(stop)>=128 and note:byte(stop)<192 do stop=stop-1 end
        note=note:sub(1,stop-1)
    end
    if note~="" then return note end
end
-- The bonus goes on one drop at a time: ticking it here takes it off the others.
local function onlyHere(b,d,name)
    local run=(F.preview or L).run
    local bosses={b}
    for _,boss in ipairs(run and run.bosses or {}) do
        if boss~=b then bosses[#bosses+1]=boss end
    end
    for _,boss in ipairs(bosses) do
        for _,other in ipairs(boss.drops) do
            local r=other~=d and not other.rolled and other.rows[name]
            if r and not r.roll then r.use=nil end
        end
    end
end
local function record(d,name,answer,auto,p,g,note,use)
    local r=d.rows[name]
    if L.free(d.id) then p=nil end
    if r and r.answer~=answer then
        local late=not d.started and "vote not started" or L.closed(d) and "already rolled" or d.winner and "already given"
            or not L.enabled(d.rules,answer) and "button is off" or answer==1 and p~=1 and not L.free(d.id) and "not P1"
        F.log("LOOT",late and "answer refused" or "answer",name,tag(d),auto and "auto Pass" or L.labels[answer],late or nil)
    elseif not r then F.log("LOOT","answer refused",name,tag(d),"was not there at the drop") end
    -- The roll closes the answers: bonuses are counted from them once.
    if not r or not d.started or L.closed(d) or d.winner or not L.enabled(d.rules,answer)
        or (answer==1 and p~=1 and not L.free(d.id)) then return end
    note=not auto and L.cleanNote(note) or nil
    use=answer<4 and not auto and use and true or nil
    -- Votes carry no reward: it comes from the voter's synced wishlist.
    if F.questHead[d.id] then
        local own=(F.preview or F).db[name]
        r.reward=own and F.partner(own.wishlist,d.id) or r.reward
    end
    if r.reported and r.answer==answer and r.auto==auto and r.p==p and r.note==note and r.use==use
        and r.gear[1]==g[1] and r.gear[2]==g[2] then return end
    r.answer,r.auto,r.p,r.gear,r.reported,r.updated=answer,auto,p,g,true,now()
    r.note,r.use=note,use
    d.log[#d.log+1]={at=now(),player=name,answer=answer,auto=auto,p=p,gear=g,note=note,use=use}
end
function L.vote(b,d,n,note,use)
    local s=F.preview or F
    if not L.canAnswer(b,d) then F.log("LOOT","my answer refused",d and tag(d),"the vote is not open") return end
    local row=snapshot(s,s.name,d.rows[s.name].class,d.id)
    if row.auto or n<1 or n>4 or (n==1 and row.p~=1 and not L.free(d.id)) or not L.enabled(d.rules,n) then return end
    record(d,s.name,n,false,row.p,row.gear,note,use)
    if use and n<4 then onlyHere(b,d,s.name) end
    if s==F then
        if F.locked() or not b.wire then F.log("LOOT","my answer waits",tag(d),b.wire and "chat locked" or "the leader has not shared the drop") end
        L.sendVotes(b,false)
    end
    return true
end
function L.roll(b,d)
    if not L.leader(b) or not d or b.drops[d.index]~=d or d.winner or not d.started or L.closed(d) then return end
    for _,r in pairs(d.rows) do r.roll=math.random(1,100) end
    F.bonus.apply(b,d)
    d.rolled,d.roller=now(),(F.preview or F).name
    F.log("LOOT","rolled for all",tag(d),d.roller)
    if not F.preview then L.sendRoll(b,d,false) end
    F.refresh()
end
-- Who has the addon, is here and gave no answer: after the roll it is too late for them.
-- The second value: how many of them are in combat.
function L.unanswered(d)
    local n,fighting=0,0
    for name,r in pairs(not F.preview and d.rows or {}) do
        local m=F.roster[name]
        if not r.answer and m and m.unit and UnitIsConnected(m.unit) and F.guild.usesAddon(name) then
            n=n+1
            local busy=UnitAffectingCombat and UnitAffectingCombat(m.unit)
            if F.readable(busy) and busy then fighting=fighting+1 end
        end
    end
    return n,fighting
end
-- The vote opens once more: rolls go, answers stay until changed, spent bonuses return.
function L.canRestart(b,d)
    if not L.leader(b) or not d or b.drops[d.index]~=d or not L.closed(d) or d.winner
        or L.pending and L.pending.drop==d then return false end
    if not F.preview and F.locked() then return false,"The vote can be restarted after combat." end
    if not F.bonus.returnable(b,d) then return false,"Spent bonuses can be returned only by a raid leader of the roster or an officer." end
    return true
end
-- Players roll themselves ------------------------------------------------------
-- The one who distributes opens one drop at a time (d.calling, since when): /roll does not
-- say what it is for. Only that client reads the rolls, from the game's own chat line, and
-- tells the raid the table ("C"). It ends when the item is given (d.winner) or by Restart.
-- mine: this player's own roll, for the button. refused: rolls that do not count, and why.
-- table: when the leader's table was last heard.
local mine,refused,tables=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local function forget(d)
    for _,r in pairs(d.rows) do r.roll,r.bonus=nil,nil end
    d.rolled,d.roller,d.calling,d.caller=nil,nil,nil,nil
    mine[d],refused[d],tables[d]=nil,nil,nil
end
-- Who may roll: those who asked for the item.
function L.wants(r) return r and r.answer and r.answer<4 and not r.auto or false end
-- The drop whose players roll now.
function L.called()
    local run=(F.preview or L).run
    for _,b in ipairs(run and run.bosses or {}) do
        if L.live(b) then
            for _,d in ipairs(b.drops) do if d.calling and not d.winner then return b,d end end
        end
    end
end
-- How many rolled and how many can; who left the raid is not waited for.
function L.rolledCount(d)
    local n,all=0,0
    for name,r in pairs(d.rows) do
        if L.wants(r) and (r.roll or F.preview or F.roster[name]) then
            all=all+1
            if r.roll then n=n+1 end
        end
    end
    return n,all
end
function L.refused(d,name) return refused[d] and refused[d][name] end
-- The second value: why not, for the button. The third goes into its text.
function L.canCall(b,d)
    if not L.leader(b) or not d or b.drops[d.index]~=d or not d.started or L.closed(d) or d.winner
        or L.pending and L.pending.drop==d then return false end
    local _,other=L.called()
    if other then return false,"Rolls for %s are open. Give it out or press Restart there first.",(F.ui.item(other.id)) end
    if select(2,L.rolledCount(d))==0 then return false,"Nobody has asked for this item yet." end
    if not F.preview and F.locked() then return false,"Players can roll after combat: the game hides chat now." end
    return true
end
-- A raid warning needs the lead or an assistant; a Master Looter may have neither.
local function channel()
    if F.instanceGroup() and not IsInRaid(LE_PARTY_CATEGORY_HOME) then return "INSTANCE_CHAT" end
    return (UnitIsGroupLeader("player") or UnitIsGroupAssistant and UnitIsGroupAssistant("player")) and "RAID_WARNING" or "RAID"
end
local function sayCall(d)
    local _,link=C_Item.GetItemInfo(d.id)
    local answers={}
    for i=1,3 do if L.enabled(d.rules,i) then answers[#answers+1]=F.T(L.labels[i]) end end
    C_ChatInfo.SendChatMessage(F.T("Roll for %s: /roll. Counts for answers %s."):format(
        F.readable(link) and link or F.ui.item(d.id),table.concat(answers," / ")),channel())
end
function L.call(b,d)
    if not L.canCall(b,d) then return end
    F.bonus.prepare(d)
    d.calling,d.caller=now(),(F.preview or F).name
    F.log("LOOT","players roll",tag(d),d.caller)
    mine[d],refused[d]=nil,nil
    -- As at a roll: a tick that cannot count comes off, the points are free for another item.
    for _,r in pairs(d.rows) do if not L.competes(d,r) then r.use=nil end end
    if F.preview then
        if F.dev and F.dev.onCall then F.dev.onCall(b,d) end
    else
        sayCall(d)
        L.sendCall(b,d)
    end
    L.present(b,{d})
    F.refresh()
    return true
end
-- What this player can do about the rolls: nil (nothing to roll for), "open", "sent" (on its
-- way to the table), "lost" (the leader's table came without it: roll again), "locked", "done".
function L.rollState(b,d)
    if not d or not d.calling or d.winner or not L.live(b) or b.drops[d.index]~=d then return end
    local r=d.rows[(F.preview or F).name]
    if not L.wants(r) then return end
    if r.roll then return "done" end
    local m=mine[d]
    if m and m.roll and not (tables[d] and tables[d]>m.at+8) then return "sent" end
    if m and not m.roll and GetTime()-m.at<3 then return "sent" end
    if not F.preview and F.locked() then return "locked" end
    return m and m.roll and "lost" or "open"
end
function L.canRoll(b,d)
    local state=L.rollState(b,d)
    return state=="open" or state=="lost"
end
-- The game's own roll, by a click: everybody sees it, and nothing here can make one up.
function L.rollMine(b,d)
    if not L.canRoll(b,d) then return end
    if F.preview then return L.heardRoll(F.preview.name,math.random(1,100),1,100) end
    mine[d]={at=GetTime()}
    RandomRoll(1,100)
    -- The line did not come: the button works again.
    C_Timer.After(3.1,F.refresh)
    F.refresh()
end
-- "%s rolls %d (%d-%d)" in the client's language, whose arguments may be numbered.
local rollFormat,rollPattern,rollOrder
local function parseRoll(msg)
    local format=RANDOM_ROLL_RESULT
    if type(format)~="string" or type(msg)~="string" then return end
    if format~=rollFormat then
        rollFormat,rollOrder=format,{}
        rollPattern="^"..format:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]","%%%0"):gsub("%%%%(%d*)%%?%$?([sd])",function(n,kind)
            rollOrder[#rollOrder+1]=tonumber(n) or #rollOrder+1
            return kind=="s" and "(.+)" or "(%d+)"
        end).."$"
    end
    local found={msg:match(rollPattern)}
    if #found~=4 then return end
    local v={}
    for i,n in ipairs(rollOrder) do v[n]=found[i] end
    if not v[1] or not tonumber(v[2]) or not tonumber(v[3]) or not tonumber(v[4]) then return end
    -- The name may come coloured or as a player link.
    local name=v[1]:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|H.-|h(.-)|h","%1"):gsub("^%[(.*)%]$","%1")
    return F.guild.name(name),tonumber(v[2]),tonumber(v[3]),tonumber(v[4])
end
-- A line with the first name alone still names one player, if nobody else has it.
local function whose(d,name)
    if d.rows[name] or F.roster[name] then return name end
    local found
    for full in pairs(d.rows) do
        if full:sub(1,#name+1)==name.." " then
            if found then return name end
            found=full
        end
    end
    return found or name
end
local telling=setmetatable({},{__mode="k"})
function L.heardRoll(name,roll,low,high)
    local b,d=L.called()
    if not d then return end
    name=whose(d,name)
    local fair=low==1 and high==100 and roll>=1 and roll<=100
    if fair and name==(F.preview or F).name and not (mine[d] and mine[d].roll and L.rollState(b,d)=="sent") then
        mine[d]={at=GetTime(),roll=roll}
    end
    if not F.preview and not L.leader(b) then return F.refresh() end
    local r=d.rows[name]
    if not r then
        F.say(F.T("%s rolled %d for %s, but was not there when it dropped."):format(name,roll,(F.ui.item(d.id))))
        return
    end
    local why=not L.wants(r) and (r.answer and "Rolled %d. Not counted: the answer is Pass." or "Rolled %d. Not counted: no answer for this item.")
        or r.roll and "Rolled again: %d. Only the first roll counts."
        or not fair and "Rolled %d (%d-%d). Only /roll 1-100 counts."
    refused[d]=refused[d] or {}
    F.log("LOOT",why and "roll not counted" or "roll",name,tag(d),roll,not fair and low.."-"..high or nil)
    if why then refused[d][name]={roll=roll,text=F.T(why):format(roll,low,high)}
    else
        refused[d][name]=nil
        r.roll=roll
        -- Points go with the player's own roll: who never rolls keeps them.
        F.bonus.apply(b,d,name)
        if not F.preview and not telling[d] then
            telling[d]=true
            C_Timer.After(1,function() telling[d]=nil L.sendCall(b,d) end)
        end
    end
    F.refresh()
end
local function reopen(b,d,round)
    forget(d)
    d.round=round
    F.log("LOOT","vote restarted",tag(d),"round "..round)
    d.log[#d.log+1]={at=now(),restarted=round}
    L.present(b,{d})
end
function L.restart(b,d)
    if not L.canRestart(b,d) then return end
    F.bonus.giveBack(b,d)
    reopen(b,d,(d.round or 0)+1)
    if not F.preview then L.sayRestart(b,d) end
    F.refresh()
    return true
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
            F.log("LOOT","vote started",tag(d),leader)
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
function L.recordSimVote(d,name,answer,p,g,note,use) record(d,name,answer,false,p,g,note,use) end
local function source(slot)
    if not GetLootSourceInfo then return end
    local guid=GetLootSourceInfo(slot)
    if F.readable(guid) then return guid end
end
local function itemAt(i)
    local link=GetLootSlotLink(i)
    return F.readable(link) and link and tonumber(link:match("item:(%d+)"))
end
local function wearable(id)
    if not id or type(id)~="number" or id<=0 or id>=16777216 then return false end
    if F.index[id] or L.free(id) then return true end
    local _,_,_,loc,_,kind=C_Item.GetItemInfoInstant(id)
    return loc and loc~="" and (kind==2 or kind==4)
end
local colors={["0070dd"]=3,a335ee=4,ff8000=5}
local function quality(id,link)
    link=F.readable(link) and link or ""
    local n=tonumber(link:match("|cnIQ(%d)")) or colors[(link:match("|c%x%x(%x%x%x%x%x%x)") or ""):lower()]
    if n then return n end
    n=select(3,C_Item.GetItemInfo(id)) or C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    return F.readable(n) and type(n)=="number" and n or 0
end
-- Gear, bags, recipes and mounts that are not in the catalog count from rare up: green trash is nobody's concern.
function L.track(id,link)
    return wearable(id) and (F.index[id]~=nil or quality(id,link)>=3)
end
-- The drop list of a boss travels on its own, without a vote, so every client has it on record.
-- listed by someone: which drops the raid has heard of, and when. unoffered: drops that
-- arrived silently and were not yet put before the one who distributes them.
local heardList,unoffered=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local function covered(b,since)
    local said=heardList[b]
    if not said or since and said.at<since then return false end
    for _,d in ipairs(b.drops) do if not said.has[d] then return false end end
    return true
end
local function sayList(b)
    local parts,said={},{at=GetTime(),has={}}
    for _,d in ipairs(b.drops) do
        parts[#parts+1]=F.encode(d.id,4)..F.encode(numberOf(b,d),1)
        said.has[d]=true
    end
    heardList[b]=said
    for i=1,#parts,40 do
        L.say("D:"..(b.wire or b.at)..":"..table.concat(parts,"",i,math.min(#parts,i+39)))
    end
end
-- The one who distributes speaks first. Everybody else waits and stays silent when the
-- whole list was already heard: it covers a Master Looter and a leader without the addon.
local function tellList(b,delay,since)
    local function tell()
        if F.preview or not F.raiding() or not b.drops[1] or covered(b,since) then return end
        sayList(b)
    end
    if not delay and L.distributes() then return tell() end
    C_Timer.After(L.distributes() and 1 or 2+math.random()*4,tell)
end
local function tellLists(since)
    for _,b in ipairs(not F.preview and L.run and L.run.bosses or {}) do
        if not b.closed and b.drops[1] then tellList(b,true,since) end
    end
end
-- Records silently: no card, no alert, and the loot window is not taken from its reader.
local function quietSelect(run,b,d)
    if not F.preview and (not L.visible() or L.boss==b and not L.drop) then L.select(run,b,d) end
end
local function hearList(stamp,ids,copies)
    if not L.masterLoot() then return end
    local run=L.resolve(true)
    if not run then return end
    local b,title=nil,owner(ids)
    for _,past in ipairs(run.bosses) do
        if past.wire==stamp then b=past end
    end
    if not b then
        -- The nearest kill: two can lie within a minute of each other.
        local best=61
        for _,past in ipairs(run.bosses) do
            local off=math.abs(past.at-stamp)
            if not foreign(run,past,title) and (off<best or off==best and past.name==title) then b,best=past,off end
        end
    end
    local last=run.bosses[#run.bosses]
    if not b and title and last and listed[last.name] then
        for _,past in ipairs(run.bosses) do if past.name==title then b=past end end
    end
    if not b and last and not last.closed and stamp>=last.at and not (last.inferred and title)
        and not foreign(run,last,title) then b=last end
    if not b then
        -- Two kills within a minute may come with clocks a little apart.
        if last and stamp<last.at-(foreign(run,last,title) and 60 or 0) then return end
        stamp=last and math.max(stamp,last.at) or stamp
        b=newBoss(run,F,0,title or "Current loot")
        b.inferred,b.at=true,stamp
        if RequestRaidInfo then RequestRaidInfo() end
    end
    local said=heardList[b] or {has={}}
    local first
    for i,id in ipairs(ids) do
        local d=findDrop(b,id,copies[i])
        if not d then
            d=addDrop(b,F,id,copies[i])
            first=first or d
        end
        said.has[d]=true
    end
    said.at=GetTime()
    heardList[b]=said
    if first then
        unoffered[b]=true
        quietSelect(run,b,first)
        F.refresh()
    end
end
local function collect(ids,slots,stamp,copies,mask,sender,quiet)
    if not ids[1] or not L.masterLoot() or (not stamp and not quiet and not L.distributes()) then return end
    local run=L.resolve(true)
    if not run then return end
    if F.preview and not quiet then F.exitPreview() end
    local last=run.bosses[#run.bosses]
    -- The boss these items belong to, if they all agree.
    local b,title=nil,owner(ids)
    if stamp then
        -- The leader's stamp names the boss; the kill time does until the first packet.
        for _,past in ipairs(run.bosses) do
            if past.wire==stamp then b=past end
        end
        if not b then
            for _,past in ipairs(run.bosses) do
                if not past.wire and math.abs(past.at-stamp)<=60 and not (b and foreign(run,past,title)) then b=past end
            end
        end
        if not b then
            if last and not last.inferred and stamp<last.at-60 then return end
            b=last
            if b and (b.closed or b.wire and stamp>b.wire or foreign(run,b,title)) then b=nil end
        end
    else
        -- The same corpse, then the boss the item belongs to, then the latest kill.
        local guid=slots and source(slots[1])
        for _,past in ipairs(run.bosses) do
            if guid and past.guids and past.guids[guid] then b=past end
        end
        if not b and title and last and listed[last.name] then
            for _,past in ipairs(run.bosses) do if past.name==title then b=past end end
        end
        if not b and last and not last.closed and not (last.inferred and title) and not foreign(run,last,title) then b=last end
    end
    if b then
        if not quiet then b.closed,run.ended=nil,nil end
    else
        b=newBoss(run,F,0,title or "Current loot")
        b.inferred=true
        if RequestRaidInfo then RequestRaidInfo() end
    end
    if stamp and b.wire and b.wire~=stamp then return end
    local fresh,seen,requested={},{},{}
    -- A reopened corpse can still list a just-awarded slot. Only switch to
    -- numbering the remaining copies after the awarded slots disappear.
    -- One fight can leave several corpses: the same item on another one is another copy.
    local corpse=not stamp and slots and source(slots[1]) or nil
    local function fits(d) return not corpse or not d.corpse or d.corpse==corpse end
    local counts,remaining={},{}
    for _,id in ipairs(ids) do counts[id]=(counts[id] or 0)+1 end
    for _,d in ipairs(b.drops) do
        if not d.winner and fits(d) then remaining[d.id]=(remaining[d.id] or 0)+1 end
    end
    for i,id in ipairs(ids) do
        seen[id]=(seen[id] or 0)+1
        local copy=copies and copies[i]
        local compact=not stamp and counts[id]<=(remaining[id] or 0)
        local d
        if copy then d=findDrop(b,id,copy)
        else
            -- Copies are counted within the corpse, while their numbers belong to the boss.
            local n=0
            for _,v in ipairs(b.drops) do
                if v.id==id and fits(v) and not (compact and v.winner) then
                    n=n+1
                    if n==seen[id] then d=v break end
                end
            end
            if d then d.corpse=d.corpse or corpse end
        end
        if not d then
            d=addDrop(b,F,id,copy)
            d.corpse=corpse
            fresh[#fresh+1]=d
        end
        requested[#requested+1]=d
        if slots and not quiet and not d.winner then L.bindings[d]={slot=slots[i],source=source(slots[i])} end
    end
    if slots then
        b.guids=b.guids or {}
        for _,slot in ipairs(slots) do
            local guid=source(slot)
            if guid then b.guids[guid]=true end
        end
    end
    if quiet then
        if #fresh>0 then
            unoffered[b]=true
            quietSelect(run,b,fresh[1])
        end
        F.refresh()
        return b
    end
    b.wire=stamp or b.wire or b.at
    if stamp then
        -- The table turns to the first item this vote opens, on record already or not.
        for _,d in ipairs(requested) do
            if not d.started and not d.winner then L.select(run,b,d) break end
        end
    elseif #fresh>0 or unoffered[b] then
        unoffered[b]=nil
        L.select(run,b,fresh[1] or b.drops[1])
        F.queueInspect()
        -- A blue item of the trash is worth an icon, not a window in the middle of the screen.
        local worth=not b.inferred and now()-b.at<300
        for i,d in ipairs(requested) do
            worth=worth or F.index[d.id]~=nil or quality(d.id,slots and GetLootSlotLink(slots[i]))>=4
        end
        if worth then L.offer(b) else L.hint(b) end
        if not b.inferred then F.guild.finish(b) end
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
        if L.track(id,GetLootSlotLink(i)) then
            ids[#ids+1],slots[#slots+1]=id,i
        end
    end
    -- Who does not distribute records the corpse too, in case nobody else can tell the raid.
    local quiet=not L.distributes()
    if quiet then
        -- A container from the bags is not a corpse.
        local guid=slots[1] and source(slots[1])
        if guid and tostring(guid):sub(1,5)=="Item-" then return end
    end
    local b=collect(ids,slots,nil,nil,nil,nil,quiet)
    if b then tellList(b) end
end

local function master()
    return GiveMasterLoot and GetMasterLootCandidate and select(2,method())==F.name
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
-- Which reports of an item were heard: chat, the encounter event, the Master Looter's client.
local heard=setmetatable({},{__mode="k"})
local function award(d,name,from,when,why)
    F.log("LOOT","given",name,tag(d),why,from and "from "..from or d.winner and "was "..d.winner or nil)
    d.winner,d.awarded=name,when or now()
    d.log[#d.log+1]={at=d.awarded,winner=name,from=from}
    L.bindings[d]=nil
    if L.pending and L.pending.drop==d then L.pending=nil end
    F.refresh()
end
-- The table moves on to the next item nobody has yet.
function L.next(b,d)
    for i=1,#b.drops-1 do
        local other=b.drops[(d.index+i-1)%#b.drops+1]
        if not other.winner then return L.select(L.view,b,other) end
    end
end
function L.give(b,d,name)
    local index,why=L.candidate(b,d,name)
    if not index then F.log("LOOT","give refused",name,d and tag(d),why) return end
    F.log("LOOT","give",name,tag(d))
    if F.preview then
        F.preview.awards[d.id]=name
        award(d,name,nil,nil,"simulated")
        F.recordLoot(F.preview,name,d.id)
        L.next(b,d)
        return
    end
    local pending={drop=d,name=name}
    L.pending=pending
    d.log[#d.log+1]={at=now(),requestedBy=F.name,target=name}
    local ok=pcall(GiveMasterLoot,L.bindings[d].slot,index)
    if not ok then L.pending=nil F.log("LOOT","give blocked by the game",name,tag(d)) F.say("The client blocked Master Loot.") end
    C_Timer.After(8,function()
        if L.pending==pending then L.pending=nil F.log("LOOT","no receipt in 8s",name,tag(d)) F.say("No loot receipt. Verify the recipient.") F.refresh() end
    end)
    F.refresh()
end
-- Outside the instance: the run left less than an hour ago.
local function pausedRun()
    local run
    for _,r in pairs(L.history) do
        if r.left and not r.ended and now()-r.left<PAUSE and (not run or r.left>run.left) then run=r end
    end
    return run
end
-- The raid that goes on: this instance, or the one left within the hour with the same people.
function L.current()
    if F.preview then return F.preview.run end
    if L.run or not F.raiding() or instance() then return L.run end
    local run=pausedRun()
    local last=run and run.bosses[#run.bosses]
    if not last then return end
    local same,all=0,0
    for name in pairs(F.roster) do
        all=all+1
        if last.players[name] then same=same+1 end
    end
    if same*2>=all then return run end
end
function L.place()
    local raid,map=instance()
    return raid and L.raidName(raid,map)
end
-- Its bosses of this evening: a pause of 6 hours starts another one, as in the calendar
-- (OUTING in Live.lua). What can still be given is always among them.
local EVENING=21600
function L.tonight(run)
    if F.preview then return run.bosses end
    local list,after={},now()
    for i=#run.bosses,1,-1 do
        local b=run.bosses[i]
        after=after and after-b.at<EVENING and b.at or nil
        if after or L.live(b) then table.insert(list,1,b) end
    end
    return list
end
local function sendAward(b,d)
    if not L.distributes() then return end
    local copies=0
    for _,v in ipairs(b.drops) do if v.id==d.id then copies=copies+1 end end
    if copies>1 then L.say(table.concat({"W",b.wire or b.at,d.id,numberOf(b,d),d.winner},":")) end
end
-- The receipt the recipient tells about is on record already. One report matches one copy.
local function claimed(run,name,id,when)
    local match
    for _,boss in ipairs(run.bosses) do
        for _,v in ipairs(boss.drops) do
            local known=heard[v]
            if v.id==id then
                for _,e in ipairs(v.log) do
                    if e.winner==name and math.abs(e.at-when)<=SAME then
                        if known and known.own==when then return true end
                        if not (known and known.own) then match=match or v end
                    end
                end
            end
        end
    end
    if not match then return false end
    heard[match]=heard[match] or {}
    heard[match].own=when
    return true
end
-- when: the time of the receipt, given by the recipient's own report (source "own").
function L.received(name,id,link,source,when)
    source=source or "chat"
    local run=L.run or F.raiding() and pausedRun()
    if not run then return end
    -- A report that waited for the chat to open must not land on a later kill.
    local last
    for _,boss in ipairs(run.bosses) do
        if not when or boss.at<=when+SAME then last=boss end
    end
    if not last then return end
    -- Another report of an item that is already on record.
    if when then
        if claimed(run,name,id,when) then return end
    else
        for _,boss in ipairs(run.bosses) do
            for _,v in ipairs(boss.drops) do
                local known=heard[v]
                if v.id==id and v.winner==name and known and not known[source] and now()-v.awarded<=10 then
                    known[source]=true
                    return
                end
            end
        end
    end
    local pending=L.pending and L.pending.drop.id==id and L.pending.name==name and L.pending.drop
    -- The latest boss first, then the earlier ones with something left to give.
    local b,d
    for i=#run.bosses,1,-1 do
        local boss=run.bosses[i]
        if pending then
            if boss.drops[pending.index]==pending then b,d=boss,pending break end
        elseif not boss.closed and (not when or boss.at<=when+SAME) then
            d=findDrop(boss,id,1,true)
            if d then b=boss break end
        end
    end
    if not d and L.run and L.track(id,link) and F.roster[name] then
        b=last
        local title=listed[last.name] and owner({id})
        for _,boss in ipairs(run.bosses) do
            if boss.name==title then b=boss end
        end
        if title and foreign(run,b,title) then
            b=newBoss(run,F,0,title)
            b.inferred=true
        end
        -- Known loot of this very boss can come late; anything else only right after the kill.
        if b==last and b.closed or b.name~=sources[id] and (when or now())-b.at>=900 then return end
        d=addDrop(b,F,id)
        if L.boss==b and not L.drop then L.select(run,b,d) end
    end
    if not d then
        if L.track(id,link) then F.log("LOOT","receipt matches no drop",name,id,source,F.roster[name] and "all copies given or an old boss" or "not in the raid") end
        return
    end
    if not d.rows[name] then
        local member=F.roster[name]
        if not member then return end
        d.rows[name]=snapshot(F,name,member.class,id)
    end
    award(d,name,nil,when,"receipt: "..source)
    if L.boss==b and L.drop==d and L.leader(b) then L.next(b,d) end
    heard[d]={[source]=when or true}
    -- Loot lines reach only those nearby, so the recipient tells the raid. Without it others
    -- count the next copy of this item as the first one.
    if name==F.name and not when then L.say("G:"..d.awarded..":"..id) end
    sendAward(b,d)
    F.guild.finish(b,run)
end
-- The Master Looter names the copy: from chat alone a raider takes the first one that is free.
local function confirmed(b,id,n,name)
    local d=findDrop(b,id,n)
    if not d or d.winner==name or not d.rows[name] then return end
    for _,v in ipairs(b.drops) do
        if v~=d and v.id==id and v.winner==name and not (heard[v] and heard[v].wire) then
            if d.winner then return end
            v.winner,v.awarded=nil,nil
            table.remove(v.log)
            F.log("LOOT","moved to another copy",name,tag(v),"to "..tag(d))
            heard[d],heard[v]=heard[v],nil
            if v.started then L.present(b,{v}) end
            break
        end
    end
    award(d,name,nil,nil,"named by the loot master")
    heard[d]=heard[d] or {}
    heard[d].wire=true
    F.guild.finish(b)
end
-- An item changed hands after it was looted. Only its recorded owner can say so.
local function traded(from,to,id)
    local run=L.run or F.raiding() and pausedRun()
    if not run or from==to or not F.roster[to] then return end
    for i=#run.bosses,1,-1 do
        for _,d in ipairs(run.bosses[i].drops) do
            if d.id==id and d.winner==from and now()-d.awarded<10800 then
                award(d,to,from,nil,"traded")
                F.moveLoot(from,to,id)
                F.guild.finish(run.bosses[i],run)
                return true
            end
        end
    end
end
function L.gave(to,id)
    if F.preview or not traded(F.name,to,id) then return end
    L.say(table.concat({"T",now(),id,to},":"))
end

-- Raid wire protocol. Only the leader or the Master Looter can publish a batch or roll results.
-- Whoever loads or has chat shut misses packets. So the vote is said twice, and a client
-- that can hear again asks for it: "Q".
local REPEAT=12
local again={}
local shut,asking,sharing,heardAt
local function liveBosses()
    local list={}
    for _,b in ipairs(not F.preview and L.run and L.run.bosses or {}) do
        if b.wire and L.live(b) then list[#list+1]=b end
    end
    return list
end
local function listen()
    if shut or F.preview or not F.raiding() then return end
    shut=true
    local function look()
        if not F.raiding() then shut=nil return end
        if F.locked() then C_Timer.After(3,look) return end
        shut=nil
        L.catchUp(.5+math.random()*3)
    end
    C_Timer.After(3,look)
end
-- One more time what kind says, unless it was said again meanwhile.
local function later(b,kind,fn)
    local key=again[b] or {}
    again[b]=key
    local mark={}
    key[kind]=mark
    C_Timer.After(REPEAT+math.random()*4,function()
        if key[kind]~=mark then return end
        key[kind]=nil
        if L.live(b) and not F.locked() then fn(b) end
    end)
end
-- The running vote of a boss as the Master Looter's client has it.
local function share(b)
    if not L.leader(b) then return end
    local parts={}
    for _,d in ipairs(b.drops) do
        if d.started and not d.winner then
            local list=parts[d.rules] or {}
            parts[d.rules]=list
            list[#list+1]=F.encode(d.id,4)..F.encode(numberOf(b,d),1)
        end
    end
    for mask,list in pairs(parts) do
        for i=1,#list,40 do
            L.say("P:"..b.wire..":"..mask..table.concat(list,"",i,math.min(#list,i+39)))
        end
    end
    for _,d in ipairs(b.drops) do
        if d.rolled and not d.winner then L.sendRoll(b,d,false,true)
        elseif d.calling and not d.winner then
            if d.round then L.say(L.restartPacket(b,d)) end
            L.sendCall(b,d,true)
        elseif d.round and not d.winner then L.say(L.restartPacket(b,d)) end
    end
end
local function shareAll()
    if sharing then return end
    sharing=true
    C_Timer.After(1,function()
        sharing=nil
        if F.locked() then return listen() end
        for _,b in ipairs(liveBosses()) do share(b) end
    end)
end
-- After a loading screen, /reload or an end of the chat lockdown.
function L.catchUp(delay)
    if asking or F.preview or not F.raiding() or not L.masterLoot() then return end
    asking=true
    local since=GetTime()
    C_Timer.After(delay,function()
        asking=nil
        if F.preview or not F.raiding() or not (L.run or instance()) then return end
        if F.locked() then return listen() end
        for _,b in ipairs(liveBosses()) do L.sendVotes(b,false) end
        local mine=L.distributes()
        if mine then shareAll() tellLists() end
        -- One question serves everybody whose chat opened at the same moment.
        if mine or not heardAt or heardAt<since then L.say("Q:"..now()..":1") end
    end)
end
local function send(packet,label,manual,onCommit)
    if F.preview or not F.raiding() then return end
    if F.locked() then listen() end
    if #packet>245 then F.log("LOOT","packet too large",packet:sub(1,1),#packet) F.say("Loot packet too large.") return end
    if not manual and F.locked() then F.log("LOOT","packet not sent: chat locked",packet:sub(1,1),#packet.."B") end
    if manual then F.lootDraft(packet,label,onCommit)
    elseif not F.locked() then F.raidPacket(packet) end
end
-- Short facts for the raid. Chat may be shut right now, so they wait for it.
local facts={}
function L.say(packet)
    if F.preview or not F.raiding() then return end
    if F.locked() then
        facts[#facts+1]=packet
        F.log("LOOT","packet waits: chat locked",packet:sub(1,1),#packet.."B")
    else F.raidPacket(packet) end
end
-- The adds of a dead boss can keep the raid in combat, and chat may be shut until it ends.
function L.afterCombat()
    if InCombatLockdown() then return end
    L.warm()
    if F.locked() then return end
    local said=facts
    facts={}
    for _,packet in ipairs(said) do L.say(packet) end
    local list=waiting
    waiting={}
    for _,w in ipairs(list) do
        if L.live(w.boss) then L.start(w.boss,w.drop) end
    end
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
    if not F.preview and InCombatLockdown() and F.locked() then
        for _,w in ipairs(waiting) do if w.boss==b and w.drop==selected then return end end
        waiting[#waiting+1]={boss=b,drop=selected}
        F.log("LOOT","vote waits for the end of combat",selected and tag(selected) or "all")
        F.say("Voting starts when combat ends.")
        return
    end
    b.wire=b.wire or b.at
    -- Before the cards: the voters' boxes need the roster whose balances count.
    if not F.preview then F.bonus.share() end
    local function commit()
        for _,d in ipairs(drops) do
            if not L.canStart(b,d) then return false end
        end
        publish(b,drops,mask,(F.preview or F).name)
        return true
    end
    if F.preview then return commit() end
    if F.locked() then
        local packet="P:"..b.wire..":"..mask..table.concat(parts)
        if #packet>245 then F.say("Too many drops. Start individual items.") return end
        send(packet,"start vote",true,commit)
    else
        for i=1,#parts,40 do
            send("P:"..b.wire..":"..mask..table.concat(parts,"",i,math.min(#parts,i+39)),"start vote",false)
        end
        if commit() then later(b,"P",share) end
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
function L.restartPacket(b,d) return table.concat({"X",b.wire or b.at,d.id,numberOf(b,d),d.round},":") end
-- Earlier versions keep the first rolls and open no cards, hence the line for people to read.
function L.sayRestart(b,d)
    L.say(L.restartPacket(b,d))
    later(b,"P",share)
    local _,link=C_Item.GetItemInfo(d.id)
    C_ChatInfo.SendChatMessage(F.T("Vote restarted: %s. Please answer again."):format(F.readable(link) and link or F.ui.item(d.id)),
        F.instanceGroup() and not IsInRaid(LE_PARTY_CATEGORY_HOME) and "INSTANCE_CHAT" or "RAID")
end
-- The answers the roll counted, one symbol a player in the order of the rolls and coded as in
-- "V". An answer that was on its way at that moment is then shown alike by everybody.
local function answersPacket(b,d,names,code)
    local parts={}
    for i,name in ipairs(names) do
        local r=d.rows[name]
        parts[i]=F.encode((r.answer and (r.auto and 5 or r.answer) or 0)*4+(r.p or 0)+(r.use and 32 or 0),1)
    end
    return table.concat({"A",b.wire or b.at,d.id,numberOf(b,d),code,table.concat(parts)},":")
end
local function hearAnswers(b,d,data)
    local names=rosterKey(d)
    if not L.closed(d) or #data~=#names then return end
    for i,name in ipairs(names) do
        local code=F.decode(data,i,1)
        local use=code>=32
        code=code%32
        local a,p=math.floor(code/4),code%4
        local r=d.rows[name]
        if a>5 then return end
        local answer=a==5 and 4 or a>0 and a or nil
        if name==F.name and r.answer~=answer and not r.auto then
            local item=(F.ui.item(d.id))
            F.say(answer and F.T("Your answer to %s came after the roll. Counted: %s."):format(item,F.T(L.labels[answer]))
                or F.T("Your answer to %s came after the roll and does not count."):format(item))
        end
        r.answer,r.auto,r.p,r.use=answer,a==5,p>0 and p or nil,use or nil
    end
end
function L.sendRoll(b,d,manual,repeated)
    if not L.leader(b) or F.preview or not d.rolled then return end
    -- By hand only while the chat is shut: otherwise nobody needs a line to read.
    if manual and not F.locked() then
        manual=false
        F.say("Rolls sent to the raid.")
    end
    local names,code=rosterKey(d)
    -- Applied bonuses follow the rolls: the player's place in the list and balance+2048.
    local rolls,extra={},{}
    for i,name in ipairs(names) do
        local r=d.rows[name]
        rolls[i]=("%02d"):format(r.roll%100)
        if r.bonus then extra[#extra+1]=F.encode(i,1)..F.encode(r.bonus+2048,2) end
    end
    local packet={"R",b.wire or b.at,d.id,numberOf(b,d),code,table.concat(rolls)}
    if extra[1] then packet[#packet+1]=table.concat(extra) end
    if d.round and not manual then L.say(L.restartPacket(b,d)) end
    send(table.concat(packet,":"),"rolls",manual)
    if not manual and not F.locked() then send(answersPacket(b,d,names,code),"answers",false) end
    if not repeated then later(b,"P",share) end
end
-- The whole table of a drop whose players roll themselves: two digits a player as in "R",
-- "--" for no roll yet. Earlier versions skip "C": they show the answers and the award.
function L.sendCall(b,d,repeated)
    if F.preview or not d.calling or not L.leader(b) then return end
    local names,code=rosterKey(d)
    local rolls,extra={},{}
    for i,name in ipairs(names) do
        local r=d.rows[name]
        rolls[i]=r.roll and ("%02d"):format(r.roll%100) or "--"
        if r.bonus then extra[#extra+1]=F.encode(i,1)..F.encode(r.bonus+2048,2) end
    end
    local packet={"C",b.wire or b.at,d.id,numberOf(b,d),d.round or 0,code,table.concat(rolls)}
    if extra[1] then packet[#packet+1]=table.concat(extra) end
    send(table.concat(packet,":"),"rolls",false)
    if d.winner then return end
    if not F.locked() then send(answersPacket(b,d,names,code),"answers",false) end
    if not repeated then later(b,"P",share) end
end
-- Places by the sorted names. nil: the packet is broken.
local function readBonuses(names,extra)
    local bonuses={}
    for pos=1,#extra,3 do
        local name=names[F.decode(extra,pos,1)]
        if not name then return end
        bonuses[name]=F.decode(extra,pos+1,2)-2048
    end
    return bonuses
end
local function hearCall(b,d,sender,round,key,rolls,extra)
    local last=d.round or 0
    if not d.started or round<last or round>99 or round==last and d.rolled or d.winner and not d.calling then return end
    local names,code=rosterKey(d)
    -- With another list of people the button still works, only the table stays empty.
    local same=code==key and #rolls==#names*2
    local bonuses=same and readBonuses(names,extra)
    if same and not bonuses or #rolls%2~=0 then return end
    if round>last then forget(d) d.round=round end
    local opened=not d.calling
    if opened then d.calling,d.caller=now(),sender end
    if same then
        for i,name in ipairs(names) do
            local r=d.rows[name]
            local roll=tonumber(rolls:sub(i*2-1,i*2))
            r.roll=roll and (roll==0 and 100 or roll) or nil
            r.bonus=r.roll and bonuses[name] or nil
        end
        tables[d]=GetTime()
    end
    if opened and not d.winner then L.present(b,{d}) end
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
                ..F.encode((r.auto and 5 or r.answer)*4+(r.p or 0)+(r.use and 32 or 0),1)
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
function L.sendVotes(b,manual,repeated)
    if not L.live(b) or F.preview then return end
    if not b.wire then
        if manual then F.say("Waiting for the raid leader to share drops.") end
        return
    end
    if not manual then
        if not F.locked() then
            local packets=votePackets(b)
            for _,packet in ipairs(packets) do send(packet,"answers",false) end
            if packets[1] and not repeated then later(b,"V",function() L.sendVotes(b,false,true) end) end
        else listen() end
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
    local kind,stamp,body=packet:match("^([PVRNWTQBODMXAGC]):(%d+):(.+)$")
    stamp=tonumber(stamp)
    if not stamp or stamp>now()+60 or stamp<now()-43200 then
        F.log("LOOT","packet refused",sender,packet:sub(1,1),stamp and "clock differs by "..(stamp-now()).."s" or "bad form")
        return
    end
    F.logNet("RAID","in "..kind,sender,#packet,(kind=="W" or kind=="T" or kind=="G" or kind=="X") and body or nil)
    local leader=UnitIsGroupLeader(member.unit) or select(2,method())==sender
    if kind=="Q" then
        tellLists(GetTime())
        F.bonus.share()
        if L.distributes() then shareAll()
        elseif not leader then heardAt=GetTime() end
        if leader and not F.locked() then
            for _,open in ipairs(liveBosses()) do
                C_Timer.After(math.random()*3,function() if not F.locked() then L.sendVotes(open,false,true) end end)
            end
        end
        return
    end
    if kind=="B" then
        return F.bonus.hear(sender,body,leader)
    end
    if kind=="M" or kind=="O" then
        return F.bonus.hearOff(sender,body,leader)
    end
    if kind=="T" then
        local id,to=body:match("^(%d+):(.+)$")
        if id then traded(sender,to,tonumber(id)) end
        return
    end
    -- A raider tells what they received. Only about themselves: the sender is the recipient.
    if kind=="G" then
        local id=tonumber(body:match("^%d+$"))
        if id and wearable(id) then F.recordLoot(F,sender,id,nil,"own",stamp) end
        return
    end
    -- Any raider may tell what dropped.
    if kind=="D" then
        if body:find("[^%w_%-]") or #body%5~=0 then return end
        local ids,copies={},{}
        for pos=1,#body,5 do
            local id,n=F.decode(body,pos,4),F.decode(body,pos+4,1)
            if not wearable(id) or n<1 then return end
            -- What L.track leaves out here too; an item the game has not loaded yet stays.
            local rarity=select(3,C_Item.GetItemInfo(id))
            if F.index[id] or type(rarity)~="number" or rarity>=3 then ids[#ids+1],copies[#copies+1]=id,n end
        end
        if not ids[1] then return end
        return hearList(stamp,ids,copies)
    end
    if kind=="P" then
        if not leader or not body:match("^[0-3][%w_%-]+$") or (#body-1)%5~=0 then return end
        local ids,copies={},{}
        for pos=2,#body,5 do
            local id,n=F.decode(body,pos,4),F.decode(body,pos+4,1)
            if not wearable(id) or n<1 then return end
            ids[#ids+1],copies[#copies+1]=id,n
        end
        F.bonus.share()
        return collect(ids,nil,stamp,copies,tonumber(body:sub(1,1)),sender)
    end
    local b
    for _,boss in ipairs(L.run and L.run.bosses or {}) do
        if boss.wire==stamp and not boss.closed then b=boss end
    end
    if not b then F.log("LOOT","packet for an unknown boss",sender,kind,stamp) return end
    if kind=="W" then
        local id,n,name=body:match("^(%d+):(%d+):(.+)$")
        if id and leader then confirmed(b,tonumber(id),tonumber(n),name) end
    elseif kind=="X" and leader then
        local id,n,round=body:match("^(%d+):(%d+):(%d+)$")
        local d=id and findDrop(b,tonumber(id),tonumber(n))
        round=tonumber(round)
        if not d or not d.started or d.winner or round<=(d.round or 0) or round>99 then return end
        reopen(b,d,round)
    elseif kind=="A" and leader then
        local id,n,key,data=body:match("^(%d+):(%d+):(%d+):([%w_%-]+)$")
        local d=id and findDrop(b,tonumber(id),tonumber(n))
        if d and not d.winner and select(2,rosterKey(d))==tonumber(key) then hearAnswers(b,d,data) end
    elseif kind=="C" and leader then
        local id,n,round,key,rolls,extra=body:match("^(%d+):(%d+):(%d+):(%d+):([%d%-]+):?([%w_%-]*)$")
        local d=id and #extra%3==0 and findDrop(b,tonumber(id),tonumber(n))
        if d then hearCall(b,d,sender,tonumber(round),tonumber(key),rolls,extra) end
    elseif kind=="R" and leader then
        local id,n,key,rolls,extra=body:match("^(%d+):(%d+):(%d+):(%d+):?([%w_%-]*)$")
        if not id or #extra%3~=0 then return end
        local d=findDrop(b,tonumber(id),tonumber(n))
        if not d or not d.started or d.rolled then return end
        local names,code=rosterKey(d)
        if code~=tonumber(key) or #rolls~=#names*2 then return end
        local bonuses=readBonuses(names,extra)
        if not bonuses then return end
        -- A leader of an earlier version took over and rolled for everybody.
        d.calling,d.caller=nil,nil
        for i,name in ipairs(names) do
            local roll=tonumber(rolls:sub(i*2-1,i*2))
            d.rows[name].roll=roll==0 and 100 or roll
            local r=d.rows[name]
            r.bonus=bonuses[name]
            -- A tick that took nothing comes off: the points are still the player's.
            if not (r.bonus and r.bonus>0) then r.use=nil end
        end
        d.rolled,d.roller=now(),sender
        F.log("LOOT","rolled for all",tag(d),sender)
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
            local use=code>=32
            code=code%32
            local a,p=math.floor(code/4),code%4
            local d=findDrop(b,id,n)
            if d and d.rows[sender] and a>=1 and a<=5 then
                local auto=a==5 or (tokens[id] and L.unusable(id,d.rows[sender].class)) or false
                local g={F.decode(body,pos+6,4),F.decode(body,pos+10,4)}
                record(d,sender,auto and 4 or a,auto,p>0 and p or nil,g,entry.note,use)
                if use and a<4 and not L.closed(d) then onlyHere(b,d,sender) end
            end
        end
    end
    F.refresh()
end

-- The raid chat line of a packet sent by hand: what its link carries and says. Nil hides the
-- line: answers of the others fill the chat, while the table has them.
function L.chatLine(sender,packet)
    local kind,stamp,body=packet:match("^([PVNR]):(%d+):(.+)$")
    if kind=="V" or kind=="N" then
        if sender~=F.name then return end
        return stamp,F.T("Raid Loot: my answers")
    elseif kind=="P" and body:match("^[0-3][%w_%-]+$") and #body%5==1 then
        if #body>6 then return stamp,F.T("Raid Loot: vote, %d items"):format((#body-1)/5) end
        local id=F.decode(body,2,4)
        return stamp..":"..id..":"..F.decode(body,6,1),F.T("Raid Loot: vote, %s"):format(F.itemName(id))
    elseif kind=="R" then
        local id,n=body:match("^(%d+):(%d+):")
        if id then return stamp..":"..id..":"..n,F.T("Raid Loot: rolls, %s"):format(F.itemName(tonumber(id))) end
    end
    return "",F.T("Raid Loot")
end
-- The raid, boss and drop such a link names: only what the live table shows.
function L.linked(stamp,id,n)
    local run=L.current()
    for _,b in ipairs(run and L.tonight(run) or {}) do
        if b.wire==stamp then return run,b,id and findDrop(b,id,n) or b.drops[1] end
    end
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
    settleLeft()
    local run=L.run
    if run and run.lockID and (run.awaitingID or run.unsent) then F.guild.recordRun(run) end
    F.refresh()
end
L.events={
    PLAYER_ENTERING_WORLD=function()
        update()
        if instance() then
            L.warm()
            if RequestRaidInfo then RequestRaidInfo() end
            if F.locked() then listen() else L.catchUp(4) end
        end
    end,
    PLAYER_LOGOUT=function() if L.run then L.run.left,L.run.loggedOut=now(),true end end,
    GROUP_ROSTER_UPDATE=function()
        if not F.raiding() then detach() F.bonus.reset() elseif not L.run then L.resolve(false) end
    end,
    UPDATE_INSTANCE_INFO=update, ZONE_CHANGED_NEW_AREA=update,
    BOSS_KILL=kill,
    CHAT_MSG_SYSTEM=function(msg)
        if F.preview or not F.readable(msg) or not L.called() then return end
        local name,roll,low,high=parseRoll(msg)
        if name then L.heardRoll(name,roll,low,high) end
    end,
    ENCOUNTER_END=function(id,name,_,_,success)
        if F.readable(success) and success==1 then kill(id,name) end
    end,
    PLAYER_REGEN_ENABLED=function() L.afterCombat() C_Timer.After(1,L.afterCombat) end,
    ADDON_RESTRICTION_STATE_CHANGED=function()
        if F.locked() then listen() end
        L.afterCombat()
    end,
    LOOT_OPENED=opened, PARTY_LOOT_METHOD_CHANGED=function() F.refresh() end,
    LOOT_CLOSED=function() L.bindings={} F.refresh() end,
    LOOT_SLOT_CLEARED=function(slot)
        if not F.readable(slot) then return end
        for d,ref in pairs(L.bindings) do if ref.slot==slot then L.bindings[d]=nil end end
        F.refresh()
    end,
}
