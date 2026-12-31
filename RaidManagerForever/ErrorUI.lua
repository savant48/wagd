local _, F = ...
local H,T,U,E=F.hub,F.T,F.ui,F.ErrorLog
local M=U.M
local gold,muted,white=H.gold,H.muted,H.white

local selected,confirming=nil,false
local openList

-- A read-only, scrollable, selectable block of text.
local function textBox(s,key,x,y,w,h,value)
    s:box(x,y,w,h,"input")
    local list=s:scroll(key,x+8,y+8,w-12,h-16)
    local box=list.editor
    if not box then
        box=CreateFrame("EditBox",nil,list.frame)
        list.editor=box
        box:SetPoint("TOPLEFT",0,0)
        box:SetWidth(list.w)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetMaxLetters(0)
        U.font(box,M.fontMd)
        U.tint(box,"e2e8f0")
        box:SetScript("OnEscapePressed",H.close)
        box:SetScript("OnHide",function(self) self:ClearFocus() end)
        box:SetScript("OnSizeChanged",function(_,_,height) list:finish(height+6) end)
        box:SetScript("OnTextChanged",function(self,user)
            if user then self:SetText(self.report) self:HighlightText() end
        end)
    end
    box.report=value
    box:SetText(value)
    list:finish(box:GetHeight()+6,0)
    return box,list
end

H.textBox=textBox

local function export(records)
    local s=H.modal(760,460,T("Export Error Log"))
    local box,list=textBox(s,"errExport",18,46,724,354,E.report(records))
    local function selectAll()
        box:SetFocus()
        box:SetCursorPosition(0)
        box:HighlightText()
        list:scrollTo(0)
    end
    s:label(18,416,330,M.btnLgH,T("Press Ctrl+C to copy"),muted)
    s:button(358,416,148,M.btnLgH,T("Select all"),selectAll,"soft")
    s:button(514,416,110,M.btnLgH,T("Back"),openList,"plain")
    s:button(632,416,110,M.btnLgH,T("Done"),H.close,"primary")
    selectAll()
end

local function when(t) return date("%d.%m %H:%M",t) end

openList=function()
    E.purge()
    local records=E.entries()
    if #records==0 then H.close() return end
    local current=records[1]
    for _,v in ipairs(records) do if v.fp==selected then current=v end end
    selected=current.fp
    local s=H.modal(760,460,T("Error Logs"))
    local list=s:scroll("errList",14,46,300,360)
    local y=0
    for _,v in ipairs(records) do
        list:card(0,y,list.w,72,v==current,function() selected,confirming=v.fp,false openList() end)
        list:label(8,y+3,list.w-100,18,v.where,gold,M.fontMd,true)
        list:label(list.w-94,y+3,86,18,(v.kind=="BLOCKED" and "BLOCKED  " or "").."×"..v.count,white,M.fontSm,true,"RIGHT")
        local why=list:label(8,y+22,list.w-16,30,v.why,white,M.fontSm)
        why:SetWordWrap(true)
        list:label(8,y+53,list.w-16,16,when(v.lastSeen).."  •  v"..v.addonVer,muted,M.fontXs)
        y=y+78
    end
    list:finish(y)
    s:label(332,46,414,18,"v"..current.addonVer.."  •  "..current.clientBuild,white,M.fontSm,true)
    s:label(332,64,414,18,current.context,muted,M.fontSm)
    s:label(332,82,414,18,T("First seen")..": "..when(current.firstSeen).."    "..T("Last seen")..": "..when(current.lastSeen),muted,M.fontSm)
    textBox(s,"errDetail",332,106,414,300,current.message.."\n\n"..current.stack)
    s:button(14,416,190,M.btnLgH,T(confirming and "Confirm clear" or "Clear Error Log"),function()
        if not confirming then confirming=true openList() return end
        confirming=false
        E.clear()
        H.close()
        H.redraw()
    end,"bad")
    s:button(372,416,140,M.btnLgH,T("Export selected"),function() export({current}) end,"plain")
    s:button(520,416,140,M.btnLgH,T("Export all"),function() export(E.entries()) end,"primary")
    s:button(668,416,78,M.btnLgH,T("Done"),H.close,"soft")
end

local function open()
    selected,confirming=nil,false
    openList()
end

function F.openErrorDialog()
    if F.deferred(F.openErrorDialog) then return end
    F.openSettings()
    open()
end

-- Diagnostics block in the lower right corner of Settings.
function H.errorRow(s,x,y,w)
    E.purge()
    local records=E.entries()
    local n=#records
    local half=math.floor((w-6)/2)
    -- Anything written counts, marked or not; what was kept stays readable with the log off.
    local written=F.DebugLog.count()>0
    local debug=s:button(x,y,half,M.btnH,T("Debug Log"),written and F.openDebugLog or nil,"plain")
    debug:SetEnabled(written)
    debug:SetAlpha(written and 1 or .45)
    local button=s:button(x+w-half,y,half,M.btnH,string.format(T("Error Logs (%d)"),n),n>0 and open or nil,n>0 and "bad" or "plain")
    button:SetEnabled(n>0)
    button:SetAlpha(n>0 and 1 or .45)
    local note=T("Kept on this computer only, errors for 30 days.")
    if n>0 then note=T("Last seen")..": "..when(records[1].lastSeen).."  •  "..note end
    local line=s:label(x,y+M.btnH+3,w,28,note,muted,M.fontSm,false,"RIGHT")
    line:SetWordWrap(true)
end
