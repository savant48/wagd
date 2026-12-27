-- Forever Leveling BiS integration. Runs after the smoke.lua stubs with a fake public API.
local level=60
function UnitLevel() return level end
event("PLAYER_LOGIN")
local flb=F.flb
local function reset() F.me.wishlist={} end
local function window() if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end F.hub.go(1) advance(1) end
local function settingsHas(text)
    F.openSettings() advance(1)
    for _,w in ipairs(F.hub.body.scrolls.settings.pool.button) do
        if w:visible() and tostring(w.label.value):find(text,1,true) then return true end
    end
end

-- Without FLB: nothing appears and nothing fails.
assert(not flb.api() and not flb.available() and not flb.supportsSpecLines() and not flb.supportsWishLists())
window()
click("Raid Browser") advance(1)
local win=RaidManagerForeverWindow
assert(not win.import:visible())
click("My Character") advance(1)
assert(not win.import:visible())
assert(not settingsHas("Show FLB upgrade badges"))
flb.open()
assert(not F.hub.overlay.frame:visible())

-- The tier token hints must agree with the tier slot order.
for _,tokens in pairs(F.tierTokens) do
    for i,id in ipairs(tokens) do assert(F.slot(id)==F.tierSlots[i] and F.index[id]) end
end

-- An outdated API shows a disabled button.
ForeverLevelingBiS_API={version=1}
window()
click("Raid Browser") advance(1)
assert(win.import:visible() and not win.import.enabled and not flb.available())
win.import.scripts.OnEnter(win.import)

local scores,offScores,gains,loading,calls,lists,locked={},{},{},{},{},{},{}
local specs={{line=1,spec="Fire",setup="held",label="Fire"},{line=2,spec="Frost",setup="twohand",label="Frost"}}
local changed,listChanged
local api={version=6,UPGRADE_GAIN=.05,
    GetSpec=function() return "Fire","held","MAGE" end,
    GetSpecLines=function() return specs end,
    ScoreItem=function(id,offHand,line)
        calls.score={id,offHand,line}
        if offHand then return offScores[id] or scores[id],loading[id] end
        return scores[id],loading[id]
    end,
    -- As in FLB: a plain call answers for wearable gear only, `later` for the rest.
    GetGain=function(id,line,opts)
        calls.gain={id,line,opts}
        if (locked[id]==true)~=(opts~=nil and opts.later==true) then
            if loading[id] then return nil,true end
            return nil
        end
        return gains[id],loading[id]
    end,
    GetWishLists=function() return lists end,
    OnChanged=function(fn) changed=fn end,
    OnWishListChanged=function(fn) listChanged=fn end,
}
ForeverLevelingBiS_API=api
-- FLB's tooltip block: a star on the spec row of a Best in slot item. Every
-- item is Best in slot here unless a test says otherwise.
local notBis,blockShown={},true
local tipLines=0
-- One-handers with a list per hand: standing lines under the first spec row.
local handLines={}
GameTooltip.SetItemByID=function(_,id)
    local text={"Item"}
    if blockShown then
        text[2]="|TIcon:14:14|t Forever Leveling BiS"
        text[3]=" "
        text[4]="Fire"..(notBis[id] and "" or " |TMedia\\TipStar:0|t")
        text[5]="Frost"..(notBis[id] and "" or " |TMedia\\TipStar:0|t")
    end
    tipLines=#text
    local rights={}
    if blockShown and handLines[id] then
        for k,line in ipairs(handLines[id]) do
            table.insert(text,4+k,line[1])
            rights[4+k]=line[2]
        end
    end
    tipLines=#text
    for i,value in ipairs(text) do
        _G["GameTooltipTextLeft"..i]={GetText=function() return value end}
        _G["GameTooltipTextRight"..i]={GetText=function() return rights[i] end}
    end
end
GameTooltip.NumLines=function() return tipLines end
GameTooltip:Hide()
assert(flb.available() and flb.supportsSpecLines() and flb.supportsWishLists())
api.version=3
assert(flb.available() and not flb.supportsSpecLines() and not flb.supportsWishLists())
assert(flb.specLines()[1].setup=="held" and #flb.specLines()==1)
api.version=6

local function give(id,score,gain) scores[id],gains[id]=score,gain or 1 end
local function wipeItems() for _,t in ipairs({scores,offScores,gains,loading}) do for k in pairs(t) do t[k]=nil end end end
local function options(extra)
    local o={source="score",line=1,setup="held",depth=3,mode="fill",upgrades=true,overrides={}}
    for k,v in pairs(extra or {}) do o[k]=v end
    return o
end
local function plan(extra) return flb.plan(options(extra)) end
local function levels(p,slot)
    local n={0,0,0}
    for _,row in ipairs(p.rows) do
        if row.slot==slot and not row.status then n[row.p]=n[row.p]+1 end
    end
    return table.concat(n,"/")
end
local function find(p,id)
    local found
    for _,row in ipairs(p.rows) do
        if row.id==id then assert(not found,"duplicate "..id) found=row end
    end
    return found
end
-- Every plan must be writable without breaking hand or slot limits.
local function valid(p,base)
    local sim={}
    for id,w in pairs(base or {}) do sim[id]=w end
    for _,row in ipairs(p.rows) do
        if not row.status then
            assert(not sim[row.id] and #F.conflicts(sim,row.id,row.slot,row.p)==0,"conflict "..row.id)
            assert(row.slot==F.slot(row.id,row.slot=="WEAPON_OFF"))
            sim[row.id]={slot=row.slot,p=row.p}
        end
    end
end
local function plain(slot)
    local out={}
    local tier={}
    for _,tokens in pairs(F.tierTokens) do for _,id in ipairs(tokens) do tier[id]=true end end
    for _,id in ipairs(F.hints[slot]) do
        if F.index[id] and not tier[id] then out[#out+1]=id end
    end
    return out
end

-- Capacities: 1/2/3 for single slots, 2/2/2 for rings and trinkets.
local heads,rings,trinkets=plain("HEAD"),plain("FINGER"),plain("TRINKET")
for i,id in ipairs(heads) do give(id,100-i) end
for i,id in ipairs(rings) do give(id,100-i) end
for i,id in ipairs(trinkets) do give(id,100-i) end
reset()
local p=plan()
assert(levels(p,"HEAD")=="1/2/3" and levels(p,"FINGER")=="2/2/2" and levels(p,"TRINKET")=="2/2/2")
assert(p.rows[1].slot=="HEAD" and p.rows[1].id==heads[1] and p.rows[1].source~="")
assert(calls.gain[2]==1 and calls.gain[3]==nil)
valid(p)
assert(not next(F.me.wishlist))
assert(levels(plan({depth=1}),"HEAD")=="1/0/0" and levels(plan({depth=2}),"HEAD")=="1/2/0")
-- Below the cap both wearable items and higher-level ones are planned.
level=55
for id in pairs(gains) do locked[id]=nil end
locked[heads[1]]=true
p=plan({depth=1})
assert(find(p,heads[1]).p==1 and find(p,rings[1]).p==1)
level=60
assert(not find(plan({depth=1}),heads[1]))
locked[heads[1]]=nil

-- Quality cutoff: weak items never fill P2/P3.
wipeItems()
give(heads[1],100) give(heads[2],65) give(heads[3],64)
p=plan()
assert(find(p,heads[2]).p==2 and not find(p,heads[3]) and levels(p,"HEAD")=="1/1/0")

-- Rings and trinkets have no cutoff: a far weaker one still fills P2 and P3.
wipeItems()
for _,group in ipairs({rings,trinkets}) do
    give(group[1],100) give(group[2],90) give(group[3],10) give(group[4],9) give(group[5],8)
end
p=plan()
assert(levels(p,"FINGER")=="2/2/1" and levels(p,"TRINKET")=="2/2/1")
assert(find(p,rings[3]).p==2 and find(p,trinkets[5]).p==3)

-- A loss never takes P2, only P3; rings and trinkets do not care.
wipeItems()
give(heads[1],100,5) give(heads[2],90,-3) give(heads[3],80,4) give(heads[4],70,0)
for _,group in ipairs({rings,trinkets}) do
    give(group[1],100) give(group[2],90) give(group[3],80,-3)
end
for _,id in ipairs({heads[2],heads[3],heads[4],rings[3],trinkets[3]}) do notBis[id]=true end
flb.invalidate()
p=plan({upgrades=false})
assert(find(p,heads[1]).p==1 and find(p,heads[3]).p==2)
assert(find(p,heads[2]).p==3 and find(p,heads[4]).p==3)
assert(find(p,rings[3]).p==2 and find(p,trinkets[3]).p==2)
notBis={} flb.invalidate()

-- Upgrades only uses the API threshold; the full plan still shows usable items.
wipeItems()
give(heads[1],100,0) give(heads[2],80,.05) gains[heads[3]]=nil scores[heads[3]]=90
p=plan()
assert(not find(p,heads[1]) and find(p,heads[2]).p==1 and not find(p,heads[3]))
p=plan({upgrades=false})
assert(find(p,heads[1]).p==1 and find(p,heads[2]).p==2 and not find(p,heads[3]))
-- Cutoff is measured against the best usable item, upgrade or not.
give(heads[2],60,1)
assert(plan().rows[1].top==100)

-- P1 is Best in slot only: a higher score or a bigger gain is not enough.
wipeItems() flb.invalidate()
notBis[heads[1]]=true
give(heads[1],100,12) give(heads[2],90,9) give(heads[3],80,8)
p=plan()
assert(find(p,heads[1]).p==2 and find(p,heads[2]).p==1 and find(p,heads[3]).p==2)
-- Best in slot is not from a raid: nothing from the raid takes P1.
notBis[heads[2]],notBis[heads[3]]=true,true
flb.invalidate()
p=plan()
assert(find(p,heads[1]).p==2 and levels(p,"HEAD")=="0/2/1")
assert(levels(plan({depth=1}),"HEAD")=="0/0/0")
-- A Best in slot piece that is a loss on its own is still P1.
notBis[heads[2]]=nil flb.invalidate()
give(heads[2],60,-5)
p=plan()
assert(find(p,heads[2]).p==1 and find(p,heads[1]).p==2)
-- Without FLB's tooltip block nothing is P1 and the plan says why.
blockShown=false flb.invalidate()
p=plan()
assert(p.noBis and levels(p,"HEAD"):match("^0/"))
blockShown=true notBis={} flb.invalidate()
assert(not plan().noBis)

-- Tier tokens are rated as the class set piece.
wipeItems()
local token,piece=F.tierTokens.Warden[1],F.tierClasses.MAGE[1][1]
give(piece,120,3) give(heads[1],100)
p=plan()
local row=find(p,token)
assert(row and row.slot=="HEAD" and row.p==1 and row.query==piece and row.gain==3)
assert(not find(p,piece) and find(p,heads[1]).p==2)
assert(not find(p,F.tierTokens.Harbinger[1]))
valid(p)
-- A hybrid class takes its best variant that it can wear.
local unitClass=UnitClass
UnitClass=function() return "Druid","DRUID",11 end
wipeItems()
local d=F.tierClasses.DRUID
give(d[1][1],10) give(d[2][1],50) scores[d[3][1]]=90
assert(find(plan(),token).query==d[2][1])
UnitClass=unitClass

-- The set pieces below are not Best in slot.
for _,id in ipairs(F.tierClasses.MAGE[1]) do notBis[id]=true end
flb.invalidate()
-- A set token left out of a Score plan is still shown, with the reason.
reset() wipeItems()
local heads3=plain("HEAD")
give(piece,120,-8) give(heads3[1],100)
p=plan({depth=2})
row=find(p,token)
assert(row and row.status=="noupgrade" and not row.p and row.slot=="HEAD" and row.gain==-8)
assert(flb.apply(p.rows,"fill",{})==1 and not F.me.wishlist[token])
-- Below the chosen levels: two better items take P1 and both P2 places.
reset() wipeItems()
give(piece,70,1) for i=1,3 do give(heads3[i],100-i) end
p=plan({depth=2})
assert(find(p,token).status=="below" and not find(p,token).p)
assert(find(plan({depth=3}),token).p==3)
-- A manual wish for a token that is no upgrade reads as Exists.
reset() wipeItems() give(piece,70,0)
F.me.wishlist[token]={slot="HEAD",p=2}
row=find(plan({depth=2}),token)
assert(row.status=="exists" and row.p==2)
reset()
assert(find(plan({mode="replace"}),token).status=="noupgrade")
-- Only the chosen raid, and only the player's own tokens.
for _,raid in ipairs(F.raids) do
    local drops=false
    for _,boss in ipairs(raid.bosses) do
        for _,id in ipairs(boss.items) do drops=drops or id==token end
    end
    assert((find(plan({raid=raid}),token)~=nil)==drops)
end
assert(not find(plan(),F.tierTokens.Harbinger[1]))

-- Chosen set pieces take P1: the ones that give up the least in their slot.
reset() wipeItems()
local mage=F.tierClasses.MAGE[1]
local tokens,chests,feet=F.tierTokens.Warden,plain("CHEST"),plain("FEET")
give(heads3[1],100) give(mage[1],80,-8)
give(chests[1],67) give(mage[3],61,4)
give(feet[1],30) give(mage[6],34,4)
p=plan({depth=2,set=2})
assert(find(p,tokens[3]).p==1 and find(p,tokens[6]).p==1)
assert(find(p,chests[1]).p==2 and find(p,feet[1]).p==2)
assert(find(p,heads3[1]).p==1 and find(p,tokens[1]).status=="noupgrade")
valid(p)
-- Without the choice the better item keeps P1.
p=plan({depth=2})
assert(find(p,chests[1]).p==1 and find(p,tokens[3]).p==2)
-- Four pieces reach the head too, although it is no upgrade on its own.
p=plan({depth=2,set=4})
assert(find(p,tokens[1]).p==1 and find(p,heads3[1]).p==2)
valid(p)
-- A manual priority is moved only on request.
p=plan({depth=2,set=2,overrides={[tokens[3]]={slot="CHEST",group="CHEST",p=2}}})
assert(find(p,tokens[3]).p==2 and find(p,chests[1]).p==1) valid(p)
F.me.wishlist[chests[1]]={slot="CHEST",p=1}
F.me.wishlist[tokens[3]]={slot="CHEST",p=2}
row=find(plan({depth=2,set=2}),tokens[3])
assert(row.status=="exists" and row.p==2)
reset()
assert(find(plan({depth=2,set=2,mode="replace"}),tokens[3]).p==1)

notBis={} flb.invalidate()

-- Weapons by setup.
wipeItems()
local one,two,off=plain("ONE"),plain("TWO"),plain("WEAPON_OFF")
for i=1,5 do give(one[i],60-i) end
for i=1,4 do give(two[i],100-i) end
for i=1,4 do give(off[i],30-i) end
p=plan({setup="twohand"})
assert(find(p,two[1]).p==1 and not find(p,one[1]) and not find(p,off[1]))
assert(levels(p,"WEAPON_MAIN")=="1/2/1") valid(p)
p=plan({setup="shield"})
assert(not find(p,two[1]) and find(p,one[1]).slot=="WEAPON_MAIN" and find(p,off[1]).slot=="WEAPON_OFF") valid(p)
p=plan({setup="dualwield"})
assert(not find(p,two[1]) and find(p,one[1]).slot=="WEAPON_MAIN" and find(p,one[2]).slot=="WEAPON_OFF")
assert(find(p,one[2]).p==1) valid(p)
local seen={}
for _,r in ipairs(p.rows) do assert(not seen[r.id]) seen[r.id]=true end
-- Staff 99 beats 59+29: it takes P1 and the pair moves to P2.
p=plan({setup="held"})
assert(find(p,two[1]).p==1 and find(p,one[1]).p==2 and find(p,off[1]).p==2) valid(p)
assert(levels(plan({setup="held",depth=1}),"WEAPON_OFF")=="0/0/0")
-- A better pair takes P1 and the staff is offered at P2.
give(one[1],90) give(off[1],40)
p=plan({setup="held"})
assert(find(p,one[1]).p==1 and find(p,off[1]).p==1 and find(p,two[1]).p==2) valid(p)

-- A one-hander FLB ranks per hand: no star on the spec row (#17 in the main
-- hand), yet Best in slot in the off hand, so it is P1 there.
wipeItems() flb.invalidate()
give(one[1],90) give(one[2],80)
notBis[one[2]]=true
handLines[one[2]]={{"+156.7 (+48%)","Main Hand vs Shadowblade"},{"+11.5 (+3%)","Off Hand"},
    {"80% of best","#17 Main Hand"},{"Best in slot","Off Hand"}}
p=plan({setup="dualwield"})
assert(find(p,one[2]).slot=="WEAPON_OFF" and find(p,one[2]).p==1) valid(p)
-- Best in slot in the main hand only: never P1 in the off hand.
handLines[one[2]]={{"Best in slot","Main Hand"},{"60% of best","#9 Off Hand"}}
notBis[one[2]]=nil notBis[one[1]]=true flb.invalidate()
p=plan({setup="dualwield"})
assert(find(p,one[2]).slot=="WEAPON_MAIN" and find(p,one[2]).p==1) valid(p)
handLines,notBis={},{} flb.invalidate()

-- Fill empty keeps manual priorities.
wipeItems() reset()
for i=1,4 do give(heads[i],100-i) end
F.me.wishlist[heads[2]]={slot="HEAD",p=1}
F.me.wishlist[heads[1]]={slot="HEAD",p=3}
p=plan({depth=2})
assert(find(p,heads[1]).status=="exists" and find(p,heads[1]).p==3)
assert(find(p,heads[2]).status=="exists" and find(p,heads[3]).p==2 and find(p,heads[4]).p==2)
valid(p,F.me.wishlist)
p=plan({depth=1})
assert(find(p,heads[1]).status=="exists" and not find(p,heads[3]))
F.me.wishlist[heads[1]]=nil
p=plan({depth=1})
assert(find(p,heads[1]).status=="full" and not find(p,heads[1]).p)
-- Replace all starts empty.
p=plan({depth=2,mode="replace"})
assert(find(p,heads[1]).p==1 and find(p,heads[2]).p==2 and not find(p,heads[1]).status)

-- One transaction, one F.changed.
local commits,original=0,F.changed
F.changed=function() commits=commits+1 original() end
local keep=F.me.wishlist
reset() F.me.wishlist[heads[2]]={slot="HEAD",p=1}
keep=F.me.wishlist
p=plan({depth=3})
assert(flb.apply(p.rows,"fill",{[heads[4]]=true})==2 and commits==1)
assert(F.me.wishlist==keep and F.me.wishlist[heads[2]].p==1 and F.me.wishlist[heads[1]].p==2 and not F.me.wishlist[heads[4]])
assert(flb.apply(plan({depth=3}).rows,"fill",{[heads[4]]=true})==0 and commits==1)
p=plan({mode="replace",depth=1})
assert(flb.apply(p.rows,"replace")==1 and commits==2 and F.me.wishlist==keep)
assert(F.me.wishlist[heads[1]].p==1 and not F.me.wishlist[heads[2]])
F.changed=original

-- Clicking a priority moves the item, swapping inside a full level.
reset()
for i=1,4 do give(rings[i],100-i) end
p=plan({depth=2})
local overrides={}
assert(levels(p,"FINGER")=="2/2/0")
assert(flb.cycle(p.rows,find(p,rings[1]),"fill",overrides))
assert(find(p,rings[1]).p==2 and levels(p,"FINGER")=="2/2/0") valid(p)
assert(overrides[rings[1]].p==2 and overrides[rings[4]].p==1)
-- Manual choices survive a recalculation.
p=plan({depth=2,overrides=overrides})
assert(find(p,rings[1]).p==2 and find(p,rings[4]).p==1) valid(p)
assert(flb.cycle(p.rows,find(p,rings[1]),"fill",overrides) and find(p,rings[1]).p==3)
-- An existing wish is never moved by a swap.
reset() wipeItems()
give(heads[1],100) give(heads[2],90)
F.me.wishlist[heads[3]]={slot="HEAD",p=1}
p=plan({depth=2})
assert(find(p,heads[1]).p==2)
assert(flb.cycle(p.rows,find(p,heads[1]),"fill",{}) and find(p,heads[1]).p==3)
valid(p,F.me.wishlist)

-- FLB wish list: player order, no cutoff, non-raid items counted.
reset() wipeItems()
give(heads[1],100) give(heads[2],10)
lists={{name="Empty",items={}},{name="Farm",items={{id=heads[2]},{id=999999},{id=heads[1]},{id=piece},{id=heads[3]}}}}
local found=flb.wishLists()
assert(#found==1 and found[1].index==2 and #found[1].ids==4 and found[1].ignored==1)
p=plan({source=2,depth=3})
assert(p.ignored==1 and find(p,heads[2]).p==1 and find(p,heads[1]).p==2 and find(p,token).p==2 and find(p,heads[3]).p==3)
valid(p)
p=plan({source=2,depth=1})
assert(find(p,heads[2]).p==1 and find(p,heads[1]).status=="full" and find(p,heads[3]).status=="full")

-- A broken API never raises and is logged once.
local score=api.ScoreItem
api.ScoreItem=function() error("boom") end
F.ErrorLog.clear()
p=plan({source="score"})
assert(#p.rows==0)
advance(2) plan()
local records=F.ErrorLog.entries()
assert(#records==1 and records[1].count==1 and records[1].message:find("FLB ScoreItem",1,true))
api.ScoreItem=score
F.ErrorLog.clear()

-- Preview window: loading, timeout, manual edits and Apply Import.
reset() wipeItems() lists={}
for i=1,3 do give(heads[i],100-i) end
scores[heads[2]],gains[heads[2]]=nil,nil
loading[heads[2]]=true
local requested={}
C_Item.RequestLoadItemDataByID=function(id) requested[id]=(requested[id] or 0)+1 end
window()
click("Raid Browser") advance(1)
assert(win.import:visible() and win.import.enabled and win.import.height==24 and changed and listChanged)
do
    local grouped,instance=IsInGroup,F.instanceGroup
    local function regroup(on)
        IsInGroup=function() return on end
        F.instanceGroup=function() return false end
        F.refresh() advance(1)
    end
    -- The info button holds the corner, Import FLB stands 6 to its left.
    local function onEdge(w)
        w=w or F.hub.body.w
        return win.info:visible() and math.abs(win.info.relativeTo+win.info.width-w)<=1
            and math.abs(win.import.relativeTo+win.import.width+6-win.info.relativeTo)<=1
    end
    regroup(false)
    assert(not win.share:visible() and onEdge())
    assert(win.import.width==math.ceil(win.import.label:GetStringWidth())+24)
    F.resizeRaids(1100,600)
    assert(onEdge(1100))
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
    regroup(true)
    assert(win.share:visible() and win.import.relativeTo+win.import.width<=win.share.relativeTo)
    assert(win.share.relativeTo+win.share.width<=win.info.relativeTo)
    -- The button explains the three priorities on hover.
    local said,add={},GameTooltip.AddLine
    GameTooltip.AddLine=function(_,line) said[#said+1]=line end
    win.info.scripts.OnEnter(win.info)
    GameTooltip.AddLine=add
    assert(not win.info.scripts.OnClick and not win.info.scripts.OnMouseDown)
    assert(#said==3 and said[1]:find("P1",1,true) and said[1]:find("best in slot",1,true))
    assert(said[2]:find("upgrade",1,true) and said[3]:find("off-spec",1,true))
    IsInGroup,F.instanceGroup=grouped,instance
    F.refresh() advance(1)
end
local function modalHas(text)
    local surfaces={F.hub.dialog,F.hub.dialog.scrolls and F.hub.dialog.scrolls.flbPreview}
    for _,s in pairs(surfaces) do
        for _,kind in ipairs({"label","button"}) do
            for _,w in ipairs(s.pool[kind] or {}) do
                local value=w.label and w.label.value or w.value
                if w:visible() and tostring(value):find(text,1,true) then return w end
            end
        end
    end
end
-- A new preview offers all three levels, every usable item and no auto-sync.
assert(flb.defaults.depth==3 and flb.defaults.upgrades==false and not F.flbsync.enabled())
win.import.scripts.OnClick(win.import,"LeftButton")
assert(F.hub.dialog and modalHas("P1–P2–P3").variant=="on")
click("Cancel")
requested[heads[2]]=nil
-- The scenarios below plan two levels of upgrades.
flb.defaults={depth=2,upgrades=true}
win.import.scripts.OnClick(win.import,"LeftButton")
assert(F.hub.overlay.frame:visible() and modalHas("Loading items: 0/1") and requested[heads[2]]==1)
assert(modalHas("Fire") and modalHas("FLB Score (Raids)") and modalHas("P1: 1   P2: 1"))
advance(3)
assert(not modalHas("Loading items") and modalHas("P1: 1   P2: 1") and requested[heads[2]]==1)
assert(not next(F.me.wishlist))
-- The late item arrives and the plan recalculates.
loading[heads[2]]=nil give(heads[2],99)
event("GET_ITEM_INFO_RECEIVED",heads[2],true)
advance(1)
assert(modalHas("P1: 1   P2: 2"))
-- Untick the first row, then change its priority.
local preview=F.hub.dialog.scrolls.flbPreview
local boxes,pills={},{}
for _,w in ipairs(preview.pool.button) do
    if w:visible() and w.width==18 then boxes[#boxes+1]=w end
    if w:visible() and w.width==32 then pills[#pills+1]=w end
end
assert(#boxes==3 and #pills==3)
boxes[3].scripts.OnClick(boxes[3],"LeftButton")
assert(modalHas("P1: 1   P2: 1"))
pills[1].scripts.OnClick(pills[1],"LeftButton")
assert(pills[1].label.value=="P2" and modalHas("P1: 0   P2: 2"))
assert(not next(F.me.wishlist))
click("Cancel")
assert(not F.hub.overlay.frame:visible() and not next(F.me.wishlist))
-- Reopen, pick the off-spec and depth, then import.
click("Import FLB")
click("Fire")
click("Frost")
assert(modalHas("Two-Hand") and calls.gain[2]==2)
click("P1–P2–P3")
click("FLB Score (Raids)")
assert(F.hub.dialog.scrolls.flbMenu.viewport:visible())
click("FLB Score (Raids)")
assert(not F.hub.dialog.scrolls.flbMenu.viewport:visible())
click("All Raids")
click("Onyxia's Lair")
assert(modalHas("Onyxia's Lair"))
click("Onyxia's Lair")
click("All Raids")
commits=0
F.changed=function() commits=commits+1 original() end
click("Apply Import")
F.changed=original
assert(commits==1 and F.me.wishlist[heads[1]].p==1 and F.me.wishlist[heads[3]].p==2)
assert(not F.hub.overlay.frame:visible())
-- Everything exists now, so there is nothing to apply.
click("Import FLB")
assert(modalHas("Exists") and not modalHas("Apply Import").enabled)
click("Upgrades only")
click("Cancel")
-- A passed-over set token is listed in the preview with its reason.
give(piece,1,0)
click("Import FLB")
-- Set pieces take P1 only when the player asks: the button starts off.
assert(modalHas("Set P1: —") and modalHas("Not an upgrade"))
click("Set P1: —")
assert(modalHas("Set P1: 2") and not modalHas("Not an upgrade"))
click("Set P1: 2")
assert(modalHas("Set P1: 4"))
click("Set P1: 4")
assert(modalHas("Set P1: —") and modalHas("Not an upgrade"))
click("Upgrades only")
assert(modalHas("Outside P1–P2–P3") or modalHas("Outside P1–P2"))
F.language="uk" F.relabel() F.hub.close() flb.open()
assert(modalHas("Сет P1: —"))
F.language="en" F.relabel() F.hub.close()
scores[piece],gains[piece]=nil,nil
click("Import FLB")
-- A list is offered once the API has one.
lists={{name="Farm",items={{id=heads[1]},{id=999999}}}}
click("Import FLB")
click("FLB Score (Raids)")
click("FLB List: Farm (1)")
assert(modalHas("Non-raid: 1") and not modalHas("Upgrades only"))
listChanged() advance(1)
assert(F.hub.overlay.frame:visible())
click("Cancel")
-- Replace all asks twice when it would drop wishes.
F.me.wishlist={[279493]={slot="HANDS",p=1}}
click("Import FLB")
click("Replace all")
assert(modalHas("Will be removed from wishlist: 1"))
click("Apply Import")
assert(F.me.wishlist[279493] and F.hub.overlay.frame:visible() and modalHas("Remove 1?"))
click("Remove 1?")
assert(not F.me.wishlist[279493] and next(F.me.wishlist) and not F.hub.overlay.frame:visible())
-- An empty result has a short state.
wipeItems()
click("Import FLB")
assert(modalHas("No matching raid items found"))
click("Cancel")

-- The button is for the player's own character only.
F.db["Summer Rain"]={class="MAGE",updatedAt=1,equip={},wishlist={}}
F.showCharacter("Summer Rain") advance(1)
assert(not win.import:visible())
F.showCharacter(F.name) advance(1)
assert(win.import:visible())

-- Raid Browser badges and their setting.
local function badge(value)
    for _,w in ipairs(frames) do
        if w.gain and w:visible() and tostring(w.gain.value):find(value,1,true) then return true end
    end
end
local first=F.raids[1].bosses[1].items[1]
give(first,50,14.2)
click("Raid Browser") changed() advance(1)
assert(badge("+14.2"))
gains[first]=14.3 F.refresh() advance(1)
assert(badge("+14.2"))
changed() advance(1)
assert(badge("+14.3"))
assert(settingsHas("Show FLB upgrade badges"))
click("Show FLB upgrade badges") advance(1)
assert(RaidManagerForeverDB.flbBadges==false)
window() click("Raids & Wishlist") click("Raid Browser") advance(1)
assert(not badge("+14.3"))
RaidManagerForeverDB.flbBadges=true

-- Ukrainian labels and both skins.
F.language="uk" F.relabel()
assert(win.import.label.value=="Імпорт FLB")
for _,theme in ipairs({"modern","hybrid"}) do
    F.ThemeManager.apply(theme)
    window() click(F.T("Raid Browser")) advance(1)
    flb.open()
    assert(modalHas("Імпортувати"))
    F.hub.close()
end
print("FLB import: adapter, plan limits, tier tokens, weapons, merge, batch apply, preview and badges OK")

-- Quest rewards of the Head of Onyxia ----------------------------------------
do
    local head,otherHead,pendant,signet,talisman=18422,18423,18404,18403,18406
    local faction,realFaction="Horde",UnitFactionGroup
    UnitFactionGroup=function() return faction end
    local oldLists=lists
    local onyxia,barrow
    for _,raid in ipairs(F.raids) do
        if raid.name=="Onyxia's Lair" then onyxia=raid elseif raid.name=="Barrow Deeps" then barrow=raid end
    end
    local function rewards() give(pendant,50,1) give(signet,60,2) give(talisman,40,.5) end
    local function pair(list,reward,p)
        assert(list[reward] and list[head] and list[reward].p==p and list[head].p==p
            and list[reward].link==head and list[head].link==reward and list[head].slot=="OTHER")
    end
    F.hub.close() reset() wipeItems() rewards()

    -- One reward per character: the best one, and it brings the head.
    local p=plan()
    assert(find(p,signet).head==head and not find(p,pendant) and not find(p,talisman))
    assert(not find(plan({raid=barrow}),signet) and find(plan({raid=onyxia}),signet))
    local count,written=flb.apply(p.rows,"fill",{})
    assert(count==1 and written[signet].link==head and written[head].link==signet)
    pair(F.me.wishlist,signet,1)
    -- The pair stays; another reward is not added beside it.
    p=plan()
    assert(find(p,signet).status=="exists" and not find(p,pendant))
    give(pendant,90,9)
    p=plan()
    assert(flb.apply(p.rows,"fill",{})==0)
    pair(F.me.wishlist,signet,1)
    -- Replace all swaps the whole pair.
    p=plan({mode="replace"})
    assert(find(p,pendant).p==1 and flb.removed(p.rows,{})==1)
    flb.apply(p.rows,"replace",{})
    pair(F.me.wishlist,pendant,1)
    assert(not F.me.wishlist[signet])

    -- A head wished by hand keeps its level and stays the player's own.
    reset() wipeItems() rewards()
    F.me.wishlist[head]={slot="OTHER",p=3}
    p=plan()
    assert(find(p,signet).p==3)
    count,written=flb.apply(p.rows,"fill",{})
    assert(count==1 and not written[head])
    pair(F.me.wishlist,signet,3)

    -- No room for the head: neither half is written.
    reset()
    F.me.wishlist[21108]={slot="OTHER",p=1}
    F.me.wishlist[17966]={slot="OTHER",p=2}
    F.me.wishlist[18705]={slot="OTHER",p=2}
    for _,id in ipairs({18291,279519,16665}) do F.me.wishlist[id]={slot="OTHER",p=3} end
    p=plan()
    assert(find(p,signet).status=="full" and flb.apply(p.rows,"fill",{})==0 and not F.me.wishlist[head])

    -- Changing a preview level moves the head too.
    reset() p=plan()
    local row=find(p,signet)
    local overrides={}
    assert(flb.cycle(p.rows,row,"fill",overrides) and row.p==2)
    flb.apply(plan({overrides=overrides}).rows,"fill",{})
    pair(F.me.wishlist,signet,2)

    -- A wish list names the reward; the other faction's head is not raid loot here.
    reset()
    lists={{name="Onyxia",items={{id=otherHead},{id=head},{id=pendant},{id=signet}}}}
    p=plan({source=1})
    assert(find(p,pendant).head==head and not find(p,head) and not find(p,otherHead))
    flb.apply(p.rows,"fill",{})
    pair(F.me.wishlist,pendant,1)
    assert(not F.me.wishlist[signet])
    lists=oldLists

    -- Unknown faction: no head, so no rewards either.
    faction=nil
    reset()
    assert(not find(plan(),signet) and not find(plan(),pendant))
    faction="Horde"

    -- Auto-sync moves the pair as one.
    local sync=F.flbsync
    local worn,realItem=0,GetInventoryItemID
    GetInventoryItemID=function(unit,slot) return 100+slot+(slot==1 and worn or 0) end
    local function popup() return RaidManagerForeverSyncPopup end
    local function icon() return RaidManagerForeverSyncAlert end
    local function reveal()
        -- The question waits behind its icon until the player opens it.
        if icon() and icon():IsShown() and not (popup() and popup():visible()) then icon().scripts.OnClick(icon(),"LeftButton") end
    end
    local function open() reveal() return popup()~=nil and popup():visible() end
    local function swap() worn=worn+1 event("PLAYER_EQUIPMENT_CHANGED",1,true) advance(10) end
    local function press(text)
        reveal()
        for _,w in ipairs(frames) do
            local at,inside=w,false
            while at do inside=inside or at==popup() at=at.parent end
            if inside and w:visible() and w.scripts.OnClick and w.label and w.label.value==text then
                return w.scripts.OnClick(w,"LeftButton")
            end
        end
        error("no button "..text)
    end
    F.language="en" F.relabel()
    window() F.hub.close() sync.hide() RaidManagerForeverDB.flbSync=nil
    reset() wipeItems() give(signet,60,2)
    flb.open() advance(1)
    click("Apply Import")
    pair(F.me.wishlist,signet,1)
    sync.setEnabled(true)
    assert(sync.state().imported[signet].link==head and sync.state().imported[head].link==signet)
    swap()
    assert(not open())
    give(pendant,90,9)
    swap()
    assert(open())
    press("Sync")
    pair(F.me.wishlist,pendant,1)
    assert(not F.me.wishlist[signet])
    -- The reward is worn now: the pair leaves together.
    give(pendant,90,0) give(signet,60,0)
    swap()
    assert(open())
    press("Sync")
    assert(not next(F.me.wishlist))
    -- Taken off by hand: neither half comes back.
    give(pendant,90,9) swap()
    press("Sync")
    pair(F.me.wishlist,pendant,1)
    F.assign(head,"OTHER",nil)
    give(signet,60,2)
    swap()
    assert(not open() and not next(F.me.wishlist))
    -- A reward changed by hand is the player's: sync leaves both halves.
    window() F.hub.close() reset() wipeItems() give(signet,60,2)
    flb.open() advance(1)
    click("Apply Import")
    assert(F.assignPair(head,talisman,1))
    give(pendant,90,9)
    swap()
    assert(not open())
    pair(F.me.wishlist,talisman,1)

    sync.setEnabled(false)
    GetInventoryItemID,UnitFactionGroup=realItem,realFaction
    reset() wipeItems() RaidManagerForeverDB.flbSync=nil F.hub.close()
    print("FLB quest head: score and list import, pair limits, levels, faction and auto-sync OK")
end

-- Auto-sync after gear changes ----------------------------------------------
do
local sync=F.flbsync
F.language="en" F.relabel()
F.ThemeManager.apply("hybrid")
local worn,combat,said=0,false,nil
local realItem,realCombat,realSay=GetInventoryItemID,InCombatLockdown,F.say
GetInventoryItemID=function(unit,slot)
    if unit=="player" then return 100+slot+(slot==1 and worn or 0) end
    return 200+slot
end
InCombatLockdown=function() return combat end
F.say=function(msg) said=msg end
local function popup() return RaidManagerForeverSyncPopup end
local function icon() return RaidManagerForeverSyncAlert end
local function reveal()
    -- The question waits behind its icon until the player opens it.
    if icon() and icon():IsShown() and not (popup() and popup():visible()) then icon().scripts.OnClick(icon(),"LeftButton") end
end
local function open() reveal() return popup()~=nil and popup():visible() end
local function inPopup(w)
    while w do
        if w==popup() then return true end
        w=w.parent
    end
end
local function popupWidget(text,clickable)
    for _,w in ipairs(frames) do
        local value=w.label and w.label.value or w.value
        if inPopup(w) and w:visible() and tostring(value):find(text,1,true)
            and (not clickable or w.scripts.OnClick) then return w end
    end
end
local function press(text)
    reveal()
    local w=assert(popupWidget(text,true),text)
    w.scripts.OnClick(w,"LeftButton")
end
local function change()
    worn=worn+1
    event("PLAYER_EQUIPMENT_CHANGED",1,true)
end
local function swap() change() advance(10) end
local function count(fn)
    local n,original=0,F.changed
    F.changed=function() n=n+1 original() end
    fn()
    F.changed=original
    return n
end
local function wish(id) local w=F.me.wishlist[id] return w and w.p end
local heads,rings=plain("HEAD"),plain("FINGER")
local function fresh(hand)
    window() F.hub.close() sync.hide()
    reset() wipeItems()
    if hand then F.me.wishlist[hand]={slot="FINGER",p=1} end lists={} for k in pairs(locked) do locked[k]=nil end
    give(heads[1],100) give(heads[2],90) give(heads[3],80) give(heads[4],70)
    flb.open() advance(1)
    click("Apply Import")
end
specs={{spec="Fire",setup="held",weights="model",label="|TInterface\\Icons\\x:14|t Fire"},
    {spec="Frost",setup="twohand",weights="model",label="Frost"}}

-- Nothing is offered before a first manual import.
RaidManagerForeverDB.flbSync=nil
reset() wipeItems() give(heads[1],100)
sync.setEnabled(true)
assert(sync.enabled() and said=="flb_auto_first")
swap()
assert(not open() and not next(F.me.wishlist))

-- The import stores its settings; the same answer asks nothing.
fresh(rings[3])
assert(F.me.wishlist[rings[3]].p==1)
local saved=sync.state()
assert(saved.options.spec=="Fire" and saved.options.mode=="fill" and saved.options.depth==2
    and saved.options.upgrades and saved.options.set==0 and saved.options.source=="score")
assert(saved.imported[heads[1]].p==1 and saved.imported[heads[2]].p==2 and saved.imported[heads[3]].p==2)
assert(not saved.imported[rings[3]] and sync.enabled())
swap()
assert(not open())

-- A changed item: the diff is shown and nothing moves until confirmed.
give(heads[1],100,0)
change() advance(2)
assert(not open())
event("PLAYER_EQUIPMENT_CHANGED",1,true) advance(2)
assert(not open(),"the settle delay restarts")
advance(2)
assert(icon():IsShown() and icon().pulse:IsPlaying() and not (popup() and popup():visible()),"nothing opens on its own")
assert(open() and popupWidget("Add: 1   Change: 1   Remove: 1") and popupWidget("- "..flb.name(heads[1])))
assert(popupWidget("+ "..flb.name(heads[4])) and popupWidget("P2 > P1") and popupWidget("Fire · All Raids · P1–P2 · Fill empty"))
assert(wish(heads[1])==1 and wish(heads[2])==2 and not wish(heads[4]))
local first=popup()
-- Another swap updates the one popup.
swap()
assert(open() and popup()==first)
press("Not now")
assert(not open() and wish(heads[1])==1)
swap()
assert(not open(),"a declined change is not offered again")
give(heads[2],90,0)
swap()
assert(open())
assert(count(function() press("Sync") end)==1)
assert(not open() and not wish(heads[1]) and not wish(heads[2]) and wish(heads[3])==1 and wish(heads[4])==2)
assert(F.me.wishlist[rings[3]].p==1)
swap()
assert(not open())

-- Combat postpones the question, and hides an open one.
give(heads[2],90,1)
combat=true
swap()
assert(not open())
combat=false
event("PLAYER_REGEN_ENABLED") advance(4)
assert(open())
event("PLAYER_REGEN_DISABLED")
assert(not popup():visible() and icon():IsShown(),"the window hides in combat, the icon waits")
event("PLAYER_REGEN_ENABLED") advance(4)
assert(open())
-- A right click takes the icon away without answering.
popup():Hide()
icon().scripts.OnClick(icon(),"RightButton")
assert(not icon():IsShown())
swap()
assert(not icon():IsShown(),"the same change list stays dismissed")
-- Swapping back removes the question.
worn=tonumber(saved.gear:match("^(%d+)"))-101
event("PLAYER_EQUIPMENT_CHANGED",1,true) advance(4)
assert(not open())

-- A wishlist edited while the popup is open is worked out again, not overwritten.
fresh()
give(heads[1],100,0)
swap()
assert(open())
F.me.wishlist[rings[4]]={slot="FINGER",p=1}
assert(count(function() press("Sync") end)==0)
advance(1)
assert(open() and wish(heads[1])==1)
press("Sync")
assert(not wish(heads[1]) and wish(rings[4])==1)

-- Unticked rows stay out; wishes moved or removed by hand stay as the player left them.
F.hub.close() reset() wipeItems()
give(heads[1],100) give(rings[1],50) give(rings[2],40)
flb.open() advance(1)
do
    local boxes={}
    for _,w in ipairs(F.hub.dialog.scrolls.flbPreview.pool.button) do
        if w:visible() and w.width==18 then boxes[#boxes+1]=w end
    end
    assert(#boxes==3)
    boxes[1].scripts.OnClick(boxes[1],"LeftButton")
end
click("Apply Import")
assert(not wish(heads[1]) and wish(rings[1])==1 and wish(rings[2])==1)
swap()
assert(not open(),"an unticked row is no reason to ask")
F.me.wishlist[rings[1]].p=3
F.me.wishlist[rings[2]]=nil
give(rings[1],50,0)
swap()
assert(not open() and wish(rings[1])==3 and not wish(rings[2]) and not wish(heads[1]))

-- Replace all: the removed wishes are listed; hand-made ones added later survive.
F.me.wishlist={[rings[3]]={slot="FINGER",p=1}}
reset() F.hub.close() wipeItems()
give(heads[1],100) give(heads[2],90)
F.me.wishlist[rings[3]]={slot="FINGER",p=1}
flb.open() advance(1)
click("Replace all") click("Apply Import") click("Remove 1?")
assert(not wish(rings[3]) and wish(heads[1])==1 and sync.state().options.mode=="replace")
F.me.wishlist[rings[4]]={slot="FINGER",p=2}
give(heads[1],100,0)
swap()
assert(open() and popupWidget("Remove: 1") and popupWidget("- "..flb.name(heads[1])))
press("Sync")
assert(not wish(heads[1]) and wish(heads[2])==1 and wish(rings[4])==2)

-- Items still loading are never treated as gone.
fresh()
loading[heads[1]]=true gains[heads[1]],scores[heads[1]]=nil,nil
change() advance(20)
assert(not open() and wish(heads[1])==1)
loading[heads[1]]=nil give(heads[1],100,0)
swap()
assert(open())
press("Not now")

-- A broken API never proposes removing everything.
fresh()
local working=api.GetGain
api.GetGain=function() error("boom") end
swap()
assert(not open())
api.GetGain=working
F.ErrorLog.clear()

-- The saved spec line is found again after FLB renumbers its lines.
fresh()
specs={specs[2],specs[1]}
give(heads[1],100,0)
swap()
assert(open() and calls.gain[2]==2)
press("Not now")
specs={specs[2],specs[1]}

-- Turned off, or without FLB, nothing happens.
fresh()
sync.setEnabled(false)
give(heads[1],100,0)
swap()
assert(not open())
sync.setEnabled(true)
advance(4)
assert(open())
sync.setEnabled(false)
assert(not open())
sync.setEnabled(true)
ForeverLevelingBiS_API=nil
swap()
assert(not open())
ForeverLevelingBiS_API=api

-- An import that adds nothing still records the settings once auto-sync is on.
fresh()
RaidManagerForeverDB.flbSync[F.name].options=nil
flb.open() advance(1)
assert(modalHas("Exists") and modalHas("Apply Import").enabled)
assert(count(function() click("Apply Import") end)==0)
assert(sync.state().options and wish(heads[1])==1)

-- Both checkboxes, and Settings at the minimum window with Response buttons.
fresh()
flb.open() advance(1)
click("Offer to sync after my gear changes")
assert(not sync.enabled())
click("Offer to sync after my gear changes")
assert(sync.enabled())
F.hub.close()
local H,L=F.hub,F.Loot
local size,can={H.w,H.h,H.chat},L.canConfigure
L.canConfigure=function() return true end
for _,language in ipairs({"en","uk"}) do
    F.language=language
    F.openSettings()
    H.w,H.h,H.chat=980,500,true
    H.draw()
    local bottom=0
    local page=H.body.scrolls.settings
    for _,l in ipairs(page.pool.label) do
        if l:visible() then bottom=math.max(bottom,-l.relative+l.height) end
    end
    assert(bottom<=page.h+page.limit,"settings page overflows: "..bottom)
    click(F.T("flb_auto"))
    assert(not sync.enabled())
    click(F.T("flb_auto"))
    assert(sync.enabled())
end
L.canConfigure=can
H.w,H.h,H.chat=size[1],size[2],size[3]
H.draw() H.win:Hide()

-- Ukrainian popup.
F.language="en" F.relabel()
fresh()
F.language="uk" F.relabel()
give(heads[1],100,0)
swap()
assert(open() and popupWidget("Спорядження змінилося") and popupWidget("Видалити: 1"))
press("Синхронізувати")
assert(not wish(heads[1]))

GetInventoryItemID,InCombatLockdown,F.say=realItem,realCombat,realSay
print("FLB auto-sync: first import, diff, confirm, decline, combat, hand-made wishes, loading and errors OK")
end
