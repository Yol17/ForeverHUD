-- ForeverHUD_Dungeons - Panel.lua
-- Panel de jefes al costado del mapa (paso 7.3): lista en orden que se tacha
-- al matarlos, tips de cada uno (qué hace, qué interrumpir, de qué alejarse y
-- qué hace cada rol) y el trash peligroso de la instancia.
-- También muestra los tips en pantalla al apuntar a un jefe.

local D = ForeverHUDDungeons
local H = ForeverHUD
local format = string.format
local GOLD_HEX = "|cffe6c34c"

local PANEL_W = 270
local INNER_W = 228

local panel, scroll, content, header, progress, toggle
local rows, texts = {}, {}
D.expanded = nil

local function DB() return H.db.dungeons end
local function Data(inst) return D.data and D.data[inst.key] or { bosses = {}, marks = {} } end

local LABELS = {
    { "t", "Qué hace" },
    { "i", "Interrumpir" },
    { "a", "Alejarse" },
    { "r", "Cada rol" },
}

local function TipText(inst, i)
    local tip = D.tips and D.tips[inst.key] and D.tips[inst.key][i]
    if not tip then return "|cff999999Sin tips todavía.|r" end
    local out = {}
    for _, l in ipairs(LABELS) do
        if tip[l[1]] then out[#out + 1] = GOLD_HEX .. l[2] .. ":|r " .. tip[l[1]] end
    end
    return table.concat(out, "\n")
end
D.TipText = TipText

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
local function Circle(parent, size, r, g, b, a, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    t:SetWidth(size)
    t:SetHeight(size)
    t:SetVertexColor(r, g, b, a or 1)
    return t
end

local function GetRow(i)
    if rows[i] then return rows[i] end
    local b = CreateFrame("Button", nil, content)
    b:SetWidth(INNER_W)
    b:SetHeight(22)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(b)
    hl:SetTexture(1, 0.85, 0.3, 0.08)
    b.ring = Circle(b, 20, H.GOLD[1], H.GOLD[2], H.GOLD[3], 1, "BORDER")
    b.ring:SetPoint("LEFT", b, "LEFT", 1, 0)
    b.inner = Circle(b, 16, 0.08, 0.06, 0.03, 0.95, "ARTWORK")
    b.inner:SetPoint("CENTER", b.ring, "CENTER", 0, 0)
    b.num = b:CreateFontString(nil, "OVERLAY")
    b.num:SetFont(H.FONT, 11, "OUTLINE")
    b.num:SetPoint("CENTER", b.ring, "CENTER", 0, 0)
    b.name = b:CreateFontString(nil, "OVERLAY")
    b.name:SetFont(H.FONT, 12, "OUTLINE")
    b.name:SetPoint("LEFT", b.ring, "RIGHT", 6, 0)
    b.name:SetPoint("RIGHT", b, "RIGHT", -16, 0)
    b.name:SetJustifyH("LEFT")
    b.strike = b:CreateTexture(nil, "OVERLAY")
    b.strike:SetTexture(0.9, 0.3, 0.3, 0.9)
    b.strike:SetHeight(1)
    b.strike:SetPoint("LEFT", b.name, "LEFT", 0, 0)
    b.arrow = b:CreateFontString(nil, "OVERLAY")
    b.arrow:SetFont(H.FONT, 11, "OUTLINE")
    b.arrow:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    b:SetScript("OnClick", function(self)
        local inst = D.cur
        if not inst or not self.index then return end
        D.expanded = (D.expanded == self.index) and nil or self.index
        local bd = D:Bosses(inst)[self.index]
        if bd and bd.floor and bd.x then
            if D.floor ~= bd.floor then D:ShowFloor(bd.floor, true) end
            if D.FlashBoss then D:FlashBoss(self.index) end
        end
        D:RefreshPanel()
    end)
    b:SetScript("OnEnter", function(self)
        local bd = D.cur and D:Bosses(D.cur)[self.index]
        if not bd then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(bd.name, 1, 0.82, 0)
        if bd.floor then
            GameTooltip:AddLine("Piso " .. bd.floor .. ": " .. D:FloorName(D.cur, bd.floor), 1, 1, 1)
        else
            GameTooltip:AddLine("Sin ubicación en el mapa todavía (se guarda al matarlo)", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:AddLine("Clic: ver tips y mostrarlo en el mapa", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = b
    return b
end

local function GetText(i)
    if texts[i] then return texts[i] end
    local f = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f:SetWidth(INNER_W - 8)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    f:SetSpacing(2)
    texts[i] = f
    return f
end

---------------------------------------------------------------------------
-- Armado
---------------------------------------------------------------------------
function D:RefreshPanel()
    if not panel then return end
    local db = DB()
    local inst = self.cur
    if not inst or db.showPanel == false or not (self.ui and self.ui.win:IsShown()) then
        panel:Hide()
        if toggle then toggle.text:SetTextColor(0.6, 0.6, 0.6) end
        return
    end
    panel:Show()
    toggle.text:SetTextColor(1, 0.85, 0.3)

    local bosses = self:Bosses(inst)
    local data = Data(inst).bosses
    local y, nr, nt, dead, total = -4, 0, 0, 0, 0
    for i, b in ipairs(bosses) do
        if not b.extra then
            total = total + 1
            nr = nr + 1
            local row = GetRow(nr)
            row.index = i
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
            row.num:SetText(i)
            local isDead = self.BossDead and self.BossDead(inst, data[i])
            if isDead then dead = dead + 1 end
            local name = b.name
            if isDead then
                row.name:SetText("|cff808080" .. name .. "|r")
                row.strike:SetWidth(math.min(row.name:GetStringWidth(), INNER_W - 44))
                row.strike:Show()
                row:SetAlpha(0.75)
            else
                row.name:SetText(b.heroic and ("|cffcc8cff" .. name .. "|r") or name)
                row.strike:Hide()
                row:SetAlpha(1)
            end
            if b.heroic then row.num:SetTextColor(0.8, 0.55, 1) else row.num:SetTextColor(1, 0.85, 0.3) end
            row.arrow:SetText(self.expanded == i and "|cffe6c34c-|r" or "|cff999999+|r")
            row:Show()
            y = y - 24
            if self.expanded == i then
                nt = nt + 1
                local f = GetText(nt)
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT", content, "TOPLEFT", 6, y)
                f:SetText(TipText(inst, i))
                f:Show()
                y = y - f:GetHeight() - 10
            end
        end
    end
    for i = nr + 1, #rows do rows[i]:Hide() end

    -- Trash peligroso (un renglón por tipo)
    local seen, list = {}, {}
    for _, m in ipairs(self:Marks(inst)) do
        if m.kind == "trash" and m.name and not seen[m.name] then
            seen[m.name] = true
            list[#list + 1] = m
        end
    end
    if #list > 0 then
        nt = nt + 1
        local h = GetText(nt)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y - 6)
        h:SetText(GOLD_HEX .. "Trash peligroso|r")
        h:Show()
        y = y - 6 - h:GetHeight() - 6
        for _, m in ipairs(list) do
            nt = nt + 1
            local f = GetText(nt)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", content, "TOPLEFT", 6, y)
            f:SetText("|cffff9933" .. m.name .. ":|r " .. (m.tip or ""))
            f:Show()
            y = y - f:GetHeight() - 6
        end
    end
    for i = nt + 1, #texts do texts[i]:Hide() end

    content:SetHeight(math.max(-y + 4, 10))
    if self.here == inst then
        progress:SetText(format("%d/%d muertos en esta visita", dead, total))
    else
        progress:SetText(format("%d jefes", total))
    end
    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
end

function D:BuildPanel()
    local ui = self.ui
    local win = ui.win
    panel = H:Panel(win, PANEL_W, win:GetHeight(), 14)
    panel:EnableMouse(true)
    panel:SetPoint("TOPLEFT", win, "TOPRIGHT", -3, 0)
    panel:SetFrameStrata(win:GetFrameStrata())
    panel:SetBackdropColor(0.04, 0.04, 0.06, 0.95)

    header = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -10)
    header:SetText("Jefes")
    progress = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    progress:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -14, -12)

    scroll = CreateFrame("ScrollFrame", "ForeverHUDDungeonPanelScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -32)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -30, 12)
    content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(INNER_W)
    content:SetHeight(10)
    scroll:SetScrollChild(content)

    -- Botón "Jefes" en la ventana del mapa, al lado de Guía
    toggle = CreateFrame("Button", nil, win)
    toggle:SetWidth(52)
    toggle:SetHeight(20)
    toggle:SetPoint("TOPRIGHT", win, "TOPRIGHT", -62, -34)
    toggle:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    toggle:SetBackdropColor(0.10, 0.10, 0.12, 0.9)
    toggle:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.8)
    toggle.text = toggle:CreateFontString(nil, "OVERLAY")
    toggle.text:SetFont(H.FONT, 11, "OUTLINE")
    toggle.text:SetPoint("CENTER", toggle, "CENTER", 0, 0)
    toggle.text:SetText("Jefes")
    toggle:SetScript("OnClick", function()
        DB().showPanel = (DB().showPanel == false)
        D:RefreshPanel()
    end)
    toggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Panel de jefes", 1, 0.82, 0)
        GameTooltip:AddLine("Mostrar u ocultar la lista de jefes con sus tips y el trash peligroso.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)

    win:HookScript("OnShow", function() D:RefreshPanel() end)
    win:HookScript("OnHide", function() panel:Hide() end)
    panel:Hide()
end

---------------------------------------------------------------------------
-- Tips en pantalla al apuntar a un jefe
---------------------------------------------------------------------------
local tipFrame, tipTimer
local function NpcID(guid)
    if not guid or #guid < 12 then return nil end
    return tonumber(guid:sub(9, 12), 16)
end

local function BossIndexForNpc(inst, id)
    for i, b in ipairs(Data(inst).bosses) do
        if b.npc == id then return i end
        if b.npcs then for _, n in ipairs(b.npcs) do if n == id then return i end end end
    end
end

local function BuildTipFrame()
    tipFrame = H:Panel(UIParent, 340, 80, 12)
    tipFrame.title = tipFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tipFrame.title:SetPoint("TOPLEFT", tipFrame, "TOPLEFT", 12, -10)
    tipFrame.body = tipFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tipFrame.body:SetPoint("TOPLEFT", tipFrame.title, "BOTTOMLEFT", 0, -6)
    tipFrame.body:SetWidth(316)
    tipFrame.body:SetJustifyH("LEFT")
    tipFrame.body:SetSpacing(2)
    H:RegisterMover("dungeonTips", "Tips del jefe", tipFrame, function() return DB().targetTips ~= false end)
    H:ApplyMoverPosition("dungeonTips")
    tipFrame:Hide()
    tipFrame:SetScript("OnUpdate", function(self, elapsed)
        if not tipTimer then return end
        tipTimer = tipTimer - elapsed
        if tipTimer <= 0 then tipTimer = nil; self:Hide() end
    end)
end

local lastShown
local function OnTarget()
    local inst = D.here
    if not inst or DB().targetTips == false or not UnitExists("target") or UnitIsDead("target") then
        if tipFrame then tipFrame:Hide() end
        lastShown = nil
        return
    end
    local i = BossIndexForNpc(inst, NpcID(UnitGUID("target")))
    if not i or (D.BossDead and D.BossDead(inst, Data(inst).bosses[i])) then
        if tipFrame then tipFrame:Hide() end
        lastShown = nil
        return
    end
    if not tipFrame then BuildTipFrame() end
    local key = inst.key .. i
    tipFrame.title:SetText(i .. ". " .. Data(inst).bosses[i].name)
    tipFrame.body:SetText(TipText(inst, i))
    tipFrame:SetHeight(tipFrame.body:GetHeight() + 40)
    tipFrame:Show()
    tipTimer = (lastShown == key) and 8 or 20
    lastShown = key
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:SetScript("OnEvent", OnTarget)
