-- ForeverHUD - Combat\CastBar.lua
-- Barra de casteo del objetivo y del foco, con el estilo de ForeverHUD.
-- Dorado = se puede interrumpir. Gris con escudo = no se puede.
-- Rojo = esta en tu lista de casteos peligrosos.
-- Aviso de interrupcion (Patada en picaro; la interrupcion de cada clase en
-- las demas): si el objetivo castea algo interrumpible y la tenes lista, la
-- barra se ilumina y suena. Si esta en recarga, muestra cuanto le falta
-- (verde si llega antes de que termine el casteo, rojo si no).
-- Solo informa: el boton lo apretas vos.

local H = ForeverHUD
local F = {}
H:RegisterFeature("castbar", F)

local floor, min, max, abs, format = math.floor, math.min, math.max, math.abs, string.format
local GetTime = GetTime

H.defaults.pos.castTarget = { "CENTER", "CENTER", 0, -130 }
H.defaults.pos.castFocus  = { "CENTER", "CENTER", -300, -130 }
H.defaults.castbar = {
    enabled = true,
    target = true,
    focus = true,
    onlyHostile = true,     -- solo enemigos
    icon = true,
    focusName = true,       -- en el foco, el nombre de quien castea
    hideBlizz = false,      -- ocultar las barras de Blizzard del objetivo y del foco
    tW = 260, tH = 22,      -- objetivo: ancho y alto
    fW = 200, fH = 16,      -- foco
    colInt  = { 0.95, 0.75, 0.20 },
    colLock = { 0.55, 0.55, 0.58 },
    colDanger = { 1.00, 0.22, 0.18 },
    kick = true,            -- iluminar y sonar con la interrupcion lista
    kickSound = "raid",
    kickText = false,       -- ademas, texto grande en el centro
    kickFocus = true,       -- tambien con el foco
    kickRange = true,       -- solo si estas al alcance
    kickCD = true,          -- mostrar cuanto le falta
    danger = true,          -- avisar los casteos de la lista
    dangerSound = "alarm",
    dangerText = true,
    list = {},              -- casteos peligrosos: { id, name }
}

local function DB() return H.db.castbar end

-- Interrupciones por clase (IDs; los nombres se leen del juego)
local INTERRUPTS = {
    ROGUE       = { 1766 },          -- Patada
    WARRIOR     = { 6552, 72 },      -- Zurrar, Azote de escudo
    SHAMAN      = { 57994 },         -- Corte de viento
    MAGE        = { 2139 },          -- Contrahechizo
    DEATHKNIGHT = { 47528 },         -- Helada mental
    HUNTER      = { 34490 },         -- Disparo silenciador (talento)
    PRIEST      = { 15487 },         -- Silencio (talento)
    DRUID       = { 16979 },         -- Cargar salvaje (oso)
}

local SHIELD_ICON = "Interface\\Icons\\INV_Shield_06"
local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"

---------------------------------------------------------------------------
-- Sonidos (los mismos que las alertas)
---------------------------------------------------------------------------
local function Sounds()
    return H.ALERT_SOUNDS or { { key = "none", text = "Sin sonido" } }
end

local function SoundByKey(key)
    for i, s in ipairs(Sounds()) do
        if s.key == key then return s, i end
    end
    return Sounds()[1], 1
end

local function Play(key)
    if H.PlayAlertSound then H.PlayAlertSound(key) end
end

local function Alerts() return H.features.alerts end

---------------------------------------------------------------------------
-- Interrupcion de tu clase
---------------------------------------------------------------------------
local kicks = {}   -- nombres de las interrupciones que conoces

function F:ScanSpells()
    wipe(kicks)
    for _, id in ipairs(INTERRUPTS[self.class] or {}) do
        local name = GetSpellInfo(id)
        -- Con el nombre, GetSpellInfo solo responde si esta en tu libro de hechizos
        if name and GetSpellInfo(name) then kicks[#kicks + 1] = name end
    end
    self.kickLabel = kicks[1] or (INTERRUPTS[self.class] and GetSpellInfo(INTERRUPTS[self.class][1])) or "Interrupción"
end

-- Estado de la mejor interrupcion para la unidad:
-- ready, nombre, texto de estado, color del texto
local function KickStatus(unit, castLeft, now)
    local best
    for _, name in ipairs(kicks) do
        local s = { name = name }
        local start, dur = GetSpellCooldown(name)
        s.cd = (start and start > 0 and dur and dur > 1.5) and (start + dur - now) or 0
        local usable, noMana = IsUsableSpell(name)
        s.noMana = noMana and true or false
        s.unusable = not usable and not noMana
        s.range = IsSpellInRange(name, unit) -- 1, 0 o nil (sin dato)
        s.ready = s.cd <= 0 and usable and (not DB().kickRange or s.range ~= 0)
        if not best then
            best = s
        elseif s.ready and not best.ready then
            best = s
        elseif not best.ready and not s.unusable and (best.unusable or s.cd < best.cd) then
            best = s
        end
    end
    if not best then return false end
    if best.ready then
        return true, best.name, "¡" .. best.name .. " lista!", { 0.4, 1, 0.4 }
    elseif best.cd > 0 then
        local ok = best.cd < castLeft
        return false, best.name, format("%s: %.1f s", best.name, best.cd), ok and { 0.4, 1, 0.4 } or { 1, 0.35, 0.3 }
    elseif best.noMana then
        return false, best.name, best.name .. ": sin " .. (H.POWER_NAMES[UnitPowerType("player")] or "recurso"), { 1, 0.6, 0.2 }
    elseif best.unusable then
        return false, best.name, best.name .. ": no disponible ahora", { 0.7, 0.7, 0.7 }
    else
        return false, best.name, best.name .. ": fuera de alcance", { 1, 0.6, 0.2 }
    end
end

---------------------------------------------------------------------------
-- Lista de casteos peligrosos
---------------------------------------------------------------------------
F.recent = {}   -- casteos enemigos vistos en esta sesion

local function IsDanger(name)
    if not name then return false end
    local l = name:lower()
    for _, e in ipairs(DB().list) do
        if e.name and e.name:lower() == l then return true end
    end
    -- Para el modulo de mazmorras (etapa 7): F.extraDanger[nombre] = true
    return F.extraDanger and F.extraDanger[name] or false
end

local function Remember(name, icon)
    if not name or IsDanger(name) then return end
    local r = F.recent
    for i = #r, 1, -1 do
        if r[i].name == name then tremove(r, i) end
    end
    tinsert(r, 1, { name = name, icon = icon })
    while #r > 12 do tremove(r) end
    if F.listPage and F.listPage:IsVisible() and F.listPage.refresh then F.listPage.refresh() end
end

function F:AddEntry(txt, icon)
    txt = (txt or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if txt == "" then return end
    local e
    local id = tonumber(txt)
    if id then
        local name, _, ic = GetSpellInfo(id)
        if not name then
            H:Print("no hay ningún hechizo con el ID " .. id .. ".")
            return
        end
        e = { id = id, name = name, icon = ic }
    else
        e = { name = txt, icon = icon }
    end
    for _, x in ipairs(DB().list) do
        if x.name and x.name:lower() == e.name:lower() then
            H:Print(e.name .. " ya está en la lista.")
            return
        end
    end
    tinsert(DB().list, e)
    for i = #F.recent, 1, -1 do
        if F.recent[i].name:lower() == e.name:lower() then tremove(F.recent, i) end
    end
    return e
end

---------------------------------------------------------------------------
-- Barras
---------------------------------------------------------------------------
local bars = {}     -- bars.target, bars.focus

local function NewBar(unit, label, moverKey)
    local b = CreateFrame("Frame", "ForeverHUDCast" .. (unit == "target" and "Target" or "Focus"), UIParent)
    b:SetFrameStrata("MEDIUM")
    b:EnableMouse(false)
    b.unit, b.label, b.moverKey = unit, label, moverKey

    -- Icono del hechizo, con escudo si no se puede interrumpir
    local ib = H:Panel(b, 20, 20, 8)
    ib:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    local icon = ib:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", ib, "TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", ib, "BOTTOMRIGHT", -3, 3)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local shield = ib:CreateTexture(nil, "OVERLAY")
    shield:SetTexture(SHIELD_ICON)
    shield:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    shield:SetPoint("BOTTOMRIGHT", ib, "BOTTOMRIGHT", 2, -2)
    b.iconBox, b.icon, b.shield = ib, icon, shield

    local bar = H:Bar(b, 200, 16, 1, 1, 1)
    b.bar = bar
    bar.text:ClearAllPoints()
    bar.text:SetPoint("LEFT", bar.bar, "LEFT", 4, 0)
    bar.text:SetJustifyH("LEFT")

    local spark = bar.over:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(SPARK)
    spark:SetBlendMode("ADD")
    spark:SetWidth(14)
    b.spark = spark

    -- Brillo cuando la interrupcion esta lista
    local glow = CreateFrame("Frame", nil, b)
    glow:SetPoint("TOPLEFT", b, "TOPLEFT", -7, 7)
    glow:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 7, -7)
    glow:SetFrameLevel(bar:GetFrameLevel() + 4)
    glow:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    glow:SetBackdropBorderColor(0.5, 1, 0.5, 1)
    glow:EnableMouse(false)
    local fill = glow:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", bar.bar, "TOPLEFT", 0, 0)
    fill:SetPoint("BOTTOMRIGHT", bar.bar, "BOTTOMRIGHT", 0, 0)
    fill:SetTexture(H.FLAT)
    fill:SetBlendMode("ADD")
    fill:SetVertexColor(0.5, 1, 0.5, 0.18)
    glow:Hide()
    b.glow = glow

    -- Estado de la interrupcion, debajo de la barra
    local kt = b:CreateFontString(nil, "OVERLAY")
    kt:SetFont(H.FONT, 11, "OUTLINE")
    kt:SetPoint("TOP", bar, "BOTTOM", 0, -1)
    b.kickText = kt

    b:Hide()
    return b
end

function F:LayoutBar(b)
    local db = DB()
    local w = b.unit == "target" and db.tW or db.fW
    local h = b.unit == "target" and db.tH or db.fH
    local fs = max(9, min(16, floor(h * 0.6)))
    local iw = db.icon and (h + 6 - 1) or 0
    b.bar:SetWidth(w + 6)
    b.bar.width = w
    b.bar:SetBarHeight(h, fs)
    b.bar:ClearAllPoints()
    b.bar:SetPoint("TOPLEFT", b, "TOPLEFT", iw, 0)
    b.bar.text:SetWidth(w - 44)
    b.bar.text:SetHeight(h)
    b.iconBox:SetWidth(h + 6)
    b.iconBox:SetHeight(h + 6)
    b.shield:SetWidth(max(10, floor(h * 0.65)))
    b.shield:SetHeight(max(10, floor(h * 0.65)))
    if db.icon then b.iconBox:Show() else b.iconBox:Hide() end
    b.spark:SetHeight(h * 2)
    b:SetWidth(iw + w + 6)
    b:SetHeight(h + 6)
end

local function Colorize(b)
    local s, db = b.state, DB()
    local c
    if s.danger then c = db.colDanger
    elseif s.notInt then c = db.colLock
    else c = db.colInt end
    b.bar:SetColor(c[1], c[2], c[3])
    b.icon:SetDesaturated(s.notInt and true or false)
    if s.notInt then b.shield:Show() else b.shield:Hide() end
end

local function Shown(b)
    local db = DB()
    if not db.enabled then return false end
    if b.unit == "target" then return db.target end
    return db.focus
end

-- Lee el casteo de la unidad y arma el estado
function F:ReadUnit(b)
    if b.state and (b.state.test or b.state.preview) then return end
    local unit = b.unit
    if not Shown(b) or not UnitExists(unit) or UnitIsUnit(unit, "player")
        or (DB().onlyHostile and not UnitCanAttack("player", unit)) then
        b.state = nil
        b:Hide()
        return
    end
    local channel = false
    local name, _, text, icon, st, et, _, castID, notInt = UnitCastingInfo(unit)
    if not name then
        name, _, text, icon, st, et, _, notInt = UnitChannelInfo(unit)
        castID = nil
        channel = true
    end
    if not name or not st or not et then
        if b.state and b.state.mode == "cast" then b.state = nil; b:Hide() end
        return
    end
    local guid = UnitGUID(unit)
    local old = b.state
    local same = old and old.mode == "cast" and old.guid == guid and old.name == name
        and ((castID and old.castID == castID) or (not castID and old.channel == channel and abs((old.startT or 0) - st / 1000) < 1))
    local s = same and old or {}
    s.mode = "cast"
    s.name, s.icon, s.channel, s.castID, s.guid = name, icon, channel, castID, guid
    s.startT, s.endT = st / 1000, et / 1000
    s.notInt = notInt and true or false
    s.danger = IsDanger(name)
    s.hostile = UnitCanAttack("player", unit) and true or false
    s.who = UnitName(unit)
    b.state = s
    b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    Colorize(b)
    b:SetAlpha(1)
    b:Show()
    if not same then
        if s.hostile then Remember(name, icon) end
        if s.danger and DB().danger and s.hostile then
            Play(DB().dangerSound)
            if DB().dangerText and Alerts() then
                local c = DB().colDanger
                Alerts():Show("¡" .. name .. "!", c)
                Alerts():Flash(c)
            end
        end
    end
end

local CUT_COLOR = { 0.3, 1, 0.3 }

-- Lo cortaste vos (el registro de combate puede llegar antes o despues)
local function MarkCut(b)
    local s = b.state
    s.byMe = GetTime()
    if s.mode == "fade" and GetTime() - s.fadeStart < 0.5 and s.result ~= "¡Cortado!" then
        s.result, s.resultColor, s.hold = "¡Cortado!", CUT_COLOR, 0.8
        b.bar:SetColor(CUT_COLOR[1], CUT_COLOR[2], CUT_COLOR[3])
        b.bar.text:SetText(s.result)
        b.bar.rtext:SetText("")
    end
end

-- Termino: exito, fallo o interrupcion (se ve un momento y se desvanece)
function F:EndCast(b, kind)
    local s = b.state
    if not s then return end
    if s.mode == "fade" then
        -- Un canalizado cortado avisa el fin primero y la interrupcion despues
        if kind == "interrupted" and not s.result and not s.test and GetTime() - s.fadeStart < 0.3 then
            s.mode = "cast"
        else
            return
        end
    end
    if s.mode ~= "cast" then return end
    s.mode = "fade"
    s.fadeStart = GetTime()
    b.glow:Hide()
    b.kickText:SetText("")
    if kind == "interrupted" then
        if s.byMe and GetTime() - s.byMe < 1 then
            s.result, s.resultColor = "¡Cortado!", CUT_COLOR
        else
            s.result, s.resultColor = INTERRUPTED or "Interrumpido", { 1, 0.25, 0.25 }
        end
        b.bar:SetColor(s.resultColor[1], s.resultColor[2], s.resultColor[3])
        s.hold = 0.8
    elseif kind == "failed" then
        s.result, s.resultColor = FAILED or "Fallido", { 1, 0.25, 0.25 }
        b.bar:SetColor(1, 0.25, 0.25)
        s.hold = 0.6
    else
        s.result = nil
        s.hold = 0.15
    end
    b.bar.bar:SetValue(1)
    b.spark:Hide()
    if s.result then
        b.bar.text:SetText(s.result)
        b.bar.rtext:SetText("")
    end
end

local function UpdateBar(b, now)
    local s = b.state
    if not s then b:Hide(); return end
    local db = DB()
    if s.mode == "fade" then
        local t = now - s.fadeStart - (s.hold or 0)
        if t >= 0.4 then
            b.state = nil
            b:Hide()
            if s.test then F:ReadUnit(b) end
        elseif t > 0 then
            b:SetAlpha(1 - t / 0.4)
        end
        return
    end
    if s.preview then return end
    local dur = s.endT - s.startT
    if dur <= 0 then dur = 0.001 end
    if now > s.endT + 0.3 then -- sin evento de fin: se cierra solo
        F:EndCast(b, "done")
        return
    end
    local left = max(0, s.endT - now)
    local v = s.channel and (left / dur) or ((now - s.startT) / dur)
    v = max(0, min(1, v))
    b.bar.bar:SetValue(v)
    b.spark:Show()
    b.spark:ClearAllPoints()
    b.spark:SetPoint("CENTER", b.bar.bar, "LEFT", b.bar.width * v, 0)
    local label = s.name
    if b.unit == "focus" and db.focusName and s.who then label = label .. "  |cffbbbbbb" .. s.who .. "|r" end
    b.bar.text:SetText(label)
    b.bar.rtext:SetText(format("%.1f", left))

    -- Interrupcion
    local wantKick = db.kick and (s.hostile or s.test) and not s.notInt
        and (b.unit == "target" or db.kickFocus) and (#kicks > 0 or s.test)
    local ready, txt, col = false, nil, nil
    if wantKick then
        if s.test then
            ready, txt, col = true, "¡" .. F.kickLabel .. " lista!", { 0.4, 1, 0.4 }
        else
            local _
            ready, _, txt, col = KickStatus(b.unit, left, now)
        end
    end
    if txt and (ready or db.kickCD) then
        b.kickText:SetText(txt)
        b.kickText:SetTextColor(col[1], col[2], col[3])
    else
        b.kickText:SetText("")
    end
    if ready then
        b.glow:Show()
        b.glow:SetAlpha(0.55 + 0.45 * math.sin(now * 8))
        if not s.alerted then
            s.alerted = true
            Play(db.kickSound)
            if db.kickText and Alerts() then
                local c = { 0.4, 1, 0.4 }
                Alerts():Show("¡" .. (F.kickLabel or "Interrumpí") .. "!", c)
                Alerts():Flash(c)
            end
        end
    else
        b.glow:Hide()
    end
end

---------------------------------------------------------------------------
-- Ocultar las barras de Blizzard del objetivo y del foco (opcional)
---------------------------------------------------------------------------
local hooked
local function BlizzBars()
    return { _G.TargetFrameSpellBar, _G.FocusFrameSpellBar }
end

function F:ApplyBlizz()
    local on = DB().enabled and DB().hideBlizz
    for _, f in ipairs(BlizzBars()) do
        if f then
            if not hooked then
                f:HookScript("OnShow", function(self) if DB().enabled and DB().hideBlizz then self:Hide() end end)
            end
            if on then f:Hide() end
        end
    end
    hooked = true
end

---------------------------------------------------------------------------
-- Prueba y vista previa (modo mover)
---------------------------------------------------------------------------
function F:Test()
    local b = bars.target
    if not b then return end
    if not Shown(b) then
        H:Print("la barra del objetivo está apagada (Combate > Casteo e interrupción).")
        return
    end
    local name, _, icon = GetSpellInfo(133) -- Bola de Fuego
    local now = GetTime()
    b.state = { mode = "cast", test = true, name = name or "Bola de Fuego", icon = icon,
        startT = now, endT = now + 3, hostile = true, who = "Prueba" }
    b.icon:SetTexture(icon)
    Colorize(b)
    b:SetAlpha(1)
    b:Show()
end

local function Preview(b, on)
    if on then
        if not Shown(b) then return end
        if b.state and b.state.mode == "cast" and not b.state.preview then return end
        local name, _, icon = GetSpellInfo(b.unit == "target" and 133 or 116) -- Bola de Fuego / Descarga de Escarcha
        b.state = { mode = "cast", preview = true, name = name, icon = icon }
        b.icon:SetTexture(icon)
        Colorize(b)
        b.bar.bar:SetValue(0.6)
        b.spark:Hide()
        b.glow:Hide()
        b.bar.text:SetText(b.label .. ": " .. (name or ""))
        b.bar.rtext:SetText("1.2")
        b.kickText:SetText("")
        b:SetAlpha(1)
        b:Show()
    elseif b.state and b.state.preview then
        b.state = nil
        b:Hide()
        F:ReadUnit(b)
    end
end

function F:OnMoveMode(on)
    for _, b in pairs(bars) do Preview(b, on) end
end

---------------------------------------------------------------------------
-- Construccion y eventos
---------------------------------------------------------------------------
local UNIT_EVENTS = {
    UNIT_SPELLCAST_START = "read", UNIT_SPELLCAST_DELAYED = "read",
    UNIT_SPELLCAST_CHANNEL_START = "read", UNIT_SPELLCAST_CHANNEL_UPDATE = "read",
    UNIT_SPELLCAST_INTERRUPTIBLE = "read", UNIT_SPELLCAST_NOT_INTERRUPTIBLE = "read",
    UNIT_SPELLCAST_STOP = "done", UNIT_SPELLCAST_CHANNEL_STOP = "done",
    UNIT_SPELLCAST_FAILED = "failed", UNIT_SPELLCAST_INTERRUPTED = "interrupted",
}

function F:Create()
    local _, class = UnitClass("player")
    self.class = class
    self.playerGUID = UnitGUID("player")
    self:ScanSpells()

    bars.target = NewBar("target", "Objetivo", "castTarget")
    bars.focus = NewBar("focus", "Foco", "castFocus")
    H:RegisterMover("castTarget", "Casteo del objetivo", bars.target,
        function() return DB().enabled and DB().target end)
    H:RegisterMover("castFocus", "Casteo del foco", bars.focus,
        function() return DB().enabled and DB().focus end)

    local ev = CreateFrame("Frame")
    for e in pairs(UNIT_EVENTS) do ev:RegisterEvent(e) end
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_ENTERING_WORLD",
        "SPELLS_CHANGED", "COMBAT_LOG_EVENT_UNFILTERED" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, ...)
        local what = UNIT_EVENTS[event]
        if what then
            local unit = ...
            local b = bars[unit]
            if not b then return end
            if b.state and (b.state.test or b.state.preview) then return end
            if what == "read" then
                F:ReadUnit(b)
            else
                local s = b.state
                -- Si el evento trae el ID del casteo, tiene que ser el mismo
                local id = select(4, ...)
                if s and s.castID and type(id) == "number" and id ~= s.castID then return end
                if s and s.mode == "cast" then
                    -- Cada fin tiene que corresponder a lo que se esta mostrando
                    if event == "UNIT_SPELLCAST_CHANNEL_STOP" and not s.channel then return end
                    if event == "UNIT_SPELLCAST_STOP" and s.channel then return end
                    if event == "UNIT_SPELLCAST_FAILED" and s.channel then return end
                end
                F:EndCast(b, what)
            end
        elseif event == "PLAYER_TARGET_CHANGED" then
            F:ReadUnit(bars.target)
        elseif event == "PLAYER_FOCUS_CHANGED" then
            F:ReadUnit(bars.focus)
        elseif event == "PLAYER_ENTERING_WORLD" then
            F:ScanSpells()
            F:ReadUnit(bars.target)
            F:ReadUnit(bars.focus)
        elseif event == "SPELLS_CHANGED" then
            F:ScanSpells()
        elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
            local _, sub, srcGUID, _, _, dstGUID = ...
            if sub == "SPELL_INTERRUPT" and srcGUID == F.playerGUID then
                for _, b in pairs(bars) do
                    if b.state and b.state.guid == dstGUID and not b.state.test then MarkCut(b) end
                end
            end
        end
    end)

    local acc = 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.02 then return end
        acc = 0
        local now = GetTime()
        for _, b in pairs(bars) do
            if b:IsShown() then UpdateBar(b, now) end
        end
    end)

    H.commands["casteo"] = function() F:Test() end
    H.commands["cast"] = H.commands["casteo"]
    H.commandHelp[#H.commandHelp + 1] = "  /fhud casteo         - casteo de prueba en la barra del objetivo"
end

function F:Refresh()
    if not bars.target then return end
    for _, b in pairs(bars) do
        self:LayoutBar(b)
        if b.state then Colorize(b) end
        if not Shown(b) then b.state = nil; b:Hide() else self:ReadUnit(b) end
    end
    self:ApplyBlizz()
    if H.moveMode then self:OnMoveMode(true) end
end

---------------------------------------------------------------------------
-- Paginas de configuracion
---------------------------------------------------------------------------
local function SoundButton(C, p, x, y, field)
    local b = C:Button(p, x, y, 150, "", function() end,
        "Clic: siguiente sonido (y lo escuchás). Clic derecho: el anterior. Respeta la casilla de sonidos de General > Opciones generales.")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.Refresh = function(self)
        self:SetText("Sonido: " .. SoundByKey(DB()[field]).text)
    end
    b:SetScript("OnClick", function(self, button)
        local list = Sounds()
        local _, cur = SoundByKey(DB()[field])
        local n = #list
        cur = (button == "RightButton") and ((cur - 2) % n + 1) or (cur % n + 1)
        DB()[field] = list[cur].key
        Play(list[cur].key)
        self:Refresh()
    end)
    p.widgets[#p.widgets + 1] = b
    return b
end

local function Apply() H:ApplyAll() end

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Barra de casteo del objetivo y del foco")
    y = y - 24
    C:Check(p, 0, y, "Activar", function() return db().enabled end, function(v) db().enabled = v; Apply() end)
    C:Check(p, 110, y, "Objetivo", function() return db().target end, function(v) db().target = v; Apply() end)
    C:Check(p, 220, y, "Foco", function() return db().focus end, function(v) db().focus = v; Apply() end)
    C:Button(p, 340, y, 90, "Probar", function() F:Test() end,
        "Un casteo de prueba en la barra del objetivo, con la interrupción lista. También: /fhud casteo. Para ubicarlas usá el modo mover.")
    y = y - 26
    C:Check(p, 0, y, "Solo enemigos", function() return db().onlyHostile end,
        function(v) db().onlyHostile = v; Apply() end, "Apagado, también muestra lo que castean los aliados.")
    C:Check(p, 150, y, "Ícono", function() return db().icon end, function(v) db().icon = v; Apply() end)
    C:Check(p, 260, y, "Nombre en el foco", function() return db().focusName end,
        function(v) db().focusName = v end, "En la barra del foco, quién está casteando.")
    y = y - 26
    C:Check(p, 0, y, "Ocultar las barras de casteo de Blizzard del objetivo y del foco",
        function() return db().hideBlizz end, function(v) db().hideBlizz = v; Apply() end,
        "Las que salen debajo del marco del objetivo y del foco. Tu propia barra de casteo no cambia.")
    y = y - 30
    C:Slider(p, 0, y, "Ancho (objetivo)", 120, 420, 10,
        function() return db().tW end, function(v) db().tW = v; Apply() end, nil, 130)
    C:Slider(p, 155, y, "Alto (objetivo)", 10, 36, 1,
        function() return db().tH end, function(v) db().tH = v; Apply() end, nil, 130)
    y = y - 48
    C:Slider(p, 0, y, "Ancho (foco)", 120, 420, 10,
        function() return db().fW end, function(v) db().fW = v; Apply() end, nil, 130)
    C:Slider(p, 155, y, "Alto (foco)", 10, 36, 1,
        function() return db().fH end, function(v) db().fH = v; Apply() end, nil, 130)
    y = y - 52
    C:Color(p, 0, y, "Se puede interrumpir", function() return db().colInt end, function(c) db().colInt = c; Apply() end)
    C:Color(p, 160, y, "No se puede", function() return db().colLock end, function(c) db().colLock = c; Apply() end)
    C:Color(p, 290, y, "Peligroso", function() return db().colDanger end, function(c) db().colDanger = c; Apply() end)
    y = y - 32

    local kname = F.kickLabel or "Interrupción"
    C:Header(p, 0, y, "Aviso de interrupción (" .. kname .. ")")
    y = y - 22
    if not INTERRUPTS[self.class] then
        C:Text(p, 0, y, "Tu clase no tiene una interrupción propia, así que este aviso no se usa.")
        return
    end
    if #kicks == 0 then
        C:Text(p, 0, y, "|cffff8040Todavía no tenés " .. kname .. " en tu libro de hechizos.|r")
        y = y - 18
    end
    C:Check(p, 0, y, "Iluminar y sonar si está lista", function() return db().kick end,
        function(v) db().kick = v end,
        "Cuando el enemigo castea algo que se puede interrumpir y tu " .. kname .. " está lista, la barra brilla y suena una vez por casteo.")
    SoundButton(C, p, 280, y - 1, "kickSound")
    y = y - 24
    C:Check(p, 0, y, "Texto grande en el centro", function() return db().kickText end,
        function(v) db().kickText = v end, "Además, una alerta de pantalla (usa el tamaño y el destello de Mi personaje > Avisos en pantalla).")
    C:Check(p, 220, y, "También con el foco", function() return db().kickFocus end,
        function(v) db().kickFocus = v end)
    y = y - 24
    C:Check(p, 0, y, "Solo si estoy al alcance", function() return db().kickRange end,
        function(v) db().kickRange = v end)
    C:Check(p, 220, y, "Mostrar cuánto le falta", function() return db().kickCD end,
        function(v) db().kickCD = v end,
        "Debajo de la barra: cuánto le falta a " .. kname .. ". Verde si llega antes de que termine el casteo, rojo si no.")
end

local ROWS, RECENT_ROWS = 6, 5

function F:BuildListPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Casteos peligrosos")
    y = y - 22
    C:Text(p, 0, y, "Los de esta lista se ven en rojo y avisan al empezar, aunque no tengas la interrupción lista. " ..
        "Escribí el nombre exacto o el ID del hechizo. Más adelante el módulo de mazmorras va a sumar los suyos solo.")
    y = y - 32
    C:Check(p, 0, y, "Avisar al empezar", function() return db().danger end, function(v) db().danger = v end)
    SoundButton(C, p, 160, y - 1, "dangerSound")
    C:Check(p, 320, y, "Texto grande", function() return db().dangerText end, function(v) db().dangerText = v end)
    y = y - 30

    local box = CreateFrame("EditBox", "ForeverHUDCastInput", p, "InputBoxTemplate")
    box:SetWidth(200)
    box:SetHeight(20)
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 6, y)
    box:SetAutoFocus(false)
    box:SetMaxLetters(60)
    local refresh
    local function DoAdd()
        if F:AddEntry(box:GetText()) then
            box:SetText("")
            refresh()
        end
        box:ClearFocus()
    end
    box:SetScript("OnEnterPressed", DoAdd)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    C:Button(p, 216, y + 1, 90, "Agregar", DoAdd)
    y = y - 30

    local offset = 0
    local rows = {}
    local function Row(ry, nameW)
        local r = {}
        r.icon = p:CreateTexture(nil, "ARTWORK")
        r.icon:SetWidth(18)
        r.icon:SetHeight(18)
        r.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 2, ry - 2)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetWidth(nameW)
        r.name:SetJustifyH("LEFT")
        return r
    end
    for i = 1, ROWS do
        local ry = y - (i - 1) * 24
        local r = Row(ry, 300)
        r.del = C:Button(p, 362, ry, 70, "Quitar", function()
            if db().list[offset + i] then tremove(db().list, offset + i); refresh() end
        end)
        rows[i] = r
    end
    y = y - ROWS * 24
    local empty = C:Text(p, 0, y + ROWS * 24 - 4, "La lista está vacía.")
    local pageText = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("TOPLEFT", p, "TOPLEFT", 60, y - 4)
    local prev = C:Button(p, 0, y, 26, "<", function() offset = max(0, offset - ROWS); refresh() end)
    local nextB = C:Button(p, 140, y, 26, ">", function() offset = offset + ROWS; refresh() end)
    y = y - 32

    C:Header(p, 0, y, "Casteos enemigos vistos en esta sesión")
    y = y - 24
    local recentRows = {}
    for i = 1, RECENT_ROWS do
        local ry = y - (i - 1) * 24
        local r = Row(ry, 300)
        r.add = C:Button(p, 362, ry, 70, "Agregar", function()
            local rec = F.recent[i]
            if rec and F:AddEntry(rec.name, rec.icon) then refresh() end
        end)
        recentRows[i] = r
    end
    local noRecent = C:Text(p, 0, y - 4,
        "Lo que castean los enemigos (objetivo y foco) va apareciendo acá para agregarlo con un clic.")

    local function IconOf(e)
        if e.id then
            local _, _, ic = GetSpellInfo(e.id)
            if ic then return ic end
        end
        return e.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
    end

    refresh = function()
        local list = db().list
        local n = #list
        if offset >= n and offset > 0 then offset = max(0, floor((n - 1) / ROWS) * ROWS) end
        for i, r in ipairs(rows) do
            local e = list[offset + i]
            if e then
                r.icon:SetTexture(IconOf(e)); r.icon:Show()
                r.name:SetText((e.name or "?") .. (e.id and ("  |cff888888" .. e.id .. "|r") or "")); r.name:Show()
                r.del:Show()
            else
                r.icon:Hide(); r.name:Hide(); r.del:Hide()
            end
        end
        if n == 0 then empty:Show() else empty:Hide() end
        local pages = max(1, floor((n - 1) / ROWS) + 1)
        if pages > 1 then
            pageText:SetText(format("Página %d de %d", floor(offset / ROWS) + 1, pages))
            pageText:Show(); prev:Show(); nextB:Show()
            if offset == 0 then prev:Disable() else prev:Enable() end
            if offset + ROWS >= n then nextB:Disable() else nextB:Enable() end
        else
            pageText:Hide(); prev:Hide(); nextB:Hide()
        end
        for i, r in ipairs(recentRows) do
            local rec = F.recent[i]
            if rec then
                r.icon:SetTexture(rec.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.icon:Show()
                r.name:SetText(rec.name); r.name:Show()
                r.add:Show()
            else
                r.icon:Hide(); r.name:Hide(); r.add:Hide()
            end
        end
        if #F.recent == 0 then noRecent:Show() else noRecent:Hide() end
    end
    p.refresh = refresh
    p.widgets[#p.widgets + 1] = { Refresh = function() refresh() end }
    self.listPage = p
end

function F:ConfigPages()
    return {
        { key = "castbar", title = "Casteo", build = function(C, p) F:BuildPage(C, p) end },
        { key = "castlist", title = "Peligrosos", build = function(C, p) F:BuildListPage(C, p) end },
    }
end
