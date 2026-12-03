-- ForeverHUD - Core.lua
-- HUD de combate estilo WoW: Forever para WotLK 3.3.5a (Interface 30300)
-- Solo muestra informacion: no reemplaza ni oculta ningun frame de Blizzard,
-- y no captura clics (todo el juego sigue funcionando igual).

ForeverHUD = ForeverHUD or {}
local H = ForeverHUD
H.version = "1.0.1"
H.modules = {}

local floor, format, max, min, abs = math.floor, string.format, math.max, math.min, math.abs

H.FONT    = "Fonts\\FRIZQT__.TTF"
H.BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"
H.FLAT    = "Interface\\Buttons\\WHITE8X8"
H.BORDER  = "Interface\\Tooltips\\UI-Tooltip-Border"
H.GOLD    = { 0.95, 0.78, 0.30 }
H.WIDTH   = 230

local defaults = {
    point = "CENTER", relPoint = "CENTER", x = 0, y = -170,
    scale = 1,
    fade = true,       -- se atenua fuera de combate
    fadeAlpha = 0.35,
    swing = true,      -- temporizador de golpe blanco
    cds = true,        -- fila de cooldowns (modulo de clase)
    auras = true,      -- barras de auras (modulo de clase)
}

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
function H:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffe6c34cForeverHUD|r: " .. tostring(msg))
end

function H:RegisterModule(class, mod)
    self.modules[class] = mod
end

function H.Short(n)
    if n >= 1e6 then return format("%.1fM", n / 1e6)
    elseif n >= 1e4 then return format("%.1fk", n / 1e3) end
    return tostring(n)
end

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if dst[k] == nil then dst[k] = v end
    end
    return dst
end

-- Panel oscuro translucido con borde dorado fino (look Forever)
function H:Panel(parent, w, h, edge)
    edge = edge or 10
    local inset = floor(edge / 4 + 0.5)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w)
    f:SetHeight(h)
    f:SetBackdrop({
        bgFile = self.FLAT, edgeFile = self.BORDER, tile = false, edgeSize = edge,
        insets = { left = inset, right = inset, top = inset, bottom = inset },
    })
    f:SetBackdropColor(0.04, 0.04, 0.06, 0.78)
    f:SetBackdropBorderColor(self.GOLD[1], self.GOLD[2], self.GOLD[3], 0.95)
    f:EnableMouse(false)
    return f
end

-- Barra con panel, fondo tenue, brillo superior y textos
function H:Bar(parent, w, h, r, g, b, edge)
    local holder = self:Panel(parent, w + 6, h + 6, edge)

    local bar = CreateFrame("StatusBar", nil, holder)
    bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 3, -3)
    bar:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -3, 3)
    bar:SetStatusBarTexture(self.BAR_TEX)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:EnableMouse(false)

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)
    bg:SetTexture(self.BAR_TEX)

    local over = CreateFrame("Frame", nil, bar)
    over:SetAllPoints(bar)
    over:SetFrameLevel(bar:GetFrameLevel() + 2)

    local shine = over:CreateTexture(nil, "ARTWORK")
    shine:SetTexture(self.FLAT)
    shine:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    shine:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    shine:SetHeight(max(1, floor(h / 2)))
    shine:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.15)

    local size = max(8, floor(h * 0.8))
    local text = over:CreateFontString(nil, "OVERLAY")
    text:SetFont(self.FONT, size, "OUTLINE")
    text:SetPoint("CENTER", bar, "CENTER", 0, 0)

    local rtext = over:CreateFontString(nil, "OVERLAY")
    rtext:SetFont(self.FONT, size, "OUTLINE")
    rtext:SetPoint("RIGHT", bar, "RIGHT", -3, 0)

    holder.bar, holder.bg, holder.over = bar, bg, over
    holder.text, holder.rtext, holder.width = text, rtext, w
    holder.SetColor = function(_, cr, cg, cb)
        bar:SetStatusBarColor(cr, cg, cb)
        bg:SetVertexColor(cr * 0.2, cg * 0.2, cb * 0.2, 0.9)
    end
    holder:SetColor(r or 1, g or 1, b or 1)
    return holder
end

---------------------------------------------------------------------------
-- Frame principal
---------------------------------------------------------------------------
local hud = CreateFrame("Frame", "ForeverHUDFrame", UIParent)
H.frame = hud
hud:SetWidth(H.WIDTH + 6)
hud:SetHeight(54)
hud:SetFrameStrata("LOW")
hud:SetMovable(true)
hud:SetClampedToScreen(true)
hud:EnableMouse(false)
hud:RegisterForDrag("LeftButton")
hud:SetScript("OnDragStart", function(self) self:StartMoving() end)
hud:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    H.db.point, H.db.relPoint, H.db.x, H.db.y = p, rp, x, y
end)
hud:Hide()

local hp, pw, swingBox, mhBar, ohBar, unlockTex, unlockText
local playerGUID
local POWER_COLORS = {
    [0] = { 0.25, 0.50, 1.00 }, -- mana
    [1] = { 0.90, 0.20, 0.20 }, -- ira
    [2] = { 1.00, 0.55, 0.25 }, -- enfoque
    [3] = { 1.00, 0.88, 0.25 }, -- energia
    [6] = { 0.00, 0.82, 1.00 }, -- poder runico
}

local function Build()
    local W = H.WIDTH

    hp = H:Bar(hud, W, 14, 0.2, 0.8, 0.2)
    hp:SetPoint("TOP", hud, "TOP", 0, 0)

    pw = H:Bar(hud, W, 10, 1, 0.88, 0.25)
    pw:SetPoint("TOP", hp, "BOTTOM", 0, 2)

    swingBox = CreateFrame("Frame", nil, hud)
    swingBox:SetWidth(W + 6)
    swingBox:SetHeight(20)
    swingBox:SetPoint("TOP", pw, "BOTTOM", 0, 1)

    mhBar = H:Bar(swingBox, W, 4, 0.9, 0.9, 0.9, 8)
    mhBar:SetPoint("TOP", swingBox, "TOP", 0, 0)
    ohBar = H:Bar(swingBox, W, 3, 0.65, 0.65, 0.65, 8)
    ohBar:SetPoint("TOP", mhBar, "BOTTOM", 0, 2)

    for _, b in ipairs({ mhBar, ohBar }) do
        local s = b.over:CreateTexture(nil, "OVERLAY")
        s:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        s:SetBlendMode("ADD")
        s:SetWidth(12)
        s:SetHeight(14)
        b.spark = s
        b.bar:SetMinMaxValues(0, 1)
    end

    unlockTex = hud:CreateTexture(nil, "OVERLAY")
    unlockTex:SetAllPoints(hud)
    unlockTex:SetTexture(0.1, 0.8, 0.2, 0.3)
    unlockTex:Hide()
    unlockText = hud:CreateFontString(nil, "OVERLAY")
    unlockText:SetFont(H.FONT, 11, "OUTLINE")
    unlockText:SetPoint("TOP", hud, "BOTTOM", 0, -2)
    unlockText:SetText("|cff40ff40ForeverHUD desbloqueado: arrastralo y escribi /fhud lock|r")
    unlockText:Hide()

    local _, class = UnitClass("player")
    local mod = H.modules[class]
    if mod then
        H.module = mod
        mod:Create(hud, hp, swingBox)
    end
end

local function ApplyPosition()
    hud:ClearAllPoints()
    hud:SetScale(H.db.scale)
    hud:SetPoint(H.db.point, UIParent, H.db.relPoint, H.db.x, H.db.y)
end

function H:SetLocked(locked)
    self.unlocked = not locked
    hud:EnableMouse(not locked)
    if locked then unlockTex:Hide(); unlockText:Hide()
    else unlockTex:Show(); unlockText:Show() end
end

---------------------------------------------------------------------------
-- Vida / recurso
---------------------------------------------------------------------------
local function UpdateHealth()
    local cur, mx = UnitHealth("player"), UnitHealthMax("player")
    if mx <= 0 then mx = 1 end
    hp.bar:SetMinMaxValues(0, mx)
    hp.bar:SetValue(cur)
    local pct = cur / mx
    local r, g
    if pct > 0.5 then r, g = (1 - pct) * 2, 1 else r, g = 1, pct * 2 end
    hp:SetColor(r * 0.9, g * 0.8, 0.15)
    if UnitIsDeadOrGhost("player") then
        hp.text:SetText("Muerto")
    else
        hp.text:SetText(format("%s / %s   %d%%", H.Short(cur), H.Short(mx), floor(pct * 100 + 0.5)))
    end
end

local lastPType
local function UpdatePower()
    local pt = UnitPowerType("player")
    local cur, mx = UnitPower("player"), UnitPowerMax("player")
    if mx <= 0 then mx = 1 end
    if pt ~= lastPType then
        local c = POWER_COLORS[pt] or POWER_COLORS[0]
        pw:SetColor(c[1], c[2], c[3])
        lastPType = pt
    end
    pw.bar:SetMinMaxValues(0, mx)
    pw.bar:SetValue(cur)
    if pt == 0 then
        pw.text:SetText(format("%s / %s", H.Short(cur), H.Short(mx)))
    else
        pw.text:SetText(tostring(cur))
    end
end

---------------------------------------------------------------------------
-- Temporizador de golpe blanco (mano principal / secundaria)
---------------------------------------------------------------------------
local swing = { mhNext = 0, ohNext = 0, mhSpeed = 2, ohSpeed = 0 }

local function OnPlayerSwing()
    local now = GetTime()
    local mhs, ohs = UnitAttackSpeed("player")
    swing.mhSpeed = mhs or 2
    swing.ohSpeed = ohs or 0
    local isOH = false
    if ohs then
        local mhReady = swing.mhNext <= now + 0.2
        local ohReady = swing.ohNext <= now + 0.2
        if ohReady and not mhReady then
            isOH = true
        elseif ohReady and mhReady then
            isOH = swing.ohNext < swing.mhNext
        elseif not ohReady and not mhReady then
            isOH = abs(swing.ohNext - now) < abs(swing.mhNext - now)
        end
    end
    if isOH then
        swing.ohNext = now + swing.ohSpeed
    else
        swing.mhNext = now + swing.mhSpeed
    end
end

local function DrawSwing(b, nextT, speed, now, active)
    if not active or speed <= 0 then
        b:SetAlpha(0)
        return
    end
    b:SetAlpha(1)
    local frac = 1 - (nextT - now) / speed
    if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
    b.bar:SetValue(frac)
    if frac >= 1 then b:SetColor(1, 0.82, 0.3) else b:SetColor(0.85, 0.85, 0.85) end
    b.spark:ClearAllPoints()
    b.spark:SetPoint("CENTER", b.bar, "LEFT", b.width * frac, 0)
end

local function UpdateSwing(now)
    if not H.db.swing then
        swingBox:Hide()
        return
    end
    swingBox:Show()
    local inCombat = UnitAffectingCombat("player")
    local _, ohs = UnitAttackSpeed("player")
    DrawSwing(mhBar, swing.mhNext, swing.mhSpeed, now, inCombat or now < swing.mhNext + 0.5)
    DrawSwing(ohBar, swing.ohNext, swing.ohSpeed, now, ohs and (inCombat or now < swing.ohNext + 0.5))
end

---------------------------------------------------------------------------
-- Atenuado fuera de combate
---------------------------------------------------------------------------
local function WantedAlpha()
    if not H.db.fade or H.unlocked then return 1 end
    if UnitAffectingCombat("player") then return 1 end
    if UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target") then return 1 end
    if UnitHealth("player") < UnitHealthMax("player") then return 1 end
    local pt = UnitPowerType("player")
    local p, pm = UnitPower("player"), UnitPowerMax("player")
    if pt == 1 or pt == 6 then
        if p > 0 then return 1 end
    elseif p < pm then
        return 1
    end
    if H.module and H.module.WantVisible and H.module:WantVisible() then return 1 end
    return H.db.fadeAlpha
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local driver = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")

local function UpdateAll()
    UpdateHealth()
    UpdatePower()
end

local function CheckVehicle()
    if UnitHasVehicleUI and UnitHasVehicleUI("player") then hud:Hide() else hud:Show() end
end

local acc, accP = 0, 0
local function OnUpdate(_, elapsed)
    if not hud:IsShown() then return end
    acc = acc + elapsed
    accP = accP + elapsed
    if acc < 0.025 then return end
    local dt = acc
    acc = 0
    local now = GetTime()
    UpdateSwing(now)
    if accP >= 0.1 then
        accP = 0
        UpdatePower()
    end
    local target = WantedAlpha()
    local a = hud:GetAlpha()
    if abs(a - target) > 0.01 then
        if a < target then a = min(target, a + dt * 5) else a = max(target, a - dt * 2) end
        hud:SetAlpha(a)
    end
end

ev:SetScript("OnEvent", function(self, event, ...)
    local arg1 = ...
    if event == "ADDON_LOADED" then
        if arg1 == "ForeverHUD" then
            ForeverHUDDB = ForeverHUDDB or {}
            H.db = CopyDefaults(defaults, ForeverHUDDB)
        end
    elseif event == "PLAYER_LOGIN" then
        if not H.db then
            ForeverHUDDB = ForeverHUDDB or {}
            H.db = CopyDefaults(defaults, ForeverHUDDB)
        end
        playerGUID = UnitGUID("player")
        H:Print("iniciando...")
        local ok, err = pcall(Build)
        if not ok then
            H:Print("|cffff4040ERROR al construir el HUD:|r " .. tostring(err))
            H:Print("Copiá este mensaje y pasáselo a Claude.")
            return
        end
        ApplyPosition()
        for _, e in ipairs({
            "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_DISPLAYPOWER",
            "UNIT_MANA", "UNIT_RAGE", "UNIT_ENERGY", "UNIT_RUNIC_POWER",
            "UNIT_MAXMANA", "UNIT_MAXRAGE", "UNIT_MAXENERGY", "UNIT_MAXRUNIC_POWER",
            "PLAYER_ENTERING_WORLD", "COMBAT_LOG_EVENT_UNFILTERED",
            "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE",
        }) do
            self:RegisterEvent(e)
        end
        hud:SetAlpha(1)
        hud:Show()
        UpdateAll()
        driver:SetScript("OnUpdate", OnUpdate)
        H:Print("v" .. H.version .. " cargado. Escribí /fhud para ver las opciones.")
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, subevent, srcGUID = ...
        if srcGUID == playerGUID and (subevent == "SWING_DAMAGE" or subevent == "SWING_MISSED") then
            OnPlayerSwing()
        end
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if arg1 == "player" then UpdateHealth() end
    elseif event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
        if arg1 == "player" then CheckVehicle() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        CheckVehicle()
        UpdateAll()
    else
        if arg1 == "player" then UpdatePower() end
    end
end)

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
local function OnOff(arg, cur)
    if arg == "on" then return true elseif arg == "off" then return false end
    return not cur
end

local function State(v) return v and "|cff40ff40activado|r" or "|cffff4040desactivado|r" end

SLASH_FOREVERHUD1 = "/fhud"
SLASH_FOREVERHUD2 = "/foreverhud"
SlashCmdList["FOREVERHUD"] = function(msg)
    local cmd, arg = (msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    arg = (arg or ""):lower()
    local db = H.db
    if cmd == "unlock" then
        H:SetLocked(false)
    elseif cmd == "lock" then
        H:SetLocked(true)
    elseif cmd == "scale" then
        local s = tonumber(arg)
        if s and s >= 0.5 and s <= 2 then
            db.scale = s
            hud:SetScale(s)
            H:Print("escala " .. s)
        else
            H:Print("uso: /fhud scale 0.5 - 2")
        end
    elseif cmd == "fade" then
        db.fade = OnOff(arg, db.fade); H:Print("atenuado fuera de combate " .. State(db.fade))
    elseif cmd == "swing" then
        db.swing = OnOff(arg, db.swing); H:Print("swing timer " .. State(db.swing))
    elseif cmd == "cd" then
        db.cds = OnOff(arg, db.cds); H:Print("cooldowns " .. State(db.cds))
        if H.module and H.module.Refresh then H.module:Refresh() end
    elseif cmd == "auras" then
        db.auras = OnOff(arg, db.auras); H:Print("barras de auras " .. State(db.auras))
        if H.module and H.module.Refresh then H.module:Refresh() end
    elseif cmd == "reset" then
        wipe(ForeverHUDDB)
        H.db = CopyDefaults(defaults, ForeverHUDDB)
        ApplyPosition()
        if H.module and H.module.Refresh then H.module:Refresh() end
        H:Print("configuración reiniciada.")
    else
        H:Print("comandos:")
        H:Print("  /fhud unlock | lock  - mover el HUD")
        H:Print("  /fhud scale 1.2      - tamaño (0.5 a 2)")
        H:Print("  /fhud fade on|off    - atenuar fuera de combate")
        H:Print("  /fhud swing on|off   - temporizador de golpe blanco")
        H:Print("  /fhud cd on|off      - fila de cooldowns")
        H:Print("  /fhud auras on|off   - barras de SnD / Ruptura / etc.")
        H:Print("  /fhud reset          - volver a la configuración por defecto")
    end
end
