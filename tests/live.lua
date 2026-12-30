-- Run in an isolated runtime using the same frame stubs as smoke.lua.
local guild="Alpha"
function GetGuildInfo() return guild end
function UnitFactionGroup() return "Horde" end
function GetNumGuildMembers() return 3 end
local guildRanks={"Founder","Veteran","Council"}
function GetGuildRosterInfo(i)
    return names["raid"..i].."-Forever",guildRanks[i],({0,2,1})[i],60,nil,nil,nil,nil,true,nil,"MAGE"
end
local knownProfession=1
function GetProfessions() return knownProfession end
function GetProfessionInfo() return "Alchemy",nil,300,nil,nil,nil,171 end
function GetGuildBankTabInfo(tab) return "Supplies",123,tab~=3 end
local current=1
function GetCurrentGuildBankTab() return current end
function GetGuildBankItemInfo(t,i) if i==1 then return 123,5 end end
function GetGuildBankItemLink() return "item:279493:" end
function GetGuildBankMoney() return 10000 end
C_Item.GetItemIconByID=function() return 123 end
C_Spell={GetSpellName=function() return "Flask" end}
C_TradeSkillUI={IsTradeSkillReady=function() return true end,IsTradeSkillGuild=noop,IsTradeSkillLinked=noop,GetBaseProfessionInfo=function() return {professionID=171,skillLevel=300} end,
    GetAllRecipeIDs=function() return {31,32} end,GetRecipeInfo=function(id) return {learned=id==31} end}
local packets={}
local function pass(x) return x end
C_EncodingUtil={SerializeCBOR=function(p)
    packets[#packets+1]=p
    return tostring(#packets)..string.rep("A",p.c=="EVENT_CREATE" and 500 or p.v and 80 or 0)
end,DeserializeCBOR=function(x) return packets[tonumber(x:match("^%d+"))] end,
CompressString=pass,DecompressString=pass,EncodeBase64=pass,DecodeBase64=pass}
C_ChatInfo.RegisterAddonMessagePrefix=function() return 3 end
local pumps={}
C_Timer.NewTicker=function(_,fn)
    pumps[fn]=true
    return {Cancel=function() pumps[fn]=nil end}
end
local clients={}
local active
C_ChatInfo.SendAddonMessage=function(tag,msg,ch,to)
    if tag=="RMFSum" then return 0 end -- warlock summons: tests/summon.lua
    if tag=="RMFEat" then return 0 end -- mage water: tests/food.lua
    assert(tag=="FGH1" and #msg<=255 and not denied)
    assert(ch=="GUILD" or ch=="WHISPER" and to)
    if nextCode~=0 then local code=nextCode nextCode=0 return code end
    for _,c in ipairs(clients) do
        if c~=active and (not to or c.name==to) then c.receive(tag,msg,ch,active.name) end
    end
    return 0
end
local function client(n,root,db)
    root=root or addon
    local c={name=n,me={main="RDD",updatedAt=GetServerTime(),class="MAGE",equip={},wishlist={},tier="000000"},roster={}}
    RaidManagerForeverDB=db or {language="en",settings={uiTheme=n==names.raid1 and "classic" or "modern"}}
    for file in io.lines(root.."/"..addon..".toc") do
        file=file:gsub("\r","")
        if file:match("%.lua$") then assert(loadfile(root.."/"..file))(addon,c) end
    end
    c.language="en"
    c.Loot.init()
    c.guild.init()
    clients[#clients+1]=c
    return c
end
local a=client(names.raid1)
local b=client(names.raid2)
local g,h=a.guild,b.guild
local function tick(seconds)
    for i=1,seconds*4 do
        advance(.25)
        for fn in pairs(pumps) do
            for j=1,20 do
                local k,v=debug.getupvalue(fn,j)
                if k=="G" then for _,c in ipairs(clients) do if c.guild==v then active=c end end break end
            end
            fn()
        end
    end
end
tick(12)
assert(g.db.WISHLIST[b.name] and h.db.WISHLIST[a.name])
local before=#packets
local item=a.hints.HEAD[1]
a.assign(item,"HEAD",2)
a.assign(item,"HEAD")
tick(11)
assert(#packets==before and not next(g.db.dirty))
a.assign(item,"HEAD",2)
tick(4)
a.assign(item,"HEAD",3)
tick(5)
assert(not b.db[a.name].wishlist[item])
tick(2)
assert(b.db[a.name].wishlist[item].p==3)
assert(not h.put("ROSTERS","bad",{owner=b.name,core={},bench={},size=10,name="bad"},"ROSTER_UPD"))
g.put("ROSTERS","@"..b.name,{role="Raid Leader"},"ROSTER_UPD")
tick(1)
assert(h.edit() and not h.admin(b.name))
denied=true
local id=h.id()
h.put("ROSTERS",id,{owner=b.name,core={b.name},bench={},size=10,name="One"},"ROSTER_UPD",3)
h.move(id,a.name,"core")
tick(4)
assert(h.status()=="Queue" and not g.db.ROSTERS[id])
denied=false
nextCode=11
h.events.PLAYER_REGEN_ENABLED()
tick(1)
assert(h.status()=="Queue")
nextCode=3
-- Code 11 must recover even if the player receives no further restriction event.
tick(4)
assert(#g.db.ROSTERS[id].core==2 and not next(h.db.dirty))
local e=h.id()
local start=GetServerTime()+10
h.put("EVENTS",e,{owner=b.name,roster=id,raid="Barrow Deeps",size=10,title="Test Raid",startTs=start,endTs=start+900,
    invites={[a.name]="RDD",[b.name]="HEAL"}},"EVENT_CREATE")
tick(2)
assert(g.db.EVENTS[e].title=="Test Raid")
g.rsvp({id=e},"Confirmed")
tick(2)
assert(h.db.EVENTS["r:"..e..":"..a.name].status=="Confirmed")
h.recordRun({lockID="0-123",started=start,raid="Barrow Deeps",bosses={{name="Boss",players={[b.name]="MAGE"},at=start,distributed=true,guildKey=h.key,drops={}}}})
tick(22)
assert(g.view().events[1].lockID=="0-123")
local boss={name="Boss Two",players={[b.name]="MAGE"},at=start+15,drops={{id=279493,rows={},at=start+15}}}
b.Loot.run={lockID="0-123",started=start,raid="Barrow Deeps",bosses={boss}}
h.finish(boss)
tick(22)
assert(not boss.closed and g.view().events[1].loot.bosses[2].drops[1].id==279493,"a boss with an item left is on the event and stays open")
-- Several items in a row leave as one record.
do
    local before=#sent
    boss.drops[1].winner,boss.drops[1].awarded=b.name,start+20
    h.finish(boss) h.finish(boss)
    tick(10)
    assert(#sent==before,"the log waits for the next item")
    tick(12)
    assert(g.view().events[1].loot.bosses[2].drops[1].winner==b.name)
end
local final={name="Boss Three",players={[b.name]="MAGE"},at=start+30,drops={{id=279493,rows={},at=start+30,winner=b.name}}}
table.insert(b.Loot.run.bosses,final)
h.finish(final)
tick(22)
assert(g.view().events[1].loot.bosses[3].drops[1].winner==b.name)

-- The note travels with the profile and shows as plain one-line text.
do
    b.me.note="alts |cffff0000red\nbank"
    h.profile("PROFILE_UPD")
    tick(6)
    assert(g.db.WISHLIST[b.name].note==b.me.note,"the note reaches the other client")
    assert(g.person(b.name).note=="alts ||cffff0000red bank")
    b.me.note=nil
    h.profile("PROFILE_UPD")
    tick(6)
    assert(not g.db.WISHLIST[b.name].note and not g.person(b.name).note,"clearing the note travels too")
end

-- Roster progress: the best event per raid, kept on the roster after events are pruned.
assert(not g.db.ROSTERS[id].progress,"loot without a real encounter is not a kill")
for i,title in ipairs({"Chillhowl","Khalith the Dreadspinner"}) do
    local kill={name=title,players={[b.name]="MAGE"},at=start+30+i,drops={}}
    table.insert(b.Loot.run.bosses,kill)
    h.finish(kill)
end
tick(25)
assert(g.db.ROSTERS[id].progress["Barrow Deeps"]==2 and h.db.ROSTERS[id].progress["Barrow Deeps"]==2)
assert(g.view().groups[1].progress["Barrow Deeps"]==2)
do
    local run,kept=g.db.EVENTS["l:"..e],g.db.EVENTS[e]
    g.db.EVENTS["l:"..e],g.db.EVENTS[e]=nil,nil
    assert(g.progress(id)["Barrow Deeps"]==2,"the count survives pruned events")
    g.db.EVENTS["l:"..e],g.db.EVENTS[e]=run,kept
end

-- Roll bonus: one balance per roster and player, a journal of operations that only grows.
do
    local A,B=a.bonus,b.bonus
    local other="bonus-second"
    assert(h.put("ROSTERS",other,{owner=b.name,core={b.name},bench={},size=10,name="Two"},"ROSTER_UPD"))
    tick(2)
    assert(A.manages(id) and B.manages(id) and B.manages(other))
    assert(B.add(a.name,10,id)) tick(2)
    assert(A.balance(a.name,id)==10 and A.balance(a.name,other)==0,"one balance per roster")
    assert(A.add(a.name,-3,id)) tick(2)
    assert(B.balance(a.name,id)==7 and B.history(a.name,id)[1].by==a.name)
    -- Both give while chat is shut: nothing is lost and nothing counts twice.
    denied=true
    assert(A.add(a.name,5,id) and B.add(a.name,2,id))
    tick(2)
    assert(A.balance(a.name,id)==12 and B.balance(a.name,id)==9)
    denied=false
    g.events.PLAYER_REGEN_ENABLED() h.events.PLAYER_REGEN_ENABLED()
    tick(8)
    assert(A.balance(a.name,id)==14 and B.balance(a.name,id)==14,"both changes on both clients")
    -- A client that lost the journal gets all of it back from a sync.
    for key in pairs(h.db.BONUS) do h.db.BONUS[key]=nil end
    tick(20) assert(h.sync()) tick(15)
    assert(B.balance(a.name,id)==14,"the journal arrives with the sync")
    assert(#B.own(a.name)==1 and B.own(a.name)[1].name=="One")

    -- The raid's roster: from the event of a boss, then the Need roll takes the balance.
    a.Loot.run={raid="Barrow Deeps",bosses={{name="Boss",at=GetServerTime(),event=e,drops={}}}}
    assert(A.current()==id and select(2,A.current())=="event")
    local boss={name="Boss",at=GetServerTime(),wire=GetServerTime()}
    local function drop()
        return {id=279493,copy=1,rows={[a.name]={name=a.name,answer=1,use=true},[b.name]={name=b.name,answer=2,use=true}}}
    end
    B.add(b.name,6,id) tick(2)
    local d=drop()
    A.apply(boss,d)
    assert(d.rows[a.name].bonus==14 and not d.rows[b.name].bonus and A.balance(a.name,id)==0)
    tick(3)
    assert(B.balance(a.name,id)==0 and B.balance(b.name,id)==6 and B.history(a.name,id)[1].item==279493)
    A.add(a.name,4,id)
    d=drop()
    A.apply(boss,d)
    assert(not d.rows[a.name].bonus and A.balance(a.name,id)==4,"one roll is never written twice")

    -- A Raider may not give, by hand or by a crafted packet; the roll of a Raider who is the
    -- Master Looter still spends.
    g.put("ROSTERS","@"..b.name,{role="Raider"},"ROSTER_UPD") tick(2)
    assert(not B.manages(id) and not B.add(a.name,50,id))
    local forged={roster=id,player=b.name,n=500,at=GetServerTime(),rev=GetServerTime()*1000+100000,by=b.name}
    active=b
    h.message({c="BONUS_ADD",d="BONUS",k="forged",v=forged}) tick(3)
    assert(not g.db.BONUS.forged and A.balance(b.name,id)==6)
    b.Loot.run={raid="Barrow Deeps",bosses={{name="Boss",at=GetServerTime(),event=e,drops={}}}}
    active=b
    d={id=279493,copy=2,rows={[a.name]={name=a.name,answer=1,use=true}}}
    B.apply(boss,d)
    assert(d.rows[a.name].bonus==4) tick(3)
    assert(A.balance(a.name,id)==0 and B.balance(a.name,id)==0,"the spend of a Raider is accepted")
    g.put("ROSTERS","@"..b.name,{role="Raid Leader"},"ROSTER_UPD") tick(2)

    -- Points wait for the tick; a penalty takes the next Need by itself.
    local function need(n,use)
        local x={id=279493,copy=n,rows={[a.name]={name=a.name,answer=1,use=use}}}
        A.apply(boss,x)
        tick(3)
        return x.rows[a.name].bonus
    end
    A.add(a.name,9,id) tick(2)
    assert(not need(3) and A.balance(a.name,id)==9 and B.balance(a.name,id)==9,"no tick, nothing spent")
    -- Only the highest answer given spends points or takes a penalty; other ticks come off.
    local function two(n,mine,theirs)
        local x={id=279493,copy=n,rows={[a.name]={name=a.name,answer=mine,use=true},[b.name]={name=b.name,answer=theirs}}}
        A.apply(boss,x)
        tick(3)
        return x.rows[a.name]
    end
    local row=two(4,2,1)
    assert(not row.bonus and not row.use and A.balance(a.name,id)==9,"Upgrade below a Need spends nothing")
    row=two(5,3,2)
    assert(not row.bonus and not row.use and A.balance(a.name,id)==9,"nor Offspec below an Upgrade")
    row=two(6,2,4)
    assert(row.bonus==9 and row.use and B.balance(a.name,id)==0,"Upgrade with nobody above spends the points")
    A.add(a.name,-7,id) tick(2)
    row=two(7,3,1)
    assert(not row.bonus and A.balance(a.name,id)==-7,"a penalty waits below a higher answer")
    row=two(8,3,4)
    assert(row.bonus==-7 and B.balance(a.name,id)==0,"and takes an Offspec nobody outranks")
    A.add(a.name,9,id) tick(2)
    -- The raid leader's switches, for one player and for everybody: only the raid hears them.
    local ra,rb=a.raiding,b.raiding
    a.raiding,b.raiding=function() return true end,function() return true end
    assert(A.setOff(a.name,true)) tick(3)
    assert(A.off(a.name) and not A.enabled(a.name) and A.enabled(b.name))
    A.add(a.name,-12,id) tick(2)
    assert(not need(9,false) and A.balance(a.name,id)==-3,"penalty switched off for the player")
    assert(A.setOff(a.name,false) and A.setOff("*",true)) tick(3)
    assert(not A.enabled(a.name) and not A.enabled(b.name))
    assert(not need(10,false) and A.balance(a.name,id)==-3,"penalty switched off for everybody")
    A.add(a.name,12,id) tick(2)
    assert(need(11,true)==9 and A.balance(a.name,id)==0,"chosen points cannot be blocked")
    A.reset()
    assert(A.enabled(a.name),"leaving the raid forgets the switches")
    A.hearOff(b.name,"0"..a.name,true)
    assert(not A.enabled(a.name))
    A.hearOff(b.name,"reset",false)
    assert(not A.enabled(a.name),"only the group leader resets")
    A.hearOff(b.name,"reset",true)
    assert(A.enabled(a.name))
    for _,v in pairs(a.guild.db.BONUS) do assert(v.n) end
    a.raiding,b.raiding=ra,rb

    -- Without an event: the only roster of a raid leader, a choice between several.
    b.Loot.run=nil
    local got,why=B.current()
    assert(not got and why=="several")
    h.delete("ROSTERS",other) tick(2)
    assert(B.current()==id and select(2,B.current())=="own")
    -- The calendar alone, before the first boss.
    local info=GetInstanceInfo
    GetInstanceInfo=function() return "The Barrow Deeps","raid",9,nil,nil,nil,nil,3052 end
    a.roster={[a.name]={unit="player",class="MAGE"},[b.name]={unit="raid2",class="MAGE"}}
    got,why=A.current()
    assert(got==id and why=="event",tostring(why))
    GetInstanceInfo=info
    a.roster={}

    -- The leader's choice is followed; another raid leader only fills a gap.
    A.hear(b.name,id,true)
    assert(A.current()==id)

    -- Balances of the earlier version wait on the lockout until its roster is known.
    a.Loot.run=nil
    local old={key="old",lockID="9-9",raid="Barrow Deeps",started=GetServerTime(),bosses={},bonus={[b.name]=8}}
    a.Loot.history={old=old}
    A.migrate()
    local count=A.left()
    assert(count==1 and old.bonus[b.name]==8,"no roster, nothing moves")
    old.bosses={{name="Boss",at=GetServerTime(),event=e,drops={}}}
    A.migrate() A.migrate()
    assert(not old.bonus and A.left()==0 and A.balance(b.name,id)==14) tick(3)
    assert(B.balance(b.name,id)==14)
    a.Loot.history={}

    -- The window: controls for a raid leader, own balances for a Raider, both languages.
    for _,lang in ipairs({"uk","en"}) do
        a.language,b.language=lang,lang
        a.Loot.openBonus() b.Loot.openBonus()
        assert(a.Loot.bonusWindow:IsShown() and b.Loot.bonusWindow.roster:IsShown())
    end
    g.put("ROSTERS","@"..b.name,{role="Raider"},"ROSTER_UPD") tick(2)
    b.Loot.openBonus()
    assert(not b.Loot.bonusWindow.roster:IsShown())
    g.put("ROSTERS","@"..b.name,{role="Raid Leader"},"ROSTER_UPD") tick(2)
    a.Loot.bonusWindow:Hide() b.Loot.bonusWindow:Hide()
    a.language,b.language="en","en"
end
print("Roll bonus: per roster journal, merge of two clients, spending, rights, roster of the raid and old balances OK")

for i=1,3 do
    current=i
    g.events.GUILDBANKFRAME_OPENED()
    g.events.GUILDBANKBAGSLOTS_CHANGED()
    g.events.GUILDBANKFRAME_CLOSED()
    tick(1)
end
assert(h.db.BANK.snapshot.tabs[1] and h.db.BANK.snapshot.tabs[2] and not h.db.BANK.snapshot.tabs[3])
local recipeLines={[31]=171,[33]=171,[34]=171,[35]=171}
C_TradeSkillUI.GetProfessionInfoByRecipeID=function(id) return {professionID=recipeLines[id] or 0} end
g.events.TRADE_SKILL_SHOW()
g.events.NEW_RECIPE_LEARNED(33)
tick(5)
assert(not g.db.PROFS[a.name] and a.me.recipeCache[171].recipes[33],"nothing is shared before the player chooses")
a.me.recipeCache[171].recipes[33]=nil
g.shareJobs(g.localJobs())
tick(2)
assert(h.db.PROFS[a.name].jobs[171].recipes[31])
h.db.PROFS[a.name]=nil
assert(h.sync())
tick(10)
assert(h.db.PROFS[a.name] and not h.status())
for i=1,21 do
    g.put("PROFS",a.name,{jobs={[171]={skill=i,recipes={[31]=true}}}},"PROFS_UPD")
    tick(1)
end
assert(#g.db.log["PROFS:"..a.name]==20)
local delta=false
for _,p in ipairs(packets) do if p.d=="PROFS" and p.chain then delta=true end end
assert(delta and #h.db.log["PROFS:"..a.name]==20)
assert(h.db.PROFS[a.name].jobs[171].skill==21)
do -- A learned recipe joins the shared profession without the window.
    local function theirs() return h.db.PROFS[a.name].jobs[171].recipes end
    local function waiting() return g.db.dirty["PROFS:"..a.name] end
    g.events.NEW_RECIPE_LEARNED(33)
    assert(g.db.PROFS[a.name].jobs[171].recipes[33] and waiting(),"stored and queued at once")
    tick(5)
    assert(theirs()[33] and theirs()[31] and not waiting())
    local rev=g.db.PROFS[a.name].rev
    g.events.NEW_RECIPE_LEARNED(33) g.events.SKILL_LINES_CHANGED() g.scan() tick(5)
    assert(g.db.PROFS[a.name].rev==rev,"nothing new, nothing sent")

    -- Learned in lockdown, then the session is lost before it could be sent.
    denied=true
    g.events.NEW_RECIPE_LEARNED(34)
    tick(5)
    assert(waiting() and not theirs()[34])
    -- Leaving the guild key and coming back drops the send queue, as a reload does.
    -- The clients share one global in this harness, so give this one its own root.
    local home,root=guild,RaidManagerForeverDB
    RaidManagerForeverDB={guilds={[g.key]=g.db}}
    guild="Elsewhere" g.scan() guild=home
    denied=false
    g.scan() tick(12)
    RaidManagerForeverDB=root
    assert(theirs()[34] and not waiting(),"the saved queue is sent later")

    -- A channel throttle keeps the part queued.
    nextCode=8
    g.events.LEARNED_SPELL_IN_SKILL_LINE(31)
    g.events.NEW_RECIPE_LEARNED(35)
    tick(12)
    assert(theirs()[35] and not waiting())

    -- The game may not know the recipe's profession yet: it waits, saved.
    g.events.NEW_RECIPE_LEARNED(36)
    assert(a.me.newRecipes[36] and not g.db.PROFS[a.name].jobs[171].recipes[36])
    recipeLines[36]=171
    g.events.SKILL_LINES_CHANGED()
    tick(5)
    assert(theirs()[36] and not a.me.newRecipes)
    -- A spell that is not a learned recipe is ignored.
    g.events.LEARNED_SPELL_IN_SKILL_LINE(32)
    assert(not a.me.newRecipes and not g.db.PROFS[a.name].jobs[171].recipes[32])

    -- A newly learned profession joins by itself; an unticked old one does not.
    local getProfessions,getInfo=GetProfessions,GetProfessionInfo
    local lines={[1]={"Alchemy",300,171},[2]={"Herbalism",1,182}}
    GetProfessions=function() return 1,2 end
    GetProfessionInfo=function(i) return lines[i][1],nil,lines[i][2],nil,nil,nil,lines[i][3] end
    g.events.SKILL_LINES_CHANGED()
    tick(5)
    assert(h.db.PROFS[a.name].jobs[182] and theirs()[33])
    g.shareJobs({g.localJobs()[1]}) tick(5)
    g.events.SKILL_LINES_CHANGED() tick(5)
    assert(g.db.PROFS[a.name].jobs[171] and not g.db.PROFS[a.name].jobs[182])
    GetProfessions,GetProfessionInfo=getProfessions,getInfo
    g.events.SKILL_LINES_CHANGED() tick(5)
    -- The update button is live only while something is not shared.
    local skill=300
    GetProfessionInfo=function() return "Alchemy",nil,skill,nil,nil,nil,171 end
    a.toggle()
    local H=a.hub
    local function button(label)
        for _,w in ipairs(H.body.pool.button) do
            if w:visible() and w.label:GetText()==label then return w end
        end
    end
    local function shows(label)
        for _,w in ipairs(H.body.pool.label) do
            if w:visible() and w:GetText()==label then return true end
        end
    end
    active=a H.go(4) tick(12)
    g.updateJobs() tick(5) H.redraw()
    assert(g.shareState()=="current" and shows("Up to date"))
    assert(not button("Sync professions").enabled and not button("Sync professions").action)
    -- A skill point is a difference, but is not sent by itself.
    local rev=g.db.PROFS[a.name].rev
    skill=301
    g.events.SKILL_LINES_CHANGED() tick(5)
    assert(g.db.PROFS[a.name].rev==rev and shows("Changes to share") and button("Sync professions").enabled)
    denied=true
    button("Sync professions").action()
    tick(2)
    assert(shows("Waiting to send") and not button("Sync professions").enabled)
    denied=false
    g.events.PLAYER_REGEN_ENABLED() tick(8)
    assert(h.db.PROFS[a.name].jobs[171].skill==301 and shows("Up to date"))
    -- Reaching 300 is sent by itself; gathering has no new recipe to carry it.
    skill=299
    g.events.SKILL_LINES_CHANGED() g.updateJobs() tick(5)
    assert(h.db.PROFS[a.name].jobs[171].skill==299)
    skill=300
    g.events.SKILL_LINES_CHANGED() tick(5)
    assert(h.db.PROFS[a.name].jobs[171].skill==300)
    GetProfessionInfo=getInfo
    g.events.SKILL_LINES_CHANGED() g.updateJobs() tick(5)
    H.go(1)
    a.toggle()
    -- Later scenarios write their own records by hand.
    a.me.recipeCache[171].recipes={[31]=true}
end
a.toggle()
local H=a.hub
assert(H.rankBadge.label:GetText()=="Founder")
guildRanks[1]="Guild Captain"
g.scan()
tick(1)
assert(H.rankBadge.label:GetText()=="Guild Captain" and g.role(a.name)=="Guild Master")
assert(h.members[b.name].rankName=="Veteran" and h.role(b.name)=="Raid Leader")
assert(g.trades().index[b.name] and not g.trades().index[names.raid3])
H.go(2)
local function hasLabel(list, name)
    for _,label in ipairs(list.pool.label or {}) do
        if label:visible() and tostring(label:GetText()):find(name,1,true) then return true end
    end
    for _,b in ipairs(list.pool.button or {}) do
        if b:visible() and tostring(b.label:GetText()):find(name,1,true) then return true end
    end
    return false
end
assert(not hasLabel(H.body.scrolls.guild,names.raid3) and not H.body.pool.check[1].checked)
click("Show players without the addon")
assert(hasLabel(H.body.scrolls.guild,names.raid3) and H.body.pool.check[1].checked)
assert(not g.trades().index[names.raid3])
click("Show players without the addon")
assert(not hasLabel(H.body.scrolls.guild,names.raid3))
assert(a.ThemeManager.theme=="hybrid" and b.ThemeManager.theme=="modern")
assert(g.settings.uiTheme=="hybrid" and h.settings.uiTheme=="modern")
local packetCount=#packets
for _,theme in ipairs({"modern","hybrid"}) do
    a.ThemeManager.apply(theme)
    assert(a.ThemeManager.theme==theme and g.settings.uiTheme==theme)
    for i=1,7 do H.go(i) end
    H.win:ClearAllPoints()
    H.win:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",36,696)
    local anchorX,anchorY=H.win.x*H.win:GetScale(),H.win.y*H.win:GetScale()
    local function scaleButton(scale)
        for _,w in ipairs(H.body.scrolls.settings.pool.button) do
            if w:visible() and w.label:GetText()==scale.."%" then return w end
        end
    end
    for scale=65,115,5 do
        local button=assert(scaleButton(scale))
        button.scripts.OnClick(button,"LeftButton")
        assert(g.settings.uiScale==scale and H.win:GetScale()<=scale/100)
        assert(scaleButton(scale).variant=="on")
        assert(math.abs(H.win.x*H.win:GetScale()-anchorX)<.001)
        assert(math.abs(H.win.y*H.win:GetScale()-anchorY)<.001)
        for _,frame in ipairs({H.raids,H.shell.frame,H.body.frame,H.dock.frame,H.dialog.frame}) do
            assert(frame:GetScale()==1)
        end
    end
    click("Reset to 85%")
    assert(g.settings.uiScale==85 and scaleButton(85).variant=="on")
end
assert(#packets==packetCount)

local function testProfessionRendering()
    local oldView,oldSpell=g.view,C_Spell.GetSpellName
    local oldMine,oldOther=g.db.PROFS[a.name],g.db.PROFS[b.name]
    local foreign="Former Member"
    local mine,other={},{}
    for i=1,900 do mine[10000+i]=true end
    for i=1,800 do other[20000+i]=true end
    g.db.PROFS[a.name]={jobs={[171]={skill=300,recipes=mine}}}
    g.db.PROFS[b.name]={jobs={[202]={skill=300,recipes=other}}}
    g.db.PROFS[foreign]=g.db.PROFS[b.name]
    local lookups=0
    C_Spell.GetSpellName=function(id) lookups=lookups+1 return "Recipe "..id end
    g.view=function() error("Professions must not assemble calendar or roster data") end
    assert(not g.trades().index[foreign])
    H.go(4)
    local list=H.body.scrolls.personal
    assert(list.limit>13000 and #list.pool.button<40 and lookups==900)
    assert(hasLabel(list,"Recipe 10001"))
    list:scrollTo(list.limit)
    assert(not hasLabel(list,"Recipe 10001") and hasLabel(list,"Recipe 10900"))
    -- Scrolling one list must never paint its rows into the other pane.
    assert(not hasLabel(H.body.scrolls.players,"Recipe "))
    H.body.scrolls.players:scrollTo(H.body.scrolls.players.limit)
    assert(not hasLabel(list,a.name) and hasLabel(list,"Recipe 10900"))
    H.redraw()
    assert(lookups==900 and #list.pool.button<40)
    -- Hover shows the standard tooltip; Shift+click links the crafted item or the spell.
    local saved={C_TradeSkillUI.GetRecipeOutputItemData,C_Spell.GetSpellLink,IsShiftKeyDown,ChatFrameUtil,GameTooltip.SetSpellByID,GameTooltip.SetItemByID}
    local tip,linked
    C_TradeSkillUI.GetRecipeOutputItemData=function(id) if id%2==0 then return {itemID=id+1} end return {} end
    C_Spell.GetSpellLink=function(id) return "|Hspell:"..id.."|h" end
    ChatFrameUtil={LinkItem=function(item,link) linked=item or link end}
    GameTooltip.SetSpellByID=function(_,id) tip="spell"..id end
    GameTooltip.SetItemByID=function(_,id) tip="item"..id end
    local function cell(name)
        for _,b in ipairs(list.pool.button) do if b:visible() and b.label:GetText()==name then return b end end
    end
    list:scrollTo(0)
    local even,odd=assert(cell("Recipe 10002")),assert(cell("Recipe 10001"))
    even.label.IsMouseOver,odd.label.IsMouseOver=function() return true end,function() return true end
    even.scripts.OnEnter(even) assert(tip=="item10003")
    odd.scripts.OnEnter(odd) assert(tip=="spell10001")
    IsShiftKeyDown=function() return true end
    even.scripts.OnClick(even,"LeftButton") assert(linked==10003)
    odd.scripts.OnClick(odd,"LeftButton") assert(linked=="|Hspell:10001|h")
    C_TradeSkillUI.GetRecipeOutputItemData,C_Spell.GetSpellLink,IsShiftKeyDown,ChatFrameUtil,GameTooltip.SetSpellByID,GameTooltip.SetItemByID=
        saved[1],saved[2],saved[3],saved[4],saved[5],saved[6]
    click("By profession")
    assert(lookups==900)
    click("Engineering")
    list=H.body.scrolls.crafts
    assert(list.limit>33000 and #list.pool.button<30 and lookups==1700)
    list:scrollTo(list.limit)
    assert(hasLabel(list,"Recipe ") and not hasLabel(H.body.scrolls.makers,"Recipe "))
    H.redraw()
    assert(lookups==1700 and #list.pool.button<30 and list.offset==list.limit)
    click("By player")
    g.view,C_Spell.GetSpellName=oldView,oldSpell
    g.db.PROFS[a.name],g.db.PROFS[b.name],g.db.PROFS[foreign]=oldMine,oldOther,nil
    H.go(7)
end
testProfessionRendering()
click("Auto Sync")
assert(g.settings.autoUpdate==false)
click("Manage permissions")
assert(H.body.scrolls.rights)
H.go(2)
click("Create event")
-- The only raid of this size is preselected.
assert(H.dialog.raidPicker.label:GetText()=="Barrow Deeps")
click("Create event and notify")
assert(#g.view().events==2)
h.delete("EVENTS",e)
tick(2)
assert(g.db.EVENTS[e].deleted)

do -- Start invites: beacon, late login, whitelist accept and the five-man limit.
    local saved={IsInGroup,IsInRaid,UnitIsGroupLeader,GetNumGroupMembers,GetGuildRosterInfo}
    local grouped,raided,leading,count=false,false,true,0
    IsInGroup=function(category) return category~=2 and grouped end
    IsInRaid=function() return raided end
    UnitIsGroupLeader=function() return leading end
    GetNumGroupMembers=function() return count end
    local invited,converted,accepts,hidden,dialog={},0,0,0,{}
    C_PartyInfo={InviteUnit=function(n) invited[#invited+1]=n end,ConvertToRaid=function() converted=converted+1 end}
    AcceptGroup=function() accepts=accepts+1 end
    StaticPopup_FindVisible=function() return dialog end
    StaticPopup_Hide=function() hidden=hidden+1 end
    local said
    a.say,b.say=function() end,function(text) said=text end
    local i,j=g.invites,h.invites
    local id=g.id()
    local ts=GetServerTime()
    g.put("EVENTS",id,{owner=a.name,roster=next(g.db.ROSTERS),raid="Barrow Deeps",size=10,title="Invite night",
        startTs=ts+600,endTs=ts+7200,invites={[b.name]="HEAL"}},"EVENT_CREATE")
    tick(2)
    assert(h.db.EVENTS[id])
    local key="i:"..id
    j.start(id)
    assert(not h.db.EVENTS[key],"a raid leader cannot collect for someone else's event")

    i.start(id)
    tick(2)
    local beacon=h.db.EVENTS[key]
    assert(beacon and beacon.active and beacon.rl==a.name)
    local popup=RaidManagerForeverInvitePopup
    assert(not popup or not popup:IsShown(),"pending players see nothing")
    h.rsvp({id=id},"Confirmed")
    tick(2)
    popup=RaidManagerForeverInvitePopup
    assert(popup and popup:IsShown() and popup.pulse:IsPlaying() and popup.role:GetText()=="HEAL")
    assert(popup.name:GetText()=="Invite night" and popup.info:GetText()=="RL: "..a.name)
    local function press(icon,key) active=b icon.scripts.OnClick(icon,key) tick(1) end
    -- The letter by the minimap: blinks for five seconds, then only waits.
    local icon=b.notify.button("invite")
    assert(icon:IsShown() and icon.pulse:IsPlaying())
    tick(6)
    assert(icon:IsShown() and not icon.pulse:IsPlaying())
    popup.close.scripts.OnClick(popup.close,"LeftButton")
    tick(1)
    assert(not popup:IsShown() and icon:IsShown(),"a closed popup leaves the icon")
    press(icon,"LeftButton")
    assert(popup:IsShown() and icon:IsShown() and not icon.pulse:IsPlaying())
    press(icon,"RightButton")
    assert(popup:IsShown() and not icon:IsShown(),"right click removes only the icon")
    i.stop(id) tick(2)
    assert(not h.db.EVENTS[key].active)
    i.start(id) tick(2)
    assert(popup:IsShown(),"a new beacon revision reopens the popup")
    assert(icon:IsShown() and icon.pulse:IsPlaying(),"and is new news for the icon")

    -- Another group: never leave it, just ask.
    grouped=true
    j.join(id) tick(1)
    assert(said=="Leave your current group first." and #invited==0)
    assert(popup.info:GetText()=="Leave your current group first.")
    grouped=false

    -- No answer in 15 seconds restores the button.
    local send=C_ChatInfo.SendAddonMessage
    C_ChatInfo.SendAddonMessage=function() return 0 end
    j.join(id) tick(1)
    assert(popup.join.label:GetText()=="Waiting..." and not popup.join.enabled and not popup.pulse:IsPlaying())
    tick(16)
    assert(popup.join.enabled and popup.info:GetText()=="No response from Raid Leader.")
    C_ChatInfo.SendAddonMessage=send

    -- Join can outrun the Confirm that offered it: the request itself is the confirmation.
    local answer="r:"..id..":"..b.name
    local record=g.db.EVENTS[answer]
    g.db.EVENTS[answer]=nil
    j.join(id) tick(2)
    assert(invited[#invited]==b.name,"the leader turned away a player who was offered Join")
    g.db.EVENTS[answer]=record
    h.events.PARTY_INVITE_REQUEST("Some Stranger")
    assert(accepts==0)
    h.events.PARTY_INVITE_REQUEST(a.name.."-OtherRealm")
    assert(accepts==1 and dialog.inviteAccepted==1 and hidden==0)
    h.events.PARTY_INVITE_REQUEST(a.name)
    assert(accepts==1,"the whitelist is single use")
    grouped=true
    b.roster[a.name]={unit="raid2"}
    j.roster() tick(1)
    assert(hidden==1 and not popup:IsShown())
    grouped=false
    b.roster={}

    -- Twelve requests while the leader is still solo.
    a.roster={[b.name]={}}
    i.stop(id) i.start(id) tick(2)
    invited,converted={},0
    for n=1,12 do
        local name="Extra Player"..n
        g.members[name]={rank=3,online=true,class="MAGE"}
        g.db.EVENTS["r:"..id..":"..name]={event=id,player=name,status="Confirmed",ts=ts,rev=n,by=name}
        i.request(name,id)
        i.request(name,id)
    end
    assert(#invited==4 and converted==0,#invited)
    grouped,count=true,2
    a.roster["Extra Player1"]={}
    i.roster()
    assert(converted>0 and #invited==4)
    raided=true
    i.roster()
    tick(3)
    assert(#invited==12,"players beyond the event size are still invited: "..#invited)
    local seen={}
    for _,name in ipairs(invited) do assert(not seen[name]) seen[name]=true end
    count=40
    local before=#packets
    g.members["Extra Late"]={rank=3,online=true,class="MAGE"}
    g.db.EVENTS["r:"..id..":Extra Late"]={event=id,player="Extra Late",status="Confirmed",ts=ts,rev=99,by="Extra Late"}
    i.request("Extra Late",id)
    local full
    for n=before+1,#packets do full=full or packets[n].c=="INV_ERR" and packets[n].r=="FULL" end
    assert(full and #invited==12)

    -- Leaving the raid ends the beacon.
    grouped,raided,count=false,false,0
    i.roster() tick(2)
    assert(not g.db.EVENTS[key].active and not h.db.EVENTS[key].active)
    for name in pairs(g.members) do if name:find("^Extra ") then g.members[name]=nil end end
    for k,v in pairs(g.db.EVENTS) do if v.player and v.player:find("^Extra ") then g.db.EVENTS[k]=nil end end

    -- A confirmed player who logs in later is handed the beacon directly.
    a.roster={}
    local info=GetGuildRosterInfo
    local away=true
    GetGuildRosterInfo=function(n)
        local r={info(n)}
        if r[1] and r[1]:gsub("%-.*$","")==b.name and away then r[9]=false end
        return unpack(r,1,11)
    end
    g.scan()
    i.start(id)
    tick(2)
    h.db.EVENTS[key]=nil
    local auto=h.settings.autoUpdate
    h.settings.autoUpdate=false
    away=false
    g.scan()
    tick(5)
    assert(h.db.EVENTS[key] and h.db.EVENTS[key].active and popup:IsShown())
    h.settings.autoUpdate=auto
    GetGuildRosterInfo=info

    -- A player's guild roster is a cache: only a request brings a login into it. The leader
    -- asks every 15 seconds; a waiting player has to ask too, or the popup is judged by old news.
    local guildInfo=C_GuildInfo
    C_GuildInfo={GuildRoster=function()
        local caller=debug.getinfo(2,"f").func
        for n=1,20 do
            local key,value=debug.getupvalue(caller,n)
            if key=="G" and value==h then
                C_Timer.After(1,function() h.members[a.name].online=true h.invites.update() end)
            end
        end
    end}
    a.roster,b.roster={},{}
    h.members[a.name].online=false
    tick(95)
    assert(popup:IsShown(),"the popup left with the leader online")
    -- Signing up later than a minute after the leader started.
    h.rsvp({id=id},"Declined") tick(70)
    h.members[a.name].online=false
    h.rsvp({id=id},"Confirmed") tick(5)
    assert(popup:IsShown(),"a late signup saw no popup")
    -- A beacon lost on the way (loading screen, lockdown) comes again, old revision and all.
    h.db.EVENTS[key]=nil
    h.invites.update() tick(1)
    assert(not popup:IsShown())
    local sent=#packets
    tick(35)
    assert(h.db.EVENTS[key] and h.db.EVENTS[key].active and popup:IsShown(),"a lost beacon never came back")
    local beats=0
    for n=sent+1,#packets do
        local p=packets[n]
        if p.k==key then
            beats=beats+1
            assert(p.c=="SYNC_DATA" and p.d=="EVENTS" and p.v.rev==g.db.EVENTS[key].rev,"the repeat is the usual record")
        end
    end
    assert(beats>=1 and beats<=2,beats)
    C_GuildInfo=guildInfo

    -- Header and calendar controls.
    i.stop(id) tick(2)
    assert(not popup:IsShown())
    local H=a.hub
    if not a.mainVisible() then a.toggle() end
    H.go(3) tick(1)
    local function headerText() return H.inviteButton and H.inviteButton:visible() and H.inviteButton.label:GetText() end
    assert(headerText()=="Start invites",tostring(headerText()))
    H.inviteButton.scripts.OnClick(H.inviteButton,"LeftButton")
    tick(2)
    assert(g.db.EVENTS[key].active and headerText()=="Stop invites")
    H.inviteButton.scripts.OnEnter(H.inviteButton)
    H.inviteButton.scripts.OnClick(H.inviteButton,"LeftButton")
    tick(2)
    assert(not g.db.EVENTS[key].active and headerText()=="Start invites")

    -- Deleting the event removes its beacon.
    i.start(id) tick(2)
    g.delete("EVENTS",id) tick(3)
    assert(not g.db.EVENTS[key] and not h.db.EVENTS[key] and not popup:IsShown())
    IsInGroup,IsInRaid,UnitIsGroupLeader,GetNumGroupMembers,GetGuildRosterInfo=unpack(saved)
    print("Start invites: beacon rights, popup rules, late login, whitelist, five-man queue, 40 cap and stop OK")
end
do -- Usury: two keys, two signers, strikethrough history and cleanup.
    local x,y=a.usury,b.usury
    local function press(c,label)
        for _,w in ipairs(c.hub.body.scrolls.debts.pool.button) do
            if w:visible() and w.label:GetText()==label then w.scripts.OnClick(w,"LeftButton") tick(2) return end
        end
        error("debt button not found "..label)
    end
    local function show(c)
        active=c
        if not c.mainVisible() then c.toggle() end
        c.hub.go(6)
    end
    local function only(c) return c.usury.entries()[1] end
    active=a
    local made=x.create(b.name,2500000,"Mount")
    assert(made) tick(3)
    local key,answer="1:"..made.id,"2:"..made.id
    assert(h.db.DEBTS[key].amount==2500000 and only(b).state=="PENDING")
    assert(x.badge()==0 and y.badge()==1 and x.totals()==0)
    local icon=b.notify.button("debt")
    assert(icon:IsShown() and icon.pulse:IsPlaying())
    tick(6)
    assert(icon:IsShown() and not icon.pulse:IsPlaying())
    active=b icon.scripts.OnClick(icon,"LeftButton") tick(1)
    assert(not icon:IsShown() and b.hub.section==6 and y.badge()==1)
    y.notify() assert(not icon:IsShown() and next(h.settings.notifyRead),"read stays read")
    -- Neither side can write the other's half.
    local forged=g.copy(h.db.DEBTS[key])
    active=b
    forged.amount=100
    assert(not h.put("DEBTS",key,forged))
    forged.amount,forged.settledAt=2500000,GetServerTime()
    assert(not h.put("DEBTS",key,forged))
    active=a
    assert(not g.put("DEBTS",answer,{debt=made.id,borrower=b.name,state="APPROVED",updatedAt=GetServerTime()}))
    show(b)
    press(b,"Approve")
    assert(only(a).state=="ACTIVE" and x.totals()==2500000 and select(2,y.totals())==2500000)
    active=a
    assert(not g.put("DEBTS",key,{id=made.id,lender=a.name,borrower=b.name,deleted=true,deletedAt=GetServerTime()}))
    show(b)
    press(b,"Money sent")
    assert(only(a).state=="SENT" and x.badge()==1)
    press(b,"Undo")
    assert(only(a).state=="ACTIVE")
    press(b,"Money sent")
    show(a)
    press(a,"Money received")
    assert(only(a).state=="SETTLED" and only(b).state=="SETTLED" and x.totals()==0 and y.badge()==0)
    local rules=0
    for _,w in ipairs(a.hub.body.scrolls.debts.pool.rule) do if w:visible() then rules=rules+1 end end
    assert(rules==2)
    active=b
    assert(not h.put("DEBTS",answer,{debt=made.id,borrower=b.name,state="APPROVED",updatedAt=GetServerTime()}))

    -- A rejected request stays private and the lender can dismiss it.
    advance(1)
    active=a
    local second=x.create(b.name,100,"") tick(3)
    show(b)
    press(b,"Reject")
    assert(g.db.DEBTS["2:"..second.id].state=="DECLINED")
    assert(x.totals()==0)
    show(a)
    press(a,"Dismiss debt")
    assert(g.db.DEBTS["1:"..second.id].deleted and h.db.DEBTS["1:"..second.id].deleted)
    assert(#x.entries()==1 and #y.entries()==1)

    -- A client without the history pulls both halves, lender record first.
    h.db.DEBTS={}
    advance(30)
    active=b
    assert(h.sync()) tick(40)
    assert(h.db.DEBTS[key] and h.db.DEBTS[answer] and only(b).state=="SETTLED")

    -- Thirty days after settlement both keys go; open debts never expire.
    active=a
    local open=x.create(b.name,100,"") tick(3)
    g.db.DEBTS["1:"..open.id].createdAt=GetServerTime()-90*86400
    g.db.DEBTS[key].settledAt=GetServerTime()-2592001
    g.scan()
    assert(not g.db.DEBTS[key] and not g.db.DEBTS[answer] and g.db.DEBTS["1:"..open.id])
    active=a
    assert(x.create(a.name,100,"")==nil)
    h.db.DEBTS[key].settledAt=GetServerTime()-2592001
    h.scan()
    assert(not h.db.DEBTS[key])
    show(a) a.hub.go(2)
    show(b) b.hub.go(2)
    print("Usury: signed halves, full cycle, rejection, pull sync order and retention OK")
end
do -- Optional tabs: a switched-off domain neither leaves nor enters; others do.
    local off={"PROFS","BANK","DEBTS"}
    local wire={}
    local send=C_ChatInfo.SendAddonMessage
    C_ChatInfo.SendAddonMessage=function(tag,msg,ch,to)
        local id=msg:match("^1~%d+~1~%d+~(%d+)")
        if id then wire[#wire+1]={from=active.name,p=packets[tonumber(id)]} end
        return send(tag,msg,ch,to)
    end
    -- What client "name" put on the wire about the switched-off domains.
    local function leaked(name)
        for _,m in ipairs(wire) do
            local p=m.p
            for _,d in ipairs(off) do
                if m.from==name and (p.d==d or p.h and p.h[d] or p.m and p.m[d]) then return p.c.." "..d end
                for _,r in ipairs(m.from==name and p.keys or {}) do
                    if r[1]==d then return p.c.." "..d end
                end
            end
        end
    end
    local function jobs(skill) return {jobs={[171]={skill=skill,recipes={[31]=true}}}} end
    local count=5
    local itemInfo=GetGuildBankItemInfo
    GetGuildBankItemInfo=function(t,i) if i==1 then return 123,count end end
    local function scanBank(c,tab,n)
        current,count=tab,n
        c.guild.events.GUILDBANKFRAME_OPENED()
        c.guild.events.GUILDBANKBAGSLOTS_CHANGED()
        c.guild.events.GUILDBANKFRAME_CLOSED()
    end
    local function stack(c,tab) return c.guild.db.BANK.snapshot.tabs[tab].slots[1].n end
    local function debts(c,comment)
        for _,e in ipairs(c.usury.entries()) do if e.comment==comment then return e end end
    end
    advance(30)
    for _,d in ipairs(off) do g.setShares(d,false) end
    tick(1)
    wire={}

    -- Mine stay with me...
    g.put("PROFS",a.name,jobs(311),"PROFS_UPD")
    scanBank(a,1,11)
    assert(a.usury.create(b.name,500,"held by me"))
    tick(5)
    assert(h.db.PROFS[a.name].jobs[171].skill~=311 and stack(b,1)~=11 and not debts(b,"held by me"))
    assert(g.db.dirty["PROFS:"..a.name] and g.db.dirty["BANK:snapshot"] and not g.status())
    -- ...also when guildmates come back online.
    g.online=false g.scan() tick(3)
    -- ...and theirs do not reach me.
    h.put("PROFS",b.name,jobs(322),"PROFS_UPD")
    advance(1)
    scanBank(b,2,22)
    assert(b.usury.create(a.name,700,"made while I was away"))
    tick(5)
    assert((g.db.PROFS[b.name] or jobs(0)).jobs[171].skill~=322 and stack(a,2)~=22)
    assert(not debts(a,"made while I was away") and a.usury.badge()==0)

    -- The other domains keep working, live and through a pull sync, both ways.
    local rid=g.id()
    g.put("ROSTERS",rid,{owner=a.name,core={},bench={},size=10,name="Still shared"},"ROSTER_UPD")
    tick(3)
    assert(h.db.ROSTERS[rid])
    h.db.ROSTERS[rid]=nil
    advance(30)
    active=b assert(h.sync()) tick(20)
    assert(h.db.ROSTERS[rid] and not h.status(),"a partial peer still serves the rest")
    local mine=g.db.ROSTERS[rid]
    g.db.ROSTERS[rid]=nil
    advance(30)
    active=a assert(g.sync()) tick(20)
    assert(g.db.ROSTERS[rid] and g.db.ROSTERS[rid].rev==mine.rev and not g.status())
    assert(not g.sync(true),"bank data cannot be requested")
    advance(30)
    active=b h.sync(true) tick(12)
    assert(not h.status(),"a bank request must not hang")
    assert(h.db.PROFS[a.name].jobs[171].skill~=311 and stack(b,1)~=11 and not debts(b,"held by me"))
    assert(not leaked(a.name),leaked(a.name))

    -- Back on: mine go out and theirs come in, even with Auto Sync off.
    advance(30)
    local auto=g.settings.autoUpdate
    g.settings.autoUpdate=false
    for _,d in ipairs(off) do g.setShares(d,true) end
    tick(40)
    assert(h.db.PROFS[a.name].jobs[171].skill==311 and stack(b,1)==11 and debts(b,"held by me"))
    assert(g.db.PROFS[b.name].jobs[171].skill==322 and stack(a,2)==22 and debts(a,"made while I was away"))
    assert(a.usury.badge()==1 and not next(g.db.dirty) and not g.status())

    -- A newer snapshot arriving before mine is sent must not swallow my tabs.
    g.setShares("BANK",false)
    scanBank(a,1,33)
    advance(1)
    scanBank(b,2,44)
    tick(5)
    g.online=false
    g.setShares("BANK",true)
    active=b h.push("BANK","snapshot",a.name) tick(3)
    assert(stack(a,1)==33 and stack(a,2)==44 and g.db.dirty["BANK:snapshot"])
    g.scan() tick(5)
    assert(stack(b,1)==33 and stack(b,2)==44 and not g.db.dirty["BANK:snapshot"])

    g.settings.autoUpdate=auto
    g.delete("ROSTERS",rid)
    tick(3)
    GetGuildBankItemInfo,C_ChatInfo.SendAddonMessage=itemInfo,send
    current=1
    print("Optional tabs: nothing out or in while off, other domains flow, catch-up and bank merge OK")
end
a.startComms()
denied=true
a.share()
assert(chatBox:GetText()=="")
denied=false
a.share()
chatFrameUpdate()
chatBox:OnPreSendText()
assert(chatBox.chatType=="RAID" and chatBox.value:sub(1,5)=="!FWL:" and #chatBox.value<=255)
local packed=a.pack(a.me,true)
assert(b.importCompact("!FWL~v4~"..packed:sub(1,9)..packed:sub(86),a.name))
-- Several wishes changed at once are one wishlist commit.
do
    a.me.wishlist={}
    a.changed()
    tick(11)
    local ids={}
    for i,slot in ipairs({"HEAD","HANDS","FEET"}) do ids[i]=a.hints[slot][1] end
    local puts,original=0,g.put
    g.put=function(d,...)
        if d=="WISHLIST" then puts=puts+1 end
        return original(d,...)
    end
    for i,slot in ipairs({"HEAD","HANDS","FEET"}) do a.me.wishlist[ids[i]]={slot=slot,p=1} end
    a.changed()
    tick(12)
    g.put=original
    assert(puts==1)
    for _,id in ipairs(ids) do assert(b.db[a.name].wishlist[id].p==1) end
end
knownProfession=nil
g.events.SKILL_LINES_CHANGED()
tick(2)
assert(not next(g.db.PROFS[a.name].jobs) and not next(h.db.PROFS[a.name].jobs))
local originalRosterInfo=GetGuildRosterInfo
local originalRosterCount=GetNumGuildMembers
GetGuildRosterShowOffline=function() return false end
GetNumGuildMembers=function() return 3,1,1 end
GetGuildRosterInfo=function(i) if i==1 then return originalRosterInfo(i) end end
g.scan()
assert(g.members[a.name].online and g.members[b.name] and not g.members[b.name].online)
assert(g.db.WISHLIST[b.name] and g.db.ROSTERS["@"..b.name])
ERR_GUILD_REMOVE_SS="%2$s removed %1$s from the guild."
g.events.CHAT_MSG_SYSTEM(a.name.." removed "..b.name.." from the guild.")
assert(not g.members[b.name] and not g.db.WISHLIST[b.name] and not g.db.ROSTERS["@"..b.name])
GetGuildRosterInfo,GetNumGuildMembers,GetGuildRosterShowOffline=originalRosterInfo,originalRosterCount,nil
denied=false
guild="Beta"
g.scan()
assert(not g.db.ROSTERS[id] and not g.db.BANK.snapshot)
do -- Raid leaders: officers grant from the whole roster, others cannot.
    local saved={GetGuildRosterInfo,GetNumGuildMembers,GetGuildRosterShowOffline,SetGuildRosterShowOffline}
    local ranks={[a.name]=0,[b.name]=1,[names.raid3]=3}
    local order={a.name,b.name,names.raid3}
    for i=1,900 do order[#order+1]="Filler Member"..i ranks[order[#order]]=4 end
    local showOffline=false
    -- raid3 is offline and has no addon.
    local function listed()
        local out={}
        for _,n in ipairs(order) do
            if showOffline or n==a.name or n==b.name then out[#out+1]=n end
        end
        return out
    end
    GetNumGuildMembers=function() local n=#listed() return #order,n,n end
    GetGuildRosterInfo=function(i)
        local n=listed()[i]
        if n then return n,"Rank "..ranks[n],ranks[n],60,nil,nil,nil,nil,n==a.name or n==b.name,nil,"MAGE" end
    end
    GetGuildRosterShowOffline=function() return showOffline end
    SetGuildRosterShowOffline=function(v) showOffline=v end
    active=a g.scan() active=b h.scan() tick(2)
    assert(h.role(b.name)=="Officer" and not h.members[names.raid3])

    local function open(c)
        active=c
        if not c.mainVisible() then c.toggle() end
        c.openSettings()
    end
    local function button(surface,label)
        for _,w in ipairs(surface.pool.button or {}) do
            if w:visible() and w.label:GetText()==label then return w end
        end
    end
    local function press(w) w.scripts.OnClick(w,"LeftButton") end
    open(b)
    local H=b.hub
    press(assert(button(H.body,"Add raid leader"),"an officer has the button"))
    assert(showOffline,"offline members are shown while picking")
    assert(h.members[names.raid3] and h.members["Filler Member900"])
    local list,current=H.dialog.scrolls.candidates,H.dialog.scrolls.leaders
    assert(list.limit>28000 and #list.pool.button<10,"only visible rows are built")
    local search
    for _,w in ipairs(H.dialog.pool.field) do if w:visible() then search=w end end
    list:scrollTo(list.limit)
    search:SetText("amber LI")
    assert(list.offset==0 and list.limit==0)
    press(assert(button(list,"Add")))
    assert(h.role(names.raid3)=="Raid Leader" and button(current,"Remove") and not button(list,"Add"))
    tick(2)
    assert(g.role(names.raid3)=="Raid Leader")
    -- Officers and the Guild Master are listed but offer nothing to grant.
    search:SetText(a.name)
    assert(not button(list,"Add"))
    H.close()
    assert(not showOffline and not h.picker,"the guild window setting is restored")
    h.scan()
    assert(h.members[names.raid3] and h.role(names.raid3)=="Raid Leader")

    -- The member installs the addon after the officer has logged off: the
    -- Guild Master holds the officer's record and may vouch for it.
    showOffline=true
    local function install()
        RaidManagerForeverDB={language="en",settings={}}
        local myName=names.player
        names.player=names.raid3
        local c=client(names.raid3)
        names.player=myName
        return c
    end
    local c=install()
    local all=clients
    clients={a,c}
    assert(c.guild.role(c.name)=="Raider")
    active=c assert(c.guild.sync()) tick(20)
    assert(c.guild.role(c.name)=="Raid Leader" and c.guild.edit())
    clients=all
    table.remove(clients)

    -- Removal travels the same way.
    open(b)
    press(button(H.body,"Add raid leader"))
    press(assert(button(H.dialog.scrolls.leaders,"Remove")))
    tick(2)
    assert(h.role(names.raid3)=="Raider" and g.role(names.raid3)=="Raider")

    -- Losing the officer rank closes the list and removes the button.
    ranks[b.name]=2
    active=a g.scan() active=b h.scan() tick(2)
    assert(not h.picker and not H.overlay.frame:IsShown())
    open(b)
    assert(not button(H.body,"Add raid leader"))
    h.raidLeaders()
    assert(not h.picker)
    assert(not h.put("ROSTERS","@"..names.raid3,{role="Raid Leader"},"ROSTER_UPD"))
    -- A hand-made packet from a member without the right is refused.
    local function forge(by,who)
        active=b
        h.message({c="ROSTER_UPD",d="ROSTERS",k="@"..who,v={role="Raid Leader",rev=GetServerTime()*1000+1,by=by}})
        tick(2)
        assert(g.role(who)=="Raider",by.." was accepted")
    end
    forge(b.name,names.raid3)
    forge(a.name,names.raid3)
    print("Raid leaders: officer grant and removal, offline member without the addon, late install, refused grants OK")
    GetGuildRosterInfo,GetNumGuildMembers,GetGuildRosterShowOffline,SetGuildRosterShowOffline=unpack(saved,1,4)
end
do -- Quest head pairs against a real 1.0.0 client, taken from git by run.py.
    local head,pendant,signet=18422,18404,18403
    a.guild.scan() b.guild.scan()
    local myName=names.player
    names.player=names.raid3
    local c=client(names.raid3,OLD_ADDON)
    names.player=myName
    assert(not c.questRewards and not c.index[pendant],"this must be the released code")
    local all=clients
    clients={a,b,c}
    advance(30)
    active=c c.guild.scan() assert(c.guild.sync()) tick(20)
    local function wishes(client,name) local r=client.guild.db.WISHLIST[name] return r and r.wishlist or {} end

    -- New to old: the pair is accepted, stored and drawn.
    active=a a.me.wishlist={} a.changed() tick(12)
    assert(a.assignPair(head,pendant,2)) tick(12)
    local got=wishes(c,a.name)
    assert(got[pendant] and got[pendant].slot=="NECK" and got[pendant].p==2 and got[pendant].link==head)
    assert(got[head] and got[head].slot=="OTHER" and got[head].link==pendant and c.db[a.name].wishlist[pendant])
    active=c
    if not c.mainVisible() then c.toggle() end
    c.showCharacter(a.name) advance(1)
    c.showLoot("Selected item",{head},head) advance(1)
    assert(c.candidates(head,true)[1].name==a.name)
    local csv,count=c.wishlistCSV(a.name,got)
    assert(count==2 and csv:find(",18404,",1,true))
    c.showLoot("Selected item",{pendant},pendant) advance(1)
    RaidManagerForeverWindow:Hide()

    -- Later changes travel as revisions the old client can patch and drop.
    active=a assert(a.assignPair(head,signet,1)) tick(12)
    got=wishes(c,a.name)
    assert(got[signet] and got[signet].link==head and not got[pendant] and got[head].link==signet and got[head].p==1)

    -- The old client passes the unknown field on to a third player.
    b.guild.db.WISHLIST[a.name],b.db[a.name]=nil,nil
    clients={b,c}
    advance(30)
    active=b assert(b.guild.sync()) tick(20)
    assert(wishes(b,a.name)[signet] and wishes(b,a.name)[signet].link==head)
    assert(b.candidates(head,true)[1].reward==signet)
    clients={a,b,c}

    -- Chat: the format and the catalog are unchanged, so rewards stay behind.
    local compact=a.pack(a.me,true)
    compact="!FWL~v4~"..compact:sub(1,9)..compact:sub(86)
    assert(b.importCompact(compact,a.name))
    assert(b.db[a.name].wishlist[signet] and b.db[a.name].wishlist[head].link==signet,"same version keeps the pair")
    assert(c.importCompact(compact,a.name))
    assert(c.db[a.name].wishlist[head].p==1 and not c.db[a.name].wishlist[signet])
    c.db[a.name]=nil
    c.startComms()
    local _,link=filter(nil,"CHAT_MSG_RAID","!FWL:"..a.pack(a.me,true),a.name)
    assert(link and link:find("Updated Wishlist",1,true) and c.db[a.name].wishlist[head])

    active=a assert(a.assign(head,"OTHER",nil)) tick(12)
    got=wishes(c,a.name)
    assert(not got[head] and not got[signet])

    -- Old to new: a head without a reward, in the guild and in chat.
    active=c assert(c.assign(head,"OTHER",3)) tick(12)
    assert(wishes(a,c.name)[head].p==3 and not wishes(a,c.name)[head].link)
    local row=a.candidates(head,true)[1]
    assert(row.name==c.name and row.p==3 and not row.reward)
    b.db[c.name]=nil
    local old=c.pack(c.me,true)
    assert(b.importCompact("!FWL~v4~"..old:sub(1,9)..old:sub(86),c.name) and b.db[c.name].wishlist[head])

    -- Recipes added automatically use the released PROFS record and revisions.
    active=a
    assert(a.guild.put("PROFS",a.name,{jobs={[171]={skill=300,recipes={[31]=true}}}},"PROFS_UPD")) tick(12)
    a.me.recipeCache={[171]={skill=301,recipes={[31]=true,[33]=true}}}
    a.guild.shareLearned() tick(12)
    local job=c.guild.db.PROFS[a.name].jobs[171]
    assert(job.recipes[31] and job.recipes[33] and job.skill==301)
    clients=all
    print("Quest head compatibility: 1.0.0 receives, patches, relays and draws pairs; its heads arrive unchanged OK")
end
do -- Received items travel as an optional field that 1.0.0 keeps and relays.
    local head,other=a.hints.HEAD[1],a.hints.HEAD[2]
    a.guild.scan() b.guild.scan()
    local myName=names.player
    names.player=names.raid3
    local c=client(names.raid3,OLD_ADDON)
    names.player=myName
    assert(not c.owned,"this must be the released code")
    local all=clients
    clients={a,b,c}
    advance(30)
    active=c c.guild.scan() assert(c.guild.sync()) tick(20)
    local saved={C_Container,IsInInstance,GetTradePlayerItemLink}
    local bag,inside={head,other},true
    C_Container={GetContainerNumSlots=function(n) return n==0 and 16 or 0 end,
        GetContainerItemID=function(_,cell) return bag[cell] end}
    IsInInstance=function() return inside end
    local function got(client) local r=client.guild.db.WISHLIST[a.name] return r and r.got or {} end

    active=a a.me.got,a.me.gotRaid=nil,nil a.owned.scan() tick(12)
    assert(got(b)[head] and got(b)[other] and got(c)[head] and got(c)[other])
    -- The scan after leaving replaces what was published inside.
    bag,inside={head},false
    active=a a.owned.scan() tick(12)
    assert(got(b)[head] and not got(b)[other])
    assert(got(c)[head] and not got(c)[other],"the old client patches the removal")

    -- The old client passes the unknown field on.
    b.guild.db.WISHLIST[a.name],b.db[a.name]=nil,nil
    clients={b,c}
    advance(30)
    active=b assert(b.guild.sync()) tick(20)
    assert(got(b)[head])
    clients={a,b,c}

    -- The chat format has no such field: what is known stays.
    local compact=a.pack(a.me,true)
    assert(b.importCompact("!FWL~v4~"..compact:sub(1,9)..compact:sub(86),a.name))
    assert(b.db[a.name].got[head])

    -- A record from the old client has no field; only witnesses can tick it.
    active=c assert(c.assign(head,"HEAD",1)) tick(12)
    assert(a.guild.db.WISHLIST[c.name] and not a.guild.db.WISHLIST[c.name].got)
    assert(not a.owned.has(a,c.name,head))
    a.acquired[c.name]={[head]=GetServerTime()}
    assert(a.owned.has(a,c.name,head))
    a.acquired[c.name]=nil

    C_Container,IsInInstance,GetTradePlayerItemLink=unpack(saved,1,3)
    clients=all
    print("Received items compatibility: 1.0.0 keeps, patches and relays the field; its records still arrive OK")
end
print("Live Hub: two peers, access, queued changes, failover codes, RSVP, loot, partial bank, professions, pull sync, themes and guild isolation OK")
-- Guild and community chat: saved history, merge with the client's club history,
-- secret values, lockdown and a client without communities.
local function testChat()
    -- One fresh guild client; the earlier ones stop listening.
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    local F=client(names.raid1)
    F.guild.bind()
    local H,C,G=F.hub,F.chat,F.guild
    local savedSecret,savedSay=issecretvalue,F.say
    local said,guildSent,clubSent={},{},{}
    F.say=function(text) said[#said+1]=text end
    C_ChatInfo.SendChatMessage=function(text,channel) guildSent[#guildSent+1]={text,channel} end
    issecretvalue=function(v) return v=="hidden" end
    local function shown(text)
        for _,w in ipairs(frames) do
            if w:visible() and type(w.value)=="string" and w.value:find(text,1,true) then return true end
        end
        return false
    end
    assert(G.active())
    local home=G.key
    assert(home)
    RaidManagerForeverDB.chatLog,RaidManagerForeverDB.chatView=nil,nil
    local log=function() return RaidManagerForeverDB.chatLog["g:"..G.key] end

    -- Without C_Club the panel is the guild chat, and it is kept.
    assert(not C_Club)
    F.openSettings()
    H.chat=true H.draw()
    event("CHAT_MSG_GUILD","first line","Lyra Dawnwhisper-Realm")
    event("CHAT_MSG_GUILD","hidden","Lyra Dawnwhisper")
    assert(#log()==1 and log()[1].n=="Lyra Dawnwhisper" and log()[1].t==GetServerTime())
    assert(shown("first line") and C.mode()=="guild" and not C.available())
    H.chat=false H.draw()
    H.chat=true H.draw()
    assert(shown("first line"))
    G.key="Horde:Other" H.draw()
    assert(not shown("first line"))
    G.key=home H.draw()
    assert(shown("first line"))
    H.input:SetText("to the guild")
    C.send()
    assert(guildSent[1][1]=="to the guild" and guildSent[1][2]=="GUILD" and H.input:GetText()=="")

    -- The client's club history fills the gaps without doubling what was heard.
    local function message(n,age,text,author)
        return {messageId={epoch=(GetServerTime()-age)*1000000,position=n},content=text,
            author={name=author or "Lyra Dawnwhisper"}}
    end
    local streams={
        guild={message(1,500,"said while offline"),message(2,0,"first line"),message(3,400,"hidden")},
        friends={message(4,100,"community hello","Vaelen Sunstrider")},
    }
    local clubs={{clubId="7",name="Night Owls",clubType=1},{clubId="1",name="Guild",clubType=2}}
    local focused,requests,refuse={},0,false
    C_Club={
        IsEnabled=function() return true end,
        IsRestricted=function() return 0 end,
        GetSubscribedClubs=function() return clubs end,
        GetGuildClubId=function() return "1" end,
        GetStreams=function(id)
            if id=="1" then return {{streamId="g",name="Guild",streamType=1}} end
            return {{streamId="f",name="General",streamType=0}}
        end,
        FocusStream=function(_,stream) focused[stream]=true return true end,
        GetMessageRanges=function(id)
            local list=streams[id=="1" and "guild" or "friends"]
            return {{newestMessageId=list[#list].messageId}}
        end,
        GetMessagesBefore=function(id) return streams[id=="1" and "guild" or "friends"] end,
        GetMessageInfo=function(_,_,messageId) return messageId.full end,
        RequestMoreMessagesBefore=function() requests=requests+1 end,
        SendMessage=function(id,stream,text)
            if refuse then event("ADDON_ACTION_BLOCKED","RaidManagerForever","C_Club.SendMessage()") return end
            clubSent[#clubSent+1]={id,stream,text}
        end,
    }
    denied=true H.draw()
    assert(#log()==1 and requests==0)
    denied=false H.draw()
    assert(#log()==2 and log()[1].text=="said while offline" and log()[2].id and log()[2].heard)
    assert(requests==1 and focused.g and not focused.f)
    H.draw()
    event("CLUB_MESSAGE_HISTORY_RECEIVED","1","g")
    assert(#log()==2 and requests==1)
    -- History that arrives before the live event claims it as well.
    streams.guild[#streams.guild+1]=message(5,0,"same words")
    event("CLUB_MESSAGE_HISTORY_RECEIVED","1","g")
    event("CHAT_MSG_GUILD","same words","Lyra Dawnwhisper")
    assert(#log()==3)
    event("CHAT_MSG_GUILD","same words","Lyra Dawnwhisper")
    assert(#log()==4)

    -- Community and both: the community is followed only after it is chosen.
    assert(C.available() and RaidManagerForeverDB.chatLog["c:7:f"]==nil)
    H.draw()
    click("Community")
    local own=RaidManagerForeverDB.chatLog["c:7:f"]
    assert(C.mode()=="club" and focused.f and #own==1 and shown("community hello") and not shown("said while offline"))
    local new=message(6,0,"fresh news","Vaelen Sunstrider")
    event("CLUB_MESSAGE_ADDED","7","f",{epoch=new.messageId.epoch,position=6,full=new})
    assert(#own==2 and shown("fresh news"))
    -- A new message adds one line; the lines already there are not written again.
    local rewritten,old=0,{}
    for _,line in pairs(H.dock.scrolls.messages.chat.by) do
        local label,set=line.label,line.label.SetText
        old[#old+1]=label
        label.SetText=function(...) rewritten=rewritten+1 return set(...) end
    end
    local next=message(5,0,"one more line","Vaelen Sunstrider")
    event("CLUB_MESSAGE_ADDED","7","f",{epoch=next.messageId.epoch,position=5,full=next})
    assert(#old==2 and rewritten==0 and shown("one more line"),"rewrote "..rewritten)
    for _,label in ipairs(old) do label.SetText=nil end
    H.input:SetText("hi all")
    C.send()
    assert(#clubSent==1 and clubSent[1][1]=="7" and clubSent[1][2]=="f" and #guildSent==1 and H.input:GetText()=="")
    refuse=true
    H.input:SetText("kept text")
    C.send()
    assert(#clubSent==1 and H.input:GetText()=="kept text" and #said==1)
    refuse=false
    click("Both")
    assert(C.target()=="guild" and shown("community hello") and shown("said while offline"))
    H.input:SetText("guild again")
    C.send()
    assert(#guildSent==2 and #clubSent==1)
    click("Send to: Guild")
    assert(C.target()=="club")
    H.input:SetText("club again")
    C.send()
    assert(#guildSent==2 and #clubSent==2)
    -- Third target: both chats at once, all or nothing.
    click("Send to: Community")
    assert(C.target()=="both")
    H.input:SetText("to everyone")
    C.send()
    assert(#guildSent==3 and #clubSent==3 and guildSent[3][1]=="to everyone" and clubSent[3][3]=="to everyone")
    refuse=true
    H.input:SetText("nobody gets it")
    C.send()
    assert(#guildSent==3 and #clubSent==3 and H.input:GetText()=="nobody gets it")
    refuse=false
    click("Send to: Both chats")
    assert(C.target()=="guild")
    click("Send to: Guild")
    -- A lockdown shows a warning above the input, without a redraw, until it ends.
    local warning="Chat is not updating"
    assert(not shown(warning))
    local box=H.input
    denied=true
    event("ADDON_RESTRICTION_STATE_CHANGED")
    assert(shown(warning) and H.input==box)
    denied=false
    event("ADDON_RESTRICTION_STATE_CHANGED")
    assert(not shown(warning))
    click("Night Owls")
    assert(H.overlay.frame:visible())
    H.close()

    -- A token from the client's history and the readable live line are one message,
    -- in either order; rereading it after a fight adds nothing.
    local function count(text)
        local n=0
        for _,e in ipairs(log()) do if e.text==text then n=n+1 end end
        return n
    end
    local before=#log()
    event("CHAT_MSG_GUILD","live first","Nyx Ember")
    streams.guild={message(10,1,"|Kw1|k","Nyx Ember")}
    event("CLUB_MESSAGE_HISTORY_RECEIVED","1","g")
    assert(#log()==before+1 and count("live first")==1 and count("|Kw1|k")==0)
    streams.guild[2]=message(11,0,"|Kw2|k","Nyx Ember")
    event("CLUB_MESSAGE_HISTORY_RECEIVED","1","g")
    assert(count("|Kw2|k")==1)
    event("CHAT_MSG_GUILD","live second","Nyx Ember")
    event("ADDON_RESTRICTION_STATE_CHANGED")
    H.draw()
    assert(#log()==before+2 and count("live first")==1 and count("live second")==1 and count("|Kw2|k")==0)
    for _,e in ipairs(log()) do if e.text:find("live",1,true) then assert(e.id and e.heard and not e.temp) end end
    -- The same token on both sides.
    event("CHAT_MSG_GUILD","|Kw3|k","Nyx Ember")
    streams.guild[3]=message(12,0,"|Kw3|k","Nyx Ember")
    event("CLUB_MESSAGE_HISTORY_RECEIVED","1","g")
    assert(#log()==before+3 and count("|Kw3|k")==1)
    -- Offline messages of one author seconds apart stay separate.
    streams.guild={message(13,203,"|Kw4|k","Nyx Ember"),message(14,200,"|Kw5|k","Nyx Ember")}
    H.draw()
    assert(#log()==before+5)
    -- After /reload tokens are dropped, readable lines stay, the client refills once.
    local copy={}
    for k,v in pairs(RaidManagerForeverDB.chatLog) do
        copy[k]={}
        for i,e in ipairs(v) do
            local line={} for a,b in pairs(e) do line[a]=b end
            copy[k][i]=line
        end
    end
    RaidManagerForeverDB.chatLog=copy
    streams.guild={message(10,1,"|Kw6|k","Nyx Ember"),message(13,203,"|Kw7|k","Nyx Ember"),message(14,200,"|Kw8|k","Nyx Ember")}
    H.draw()
    assert(count("live first")==1 and count("|Kw6|k")==0 and count("|Kw3|k")==0)
    assert(count("|Kw7|k")==1 and count("|Kw8|k")==1)

    -- The Communities window takes the subscription away: take it back and reread.
    focused.f=nil
    streams.friends[#streams.friends+1]=message(15,0,"while unsubscribed","Vaelen Sunstrider")
    event("CLUB_STREAM_UNSUBSCRIBED","7","f")
    assert(focused.f and shown("while unsubscribed"))
    local asked=requests
    event("CLUB_STREAM_SUBSCRIBED","7","f")
    assert(requests==asked+1 and #clubSent==3)

    for i=1,250 do event("CHAT_MSG_GUILD","line "..i,"Lyra Dawnwhisper") end
    assert(#log()==200 and log()[200].text=="line 250")

    -- Communities switched off or left: the plain guild chat again, choice kept.
    clubs={}
    H.draw()
    assert(C.mode()=="guild" and shown("line 250") and RaidManagerForeverDB.chatView.mode=="both")
    C_Club.IsEnabled=function() error("unavailable") end
    H.draw()
    assert(C.mode()=="guild")

    C_Club,C_ChatInfo.SendChatMessage,issecretvalue,F.say=nil,nil,savedSecret,savedSay
    print("chat: saved guild history, club history merge, secrets, lockdown, community modes and missing API OK")
end
testChat()

-- Gear Check: addon users only, fed by the wishlist snapshot they already send.
local function testGear()
    -- Silence every earlier client, including what its timers still send.
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end
    local a,b=client(names.raid1),client(names.raid2)
    local other=names.raid3
    tick(20)
    local function gear(head)
        local e={} for i=1,19 do e[i]=0 end
        e[1],e[16]=head,500
        return e
    end
    a.me.equip,b.me.equip=gear(101),gear(102)
    active=a a.changed() tick(12)
    local wish=b.hints.HEAD[1]
    active=b b.assign(wish,"HEAD",2) b.changed() tick(12)
    local record=a.gear.record(b.name)
    assert(record.source=="self" and record.equip[1]==102)
    assert(a.gear.record(a.name).source=="own" and not a.gear.record(other))

    -- Search: part of a name or surname, any case, Cyrillic too. Only addon users.
    local function found(query) return table.concat(a.gear.search(query),",") end
    assert(found("ligh")=="" and #a.gear.search("")==2,"no addon, not listed")
    assert(found("rai")==b.name and found("  SUMMER ")==b.name and found("er r")==b.name and found("zzz")=="")
    local extra={"Остап Вишня","Їжак Ґедзь"}
    for _,name in ipairs(extra) do
        a.guild.members[name]={rank=2,class="MAGE"}
        a.guild.peers[name]=true
    end
    assert(found("виш")==extra[1] and found("ОСТАП")==extra[1])
    assert(found("їжак")==extra[2] and found("ґЕДЗЬ")==extra[2])

    -- The tab: filtering while typing, the model, an empty result and the clear button.
    -- Only this window: earlier clients may have left theirs open.
    local before=#frames
    local function shown(text)
        for i=before+1,#frames do
            local w=frames[i]
            if w:visible() and tostring(w.value or ""):find(text,1,true) then return w end
        end
    end
    local function press(label)
        for i=before+1,#frames do
            local w=frames[i]
            if w:visible() and w.scripts.OnClick and w.label and w.label.value==label then
                return w.scripts.OnClick(w,"LeftButton")
            end
        end
        error("no button "..label)
    end
    active=a a.toggle() a.hub.go(1)
    press("Gear Check") advance(1)
    local box,model
    for i=before+1,#frames do
        local w=frames[i]
        if w.scripts.OnTextChanged and w.scripts.OnEscapePressed and w:visible() then box=w end
        if w.unit then model=w end
    end
    local function icon(id)
        for i=before+1,#frames do
            local w=frames[i]
            if w.id==id and w:visible() then return w end
        end
    end
    assert(box and icon(101) and not icon(102),"own gear is selected first")
    assert(model and model.unit=="player" and model:visible(),"own model")
    box:SetText("rain") advance(1)
    assert(shown(b.name) and icon(102) and not icon(101))
    assert(icon(wish),"their wishes are drawn next to the gear")
    -- Alt-click on someone's worn item opens its demand.
    local alt,showLoot,asked,listed=IsAltKeyDown,a.showLoot,nil,a.index[102]
    IsAltKeyDown=function() return true end
    a.showLoot=function(_,_,id) asked=id end
    a.index[102]=nil
    icon(102).scripts.OnClick(icon(102),"LeftButton")
    assert(not asked,"gear from outside the raids has no demand")
    a.index[102]=1
    icon(102).scripts.OnClick(icon(102),"LeftButton")
    assert(asked==102,"Alt-click on worn raid loot goes to Demand")
    IsAltKeyDown,a.showLoot,a.index[102]=alt,showLoot,listed
    assert(model.unit=="raid2" and model:visible(),"a group member is drawn")
    local seen=names.raid2 names.raid2=nil
    box:SetText("rai") advance(1)
    assert(not model:visible() and shown("The model appears"),"race still unknown")
    -- With the race and sex from the roster GUID: the bare body while nobody of
    -- that sex is around, then the dressed stand-in.
    local roster=GetGuildRosterInfo
    GetGuildRosterInfo=function(i)
        local row={({names.raid1,seen,names.raid3})[i],"Rank",2,60}
        row[9],row[11],row[17]=true,"MAGE","Player-"..i
        return unpack(row,1,17)
    end
    GetPlayerInfoByGUID=function(guid)
        if guid=="Player-2" then return "Mage","MAGE","Night Elf","NightElf",3 end
    end
    local savedSex,savedPlayer=UnitSex,UnitIsPlayer
    local sexes={}
    UnitSex=function(unit) return sexes[unit] end
    UnitIsPlayer=function(unit) return sexes[unit]~=nil end
    local function actors()
        local out={}
        for i=before+1,#frames do
            if frames[i].loads then out[#out+1]=frames[i] end
        end
        return out
    end
    -- One scene per race and sex: the one asked for is found by its actor's tag.
    local function actorOf(tag)
        for _,actor in ipairs(actors()) do if actor.tag==tag then return actor end end
    end
    local function unitEvent()
        local watcher=a.gear.watcher
        assert(watcher.events.NAME_PLATE_UNIT_ADDED,"no unit events")
        watcher.scripts.OnEvent(watcher,"PLAYER_TARGET_CHANGED")
    end
    -- A male viewer and nobody female around: grey, and said so. One's own
    -- character already gives the male bodies of every race.
    sexes.player=2
    box:SetText("summ") advance(1)
    assert(model:visible() and model.display==56 and shown("Grey until you target a female"),"no stand-in of that sex")
    assert(#actors()==8 and actorOf("Human2").standIn=="player" and not actorOf("NightElf3"),"own sex is captured")
    -- A woman is targeted: the model is dressed without another click, in the
    -- actor of that race and sex rather than the viewer's.
    sexes.target=3
    unitEvent() advance(4)
    local actor=actorOf("NightElf3")
    assert(#actors()==16 and actor and actor.standIn=="target" and actor.race==4 and actor.parent:visible())
    assert(table.concat(actor.tried,",")=="item:102,item:500 MAINHANDSLOT",table.concat(actor.tried,","))
    assert(not model:visible() and shown("face and hair") and not shown("Grey until"))
    local loads=actor.loads
    a.refresh() advance(1)
    assert(actor.loads==loads,"nothing is loaded again for the same look")
    -- She walks away: her body is kept.
    sexes.target=nil
    box:SetText("zzz") advance(1)
    assert(not actor.parent:visible(),"the scene goes away with the selection")
    box:SetText("summ") advance(4)
    assert(actor.loads==loads and actor.parent:visible(),"no stand-in is needed twice")
    assert(table.concat(actor.tried,",")=="item:102,item:500 MAINHANDSLOT")
    -- A body that never arrived is forgotten.
    actor.IsLoaded=function() return false end
    box:SetText("zzz") advance(1)
    box:SetText("summ") advance(4)
    assert(not actor.parent:visible() and model:visible() and shown("Grey until"),"lost body")
    actor.IsLoaded=nil
    sexes.target=3
    unitEvent() advance(4)
    assert(actor.parent:visible() and actor.loads==loads+1)
    -- A live unit still wins over the stand-in.
    names.raid2=seen
    box:SetText("rain") advance(1)
    assert(model.unit=="raid2" and model:visible() and not actor.parent:visible())
    UnitSex,UnitIsPlayer=savedSex,savedPlayer
    names.raid2=nil
    GetGuildRosterInfo,GetPlayerInfoByGUID=roster,nil
    names.raid2=seen
    box:SetText("rain") advance(1)
    assert(model.unit=="raid2" and not shown("The model appears"))
    box:SetText("zzz") advance(1)
    assert(shown("Nobody with the addon found.") and not icon(102))
    press("X") advance(1)
    assert(box:GetText()=="" and icon(101))
    box:SetText("Вишня") advance(1)
    assert(shown("No gear data"))
    -- The role window is a tenth smaller and saves the note as it is typed.
    local plate
    for k=before+1,#frames do
        local w=frames[k]
        if w:visible() and w.scripts.OnClick and tostring(w.label and w.label.value or ""):find(a.name,1,true) then plate=w end
    end
    assert(plate,"player plate")
    plate.scripts.OnClick(plate,"LeftButton")
    local field
    for k=before+1,#frames do
        local w=frames[k]
        if w.scripts.OnEnterPressed and w:visible() and shown("A few words about you") then field=w end
    end
    assert(shown("My role and offspec") and field,"note field")
    field:SetText("  bank alt  ") field.scripts.OnTextChanged(field)
    assert(a.me.note=="bank alt")
    field:SetText("") field.scripts.OnTextChanged(field)
    assert(a.me.note==nil)
    a.hub.close()
    -- The font list in Settings: each name in its own face, the choice is kept.
    press("Settings")
    press("Noto Sans")
    press("Forum")
    assert(a.ThemeManager.face=="Forum" and a.guild.settings.font=="Forum")
    press("Forum")
    press("Noto Sans")
    assert(a.guild.settings.font=="NotoSans")
    a.hub.go(1)
    RaidManagerForeverWindow:Hide()
    -- A man met while the window is shut: his sex's bodies are kept for later.
    local d=client(names.raid3)
    local savedSex,savedPlayer,savedCombat=UnitSex,UnitIsPlayer,InCombatLockdown
    local met,fight={},true
    UnitSex=function(unit) return met[unit] end
    UnitIsPlayer=function(unit) return met[unit]~=nil end
    InCombatLockdown=function() return fight end
    local had=#frames
    local function loaded()
        local n=0
        for i=had+1,#frames do if frames[i].loads then n=n+1 end end
        return n
    end
    local function meet() d.gear.watcher.scripts.OnEvent(d.gear.watcher,"UPDATE_MOUSEOVER_UNIT") end
    met.mouseover=2
    meet()
    assert(loaded()==0,"nothing is loaded in a fight")
    fight=false
    meet()
    assert(loaded()==8,"eight races of one sex: "..loaded())
    meet()
    assert(loaded()==8,"once")
    met.mouseover=nil
    UnitSex,UnitIsPlayer,InCombatLockdown=savedSex,savedPlayer,savedCombat

    -- A scene without a player actor is tried once, and the bare body stays.
    local made,create,methods=0,CreateFrame,getmetatable(model).__index
    local getActor,playerInfo,guildRow=methods.GetPlayerActor,GetPlayerInfoByGUID,GetGuildRosterInfo
    local oldSex,oldPlayer=UnitSex,UnitIsPlayer
    methods.GetPlayerActor=function() end
    CreateFrame=function(kind,...) if kind=="ModelScene" then made=made+1 end return create(kind,...) end
    GetGuildRosterInfo=function(i)
        local row={({a.name,b.name,names.raid3})[i],"Rank",2,60}
        row[9],row[11],row[17]=true,"MAGE","Player-"..i
        return unpack(row,1,17)
    end
    GetPlayerInfoByGUID=function() return "Mage","MAGE","Night Elf","NightElf",3 end
    UnitSex,UnitIsPlayer=function() return 3 end,function() return true end
    local first=names.raid1 names.raid1=nil
    before=#frames
    active=b b.toggle() b.hub.go(1)
    press("Gear Check") advance(1)
    for _,f in ipairs(frames) do
        if f.scripts.OnTextChanged and f.scripts.OnEscapePressed and f:visible() then box=f end
    end
    box:SetText(a.name) advance(1)
    b.refresh() advance(1)
    b.refresh() advance(1)
    assert(made==1,"one attempt, not one per draw: "..made)
    local bare
    for i=1,#frames do
        if frames[i].display==56 and frames[i]:visible() then bare=true end
    end
    assert(bare,"bare body when the scene fails")
    names.raid1=first
    methods.GetPlayerActor,CreateFrame,GetPlayerInfoByGUID,GetGuildRosterInfo=getActor,create,playerInfo,guildRow
    UnitSex,UnitIsPlayer=oldSex,oldPlayer
    RaidManagerForeverWindow:Hide()
    print("Gear Check: own data, addon-only list, search, tab and model OK")
end
testGear()

-- Guild Looking for Group: lifetime, timer, join requests, group makeup, released clients.
local function testLFG()
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end

    local saved={IsInGroup,IsInRaid,UnitIsGroupLeader,C_PartyInfo,C_LFGList,UnitGroupRolesAssigned,UnitLevel,
        names.party1,names.party2,names.party3,names.party4}
    local grouped,leading,roles=false,true,{}
    IsInGroup=function(category) return category~=2 and grouped end
    IsInRaid=function() return false end
    UnitIsGroupLeader=function() return leading end
    UnitGroupRolesAssigned=function(unit) return roles[unit] or "NONE" end
    UnitLevel=function() return 60 end
    local invited={}
    C_PartyInfo={InviteUnit=function(n) invited[#invited+1]=n end}
    local activities={[501]={fullName="Stratholme",categoryID=2,maxNumPlayers=5,minLevel=55,maxLevelSuggestion=60},
        [502]={fullName="Scholomance",categoryID=2,maxNumPlayers=5,minLevel=56,maxLevelSuggestion=60},
        [503]={fullName="Deadmines",categoryID=2,maxNumPlayers=5,minLevel=15,maxLevelSuggestion=25},
        [901]={fullName="Onyxia",categoryID=114,maxNumPlayers=40,minLevel=60}}
    local listing
    C_LFGList={GetAvailableActivities=function() return {503,501,502} end,
        GetActivityInfoTable=function(id) return activities[id] end,
        GetActiveEntryInfo=function() return listing end,
        HasActiveEntryInfo=function() return listing~=nil end}

    local a,b=client(names.raid1),client(names.raid2)
    local myName=names.player
    names.player=names.raid3
    local c=client(names.raid3,LAST_ADDON)
    local d=client(names.raid3,OLD_ADDON)
    names.player=myName
    -- Both released clients sit behind one guild member; each must cope on its own.
    d.name=c.name
    assert(not c.lfg and not d.lfg,"these must be released clients")
    local errors,said={},{[a]={},[b]={}}
    for _,x in ipairs({a,b,c,d}) do
        x.captureError=function(e) errors[#errors+1]=tostring(e) end
    end
    for x,list in pairs(said) do x.say=function(text) list[#list+1]=text end end
    local function heard(x,part)
        for _,line in ipairs(said[x]) do if line:find(part,1,true) then return true end end
    end
    tick(20)
    for _,x in ipairs({a,b,c,d}) do active=x x.guild.scan() end
    tick(20)

    local function sent(cmd,from)
        local n=0
        for i=from+1,#packets do if packets[i].c==cmd then n=n+1 end end
        return n
    end
    local function ad(x,leader)
        -- What x currently lists, read the way the tab counts it and by its card.
        local count=x.lfg.count()
        return count,leader
    end
    local function show(x) active=x if not x.mainVisible() then x.toggle() end x.lfg.open() end
    local function text(x,part)
        local list=x.hub.body.scrolls.lfg
        if not list then return end
        for _,kind in ipairs({"label","button"}) do
            for i=1,list.used[kind] or 0 do
                local w=list.pool[kind][i]
                local value=kind=="label" and w.value or w.label.value
                if w:visible() and tostring(value):find(part,1,true) then return w end
            end
        end
    end
    local function seenBy(x) x.hub.redraw() return x.lfg.count() end
    local function form(extra)
        local f={a={{id=501,n="Stratholme"}},wq=true,need=a.lfg.defaults(),minutes=10,t="bring |cffpots"}
        for k,v in pairs(extra or {}) do f[k]=v end
        return f
    end
    local function wishesOf(x,name) local r=x.guild.db.WISHLIST[name] return r and r.wishlist or {} end

    -- Creating: the leader's main role is already taken off the counters.
    local need=a.lfg.defaults()
    assert(need.TANK==1 and need.HEAL==1 and need.DPS==2)
    local list=a.lfg.activities()
    assert(#list==3 and list[1].id==503 and not list[1].fits and list[2].fits)
    local mark=#packets
    active=a assert(a.lfg.create(form()))
    tick(3)
    assert(a.lfg.count()==1 and b.lfg.count()==1)
    assert(sent("LFG_SET",mark)==1)
    local packet=packets[#packets]
    assert(packet.c=="LFG_SET" and packet.d==nil and packet.k==nil,"old clients drop commands without a key")
    assert(packet.a[1].id==501 and packet.a[1].n=="Stratholme" and packet.wq==true and #packet.m==1)
    assert(packet.m[1].n==a.name and packet.m[1].r=="DPS" and packet.at==a.guild.db.lfg[a.name].at)
    assert(c.guild.db.lfg==nil and d.guild.db.lfg==nil)

    -- The alert: blinks for five seconds, stays, and leaves once the tab is opened.
    local icon=assert(RaidManagerForeverLFGAlert)
    assert(icon:IsShown() and icon.pulse:IsPlaying())
    tick(7)
    assert(icon:IsShown() and not icon.pulse:IsPlaying())
    b.guild.settings.lfgAlert=false b.lfg.refresh()
    assert(not icon:IsShown())
    b.guild.settings.lfgAlert=true b.lfg.refresh()
    assert(icon:IsShown())
    active=b icon.scripts.OnClick(icon,"LeftButton")
    assert(not icon:IsShown() and b.hub.section==8 and b.mainVisible())
    assert(text(b,"Weekly quest") and text(b,"Stratholme") and text(b,a.name) and text(b,"Want to join"))
    assert(text(b,"bring ||cffpots"),"codes in a comment are shown as text")
    assert(b.hub.lfgNav.label:GetText():find("(1)",1,true))
    for _,language in ipairs({"uk","en"}) do b.language=language b.hub.draw() end

    -- The countdown runs to zero and on into the red.
    local label=assert(text(b,":"))
    local before=label:GetText()
    tick(2)
    assert(label:GetText()~=before and not label:GetText():find("-",1,true))
    tick(600)
    b.hub.redraw()
    assert(text(b,"-0:") or text(b,"-1:"),"overdue timers are negative")

    -- Heartbeats keep the ad alive far beyond its three minute lifetime.
    mark=#packets
    tick(240)
    assert(b.lfg.count()==1 and sent("LFG_SET",mark)>=3 and sent("LFG_SET",mark)<=5)

    -- A lockdown: others drop it, only the latest state leaves afterwards.
    denied=true
    tick(200)
    assert(b.lfg.count()==0,"no news for three minutes")
    mark=#packets
    denied=false
    for _,x in ipairs({a,b,c,d}) do active=x x.guild.events.PLAYER_REGEN_ENABLED() end
    local queued=0
    local send=C_ChatInfo.SendAddonMessage
    C_ChatInfo.SendAddonMessage=function(tag,msg,ch,to)
        local p=packets[tonumber(msg:match("^1~%d+~%d+~%d+~(%d+)"))]
        if p and p.c=="LFG_SET" then queued=queued+1 end
        return send(tag,msg,ch,to)
    end
    tick(5)
    C_ChatInfo.SendAddonMessage=send
    assert(queued==1 and b.lfg.count()==1,queued)

    -- Thirty minutes after the start the leader's own ad ends everywhere.
    assert(b.lfg.count()==1)
    tick(1400)
    assert(not a.lfg.mine() and a.lfg.count()==0 and b.lfg.count()==0)

    -- The same cache in Looking for Group: a fresh listing must not leave after 15 seconds
    -- because the roster still says its leader is offline.
    b.guild.members[a.name].online=false
    active=a a.lfg.create(form()) tick(40)
    assert(b.lfg.count()==1,"a listing was dropped on a stale roster")
    active=a a.lfg.close() tick(3)
    b.guild.members[a.name].online=true

    -- Join request: sent to the leader, who invites or declines.
    active=a a.lfg.create(form()) tick(3)
    show(b)
    active=b text(b,"Want to join").action()
    local picker=b.hub.dialog
    for _,w in ipairs(picker.pool.button) do
        if w:visible() and w.label.value=="HEAL" then w.action() break end
    end
    tick(3)
    assert(text(b,"Request sent") and not text(b,"Request sent").enabled)
    local popup=assert(RaidManagerForeverLFGPopup)
    assert(popup:IsShown() and popup.text:GetText():find(b.name,1,true) and heard(a,"wants to join"))
    local asking=a.notify.button("request")
    assert(asking:IsShown() and asking.pulse:IsPlaying())
    tick(6)
    assert(asking:IsShown() and not asking.pulse:IsPlaying())
    active=a asking.scripts.OnClick(asking,"LeftButton")
    assert(asking:IsShown() and a.hub.section==8,"an unanswered request keeps its icon")
    show(a)
    assert(text(a,"Invite") and text(a,"Decline"))
    -- Ten minutes ahead Accept leads and Invite is the second button.
    assert(popup.yes.label.value=="Accept" and popup.also:IsShown() and popup.also.label.value=="Invite")
    active=a popup.also.scripts.OnClick(popup.also,"LeftButton")
    tick(3)
    assert(invited[1]==b.name and not popup:IsShown() and heard(b,"is inviting you"))
    assert(not asking:IsShown())
    local answer=b.notify.button("reply")
    assert(answer:IsShown() and answer.pulse:IsPlaying())
    active=b answer.scripts.OnClick(answer,"RightButton")
    assert(not answer:IsShown())
    assert(text(b,"Invited") and not text(a,"Decline"))
    active=b b.lfg.join(a.name,"TANK") tick(3)
    active=a a.lfg.decline(b.name) tick(3)
    assert(heard(b,"declined your request") and #invited==1)
    assert(answer:IsShown(),"another answer is new")
    active=b answer.scripts.OnClick(answer,"LeftButton")
    assert(not answer:IsShown() and b.hub.section==8)
    -- A request for an ad that is gone is answered, and a stranger's reply is ignored.
    active=b b.guild.message({c="LFG_JOIN",id=1,role="TANK"},a.name) tick(3)
    assert(not popup:IsShown())
    local lines=#said[a]
    active=b b.guild.message({c="LFG_REPLY",id=1,r="INVITED"},a.name) tick(3)
    assert(#said[a]==lines)

    -- Players from outside the guild are drawn by the role the group gives them.
    grouped=true
    names.party1,names.party2,names.party3=b.name,"Random Stranger","Silent Stranger"
    roles={player="TANK",party1="HEALER",party2="DAMAGER"}
    active=a a.lfg.events.GROUP_ROSTER_UPDATE() tick(5)
    local m=packets[#packets].m
    assert(packets[#packets].c=="LFG_SET" and #m==4)
    assert(m[1].r=="TANK" and m[2].r=="HEAL" and m[3].n=="Random Stranger" and m[3].r=="DPS")
    assert(m[4].n=="Silent Stranger" and m[4].r==nil,"no role and no addon record: no guess")
    assert(packets[#packets].need.DPS==1 and packets[#packets].need.TANK==0 and packets[#packets].need.HEAL==0)
    show(b)
    assert(text(b,"Random Stranger") and text(b,"Silent Stranger") and text(b,"1 DPS"))
    -- A role change at the leader reaches everyone: the free places follow.
    roles.party1="DAMAGER"
    active=a a.lfg.events.PLAYER_ROLES_ASSIGNED() tick(5)
    assert(packets[#packets].need.HEAL==1 and packets[#packets].need.DPS==0)
    b.hub.redraw()
    assert(text(b,"1 HEAL") and not text(b,"1 DPS"))
    mark=#packets
    active=a a.lfg.events.GROUP_ROSTER_UPDATE() tick(5)
    assert(sent("LFG_SET",mark)==0,"nothing changed, nothing sent")
    -- The fifth player: the ad disappears at once.
    names.party4="Last Healer" roles.party4="HEALER"
    active=a a.lfg.events.GROUP_ROSTER_UPDATE() tick(5)
    assert(sent("LFG_END",mark)==1 and not a.lfg.mine() and b.lfg.count()==0 and heard(a,"Your group is full"))
    names.party1,names.party2,names.party3,names.party4=nil,nil,nil,nil
    grouped,roles=false,{}

    -- Only the leader owns an ad: losing the lead closes it.
    active=a a.lfg.create(form()) tick(3)
    assert(b.lfg.count()==1)
    grouped,leading=true,false
    active=a a.lfg.events.PARTY_LEADER_CHANGED() tick(5)
    assert(not a.lfg.mine() and b.lfg.count()==0)
    assert(not a.lfg.create(form()),"a member cannot post")
    grouped,leading=false,true

    -- A /reload keeps the own ad; a newcomer asks and gets the answer.
    active=a a.lfg.create(form()) tick(3)
    active=a a.lfg.reset()
    active=b b.lfg.reset()
    assert(b.lfg.count()==0 and a.lfg.mine())
    active=b b.lfg.ask() tick(8)
    assert(b.lfg.count()==1)
    active=a a.lfg.events.PLAYER_ENTERING_WORLD(false,true)
    assert(a.lfg.mine(),"a reload keeps it")
    active=a a.lfg.events.PLAYER_ENTERING_WORLD(true,false)
    assert(a.lfg.mine(),"so does a new login while the start is ahead")
    tick(601)
    active=a a.lfg.events.PLAYER_ENTERING_WORLD(true,false)
    assert(not a.lfg.mine(),"not once the start has passed")
    active=b b.lfg.reset()
    active=a a.lfg.create(form()) tick(3)

    -- Released clients: LFG traffic changes nothing for them, and their data still flows.
    local item=c.hints.HEAD[1]
    local records=0
    for _ in pairs(c.guild.db.EVENTS) do records=records+1 end
    active=c c.assign(item,"HEAD",2) c.changed() tick(15)
    assert(wishesOf(a,c.name)[item] and wishesOf(b,c.name)[item],"old data reaches new clients")
    active=a a.assign(a.hints.HEAD[2],"HEAD",1) a.changed() tick(15)
    assert(wishesOf(c,a.name)[a.hints.HEAD[2]] and wishesOf(d,a.name)[a.hints.HEAD[2]],"new data reaches old clients")
    for _,x in ipairs({c,d}) do
        local now=0
        for _ in pairs(x.guild.db.EVENTS) do now=now+1 end
        assert(now==records and not x.guild.db.lfg)
    end
    assert(#errors==0,errors[1])

    -- Junk from a future or broken version is ignored.
    for _,junk in ipairs({{c="LFG_SET"},{c="LFG_SET",id=1,at=GetServerTime(),a="x",need={},m={}},
        {c="LFG_SET",id=1,at=GetServerTime(),a={},need={TANK=1},m={}},{c="LFG_SET",id=1,at=GetServerTime(),a={{id=1,n="x"}},need={TANK=99},m={}},
        {c="LFG_NEWTHING",id=1},{c="LFG_END",id=999}}) do
        active=a a.guild.message(junk)
    end
    tick(5)
    assert(b.lfg.count()==1 and #errors==0,errors[1])

    -- Turning the exchange off withdraws the own ad and ignores the others.
    active=a a.guild.setShares("LFG",false) tick(3)
    assert(not a.lfg.mine() and b.lfg.count()==0 and a.lfg.count()==0)
    assert(not a.lfg.create(form()))
    active=a a.guild.setShares("LFG",true) tick(3)
    active=b b.guild.setShares("LFG",false)
    active=a a.lfg.create(form()) tick(3)
    assert(b.lfg.count()==0)
    active=b b.guild.setShares("LFG",true) tick(12)
    assert(b.lfg.count()==1,"asks again when switched back on")
    active=a a.lfg.close() tick(3)
    assert(b.lfg.count()==0)

    -- The game's group finder: offer to post in the guild, and to close with it.
    listing={activityIDs={501,502,901}}
    active=a a.lfg.events.LFG_LIST_ACTIVE_ENTRY_UPDATE(true)
    assert(popup:IsShown() and popup.text:GetText()=="Post in the guild too?")
    popup.yes.scripts.OnClick(popup.yes,"LeftButton")
    local modal=a.hub.dialog
    local post
    for _,w in ipairs(modal.pool.button) do
        if w:visible() and w.label.value=="Post" then post=w end
    end
    active=a post.action() tick(3)
    local mine=assert(a.lfg.mine())
    assert(mine.game and #mine.a==2 and b.lfg.count()==1,"the raid is not a dungeon")
    listing=nil
    active=a a.lfg.events.LFG_LIST_ACTIVE_ENTRY_UPDATE()
    assert(popup:IsShown() and popup.yes.label.value=="Close listing")
    popup.yes.scripts.OnClick(popup.yes,"LeftButton") tick(3)
    assert(not a.lfg.mine() and b.lfg.count()==0)

    -- A client without the group finder or role API still works.
    C_LFGList,UnitGroupRolesAssigned,UnitLevel,C_PartyInfo=nil,nil,nil,nil
    active=a a.lfg.events.LFG_LIST_ACTIVE_ENTRY_UPDATE(true)
    assert(#a.lfg.activities()==0 and not popup:IsShown())
    a.lfg.form() a.hub.close()
    active=a assert(a.lfg.create({a={},wq=true,need=a.lfg.defaults(),minutes=0,t=""})) tick(3)
    assert(b.lfg.count()==1)
    active=b b.lfg.join(a.name,"HEAL") tick(3)
    active=a a.lfg.invite(b.name) tick(1)
    assert(heard(a,"Inviting is unavailable") and #errors==0,errors[1])
    active=a a.lfg.close() tick(3)

    for _,x in ipairs({a,b}) do if x.mainVisible() then x.toggle() end end
    IsInGroup,IsInRaid,UnitIsGroupLeader,C_PartyInfo,C_LFGList,UnitGroupRolesAssigned,UnitLevel,
        names.party1,names.party2,names.party3,names.party4=unpack(saved,1,11)
    print("Looking for Group: lifetime, timer, requests, outsiders, roles, game listing and released 1.0.0 and 1.0.9 clients OK")
end
testLFG()

-- Signing up ahead: the seat is held without a game invite, everyone sees it, one button calls all.
local function testSignup()
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end
    local saved={IsInGroup,IsInRaid,UnitIsGroupLeader,C_PartyInfo,C_LFGList,UnitGroupRolesAssigned,UnitLevel,
        names.party1,names.party2,names.party3,names.party4,C_ChatInfo.SendChatMessage}
    local grouped,roles=false,{}
    IsInGroup=function(category) return category~=2 and grouped end
    IsInRaid=function() return false end
    UnitIsGroupLeader=function() return true end
    UnitGroupRolesAssigned=function(unit) return roles[unit] or "NONE" end
    UnitLevel=function() return 60 end
    local invited,whispers={}, {}
    C_PartyInfo={InviteUnit=function(n) invited[#invited+1]=n end}
    C_ChatInfo.SendChatMessage=function(text,channel,_,to) whispers[#whispers+1]={text,channel,to} end
    local a,b=client(names.raid1),client(names.raid2)
    local myName=names.player
    names.player=names.raid3
    local old=client(names.raid3,RELEASED_ADDON)
    names.player=myName
    assert(old.lfg and not old.lfg.leave,"this must be a released client with the group finder")
    local errors,said={},{[a]={},[b]={},[old]={}}
    for x,list in pairs(said) do
        x.captureError=function(e) errors[#errors+1]=tostring(e) end
        x.say=function(text) list[#list+1]=text end
    end
    local function heard(x,part)
        for _,line in ipairs(said[x]) do if line:find(part,1,true) then return true end end
    end
    tick(20)
    for _,x in ipairs({a,b,old}) do active=x x.guild.scan() end
    tick(20)
    local function last(c) for i=#packets,1,-1 do if packets[i].c==c then return packets[i] end end end
    local function show(x) active=x if not x.mainVisible() then x.toggle() end x.lfg.open() end
    local function text(x,part)
        active=x x.hub.redraw()
        local list=x.hub.body.scrolls.lfg
        for _,kind in ipairs({"button","label"}) do
            for i=1,list.used[kind] or 0 do
                local w=list.pool[kind][i]
                local value=kind=="label" and w.value or w.label.value
                if w:visible() and tostring(value):find(part,1,true) then return w end
            end
        end
    end
    local function form(extra)
        local f={a={},wq=true,need={TANK=1,HEAL=1,DPS=0},minutes=60,t=""}
        for k,v in pairs(extra or {}) do f[k]=v end
        return f
    end

    -- Accept: no invite, the seat is held and everyone sees by whom.
    active=a assert(a.lfg.create(form())) tick(3)
    show(b)
    active=b b.lfg.join(a.name,"TANK") tick(3)
    assert(text(b,"Request sent") and text(b,"Cancel request"))
    tick(900)
    show(a)
    assert(text(a,"Accept") and text(a,"Decline"),"a request waits as long as the listing")
    active=a assert(a.lfg.accept(b.name)) tick(3)
    assert(#invited==0 and heard(b,"signed you up") and #whispers==0)
    local set=last("LFG_SET")
    assert(set.d==nil and set.k==nil and #set.m==1 and #set.s==1 and set.s[1].n==b.name and set.s[1].r=="TANK")
    assert(set.need.TANK==0 and set.need.HEAL==1 and set.left.HEAL==1)
    assert(text(b,"You are signed up") and text(b,"Leave") and text(b,"signed up"))
    assert(text(a,"Invite all (1)") and text(a,"Signed up"))
    assert(old.lfg.count()==1)

    -- An earlier version asks: accepted by a chat line, asking again changes nothing.
    active=old old.lfg.join(a.name,"TANK") tick(3)
    active=a assert(not a.lfg.accept(old.name) and heard(a,"No free place for TANK"))
    active=old old.lfg.join(a.name,"HEAL") tick(3)
    active=a assert(a.lfg.accept(old.name)) tick(3)
    assert(#whispers==1 and whispers[1][2]=="WHISPER" and whispers[1][3]==old.name and whispers[1][1]:find("HEAL",1,true))
    active=old old.lfg.join(a.name,"HEAL") tick(3)
    assert(#a.lfg.mine().s==2 and not next(a.lfg.mine().q) and #whispers==1)

    -- Every place held: new clients show a full group, a released one keeps the listing.
    set=last("LFG_SET")
    assert(set.left.TANK+set.left.HEAL+set.left.DPS==0 and set.need.TANK+set.need.HEAL+set.need.DPS==1)
    assert(b.lfg.count()==1 and old.lfg.count()==1 and text(b,"Group is full"))
    tick(240)
    assert(a.lfg.mine() and b.lfg.count()==1 and old.lfg.count()==1)

    -- Leaving frees the place; whoever asks gets it; then the leader takes them off.
    active=b b.lfg.leave(a.name) tick(3)
    assert(#a.lfg.mine().s==1 and heard(a,"no longer comes") and text(b,"Want to join"))
    active=b b.lfg.join(a.name,"TANK") tick(3)
    active=a a.lfg.accept(b.name) tick(3)
    active=a a.lfg.remove(b.name) tick(3)
    assert(heard(b,"took you off") and text(b,"Want to join"))
    active=b b.lfg.join(a.name,"TANK") tick(3)
    active=a a.lfg.accept(b.name) tick(3)

    -- Editing keeps the people and the second of the start; those signed up hear of a real change.
    local at=a.lfg.mine().at
    active=a assert(a.lfg.create(form({need={TANK=0,HEAL=0,DPS=0},at=at,t="bring water"}))) tick(3)
    assert(a.lfg.mine().at==at and #a.lfg.mine().s==2 and not heard(b,"changed the group"))
    active=a assert(a.lfg.create(form({need={TANK=0,HEAL=0,DPS=1},minutes=30}))) tick(3)
    assert(heard(b,"changed the group") and last("LFG_SET").left.DPS==1 and #a.lfg.mine().s==2)

    -- The leader leaves the game: strangers drop the listing, the signed up keep it.
    denied=true tick(200) denied=false
    assert(b.lfg.count()==1 and old.lfg.count()==0 and text(b,"leader offline"))
    active=a a.lfg.reset() a.lfg.events.PLAYER_ENTERING_WORLD(true,false)
    assert(a.lfg.mine() and #a.lfg.mine().s==2,"a new login keeps the list")
    for _,x in ipairs({a,b,old}) do active=x x.guild.events.PLAYER_REGEN_ENABLED() end
    active=a a.lfg.login() tick(70)
    assert(b.lfg.count()==1 and old.lfg.count()==1 and not text(b,"leader offline"))
    -- Leaving while nobody hears it: said again once the leader is back.
    denied=true tick(200)
    active=b b.lfg.leave(a.name)
    assert(b.lfg.count()==0)
    denied=false
    for _,x in ipairs({a,b,old}) do active=x x.guild.events.PLAYER_REGEN_ENABLED() end
    tick(70)
    assert(#a.lfg.mine().s==1 and a.lfg.mine().s[1].n==old.name)
    active=b b.lfg.join(a.name,"TANK") tick(3)
    active=a a.lfg.accept(b.name) tick(3)

    -- The reminder ten minutes before the start, for both sides.
    local start=RaidManagerForeverStartAlert
    assert(not start or not start:IsShown())
    tick(a.lfg.mine().at-GetServerTime()-590)
    assert(RaidManagerForeverStartAlert and RaidManagerForeverStartAlert:IsShown())
    assert(a.notify.button("start"):IsShown() and b.notify.button("start"):IsShown())

    -- One button calls everyone; who does not come may be called again.
    show(a)
    active=a text(a,"Invite all (2)").action() tick(2)
    assert(#invited==2 and invited[1]==old.name and invited[2]==b.name,table.concat(invited,","))
    assert(heard(b,"is inviting you") and text(a,"invited") and not text(a,"Invite all (2)"))
    active=a a.lfg.inviteAll() assert(#invited==2,"an open invite is not repeated")
    tick(61)
    assert(text(a,"did not join") and text(a,"Invite all (2)"))
    active=a a.lfg.inviteAll() assert(#invited==4)
    -- In the group: the held place becomes a real one, in the role signed up for.
    grouped=true names.party1=b.name
    active=a a.lfg.events.GROUP_ROSTER_UPDATE() tick(3)
    set=last("LFG_SET")
    assert(#a.lfg.mine().s==1 and #set.m==2 and set.m[2].n==b.name and set.m[2].r=="TANK" and #set.s==1)
    -- Strangers took the seats: nobody is thrown out, the leader is told.
    names.party2,names.party3="Random Stranger","Silent Stranger"
    active=a a.lfg.create(form({need={TANK=0,HEAL=0,DPS=0}}))
    assert(a.lfg.mine() and #a.lfg.mine().s==1)
    names.party4="Last Stranger"
    active=a a.lfg.events.GROUP_ROSTER_UPDATE() tick(3)
    assert(not a.lfg.mine() and last("LFG_END").r=="FULL" and b.lfg.count()==0 and old.lfg.count()==0)
    names.party1,names.party2,names.party3,names.party4=nil,nil,nil,nil
    grouped=false

    -- Closing tells the signed up.
    active=a a.lfg.create(form()) tick(3)
    active=b b.lfg.join(a.name,"HEAL") tick(3)
    active=a a.lfg.accept(b.name) tick(3)
    active=a a.lfg.close() tick(3)
    assert(heard(b,"closed the listing") and b.lfg.count()==0)

    -- A leader on an earlier version: ask, invite and decline as before, no sign-up offered.
    active=old assert(old.lfg.create(form())) tick(3)
    show(b)
    assert(text(b,"Want to join") and not text(b,"Leave"))
    active=b b.lfg.join(old.name,"TANK") tick(3)
    assert(text(b,"Request sent") and not text(b,"Cancel request"))
    active=b b.guild.message({c="LFG_LEAVE",id=old.lfg.mine().id},old.name) tick(3)
    local before=#invited
    active=old old.lfg.invite(b.name) tick(3)
    assert(#invited==before+1 and text(b,"Invited"))
    active=old old.lfg.close() tick(3)

    -- Broken new fields do not cost the listing; a forged answer does nothing.
    local base={c="LFG_SET",id=5,at=GetServerTime()+600,wq=true,a={},need={DPS=2},m={{n=a.name}}}
    for _,odd in ipairs({{left="x"},{left={TANK=9}},{left={DPS=1},s="x"},{left={DPS=1},s={{n=5},{n="x"},7}}}) do
        local p={}
        for k,v in pairs(base) do p[k]=v end
        for k,v in pairs(odd) do p[k]=v end
        active=a a.guild.message(p) tick(3)
        assert(b.lfg.count()==1 and old.lfg.count()==1)
        text(b,"Want to join")
    end
    local lines=#said[b]
    active=a a.guild.message({c="LFG_REPLY",id=5,r="ACCEPTED"},b.name)
    a.guild.message({c="LFG_REPLY",id=5,r="CHANGED"},b.name)
    a.guild.message({c="LFG_LEAVE",id=5},b.name) tick(3)
    assert(#said[b]==lines)
    for _,language in ipairs({"uk","en"}) do b.language=language b.hub.draw() end
    assert(#errors==0,errors[1])

    for _,x in ipairs({a,b}) do if x.mainVisible() then x.toggle() end end
    IsInGroup,IsInRaid,UnitIsGroupLeader,C_PartyInfo,C_LFGList,UnitGroupRolesAssigned,UnitLevel,
        names.party1,names.party2,names.party3,names.party4,C_ChatInfo.SendChatMessage=unpack(saved,1,12)
    print("Looking for Group sign-up: held places, leave, remove, edit, relog, reminder, invite all, released 1.4.19 both ways OK")
end
testSignup()

local function testInGroup()
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end
    local saved={IsInGroup,IsInRaid,UnitIsGroupLeader,C_PartyInfo,C_LFGList,UnitGroupRolesAssigned,UnitLevel,
        names.party1,names.party2,names.party3,names.party4,C_ChatInfo.SendChatMessage}
    local grouped,roles=false,{}
    IsInGroup=function(category) return category~=2 and grouped end
    IsInRaid=function() return false end
    UnitIsGroupLeader=function() return true end
    UnitGroupRolesAssigned=function(unit) return roles[unit] or "NONE" end
    UnitLevel=function() return 60 end
    local invited,whispers={}, {}
    C_PartyInfo={InviteUnit=function(n) invited[#invited+1]=n end}
    C_ChatInfo.SendChatMessage=function(text,channel,_,to) whispers[#whispers+1]={text,channel,to} end
    local a,b=client(names.raid1),client(names.raid2)
    local myName=names.player
    names.player=names.raid3
    local old=client(names.raid3,RELEASED_ADDON)
    names.player=myName
    assert(old.lfg and not old.lfg.leave,"this must be a released client with the group finder")
    local errors,said={},{[a]={},[b]={},[old]={}}
    for x,list in pairs(said) do
        x.captureError=function(e) errors[#errors+1]=tostring(e) end
        x.say=function(text) list[#list+1]=text end
    end
    local function heard(x,part)
        for _,line in ipairs(said[x]) do if line:find(part,1,true) then return true end end
    end
    tick(20)
    for _,x in ipairs({a,b,old}) do active=x x.guild.scan() end
    tick(20)
    local function last(c) for i=#packets,1,-1 do if packets[i].c==c then return packets[i] end end end
    local function show(x) active=x if not x.mainVisible() then x.toggle() end x.lfg.open() end
    local function text(x,part)
        active=x x.hub.redraw()
        local list=x.hub.body.scrolls.lfg
        for _,kind in ipairs({"button","label"}) do
            for i=1,list.used[kind] or 0 do
                local w=list.pool[kind][i]
                local value=kind=="label" and w.value or w.label.value
                if w:visible() and tostring(value):find(part,1,true) then return w end
            end
        end
    end
    local function form(extra)
        local f={a={},wq=true,need={TANK=1,HEAL=1,DPS=0},minutes=60,t=""}
        for k,v in pairs(extra or {}) do f[k]=v end
        return f
    end

    local need={TANK=1,HEAL=1,DPS=1}
    local function popup() local f=RaidManagerForeverLFGPopup return f and f:IsShown() and f or nil end
    local function icon(x,kind) local f=x.notify.button(kind) return f and f:IsShown() or false end
    local function enter(x)
        names.party1,grouped=x.name,true
        x.roster[a.name]={unit="party1",class="MAGE"}
        active=a a.lfg.events.GROUP_ROSTER_UPDATE()
    end
    local function leave(x)
        names.party1,grouped=nil,false
        x.roster[a.name]=nil
        active=a a.lfg.events.GROUP_ROSTER_UPDATE()
    end
    local function press(f,button) active=a f[button].scripts.OnClick(f[button],"LeftButton") end

    -- In the group before the listing: no icon, no button to ask with.
    enter(b)
    active=a assert(a.lfg.create(form({need=need}))) tick(3)
    assert(b.lfg.count()==1 and not icon(b,"lfg"),"the listing of my own group is no news")
    show(b)
    local inside=assert(text(b,"You are in this group"))
    assert(not inside.enabled and text(b,"Whisper") and not text(b,"Want to join"))
    local mark=#packets
    active=b b.lfg.join(a.name,"DPS") tick(3)
    for k=mark+1,#packets do assert(packets[k].c~="LFG_JOIN","a role window left open asks nothing") end
    assert(not text(b,"Request sent") and not text(b,"Cancel request"))
    -- An earlier version still asks. This is its packet: the leader is not bothered, it gets an end.
    active=b b.guild.message({c="LFG_JOIN",id=a.lfg.mine().id,role="DPS",v=1},a.name) tick(3)
    assert(not popup() and not icon(a,"request") and not a.lfg.mine().q[b.name] and not heard(a,"wants to join"))
    assert(last("LFG_REPLY").r=="INVITED" and #invited==0)
    -- Taken out of the group while the listing still names me: the game's group decides.
    b.roster[a.name]=nil tick(2)
    assert(text(b,"Want to join").enabled)
    leave(b) tick(3)
    -- The released client itself.
    enter(old) tick(3)
    active=old old.lfg.join(a.name,"DPS") tick(3)
    assert(not popup() and not icon(a,"request") and heard(old,"is inviting you"))
    show(old)
    assert(text(old,"Invited") and not text(old,"Request sent") and not text(old,"Want to join"))
    leave(old) tick(3)

    -- Asked, then invited the usual way: window, icon and the player's request all end.
    active=b b.lfg.join(a.name,"DPS") tick(3)
    assert(popup() and icon(a,"request") and text(b,"Cancel request"))
    enter(b) tick(3)
    assert(not popup() and not icon(a,"request") and text(b,"You are in this group") and not text(b,"Cancel request"))
    leave(b) tick(3)
    assert(text(b,"Want to join").enabled,"out of the group: may ask again")

    -- The request is gone a moment before the click: every button still closes the window.
    for _,button in ipairs({"yes","also","no"}) do
        active=b b.lfg.join(a.name,"DPS") tick(3)
        local f=assert(popup())
        a.lfg.mine().q[b.name]=nil
        press(f,button)
        assert(not popup() and #invited==0,button)
        active=b b.lfg.leave(a.name) tick(3)
    end

    -- Whoever leaves the guild takes the window along.
    active=b b.lfg.join(a.name,"DPS") tick(3)
    assert(popup())
    local member=a.guild.members[b.name]
    a.guild.members[b.name]=nil tick(3)
    assert(not popup() and not icon(a,"request"))
    a.guild.members[b.name]=member
    -- A second request does not lose its window to the first one's end.
    active=old old.lfg.reset() tick(1)
    active=a a.lfg.close() tick(3)
    active=a a.lfg.create(form({need=need})) tick(3)
    active=b b.lfg.join(a.name,"DPS") tick(3)
    active=old old.lfg.join(a.name,"HEAL") tick(3)
    enter(b) tick(3)
    assert(popup() and popup().text:GetText():find(old.name,1,true))
    press(popup(),"no") tick(3)
    assert(not popup() and heard(old,"declined your request"))
    leave(b)
    active=a a.lfg.close() tick(3)
    for _,language in ipairs({"uk","en"}) do b.language=language b.hub.draw() end
    assert(#errors==0,errors[1])

    for _,x in ipairs({b,old}) do active=x if x.mainVisible() then x.toggle() end end
    IsInGroup,IsInRaid,UnitIsGroupLeader,C_PartyInfo,C_LFGList,UnitGroupRolesAssigned,UnitLevel,
        names.party1,names.party2,names.party3,names.party4,C_ChatInfo.SendChatMessage=unpack(saved,1,12)
    print("Looking for Group inside the group: no request, no dead window, released 1.4.19 OK")
end
testInGroup()

-- Alts: one account database shared by several characters, one of them online at a time.
local function testAlts()
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end
    local first,other,third=names.raid1,names.raid2,names.raid3
    local second,early,outsider,legacy="Second Twink","Early Twink","Far Away","Old Timer"
    local saved={GetNumGuildMembers,GetGuildRosterInfo}
    guild="Alpha"
    local rosters={Alpha={first,other,third,second,early,legacy},Beta={outsider}}
    GetNumGuildMembers=function() return #rosters[guild] end
    GetGuildRosterInfo=function(i)
        return rosters[guild][i].."-Forever","Member",rosters[guild][i]==other and 0 or 2,60,nil,nil,nil,nil,true,nil,"MAGE"
    end
    -- `early` played this account before alts existed: only its bank flags are left.
    local db={language="en",settings={},tierBank={[early]={}}}
    local function login(name) return client(name,nil,db) end
    local function logout(c)
        tick(15)
        for i=#clients,1,-1 do if clients[i]==c then table.remove(clients,i) end end
    end
    local function seen(c)
        local out={}
        for main,list in pairs(c.guild.alts()) do out[#out+1]=main.."="..table.concat(list,",") end
        table.sort(out)
        return table.concat(out,";")
    end
    local function expect(main,...)
        local list={...} table.sort(list)
        return main.."="..table.concat(list,",")
    end
    local b=client(other)

    -- The first character becomes the main; a lone one publishes nothing.
    rosters.Alpha={first,other,third,legacy}
    local a=login(first)
    assert(db.account.main==first and db.account.at==0 and not a.guild.accountLink())
    tick(15)
    assert(b.guild.db.WISHLIST[first] and not b.guild.db.WISHLIST[first].account)
    -- The earlier character is known from the account database once the roster shows it.
    -- We see it at once; others wait until it confirms from its own record.
    rosters.Alpha={first,other,third,second,early,legacy}
    a.guild.scan() tick(15)
    assert(seen(a)==expect(first,early))
    assert(b.guild.db.WISHLIST[first].account and seen(b)=="","one record alone proves nothing")
    logout(a)

    local s=login(second)
    assert(db.account.main==first,"the second character does not take the main over")
    tick(15)
    assert(seen(s)==expect(first,second,early))
    assert(seen(b)=="","the first record does not know this character yet")
    logout(s)
    a=login(first) tick(15)
    assert(seen(b)==expect(first,second),"two clients agree once both records name each other")
    logout(a)
    local e=login(early) tick(15)
    assert(seen(b)==expect(first,second,early))
    logout(e)

    -- A new main: the stale records of the others still lose to the newest choice.
    s=login(second) tick(15)
    local before=#frames
    s.openSettings() advance(1)
    local press
    for i=before+1,#frames do
        local w=frames[i]
        if w:visible() and w.scripts.OnClick and w.label and w.label.value=="Make this character main" then press=w end
    end
    assert(press,"the settings button")
    press.scripts.OnClick(press,"LeftButton")
    RaidManagerForeverWindow:Hide()
    assert(db.account.main==second and db.account.at>0)
    tick(15)
    assert(b.guild.db.WISHLIST[first].account.main==first,"that record is stale")
    assert(seen(b)==expect(second,first,early) and seen(s)==seen(b))
    local d=client(third) assert(d.guild.sync()) tick(25)
    assert(seen(d)==seen(b),"a late client reads the same")

    -- Each alt's card names the main, in both languages; the main's card lists nothing.
    local function card(language)
        b.language=language
        local from=#frames
        if not b.mainVisible() then b.toggle() end
        b.hub.go(2) advance(1)
        b.hub.redraw() advance(1)
        local rows={}
        for _,w in ipairs(frames) do
            local value=tostring(w.value or "")
            if w:visible() and value:find(language=="en" and "Alt of " or "Альт персонажа ",1,true) then rows[#rows+1]=value end
        end
        RaidManagerForeverWindow:Hide()
        return rows
    end
    active=b
    local rows=card("en")
    local of="Alt of "..b.hub.nick(second)
    assert(#rows==2 and rows[1]==of and rows[2]==of,table.concat(rows,"; "))
    assert(#card("uk")==2)
    b.language="en"

    -- A claim over someone else's character is not believed, nor is a broken field.
    local function claim(account)
        assert(d.guild.put("WISHLIST",third,{class="MAGE",wishlist={},equip={},updatedAt=GetServerTime(),account=account},"WL_OPS"))
        tick(10)
        assert(b.guild.db.WISHLIST[third].by==third)
        return seen(b)
    end
    local good=seen(b)
    assert(claim({main=third,at=GetServerTime(),chars={third,first,second}})==good)
    assert(claim("garbage")==good and claim({chars={1,{}},main=7,at="x"})==good)
    assert(claim({main=third,at=1e18,chars={third,first}})==good)

    -- A released client keeps the field, patches it, relays it and sends its own without it.
    local myName=names.player
    names.player=legacy
    local c=client(legacy,OLD_ADDON)
    names.player=myName
    active=c assert(c.guild.sync()) tick(25)
    local function held() return c.guild.db.WISHLIST[second].account end
    assert(held() and held().main==second and #held().chars==3)
    assert(c.guild.db.WISHLIST[first].account)
    active=s s.assign(s.hints.HEAD[1],"HEAD",1) tick(15)
    assert(held().main==second and c.guild.db.WISHLIST[second].wishlist[s.hints.HEAD[1]])
    active=c c.assign(c.hints.HEAD[2],"HEAD",2) tick(15)
    assert(b.guild.db.WISHLIST[legacy].wishlist[c.hints.HEAD[2]] and not b.guild.db.WISHLIST[legacy].account)
    b.guild.db.WISHLIST[second],b.db[second]=nil,nil
    local all=clients
    clients={b,c}
    advance(30)
    active=b assert(b.guild.sync()) tick(25)
    assert(b.guild.db.WISHLIST[second].account.main==second,"relayed by the old client")
    assert(seen(b)==good)
    clients=all

    -- A character in another guild is neither published nor shown here.
    logout(s)
    guild="Beta"
    local o=login(outsider)
    assert(db.account.chars[outsider]=="Horde:Beta" and not o.guild.accountLink())
    logout(o)
    guild="Alpha"
    a=login(first) tick(15)
    for _,name in ipairs(a.guild.accountLink().chars) do assert(name~=outsider) end
    assert(seen(b)==expect(second,first,early))

    -- A partial roster keeps offline characters; leaving the guild drops them.
    a.guild.trackAlts(false)
    assert(#a.guild.accountLink().chars==3)
    rosters.Alpha={first,other,third,early,legacy}
    a.guild.scan() b.guild.scan() tick(15)
    assert(db.account.chars[second]==false)
    assert(seen(a)==expect(first,early) and seen(b)==expect(first,early),"the main left, the older choice returns")
    assert(#b.guild.db.WISHLIST[first].account.chars==2)
    rosters.Alpha={first,other,third,legacy}
    a.guild.scan() b.guild.scan() tick(15)
    assert(seen(a)=="" and seen(b)=="" and not b.guild.db.WISHLIST[first].account)
    assert(#card("en")==0)

    GetNumGuildMembers,GetGuildRosterInfo=unpack(saved)
    print("Alts: first main, change of main, two clients, forged claims, other guild, leaving and the 1.0.0 client OK")
end
testAlts()

local function testHome()
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end
    local me,peer=names.raid1,names.raid2
    local saved={GetNumGuildMembers,GetGuildRosterInfo,C_Club,C_TradeSkillUI,GetGuildRosterShowOffline,SetGuildRosterShowOffline}
    guild="Alpha"
    -- name, class, level, online
    local rows={{me,"MAGE",60,true},{peer,"WARRIOR",60,true},{"Quiet Rogue","ROGUE",42,false},
        {"Quiet Druid","DRUID",60,false}}
    local showOffline,toggles=false,0
    GetGuildRosterShowOffline=function() return showOffline end
    SetGuildRosterShowOffline=function(v) showOffline=v toggles=toggles+1 end
    GetNumGuildMembers=function() return #rows,nil,2 end
    GetGuildRosterInfo=function(i)
        local r=rows[i]
        return r[1].."-Forever","Member",r[1]==me and 0 or 2,r[3],nil,nil,nil,nil,r[4],nil,r[2]
    end
    C_Club,C_TradeSkillUI=nil,{}
    local a=client(me,nil,{language="en",settings={}})
    active=a
    local g,H=a.guild,a.hub
    local function text(part)
        local list=H.body.scrolls and H.body.scrolls.home
        for _,surface in ipairs({list,H.body}) do
            for _,kind in ipairs({"label","button"}) do
                for i=1,surface and surface.used[kind] or 0 do
                    local w=surface.pool[kind][i]
                    local value=kind=="label" and w.value or w.label.value
                    if w:visible() and tostring(value):find(part,1,true) then return w end
                end
            end
        end
    end
    tick(8)
    a.toggle()
    assert(H.section==9,"the first window opens on Home")
    assert(toggles==2 and showOffline==false,"the offline filter is read once and put back")
    local data=a.home.collect()
    assert(data.total==4 and data.known==4 and data.online==2 and data.top==3)
    assert(data.classes.ROGUE==1 and data.classes.DRUID==1)
    -- My role is chosen (the test character says RDD), the rogue is only guessed.
    assert(data.roles.RDD.chosen==1 and data.roles.MDD.guessed==1 and data.unknown==2)
    assert(data.addon==1 and data.shared==0 and not data.fromGame)
    assert(text("Home shows")==nil and text("Characters") and text("Nobody has shared professions yet"))
    assert(text("No rosters yet"))

    g.put("PROFS",me,{jobs={[171]={skill=300,recipes={}},[182]={skill=200,recipes={}}}},"PROFS_UPD")
    g.put("ROSTERS","Home:1",{owner=me,core={me},bench={},size=10,name="First",progress={["Barrow Deeps"]=4}},"ROSTER_UPD")
    tick(2)
    data=a.home.collect()
    assert(data.shared==1 and data.professions[171]==1 and not data.professions[182])
    assert(data.rosters[1].name=="First" and data.rosters[1].raids[1].down==4 and data.rosters[1].raids[1].total==9)
    H.redraw()
    assert(text("First") and text("4/9") and text("of 1 who shared"))
    -- Both widths, and a language switch.
    for _,size in ipairs({{980,500,true},{1400,700,false}}) do
        H.w,H.h,H.chat=size[1],size[2],size[3]
        H.draw()
        assert(H.section==9 and text("First"))
    end
    a.language="uk" H.draw() assert(text("Прогрес ростерів")) a.language="en" H.draw()

    -- The window comes back where it was left, not on Home.
    H.go(3) a.toggle() a.toggle() assert(H.section==3)
    H.go(9)
    g.openRoster("Home:1") assert(H.section==2)

    -- The game's own list wins when it has professions.
    local info={{profession1ID=171,profession1Rank=300},{profession1ID=186,profession1Rank=300,profession2ID=171,profession2Rank=1},{}}
    local enabled,asked=true,0
    C_Club={GetGuildClubId=function() return 7 end,
        GetClubMembers=function() asked=asked+1 return {1,2,3} end,
        GetMemberInfo=function(_,i) return info[i] end}
    C_TradeSkillUI.IsGuildTradeSkillsEnabled=function() return enabled end
    -- A client that failed stays quiet until the next login.
    assert(not a.home.collect().fromGame and asked==0)
    clients={}
    a=client(me,nil,{language="en",settings={}})
    active=a g=a.guild H=a.hub
    tick(8)
    data=a.home.collect()
    assert(data.fromGame and data.shared==2 and data.professions[171]==1 and data.professions[186]==1)
    a.toggle()
    assert(text("whole guild") and text("Have professions"))

    -- A server that fills nothing in: waits a little, then gives up for good.
    clients={}
    a=client(me,nil,{language="en",settings={}})
    active=a tick(8)
    info={{},{},{}}
    assert(not a.home.collect().fromGame)
    advance(11)
    assert(not a.home.collect().fromGame)
    local before=asked
    info={{profession1ID=171,profession1Rank=300}}
    advance(11)
    assert(not a.home.collect().fromGame and asked==before,"not asked again")

    -- A broken call is silent too.
    clients={}
    a=client(me,nil,{language="en",settings={}})
    active=a tick(8)
    C_Club.GetClubMembers=function() error("not here") end
    assert(not a.home.collect().fromGame)

    GetNumGuildMembers,GetGuildRosterInfo,C_Club,C_TradeSkillUI,GetGuildRosterShowOffline,SetGuildRosterShowOffline=unpack(saved,1,6)
    print("Home: counts, roles, synced and game professions, quiet failure, rosters, offline filter and both sizes OK")
end
testHome()

-- The header while the game blocks addon messages: every state, its tooltip and the way out.
local function testLockdownHeader()
    for _,f in ipairs(frames) do f.events=nil end
    clients={}
    advance(120)
    for fn in pairs(pumps) do pumps[fn]=nil end
    local me,peer,released=names.raid1,names.raid2,names.raid3
    local saved={InCombatLockdown,IsInInstance,GameTooltip.SetText,GameTooltip.AddLine,GameTooltip.SetOwner,GameTooltip.IsOwned}
    guild="Alpha"
    local fight,inside=false,false
    InCombatLockdown=function() return fight end
    IsInInstance=function() return inside end
    local lines,owner={},nil
    GameTooltip.SetOwner=function(_,f) owner,lines=f,{} end
    GameTooltip.SetText=function(_,v) lines[1]=v end
    GameTooltip.AddLine=function(_,v) lines[#lines+1]=v end
    GameTooltip.IsOwned=function(self,f) return self.shown and owner==f end
    local function said(part) return table.concat(lines,"\n"):find(part,1,true) end
    local function fresh(n,language)
        return client(n,nil,{language=language or "en",settings={}})
    end
    local a,b=fresh(me),fresh(peer)
    local mine=names.player
    names.player=released
    local old=client(released,OLD_ADDON,{language="en",settings={}})
    names.player=mine
    local g,H=a.guild,a.hub
    tick(20)
    -- Only this client is blocked: the others keep receiving.
    local function block(on)
        C_ChatInfo.InChatMessagingLockdown=function() return on and active==a end
    end
    local function step(seconds)
        for i=1,seconds*4 do
            advance(.25)
            for fn in pairs(pumps) do
                for j=1,20 do
                    local k,v=debug.getupvalue(fn,j)
                    if k=="G" then for _,c in ipairs(clients) do if c.guild==v then active=c end end break end
                end
                fn()
            end
        end
        active=a
    end
    local function shown() local x=H.indicator return x:IsShown() and x.label.value or nil end
    local function hover() owner=nil H.indicator.scripts.OnEnter(H.indicator) end
    active=a

    -- Blocked before the window was ever drawn: a button that never spun must not break.
    block(true)
    a.toggle() H.go(1)
    assert(shown()=="II    Paused","nothing to send: paused")
    hover()
    assert(lines[1]=="Sync paused" and said("right now") and said("Nothing is waiting") and said("once the game allows it"))
    assert(said("not queued") and not said("Waiting:") and not said("Auto Sync is off"))

    -- The open tooltip follows combat and the instance without another hover.
    fight=true step(2)
    assert(said("while you are in combat.") and said("after you leave combat or the instance"))
    fight,inside=false,true step(2)
    assert(said("while you are in an instance.") and not said("in combat."))
    fight=true step(2)
    assert(said("in an instance and in combat."))

    -- Something saved under the block: in queue, named, and not sent.
    g.put("PROFS",me,{jobs={[171]={skill=300,recipes={[31]=true}}}},"PROFS_UPD")
    assert(shown()=="II    In queue")
    step(2)
    assert(lines[1]=="Messages in queue" and said("Waiting: Professions") and not said("No guildmates"))
    assert(not b.guild.db.PROFS[me] and not old.guild.db.PROFS[me])

    -- A wishlist still in its delay is waiting too.
    a.me.wishlist={} a.assign(a.hints.HEAD[1],"HEAD",2)
    step(1)
    assert(said("Waiting: Wishlist, Professions"))

    -- Messages without a saved record behind them.
    g.message({c="LFG_ASK"},nil,"lfg-ask")
    step(1)
    assert(not said("Looking for Group"),"asking for listings is not the player's data")
    g.message({c="LFG_JOIN",id=1,role="TANK"},peer)
    g.forward({lockID="0-1",started=GetServerTime(),raid="Barrow Deeps",bosses={}})
    step(1)
    assert(said("Looking for Group, Raid Loot"))

    g.online=false step(1) assert(said("No guildmates online")) g.online=true
    g.settings.autoUpdate=false step(1) assert(said("Auto Sync is off")) g.settings.autoUpdate=nil

    -- Redraws, tab switches and both widths keep the state.
    for _,w in ipairs({980,1400}) do H.w=w H.draw() assert(shown()=="II    In queue") end
    H.go(5) assert(shown()=="II    In queue")

    -- The block ends with no event at all: the queue still leaves by itself.
    fight,inside=false,false
    hover()
    block(false)
    local spun=false
    for i=1,120 do
        step(.25)
        if shown()=="Syncing" then spun=true assert(not GameTooltip:IsShown(),"no tooltip while syncing") end
    end
    assert(spun and not shown() and not next(g.db.dirty),"sent and cleared")
    assert(b.guild.db.PROFS[me].jobs[171].recipes[31] and b.guild.db.WISHLIST[me].wishlist[a.hints.HEAD[1]])
    assert(old.guild.db.PROFS[me].jobs[171].recipes[31],"the released 1.0.0 gets the late records")

    -- Blocked with nothing to send, then free again: the header empties.
    block(true) step(2) assert(shown()=="II    Paused")
    hover() block(false) step(2)
    assert(not shown() and not GameTooltip:IsShown())
    -- And the queue is not left paused: others' requests are answered again.
    active=b b.guild.syncDue=0 b.guild.db.PROFS[me]=nil assert(b.guild.sync()) step(30)
    assert(b.guild.db.PROFS[me])

    -- A held record (its exchange is off) is not announced as waiting.
    g.setShares("PROFS",false)
    g.put("PROFS",me,{jobs={[171]={skill=301,recipes={[31]=true}}}},"PROFS_UPD")
    block(true) step(2)
    assert(shown()=="II    Paused" and #g.waiting()==0)

    -- A wide font shrinks the label; the usual one returns with a short text.
    a.language="uk" H.draw()
    assert(shown()=="II    Пауза")
    hover()
    assert(lines[1]=="Синхронізацію призупинено" and said("У черзі порожньо"))
    g.put("ROSTERS","Alpha:1",{owner=me,core={me},bench={},size=10,name="One"},"ROSTER_UPD")
    step(1)
    assert(shown()=="II    У черзі" and said("Чекає відправки: Ростери") and said("Нікого з гільдії")==nil)
    a.language="en"

    -- Outside a guild there is nothing to sync.
    guild=nil
    local inGuild=IsInGuild
    IsInGuild=function() return false end
    g.scan() H.draw() step(2)
    assert(not g.status() and not H.indicator:IsShown())
    IsInGuild=inGuild guild="Alpha"

    block(false)
    InCombatLockdown,IsInInstance,GameTooltip.SetText,GameTooltip.AddLine,GameTooltip.SetOwner,GameTooltip.IsOwned=unpack(saved,1,6)
    C_ChatInfo.InChatMessagingLockdown=function() return denied end
    print("Lockdown header: paused, in queue, combat and instance wording, late delivery without events, 1.0.0, both languages and no guild OK")
end
testLockdownHeader()

-- A roster remembers the cell a player stands in ("roles", optional) and Core may hold more
-- players than the raid size: the same through the real 1.0.0, 1.0.9 and 1.4.19.
local function testRosterRoles()
    local me,peer,officer=names.raid1,names.raid2,names.raid3
    local saved={GetNumGuildMembers,GetGuildRosterInfo,GetGuildRosterShowOffline,InCombatLockdown,C_EncodingUtil.SerializeCBOR,C_GuildInfo}
    local mine=names.player
    guild="Alpha"
    local rows,order,total,showOffline={},{},nil,true
    local function join(n,rank) rows[n]=rank order[#order+1]=n end
    local function leave(n)
        rows[n]=nil
        for i,v in ipairs(order) do if v==n then table.remove(order,i) break end end
    end
    local extra={}
    join(me,0) join(peer,2) join(officer,1)
    for i=1,10 do extra[i]="Extra Raider"..string.char(96+i) join(extra[i],2) end
    GetNumGuildMembers=function() return total or #order,#order,#order end
    GetGuildRosterShowOffline=function() return showOffline end
    GetGuildRosterInfo=function(i)
        local n=order[i]
        if n then return n.."-Forever",guildRanks[rows[n]+1],rows[n],60,nil,nil,nil,nil,true,nil,"MAGE" end
    end
    -- Real packets are copies: nobody may share a table with the sender.
    local function deep(t)
        if type(t)~="table" then return t end
        local r={}
        for k,v in pairs(t) do r[k]=deep(v) end
        return r
    end
    C_EncodingUtil.SerializeCBOR=function(p) return saved[5](deep(p)) end
    local asked=0
    C_GuildInfo={GuildRoster=function() asked=asked+1 end}
    local function reset()
        for _,f in ipairs(frames) do f.events=nil end
        clients={}
        advance(120)
        for fn in pairs(pumps) do pumps[fn]=nil end
    end
    local function join3(root)
        reset()
        local a,b=client(me,nil,{language="en",settings={}}),client(peer,nil,{language="en",settings={}})
        names.player=officer
        local c=client(officer,root,{language="en",settings={}})
        names.player=mine
        active=a
        tick(20)
        return a,b,c
    end
    local function has(list,n) for i,v in ipairs(list) do if v==n then return i end end end
    local function roster(c,id) return c.guild.db.ROSTERS[id] end
    local function make(a,core,size)
        active=a
        local id=a.guild.id()
        assert(a.guild.put("ROSTERS",id,{owner=me,core=core,bench={},size=size or 10,name="Ten"},"ROSTER_UPD"))
        return id
    end

    for name,root in pairs({["1.0.0"]=OLD_ADDON,["1.0.9"]=LAST_ADDON,["1.4.19"]=RELEASED_ADDON}) do
        local a,b,c=join3(root)
        local id=make(a,{me})
        a.guild.move(id,peer,"core","TANK") tick(5)
        for _,x in ipairs({a,b,c}) do
            assert(roster(x,id).roles[peer]=="TANK" and #roster(x,id).core==2,name.." gets it")
        end
        -- The released version edits the same roster: the field goes back untouched.
        active=c c.guild.move(id,extra[1],"core") tick(5)
        assert(has(roster(a,id).core,extra[1]) and roster(a,id).roles[peer]=="TANK","an edit in "..name)
        active=c c.guild.move(id,peer,"bench") tick(5)
        assert(has(roster(a,id).bench,peer) and roster(a,id).roles[peer]=="TANK")
        active=a a.guild.move(id,peer,"core") tick(5)
        assert(a.guild.rosterRole(roster(a,id),peer)=="TANK","back into the same cell")
        -- It removes the player and knows nothing of roles: the leftover does not come alive.
        active=c c.guild.move(id,peer) tick(5)
        assert(not has(roster(a,id).core,peer))
        active=a a.guild.move(id,peer,"core") tick(5)
        assert(a.guild.rosterRole(roster(a,id),peer)=="RDD" and not roster(c,id).roles)
        -- More than the size: accepted, shown and passed on.
        for i=2,9 do active=a a.guild.move(id,extra[i],"core",i==9 and "HEAL" or nil) end
        tick(6)
        assert(#roster(a,id).core==11 and #roster(c,id).core==11,name.." accepts 11 of 10")
        active=c
        assert(#c.guild.view().groups[1].core==11)
        c.guild.move(id,extra[10],"core") tick(5)
        assert(#roster(a,id).core==11,name.." itself adds nobody to a full Core")
        c.guild.move(id,extra[2],"bench") tick(5)
        assert(#roster(a,id).core==10 and roster(a,id).roles[extra[9]]=="HEAL")
        -- A roster made there has no field at all.
        active=c
        local own=c.guild.id()
        assert(c.guild.put("ROSTERS",own,{owner=officer,core={officer},bench={},size=10,name="Old"},"ROSTER_UPD"))
        tick(5)
        assert(a.guild.rosterRole(roster(a,own),officer)=="RDD" and #a.guild.view().groups==2)
        -- A late client reads the roster from the released one alone.
        b.guild.db.ROSTERS[id]=nil
        clients={b,c} advance(30)
        active=b assert(b.guild.sync()) tick(25)
        assert(roster(b,id) and roster(b,id).roles[extra[9]]=="HEAL","relayed by "..name)
        -- The roster board: one player from a roster into another, as every version reads it.
        clients={a,b,c} advance(30)
        local other=make(a,{me}) tick(5)
        local size=#roster(a,id).core
        active=a a.guild.shift(id,other,extra[9],"core","TANK") tick(5)
        for _,x in ipairs({a,b,c}) do
            assert(not has(roster(x,id).core,extra[9]) and #roster(x,id).core==size-1,"left the first, "..name)
            assert(has(roster(x,other).core,extra[9]) and roster(x,other).roles[extra[9]]=="TANK","in the second, "..name)
        end
        a.guild.shift(other,"nowhere",extra[9],"core")
        a.guild.setFighting(true) a.guild.shift(other,id,extra[9],"core") a.guild.setFighting(false)
        assert(has(roster(a,other).core,extra[9]),"no such roster, or a fight: the player stays")
    end

    local a,b,c=join3()
    local g=a.guild
    -- Values nobody can read mean the player's own role.
    for _,bad in ipairs({"garbage",{[peer]="KING"},{[peer]={}},{[peer]="off"},{[peer]=7},7}) do
        local id=make(a,{me,peer})
        local v=deep(roster(a,id)) v.roles=bad
        assert(g.put("ROSTERS",id,v,"ROSTER_UPD")) tick(4)
        active=b
        assert(b.guild.rosterRole(roster(b,id),peer)=="RDD" and b.guild.view())
        active=a g.move(id,peer,"core","MDD")
        assert(roster(a,id).roles[peer]=="MDD")
        assert(g.delete("ROSTERS",id)) tick(2)
    end

    local id=make(a,{me,peer})
    local function rev() return roster(a,id).rev end
    g.move(id,peer,"core","HEAL")
    assert(#roster(a,id).core==2 and has(roster(a,id).core,peer)==2 and roster(a,id).roles[peer]=="HEAL")
    -- The same place writes nothing, the own role leaves no field.
    local at=deep(roster(a,id))
    g.move(id,peer,"core","HEAL") g.move(id,peer,"core") g.move(id,extra[1])
    assert(rev()==at.rev and roster(a,id).updatedAt==at.updatedAt)
    g.move(id,peer,"core","RDD") assert(not roster(a,id).roles)
    g.move(id,peer,"core","TANK") g.move(id,peer,"bench")
    assert(roster(a,id).roles[peer]=="TANK" and #roster(a,id).core==1)
    -- Transfer keeps it.
    tick(4) active=a
    assert(g.transfer(id,officer)) tick(5)
    assert(roster(b,id).owner==officer and roster(b,id).roles[peer]=="TANK")
    active=a g.move(id,peer) assert(not roster(a,id).roles)
    -- The profile keeps its own role.
    g.move(id,peer,"core","TANK")
    assert(g.person(peer).main=="RDD")
    -- A fight changes nothing; both the event and the game's own answer count.
    g.setFighting(true) g.move(id,peer) assert(has(roster(a,id).core,peer))
    g.setFighting(false) InCombatLockdown=function() return true end
    g.move(id,peer) assert(has(roster(a,id).core,peer))
    InCombatLockdown=saved[4]

    -- Leaving the guild. First: lists that must remove nobody.
    for _,x in ipairs(clients) do active=x assert(x.guild.sync()) tick(25) end
    for _,x in ipairs(clients) do assert(x.guild.synced and not x.guild.exchanging(),"cleaning may run") end
    active=a
    g.move(id,extra[1],"core","TANK") g.move(id,extra[2],"bench") tick(40)
    local function whole() return has(roster(a,id).core,extra[1]) and has(roster(a,id).bench,extra[2]) and has(roster(a,id).core,peer) end
    local function scan() for _,x in ipairs(clients) do active=x x.guild.scan() end active=a end
    leave(extra[1]) total=#order+1 -- cut short: the count says one more than could be read
    for _=1,6 do scan() tick(10) end
    assert(whole(),"an incomplete list removes nobody")
    total=nil showOffline=false
    for _=1,6 do scan() tick(10) end
    assert(whole(),"nor does a list without offline players")
    showOffline=true total=0
    for _=1,6 do scan() tick(10) end
    assert(whole(),"nor an empty one")
    -- One complete list, then a cut one: the count starts again.
    total=nil scan() total=#order+1 tick(6) scan() tick(35)
    assert(whole(),"one complete list is not enough")
    total=nil asked=0 scan() tick(35)
    assert(whole() and asked>0,"it asks the game for a second list")
    -- Missing once and back in the next list.
    join(extra[1],2) scan() tick(35)
    assert(whole() and roster(a,id).roles[extra[1]]=="TANK")

    -- Shown members are the real ones even before the record is cleaned.
    leave(extra[1]) scan()
    assert(#g.view().groups[1].core==2 and whole())
    -- Not synced yet, in a fight: waits.
    tick(6)
    local synced={}
    for i,x in ipairs(clients) do synced[i]=x.guild.synced x.guild.synced=nil end
    scan() tick(35) assert(whole(),"not before the exchange")
    for i,x in ipairs(clients) do x.guild.synced=synced[i] end
    InCombatLockdown=function() return true end
    scan() tick(35) assert(whole(),"not in a fight")
    InCombatLockdown=saved[4]
    -- A raider's client has no right to do it.
    clients={b} scan() tick(6) scan() tick(35)
    assert(has(roster(b,id).core,extra[1]),"a raider changes nothing")
    clients={a,b,c}
    scan() tick(6) scan() tick(40)
    for _,x in ipairs(clients) do
        local r=roster(x,id)
        assert(not has(r.core,extra[1]) and has(r.core,peer) and has(r.bench,extra[2]),x.name)
        assert(r.roles[peer]=="TANK" and not r.roles[extra[1]])
    end

    GetNumGuildMembers,GetGuildRosterInfo,GetGuildRosterShowOffline,InCombatLockdown,C_EncodingUtil.SerializeCBOR,C_GuildInfo=unpack(saved,1,6)
    names.player=mine
    print("Rosters: a cell of the leader's choice, 11 of 10, fights, players who left the guild, and 1.0.0, 1.0.9, 1.4.19 both ways OK")
end
testRosterRoles()

-- The version in a sync request (`av`) is for the debug log. Released versions never read it.
local function testVersionField()
    local mine=names.player
    local saved=clients
    local av=a.DebugLog.version
    a.DebugLog.version=function() return "9.9.9" end
    names.player=names.raid2
    clients={a,b}
    advance(30)
    active=a a.guild.scan() b.guild.scan()
    assert(a.guild.sync()) tick(20)
    assert(b.guild.versions[a.name]=="9.9.9" and b.DebugLog.report():find("version of "..a.name.."  9.9.9",1,true))
    for name,root in pairs({["1.0.0"]=OLD_ADDON,["1.0.9"]=LAST_ADDON,["1.4.19"]=RELEASED_ADDON}) do
        names.player=names.raid3
        local old=client(names.raid3,root,{language="en",settings={}})
        clients={a,old}
        a.guild.versions[old.name]=nil
        advance(700)
        active=old old.guild.scan()
        active=a a.guild.scan()
        old.me.note="from "..name
        active=old old.changed() tick(15)
        -- The old one is asked with the new field, answers it and hands over what it has.
        a.guild.db.WISHLIST[old.name]=nil
        advance(30)
        local from=#packets
        active=a assert(a.guild.sync()) tick(30)
        local asked,answered
        for i=from+1,#packets do
            if packets[i].c=="SYNC_CHECK" and packets[i].av=="9.9.9" then asked=true end
            if packets[i].c=="SYNC_CLAIM" and packets[i].target==a.name then answered=true end
        end
        assert(asked and answered,name.." did not answer the request")
        assert(a.guild.db.WISHLIST[old.name],name.." did not hand over its record")
        -- Its own request has no version, and nobody minds.
        advance(30)
        active=old assert(old.guild.sync()) tick(20)
        assert(a.guild.versions[old.name]==nil)
        assert(not old.ErrorLog or #old.ErrorLog.entries()==0,name.." logged an error")
    end
    a.DebugLog.version,clients,names.player=av,saved,mine
    print("sync request with a version: noted by the new one, no matter for 1.0.0, 1.0.9 and 1.4.19 OK")
end
testVersionField()
