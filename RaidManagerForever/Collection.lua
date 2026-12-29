local _,F=...
local G,T,H=F.guild,F.T,F.hub
local bank
local function begin()
    if G.key and not bank then bank={key=G.key,tabs={}} end
end
local function capture()
    if not bank or bank.key~=G.key then return end
    local tab=GetCurrentGuildBankTab()
    if not tab or tab<1 then return end
    local _,_,visible=GetGuildBankTabInfo(tab)
    if not visible then return end
    local slots={}
    for i=1,98 do
        local icon,count=GetGuildBankItemInfo(tab,i)
        if not F.readable(icon) or not F.readable(count) then return end
        if icon then
            local link=GetGuildBankItemLink(tab,i)
            local id=F.readable(link) and link and tonumber(link:match("item:(%d+)"))
            if not id then return end
            slots[i]={id=id,n=count or 1}
        end
    end
    bank.tabs[tab]=slots
    bank.gold=GetGuildBankMoney()
end
local function finish()
    if not bank then return end
    local b=bank
    bank=nil
    if b.key~=G.key or not next(b.tabs) then return end
    local data=G.copy(G.db.BANK.snapshot or {tabs={}})
    local changed=false
    for tab,slots in pairs(b.tabs) do
        local old=data.tabs[tab]
        for i=1,98 do
            local a,c=slots[i],old and old.slots[i]
            if not old or (a and a.id)~=(c and c.id) or (a and a.n)~=(c and c.n) then
                data.tabs[tab]={slots=slots,touched=true}
                changed=true break
            end
        end
    end
    if F.readable(b.gold) and b.gold and data.gold~=b.gold then data.gold=b.gold changed=true end
    if changed then
        data.at=GetServerTime()
        G.put("BANK","snapshot",data,"BANK_UPD")
    end
end
G.events.GUILDBANKFRAME_OPENED=begin
G.events.GUILDBANKFRAME_CLOSED=finish
G.events.GUILDBANKBAGSLOTS_CHANGED=capture
G.events.GUILDBANK_UPDATE_MONEY=function() if bank then bank.gold=GetGuildBankMoney() end end
G.events.PLAYER_INTERACTION_MANAGER_FRAME_SHOW=function(id)
    if Enum.PlayerInteractionType and id==Enum.PlayerInteractionType.GuildBanker then begin() end
end
G.events.PLAYER_INTERACTION_MANAGER_FRAME_HIDE=function(id)
    if Enum.PlayerInteractionType and id==Enum.PlayerInteractionType.GuildBanker then finish() end
end
local names={[197]="Tailoring",[333]="Enchanting",[171]="Alchemy",[164]="Blacksmithing",[165]="Leatherworking",
    [202]="Engineering",[393]="Skinning",[182]="Herbalism",[186]="Mining"}
local function mine()
    F.me.recipeCache=F.me.recipeCache or {}
    return F.me.recipeCache
end
local notice
local function scan()
    local api=C_TradeSkillUI
    if not api or api.IsTradeSkillLinked() or api.IsTradeSkillGuild() or api.IsNPCCrafting and api.IsNPCCrafting()
        or not api.IsTradeSkillReady() then return end
    local p=api.GetBaseProfessionInfo()
    local id=p and p.professionID
    if not names[id] then return end
    local recipes={}
    for _,r in ipairs(api.GetAllRecipeIDs() or {}) do
        local info=api.GetRecipeInfo(r)
        if info and info.learned then recipes[r]=true end
    end
    if next(recipes) then
        mine()[id]={skill=p.skillLevel or 0,recipes=recipes}
        G.shareLearned()
        notice()
    end
end
G.events.TRADE_SKILL_SHOW=scan
G.events.TRADE_SKILL_LIST_UPDATE=scan
G.events.CRAFT_SHOW=scan
local sharedJobs=setmetatable({},{__mode="k"})
local recipeLists=setmetatable({},{__mode="k"})
local spellNames={}
local noJobs={}
local function jobs(raw)
    local result={}
    for id,v in pairs(raw or {}) do
        if names[id] then
            result[#result+1]={id=id,name=names[id],skill=v.skill,recipeIDs=v.recipes}
        end
    end
    table.sort(result,function(a,b) return a.id<b.id end)
    return result
end
function G.recipes(job)
    if job.recipes then return job.recipes,true end
    local ids=job.recipeIDs
    if recipeLists[ids] then return recipeLists[ids],true end
    local result,ready={},true
    for id in pairs(ids) do
        local name=spellNames[id]
        if not name then
            name=C_Spell.GetSpellName(id)
            spellNames[id]=name
        end
        if not name then ready=false end
        result[#result+1]=name or "Spell #"..id
    end
    table.sort(result)
    if ready then recipeLists[ids]=result end
    return result,ready
end
-- Names are what the lists show; the recipe ID is what tooltips and chat links need.
local recipeIndex=setmetatable({},{__mode="k"})
function G.recipeID(job,name)
    local ids=job.recipeIDs
    if not ids then return end
    local index=recipeIndex[ids]
    if not index or not index[name] then
        index={}
        for id in pairs(ids) do index[spellNames[id] or "Spell #"..id]=id end
        recipeIndex[ids]=index
    end
    return index[name]
end
local function knownJobs()
    if not GetProfessions or not GetProfessionInfo then return mine() end
    local had=F.me.recipeCache
    local cache=mine()
    local a,b=GetProfessions()
    local known={}
    for _,index in pairs({a,b}) do
        local label,_,skill,_,_,_,id=GetProfessionInfo(index)
        if not F.readable(label) or not F.readable(id) or not F.readable(skill) or not label then return cache end
        if names[id] then
            known[id]=cache[id] or {recipes={}}
            known[id].skill=skill
            -- Just learned: a profession starts at skill 1. One that was left
            -- unticked earlier is already in the cache and stays private.
            if had and not cache[id] and skill<=1 then
                F.me.newJobs=F.me.newJobs or {}
                F.me.newJobs[id]=true
            end
        end
    end
    F.me.recipeCache=known
    return known
end
local function pruneJobs()
    local known=knownJobs()
    local shared=G.key and G.db.PROFS[F.name]
    if not shared then return end
    local kept,changed={},false
    for id,job in pairs(shared.jobs) do
        if known[id] then kept[id]=job else changed=true end
    end
    if changed then
        -- Dropping the only shared profession is not a wish to stop sharing.
        if not next(kept) then F.me.shareNext=true end
        G.put("PROFS",F.name,{jobs=kept},"PROFS_UPD")
    end
end
-- Which of our professions a recipe belongs to; works without the profession window.
local function recipeJob(recipe)
    local api=C_TradeSkillUI
    if not api then return end
    if api.GetProfessionInfoByRecipeID then
        local ok,p=pcall(api.GetProfessionInfoByRecipeID,recipe)
        if ok and type(p)=="table" then
            if names[p.professionID] then return p.professionID end
            if names[p.parentProfessionID] then return p.parentProfessionID end
        end
    end
    if api.GetTradeSkillLineForRecipe then
        local ok,line,_,parent=pcall(api.GetTradeSkillLineForRecipe,recipe)
        if ok then
            if names[line] then return line end
            if names[parent] then return parent end
        end
    end
end
-- Recipes heard from the game but not yet filed under a profession wait in
-- SavedVariables, so a /reload does not lose them.
local function file()
    local pending=F.me.newRecipes
    if not pending then return end
    local cache=mine()
    for recipe in pairs(pending) do
        local job=recipeJob(recipe)
        if job and cache[job] then cache[job].recipes[recipe]=true pending[recipe]=nil end
    end
    if not next(pending) then F.me.newRecipes=nil end
end
-- The shared record with everything we have learned added to it. A skill point
-- on its own counts only when the player asks for an update.
local function merge(shared,skills)
    local cache,data,changed=mine(),{},false
    for id,job in pairs(shared.jobs) do
        local known=cache[id]
        local recipes,stale=G.copy(job.recipes),false
        for recipe in pairs(known and known.recipes or {}) do
            if not recipes[recipe] then recipes[recipe],stale=true,true end
        end
        -- Reaching the cap is sent on its own: gathering has no new recipe to carry it.
        stale=stale or known~=nil and (known.skill or 0)>=300 and job.skill<300
        stale=stale or skills and known~=nil and known.skill~=job.skill
        data[id]={skill=stale and known.skill or job.skill,recipes=recipes}
        changed=changed or stale
    end
    return data,changed
end
-- What the update button offers: "none" (never shared), "changes", "waiting"
-- (saved, not sent yet) or "current". Professions left unticked never count.
function G.shareState()
    local shared=G.key and G.db.PROFS[F.name]
    if not shared then return "none" end
    knownJobs()
    local _,changed=merge(shared,true)
    return changed and "changes" or G.db.dirty["PROFS:"..F.name] and "waiting" or "current"
end
function G.updateJobs()
    local shared=G.key and G.db.PROFS[F.name]
    if not shared then return end
    knownJobs()
    local data,changed=merge(shared,true)
    if changed then return G.put("PROFS",F.name,{jobs=data},"PROFS_UPD") end
end
-- Redraw the Professions page when the button no longer matches what we know.
function notice()
    if H.section==4 and G.active() and G.shareState()~=G.drawnShare then G.refresh() end
end
-- Adds what we have learned to the professions we already share. It only ever
-- adds, and publishes nothing for a skill point alone. G.put keeps the record
-- dirty in SavedVariables until it has really been sent.
function G.shareLearned()
    if not F.me then return end
    file()
    local shared=G.key and not F.preview and G.db.PROFS[F.name]
    if not shared then return end
    local cache=mine()
    local data,changed=merge(shared)
    local sharing=next(shared.jobs) or F.me.shareNext
    for id in pairs(F.me.newJobs or {}) do
        local job=cache[id]
        local gather=id==393 or id==182 or id==186
        if not job or not sharing then F.me.newJobs[id]=nil
        -- A crafting profession appears once it has a recipe to show.
        elseif gather or next(job.recipes) then
            data[id],changed=data[id] or job,true
            F.me.newJobs[id],F.me.shareNext=nil,nil
        end
    end
    -- The short delay gathers a trainer visit into one update.
    if changed then G.put("PROFS",F.name,{jobs=data},"PROFS_UPD",3) end
end
local function learned(recipe)
    if not F.readable(recipe) or type(recipe)~="number" then return end
    knownJobs()
    F.me.newRecipes=F.me.newRecipes or {}
    F.me.newRecipes[recipe]=true
    G.shareLearned()
end
G.events.NEW_RECIPE_LEARNED=learned
-- A second signal, in case the server announces a recipe only as a new spell.
-- Ranks and other spells have no learned recipe info and are ignored.
G.events.LEARNED_SPELL_IN_SKILL_LINE=function(spell)
    local api=C_TradeSkillUI
    if not api or not api.GetRecipeInfo or not F.readable(spell) then return end
    local ok,info=pcall(api.GetRecipeInfo,spell)
    if ok and type(info)=="table" and info.learned and recipeJob(spell) then learned(spell) end
end
G.events.SKILL_LINES_CHANGED=function()
    pruneJobs()
    G.shareLearned()
    notice()
end
local entering=G.events.PLAYER_ENTERING_WORLD
function G.events.PLAYER_ENTERING_WORLD(...)
    entering(...)
    pruneJobs()
    G.shareLearned()
end
function G.localJobs() return jobs(knownJobs()) end
function G.trades()
    local s={people={},index={}}
    local function add(n)
        local p=G.person(n)
        local shared=G.db.PROFS[n]
        if shared then
            if not sharedJobs[shared] then sharedJobs[shared]=jobs(shared.jobs) end
            p.jobs=sharedJobs[shared]
        else
            p.jobs=noJobs
        end
        s.people[#s.people+1]=p
        s.index[n]=#s.people
    end
    add(F.name)
    for _,n in ipairs(G.sorted(G.members)) do
        if n~=F.name and G.usesAddon(n) then add(n) end
    end
    return s
end
function G.shareJobs(selected)
    local data={}
    for _,p in ipairs(selected) do
        local job=mine()[p.id]
        if not next(job.recipes) and p.id~=393 and p.id~=182 and p.id~=186 then
            F.say(T("Open the profession first").." — "..p.name)
            return
        end
        data[p.id]=job
    end
    -- The player's own choice replaces whatever was waiting to be added.
    F.me.newJobs,F.me.shareNext=nil,nil
    return G.put("PROFS",F.name,{jobs=data},"PROFS_UPD")
end
local bankTab,query,selected=1,"",nil
local M=F.ui.M
H.places[5]={
    save=function() return {tab=bankTab,query=query,selected=selected} end,
    load=function(p) bankTab,query,selected=p.tab,p.query,p.selected end,
}

function H.bankGrid(s,x,y,w,h)
    local size=math.max(12,math.min(M.iconMd,math.floor((w-24-26)/14),math.floor((h-18-12)/7)))
    local gridW,gridH=14*size+26,7*size+12
    local start=x+math.floor((w-gridW)/2)
    s:box(start-7,y,gridW+14,gridH+14,"inset")
    return function(col,row)
        return start+col*(size+2),y+7+row*(size+2),size
    end, y+gridH+19
end

function G.bankView(s)
    local db=G.db.BANK.snapshot or {tabs={}}
    local w,h=s.w,s.h
    local tabs=G.sorted(db.tabs)
    if not db.tabs[bankTab] then bankTab,selected=tabs[1] or 1,nil end
    local off=not G.shares("BANK")
    local due=not off and math.max(0,math.ceil((G.bankDue or 0)-GetTime())) or 0
    local label=T("Request data")
    local request=s:button(w-158,0,158,M.btnH,label..(due>0 and " ("..due..")" or ""),due==0 and not off and function()
        if G.sync(true) then H.redraw() end
    end or nil,due==0 and not off and "primary" or "plain")
    request:SetEnabled(due==0 and not off)
    if due>0 and not G.countdown then
        G.countdown=true
        C_Timer.After(1,function()
            G.countdown=nil
            if G.active() and H.section==5 and F.mainVisible() then H.filter() end
        end)
    end
    local updated=db.by and T("Updated by").."  "..H.nick(db.by).."  "..date("%d.%m %H:%M",db.at)
    if off then updated=T("Exchange off")..(updated and "  •  "..updated or "") end
    if updated then s:label(0,0,w-170,M.btnH,updated,off and H.gold or H.muted) end
    local panelW=w
    s:box(0,32,panelW,h-32,"panel")
    local search=query:lower()
    local function matches(id)
        local name=C_Item.GetItemInfo(id)
        return search=="" or name and name:lower():find(search,1,true) or tostring(id):find(search,1,true)
    end
    s:search(panelW-299,41,171,T("Search items..."),query,function(v) query=v H.filter() end)
    local money=db.gold or 0
    local coins=GetCoinTextureString and GetCoinTextureString(money) or tostring(money)
    s:badge(panelW-121,41,112,M.btnH,coins,H.gold,"inset")
    local tabWidth=math.min(120,math.floor((panelW-18)/math.max(1,#tabs)))
    for j,tab in ipairs(tabs) do
        local name,icon=GetGuildBankTabInfo(tab)
        local title=name or T("Tab").." "..tab
        local count=0
        if search~="" then
            for _,entry in pairs(db.tabs[tab].slots) do if matches(entry.id) then count=count+1 end end
        end
        local b=s:button(9+(j-1)*tabWidth,72,
            tabWidth-3,M.btnH,
            title,
            function() bankTab,selected=tab,nil H.redraw() end,bankTab==tab and "on" or "plain")
        if search~="" then
            b.label:SetWidth(tabWidth-28)
            s:badge(9+j*tabWidth-24,74,19,13,count,H.green,"good")
        end
        b.enter=function() GameTooltip:SetOwner(b,"ANCHOR_RIGHT") GameTooltip:SetText(title) GameTooltip:Show() end
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    local snapshot=db.tabs[bankTab]
    if not snapshot then s:label(0,130,panelW,35,T("Empty"),H.muted,M.fontMd,false,"CENTER") return end
    local occupied=0
    for _ in pairs(snapshot.slots) do occupied=occupied+1 end
    local title=GetGuildBankTabInfo(bankTab)
    s:label(9,41,panelW-317,M.btnH,(title or T("Tab").." "..bankTab).."  "..occupied.."/98",H.gold,M.fontLg,true)
    local gridY=104
    local point,footer=H.bankGrid(s,0,gridY,panelW,h-gridY-51)
    s:box(8,footer,panelW-16,29,"inset")
    local details=s:label(16,footer,panelW-32,29,"",H.muted)
    local function show(slot)
        local entry=snapshot.slots[slot]
        if not entry then details:SetText(T("Hover over or select an item")) return end
        local name,link=C_Item.GetItemInfo(entry.id)
        details:SetText((link or name or ("Item #"..entry.id)).."  x"..entry.n)
    end
    show(selected)
    for i=1,98 do
        local x,y,size=point(math.floor((i-1)/7),(i-1)%7)
        local entry=snapshot.slots[i]
        local id=entry and entry.id
        local rarity=id and select(3,C_Item.GetItemInfo(id))
        local tint=rarity and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[rarity] and F.ThemeManager.quality(rarity)
        local b=s:button(x,y,size,size,"",id and function() selected=i H.filter() end or nil,
            {"0c1018",selected==i and H.gold or tint or "bankEmpty",H.white},nil,false,M.fontXs,false,true)
        if not b.picture then b.picture=b:CreateTexture(nil,"ARTWORK") end
        b.picture:ClearAllPoints()
        F.ui.place(b.picture,1,1,size-2,size-2)
        b.picture:SetTexture(id and C_Item.GetItemIconByID(id) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        F.ThemeManager.mask(b,b.picture)
        b.picture:Show()
        b.label:SetJustifyH("RIGHT")
        b.label:SetJustifyV("BOTTOM")
        b.label:SetText(entry and entry.n>1 and tostring(entry.n) or "")
        b:SetAlpha(search=="" and 1 or id and matches(id) and 1 or .25)
        b.enter=id and function()
            show(i)
            GameTooltip:SetOwner(b,"ANCHOR_CURSOR_RIGHT")
            GameTooltip:SetItemByID(id)
            GameTooltip:Show()
        end or nil
        b:SetScript("OnLeave",function() GameTooltip:Hide() show(selected) end)
    end
end
