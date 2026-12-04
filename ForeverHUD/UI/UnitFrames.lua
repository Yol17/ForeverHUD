-- ForeverHUD - UI\UnitFrames.lua
-- Marcos de jugador, objetivo y foco con el estilo ForeverHUD (paso 8.4).
-- Es un reskin: los marcos siguen siendo los de Blizzard (clics, menus,
-- vehiculo y modo mover funcionan igual); solo cambia como se ven.
--   - Estilo dorado: se oculta el arte de Blizzard y se dibuja un panel
--     oscuro con borde dorado detras de las barras y del retrato.
--   - Vida y recurso en numeros y %, barra de vida del color de la clase,
--     nombre del color de la clase, tus auras resaltadas en el objetivo y el
--     foco, objetivo del objetivo y "Elite"/"Raro" (el dragon era arte).

local H = ForeverHUD
local F = {}
H:RegisterFeature("unitframes", F)

local floor, format = math.floor, string.format

H.defaults.unitframes = {
    enabled = true,
    gold = true,          -- estilo dorado (oculta el arte de Blizzard)
    text = "both",        -- both | value | pct | none: vida y recurso en numeros
    classBars = true,     -- vida del color de la clase (jugadores)
    className = true,     -- nombre del color de la clase
    ownAuras = true,      -- resaltar tus auras en objetivo y foco
    tot = true,           -- mostrar el objetivo del objetivo
    focus = true,         -- tambien el marco del foco
}

local function DB() return H.db.unitframes end
local Short = H.Short

---------------------------------------------------------------------------
-- Marcos y sus partes (nombres de 3.3.5a)
---------------------------------------------------------------------------
local FRAMES = {
    player = {
        frame = "PlayerFrame", unit = "player", art = { "PlayerFrameTexture", "PlayerStatusTexture", "PlayerFrameFlash" },
        health = "PlayerFrameHealthBar", mana = "PlayerFrameManaBar", portrait = "PlayerPortrait",
        top = "PlayerFrameBackground", name = "PlayerName",
        blizzText = { "PlayerFrameHealthBarText", "PlayerFrameManaBarText" },
    },
    target = {
        frame = "TargetFrame", unit = "target", art = { "TargetFrameTextureFrameTexture", "TargetFrameFlash" },
        health = "TargetFrameHealthBar", mana = "TargetFrameManaBar", portrait = "TargetFramePortrait",
        top = "TargetFrameNameBackground", name = "TargetFrameTextureFrameName",
        blizzText = { "TargetFrameTextureFrameHealthBarText", "TargetFrameTextureFrameManaBarText",
            "TargetFrameHealthBarText", "TargetFrameManaBarText" },
        auras = true, tot = "TargetFrameToT",
    },
    focus = {
        frame = "FocusFrame", unit = "focus", art = { "FocusFrameTextureFrameTexture", "FocusFrameFlash" },
        health = "FocusFrameHealthBar", mana = "FocusFrameManaBar", portrait = "FocusFramePortrait",
        top = "FocusFrameNameBackground", name = "FocusFrameTextureFrameName",
        blizzText = { "FocusFrameTextureFrameHealthBarText", "FocusFrameTextureFrameManaBarText",
            "FocusFrameHealthBarText", "FocusFrameManaBarText" },
        auras = true, tot = "FocusFrameToT",
    },
}
local ORDER = { "player", "target", "focus" }

local function Active(key)
    local db = DB()
    if not db.enabled then return false end
    if key == "focus" and not db.focus then return false end
    return _G[FRAMES[key].frame] ~= nil
end

---------------------------------------------------------------------------
-- Textos de vida y recurso
---------------------------------------------------------------------------
local function ValueText(cur, maxv, mode)
    if not maxv or maxv <= 0 then return "" end
    local pct = floor(cur / maxv * 100 + 0.5)
    if mode == "pct" then return pct .. "%" end
    if mode == "value" then return Short(cur) .. " / " .. Short(maxv) end
    return Short(cur) .. " / " .. Short(maxv) .. "  " .. pct .. "%"
end

local function UpdateTexts(key)
    local c = FRAMES[key]
    local o = c.o
    if not o then return end
    local mode = DB().text
    local unit = c.unit
    if not Active(key) or mode == "none" or not UnitExists(unit) then
        o.htext:SetText("")
        o.mtext:SetText("")
        return
    end
    if UnitIsDeadOrGhost(unit) then
        o.htext:SetText(UnitIsGhost(unit) and "Fantasma" or "Muerto")
    else
        o.htext:SetText(ValueText(UnitHealth(unit), UnitHealthMax(unit), mode))
    end
    local pmax = UnitPowerMax(unit)
    o.mtext:SetText(pmax and pmax > 0 and ValueText(UnitPower(unit), pmax, mode == "pct" and "pct" or "value") or "")
end

---------------------------------------------------------------------------
-- Colores de clase
---------------------------------------------------------------------------
local function ClassColor(unit)
    if not UnitIsPlayer(unit) then return nil end
    local _, class = UnitClass(unit)
    return class and RAID_CLASS_COLORS[class]
end

local function UpdateColors(key)
    local c = FRAMES[key]
    if not Active(key) then return end
    local unit = c.unit
    local db = DB()
    local cc = UnitExists(unit) and ClassColor(unit)
    local bar = _G[c.health]
    if bar and db.classBars and cc then
        bar:SetStatusBarColor(cc.r, cc.g, cc.b)
    end
    local name = _G[c.name]
    if name then
        if db.className and cc then
            name:SetTextColor(cc.r, cc.g, cc.b)
        elseif key ~= "player" then
            name:SetTextColor(1, 0.82, 0)
        end
    end
    -- Objetivo del objetivo
    if c.tot then
        local totName = _G[c.tot .. "TextureFrameName"]
        local tu = unit .. "target"
        local tc = UnitExists(tu) and ClassColor(tu)
        if totName and db.className and tc then totName:SetTextColor(tc.r, tc.g, tc.b) end
    end
end

---------------------------------------------------------------------------
-- Estilo dorado
---------------------------------------------------------------------------
local CLASSIF = { elite = "Élite", rareelite = "Élite raro", rare = "Raro", worldboss = "Jefe" }

local function ApplyGold(key)
    local c = FRAMES[key]
    local f = _G[c.frame]
    if not f or not c.o then return end
    local o = c.o
    local on = Active(key) and DB().gold and not (key == "player" and UnitHasVehicleUI and UnitHasVehicleUI("player"))
    for _, n in ipairs(c.art) do
        local t = _G[n]
        if t then t:SetAlpha(on and 0 or 1) end
    end
    if on and f:IsVisible() then
        o.box:SetAlpha(f:GetAlpha())
        o.ring:SetAlpha(f:GetAlpha())
        o.box:SetFrameStrata(f:GetFrameStrata())
        o.box:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
        o.ring:SetFrameStrata(f:GetFrameStrata())
        o.ring:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
        o.box:Show()
        o.ring:Show()
    else
        o.box:Hide()
        o.ring:Hide()
    end
    -- Elite / raro (el dragon de Blizzard era parte del arte)
    if o.classif then
        local cl = (on and UnitExists(c.unit)) and CLASSIF[UnitClassification(c.unit) or ""]
        o.classif:SetText(cl or "")
    end
end

local function Build(key)
    local c = FRAMES[key]
    local f = _G[c.frame]
    local hb, mb, pt, top = _G[c.health], _G[c.mana], _G[c.portrait], _G[c.top]
    if not f or not hb or not mb or not pt then return end
    local o = {}
    c.o = o

    -- Panel detras de nombre y barras (hijo de UIParent, un nivel abajo del
    -- marco, para quedar debajo del arte y los textos de Blizzard)
    o.box = H:Panel(UIParent, 10, 10, 10)
    o.box:SetPoint("TOPLEFT", top or hb, "TOPLEFT", -5, 5)
    o.box:SetPoint("BOTTOMRIGHT", mb, "BOTTOMRIGHT", 5, -5)
    o.box:Hide()
    -- Marco cuadrado alrededor del retrato
    o.ring = H:Panel(UIParent, 10, 10, 12)
    o.ring:SetPoint("TOPLEFT", pt, "TOPLEFT", -4, 4)
    o.ring:SetPoint("BOTTOMRIGHT", pt, "BOTTOMRIGHT", 4, -4)
    o.ring:Hide()
    f:HookScript("OnShow", function() ApplyGold(key) end)
    f:HookScript("OnHide", function() o.box:Hide(); o.ring:Hide() end)

    -- Textos propios sobre las barras
    local over = CreateFrame("Frame", nil, hb)
    over:SetAllPoints(hb)
    over:SetFrameLevel(hb:GetFrameLevel() + 3)
    o.htext = over:CreateFontString(nil, "OVERLAY")
    o.htext:SetFont(H.FONT, 10, "OUTLINE")
    o.htext:SetPoint("CENTER", hb, "CENTER", 0, 0)
    local over2 = CreateFrame("Frame", nil, mb)
    over2:SetAllPoints(mb)
    over2:SetFrameLevel(mb:GetFrameLevel() + 3)
    o.mtext = over2:CreateFontString(nil, "OVERLAY")
    o.mtext:SetFont(H.FONT, 9, "OUTLINE")
    o.mtext:SetPoint("CENTER", mb, "CENTER", 0, 0)

    -- "Elite" arriba del retrato
    if key ~= "player" then
        o.classif = over:CreateFontString(nil, "OVERLAY")
        o.classif:SetFont(H.FONT, 10, "OUTLINE")
        o.classif:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
        o.classif:SetPoint("BOTTOM", pt, "TOP", 0, 2)
    end
end

-- El texto de Blizzard se oculta si mostramos el nuestro
local function BlizzTexts(key)
    local c = FRAMES[key]
    local hide = Active(key) and DB().text ~= "none"
    for _, n in ipairs(c.blizzText or {}) do
        local t = _G[n]
        if t then t:SetAlpha(hide and 0 or 1) end
    end
end

---------------------------------------------------------------------------
-- Tus auras en el objetivo y el foco
---------------------------------------------------------------------------
local MINE = { player = true, pet = true, vehicle = true }

local function Glow(btn)
    if btn.fhudGlow then return btn.fhudGlow end
    local g = btn:CreateTexture(nil, "OVERLAY")
    g:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    g:SetBlendMode("ADD")
    g:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.fhudGlow = g
    return g
end

local function UpdateAuras(frame)
    if not frame or not frame.unit then return end
    local key = (frame == TargetFrame and "target") or (frame == FocusFrame and "focus")
    if not key then return end
    local show = Active(key) and DB().ownAuras
    local name = frame:GetName()
    for _, kind in ipairs({ "Buff", "Debuff" }) do
        local maxN = (kind == "Buff" and (MAX_TARGET_BUFFS or 32)) or (MAX_TARGET_DEBUFFS or 16)
        local fn = kind == "Buff" and UnitBuff or UnitDebuff
        for i = 1, maxN do
            local btn = _G[name .. kind .. i]
            if not btn then break end
            if btn:IsShown() then
                local _, _, _, _, _, _, _, caster = fn(frame.unit, i)
                local g = Glow(btn)
                if show and caster and MINE[caster] then
                    local w = btn:GetWidth() or 17
                    g:SetWidth(w * 1.9)
                    g:SetHeight(w * 1.9)
                    g:SetVertexColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
                    g:Show()
                else
                    g:Hide()
                end
            elseif btn.fhudGlow then
                btn.fhudGlow:Hide()
            end
        end
    end
end

---------------------------------------------------------------------------
-- Construccion y eventos
---------------------------------------------------------------------------
local function UpdateKey(key)
    if not FRAMES[key].o then return end
    ApplyGold(key)
    BlizzTexts(key)
    UpdateTexts(key)
    UpdateColors(key)
end

local function UpdateAll()
    for _, k in ipairs(ORDER) do UpdateKey(k) end
end

local UNIT_KEY = { player = "player", target = "target", focus = "focus" }

function F:Create()
    for _, k in ipairs(ORDER) do pcall(Build, k) end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_MANA", "UNIT_RAGE", "UNIT_ENERGY",
        "UNIT_RUNIC_POWER", "UNIT_MAXMANA", "UNIT_MAXRAGE", "UNIT_MAXENERGY", "UNIT_MAXRUNIC_POWER",
        "UNIT_DISPLAYPOWER", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_TARGET",
        "PLAYER_ENTERING_WORLD", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "UNIT_CLASSIFICATION_CHANGED" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_TARGET_CHANGED" then
            UpdateKey("target")
        elseif event == "PLAYER_FOCUS_CHANGED" then
            UpdateKey("focus")
        elseif event == "PLAYER_ENTERING_WORLD" then
            UpdateAll()
        elseif event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
            if unit == "player" then H:After(0.3, function() UpdateKey("player") end) end
        elseif event == "UNIT_TARGET" then
            if unit == "target" then UpdateColors("target") elseif unit == "focus" then UpdateColors("focus") end
        elseif unit and UNIT_KEY[unit] then
            UpdateTexts(UNIT_KEY[unit])
            if event == "UNIT_CLASSIFICATION_CHANGED" then ApplyGold(UNIT_KEY[unit]) end
        end
    end)

    -- Blizzard recolorea la barra de vida y el nombre en cada cambio
    local function Recolor(bar)
        for _, k in ipairs(ORDER) do
            if _G[FRAMES[k].health] == bar then UpdateColors(k) end
        end
    end
    if HealthBar_OnValueChanged then hooksecurefunc("HealthBar_OnValueChanged", Recolor) end
    if UnitFrameHealthBar_Update then hooksecurefunc("UnitFrameHealthBar_Update", Recolor) end
    if UnitFrame_Update then
        hooksecurefunc("UnitFrame_Update", function(self)
            for _, k in ipairs(ORDER) do if _G[FRAMES[k].frame] == self then UpdateKey(k) end end
        end)
    end
    if TargetFrame_UpdateAuras then hooksecurefunc("TargetFrame_UpdateAuras", UpdateAuras) end
    if TargetFrame_CheckClassification then
        hooksecurefunc("TargetFrame_CheckClassification", function(self)
            if self == TargetFrame then ApplyGold("target") elseif self == FocusFrame then ApplyGold("focus") end
        end)
    end
    -- El objetivo del objetivo cambia sin evento propio: se repasa seguido
    local acc = 0
    ev:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.3 then return end
        acc = 0
        if UnitExists("target") then UpdateColors("target") end
        if UnitExists("focus") then UpdateColors("focus") end
    end)
    UpdateAll()
end

function F:Refresh()
    local db = DB()
    if db.enabled and db.tot and GetCVar and GetCVar("showTargetOfTarget") ~= "1" and not InCombatLockdown() then
        SetCVar("showTargetOfTarget", "1")
        if TargetFrame_UpdateToT then pcall(TargetFrame_UpdateToT, TargetFrame) end
    end
    UpdateAll()
    if TargetFrame and TargetFrame:IsShown() then UpdateAuras(TargetFrame) end
    if FocusFrame and FocusFrame:IsShown() then UpdateAuras(FocusFrame) end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "unitframes", title = "Marcos", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Marcos de jugador, objetivo y foco")
        y = y - 24
        C:Check(p, 0, y, "Mejorar los marcos", function() return db().enabled end, function(v)
            db().enabled = v
            F:Refresh()
            if not v then H:Print("los marcos vuelven al aspecto de Blizzard (algún color puede quedar hasta el próximo /reload).") end
        end, "Apagado, quedan como los de Blizzard. Siguen siendo los mismos marcos: se mueven con el modo mover.")
        y = y - 26
        C:Check(p, 20, y, "Estilo dorado (oculta el arte de Blizzard)", function() return db().gold end, Set("gold"),
            "Panel oscuro con borde dorado detrás del nombre y las barras, y marco dorado en el retrato. " ..
            "El dragón de élite era parte del arte: en su lugar dice \"Élite\" o \"Raro\" arriba del retrato. " ..
            "En un vehículo se ve el marco de Blizzard.")
        y = y - 26
        C:Check(p, 20, y, "También el marco del foco", function() return db().focus end, Set("focus"))
        y = y - 34
        C:Dropdown(p, 20, y, "Vida y recurso en las barras", 200, {
            { text = "Valor y %  (12,3k / 15k 82%)", value = "both" },
            { text = "Solo valor  (12,3k / 15k)", value = "value" },
            { text = "Solo %  (82%)", value = "pct" },
            { text = "Nada (el texto de Blizzard)", value = "none" },
        }, function() return db().text end, Set("text"))
        y = y - 50
        C:Check(p, 0, y, "Barra de vida del color de la clase", function() return db().classBars end, Set("classBars"),
            "Solo en jugadores. Los PNJ siguen verdes.")
        y = y - 26
        C:Check(p, 0, y, "Nombre del color de la clase", function() return db().className end, Set("className"),
            "También el del objetivo del objetivo.")
        y = y - 26
        C:Check(p, 0, y, "Resaltar tus auras en el objetivo y el foco", function() return db().ownAuras end, Set("ownAuras"),
            "Borde dorado en tus debuffs (Ruptura, Veneno mortal...) y en tus buffs (Renovar, Rejuvenecimiento...).")
        y = y - 26
        C:Check(p, 0, y, "Mostrar el objetivo del objetivo", function() return db().tot end, Set("tot"),
            "Activa la opción del juego \"Objetivo del objetivo\".")
        y = y - 34
        C:Text(p, 0, y, "|cff999999Para moverlos o cambiarles el tamaño: modo mover (marcos de jugador, objetivo y foco).|r")
    end } }
end
