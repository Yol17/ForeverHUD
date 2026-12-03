-- ForeverHUD - HUD\Rogue.lua
-- Modulo de Picaro: puntos de combo, barras de SnD/Ruptura/etc.,
-- aviso de venenos y fila de cooldowns.

local H = ForeverHUD
local M = {}
H:RegisterModule("ROGUE", M)

local floor, ceil, max, min, format, GetTime = math.floor, math.ceil, math.max, math.min, string.format, GetTime
local W = H.WIDTH

local function R() return H.db.rogue end

-- Los nombres se sacan con GetSpellInfo(id), asi funciona con el cliente en cualquier idioma.
local AURAS = {
    { id = 5171,  unit = "player", filter = "HELPFUL",        color = { 1.00, 0.78, 0.15 } },               -- Hacer picadillo
    { id = 1943,  unit = "target", filter = "HARMFUL|PLAYER", color = { 0.85, 0.12, 0.12 }, mine = true },  -- Ruptura
    { id = 703,   unit = "target", filter = "HARMFUL|PLAYER", color = { 0.75, 0.20, 0.20 }, mine = true },  -- Garrote
    { id = 32645, unit = "player", filter = "HELPFUL",        color = { 0.35, 0.85, 0.25 } },               -- Envenenar
    { id = 51662, unit = "player", filter = "HELPFUL",        color = { 0.70, 0.10, 0.30 } },               -- Ansia de sangre
    { id = 8647,  unit = "target", filter = "HARMFUL|PLAYER", color = { 0.60, 0.60, 0.65 }, mine = true },  -- Exponer armadura
    { id = 2818,  unit = "target", filter = "HARMFUL|PLAYER", color = { 0.20, 0.75, 0.35 }, mine = true, stacks = true }, -- Veneno mortal
}

-- Solo se muestran los que el personaje conoce (y no ocultaste en la configuracion)
local COOLDOWNS = {
    1766,  -- Patada
    408,   -- Golpe en los rinones
    1776,  -- Gubia
    2094,  -- Ceguera
    51722, -- Desarmar
    5277,  -- Evasion
    31224, -- Capa de las Sombras
    1856,  -- Esfumarse
    2983,  -- Sprint
    57934, -- Secretos del oficio
    36554, -- Paso de las Sombras
    51713, -- Danza de las Sombras
    13750, -- Subidon de adrenalina
    51690, -- Aluvion letal
    14177, -- Sangre fria
    14185, -- Preparacion
}

local AURA_H = 14
local CD_GAP, CD_MIN = 3, 14

local function AuraColor(a) return R().auraColor[a.id] or a.color end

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

    -- Barras de auras (debajo del swing timer)
    local auraBox = CreateFrame("Frame", nil, hud)
    auraBox:SetWidth(W + 6)
    auraBox:SetHeight(1)
    auraBox:SetPoint("TOP", bottom, "BOTTOM", 0, -2)
    self.auraBox = auraBox
    for _, a in ipairs(AURAS) do
        a.name = GetSpellInfo(a.id)
        local b = H:Bar(auraBox, W - 16, 8, a.color[1], a.color[2], a.color[3], 8)
        b.text:SetFont(H.FONT, 9, "OUTLINE")
        b.text:ClearAllPoints()
        b.text:SetPoint("LEFT", b.bar, "LEFT", 3, 0)
        b.rtext:SetFont(H.FONT, 9, "OUTLINE")
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetWidth(14)
        icon:SetHeight(14)
        icon:SetPoint("RIGHT", b, "LEFT", -1, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.icon = icon
        b:Hide()
        a.bar = b
    end

    -- Fila de cooldowns (debajo de las auras, o suelta si se separa del HUD)
    local cdRow = CreateFrame("Frame", nil, hud)
    cdRow:SetWidth(W + 6)
    cdRow:SetHeight(H.db.cdSize)
    self.cdRow = cdRow
    self.cdButtons = {}
    self.activeCDs = {}
    H:RegisterMover("cd", "Cooldowns", cdRow, function() return H.db.cds and H.db.cdDetached end, { scaled = true })

    -- Eventos propios del modulo
    local ev = CreateFrame("Frame")
    for _, e in ipairs({
        "UNIT_COMBO_POINTS", "PLAYER_TARGET_CHANGED", "UNIT_AURA",
        "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "SPELLS_CHANGED",
        "UNIT_INVENTORY_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP",
    }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit) M:OnEvent(event, unit) end)

    local acc, accP = 0, 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        accP = accP + elapsed
        if acc >= 0.1 then
            acc = 0
            M:UpdateTimers()
        end
        if accP >= 1 then
            accP = 0
            M:UpdatePoisons()
        end
    end)
end

function M:AnchorCooldowns()
    self.cdRow:ClearAllPoints()
    if H.db.cdDetached then
        H:ApplyMoverPosition("cd")
    else
        self.cdRow:SetPoint("TOP", self.auraBox, "BOTTOM", 0, -4)
    end
end

-- Al separar los cooldowns del HUD, quedan donde estaban (no saltan)
function M:SetDetached(v)
    if v and not H.db.cdDetached then
        local cx, cy = self.cdRow:GetCenter()
        if cx and cy then H.db.pos.cd = { "CENTER", "BOTTOMLEFT", cx, cy } end
    end
    H.db.cdDetached = v
    H:ApplyAll()
end

function M:Refresh()
    if R().showCombos then self.comboRow:Show() else self.comboRow:Hide() end
    for _, a in ipairs(AURAS) do
        local c = AuraColor(a)
        a.bar:SetColor(c[1], c[2], c[3])
    end
    self:AnchorCooldowns()
    if H.db.cds then self.cdRow:Show() else self.cdRow:Hide() end
    self:BuildCooldowns()
    self:UpdateCombo()
    self:UpdateAuras()
    self:UpdateCooldowns()
    self:UpdatePoisons()
end

function M:OnEvent(event, unit)
    if event == "UNIT_COMBO_POINTS" then
        self:UpdateCombo()
    elseif event == "PLAYER_TARGET_CHANGED" then
        self:UpdateCombo()
        self:UpdateAuras()
    elseif event == "UNIT_AURA" then
        if unit == "player" or unit == "target" then self:UpdateAuras() end
    elseif event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_USABLE" then
        self:UpdateCooldowns()
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" then
        self:BuildCooldowns()
        self:UpdateCooldowns()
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
-- Barras de auras
---------------------------------------------------------------------------
function M:UpdateAuras()
    local n = 0
    local hasTarget = UnitExists("target")
    local off = R().auraOff
    for _, a in ipairs(AURAS) do
        local b = a.bar
        local name, icon, count, duration, expires, caster
        if H.db.auras and not off[a.id] and a.name and (a.unit == "player" or hasTarget) then
            local _
            name, _, icon, count, _, duration, expires, caster = UnitAura(a.unit, a.name, nil, a.filter)
            if name and a.mine and caster and caster ~= "player" then name = nil end
        end
        if name and duration and duration > 0 and expires then
            n = n + 1
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT", self.auraBox, "TOPRIGHT", 0, -(n - 1) * AURA_H)
            b.icon:SetTexture(icon)
            b.bar:SetMinMaxValues(0, duration)
            if a.stacks and count and count > 0 then
                b.text:SetText(a.name .. " x" .. count)
            else
                b.text:SetText(a.name)
            end
            a.expires = expires
            b:Show()
        else
            a.expires = nil
            b:Hide()
        end
    end
    self.auraBox:SetHeight(n > 0 and n * AURA_H or 1)
end

---------------------------------------------------------------------------
-- Cooldowns
---------------------------------------------------------------------------
local function NewCDButton(parent)
    local b = H:Panel(parent, 22, 22, 8)
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
    ic:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = ic

    local cd = CreateFrame("Cooldown", nil, b)
    cd:SetAllPoints(ic)
    b.cd = cd

    local tf = CreateFrame("Frame", nil, b)
    tf:SetAllPoints(b)
    tf:SetFrameLevel(cd:GetFrameLevel() + 2)
    local t = tf:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 10, "OUTLINE")
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.time = t
    return b
end

function M:BuildCooldowns()
    for _, b in ipairs(self.cdButtons) do b:Hide() end
    wipe(self.activeCDs)
    local hidden = H.db.cdHidden
    local n = 0
    for _, id in ipairs(COOLDOWNS) do
        local name = GetSpellInfo(id)
        -- GetSpellInfo(nombre) solo devuelve algo si el hechizo esta en tu libro
        local known, tex
        if name and not hidden[id] then
            local _
            known, _, tex = GetSpellInfo(name)
        end
        if known then
            n = n + 1
            local b = self.cdButtons[n]
            if not b then
                b = NewCDButton(self.cdRow)
                self.cdButtons[n] = b
            end
            b.spell = name
            b.icon:SetTexture(tex)
            b.cdStart = nil
            b.cd:Hide()
            self.activeCDs[n] = b
        end
    end
    self:LayoutCooldowns()
end

-- Una sola fila: si no entran al tamaño elegido, se achican (hasta 14 px);
-- si ni asi entran, pasan a dos filas.
function M:LayoutCooldowns()
    local db = H.db
    local n = #self.activeCDs
    local size = db.cdSize
    local avail = W + 6
    local perRow
    if n == 0 then
        self.cdRow:SetHeight(1)
        return
    end
    if db.cdOneRow then
        if db.cdDetached then
            perRow = n
        else
            local fit = floor((avail - (n - 1) * CD_GAP) / n)
            if fit >= CD_MIN then
                perRow = n
                size = min(size, fit)
            else
                size = CD_MIN
                perRow = floor((avail + CD_GAP) / (CD_MIN + CD_GAP))
            end
        end
    else
        perRow = max(1, floor((avail + CD_GAP) / (size + CD_GAP)))
    end
    local rows = ceil(n / perRow)
    local fontSize = max(8, floor(size * 0.45))
    for i = 1, n do
        local b = self.activeCDs[i]
        b:SetWidth(size)
        b:SetHeight(size)
        b.time:SetFont(H.FONT, fontSize, "OUTLINE")
        local r = floor((i - 1) / perRow)
        local inRow = (r < rows - 1) and perRow or (n - r * perRow)
        local col = (i - 1) % perRow
        local total = inRow * size + (inRow - 1) * CD_GAP
        local x = -total / 2 + size / 2 + col * (size + CD_GAP)
        b:ClearAllPoints()
        b:SetPoint("TOP", self.cdRow, "TOP", x, -r * (size + CD_GAP))
        b:Show()
    end
    local cols = min(n, perRow)
    local rowW = cols * size + (cols - 1) * CD_GAP
    self.cdRow:SetWidth(db.cdDetached and rowW or avail)
    self.cdRow:SetHeight(rows * (size + CD_GAP) - CD_GAP)
end

function M:UpdateCooldowns()
    for _, b in ipairs(self.activeCDs) do
        local start, dur, enabled = GetSpellCooldown(b.spell)
        if start and dur and dur > 1.5 and enabled == 1 then
            if b.cdStart ~= start then
                CooldownFrame_SetTimer(b.cd, start, dur, 1)
                b.cdStart = start
            end
            b.icon:SetDesaturated(true)
            b.icon:SetVertexColor(0.7, 0.7, 0.7)
            b.readyAt = start + dur
        else
            if b.cdStart then
                b.cd:Hide()
                b.cdStart = nil
            end
            b.icon:SetDesaturated(false)
            b.readyAt = nil
            b.time:SetText("")
            local usable, noPower = IsUsableSpell(b.spell)
            if noPower then
                b.icon:SetVertexColor(0.45, 0.45, 1)
            elseif not usable then
                b.icon:SetVertexColor(0.5, 0.5, 0.5)
            else
                b.icon:SetVertexColor(1, 1, 1)
            end
        end
    end
end

---------------------------------------------------------------------------
-- Timers (cada 0.1 s)
---------------------------------------------------------------------------
function M:UpdateTimers()
    local now = GetTime()
    for _, a in ipairs(AURAS) do
        if a.expires then
            local rem = a.expires - now
            if rem <= 0 then
                a.bar.bar:SetValue(0)
                a.bar.rtext:SetText("")
            else
                a.bar.bar:SetValue(rem)
                if rem < 10 then
                    a.bar.rtext:SetText(format("%.1f", rem))
                else
                    a.bar.rtext:SetText(format("%d", floor(rem)))
                end
            end
        end
    end
    for _, b in ipairs(self.activeCDs) do
        if b.readyAt then
            local rem = b.readyAt - now
            if rem <= 0 then
                b.time:SetText("")
            elseif rem >= 60 then
                b.time:SetText(ceil(rem / 60) .. "m")
            else
                b.time:SetText(ceil(rem))
            end
        end
    end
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

function M:BuildCooldownPage(C, p)
    local db = function() return H.db end
    local y = 0
    C:Header(p, 0, y, "Fila de cooldowns")
    y = y - 24
    C:Check(p, 0, y, "Mostrar cooldowns",
        function() return db().cds end, function(v) db().cds = v; Apply() end)
    C:Check(p, 230, y, "Una sola fila",
        function() return db().cdOneRow end, function(v) db().cdOneRow = v; Apply() end,
        "Si no entran al tamaño elegido, se achican (hasta 14 px). Si ni así entran, pasan a dos filas.")
    y = y - 26
    C:Check(p, 0, y, "Separados del HUD (se mueven aparte en el modo mover)",
        function() return db().cdDetached end, function(v) M:SetDetached(v) end,
        "Separados, no se achican: quedan en una fila del tamaño elegido, donde los pongas.")
    y = y - 32
    C:Slider(p, 0, y, "Tamaño de los íconos", 14, 40, 1,
        function() return db().cdSize end, function(v) db().cdSize = v; Apply() end)
    y = y - 58

    C:Header(p, 0, y, "Cuáles mostrar")
    y = y - 20
    C:Text(p, 0, y, "En gris los que todavía no aprendiste: aparecen solos cuando los aprendas, si están tildados.")
    y = y - 22
    local list = {}
    for _, id in ipairs(COOLDOWNS) do
        local name, _, icon = GetSpellInfo(id)
        if name then list[#list + 1] = { id = id, name = name, icon = icon } end
    end
    local half = ceil(#list / 2)
    for i, s in ipairs(list) do
        local col = (i <= half) and 0 or 230
        local row = (i <= half) and (i - 1) or (i - half - 1)
        local cb = C:Check(p, col, y - row * 24, s.name,
            function() return not db().cdHidden[s.id] end,
            function(v)
                db().cdHidden[s.id] = (not v) or nil
                M:BuildCooldowns()
                M:UpdateCooldowns()
                if H.moveMode then H:SetMoveMode(true) end
            end)
        local ic = p:CreateTexture(nil, "ARTWORK")
        ic:SetWidth(18)
        ic:SetHeight(18)
        ic:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        ic:SetTexture(s.icon)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cb.label:ClearAllPoints()
        cb.label:SetPoint("LEFT", ic, "RIGHT", 4, 0)
        local base = cb.Refresh
        cb.Refresh = function(self)
            base(self)
            local known = GetSpellInfo(s.name) ~= nil
            if known then cb.label:SetTextColor(1, 1, 1) else cb.label:SetTextColor(0.5, 0.5, 0.5) end
            ic:SetDesaturated(not known)
        end
    end
end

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

    C:Header(p, 0, y, "Barras de auras")
    y = y - 24
    C:Check(p, 0, y, "Mostrar barras de auras",
        function() return H.db.auras end, function(v) H.db.auras = v; M:UpdateAuras() end)
    y = y - 28
    for i, a in ipairs(AURAS) do
        local name, _, icon = GetSpellInfo(a.id)
        local yy = y - (i - 1) * 24
        local cb = C:Check(p, 0, yy, name or ("#" .. a.id),
            function() return not r().auraOff[a.id] end,
            function(v) r().auraOff[a.id] = (not v) or nil; M:UpdateAuras() end)
        local ic = p:CreateTexture(nil, "ARTWORK")
        ic:SetWidth(18)
        ic:SetHeight(18)
        ic:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        ic:SetTexture(icon)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cb.label:ClearAllPoints()
        cb.label:SetPoint("LEFT", ic, "RIGHT", 4, 0)
        C:Color(p, 260, yy, "Color",
            function() return AuraColor(a) end,
            function(c) r().auraColor[a.id] = c; a.bar:SetColor(c[1], c[2], c[3]) end)
    end
end

function M:ConfigPages()
    return {
        { key = "cooldowns", title = "Cooldowns", build = function(C, p) M:BuildCooldownPage(C, p) end },
        { key = "rogue", title = "Pícaro", build = function(C, p) M:BuildRoguePage(C, p) end },
    }
end
