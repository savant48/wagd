-- Whispers to players who are not in the game: the client prints "No player named ..." for each.
-- Runs on the clients and clock of live.lua: run.py gives them, the client stubs and the released versions.
local function testOffline(root,measure)
    local me,peer,airyn=names.raid1,names.raid2,"Airyn Ravenlore"
    local saved={GetNumGuildMembers,GetGuildRosterInfo,GetGuildRosterShowOffline,C_EncodingUtil.SerializeCBOR,C_GuildInfo,
        C_ChatInfo.SendAddonMessage,ERR_CHAT_PLAYER_NOT_FOUND_S,GetServerTime,ERR_FRIEND_OFFLINE_S,Enum}
    guild="Alpha"
    Enum=setmetatable({SendAddonMessageResult={Success=0,AddOnMessageLockdown=11,TargetOffline=12}},{__index=saved[10]})
    ERR_CHAT_PLAYER_NOT_FOUND_S="Гравця з ім'ям \"%s\" зараз немає в грі."
    ERR_FRIEND_OFFLINE_S="%s виходить із гри."
    local real,cache,rank,order={},{},{},{}     -- who is in the game, and what the guild list says
    local whispers,lines,byKind={},{},{}
    local answer                                -- nil: the game says nothing; "line"; or a result code
    local delay=.3
    local function join(n,r,on) rank[n]=r order[#order+1]=n real[n]=on cache[n]=on end
    GetNumGuildMembers=function() return #order,#order,#order end
    GetGuildRosterShowOffline=function() return true end
    GetGuildRosterInfo=function(i)
        local n=order[i]
        if n then return n.."-Forever",guildRanks[rank[n]+1],rank[n],60,nil,nil,nil,nil,cache[n],nil,"MAGE" end
    end
    local function deep(t)
        if type(t)~="table" then return t end
        local r={}
        for k,v in pairs(t) do r[k]=deep(v) end
        return r
    end
    -- Long enough for a wishlist to take several parts.
    C_EncodingUtil.SerializeCBOR=function(p)
        packets[#packets+1]=deep(p)
        return tostring(#packets)..string.rep("A",p.d=="WISHLIST" and p.v and 700 or p.v and 80 or 0)
    end
    C_GuildInfo={GuildRoster=noop}
    C_ChatInfo.SendAddonMessage=function(tag,msg,ch,to)
        if tag~="FGH1" then return 0 end
        if ch=="WHISPER" then
            whispers[to]=(whispers[to] or 0)+1
            if not real[to] then
                local from=active
                if answer=="line" then
                    lines[to]=(lines[to] or 0)+1
                    C_Timer.After(delay,function()
                        local was=active
                        active=from
                        from.guild.events.CHAT_MSG_SYSTEM(ERR_CHAT_PLAYER_NOT_FOUND_S:format(to))
                        active=was
                    end)
                elseif answer then return answer end
                return 0
            end
        end
        for _,c in ipairs(clients) do
            if c~=active and real[c.name] and (not to or c.name==to) then c.receive(tag,msg,ch,active.name) end
        end
        return 0
    end
    local function reset()
        for _,f in ipairs(frames) do f.events=nil end
        clients={}
        advance(120)
        for fn in pairs(pumps) do pumps[fn]=nil end
        order,real,cache,rank,whispers,lines={},{},{},{},{},{}
        join(me,2,true) join(peer,2,true) join(airyn,1,false)
    end
    local function scan(c) active=c c.guild.scan() end
    local function start(n,root)
        local player=names.player
        names.player=n
        local c=client(n,root,{language="en",settings={autoUpdate=false}})
        names.player=player
        scan(c)
        return c
    end
    local function roles(c,count,by)
        for i=1,count do
            local n="Role Holder"..string.char(96+math.floor((i-1)/26))..string.char(97+(i-1)%26)
            if not rank[n] then join(n,2,false) end
            local rev=GetServerTime()*1000-i
            c.guild.db.ROSTERS["@"..n]={role="Raid Leader",rev=rev,by=by}
        end
    end
    local function count(n) local r=whispers[n] or 0 whispers[n]=nil return r end
    local result={}

    -- A newcomer with an empty database; the relay is a raider, the roles are Airyn's.
    -- The guild list still says she is online. "never": nobody has a wishlist of hers.
    for _,mode in ipairs({"silent","line",12,"never"}) do
        reset()
        answer=mode~="silent" and mode~="never" and mode or nil
        local b=start(peer,root)
        if mode~="never" then
            b.guild.db.WISHLIST[airyn]={class="MAGE",wishlist={},equip={},tier="000000",updatedAt=1,rev=GetServerTime()*1000,by=airyn}
        end
        roles(b,20,airyn) scan(b)
        cache[airyn]=true
        local a=start(me,root)
        tick(2)
        for round=1,3 do
            active=a a.guild.sync() tick(40)
            local n=count(airyn)
            result[#result+1]=mode.." "..round..": "..n
            -- The game says nothing: single whispers, a pause between them. It answers: one.
            if not measure then assert(n<=(mode=="never" and 0 or mode=="silent" and 10 or round==1 and 1 or 0),result[#result]) end
        end
        if not measure then
            assert(not a.guild.db.ROSTERS["@Role Holderaa"],"a relayed grant nobody confirmed is not taken")
        end
    end
    -- The one who asked leaves in the middle of the answer.
    for _,mode in ipairs({"silent","line",12}) do
        reset()
        answer=mode~="silent" and mode or nil
        local b=start(peer,root)
        for i=1,30 do
            local n="Wish Owner"..string.char(96+math.ceil(i/26))..string.char(97+(i-1)%26)
            join(n,2,false)
            b.guild.db.WISHLIST[n]={class="MAGE",wishlist={},equip={},tier="000000",updatedAt=1,rev=GetServerTime()*1000-i,by=n}
        end
        scan(b)
        local a=start(me,root)
        tick(2)
        active=a a.guild.sync() tick(4)
        count(me)
        real[me],clients=false,{b}
        tick(4)
        local before=count(me)
        cache[me]=false scan(b) tick(60)
        result[#result+1]="left "..mode..": "..before.." then "..count(me)
        if not measure then
            assert(whispers[me]==nil and not b.guild.exchanging() and b.guild.status()==nil,result[#result])
            assert(before<=(mode=="silent" and 25 or 3),result[#result])
            -- Back in the game with what they had: the guild list still says offline.
            real[me],clients=true,{a,b}
            active=a a.guild.sync() tick(60)
            for n in pairs(b.guild.db.WISHLIST) do assert(a.guild.db.WISHLIST[n],"all of it after the return") end
            assert(a.guild.synced and not a.guild.exchanging() and not b.guild.exchanging())
        end
    end
    if measure then print(table.concat(result,"\n")) return end

    -- The peer leaves while we are asking it: the wait ends and our own record still goes out.
    answer="line"
    reset()
    local b=start(peer) local a=start(me)
    for i=1,8 do
        local n="Wish Owner"..string.char(96+i)
        join(n,2,false)
        b.guild.db.WISHLIST[n]={class="MAGE",wishlist={},equip={},tier="000000",updatedAt=1,rev=GetServerTime()*1000-i,by=n}
    end
    scan(b) scan(a) tick(2)
    active=a a.guild.sync() tick(3)
    assert(a.guild.exchanging())
    real[peer],clients=false,{a}
    active=a
    a.guild.events.CHAT_MSG_SYSTEM(ERR_FRIEND_OFFLINE_S:format(peer))
    assert(not a.guild.exchanging(),"the session does not wait for a player who left")
    assert(a.guild.put("WISHLIST",me,{class="MAGE",wishlist={},equip={},updatedAt=GetServerTime(),tier="111111"},"WL_OPS",0))
    -- The line itself: hidden for our whispers only, never the player's own or an invite.
    local line=ERR_CHAT_PLAYER_NOT_FOUND_S:format(peer)
    assert(a.guild.hidesLine(line) and a.guild.hidesLine(line),"each chat window asks")
    assert(not a.guild.hidesLine(ERR_CHAT_PLAYER_NOT_FOUND_S:format("Some Stranger")) and not a.guild.hidesLine("Hello"))
    a.guild.wroteByHand(peer:upper())
    assert(not a.guild.hidesLine(line),"the answer to the player's own whisper stays")
    advance(11) assert(a.guild.hidesLine(line))
    advance(30) assert(not a.guild.hidesLine(line),"a line long after our whisper is not ours")
    a.guild.message({c="LFG_REPLY",id=1,r="FULL"},peer)
    assert(next(a.guild.db.dirty)) tick(12)
    assert(not next(a.guild.db.dirty) and not lines[peer],"guild records leave, whispers do not")
    -- Any word from the player means they are here again.
    real[peer],clients=true,{a,b}
    active=b b.guild.message({c="LFG_ASK"}) tick(4)
    whispers={}
    active=a a.guild.message({c="LFG_REPLY",id=1,r="FULL"},peer) tick(2)
    assert(whispers[peer]==1)

    -- An author who has the addon still confirms every role, whatever the version; a
    -- raider's relay alone is never enough.
    for name,version in pairs({now=false,["1.0.0"]=OLD_ADDON,["1.0.9"]=LAST_ADDON,["1.4.19"]=RELEASED_ADDON}) do
        for _,quiet in ipairs({false,true}) do
            reset()
            real[airyn],cache[airyn]=true,true
            local author=start(airyn,version or nil)
            local b=start(peer)
            roles(author,20,airyn) roles(b,20,airyn)
            scan(author) scan(b)
            -- Quiet: in the game since before our login, nothing heard from them yet.
            local a
            if quiet then
                tick(20) -- the relay has the author's wishlist
                clients={}
                a=start(me)
                clients={a,b} tick(20)
                -- The author does not hear the call, so only the raider offers the data.
                local receive=author.receive
                author.receive=function(tag,msg,ch,from) if ch=="WHISPER" then return receive(tag,msg,ch,from) end end
                clients={a,b,author}
            else a=start(me) tick(12) end
            active=a a.guild.sync() tick(60)
            local got=0
            for k,v in pairs(a.guild.db.ROSTERS) do if k:sub(1,12)=="@Role Holder" then got=got+1 assert(v.by==airyn) end end
            assert(got==20,name.." confirms "..got)
        end
    end

    -- A guildmate who never had the addon is never written to.
    reset()
    join("Plain Player",2,true)
    b=start(peer) a=start(me)
    roles(b,5,airyn) scan(b) scan(a) tick(12)
    active=a a.guild.sync() tick(40)
    active=b b.guild.sync() tick(40)
    assert(not whispers["Plain Player"] and not whispers[airyn])

    print("Whispers to players who left: one at most, the queue lets them go, everything arrives after the return OK")
    GetNumGuildMembers,GetGuildRosterInfo,GetGuildRosterShowOffline,C_EncodingUtil.SerializeCBOR,C_GuildInfo,
        C_ChatInfo.SendAddonMessage,ERR_CHAT_PLAYER_NOT_FOUND_S,GetServerTime,ERR_FRIEND_OFFLINE_S,Enum=unpack(saved,1,10)
end
testOffline()

-- Somebody logs in, asks for data and leaves at once; packets take time, as in the game.
-- `late`: seconds until the game tells the sender, nil when it never does.
function testLeaver(server,asker,late,limit,measure)
    local me,peer=names.raid1,names.raid2
    local saved={GetNumGuildMembers,GetGuildRosterInfo,GetGuildRosterShowOffline,C_EncodingUtil.SerializeCBOR,C_GuildInfo,
        C_ChatInfo.SendAddonMessage,ERR_CHAT_PLAYER_NOT_FOUND_S}
    guild="Alpha"
    ERR_CHAT_PLAYER_NOT_FOUND_S="No player named '%s' is currently playing."
    C_GuildInfo={GuildRoster=noop}
    local TRIP=.15
    local order,real,lines,acks={},{},0,0
    GetNumGuildMembers=function() return #order,#order,#order end
    GetGuildRosterShowOffline=function() return true end
    GetGuildRosterInfo=function(i)
        local n=order[i]
        if n then return n.."-Forever",guildRanks[3],2,60,nil,nil,nil,nil,n==me or n==peer,nil,"MAGE" end
    end
    C_EncodingUtil.SerializeCBOR=function(p)
        packets[#packets+1]=p
        if p.c=="SYNC_ACK" then acks=acks+1 end
        return tostring(#packets)..string.rep("A",p.v and 700 or 0)
    end
    local function as(c,fn) local was=active active=c fn() active=was end
    C_ChatInfo.SendAddonMessage=function(tag,msg,ch,to)
        if tag~="FGH1" then return 0 end
        local from=active
        if to and not real[to] then
            if from.name==peer then lines=lines+1 end
            if late then C_Timer.After(late,function()
                as(from,function() from.guild.events.CHAT_MSG_SYSTEM(ERR_CHAT_PLAYER_NOT_FOUND_S:format(to)) end)
            end) end
            return 0
        end
        for _,c in ipairs(clients) do
            if c~=from and (not to or c.name==to) then
                C_Timer.After(TRIP,function() if real[c.name] then as(c,function() c.receive(tag,msg,ch,from.name) end) end end)
            end
        end
        return 0
    end
    -- The queue runs every .04 s; the coarse clock of tick() would hide a burst.
    local function run(seconds,done)
        for i=1,math.floor(seconds/.04+.5) do
            now=now+.04
            for k=1,#timers do
                local t=timers[k]
                if t and t[1]<=now and not t.done then t.done=true t[2]() end
            end
            for k=#timers,1,-1 do if timers[k].done then table.remove(timers,k) end end
            for fn in pairs(pumps) do
                for j=1,20 do
                    local k,v=debug.getupvalue(fn,j)
                    if k=="G" then for _,c in ipairs(clients) do if c.guild==v then active=c end end break end
                end
                fn()
            end
            if done and done() then return i*.04 end
        end
    end
    local function start(n,root)
        local player=names.player
        names.player=n
        local c=client(n,root,{language="en",settings={autoUpdate=false}})
        names.player=player
        active=c c.guild.scan()
        return c
    end
    local b
    local function count(c) local n=0 for k in pairs(c.guild.db.WISHLIST) do if k:sub(1,10)=="Wish Owner" then n=n+1 end end return n end
    local function fresh()
        for _,f in ipairs(frames) do f.events=nil end
        clients={}
        advance(120)
        for fn in pairs(pumps) do pumps[fn]=nil end
        order,real,acks={me,peer},{[me]=true,[peer]=true},0
        b=start(peer,server)
        for i=1,20 do
            local n="Wish Owner"..string.char(96+i)
            order[#order+1]=n
            b.guild.db.WISHLIST[n]={class="MAGE",wishlist={},equip={},tier="000000",updatedAt=1,rev=GetServerTime()*1000-i,by=n}
        end
        active=b b.guild.scan()
        local a=start(me,asker)
        run(14)
        return a
    end
    local a=fresh()
    active=a assert(a.guild.sync())
    local whole=run(90,function() return count(a)==20 and not a.guild.status() and not b.guild.status() end)
    assert(whole and count(a)==20,"a whole sync ends: "..count(a))
    local confirmed=acks
    local worst=0
    for _,at in ipairs(measure and {1,2,3,4,5,6} or {2,5}) do
        a=fresh()
        lines=0
        active=a a.guild.sync() run(at)
        real[me],clients=false,{b}
        local kept=count(a)
        run(47) -- a call the player never answered is held for 45 s
        worst=math.max(worst,lines)
        if not server then
            assert(not b.guild.exchanging() and b.guild.status()==nil,"nobody waits for the player who left")
            assert(count(a)==kept)
            -- The next login brings only the rest.
            real[me],clients=true,{a,b}
            run(12)
            active=a a.guild.sync()
            assert(run(90,function() return count(a)==20 and not b.guild.exchanging() end),"the rest arrives after the return")
        end
    end
    -- Log Out pressed with the sync under way: the sender stops before the player is gone.
    if not asker and not server then
        for _,at in ipairs({.4,2,5}) do
            a=fresh()
            lines=0
            active=a a.guild.sync() run(at)
            active=a a.guild.events.PLAYER_CAMPING() a.guild.events.PLAYER_LOGOUT()
            assert(not a.guild.exchanging())
            run(1)
            real[me],clients=false,{b}
            assert(not b.guild.exchanging(),"the sender lets go at once")
            run(47)
            assert(lines==0,"no line at all: "..lines)
        end
        -- The logout is cancelled: the sync starts again by itself.
        a=fresh()
        active=a a.guild.sync() run(5)
        active=a a.guild.events.PLAYER_CAMPING() run(5)
        assert(count(a)<20 and not a.guild.exchanging() and not a.guild.sync())
        active=a a.guild.events.LOGOUT_CANCEL()
        assert(run(90,function() return count(a)==20 and not a.guild.exchanging() end),"the rest after a cancelled logout")
        -- The sender logs out: the one who asked does not wait for them either.
        a=fresh()
        active=a a.guild.sync() run(5)
        assert(a.guild.exchanging())
        active=b b.guild.events.PLAYER_CAMPING() run(1)
        assert(not a.guild.exchanging())
    elseif not asker or not server then
        -- An old version passes over the farewell without an error.
        a=fresh()
        active=a a.guild.sync() run(5)
        local new=asker and b or a
        active=new new.guild.events.PLAYER_CAMPING() run(20)
        active=new new.guild.events.LOGOUT_CANCEL() run(1)
    end
    assert(not limit or worst<=limit,"lines in chat: "..worst)
    GetNumGuildMembers,GetGuildRosterInfo,GetGuildRosterShowOffline,C_EncodingUtil.SerializeCBOR,C_GuildInfo,
        C_ChatInfo.SendAddonMessage,ERR_CHAT_PLAYER_NOT_FOUND_S=unpack(saved,1,7)
    return worst,whole,confirmed
end
for _,late in ipairs({.3,2.5,false}) do
    local _,_,acks=testLeaver(nil,nil,late or nil,3)
    assert(acks>0)
end
for _,old in ipairs({OLD_ADDON,LAST_ADDON,RELEASED_ADDON}) do
    -- An old asker never confirms: it still gets everything, and the game's answer stops us.
    local _,_,acks=testLeaver(nil,old,.3,4)
    assert(acks==0)
    -- An old server did not offer it, so nothing unknown is sent there.
    _,_,acks=testLeaver(old,nil,.3)
    assert(acks==0)
end
print("Quick login and logout: three lines at most even when the game says nothing, the rest on the next login, 1.0.0, 1.0.9, 1.4.19 both ways OK")
