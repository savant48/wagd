local F = _G.RaidManagerForever
if not F then return end
-- A shopping list of recipes and the reagents they take, against what is in the bags.
-- The main addon works without this one: it reaches it only through F.shop.
local H,T,R=F.hub,F.T,F.recipes
local gold,muted,white,green=H.gold,H.muted,H.white,H.green
local shop={}
F.shop=shop

local WIDTH,HEIGHT,MOST=340,440,999
local CART="Interface\\AddOns\\RaidManagerForever_Shopping\\Media\\Cart"
local win,surface,painting

-- Saved variables arrive after this file runs, so they are read only on demand.
local function db()
    RaidManagerForeverShoppingDB=type(RaidManagerForeverShoppingDB)=="table" and RaidManagerForeverShoppingDB or {}
    local saved=RaidManagerForeverShoppingDB
    saved.items=type(saved.items)=="table" and saved.items or {}
    return saved
end
local function find(id,name)
    for i,it in ipairs(db().items) do
        if id and it.id==id or not id and it.name==name then return it,i end
    end
end

local function have(item)
    local count=C_Item.GetItemCount or GetItemCount
    return count and count(item) or 0
end
-- Bound on pickup (1) and quest items (4) cannot be traded, so they are not to be
-- bought. An item the game has not described yet stays listed until it does.
local function bound(item)
    local bind=select(14,C_Item.GetItemInfo(item))
    return bind==1 or bind==4
end
-- What to buy for one row and all its crafts; also whether the game knows the recipe.
local function needs(it)
    local list={}
    local all=it.id and R.reagents(it.id)
    for _,entry in ipairs(all or {}) do
        if not bound(entry.id) then list[#list+1]={id=entry.id,count=entry.count*it.count} end
    end
    return list,all~=nil
end
local function totals(items)
    local list,at={},{}
    for _,it in ipairs(items) do
        for _,entry in ipairs(needs(it)) do
            if at[entry.id] then at[entry.id].count=at[entry.id].count+entry.count
            else at[entry.id]=entry list[#list+1]=entry end
        end
    end
    return list
end

local function tipOn(b,title)
    b.enter=function()
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:SetText(T(title))
        GameTooltip:Show()
    end
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end

-- The game's auction house window, while it is open.
local function auction()
    local frame=AuctionHouseFrame
    if frame and frame:IsShown() and frame.SearchBar then return frame end
end
-- The reagent last searched for and how many the list takes, to fill in the amount
-- when the player opens it in the results. Buying stays the player's own click.
local wanted,hooked
local function fillAmount()
    local frame=auction()
    local page=frame and frame.CommoditiesBuyFrame
    if not wanted or wanted.done or not page or not page:IsShown() then return end
    local display=page.BuyDisplay
    -- Before the lots arrive the game would show the amount without its price.
    if page:GetItemID()~=wanted.item or not display.resultsLoaded then return end
    -- Once for each opening: an amount the player types is left alone.
    wanted.done=true
    local missing=wanted.count-have(wanted.item)
    if missing>0 then
        -- What a click on a lot does: the game caps it at what is on sale and prices it.
        frame:TriggerEvent(AuctionHouseFrameMixin.Event.CommoditiesQuantitySelectionChanged,missing)
    end
end
local function want(frame,item,count)
    wanted={item=item,count=count}
    local page=frame.CommoditiesBuyFrame
    if not hooked and page and page.SetItemIDAndPrice then
        hooked=true
        hooksecurefunc(page,"SetItemIDAndPrice",function() if wanted then wanted.done=nil end end)
    end
end

-- The name goes into the search box, then the game's own Search button is pressed for
-- the player: a query built here, asking for an exact match, found nothing in the game.
local function search(item,count)
    local frame,name=auction(),C_Item.GetItemInfo(item)
    if not frame then return end
    if not name then F.say("The item link is still loading. Try again in a moment.") return end
    -- A category chosen earlier could hide the item.
    local categories=frame.GetCategoriesList and frame:GetCategoriesList()
    if categories then categories:SetSelectedCategory(nil) end
    -- First the Buy page: showing its search box empties it.
    frame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
    want(frame,item,count)
    frame.SearchBar:SetSearchText(name)
    frame.SearchBar:StartSearch()
end

-- "capped" is the line under one recipe: it never shows more in the bags than it takes.
local function reagentRow(list,y,entry,capped)
    local row=20
    local name,icon=R.reagent(entry)
    local picture=list:get("image",22,y+2,16,16)
    picture:SetTexture(icon or 134400)
    picture:SetTexCoord(.07,.93,.07,.93)
    picture:SetVertexColor(1,1,1,1)
    F.ThemeManager.mask(list.frame,picture)
    local owned=have(entry.id)
    local amount=(capped and math.min(owned,entry.count) or owned).."/"..entry.count
    local wide=H.measure(amount,12,true)+4
    local lens=22
    list:label(44,y,list.w-50-wide-lens,row,name,white,12)
    list:label(list.w-4-wide-lens,y,wide,row,amount,owned>=entry.count and green or white,12,true,"RIGHT")
    -- Always there, dim away from the auction house. It stays enabled for its tooltip.
    local open=auction()~=nil
    local find=list:button(list.w-20,y+1,18,18,"",function() search(entry.id,entry.count) end,"soft")
    H.symbol(find,9,3,3,12,open and gold or muted)
    tipOn(find,open and "Search at the auction house" or "Open the auction house to search")
    if not open then find:SetAlpha(.45) H.still(find) end
    local b=list:button(16,y,list.w-16-lens,row,"",function() F.ui.shiftLink(entry.id) end,"chromeless",nil,false,nil,false,true)
    H.still(b)
    b.enter=function()
        GameTooltip:SetOwner(b,"ANCHOR_CURSOR_RIGHT")
        GameTooltip:SetItemByID(entry.id)
        GameTooltip:Show()
    end
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return y+row
end

local paint
local function toggle(list,x,y,open,click)
    tipOn(list:button(x,y,20,20,open and "–" or "+",click,"nav",nil,false,14),open and "Collapse" or "Expand")
end

local function itemRow(list,y,it,index)
    list:box(0,y,list.w,28,"card")
    local function flip() it.open=not it.open or nil paint() end
    toggle(list,4,y+4,it.open,flip)
    local quality=it.id and R.quality(R.info(it.id)) or 1
    local title=list:button(28,y+2,list.w-108,24,R.paint(it.name,quality),flip,{"chromeless",white},nil,true,12)
    H.still(title)
    title.enter=function() F.ui.fullTip(title,title.label) end
    title:SetScript("OnLeave",function() GameTooltip:Hide() end)

    local field=list:field(list.w-76,y+3,48,F.ui.M.inputH,"",it.typed or tostring(it.count),function(value)
        it.typed=value
        local n=tonumber(value)
        if n and n>=1 then
            it.count=math.min(MOST,math.floor(n))
            -- Keep the box being typed in, and its focus.
            paint(true)
        end
    end)
    field:SetNumeric(true)
    field:SetMaxLetters(3)
    field:SetScript("OnEditFocusLost",function()
        if painting or not it.typed then return end
        it.typed=nil
        paint()
    end)
    field:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(T("Number of crafts"))
        GameTooltip:Show()
    end)
    field:SetScript("OnLeave",function() GameTooltip:Hide() end)

    tipOn(list:button(list.w-24,y+4,20,20,"×",function()
        table.remove(db().items,index)
        GameTooltip:Hide()
        paint()
    end,"nav",nil,false,14),"Remove")
    y=y+30
    if not it.open then return y end
    local reagents,known=needs(it)
    if #reagents==0 then
        list:label(22,y,list.w-28,20,T(known and "Nothing to buy for this recipe." or "The game gave no reagent data."),muted,11)
        return y+22
    end
    for _,entry in ipairs(reagents) do y=reagentRow(list,y,entry,true) end
    return y+4
end

function paint(filtering)
    if not win or not win:IsShown() then return end
    painting=true
    local s,saved=surface,db()
    local old=s.scrolls and s.scrolls.cart
    if old then old.filtering=filtering end
    s:begin()
    s:box(0,0,WIDTH,HEIGHT,"window")
    s:label(14,8,WIDTH-60,22,T("Shopping list"),gold,14,true)
    tipOn(s:button(WIDTH-32,8,22,22,"×",function() shop.close() end,"nav",nil,false,14),"Close")
    s:box(10,36,WIDTH-20,1,"divider")
    local list=s:scroll("cart",10,44,WIDTH-16,HEIGHT-88)
    local y=0
    for i,it in ipairs(saved.items) do y=itemRow(list,y,it,i) end
    if #saved.items==0 then
        list:label(0,40,list.w,60,T("The list is empty. Add recipes with the cart button on Professions."),muted,12,false,"CENTER"):SetWordWrap(true)
    else
        y=y+6
        list:box(0,y,list.w,28,"inset")
        local function flip() saved.totalsClosed=not saved.totalsClosed or nil paint() end
        toggle(list,4,y+4,not saved.totalsClosed,flip)
        list:label(28,y+2,list.w-36,24,T("All reagents"),gold,12,true)
        y=y+30
        if not saved.totalsClosed then
            for _,entry in ipairs(totals(saved.items)) do y=reagentRow(list,y,entry) end
        end
    end
    list:finish(y)
    list.filtering=nil
    local clear=s:button(10,HEIGHT-36,WIDTH-20,F.ui.M.btnLgH,T("Clear"),function()
        saved.items={}
        paint()
    end,"soft")
    clear:SetEnabled(#saved.items>0)
    clear:SetAlpha(#saved.items>0 and 1 or .5)
    tipOn(clear,"Remove everything from the list")
    painting=nil
end

local function place()
    local at,house=db().point,auction()
    win:ClearAllPoints()
    if at then win:SetPoint(at[1],UIParent,at[2],at[3],at[4])
    -- Never moved by hand: beside the auction house, not over its search.
    elseif house then win:SetPoint("TOPLEFT",house,"TOPRIGHT",8,0)
    else win:SetPoint("LEFT",UIParent,"LEFT",40,40) end
end
local function build()
    local win=CreateFrame("Frame","RaidManagerForeverShoppingWindow",UIParent)
    win:Hide()
    win:SetSize(WIDTH,HEIGHT)
    -- Above the main window, which it opens over.
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart",function(self) self:StartMoving() end)
    win:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,_,relative,x,y=self:GetPoint(1)
        db().point={point,relative,x,y}
    end)
    surface=H.surface(win,0,0,WIDTH,HEIGHT,1)
    if UISpecialFrames then table.insert(UISpecialFrames,"RaidManagerForeverShoppingWindow") end
    return win
end

function shop.open()
    if not win then win=build() end
    win:SetScale((F.guild.settings.uiScale or 85)/100)
    win:Show()
    place()
    paint()
end
function shop.close()
    if win then win:Hide() end
    GameTooltip:Hide()
end
-- Item data, bags or the language changed.
function shop.refresh() if win and win:IsShown() and not painting then paint() end end
function shop.add(id,name)
    local it=find(id,name)
    if it then it.count,it.typed=math.min(MOST,it.count+1),nil
    else table.insert(db().items,{id=id,name=name,count=1}) end
    shop.open()
end

-- The square button beside a recipe; its tooltip is the reagents, not the item.
local function cartButton(s,x,y,w,h,size,fn)
    local b=s:button(x,y,w,h,"",fn,"soft")
    if not b.picture then b.picture=b:CreateTexture(nil,"ARTWORK") end
    b.picture:ClearAllPoints()
    F.ui.place(b.picture,(w-size)/2,(h-size)/2,size,size)
    b.picture:SetTexture(CART)
    b.picture:SetVertexColor(F.ui.rgb(F.ThemeManager.text(gold)))
    b.picture:Show()
    return b
end
function shop.addButton(s,x,y,size,id,name)
    local b
    b=cartButton(s,x,y,size,size,size-8,function()
        shop.add(id,name)
        if s.frame:IsVisible() then b.enter() end
    end)
    b.enter=function()
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(T("Add to Cart"),1,.82,0)
        local it=find(id,name)
        if it then GameTooltip:AddLine(T("In cart: %d"):format(it.count),.6,.65,.72) end
        R.tooltipLines(GameTooltip,id)
        GameTooltip:Show()
    end
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
function shop.openButton(s,x,y,w,h)
    return tipOn(cartButton(s,x,y,w,h,16,function()
        if win and win:IsShown() then shop.close() else shop.open() end
    end),"Show cart")
end

local events=CreateFrame("Frame")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
local lots={COMMODITY_SEARCH_RESULTS_RECEIVED=true,COMMODITY_SEARCH_RESULTS_UPDATED=true,
    COMMODITY_SEARCH_RESULTS_ADDED=true}
for event in pairs(lots) do events:RegisterEvent(event) end
events:SetScript("OnEvent",function(_,event)
    if event=="BAG_UPDATE_DELAYED" then return shop.refresh() end
    -- After the game's own handlers have taken the lots in.
    if lots[event] then return C_Timer.After(0,fillAmount) end
    if event=="AUCTION_HOUSE_CLOSED" then wanted=nil end
    -- The game shows or hides its window around these events, not always before them.
    C_Timer.After(0,function()
        if win and win:IsShown() then place() end
        shop.refresh()
    end)
end)
