-- ForeverHUD - HUD\Rogue.lua
-- Modulo de Picaro: puntos de combo y aviso de venenos.
-- Desde la v1.45 las barras de auras y la fila de cooldowns son del motor
-- comun (HUD\Auras.lua) y la lista del Picaro esta en HUD\Clases.lua.

local H = ForeverHUD
local M = {}
H:RegisterModule("ROGUE", M)

local floor, ceil, max, min, format, GetTime = math.floor, math.ceil, math.max, math.min, string.format, GetTime
local W = H.WIDTH

local function R() return H.db.rogue end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
function M:Create(hud, top, bottom)
    self.hud = hud

    -- Puntos de combo (arriba de la vida)
    local row = CreateFrame("Frame", nil, hud)
    row:SetWidth(W + 6)
    row:SetHeight(12)
    row:SetPoint("BOTTOM", top, "TOP", 0, 1)
    self.pips = {}
    local gap = 3
    local pipW = (W + 6 - gap * 4) / 5
    for i = 1, 5 do
        local p = H:Panel(row, pipW, 12, 8)
        p:SetPoint("LEFT", row, "LEFT", (i - 1) * (pipW + gap), 0)
        local fill = p:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -2)
        fill:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 2)
        fill:SetTexture(H.BAR_TEX)
        fill:Hide()
        p.fill = fill
        self.pips[i] = p
    end
    self.comboRow = row

    -- Aviso de venenos (arriba de los combos)
    local warn = hud:CreateFontString(nil, "OVERLAY")
    warn:SetFont(H.FONT, 12, "OUTLINE")
    warn:SetPoint("BOTTOM", row, "TOP", 0, 4)
    self.warn = warn

    -- Eventos propios del modulo
    local ev = CreateFrame("Frame")
    for _, e in ipairs({
        "UNIT_COMBO_POINTS", "PLAYER_TARGET_CHANGED",
        "UNIT_INVENTORY_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP",
    }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit) M:OnEvent(event, unit) end)

    local accP = 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        accP = accP + elapsed
        if accP >= 1 then
            accP = 0
            M:UpdatePoisons()
        end
    end)
end

function M:Refresh()
    if R().showCombos then self.comboRow:Show() else self.comboRow:Hide() end
    self:UpdateCombo()
    self:UpdatePoisons()
end

function M:OnEvent(event, unit)
    if event == "UNIT_COMBO_POINTS" then
        self:UpdateCombo()
    elseif event == "PLAYER_TARGET_CHANGED" then
        self:UpdateCombo()
    elseif event == "UNIT_INVENTORY_CHANGED" then
        if unit == "player" then self:UpdatePoisons() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        self:Refresh()
    end
end

function M:WantVisible()
    return (self.cp or 0) > 0 or self.poisonWarn
end

---------------------------------------------------------------------------
-- Puntos de combo
---------------------------------------------------------------------------
function M:UpdateCombo()
    local cp = GetComboPoints("player", "target") or 0
    local c, c5, g = R().comboColor, R().combo5Color, H.GOLD
    for i = 1, 5 do
        local p = self.pips[i]
        if i <= cp then
            if cp == 5 then
                p.fill:SetVertexColor(c5[1], c5[2], c5[3])
                p:SetBackdropBorderColor(min(1, c5[1] + 0.1), min(1, c5[2] + 0.1), min(1, c5[3] + 0.05), 1)
            else
                p.fill:SetVertexColor(c[1], c[2], c[3])
                p:SetBackdropBorderColor(g[1], g[2], g[3], 0.95)
            end
            p.fill:Show()
        else
            p.fill:Hide()
            p:SetBackdropBorderColor(g[1], g[2], g[3], 0.5)
        end
    end
    self.cp = cp
end

---------------------------------------------------------------------------
-- Aviso de venenos
---------------------------------------------------------------------------
function M:UpdatePoisons()
    local msg = ""
    if R().poisonWarn and UnitLevel("player") >= 20 and not UnitIsDeadOrGhost("player") then
        local limit = (R().poisonMin or 3) * 60000
        local hasMH, mhExp, _, hasOH, ohExp = GetWeaponEnchantInfo()
        local parts = {}
        local function check(slot, has, exp, label)
            if GetInventoryItemLink("player", slot) then
                if not has then
                    parts[#parts + 1] = "|cffff4040" .. label .. ": SIN VENENO|r"
                elseif exp and exp < limit then
                    local s = floor(exp / 1000)
                    parts[#parts + 1] = format("|cffffd040%s: %d:%02d|r", label, floor(s / 60), s % 60)
                end
            end
        end
        check(16, hasMH, mhExp, "Principal")
        check(17, hasOH, ohExp, "Secundaria")
        msg = table.concat(parts, "    ")
    end
    self.warn:SetText(msg)
    self.poisonWarn = msg ~= ""
end

---------------------------------------------------------------------------
-- Paginas de configuracion
---------------------------------------------------------------------------
local function Apply() H:ApplyAll() end

function M:BuildRoguePage(C, p)
    local r = R
    local y = 0
    C:Header(p, 0, y, "Puntos de combo")
    y = y - 24
    C:Check(p, 0, y, "Mostrar puntos de combo",
        function() return r().showCombos end, function(v) r().showCombos = v; Apply() end)
    y = y - 28
    C:Color(p, 0, y, "Color de los combos",
        function() return r().comboColor end, function(c) r().comboColor = c; M:UpdateCombo() end)
    C:Color(p, 230, y, "Color con 5 combos",
        function() return r().combo5Color end, function(c) r().combo5Color = c; M:UpdateCombo() end)
    y = y - 34

    C:Header(p, 0, y, "Venenos")
    y = y - 24
    C:Check(p, 0, y, "Avisar si falta veneno o está por vencer",
        function() return r().poisonWarn end, function(v) r().poisonWarn = v; M:UpdatePoisons() end)
    y = y - 28
    C:Slider(p, 0, y, "Avisar cuando quedan menos de", 1, 15, 1,
        function() return r().poisonMin end, function(v) r().poisonMin = v; M:UpdatePoisons() end,
        function(v) return floor(v + 0.5) .. " min" end)
    y = y - 58

    C:Header(p, 0, y, "Barras de auras y cooldowns")
    y = y - 22
    C:Text(p, 0, y, "Desde la v1.45 están en Mi personaje > Auras: qué vigilar (la lista del Pícaro, con sus colores) y en Mi personaje > Cooldowns (recargas).")
end

function M:ConfigPages()
    return {
        { key = "rogue", title = "Pícaro", build = function(C, p) M:BuildRoguePage(C, p) end },
    }
end
