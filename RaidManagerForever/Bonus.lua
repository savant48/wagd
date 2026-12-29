local _,F=...
-- Roll bonus: points a raid leader gives a player. One balance per roster and character,
-- with no time limit, until a roll they could win: the highest answer given and, within it,
-- the best wishlist priority (L.competes). What is kept is the journal
-- of operations (the BONUS domain of the guild exchange), and a balance is its sum: a
-- record is never changed, so copies from several clients merge without losing or doubling.
local G,L=F.guild,F.Loot
local B={limit=999}
F.bonus=B

local function now() return GetServerTime() end
local function clamp(n) return math.max(-B.limit,math.min(B.limit,n)) end

-- Dev keeps its own rosters and journal: nothing of the simulation reaches the guild.
local function preview()
    local s=F.preview
    if not s then return end
    if not s.bonus then
        local r={core={},bench={},owner=s.name}
        for name in pairs(s.roster or {}) do r.core[#r.core+1]=name end
        table.sort(r.core)
        s.bonus={ops={},seq=0,bonusRoster={id="dev:1",at=now(),source="chosen"},rosters={["dev:1"]={name="Test roster",owner=r.owner,core=r.core,bench={}},
            ["dev:2"]={name="Second roster",owner=r.owner,core={},bench={}}}}
    end
    return s.bonus
end
local function me() return (F.preview or F).name end
local function rosters()
    local s=preview()
    if s then return s.rosters end
    return G.db and G.db.ROSTERS or {}
end
local function journal()
    local s=preview()
    if s then return s.ops end
    return G.db and G.db.BONUS or {}
end
function B.available() return F.preview~=nil or G.key~=nil and G.db~=nil end

local function live(id)
    local r=id and rosters()[id]
    return r and not r.deleted and r.core and r or nil
end
function B.rosterName(id)
    local r=live(id)
    return r and r.name
end
-- Who may give points: officers, and the raid leaders of the roster.
function B.manages(id)
    local r=live(id)
    if not r then return false end
    if F.preview then return not F.preview.asRaider end
    return G.manages(r)
end
-- The rosters this player may change, their own ones first.
function B.managed()
    local list={}
    for id in pairs(rosters()) do if B.manages(id) then list[#list+1]=id end end
    table.sort(list,function(a,b)
        local x,y=rosters()[a],rosters()[b]
        local mine,theirs=x.owner==me(),y.owner==me()
        if mine~=theirs then return mine end
        if x.name~=y.name then return x.name<y.name end
        return a<b
    end)
    return list
end

-- The journal in its own order. A roll only takes a balance towards zero, so a record
-- claiming more than there was cannot create points or a penalty.
function B.balance(name,id)
    local list={}
    for key,v in pairs(journal()) do
        if v.player==name and v.roster==id then list[#list+1]={key=key,op=v} end
    end
    table.sort(list,function(a,b)
        if a.op.at~=b.op.at then return a.op.at<b.op.at end
        local x,y=a.op.item~=nil,b.op.item~=nil
        if x~=y then return y end
        return a.key<b.key
    end)
    local sum=0
    for _,e in ipairs(list) do
        local n=e.op.n
        if e.op.item~=nil then
            n=n<0 and math.max(n,-math.max(sum,0)) or math.min(n,math.max(-sum,0))
        end
        sum=clamp(sum+n)
    end
    return sum
end
-- Newest first, for one player of one roster.
function B.history(name,id)
    local list={}
    for key,v in pairs(journal()) do
        if v.player==name and v.roster==id then list[#list+1]={key=key,op=v} end
    end
    table.sort(list,function(a,b)
        if a.op.at~=b.op.at then return a.op.at>b.op.at end
        return a.key>b.key
    end)
    for i,v in ipairs(list) do list[i]=v.op end
    return list
end
-- Every roster where the player has something left.
function B.own(name)
    local list={}
    for id,r in pairs(rosters()) do
        local balance=live(id) and B.balance(name,id) or 0
        if balance~=0 then list[#list+1]={id=id,name=r.name,balance=balance} end
    end
    table.sort(list,function(a,b) return a.name<b.name end)
    return list
end

-- The raid leader's switches take penalties off; points a player chose to use are never
-- blocked. "*" is for everybody, a name for one player. They last for this
-- raid only: nothing is saved, the raid is told, and leaving it forgets them.
local switches={}
local function offs()
    local s=preview()
    if s then s.off=s.off or {} return s.off end
    return switches
end
function B.off(name) return offs()[name or "*"] or false end
function B.enabled(name) return not B.off() and not B.off(name) end
-- The ticks of the loot table: this player takes no penalty on this drop. Only the client
-- that rolls needs them, so they are neither sent nor saved.
local skipped=setmetatable({},{__mode="k"})
function B.skipped(drop,name) return skipped[drop] and skipped[drop][name] or false end
function B.skip(drop,name,off)
    skipped[drop]=skipped[drop] or {}
    skipped[drop][name]=off and true or nil
end
function B.reset() switches={} skipped=setmetatable({},{__mode="k"}) end
local function tell(name)
    -- M, not the O of earlier versions: they would block the points too.
    L.say("M:"..now()..":"..(offs()[name] and "0" or "1")..name)
end
function B.setOff(name,off)
    name=name or "*"
    if not F.preview and not F.raiding() or not B.manages(B.current()) then return end
    offs()[name]=off and true or nil
    if not F.preview then tell(name) end
    F.refresh()
    return true
end
-- A switch flipped by someone else in the raid; "reset" comes before the leader's whole list.
function B.hearOff(sender,body,leads)
    if body~="reset" then
        local on,name=body:match("^([01])(.+)$")
        if not on then return end
        body=nil
        local r=live(B.current())
        if not (leads or r and G.canWrite(r.owner,G.validTeam(r.team),sender)) then return end
        switches[name]=on=="0" or nil
    elseif leads then switches={} else return end
    L.refresh()
end

-- The key names the roll, so the same one is never written twice.
local function spent(id,boss,d,name)
    return "s:"..id..":"..(boss.wire or boss.at)..":"..d.id..":"..(d.copy or d.index or 1)
        ..(d.round and ":r"..d.round or "")..":"..name
end
-- What a player has for the next roll of this raid: the balance (nil while the roster
-- is unknown) and whether the raid leader lets it count. A roll already heard of but not
-- yet in the journal is taken off. The second value: penalties count.
function B.ready(name)
    if not B.available() then return end
    local id=B.current()
    if not id then return end
    local n=B.balance(name,id)
    local run=(F.preview or L).run
    for _,boss in ipairs(run and run.bosses or {}) do
        for _,d in ipairs(boss.drops) do
            local r=d.rows[name]
            if L.closed(d) and r and r.bonus and not journal()[spent(id,boss,d,name)] then n=n-r.bonus end
        end
    end
    return n,B.enabled(name)
end

local function write(key,op)
    local s=preview()
    if s then op.by=me() s.ops[key]=op return true end
    if not G.key or journal()[key] then return false end
    return G.put("BONUS",key,op,"BONUS_ADD")~=nil
end

-- The roster of the raid -----------------------------------------------------
-- A choice or a calendar match is kept on the lockout, so a raid that runs longer than
-- its event does not lose its roster.
local KEEP=6*3600
local loose
local function holder(create)
    local s=preview()
    if s then return s end
    if create and F.raiding() then
        local run=L.resolve(true)
        if run then return run end
    end
    if L.run then return L.run end
    loose=F.raiding() and loose or {}
    return loose
end
local function remember(id,source)
    local h=holder(true)
    h.bonusRoster={id=id,at=now(),source=source}
end

-- Rosters of the calendar events this raid fits, only the best ones: the leader's own,
-- then the leader's team, then the one with more of these people on its list. The same
-- order as the loot history (Live.lua), but before any boss is down.
local function calendar()
    if F.preview or not G.db or not GetInstanceInfo then return {} end
    local raid,kind,_,_,_,_,_,map=GetInstanceInfo()
    if kind~="raid" or not F.readable(raid) or not F.readable(map) then return {} end
    raid=L.raidName(raid,map)
    local leader
    for name,m in pairs(F.roster) do
        if m.unit and UnitIsGroupLeader(m.unit) then leader=name end
    end
    local t,best,found=now(),0,{}
    for key,v in pairs(G.db.EVENTS) do
        if v.startTs and not v.deleted and live(v.roster) and L.raidName(v.raid)==raid
            and t>=v.startTs-1800 and t<=v.endTs+5400 then
            local r=rosters()[v.roster]
            local team=G.eventTeam(v)
            local own=v.owner==leader or r.owner==leader
            local same=team and leader and team==G.team(leader)
            local came,all=0,0
            for name in pairs(F.roster) do
                local a=G.db.EVENTS["r:"..key..":"..name]
                all=all+1
                if v.invites[name] or a and a.status=="Confirmed" then came=came+1 end
            end
            if own or came>0 and came*2>=all and (not team or same or F.roster[v.owner]) then
                local score=(own and 2000 or 0)+(same and 1000 or 0)+came
                if score>best then best,found=score,{} end
                if score==best then found[v.roster]=v.title end
            end
        end
    end
    return found
end

-- The roster this raid counts for, and why: "chosen", "event", "own" (the only one this
-- player may change); nil with "several" or "none" when it cannot be told.
function B.current()
    local h=holder()
    local kept=h and h.bonusRoster
    if kept and live(kept.id) and now()-kept.at<KEEP then return kept.id,kept.source or "chosen" end
    for i=#(h and h.bosses or {}),1,-1 do
        local ev=not F.preview and G.db and h.bosses[i].event and G.db.EVENTS[h.bosses[i].event]
        if ev and not ev.deleted and live(ev.roster) then return ev.roster,"event",ev.title end
    end
    local found=calendar()
    local first,title=next(found)
    if first and not next(found,first) then return first,"event",title end
    if first then return nil,"several" end
    local mine=B.managed()
    if #mine==1 then return mine[1],"own" end
    return nil,#mine>1 and "several" or "none"
end

-- Tells the raid which roster counts, so the client that rolls uses the same one.
local function announce(id)
    if F.preview or not F.raiding() then return end
    L.say("B:"..now()..":"..id)
end
function B.choose(id)
    if not B.manages(id) then return end
    remember(id)
    announce(id)
    F.refresh()
    return true
end
-- A choice made by someone else in the raid. The leader and the Master Looter are
-- followed; another raid leader of that roster only fills a gap.
function B.hear(sender,id,leads)
    local r=live(id)
    if not r or not (leads or not B.current() and G.canWrite(r.owner,G.validTeam(r.team),sender)) then return end
    remember(id)
    L.refresh()
end
-- At the start of a vote and for those who came later: the Master Looter may have no
-- rights and no way to tell the roster alone. The group leader tells what they see,
-- others only what they chose or used.
local shared=-10
function B.share()
    if F.preview or not G.db or GetTime()-shared<5 then return end
    local h=holder()
    local kept=h and h.bonusRoster
    local id=kept and live(kept.id) and now()-kept.at<KEEP and kept.id
        or UnitIsGroupLeader("player") and B.current()
    if id and B.manages(id) then
        shared=GetTime()
        announce(id)
        -- The group leader's switches are the ones that count: later comers get them too.
        if UnitIsGroupLeader("player") and F.raiding() then
            L.say("M:"..now()..":reset")
            for name in pairs(switches) do tell(name) end
        end
    end
end

-- Giving and spending ---------------------------------------------------------
function B.add(name,value,id)
    if not B.manages(id) then return end
    local was=B.balance(name,id)
    local n=clamp(was+value)-was
    if n==0 then return true end
    local s,key=preview()
    if s then s.seq=s.seq+1 key="dev:"..s.seq else key=G.id() end
    if not write(key,{roster=id,player=name,n=n,at=now()}) then return end
    -- The raid's roster is remembered by its first points.
    if not F.preview and F.raiding() then
        local current,why=B.current()
        if current==id then remember(id,why) announce(id) end
    end
    F.refresh()
    return true
end

-- Before the roll of a drop. Only those who can win the item compete (L.competes): they lose
-- a penalty by themselves, unless the roller switched it off, and spend their points if they
-- ticked the box, which nobody else can undo. Everybody else keeps both, and the tick comes off.
-- only: this player alone, when players roll themselves; B.prepare has looked at the roster.
function B.apply(boss,d,only)
    if not B.available() then return end
    if not only and not B.prepare(d) then return end
    local id,why=B.current()
    if not id then return end
    for name,r in pairs(d.rows) do
        if not only or name==only then
            if L.competes(d,r) then
                local n=B.balance(name,id)
                if (n>0 and r.use or n<0 and B.enabled(name) and not B.skipped(d,name))
                    and write(spent(id,boss,d,name),{roster=id,player=name,n=-n,at=now(),item=d.id,boss=boss.name}) then r.bonus=n end
            end
            if not (r.bonus and r.bonus>0) then r.use=nil end
        end
    end
    if not F.preview then remember(id,why) end
end
-- Whether the roster of the raid is known; says so once when somebody's points depend on it.
function B.prepare(d)
    if not B.available() then return false end
    B.migrate()
    if B.current() then return true end
    for name,r in pairs(d.rows) do
        if L.competes(d,r) and #B.own(name)>0 then
            F.say("Roll bonuses were not added: choose the roster of this raid in /rmf roll.")
            break
        end
    end
    return false
end

-- A vote restarted after its roll: what the roll took returns as a new record, the old one
-- stays. It counts as points given, so it needs the same rights.
local function taken(boss,d)
    local list={}
    for name,r in pairs(d.rows) do
        if r.bonus then
            -- The roster it was taken from: by the journal, or the raid's.
            local id
            for roster in pairs(rosters()) do if journal()[spent(roster,boss,d,name)] then id=roster end end
            list[name]=id or B.current() or false
        end
    end
    return list
end
function B.returnable(boss,d)
    for _,id in pairs(taken(boss,d)) do if not id or not B.manages(id) then return false end end
    return true
end
function B.giveBack(boss,d)
    for name,id in pairs(taken(boss,d)) do
        write("u:"..spent(id,boss,d,name),{roster=id,player=name,n=d.rows[name].bonus,at=math.max(now(),(d.rolled or now())+1),back=d.id})
    end
end

-- Balances of the earlier version, which lived on the lockout -----------------
local function eventRoster(run)
    for _,b in ipairs(run.bosses or {}) do
        local ev=b.event and G.db.EVENTS[b.event]
        if ev and not ev.deleted and live(ev.roster) then return ev.roster end
    end
    for _,v in pairs(G.db.EVENTS) do
        local ev=v.run and v.run.lockID==run.lockID and run.lockID and G.db.EVENTS[v.event]
        if ev and not ev.deleted and live(ev.roster) then return ev.roster end
    end
end
-- What still waits for a roster, by player.
function B.left()
    local total,count={},0
    for _,run in pairs(not F.preview and L.history or {}) do
        for name,n in pairs(run.bonus or {}) do
            if not total[name] then count=count+1 end
            total[name]=(total[name] or 0)+n
        end
    end
    return count,total
end
local function move(run,id)
    for name,n in pairs(run.bonus) do
        -- One key for one old balance: a second attempt cannot double it.
        local key="m:"..F.name..":"..run.key..":"..name
        if journal()[key] or n==0 or write(key,{roster=id,player=name,n=clamp(n),at=now()}) then run.bonus[name]=nil end
    end
    if not next(run.bonus) then run.bonus=nil end
end
-- Moves what has a known roster; `into` takes the rest, on the player's word.
function B.migrate(into)
    if F.preview or not G.key or not G.db then return end
    for _,run in pairs(L.history or {}) do
        if run.bonus then
            local id=eventRoster(run) or run==L.run and B.current() or into
            if id and B.manages(id) then move(run,id) end
        end
    end
end
