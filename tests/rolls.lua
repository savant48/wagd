-- My P1-P3 on the game's roll window. Runs after the smoke.lua stubs.
local links={}
function GetLootRollItemLink(id) return links[id] end
local function hook(self,k,fn)
    local old=self.scripts[k]
    self.scripts[k]=old and function(...) old(...) fn(...) end or fn
end
local rolls={}
for i=1,4 do
    local f=CreateFrame("Frame","GroupLootFrame"..i,UIParent)
    f.HookScript=hook
    f.IconFrame=CreateFrame("Button",nil,f)
    f:Hide()
    rolls[i]=f
end
event("PLAYER_LOGIN")
advance(2)
local made={}
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    for i,r in ipairs(rolls) do if parent==r then made[i]=f end end
    return f
end
local ids={}
for id in pairs(F.index) do
    if not F.hiddenItem(id) and not F.questHead[id] and not F.Loot.free(id) and F.owned.track(id) then ids[#ids+1]=id end
end
table.sort(ids)
local function open(i,roll,id)
    rolls[i]:Hide()
    links[roll]=id and "|cffa335ee|Hitem:"..id.."::::::::60:::::|h[x]|h|r" or nil
    rolls[i].rollID=roll
    rolls[i]:Show()
    return made[i]
end
for p=1,3 do F.me.wishlist[ids[p]]={slot=F.slot(ids[p]),p=p} end

-- Every priority has its own sign, and an item that is not wished has none.
for p=1,3 do
    local mark=open(p,10+p,ids[p])
    assert(mark and mark:IsShown(),"marked P"..p)
    assert(mark.text:GetText()=="P"..p and not mark.owned)
    for _,ring in ipairs(mark.rings) do assert(ring:IsShown(),"the frame is lit") end
end
open(4,14,ids[4])
assert(not made[4],"nothing is built for an item I do not want")

-- The game reuses its frames: the sign follows the item.
local mark=open(1,15,ids[3])
assert(mark==made[1] and mark.text:GetText()=="P3")
open(1,16,ids[4])
assert(not mark:IsShown(),"the sign of the former item is gone")
open(1,17,nil)
assert(not mark:IsShown(),"an item the game does not tell is left alone")
-- A hidden value is not read.
issecretvalue=function(v) return v==links[18] and v~=nil end
open(1,18,ids[1])
assert(not mark:IsShown(),"a secret link is left alone")
issecretvalue=nil

-- A wish changed while the window is open.
open(1,19,ids[1])
F.me.wishlist[ids[1]].p=2
F.refresh() advance(1)
assert(mark:IsShown() and mark.text:GetText()=="P2")
-- Already mine: a grey sign, no frame.
F.me.got={[F.owned.track(ids[1])]=1}
F.refresh() advance(1)
assert(mark:IsShown() and mark.owned)
for _,ring in ipairs(mark.rings) do assert(not ring:IsShown(),"no frame around what I own") end
F.me.wishlist[ids[1]]=nil
F.refresh() advance(1)
assert(not mark:IsShown())
print("rolls ok")
