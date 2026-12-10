-- ForeverHUD - UI\TalentSide.lua
-- Etapa 9.5b (v1.31.0): la ventana de talentos de Blizzard queda igual y a la
-- derecha se suma una columna plegable con el marco de Blizzard (como la del
-- panel de personaje):
--   * Specs: los puntos de cada spec por rama, cuál está activa y un botón
--     para cambiar a la otra.
--   * Glifos de la spec activa: mayores y menores, en rojo los huecos vacíos.
--     Con el mouse encima, el tooltip del glifo.
--   * Builds guardadas por clase: "Guardar build actual" y, con clic en una,
--     se carga en la vista previa del juego (hay que tener los puntos libres y
--     confirmar con el botón Aprender de Blizzard). Clic derecho la borra.
-- Las pestañas de spec de Blizzard (al costado derecho) se corren al borde
-- de la columna para que no queden tapadas.

local H = ForeverHUD
local F = {}
H:RegisterFeature("talentside", F)

local floor, format, ipairs, select, tinsert, tremove = math.floor, string.format, ipairs, select, table.insert, table.remove

H.defaults.talentside = {
    enabled = true,     -- columna a la derecha de la ventana de talentos
    collapsed = false,  -- plegada
    builds = {},        -- [CLASE] = { { name = "...", ranks = "0532...-...-..." }, ... }
}
local function DB() return H.db.talentside end

local _, CLASS = UnitClass("player")
local SIDE_W, ROW, HEAD_STEP, GAP = 214, 14, 20, 6
local MAX_BUILDS = 6

local side, toggle, heads = nil, nil, {}
local specRows, glyphRows, buildRows = {}, {}, {}
local saveBtn, hint

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
local function NumGroups() return (GetNumTalentGroups and GetNumTalentGroups()) or 1 end
local function ActiveGroup() return (GetActiveTalentGroup and GetActiveTalentGroup()) or 1 end

-- Nombre de la spec (rama con más puntos) y "14 / 57 / 0"
local function SpecInfo(group)
    local best, bestName, pts = -1, nil, {}
    for tab = 1, (GetNumTalentTabs() or 3) do
        local name, _, spent = GetTalentTabInfo(tab, false, false, group)
        spent = spent or 0
        pts[tab] = spent
        if spent > best then best, bestName = spent, name end
    end
    if best <= 0 then bestName = "Sin talentos" end
    return bestName or "?", table.concat(pts, " / ")
end

local function CurrentRanks(group)
    local parts = {}
    for tab = 1, (GetNumTalentTabs() or 3) do
        local s = {}
        for i = 1, (GetNumTalents(tab, false, false) or 0) do
            local rank = select(5, GetTalentInfo(tab, i, false, false, group)) or 0
            s[#s + 1] = tostring(rank)
        end
        parts[#parts + 1] = table.concat(s)
    end
    return table.concat(parts, "-")
end

local function ParseRanks(str)
    local t, tab = {}, 0
    for part in (str .. "-"):gmatch("([^%-]*)%-") do
        tab = tab + 1
        t[tab] = {}
        for i = 1, #part do t[tab][i] = tonumber(part:sub(i, i)) or 0 end
    end
    return t
end

local function BuildSummary(str)
    local t, pts = ParseRanks(str), {}
    for tab = 1, #t do
        local n = 0
        for _, r in ipairs(t[tab]) do n = n + r end
        pts[tab] = n
    end
    return table.concat(pts, " / ")
end

local function Builds()
    local b = DB().builds
    b[CLASS] = b[CLASS] or {}
    return b[CLASS]
end

-- Carga una build en la vista previa del juego (no aprende nada sola)
local function LoadBuild(build)
    local group = ActiveGroup()
    local free = GetUnspentTalentPoints and GetUnspentTalentPoints(false, false, group) or 0
    if free <= 0 then
        H:Print("no tenés puntos de talento libres. Reseteá los talentos con un instructor y volvé a cargar la build.")
        return
    end
    if not GetCVarBool("previewTalents") then
        SetCVar("previewTalents", "1")
        H:Print("activé la vista previa de talentos del juego para poder cargar la build.")
    end
    if ResetGroupPreviewTalentPoints then pcall(ResetGroupPreviewTalentPoints, false, group) end
    local want = ParseRanks(build.ranks)
    -- Varias pasadas por si algún talento depende de otro todavía no cargado
    for _ = 1, 6 do
        local progress = false
        for tab = 1, #want do
            local list = {}
            for i = 1, (GetNumTalents(tab, false, false) or 0) do
                local _, _, tier, column = GetTalentInfo(tab, i, false, false, group)
                list[#list + 1] = { i = i, tier = tier or 0, column = column or 0 }
            end
            table.sort(list, function(a, b)
                if a.tier ~= b.tier then return a.tier < b.tier end
                return a.column < b.column
            end)
            for _, e in ipairs(list) do
                local target = want[tab][e.i] or 0
                local preview = select(9, GetTalentInfo(tab, e.i, false, false, group)) or 0
                if target > preview then
                    local ok = pcall(AddPreviewTalentPoints, tab, e.i, target - preview, false, group)
                    local now = select(9, GetTalentInfo(tab, e.i, false, false, group)) or 0
                    if ok and now > preview then progress = true end
                end
            end
        end
        if not progress then break end
    end
    H:Print(format("build \"%s\" cargada en la vista previa. Revisala y confirmá con el botón Aprender.", build.name))
end

---------------------------------------------------------------------------
-- Columna
---------------------------------------------------------------------------
local function MakeHead(text)
    local h = CreateFrame("Frame", nil, side)
    h:SetHeight(18)
    local bg = h:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(H.FLAT)
    bg:SetAllPoints(h)
    bg:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 0.22, 1, 0.82, 0, 0)
    local t = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("LEFT", h, "LEFT", 6, 0)
    t:SetText(text)
    return h
end

local function MakeRow()
    local r = CreateFrame("Button", nil, side)
    r:SetHeight(ROW)
    r.left = r:CreateFontString(nil, "OVERLAY")
    r.left:SetFont(H.FONT, 11)
    r.left:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.left:SetJustifyH("LEFT")
    r.right = r:CreateFontString(nil, "OVERLAY")
    r.right:SetFont(H.FONT, 11)
    r.right:SetPoint("RIGHT", r, "RIGHT", 0, 0)
    r.right:SetJustifyH("RIGHT")
    r.left:SetPoint("RIGHT", r.right, "LEFT", -4, 0)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(H.FLAT)
    hl:SetVertexColor(1, 1, 1, 0.08)
    hl:SetPoint("TOPLEFT", -4, 0)
    hl:SetPoint("BOTTOMRIGHT", 4, 0)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
end

local function Place(frame, y, pad)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", side, "TOPLEFT", pad, y)
    frame:SetPoint("TOPRIGHT", side, "TOPRIGHT", -pad, y)
end

local MoveSpecTabs
local function Update()
    if not side or not side:IsShown() then return end
    if MoveSpecTabs then MoveSpecTabs(true) end
    local y, pad = -16, 14

    -- Specs
    Place(heads.spec, y, pad)
    y = y - HEAD_STEP
    local active, n = ActiveGroup(), NumGroups()
    for g = 1, 2 do
        local r = specRows[g]
        if g <= n then
            local name, pts = SpecInfo(g)
            r.group = g
            if g == active then
                r.left:SetText("|cffffd100" .. name .. "|r |cff1eff00(activa)|r")
            else
                r.left:SetText("|cffb0a690" .. name .. "|r")
            end
            r.right:SetText(pts)
            Place(r, y, pad + 4)
            r:Show()
            y = y - ROW
        else
            r:Hide()
        end
    end
    y = y - GAP

    -- Glifos (mayores primero)
    Place(heads.glyph, y, pad)
    y = y - HEAD_STEP
    local order = {}
    for socket = 1, (GetNumGlyphSockets and GetNumGlyphSockets() or 6) do
        local enabled, gtype, spellID = GetGlyphSocketInfo(socket, active)
        order[#order + 1] = { socket = socket, enabled = enabled, major = gtype == 1, spell = spellID }
    end
    table.sort(order, function(a, b)
        if a.major ~= b.major then return a.major end
        return a.socket < b.socket
    end)
    for k, gl in ipairs(order) do
        local r = glyphRows[k]
        if not r then r = MakeRow(); glyphRows[k] = r end
        r.socket, r.group = gl.socket, active
        local kind = gl.major and "Mayor" or "Menor"
        if not gl.enabled then
            r.left:SetText("|cff777777Bloqueado|r")
        elseif gl.spell then
            local name = GetSpellInfo(gl.spell) or "?"
            name = name:gsub("^Glifo de ", ""):gsub("^Glifo ", "")
            name = name:sub(1, 1):upper() .. name:sub(2)
            r.left:SetText("|cffffffff" .. name .. "|r")
        else
            r.left:SetText("|cffff5050Vacío|r")
        end
        r.right:SetText(gl.major and "|cffffd100" .. kind .. "|r" or "|cff9fb4c8" .. kind .. "|r")
        Place(r, y, pad + 4)
        r:Show()
        y = y - ROW
    end
    for k = #order + 1, #glyphRows do glyphRows[k]:Hide() end
    y = y - GAP

    -- Builds guardadas
    Place(heads.build, y, pad)
    y = y - HEAD_STEP
    local list = Builds()
    for k = 1, MAX_BUILDS do
        local r = buildRows[k]
        local b = list[k]
        if b then
            r.build, r.index = b, k
            r.left:SetText(b.name)
            r.left:SetTextColor(1, 1, 1)
            r.right:SetText("|cffb0a690" .. BuildSummary(b.ranks) .. "|r")
            Place(r, y, pad + 4)
            r:Show()
            y = y - ROW
        else
            r:Hide()
        end
    end
    if #list == 0 then
        hint:ClearAllPoints()
        hint:SetPoint("TOPLEFT", side, "TOPLEFT", pad + 4, y - 2)
        hint:SetPoint("TOPRIGHT", side, "TOPRIGHT", -(pad + 4), y - 2)
        hint:SetText("Sin builds guardadas.")
        hint:Show()
    else
        hint:Hide()
    end
end

local pending
local function Queue()
    if pending then return end
    pending = true
    H:After(0.15, function() pending = false; Update() end)
end

local function AskBuildName()
    StaticPopupDialogs["FOREVERHUD_BUILDNAME"] = StaticPopupDialogs["FOREVERHUD_BUILDNAME"] or {
        text = "Nombre de la build:",
        button1 = ACCEPT or "Aceptar", button2 = CANCEL or "Cancelar",
        hasEditBox = 1, maxLetters = 24, timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnShow = function(self)
            local eb = self.editBox or _G[self:GetName() .. "EditBox"]
            if eb then eb:SetText(SpecInfo(ActiveGroup())); eb:HighlightText() end
        end,
        OnAccept = function(self, data)
            local eb = self.editBox or _G[self:GetName() .. "EditBox"]
            local t = eb and eb:GetText() and eb:GetText():gsub("^%s+", ""):gsub("%s+$", "")
            if t and t ~= "" and data then data(t) end
        end,
        EditBoxOnEnterPressed = function(self)
            local parent = self:GetParent()
            local t = self:GetText():gsub("^%s+", ""):gsub("%s+$", "")
            if t ~= "" and parent.data then parent.data(t) end
            parent:Hide()
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    }
    StaticPopup_Show("FOREVERHUD_BUILDNAME", nil, nil, function(name)
        local list = Builds()
        local ranks = CurrentRanks(ActiveGroup())
        for _, b in ipairs(list) do
            if b.name == name then
                b.ranks = ranks
                H:Print("build \"" .. name .. "\" actualizada.")
                Update()
                return
            end
        end
        if #list >= MAX_BUILDS then
            H:Print(format("ya tenés %d builds guardadas; borrá una con clic derecho.", MAX_BUILDS))
            return
        end
        tinsert(list, { name = name, ranks = ranks })
        H:Print("build \"" .. name .. "\" guardada.")
        Update()
    end)
end

local function AskDelete(index)
    local b = Builds()[index]
    if not b then return end
    StaticPopupDialogs["FOREVERHUD_BUILDDEL"] = StaticPopupDialogs["FOREVERHUD_BUILDDEL"] or {
        text = "¿Borrar la build \"%s\"?",
        button1 = YES or "Sí", button2 = NO or "No",
        timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnAccept = function(_, data)
            local list = Builds()
            for k, x in ipairs(list) do
                if x == data then tremove(list, k); break end
            end
            Update()
        end,
    }
    StaticPopup_Show("FOREVERHUD_BUILDDEL", b.name, nil, b)
end

local function Build()
    if side or not PlayerTalentFrame then return end
    side = CreateFrame("Frame", "ForeverHUDTalentSide", PlayerTalentFrame)
    side:SetWidth(SIDE_W)
    side:SetPoint("TOPLEFT", PlayerTalentFrame, "TOPRIGHT", -36, -14)
    side:SetPoint("BOTTOMLEFT", PlayerTalentFrame, "BOTTOMRIGHT", -36, 78)
    side:EnableMouse(true)
    side:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    side:SetFrameStrata("HIGH")
    side:SetFrameLevel(40)

    heads.spec = MakeHead("Specs")
    heads.glyph = MakeHead("Glifos de la spec activa")
    heads.build = MakeHead("Builds guardadas")

    for g = 1, 2 do
        local r = MakeRow()
        r:SetScript("OnClick", function(self)
            if self.group and self.group ~= ActiveGroup() then
                if InCombatLockdown() then H:Print("no se puede cambiar de spec en combate."); return end
                SetActiveTalentGroup(self.group)
            end
        end)
        r:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.group == 1 and "Spec principal" or "Spec secundaria", 1, 0.82, 0)
            GameTooltip:AddLine("Puntos por rama, en el orden de las pestañas de abajo.", 1, 1, 1, true)
            if self.group ~= ActiveGroup() then
                GameTooltip:AddLine("Clic: cambiar a esta spec (tarda unos segundos, como el botón de Blizzard).", 0.6, 1, 0.6, true)
            end
            GameTooltip:Show()
        end)
        specRows[g] = r
    end

    -- filas de glifo: tooltip del juego
    for k = 1, 6 do
        local r = MakeRow()
        r:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if GameTooltip.SetGlyph then GameTooltip:SetGlyph(self.socket, self.group) end
            GameTooltip:AddLine("Los glifos se cambian en la pestaña Glifos.", 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        glyphRows[k] = r
    end

    for k = 1, MAX_BUILDS do
        local r = MakeRow()
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnClick", function(self, button)
            if button == "RightButton" then AskDelete(self.index) else LoadBuild(self.build) end
        end)
        r:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.build and self.build.name or "", 1, 0.82, 0)
            GameTooltip:AddLine("Puntos: " .. (self.build and BuildSummary(self.build.ranks) or ""), 1, 1, 1)
            GameTooltip:AddLine("Clic: cargarla en la vista previa (necesitás los puntos libres; se confirma con Aprender).", 0.6, 1, 0.6, true)
            GameTooltip:AddLine("Clic derecho: borrarla.", 1, 0.5, 0.5, true)
            GameTooltip:Show()
        end)
        buildRows[k] = r
    end

    hint = side:CreateFontString(nil, "OVERLAY")
    hint:SetFont(H.FONT, 11)
    hint:SetTextColor(0.6, 0.6, 0.6)
    hint:SetJustifyH("LEFT")

    saveBtn = CreateFrame("Button", nil, side, "UIPanelButtonTemplate")
    saveBtn:SetHeight(22)
    saveBtn:SetWidth(SIDE_W - 50)
    saveBtn:SetPoint("BOTTOM", side, "BOTTOM", 0, 16)
    saveBtn:SetText("Guardar build actual")
    saveBtn:SetScript("OnClick", AskBuildName)
    saveBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Guardar build actual", 1, 0.82, 0)
        GameTooltip:AddLine("Guarda los talentos de tu spec activa con un nombre. Si el nombre ya existe, la actualiza.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    saveBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    side:SetScript("OnShow", function(self) self:SetFrameStrata("HIGH"); Update() end)
end

---------------------------------------------------------------------------
-- Plegar, pestañas de spec y armado general
---------------------------------------------------------------------------
local Apply

-- Pestañas de spec de Blizzard (al costado): con la columna abierta se
-- corren a su borde y van arriba de ella; Blizzard a veces las vuelve a
-- ubicar, así que se reaplica después de cada actualización.
local specShown = false
local moving = false
local function FirstSpecTab()
    for i = 1, 4 do
        local t = _G["PlayerSpecTab" .. i]
        if t and t:IsShown() then return t end
    end
    return PlayerSpecTab1
end

-- Blizzard ubica la primera pestaña visible contra el borde de la ventana cada
-- vez que actualiza las specs: con la columna abierta se la pasa al borde de
-- la columna.
local function Follow(tab)
    if moving or not specShown or not side or not side:IsShown() then return end
    moving = true
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", side, "TOPRIGHT", -6, -40)
    moving = false
end

local hookedTabs = {}
local function HookTabs()
    for i = 1, 4 do
        local t = _G["PlayerSpecTab" .. i]
        if t and not hookedTabs[t] then
            hookedTabs[t] = true
            hooksecurefunc(t, "SetPoint", function(self, _, rel)
                if moving then return end
                if rel == PlayerTalentFrame or rel == "PlayerTalentFrame" then
                    self.fhudHome = { self:GetPoint(1) }
                    Follow(self)
                end
            end)
        end
    end
end

MoveSpecTabs = function(shown)
    specShown = shown
    HookTabs()
    local tab = FirstSpecTab()
    if not tab then return end
    if not tab.fhudHome then
        local p, rel, rp, x, y = tab:GetPoint(1)
        if rel == PlayerTalentFrame then tab.fhudHome = { p, rel, rp, x, y } end
    end
    if shown then
        Follow(tab)
    elseif tab.fhudHome then
        moving = true
        tab:ClearAllPoints()
        tab:SetPoint(unpack(tab.fhudHome))
        moving = false
    end
    for i = 1, 4 do
        local t = _G["PlayerSpecTab" .. i]
        if t then
            t.fhudStrata = t.fhudStrata or t:GetFrameStrata()
            if shown then
                t:SetFrameStrata("HIGH")
                t:SetFrameLevel(90)
            else
                t:SetFrameStrata(t.fhudStrata)
            end
        end
    end
end

local function PaintToggle()
    if not toggle then return end
    -- abierta: botón de achicar; plegada: botón de agrandar (los del mapa)
    local base = DB().collapsed and "Interface\Buttons\UI-Panel-BiggerButton-" or "Interface\Buttons\UI-Panel-SmallerButton-"
    toggle:SetNormalTexture(base .. "Up")
    toggle:SetPushedTexture(base .. "Down")
    toggle:SetFrameStrata("HIGH")
    toggle:SetFrameLevel(100)
    toggle:Show()
end

-- Si algo falla al dibujarlo, se avisa una vez en el chat (los errores de Lua
-- están ocultos por defecto y así el botón quedaba invisible sin explicación)
local paintWarned
local function SafePaint()
    local ok, err = pcall(PaintToggle)
    if not ok and not paintWarned then
        paintWarned = true
        H:Print("|cffff4040error al dibujar el botón de plegar:|r " .. tostring(err))
    end
end

local function ToggleButton()
    if toggle or not PlayerTalentFrame then return toggle end
    -- Botón de Blizzard al lado de la X (el de achicar/agrandar del mapa)
    toggle = CreateFrame("Button", "ForeverHUDTalentSideToggle", PlayerTalentFrame)
    toggle:SetWidth(32)
    toggle:SetHeight(32)
    toggle:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    local close = PlayerTalentFrameCloseButton
    if close then
        toggle:SetPoint("RIGHT", close, "LEFT", 8, 0)
    else
        toggle:SetPoint("TOPRIGHT", PlayerTalentFrame, "TOPRIGHT", -56, -8)
    end
    toggle:SetFrameStrata("HIGH")
    toggle:SetFrameLevel(100)
    toggle:SetScript("OnClick", function()
        DB().collapsed = not DB().collapsed
        PlaySound("igMainMenuOptionCheckBoxOn")
        Apply()
    end)
    toggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(DB().collapsed and "Mostrar specs, glifos y builds" or "Plegar la columna", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return toggle
end

Apply = function()
    if not PlayerTalentFrame then return end
    local on = DB().enabled
    local show = on and not DB().collapsed
    if on then
        ToggleButton()
        toggle:Show()
    elseif toggle then
        toggle:Hide()
    end
    if show then Build() end
    if side then
        if show then side:Show(); Update() else side:Hide() end
    end
    MoveSpecTabs(show)
    if on and toggle then SafePaint() end
    if type(UIPanelWindows) == "table" and type(UIPanelWindows.PlayerTalentFrame) == "table" then
        UIPanelWindows.PlayerTalentFrame.width = show and (384 + SIDE_W - 40) or nil
    end
end

local hooked
local function Hook()
    if hooked or not PlayerTalentFrame then return end
    hooked = true
    PlayerTalentFrame:HookScript("OnShow", function() Apply() end)
    if PlayerTalentFrame:IsShown() then Apply() end
end

function F:Create()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "ADDON_LOADED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED",
        "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED", "GLYPH_ENABLED", "PREVIEW_TALENT_POINTS_CHANGED" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, e, arg1)
        if e == "ADDON_LOADED" then
            if arg1 == "Blizzard_TalentUI" then Hook() end
        elseif e == "ACTIVE_TALENT_GROUP_CHANGED" then
            -- Al cambiar de spec, la ventana pasa a mostrar la spec activa
            -- (si no, Blizzard se queda en la otra con "Activar estos talentos")
            H:After(0.2, function()
                if PlayerTalentFrame and PlayerTalentFrame:IsShown() then
                    local tab = _G["PlayerSpecTab" .. ActiveGroup()]
                    if tab and tab:IsShown() and tab.Click then tab:Click() end
                end
                Update()
            end)
        else
            Queue()
        end
    end)
    if IsAddOnLoaded("Blizzard_TalentUI") then Hook() end
end

function F:Refresh() Apply() end

function F:ConfigPages()
    return { { key = "talentside", title = "Talentos: specs, glifos y builds", section = "ui", short = "Talentos (columna)",
        build = function(C, p)
            local y = 0
            C:Header(p, 0, y, "Ventana de talentos (tecla N)")
            y = y - 24
            C:Check(p, 0, y, "Columna a la derecha con specs, glifos y builds", function() return DB().enabled end, function(v)
                DB().enabled = v
                Apply()
            end, "La ventana de Blizzard no cambia. Se pliega con el botón de achicar, al lado de la X.")
            y = y - 34
            C:Text(p, 0, y, "|cff999999Builds: clic para cargarla en la vista previa (con los puntos libres), clic derecho para borrarla.|r")
        end } }
end
