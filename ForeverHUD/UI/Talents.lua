-- ForeverHUD - UI\Talents.lua
-- Ventana de talentos propia, al estilo DragonUI: los 3 árboles juntos, con
-- el fondo de cada rama, vista previa (clic izquierdo suma, derecho resta) y
-- un botón Aplicar. Usa la vista previa del propio juego (AddPreviewTalentPoints
-- y LearnPreviewTalents), así que valida igual que Blizzard.
-- Glifos y talentos de mascota siguen en la ventana de Blizzard (botones abajo).
-- Idea y uso de la API tomados de DragonUI (MIT, NeticSoul); el código es propio.

local H = ForeverHUD
local S = H.Skin
local F = {}
H:RegisterFeature("talents", F)

local floor, format, max, min, ipairs, select = math.floor, string.format, math.max, math.min, ipairs, select

H.defaults.talents = { enabled = false }  -- v1.29.0: talentos de Blizzard
local function DB() return H.db.talents end

local ICON, COL, ROW = 32, 46, 42
local RING = "Interface\\AddOns\\ForeverHUD\\Media\\Ring"
local RING_BG = "Interface\\AddOns\\ForeverHUD\\Media\\RingBg"
local TREE_W = 4 * COL + 18
local TIERS = 11
local HEAD, FOOT = 72, 48
local W = 3 * TREE_W + 2 * 10 + 40
local Ht = HEAD + TIERS * ROW + FOOT + 10

local win, trees, footer
local viewGroup
local mode = "talents"   -- talents | glyphs
local glyphs
local allowBlizz = false

local function Active() return GetActiveTalentGroup and GetActiveTalentGroup(false, false) or 1 end
local function Groups() return GetNumTalentGroups and GetNumTalentGroups(false, false) or 1 end
local function Editable() return viewGroup == Active() end
local function Unspent()
    local u = GetUnspentTalentPoints and GetUnspentTalentPoints(false, false, viewGroup) or (UnitCharacterPoints("player") or 0)
    local staged = (Editable() and GetGroupPreviewTalentPointsSpent) and (GetGroupPreviewTalentPointsSpent(false, viewGroup) or 0) or 0
    return (u or 0) - staged, staged
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function Line(parent)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(H.FLAT)
    return t
end

local function NewNode(tree, idx)
    local b = CreateFrame("Button", nil, tree.canvas)
    b:SetWidth(ICON)
    b:SetHeight(ICON)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(H.FLAT)
    bg:SetVertexColor(0, 0, 0, 0.8)
    bg:SetPoint("TOPLEFT", -1, 1)
    bg:SetPoint("BOTTOMRIGHT", 1, -1)
    b.border = CreateFrame("Frame", nil, b)
    b.border:SetPoint("TOPLEFT", -4, 4)
    b.border:SetPoint("BOTTOMRIGHT", 4, -4)
    b.border:SetFrameLevel(b:GetFrameLevel() + 1)
    b.border:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(H.FLAT)
    hl:SetVertexColor(1, 1, 1, 0.15)
    hl:SetAllPoints(b)
    local box = CreateFrame("Frame", nil, b)
    box:SetFrameLevel(b:GetFrameLevel() + 2)
    box:SetWidth(26)
    box:SetHeight(13)
    box:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 7, -6)
    box:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    box:SetBackdropColor(0, 0, 0, 0.9)
    b.rankBox = box
    b.rank = box:CreateFontString(nil, "OVERLAY")
    b.rank:SetFont(H.FONT, 9, "OUTLINE")
    b.rank:SetPoint("CENTER", box, "CENTER", 0, 0)
    b.tab, b.index = tree.tab, idx
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetTalent(self.tab, self.index, false, false, viewGroup, Editable())
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self, button)
        if IsModifiedClick and IsModifiedClick("CHATLINK") and GetTalentLink then
            local link = GetTalentLink(self.tab, self.index, false, false, viewGroup)
            if link then ChatEdit_InsertLink(link) end
            return
        end
        if not Editable() then return end
        local d = (button == "LeftButton") and 1 or -1
        if AddPreviewTalentPoints then
            AddPreviewTalentPoints(self.tab, self.index, d, false, viewGroup)
            PlaySound(d > 0 and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        elseif d > 0 then
            LearnTalent(self.tab, self.index)
        end
        F:Update()
        if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
    end)
    return b
end

local function BuildTree(tab)
    local t = { tab = tab, nodes = {}, lines = {} }
    local f = CreateFrame("Frame", nil, win)
    f:SetWidth(TREE_W)
    f:SetHeight(TIERS * ROW + HEAD - 26)
    f:SetPoint("TOPLEFT", win, "TOPLEFT", 20 + (tab - 1) * (TREE_W + 10), -32)
    t.frame = f
    -- fondo de la rama (las 4 piezas del arte de Blizzard)
    local bgW, bgH = TREE_W, TIERS * ROW + 34
    local parts = {}
    for i, p in ipairs({ { "TopLeft", 0, 0, 256, 256 }, { "TopRight", 256, 0, 64, 256 },
        { "BottomLeft", 0, 256, 256, 128 }, { "BottomRight", 256, 256, 64, 128 } }) do
        local tx = f:CreateTexture(nil, "BACKGROUND")
        tx:SetPoint("TOPLEFT", f, "TOPLEFT", p[2] / 320 * bgW, -(34 + p[3] / 384 * bgH) + 34)
        tx:SetWidth(p[4] / 320 * bgW)
        tx:SetHeight(p[5] / 384 * bgH)
        tx:SetAlpha(0.55)
        parts[p[1]] = tx
    end
    t.bg = parts
    local edge = S.Thin(f, 0, 0)
    edge:SetBackdropColor(0, 0, 0, 0.25)
    -- encabezado: ícono, nombre y puntos
    local head = CreateFrame("Frame", nil, f)
    head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    head:SetHeight(30)
    head:SetBackdrop({ bgFile = H.FLAT })
    head:SetBackdropColor(0, 0, 0, 0.6)
    t.headIcon = head:CreateTexture(nil, "ARTWORK")
    t.headIcon:SetWidth(22)
    t.headIcon:SetHeight(22)
    t.headIcon:SetPoint("LEFT", head, "LEFT", 6, 0)
    t.headIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t.name = head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t.name:SetPoint("LEFT", t.headIcon, "RIGHT", 6, 0)
    t.points = head:CreateFontString(nil, "OVERLAY")
    t.points:SetFont(H.FONT, 14, "OUTLINE")
    t.points:SetPoint("RIGHT", head, "RIGHT", -8, 0)
    t.canvas = CreateFrame("Frame", nil, f)
    t.canvas:SetPoint("TOPLEFT", f, "TOPLEFT", 9 + (COL - ICON) / 2, -40)
    t.canvas:SetWidth(4 * COL)
    t.canvas:SetHeight(TIERS * ROW)
    return t
end

---------------------------------------------------------------------------
-- Glifos: 3 sublimes y 3 menores en la misma ventana
---------------------------------------------------------------------------
local GLYPH_LVL = { 15, 15, 50, 30, 70, 80 }   -- nivel en que se abre cada hueco

local function NewSocket(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(size)
    b:SetHeight(size)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(RING_BG)
    bg:SetVertexColor(0, 0, 0, 0.85)
    bg:SetAllPoints(b)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", size * 0.1, -size * 0.1)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -size * 0.1, size * 0.1)
    b.ring = b:CreateTexture(nil, "OVERLAY")
    b.ring:SetTexture(RING)
    b.ring:SetAllPoints(b)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(RING)
    hl:SetAllPoints(b)
    hl:SetBlendMode("ADD")
    hl:SetVertexColor(1, 1, 1, 0.5)
    b.name = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.name:SetPoint("TOP", b, "BOTTOM", 0, -6)
    b.name:SetWidth(170)
    b.desc = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.desc:SetPoint("TOP", b.name, "BOTTOM", 0, -3)
    b.desc:SetWidth(170)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetGlyph then GameTooltip:SetGlyph(self.id, viewGroup) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self, button)
        if not Editable() then return end
        if SpellIsTargeting and SpellIsTargeting() then
            if PlaceGlyphInSocket then PlaceGlyphInSocket(self.id) end
        elseif button == "RightButton" and IsShiftKeyDown() and self.spell and RemoveGlyphFromSocket then
            StaticPopupDialogs["FOREVERHUD_GLYPH"] = StaticPopupDialogs["FOREVERHUD_GLYPH"] or {
                text = "¿Sacar el glifo %s?", button1 = YES or "Sí", button2 = NO or "No",
                OnAccept = function(_, id) RemoveGlyphFromSocket(id) end,
                timeout = 0, whileDead = 1, hideOnEscape = 1,
            }
            local d = StaticPopup_Show("FOREVERHUD_GLYPH", self.name:GetText() or "")
            if d then d.data = self.id end
        end
    end)
    return b
end

local function BuildGlyphs()
    if glyphs then return end
    glyphs = CreateFrame("Frame", nil, win)
    glyphs:SetPoint("TOPLEFT", win, "TOPLEFT", 20, -32)
    glyphs:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, FOOT + 6)
    local edge = S.Thin(glyphs, 0, 0)
    edge:SetBackdropColor(0, 0, 0, 0.35)
    local function Head(text, y)
        local h = glyphs:CreateFontString(nil, "OVERLAY")
        h:SetFont(H.FONT, 16, "OUTLINE")
        h:SetTextColor(1, 0.82, 0.3)
        h:SetPoint("TOP", glyphs, "TOP", 0, y)
        h:SetText(text)
    end
    Head("Glifos sublimes", -18)
    Head("Glifos menores", -330)
    glyphs.sockets = {}
    local major, minor = 0, 0
    for i = 1, 6 do
        local _, kind = GetGlyphSocketInfo and GetGlyphSocketInfo(i)
        local isMajor = (kind == 1) or (kind == nil and (i == 1 or i == 4 or i == 6))
        local b
        if isMajor then
            major = major + 1
            b = NewSocket(glyphs, 84)
            b:SetPoint("TOP", glyphs, "TOP", (major - 2) * 200, -54)
        else
            minor = minor + 1
            b = NewSocket(glyphs, 64)
            b:SetPoint("TOP", glyphs, "TOP", (minor - 2) * 200, -364)
        end
        b.id = i
        glyphs.sockets[i] = b
    end
    local hint = glyphs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOM", glyphs, "BOTTOM", 0, 10)
    hint:SetText("Clic derecho sobre un glifo de la mochila y después clic en un hueco. Mayús + clic derecho saca el glifo.")
end

local function UpdateGlyphs()
    BuildGlyphs()
    local lvl = UnitLevel("player") or 80
    for i, b in ipairs(glyphs.sockets) do
        local on, kind, spell, icon = GetGlyphSocketInfo(i, viewGroup)
        b.spell = on and spell or nil
        local c = (kind == 2) and { 0.45, 0.7, 1 } or { 1, 0.82, 0.3 }
        b.ring:SetVertexColor(c[1], c[2], c[3], on and 1 or 0.4)
        if not on then
            b.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
            b.icon:SetVertexColor(0.3, 0.3, 0.3)
            b.name:SetText("|cff808080Bloqueado|r")
            b.desc:SetText(format("Se abre en el nivel %d", GLYPH_LVL[i] or 80))
        elseif spell then
            local name, _, ic = GetSpellInfo(spell)
            b.icon:SetVertexColor(1, 1, 1)
            if SetPortraitToTexture and (icon or ic) then
                SetPortraitToTexture(b.icon, ic or icon)
            else
                b.icon:SetTexture(ic or icon)
            end
            b.name:SetText(name or "")
            b.desc:SetText("")
        else
            b.icon:SetTexture(nil)
            b.name:SetText("|cff808080Vacío|r")
            b.desc:SetText(kind == 2 and "Glifo menor" or "Glifo sublime")
        end
    end
end

local function Build()
    if win then return end
    win = CreateFrame("Frame", "ForeverHUDTalentsFrame", UIParent)
    win:SetWidth(W)
    win:SetHeight(Ht)
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:Hide()
    tinsert(UISpecialFrames, "ForeverHUDTalentsFrame")
    S:Panel(win, 0, 0, 0, 0)
    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", win, "TOP", 0, -12)
    win.title = title
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -2, -2)
    S:Close(close)

    trees = {}
    for tab = 1, 3 do trees[tab] = BuildTree(tab) end

    -- pie: puntos, grupo de talentos, Reiniciar / Aplicar, glifos y Blizzard
    footer = CreateFrame("Frame", nil, win)
    footer:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 12)
    footer:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -14, 12)
    footer:SetHeight(28)
    footer.points = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    footer.points:SetPoint("LEFT", footer, "LEFT", 6, 0)
    local function Btn(text, w, fn)
        local b = CreateFrame("Button", nil, footer, "UIPanelButtonTemplate")
        b:SetWidth(w)
        b:SetHeight(22)
        b:SetText(text)
        b:SetScript("OnClick", fn)
        S:Button(b)
        return b
    end
    footer.apply = Btn("Aplicar", 90, function()
        if not LearnPreviewTalents then return end
        local _, staged = Unspent()
        if staged <= 0 then return end
        StaticPopupDialogs["FOREVERHUD_TALENTS"] = StaticPopupDialogs["FOREVERHUD_TALENTS"] or {
            text = "¿Aprender los talentos elegidos?", button1 = YES or "Sí", button2 = NO or "No",
            OnAccept = function() LearnPreviewTalents(false); PlaySound("igQuestListComplete") end,
            timeout = 0, whileDead = 1, hideOnEscape = 1,
        }
        StaticPopup_Show("FOREVERHUD_TALENTS")
    end)
    footer.apply:SetPoint("RIGHT", footer, "RIGHT", 0, 0)
    footer.reset = Btn("Reiniciar", 90, function()
        if ResetGroupPreviewTalentPoints then ResetGroupPreviewTalentPoints(false, viewGroup) end
        F:Update()
    end)
    footer.reset:SetPoint("RIGHT", footer.apply, "LEFT", -6, 0)
    footer.glyphs = Btn("Glifos", 90, function()
        mode = (mode == "glyphs") and "talents" or "glyphs"
        PlaySound("igCharacterInfoTab")
        F:Update()
    end)
    -- talentos de mascota: solo cazadores (van en la ventana de Blizzard)
    local _, cls = UnitClass("player")
    if cls == "HUNTER" then
        footer.pet = Btn("Mascota", 80, function() F:OpenBlizzard("pet") end)
    end

    -- grupos (talentos principales / secundarios): pestañas debajo de la ventana
    win.groupBtns = {}
    for g = 1, 2 do
        local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        b:SetWidth(110)
        b:SetHeight(24)
        b:SetText(g == 1 and "Principales" or "Secundarios")
        b:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 16 + (g - 1) * 114, 2)
        b:SetScript("OnClick", function()
            viewGroup = g
            F:Update()
        end)
        S:Button(b)
        win.groupBtns[g] = b
    end
    win.activate = CreateFrame("Button", nil, footer, "UIPanelButtonTemplate")
    win.activate:SetWidth(150)
    win.activate:SetHeight(22)
    win.activate:SetText("Activar estos talentos")
    win.activate:SetScript("OnClick", function()
        if SetActiveTalentGroup then pcall(SetActiveTalentGroup, viewGroup) end
    end)
    S:Button(win.activate)

    win:SetScript("OnShow", function()
        PlaySound("TalentScreenOpen")
        F:Update()
    end)
    win:SetScript("OnHide", function() PlaySound("TalentScreenClose") end)
end

---------------------------------------------------------------------------
-- Pintar
---------------------------------------------------------------------------
local function Prereqs(...)
    local out = {}
    for k = 1, select("#", ...), 3 do
        local tier, col = select(k, ...)
        if tier and col then out[#out + 1] = { tier, col } end
    end
    return out
end

local function NodePos(tier, col) return (col - 1) * COL, -(tier - 1) * ROW end

local function DrawLink(t, n, from, to, on)
    local x1, y1 = NodePos(from[1], from[2])
    local x2, y2 = NodePos(to[1], to[2])
    local cx1, cy1 = x1 + ICON / 2, y1 - ICON / 2
    local cx2, cy2 = x2 + ICON / 2, y2 - ICON / 2
    local function Seg(ax, ay, bx, by)
        n = n + 1
        local l = t.lines[n]
        if not l then l = Line(t.canvas); t.lines[n] = l end
        l:ClearAllPoints()
        local x, y = min(ax, bx), max(ay, by)
        l:SetPoint("TOPLEFT", t.canvas, "TOPLEFT", x - 2, y + 2)
        l:SetWidth(max(4, math.abs(bx - ax) + 4))
        l:SetHeight(max(4, math.abs(by - ay) + 4))
        if on then l:SetVertexColor(1, 0.82, 0.3, 0.9) else l:SetVertexColor(0.45, 0.45, 0.45, 0.7) end
        l:Show()
    end
    if from[1] == to[1] then
        Seg(cx1, cy1, cx2, cy2)
    elseif from[2] == to[2] then
        Seg(cx1, cy1, cx2, cy2)
    else
        Seg(cx1, cy1, cx2, cy1)
        Seg(cx2, cy1, cx2, cy2)
    end
    return n
end

function F:Update()
    if not win or not win:IsShown() then return end
    viewGroup = viewGroup or Active()
    if viewGroup > Groups() then viewGroup = 1 end
    local edit = Editable()
    local free, staged = Unspent()
    local perTier = tonumber(PLAYER_TALENTS_PER_TIER) or 5
    win.title:SetText((viewGroup == 1 and "Talentos principales" or "Talentos secundarios") ..
        (edit and "  |cff40ff40(activos)|r" or "  |cff999999(solo ver)|r"))
    for g, b in ipairs(win.groupBtns) do
        if g > Groups() then b:Hide() else b:Show() end
        b.fhudSelected = (g == viewGroup)
        if b.fhudPanel then S.Lit(b.fhudPanel, false, g == viewGroup) end
    end
    if Groups() > 1 and not edit then win.activate:Show() else win.activate:Hide() end
    -- pie, de derecha a izquierda: Aplicar, Reiniciar, [Activar], Glifos, [Mascota]
    local prev = footer.reset
    if mode == "glyphs" then footer.apply:Hide(); footer.reset:Hide(); prev = nil else footer.apply:Show(); footer.reset:Show() end
    local chain = { win.activate, footer.glyphs, footer.pet }
    for _, b in ipairs(chain) do
        if b and b:IsShown() then
            b:ClearAllPoints()
            if prev then b:SetPoint("RIGHT", prev, "LEFT", -6, 0) else b:SetPoint("RIGHT", footer, "RIGHT", 0, 0) end
            prev = b
        end
    end
    footer.glyphs:SetText(mode == "glyphs" and "Talentos" or "Glifos")
    if mode == "glyphs" then
        for tab = 1, 3 do trees[tab].frame:Hide() end
        UpdateGlyphs()
        glyphs:Show()
        footer.points:SetText("")
        win.title:SetText((viewGroup == 1 and "Glifos principales" or "Glifos secundarios") ..
            (edit and "  |cff40ff40(activos)|r" or "  |cff999999(solo ver)|r"))
        return
    end
    if glyphs then glyphs:Hide() end

    local numTabs = GetNumTalentTabs(false, false) or 3
    for tab = 1, 3 do
        local t = trees[tab]
        if tab > numTabs then t.frame:Hide() else
            t.frame:Show()
            local name, icon, spent, bgFile, prevSpent = GetTalentTabInfo(tab, false, false, viewGroup)
            local points = (spent or 0) + (edit and (prevSpent or 0) or 0)
            t.name:SetText(name or "")
            t.headIcon:SetTexture(icon)
            t.points:SetText((edit and (prevSpent or 0) > 0) and format("|cff40ff40%d|r", points) or tostring(points))
            if bgFile then
                local base = "Interface\\TalentFrame\\" .. bgFile .. "-"
                for k, tx in pairs(t.bg) do tx:SetTexture(base .. k) end
            end
            local cells = {}
            local count = GetNumTalents(tab, false, false) or 0
            for i = 1, count do
                local nm, ic, tier, col, rank, maxRank, _, met, pRank, pMet = GetTalentInfo(tab, i, false, false, viewGroup)
                local b = t.nodes[i]
                if not b then b = NewNode(t, i); t.nodes[i] = b end
                if nm and tier then
                    local shown = (edit and pRank) or rank or 0
                    local ok = (edit and pMet ~= nil) and pMet or met
                    local open = (tier - 1) * perTier <= points
                    local x, y = NodePos(tier, col)
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", t.canvas, "TOPLEFT", x, y)
                    b.icon:SetTexture(ic)
                    local can = edit and open and ok and free > 0 and shown < maxRank
                    local r, g, bl
                    if shown >= maxRank then r, g, bl = 1, 0.82, 0.25
                    elseif shown > 0 or can then r, g, bl = 0.25, 1, 0.3
                    else r, g, bl = 0.4, 0.4, 0.4 end
                    b.border:SetBackdropBorderColor(r, g, bl, 1)
                    b.icon:SetDesaturated((shown == 0 and not can) and true or false)
                    b.icon:SetAlpha((shown == 0 and not can) and 0.55 or 1)
                    local col2 = (edit and pRank and rank and pRank > rank) and "|cff40ff40" or ""
                    b.rank:SetText(col2 .. shown .. "/" .. maxRank)
                    b.rank:SetTextColor(r, g, bl)
                    if shown == 0 and not can then b.rankBox:Hide() else b.rankBox:Show() end
                    b:Show()
                    cells[tier * 8 + col] = { rank = shown, max = maxRank }
                    b.prereq = Prereqs(GetTalentPrereqs(tab, i, false, false, viewGroup))
                    b.tier, b.col = tier, col
                else
                    b:Hide()
                end
            end
            for i = count + 1, #t.nodes do t.nodes[i]:Hide() end
            -- líneas de requisitos
            local n = 0
            for i = 1, count do
                local b = t.nodes[i]
                if b:IsShown() and b.prereq then
                    for _, pr in ipairs(b.prereq) do
                        local src = cells[pr[1] * 8 + pr[2]]
                        n = DrawLink(t, n, pr, { b.tier, b.col }, src and src.rank >= src.max)
                    end
                end
            end
            for i = n + 1, #t.lines do t.lines[i]:Hide() end
        end
    end
    footer.points:SetText(format("Puntos sin usar: |cffffd100%d|r%s", free,
        staged > 0 and format("   |cff40ff40(%d por aplicar)|r", staged) or ""))
    if edit and staged > 0 then footer.apply:Enable(); footer.reset:Enable() else footer.apply:Disable(); footer.reset:Disable() end
end

---------------------------------------------------------------------------
-- Abrir / cerrar y la ventana de Blizzard
---------------------------------------------------------------------------
function F:Toggle()
    Build()
    if win:IsShown() then win:Hide() else
        win:SetScale((H.db.skins and H.db.skins.scale) or 1)
        win:Show()
    end
end

function F:OpenBlizzard(what)
    allowBlizz = true
    if win then win:Hide() end
    if not PlayerTalentFrame and TalentFrame_LoadUI then TalentFrame_LoadUI() end
    if PlayerTalentFrame then
        if not PlayerTalentFrame:IsShown() then ShowUIPanel(PlayerTalentFrame) end
        if what == "glyphs" and GLYPH_TALENT_TAB then
            local tab = _G["PlayerTalentFrameTab" .. GLYPH_TALENT_TAB]
            if tab then tab:Click() end
        elseif what == "pet" then
            for i = 1, 4 do
                local tab = _G["PlayerTalentFrameTab" .. i]
                local t = tab and tab:IsShown() and tab:GetText()
                if t and (t == (TALENT_SPEC_PET_PRIMARY or "") or t:find(PET or "Mascota") or t:find("Mascota")) then
                    tab:Click()
                    break
                end
            end
        end
    end
end

local function Redirect()
    H:After(0, function()
        local f = PlayerTalentFrame
        if not f or not f:IsShown() or allowBlizz or not DB().enabled then return end
        local tab = PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(f)
        if f.pet then return end
        HideUIPanel(f)
        Build()
        mode = (GLYPH_TALENT_TAB and tab == GLYPH_TALENT_TAB) and "glyphs" or "talents"
        if not win:IsShown() then F:Toggle() else F:Update() end
    end)
end

local hooked
local function HookBlizzard()
    if hooked or not PlayerTalentFrame then return end
    hooked = true
    PlayerTalentFrame:HookScript("OnShow", Redirect)
    PlayerTalentFrame:HookScript("OnHide", function() allowBlizz = false end)
end

function F:Create()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
        "PREVIEW_TALENT_POINTS_CHANGED", "ADDON_LOADED", "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED",
        "USE_GLYPH" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, e, name)
        if e == "ADDON_LOADED" then
            if name == "Blizzard_TalentUI" then HookBlizzard() end
            return
        end
        if e == "ACTIVE_TALENT_GROUP_CHANGED" then viewGroup = Active() end
        if e == "USE_GLYPH" and DB().enabled then
            Build()
            mode, viewGroup = "glyphs", Active()
            if not win:IsShown() then F:Toggle() end
        end
        F:Update()
    end)
    if IsAddOnLoaded("Blizzard_TalentUI") then HookBlizzard() end
    H.commands["talentos"] = function() mode = "talents"; F:Toggle() end
    H.commands["glifos"] = function()
        Build()
        mode = "glyphs"
        if win:IsShown() then F:Update() else F:Toggle() end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud glifos         - tus glifos (en la ventana de talentos)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud talentos       - ventana de talentos con los 3 árboles"
end

function F:Refresh() end

function F:ConfigPages()
    return { { key = "talents", title = "Talentos", section = "ui", short = "Talentos", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Talentos (tecla N)")
        y = y - 24
        C:Check(p, 0, y, "Ventana propia con los 3 árboles juntos", function() return DB().enabled end, function(v)
            DB().enabled = v
        end, "Clic izquierdo suma un punto, derecho lo saca; Aplicar los aprende. Glifos y mascota abren la de Blizzard.")
        y = y - 30
        C:Button(p, 20, y, 160, "Abrir talentos", function() F:Toggle() end)
    end } }
end

---------------------------------------------------------------------------
-- Plegado de las columnas laterales (personaje y talentos), v1.32.0.
-- Vive acá y no en un archivo aparte porque WoW solo lee archivos nuevos del
-- .toc al reiniciar el juego (con /reload no los carga).
-- Abierta: un "«" dorado arriba a la derecha de la columna la pliega.
-- Plegada: queda una barrita fina con el marco de Blizzard pegada a la
-- ventana, con "»" y el nombre en letras apiladas; clic en la barrita la abre.
---------------------------------------------------------------------------
do

local BAR_W, BAR_TOP = 24, -50
H.FOLD_BAR_W = BAR_W
H.FOLD_BAR_TOP = BAR_TOP

local BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

-- "«" arriba a la derecha de una columna abierta
function H:FoldButton(side, tip, onClick)
    local b = CreateFrame("Button", nil, side)
    b:SetWidth(20)
    b:SetHeight(18)
    b:SetPoint("TOPRIGHT", side, "TOPRIGHT", -12, -8)
    b:SetFrameLevel(side:GetFrameLevel() + 10)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("CENTER", b, "CENTER", 0, 1)
    t:SetText("«")
    b.text = t
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.text:SetTextColor(1, 0.82, 0)
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function()
        PlaySound("igMainMenuOptionCheckBoxOn")
        onClick()
    end)
    return b
end

-- Barrita de la columna plegada
function H:FoldBar(parent, window, label, tip, onClick)
    local bar = CreateFrame("Button", nil, parent)
    bar:SetWidth(BAR_W)
    bar:SetPoint("TOPLEFT", window, "TOPRIGHT", -36, BAR_TOP)
    bar:SetBackdrop(BACKDROP)
    bar:SetBackdropColor(1, 1, 1, 1)
    bar:SetFrameStrata("HIGH")
    bar:SetFrameLevel(40)

    local arrow = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    arrow:SetPoint("TOP", bar, "TOP", 0, -7)
    arrow:SetText("»")
    bar.arrow = arrow

    -- nombre en letras apiladas (en 3.3.5 el texto no se puede girar)
    local up = string.upper and label:upper() or label
    up = up:gsub("á", "Á"):gsub("é", "É"):gsub("í", "Í"):gsub("ó", "Ó"):gsub("ú", "Ú")
    local letters = {}
    for ch in up:gmatch("[%z\1-\127\194-\244][\128-\191]*") do letters[#letters + 1] = ch end
    local txt = bar:CreateFontString(nil, "OVERLAY")
    txt:SetFont(H.FONT, 9)
    txt:SetTextColor(1, 0.82, 0)
    txt:SetPoint("TOP", arrow, "BOTTOM", 0, -4)
    txt:SetJustifyH("CENTER")
    txt:SetSpacing(1)
    txt:SetText(table.concat(letters, "\n"))
    bar.label = txt
    -- alto justo para el texto (no todo el alto de la ventana)
    local h = txt:GetStringHeight()
    if not h or h < 10 then h = #letters * 10 end
    bar:SetHeight(h + 34)

    local hl = bar:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(H.FLAT)
    hl:SetVertexColor(1, 0.82, 0, 0.08)
    hl:SetPoint("TOPLEFT", 4, -4)
    hl:SetPoint("BOTTOMRIGHT", -4, 4)

    bar:SetScript("OnEnter", function(self)
        self.arrow:SetTextColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function(self)
        self.arrow:SetTextColor(1, 0.82, 0)
        GameTooltip:Hide()
    end)
    bar:SetScript("OnClick", function()
        PlaySound("igMainMenuOptionCheckBoxOn")
        onClick()
    end)
    bar:Hide()
    return bar
end
end
