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
    assert(tag=="FGH1" and #msg<=255 and not denied)
    assert(ch=="GUILD" or ch=="WHISPER" and to)
    if nextCode~=0 then local code=nextCode nextCode=0 return code end
    for _,c in ipairs(clients) do
        if c~=active and (not to or c.name==to) then c.receive(tag,msg,ch,active.name) end
    end
    return 0
end
local function client(n)
    local c={name=n,me={main="RDD",updatedAt=GetServerTime(),class="MAGE",equip={},wishlist={},tier="000000"},roster={}}
    ForeverGuildHubDB={language="en",settings={uiTheme=n==names.raid1 and "classic" or "hybrid"}}
    for file in io.lines(addon.."/"..addon..".toc") do
        file=file:gsub("\r","")
        if file:match("%.lua$") then assert(loadfile(addon.."/"..file))(addon,c) end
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
                if k=="G" then active=v==g and a or b break end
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
local start=GetServerTime()
h.put("EVENTS",e,{owner=b.name,roster=id,raid="Barrow Deeps",size=10,title="Test Raid",startTs=start,endTs=start+900,
    invites={[a.name]="RDD",[b.name]="HEAL"}},"EVENT_CREATE")
tick(2)
assert(g.db.EVENTS[e].title=="Test Raid")
g.rsvp({id=e},"Confirmed")
tick(2)
assert(h.db.EVENTS["r:"..e..":"..a.name].status=="Confirmed")
h.recordRun({lockID="0-123",started=start,raid="Barrow Deeps",bosses={{name="Boss",players={[b.name]="MAGE"},at=start,distributed=true,guildKey=h.key,drops={}}}})
tick(1)
assert(g.view().events[1].lockID=="0-123")
local boss={name="Boss Two",players={[b.name]="MAGE"},at=start+15,drops={{id=279493,rows={},at=start+15}}}
b.Loot.run={lockID="0-123",started=start,raid="Barrow Deeps",bosses={boss}}
h.finish(boss,false)
assert(not boss.distributed)
h.finish(boss,true)
tick(1)
assert(boss.closed and g.view().events[1].loot.bosses[2].drops[1].id==279493)
local final={name="Boss Three",players={[b.name]="MAGE"},at=start+30,drops={{id=279493,rows={},at=start+30,winner=b.name}}}
table.insert(b.Loot.run.bosses,final)
h.finish(final,false)
tick(2)
assert(g.view().events[1].loot.bosses[3].drops[1].winner==b.name)

for i=1,3 do
    current=i
    g.events.GUILDBANKFRAME_OPENED()
    g.events.GUILDBANKBAGSLOTS_CHANGED()
    g.events.GUILDBANKFRAME_CLOSED()
    tick(1)
end
assert(h.db.BANK.snapshot.tabs[1] and h.db.BANK.snapshot.tabs[2] and not h.db.BANK.snapshot.tabs[3])
g.events.TRADE_SKILL_SHOW()
assert(not g.db.PROFS[a.name])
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
    return false
end
assert(not hasLabel(H.body.scrolls.guild,names.raid3) and not H.body.pool.check[1].checked)
click("Show players without the addon")
assert(hasLabel(H.body.scrolls.guild,names.raid3) and H.body.pool.check[1].checked)
assert(not g.trades().index[names.raid3])
click("Show players without the addon")
assert(not hasLabel(H.body.scrolls.guild,names.raid3))
assert(a.ThemeManager.theme=="classic" and b.ThemeManager.theme=="hybrid")
assert(g.settings.uiTheme=="classic" and h.settings.uiTheme=="hybrid")
local packetCount=#packets
for _,theme in ipairs({"classic","hybrid","modern"}) do
    a.ThemeManager:ApplyTheme(theme)
    assert(a.ThemeManager.theme==theme and g.settings.uiTheme==theme)
    for i=1,6 do H.go(i) end
    if theme~="modern" then
        local tabs=a.ThemeManager.tabs
        assert(#tabs==6 and tabs[1].relativeTo==H.win and tabs[1].relative=="BOTTOMLEFT")
        assert(tabs[6].relativeTo==tabs[5])
    end
    H.win:ClearAllPoints()
    H.win:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",36,696)
    local anchorX,anchorY=H.win.x*H.win:GetScale(),H.win.y*H.win:GetScale()
    local function scaleButton(scale)
        for _,w in ipairs(H.body.pool.button) do
            if w:visible() and w.label:GetText()==scale.."%" then return w end
        end
    end
    for scale=65,115,5 do
        local button=assert(scaleButton(scale))
        button.scripts.OnClick(button,"LeftButton")
        assert(g.settings.uiScale==scale and H.win:GetScale()<=scale/100)
        assert(scaleButton(scale).skinRole=="btn_primary")
        assert(math.abs(H.win.x*H.win:GetScale()-anchorX)<.001)
        assert(math.abs(H.win.y*H.win:GetScale()-anchorY)<.001)
        for _,frame in ipairs({H.raids,H.shell.frame,H.body.frame,H.dock.frame,H.dialog.frame}) do
            assert(frame:GetScale()==1)
        end
    end
    click("Reset to 85%")
    assert(g.settings.uiScale==85 and scaleButton(85).skinRole=="btn_primary")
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
    assert(list.limit>16000 and #list.pool.label<30 and lookups==900)
    assert(hasLabel(list,"Recipe 10001"))
    list:scrollTo(list.limit)
    assert(not hasLabel(list,"Recipe 10001") and hasLabel(list,"Recipe 10900"))
    H.redraw()
    assert(lookups==900 and #list.pool.label<30)
    click("By profession")
    assert(lookups==900)
    click("Engineering")
    list=H.body.scrolls.crafts
    assert(list.limit>33000 and #list.pool.button<30 and lookups==1700)
    list:scrollTo(list.limit)
    H.redraw()
    assert(lookups==1700 and #list.pool.button<30 and list.offset==list.limit)
    click("By player")
    g.view,C_Spell.GetSpellName=oldView,oldSpell
    g.db.PROFS[a.name],g.db.PROFS[b.name],g.db.PROFS[foreign]=oldMine,oldOther,nil
    H.go(6)
end
testProfessionRendering()
click("Auto Update")
assert(g.settings.autoUpdate==false)
click("Manage permissions")
assert(H.body.scrolls.rights)
H.go(2)
click("Create event")
click("Select a raid")
click("Barrow Deeps")
click("Create event and notify")
assert(#g.view().events==2)
h.delete("EVENTS",e)
tick(2)
assert(g.db.EVENTS[e].deleted)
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
print("Live Hub: two peers, access, queued changes, failover codes, RSVP, loot, partial bank, professions, pull sync, themes and guild isolation OK")
