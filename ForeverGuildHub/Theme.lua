local _,F=...
local H,G,U=F.hub,F.guild,F.ui
local M={widgets=setmetatable({},{__mode="k"}),fonts=setmetatable({},{__mode="k"}),theme="modern",allowSwitch=true}
F.ThemeManager=M

local palette={
    hybrid={panel={"13100d","4d4030"},card={"1a1510","4d4030"},selected={"2a2114","987632"},
        myStatic={"142642","3f73aa"},btn_primary={"651c13","9b6a37"},btn_secondary={"2b241c","5d4933"}},
    classic={panel={"100e0c","595348"},card={"171411","595348"},selected={"2a2114","987632"},
        myStatic={"1b3863","4c82bd"},btn_primary={"651c13","987632"},btn_secondary={"272523","61594d"}},
}
function M.paint(f,bg,edge,role)
    role=role or f.skinRole or "panel"
    M.widgets[f]=true
    f.skinBG,f.skinEdge,f.skinRole=bg,edge,role
    local native=M.theme=="classic" and role=="btn_primary" and f.skinTemplate~=nil
    if f.skinTemplate then
        for _,region in ipairs(f.skinTemplate) do region:SetAlpha(native and 1 or 0) end
    end
    local themed=palette[M.theme]
    local colors=themed and themed[role]
    if colors then
        local selected=role=="myStatic" and edge==H.gold
        return colors[1],selected and edge or colors[2],native
    end
    return bg,edge,native,role=="chromeless"
end

function M:ApplyTheme(theme)
    if not self.allowSwitch or theme==self.theme then return end
    if theme~="modern" and not palette[theme] then return end
    self.theme=theme
    G.settings.uiTheme=theme
    for f in pairs(self.widgets) do U.style(f,f.skinBG,f.skinEdge,f.skinRole) end
    for f,style in pairs(self.fonts) do U.font(f,style[1],style[2]) end
    if H.win then H.close() H.draw() end
    F.refresh()
end

local function classicFrame(win)
    if M.frame then return end
    local frame=CreateFrame("Frame",nil,win,"PortraitFrameTemplate")
    M.frame=frame
    frame:EnableMouse(false)
    frame:SetFrameLevel(win:GetFrameLevel()+1)
    frame:SetPoint("TOPLEFT",win,"TOPLEFT",-5,5)
    frame:SetPoint("BOTTOMRIGHT",win,"BOTTOMRIGHT",5,-5)
    M.close=frame.CloseButton or CreateFrame("Button",nil,frame,"UIPanelCloseButton")
    if not frame.CloseButton then M.close:SetPoint("TOPRIGHT",-4,-4) end
    M.close:SetFrameLevel(win:GetFrameLevel()+12)
    M.close:SetScript("OnClick",function() win:Hide() end)
    if frame.SetPortraitToUnit then frame:SetPortraitToUnit("player") end
    if frame.SetTitle then frame:SetTitle("ForeverGuild Hub") end
    M.inset=CreateFrame("Frame",nil,win,"InsetFrameTemplate")
    M.inset:SetFrameLevel(win:GetFrameLevel()+1)
    M.inset:EnableMouse(false)
end

local function hybridFrame(win)
    if M.trim then return end
    local trim=CreateFrame("Frame",nil,win,"BackdropTemplate")
    M.trim=trim
    trim:SetFrameLevel(win:GetFrameLevel()+1)
    trim:EnableMouse(false)
    trim:SetPoint("TOPLEFT",win,"TOPLEFT",-4,4)
    trim:SetPoint("BOTTOMRIGHT",win,"BOTTOMRIGHT",4,-4)
    if trim.SetBackdrop then
        trim:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=19})
        trim:SetBackdropBorderColor(.86,.61,.34)
    end
    local medal=U.panel(win,-6,-6,52,52)
    M.medalFrame=medal
    medal:SetFrameLevel(trim:GetFrameLevel()+2)
    medal:EnableMouse(false)
    local portrait=U.place(medal:CreateTexture(nil,"ARTWORK"),6,6,40,40)
    if SetPortraitTexture then SetPortraitTexture(portrait,"player") end
    local ring=U.place(medal:CreateTexture(nil,"OVERLAY"),0,0,52,52)
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetTexCoord(0,.55,0,.55)
end

local titles={"Raids & Wishlist","Rosters & Members","Calendar","Professions","Bank","Usury","Settings"}
function M.navigation(split)
    local win=H.win
    local classic,hybrid=M.theme=="classic",M.theme=="hybrid"
    if win.SetClampRectInsets then win:SetClampRectInsets(0,0,0,(classic or hybrid) and -32 or 0) end
    if classic then classicFrame(win) end
    if hybrid then hybridFrame(win) end
    if M.frame then M.frame:SetShown(classic) end
    if M.inset then
        M.inset:ClearAllPoints()
        M.inset:SetPoint("TOPLEFT",win,"TOPLEFT",8,-56)
        M.inset:SetPoint("BOTTOMRIGHT",win,"BOTTOMRIGHT",-(H.w-split)-8,8)
        M.inset:SetShown(classic)
    end
    if M.trim then M.trim:SetShown(hybrid) M.medalFrame:SetShown(hybrid) end
    if M.tabs then for _,b in ipairs(M.tabs) do b:Hide() end end
    if not (classic or hybrid) then return end
    M.tabSets=M.tabSets or {}
    local tabs=M.tabSets[M.theme] or {}
    M.tabSets[M.theme]=tabs
    M.tabs=tabs
    for i,title in ipairs(titles) do
        local b=tabs[i]
        if not b then
            local function open() if i==7 then F.openSettings() else H.go(i) end end
            if classic and PanelTemplates_TabResize then
                b=CreateFrame("Button",nil,win,"PanelTabButtonTemplate")
                b:SetScript("OnClick",open)
            else b=U.button(win,0,0,1,1,"",open,true) end
            b:SetFrameLevel(win:GetFrameLevel()+4)
            tabs[i]=b
        end
        local label=H.navTitle(i,title)
        local w=math.max(90,math.min(math.floor((H.w-38)/7),H.measure(label,U.M.fontMd,true)+26))
        b:SetSize(w,U.M.bottomTabH)
        b:ClearAllPoints()
        if i==1 then b:SetPoint("TOPLEFT",win,"BOTTOMLEFT",14,2)
        else b:SetPoint("TOPLEFT",tabs[i-1],"TOPRIGHT",classic and -10 or 4,0) end
        if b.label then
            b.label:SetWidth(w-8)
            b.label:SetHeight(U.M.bottomTabH)
            b.label:SetText(label)
            U.active(b,i==H.section)
            U.style(b,i==H.section and "2a2114" or "211a14",i==H.section and "987632" or "5d4933",
                i==H.section and "selected" or "card")
        else
            b:SetText(label)
            PanelTemplates_TabResize(b,0,nil,90,190)
            local select=i==H.section and PanelTemplates_SelectTab or PanelTemplates_DeselectTab
            if select then select(b) end
        end
        b:Show()
    end
end
