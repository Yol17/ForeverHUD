-- ForeverHUD - UI\UnitFrames.lua
-- Marcos de jugador, objetivo, foco y objetivo del objetivo (paso 8.4).
-- Tres estilos (pagina Marcos):
--   compact  A: panel dorado sin retrato (nombre y nivel, vida grande, recurso fino)
--   round    B: retrato redondo con aro dorado encimado sobre las barras
--   blizzard C: el arte de Blizzard con numeros, colores y tus auras resaltadas
-- En A y B, ForeverHUD dibuja su propio marco como hijo del de Blizzard: el
-- de Blizzard queda con sus partes visibles ocultas (transparencia 0), pero
-- sigue recibiendo los clics (apuntar, menu) y se sigue viendo lo demas:
-- auras, combos, iconos de banda, JcJ y lider. El modo mover lo mueve igual.

local H = ForeverHUD
local F = {}
H:RegisterFeature("unitframes", F)

local floor, format, max, min = math.floor, string.format, math.max, math.min

H.defaults.unitframes = {
    enabled = true,
    style = "compact",    -- compact | round | blizzard
    text = "both",        -- both | value | pct | none
    classBars = true,     -- vida de los demas jugadores del color de su clase
    className = true,     -- nombre del color de la clase
    powerText = true,     -- numeros sobre la barra de recurso (mana con %)
    ownAuras = true,      -- resaltar tus auras en objetivo y foco
    tot = true,           -- mostrar el objetivo del objetivo
    focus = true,         -- tambien el foco
}

local function DB() return H.db.unitframes end
local Short = H.Short
local RING = "Interface\\AddOns\\ForeverHUD\\Media\\Ring"
local RING_BG = "Interface\\AddOns\\ForeverHUD\\Media\\RingBg"

---------------------------------------------------------------------------
-- Marcos de Blizzard: partes que se ocultan en A y B
---------------------------------------------------------------------------
local FRAMES = {
    player = { frame = "PlayerFrame", unit = "player", side = "left", hit = true,
        hide = { "PlayerFrameTexture", "PlayerFrameBackground", "PlayerPortrait", "PlayerName", "PlayerLevelText",
            "PlayerFrameHealthBar", "PlayerFrameManaBar", "PlayerStatusTexture", "PlayerFrameFlash",
            "PlayerAttackIcon", "PlayerAttackBackground", "PlayerAttackGlow", "PlayerRestIcon", "PlayerRestGlow", "PlayerStatusGlow",
            "PlayerFrameAlternateManaBar", "PlayerFrameHealthBarText", "PlayerFrameManaBarText",
            "PlayerFrameAlternateManaBarText" },
        bars = { "PlayerFrameHealthBar", "PlayerFrameManaBar" }, name = "PlayerName" },
    target = { frame = "TargetFrame", unit = "target", side = "right", hit = true,
        hide = { "TargetFrameTextureFrameTexture", "TargetFrameBackground", "TargetFrameNameBackground",
            "TargetFramePortrait", "TargetFrameTextureFrameName", "TargetFrameTextureFrameLevelText",
            "TargetFrameTextureFrameHighLevelTexture", "TargetFrameTextureFrameDeadText", "TargetFrameHealthBar",
            "TargetFrameManaBar", "TargetFrameFlash", "TargetFrameTextureFrameHealthBarText",
            "TargetFrameTextureFrameManaBarText", "TargetFrameHealthBarText", "TargetFrameManaBarText" },
        bars = { "TargetFrameHealthBar", "TargetFrameManaBar" }, name = "TargetFrameTextureFrameName" },
    focus = { frame = "FocusFrame", unit = "focus", side = "right", hit = true,
        hide = { "FocusFrameTextureFrameTexture", "FocusFrameBackground", "FocusFrameNameBackground",
            "FocusFramePortrait", "FocusFrameTextureFrameName", "FocusFrameTextureFrameLevelText",
            "FocusFrameTextureFrameHighLevelTexture", "FocusFrameTextureFrameDeadText", "FocusFrameHealthBar",
            "FocusFrameManaBar", "FocusFrameFlash", "FocusFrameTextureFrameHealthBarText",
            "FocusFrameTextureFrameManaBarText", "FocusFrameHealthBarText", "FocusFrameManaBarText" },
        bars = { "FocusFrameHealthBar", "FocusFrameManaBar" }, name = "FocusFrameTextureFrameName" },
    tot = { frame = "TargetFrameToT", unit = "targettarget", side = "left", small = true,
        hide = { "TargetFrameToTTextureFrameTexture", "TargetFrameToTBackground", "TargetFrameToTPortrait",
            "TargetFrameToTTextureFrameName", "TargetFrameToTTextureFrameDeadText", "TargetFrameToTHealthBar",
            "TargetFrameToTManaBar" },
        bars = { "TargetFrameToTHealthBar" }, name = "TargetFrameToTTextureFrameName" },
    focustot = { frame = "FocusFrameToT", unit = "focustarget", side = "left", small = true,
        hide = { "FocusFrameToTTextureFrameTexture", "FocusFrameToTBackground", "FocusFrameToTPortrait",
            "FocusFrameToTTextureFrameName", "FocusFrameToTTextureFrameDeadText", "FocusFrameToTHealthBar",
            "FocusFrameToTManaBar" },
        bars = { "FocusFrameToTHealthBar" }, name = "FocusFrameToTTextureFrameName" },
}
local ORDER = { "player", "target", "focus", "tot", "focustot" }
local UNIT_KEY = { player = "player", target = "target", focus = "focus", targettarget = "tot", focustarget = "focustot" }

local function Style()
    local db = DB()
    if not db.enabled then return "off" end
    return db.style
end

local function Enabled(key)
    if Style() == "off" then return false end
    if (key == "focus" or key == "focustot") and not DB().focus then return false end
    return _G[FRAMES[key].frame] ~= nil
end

local function Custom(key)
    local st = Style()
    if st ~= "compact" and st ~= "round" then return false end
    if not Enabled(key) then return false end
    -- En un vehiculo, el marco del jugador muestra el vehiculo: queda el de Blizzard
    if key == "player" and UnitHasVehicleUI and UnitHasVehicleUI("player") then return false end
    return true
end

---------------------------------------------------------------------------
-- Colores y textos
---------------------------------------------------------------------------
local function Hex(r, g, b) return format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end

local function ClassColor(unit)
    if not UnitIsPlayer(unit) then return nil end
    local _, class = UnitClass(unit)
    return class and RAID_CLASS_COLORS[class]
end

-- Vida: tuya verde; otros jugadores color de clase (opcional); PNJ por reaccion
local function HealthColor(unit, key)
    if not UnitIsConnected(unit) then return 0.5, 0.5, 0.5 end
    if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) and not UnitIsPlayer(unit) then return 0.55, 0.55, 0.55 end
    if UnitIsPlayer(unit) then
        if key ~= "player" and not UnitIsUnit(unit, "player") and DB().classBars then
            local c = ClassColor(unit)
            if c then return c.r, c.g, c.b end
        end
        return 0.15, 0.75, 0.2
    end
    local re = UnitReaction(unit, "player") or 4
    if re <= 3 then return 0.85, 0.15, 0.12 end
    if re == 4 then return 0.9, 0.75, 0.1 end
    return 0.15, 0.75, 0.2
end

local function PowerColor(unit)
    local pt, token = UnitPowerType(unit)
    local c = (PowerBarColor and (PowerBarColor[token] or PowerBarColor[pt])) or nil
    if c then return c.r, c.g, c.b end
    return 0.3, 0.5, 1
end

local function NameColor(unit)
    local c = DB().className and ClassColor(unit)
    if c then return c.r, c.g, c.b end
    if UnitIsPlayer(unit) then return 1, 1, 1 end
    local re = UnitReaction(unit, "player") or 4
    if re <= 3 then return 1, 0.35, 0.3 end
    if re == 4 then return 1, 0.85, 0.3 end
    return 0.5, 1, 0.5
end

local function ValueText(cur, maxv, mode)
    if not maxv or maxv <= 0 then return "" end
    local pct = floor(cur / maxv * 100 + 0.5)
    if mode == "pct" then return pct .. "%" end
    if mode == "value" then return Short(cur) .. " / " .. Short(maxv) end
    if mode == "short" then return Short(cur) .. "  " .. pct .. "%" end
    return Short(cur) .. " / " .. Short(maxv) .. "  " .. pct .. "%"
end

local CLASSIF = { elite = "Élite", rareelite = "Élite raro", rare = "Raro", worldboss = "Jefe" }

local function LevelText(unit)
    local lv = UnitLevel(unit)
    local txt, r, g, b
    if not lv or lv < 0 then
        txt, r, g, b = "??", 1, 0.2, 0.2
    else
        txt = tostring(lv)
        local c = GetQuestDifficultyColor and GetQuestDifficultyColor(lv)
        if c then r, g, b = c.r, c.g, c.b else r, g, b = 1, 0.82, 0 end
    end
    return Hex(r, g, b) .. txt .. "|r"
end

---------------------------------------------------------------------------
-- Marco propio
---------------------------------------------------------------------------
local function NewBar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture(H.BAR_TEX)
    b:SetMinMaxValues(0, 1)
    b:EnableMouse(false)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    b.bg:SetTexture(H.BAR_TEX)
    b.SetColor = function(self, r, g, bl)
        self:SetStatusBarColor(r, g, bl)
        self.bg:SetVertexColor(r * 0.2, g * 0.2, bl * 0.2, 0.9)
    end
    local over = CreateFrame("Frame", nil, b)
    over:SetAllPoints(b)
    over:SetFrameLevel(b:GetFrameLevel() + 2)
    b.text = over:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(H.FONT, 10, "OUTLINE")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    return b
end

local function Font(parent, size, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(H.FONT, size, "OUTLINE")
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function BuildDisplay(key)
    local c = FRAMES[key]
    local f = _G[c.frame]
    if not f or c.d then return end
    local d = CreateFrame("Frame", nil, f)
    d:SetAllPoints(f)
    d:SetFrameLevel(f:GetFrameLevel() + 1)
    d:EnableMouse(false)
    d.box = H:Panel(d, 10, 10, 10)
    d.box:SetFrameLevel(d:GetFrameLevel())
    d.health = NewBar(d.box)
    d.power = NewBar(d.box)
    d.name = Font(d.box, 11)
    d.level = Font(d.box, 11, "RIGHT")
    d.tag = Font(d.box, 9, "RIGHT")
    d.tag:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
    -- Retrato redondo (estilo B)
    d.pf = CreateFrame("Frame", nil, d)
    d.pf:SetFrameLevel(d.box:GetFrameLevel() + 4)
    d.pf:EnableMouse(false)
    d.pbg = d.pf:CreateTexture(nil, "BACKGROUND")
    d.pbg:SetTexture(RING_BG)
    d.pbg:SetAllPoints(d.pf)
    d.portrait = d.pf:CreateTexture(nil, "ARTWORK")
    d.ring = d.pf:CreateTexture(nil, "OVERLAY")
    d.ring:SetTexture(RING)
    d.ring:SetAllPoints(d.pf)
    d.badge = CreateFrame("Frame", nil, d.pf)
    d.badge:SetFrameLevel(d.pf:GetFrameLevel() + 2)
    d.badge:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    d.badge:SetBackdropColor(0.04, 0.04, 0.06, 0.95)
    d.badge:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    d.badgeText = Font(d.badge, 10, "CENTER")
    d.badgeText:SetPoint("CENTER", d.badge, "CENTER", 0, 0)
    d:Hide()
    c.d = d
end

-- Posiciones dentro del marco de Blizzard (232x100 los grandes, ~93x45 los chicos)
local function Layout(key)
    local c = FRAMES[key]
    local d = c.d
    if not d then return end
    local round = Style() == "round"
    local right = c.side == "right"
    local box, hb, pb = d.box, d.health, d.power
    box:ClearAllPoints(); hb:ClearAllPoints(); pb:ClearAllPoints()
    d.name:ClearAllPoints(); d.level:ClearAllPoints(); d.tag:ClearAllPoints(); d.pf:ClearAllPoints()

    if c.small then
        -- Objetivo del objetivo: nombre y vida (B con retrato chico)
        local px = round and 26 or 0
        box:SetWidth(96 - px)
        box:SetHeight(28)
        box:SetPoint("TOPLEFT", d, "TOPLEFT", 4 + px, -6)
        d.name:SetFont(H.FONT, 9, "OUTLINE")
        d.name:SetJustifyH("LEFT")
        d.name:SetPoint("TOPLEFT", box, "TOPLEFT", 5, -4)
        d.name:SetPoint("TOPRIGHT", box, "TOPRIGHT", -4, -4)
        d.name:SetHeight(10)
        hb:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 4, 4)
        hb:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -4, 4)
        hb:SetHeight(9)
        hb.text:SetFont(H.FONT, 8, "OUTLINE")
        pb:Hide(); d.level:Hide(); d.tag:Hide(); d.badge:Hide()
        if round then
            d.pf:SetWidth(34); d.pf:SetHeight(34)
            d.pf:SetPoint("RIGHT", box, "LEFT", 8, 0)
            d.portrait:ClearAllPoints()
            d.portrait:SetPoint("CENTER", d.pf, "CENTER", 0, 0)
            d.portrait:SetWidth(28); d.portrait:SetHeight(28)
            d.pf:Show()
        else
            d.pf:Hide()
        end
        return
    end

    pb:Show()
    d.name:SetFont(H.FONT, 11, "OUTLINE")
    hb.text:SetFont(H.FONT, round and 10 or 11, "OUTLINE")
    if not round then
        -- A: compacto, ocupa el lugar del retrato y las barras de Blizzard
        box:SetWidth(188)
        box:SetHeight(57)
        box:SetPoint("TOPLEFT", d, "TOPLEFT", right and 6 or 38, -22)
        d.pf:Hide(); d.badge:Hide()
        d.level:Show(); d.tag:Show()
        d.level:SetPoint("TOPRIGHT", box, "TOPRIGHT", -6, -5)
        d.tag:SetPoint("RIGHT", d.level, "LEFT", -4, 0)
        d.name:SetJustifyH("LEFT")
        d.name:SetPoint("TOPLEFT", box, "TOPLEFT", 6, -5)
        d.name:SetPoint("RIGHT", d.tag, "LEFT", -4, 0)
        d.name:SetHeight(12)
        hb:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -19)
        hb:SetPoint("TOPRIGHT", box, "TOPRIGHT", -4, -19)
        hb:SetHeight(18)
        pb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -2)
        pb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -2)
        pb:SetHeight(13)
        pb.text:SetFont(H.FONT, 9, "OUTLINE")
        return
    end
    -- B: retrato redondo encimado sobre la punta de las barras
    local P = 62
    d.pf:SetWidth(P); d.pf:SetHeight(P)
    d.portrait:ClearAllPoints()
    d.portrait:SetPoint("CENTER", d.pf, "CENTER", 0, 0)
    d.portrait:SetWidth(P * 0.84); d.portrait:SetHeight(P * 0.84)
    box:SetWidth(140)
    box:SetHeight(46)
    if right then
        d.pf:SetPoint("TOPLEFT", d, "TOPLEFT", 128, -14)
        box:SetPoint("RIGHT", d.pf, "CENTER", -14, -2)
    else
        d.pf:SetPoint("TOPLEFT", d, "TOPLEFT", 42, -14)
        box:SetPoint("LEFT", d.pf, "CENTER", 14, -2)
    end
    local inL, inR = right and 5 or 22, right and 22 or 5
    d.name:SetPoint("TOPLEFT", box, "TOPLEFT", inL + 1, -4)
    d.name:SetPoint("TOPRIGHT", box, "TOPRIGHT", -inR, -4)
    d.name:SetHeight(12)
    d.name:SetJustifyH(right and "RIGHT" or "LEFT")
    hb:SetPoint("TOPLEFT", box, "TOPLEFT", inL, -17)
    hb:SetPoint("TOPRIGHT", box, "TOPRIGHT", -inR, -17)
    hb:SetHeight(13)
    pb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -2)
    pb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -2)
    pb:SetHeight(10)
    pb.text:SetFont(H.FONT, 8, "OUTLINE")
    d.level:Hide()
    d.tag:Show()
    d.tag:SetPoint("BOTTOM", d.pf, "TOP", 0, 1)
    d.badge:SetWidth(30); d.badge:SetHeight(15)
    d.badge:ClearAllPoints()
    d.badge:SetPoint("CENTER", d.pf, "BOTTOM", 0, 5)
    d.badge:Show()
    d.pf:Show()
end

---------------------------------------------------------------------------
-- Actualizar el marco propio
---------------------------------------------------------------------------
local function UpdateDisplay(key)
    local c = FRAMES[key]
    local d = c.d
    if not d or not d:IsShown() then return end
    local unit = c.unit
    if not UnitExists(unit) then return end
    local mode = DB().text
    local round = Style() == "round"
    -- Vida
    local hp, hpMax = UnitHealth(unit), UnitHealthMax(unit)
    d.health:SetMinMaxValues(0, max(1, hpMax))
    d.health:SetValue(hp)
    d.health:SetColor(HealthColor(unit, key))
    if not UnitIsConnected(unit) then
        d.health.text:SetText("Desconectado")
    elseif UnitIsDeadOrGhost(unit) then
        d.health.text:SetText(UnitIsGhost(unit) and "Fantasma" or "Muerto")
    elseif mode == "none" then
        d.health.text:SetText("")
    elseif c.small then
        d.health.text:SetText(ValueText(hp, hpMax, "pct"))
    else
        -- En B la barra es mas corta: "12,3k  82%" en lugar de "12,3k / 15k  82%"
        d.health.text:SetText(ValueText(hp, hpMax, (round and mode == "both") and "short" or mode))
    end
    -- Recurso
    if not c.small then
        local pm = UnitPowerMax(unit)
        if pm and pm > 0 then
            local pv = UnitPower(unit)
            d.power:SetMinMaxValues(0, pm)
            d.power:SetValue(pv)
            d.power:SetColor(PowerColor(unit))
            if DB().powerText and mode ~= "none" and not UnitIsDeadOrGhost(unit) then
                -- Mana con % (lo que importa de un sanador); energia, ira y poder runico solo el valor
                local isMana = UnitPowerType(unit) == 0
                local pmode = (mode == "pct" and isMana) and "pct" or ((isMana and not round) and "both" or "value")
                if isMana and round then pmode = "short" end
                d.power.text:SetText(ValueText(pv, pm, pmode))
            else
                d.power.text:SetText("")
            end
        else
            d.power.text:SetText("")
            d.power:SetMinMaxValues(0, 1)
            d.power:SetValue(0)
            d.power:SetColor(0.3, 0.3, 0.3)
        end
    end
    -- Nombre, nivel, clasificacion
    d.name:SetText(UnitName(unit) or "")
    d.name:SetTextColor(NameColor(unit))
    if not c.small then
        local cl = CLASSIF[UnitClassification(unit) or ""]
        d.tag:SetText(cl or "")
        if round then d.badgeText:SetText(LevelText(unit)) else d.level:SetText(LevelText(unit)) end
    end
end

local function UpdatePortrait(key)
    local c = FRAMES[key]
    if c.d and Style() == "round" and UnitExists(c.unit) then SetPortraitTexture(c.d.portrait, c.unit) end
end

---------------------------------------------------------------------------
-- Ocultar o devolver las partes de Blizzard
---------------------------------------------------------------------------
local function BlizzParts(key, hidden)
    local c = FRAMES[key]
    for _, n in ipairs(c.hide) do
        local t = _G[n]
        if t then
            -- Blizzard le cambia la transparencia a algunas (el brillo de
            -- descanso y de combate late): si están ocultas, vuelven a 0
            if not t.fhudAlphaHook then
                t.fhudAlphaHook = true
                hooksecurefunc(t, "SetAlpha", function(self, a)
                    if self.fhudHidden and a and a > 0 then self:SetAlpha(0) end
                end)
            end
            t.fhudHidden = hidden and true or nil
            t:SetAlpha(hidden and 0 or 1)
        end
    end
end

-- Zona de clic del marco de Blizzard, ajustada al marco propio (fuera de combate)
local function HitRect(key, custom)
    local c = FRAMES[key]
    local f = _G[c.frame]
    if not c.hit or not f or InCombatLockdown() then return end
    if not custom then
        f:SetHitRectInsets(0, 0, 0, 0)
    elseif Style() == "compact" then
        if c.side == "right" then f:SetHitRectInsets(6, 38, 22, 21) else f:SetHitRectInsets(38, 6, 22, 21) end
    else
        if c.side == "right" then f:SetHitRectInsets(0, 36, 12, 22) else f:SetHitRectInsets(36, 0, 12, 22) end
    end
end

---------------------------------------------------------------------------
-- Estilo C (Blizzard con mejoras): numeros y colores sobre las barras de Blizzard
---------------------------------------------------------------------------
local function BlizzOverlay(key)
    local c = FRAMES[key]
    if c.small then return end
    local hb, mb = _G[c.bars[1]], _G[c.bars[2]]
    if not hb or not mb then return end
    if not c.ov then
        local o = {}
        local over = CreateFrame("Frame", nil, hb)
        over:SetAllPoints(hb)
        over:SetFrameLevel(hb:GetFrameLevel() + 3)
        o.h = Font(over, 10, "CENTER")
        o.h:SetPoint("CENTER", hb, "CENTER", 0, 0)
        local over2 = CreateFrame("Frame", nil, mb)
        over2:SetAllPoints(mb)
        over2:SetFrameLevel(mb:GetFrameLevel() + 3)
        o.m = Font(over2, 9, "CENTER")
        o.m:SetPoint("CENTER", mb, "CENTER", 0, 0)
        c.ov = o
    end
    local o = c.ov
    local unit = c.unit
    local on = Style() == "blizzard" and Enabled(key) and UnitExists(unit) and DB().text ~= "none"
    for _, n in ipairs({ c.bars[1] .. "Text", c.bars[2] .. "Text",
        c.frame .. "TextureFrameHealthBarText", c.frame .. "TextureFrameManaBarText" }) do
        local t = _G[n]
        if t then t:SetAlpha(on and 0 or 1) end
    end
    if not on then o.h:SetText(""); o.m:SetText(""); return end
    if UnitIsDeadOrGhost(unit) then
        o.h:SetText(UnitIsGhost(unit) and "Fantasma" or "Muerto")
    else
        o.h:SetText(ValueText(UnitHealth(unit), UnitHealthMax(unit), DB().text))
    end
    local pm = UnitPowerMax(unit)
    o.m:SetText(pm and pm > 0 and ValueText(UnitPower(unit), pm, DB().text == "pct" and "pct" or "value") or "")
    local cc = ClassColor(unit)
    if cc and DB().classBars and key ~= "player" then hb:SetStatusBarColor(cc.r, cc.g, cc.b) end
    local nm = _G[c.name]
    if nm and cc and DB().className then nm:SetTextColor(cc.r, cc.g, cc.b) end
end

---------------------------------------------------------------------------
-- Tus auras en el objetivo y el foco
---------------------------------------------------------------------------
local MINE = { player = true, pet = true, vehicle = true }

local function UpdateAuras(frame)
    if not frame or not frame.unit then return end
    local key = (frame == TargetFrame and "target") or (frame == FocusFrame and "focus")
    if not key then return end
    local show = Enabled(key) and DB().ownAuras
    local name = frame:GetName()
    for _, kind in ipairs({ "Buff", "Debuff" }) do
        local maxN = (kind == "Buff" and (MAX_TARGET_BUFFS or 32)) or (MAX_TARGET_DEBUFFS or 16)
        local fn = kind == "Buff" and UnitBuff or UnitDebuff
        for i = 1, maxN do
            local btn = _G[name .. kind .. i]
            if not btn then break end
            local g = btn.fhudGlow
            if btn:IsShown() then
                local _, _, _, _, _, _, _, caster = fn(frame.unit, i)
                if show and caster and MINE[caster] then
                    if not g then
                        g = btn:CreateTexture(nil, "OVERLAY")
                        g:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
                        g:SetBlendMode("ADD")
                        g:SetPoint("CENTER", btn, "CENTER", 0, 0)
                        btn.fhudGlow = g
                    end
                    local w = btn:GetWidth() or 17
                    g:SetWidth(w * 1.9)
                    g:SetHeight(w * 1.9)
                    g:SetVertexColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
                    g:Show()
                elseif g then
                    g:Hide()
                end
            elseif g then
                g:Hide()
            end
        end
    end
end

---------------------------------------------------------------------------
-- Aplicar
---------------------------------------------------------------------------
local function Apply(key)
    local c = FRAMES[key]
    if not _G[c.frame] then return end
    local custom = Custom(key)
    BuildDisplay(key)
    BlizzParts(key, custom)
    HitRect(key, custom)
    if custom then
        Layout(key)
        c.d:Show()
        UpdatePortrait(key)
        UpdateDisplay(key)
    elseif c.d then
        c.d:Hide()
    end
    BlizzOverlay(key)
end

local function ApplyAll()
    for _, k in ipairs(ORDER) do
        local ok, err = pcall(Apply, k)
        if not ok and not F.warned then
            F.warned = true
            H:Print("|cffff4040ERROR en los marcos (" .. k .. "):|r " .. tostring(err))
        end
    end
end

local function UpdateKey(key)
    if Custom(key) then UpdateDisplay(key) else BlizzOverlay(key) end
end

function F:Create()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_MANA", "UNIT_RAGE", "UNIT_ENERGY", "UNIT_FOCUS",
        "UNIT_RUNIC_POWER", "UNIT_MAXMANA", "UNIT_MAXRAGE", "UNIT_MAXENERGY", "UNIT_MAXFOCUS", "UNIT_MAXRUNIC_POWER",
        "UNIT_DISPLAYPOWER", "UNIT_PORTRAIT_UPDATE", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION",
        "UNIT_CLASSIFICATION_CHANGED", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_TARGET",
        "PLAYER_ENTERING_WORLD", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "PLAYER_REGEN_ENABLED" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_TARGET_CHANGED" then
            Apply("target"); Apply("tot")
        elseif event == "PLAYER_FOCUS_CHANGED" then
            Apply("focus"); Apply("focustot")
        elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
            ApplyAll()
        elseif event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
            if unit == "player" then H:After(0.3, function() Apply("player") end) end
        elseif event == "UNIT_TARGET" then
            if unit == "target" then UpdateKey("tot") elseif unit == "focus" then UpdateKey("focustot") end
        elseif unit and UNIT_KEY[unit] then
            local key = UNIT_KEY[unit]
            if event == "UNIT_PORTRAIT_UPDATE" then UpdatePortrait(key) end
            UpdateKey(key)
        end
    end)
    -- El objetivo del objetivo no tiene eventos propios: se repasa seguido
    local acc = 0
    ev:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.25 then return end
        acc = 0
        for _, k in ipairs({ "tot", "focustot" }) do
            local c = FRAMES[k]
            if c.d and c.d:IsShown() and UnitExists(c.unit) then
                local g = UnitGUID(c.unit)
                if g ~= c.lastGUID then c.lastGUID = g; UpdatePortrait(k) end
                UpdateDisplay(k)
            end
        end
    end)
    -- En el estilo C, Blizzard recolorea sus barras: se reaplica lo propio
    if HealthBar_OnValueChanged then
        hooksecurefunc("HealthBar_OnValueChanged", function(bar)
            if Style() ~= "blizzard" then return end
            for _, k in ipairs({ "player", "target", "focus" }) do
                if _G[FRAMES[k].bars[1]] == bar then BlizzOverlay(k) end
            end
        end)
    end
    if UnitFrame_Update then
        hooksecurefunc("UnitFrame_Update", function(self)
            for _, k in ipairs(ORDER) do if _G[FRAMES[k].frame] == self then UpdateKey(k) end end
        end)
    end
    if TargetFrame_UpdateAuras then hooksecurefunc("TargetFrame_UpdateAuras", UpdateAuras) end
    for _, k in ipairs({ "tot", "focustot" }) do
        local f = _G[FRAMES[k].frame]
        if f then f:HookScript("OnShow", function() Apply(k) end) end
    end
    ApplyAll()
end

function F:Refresh()
    local db = DB()
    if db.enabled and db.tot and GetCVar and GetCVar("showTargetOfTarget") ~= "1" and not InCombatLockdown() then
        SetCVar("showTargetOfTarget", "1")
        if TargetFrame_UpdateToT then pcall(TargetFrame_UpdateToT, TargetFrame) end
    end
    ApplyAll()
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
        y = y - 34
        C:Dropdown(p, 20, y, "Estilo", 220, {
            { text = "A. Compacto (sin retrato)", value = "compact" },
            { text = "B. Retrato redondo", value = "round" },
            { text = "C. Blizzard con mejoras", value = "blizzard" },
        }, function() return db().style end, function(v)
            db().style = v
            if InCombatLockdown() then H:Print("el área de clic de los marcos se ajusta al salir de combate.") end
            F:Refresh()
        end)
        y = y - 46
        C:Text(p, 20, y, "|cff999999A y B dibujan un marco propio encima del de Blizzard: los clics, el menú, " ..
            "tus auras, los combos y los íconos de banda siguen siendo los de Blizzard. En un vehículo se ve el de Blizzard.|r")
        y = y - 40
        C:Dropdown(p, 20, y, "Vida y recurso", 220, {
            { text = "Valor y %  (12,3k / 15k 82%)", value = "both" },
            { text = "Solo valor  (12,3k / 15k)", value = "value" },
            { text = "Solo %  (82%)", value = "pct" },
            { text = "Nada", value = "none" },
        }, function() return db().text end, Set("text"))
        y = y - 50
        C:Check(p, 0, y, "Números sobre la barra de recurso", function() return db().powerText end, Set("powerText"),
            "Maná con valor y % (para ver cuánto le queda al sanador); energía, ira y poder rúnico con el valor.")
        y = y - 26
        C:Check(p, 0, y, "Vida de los demás jugadores del color de su clase", function() return db().classBars end,
            Set("classBars"), "La tuya siempre es verde, para no confundirla con la energía o la ira. " ..
            "Los PNJ van por reacción: rojo enemigo, amarillo neutral, verde amistoso; gris si lo tocó otro.")
        y = y - 26
        C:Check(p, 0, y, "Nombre del color de la clase", function() return db().className end, Set("className"))
        y = y - 26
        C:Check(p, 0, y, "Resaltar tus auras en el objetivo y el foco", function() return db().ownAuras end, Set("ownAuras"),
            "Borde dorado en tus debuffs (Ruptura, Veneno mortal...) y en tus buffs (Renovar, Rejuvenecimiento...).")
        y = y - 26
        C:Check(p, 0, y, "Mostrar el objetivo del objetivo", function() return db().tot end, Set("tot"),
            "Activa la opción del juego \"Objetivo del objetivo\". Con el mismo estilo que los otros marcos.")
        y = y - 26
        C:Check(p, 0, y, "También el foco (y su objetivo)", function() return db().focus end, Set("focus"))
        y = y - 34
        C:Text(p, 0, y, "|cff999999Para moverlos o cambiarles el tamaño: modo mover (marcos de jugador, objetivo y foco).|r")
    end } }
end
