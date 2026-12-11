-- ForeverHUD - Combat\Alerts.lua
-- Alertas en pantalla: texto grande en el centro, destello en los bordes
-- y sonido del juego (elegible o apagable por alerta).
-- Picaro: 5 combos (y brillo del HUD), Hacer picadillo y Exponer armadura por vencer,
-- Volver las tornas, sin veneno al entrar en combate.
-- Todas las clases: procs de armas, abalorios de uso, vida baja y una
-- lista editable de procs / buffs que tienen que estar al pelear.

local H = ForeverHUD
local F = {}
H:RegisterFeature("alerts", F)

local floor, min, max, sin, pi, format = math.floor, math.min, math.max, math.sin, math.pi, string.format
local GetTime = GetTime

H.defaults.pos.alerts = { "CENTER", "CENTER", 0, 150 }
H.defaults.alerts = {
    enabled = true,
    flash = true,       -- destello en los bordes de la pantalla
    glow = true,        -- brillo del HUD con 5 combos
    size = 30,          -- tamaño del texto
    duration = 1.6,     -- segundos en pantalla
    throttle = 4,       -- segundos minimos entre dos alertas iguales
    sndSec = 3,         -- Hacer picadillo / Exponer armadura: avisar cuando quedan menos de X s
    hpPct = 30,         -- vida baja: por debajo de X %
    off = {},           -- alertas apagadas
    sounds = {},        -- sonido elegido por alerta
    list = {},          -- procs / buffs del usuario: { id, name, mode = "proc" | "missing" }
}

local function DB() return H.db.alerts end

---------------------------------------------------------------------------
-- Sonidos del juego
---------------------------------------------------------------------------
local SOUNDS = {
    { key = "none",  text = "Sin sonido" },
    { key = "raid",  text = "Aviso de banda", sound = "RaidWarning" },
    { key = "bell",  text = "Campana",        file = "Sound\\Spells\\ShaysBell.wav" },
    { key = "alarm", text = "Alarma",         sound = "AlarmClockWarning3" },
    { key = "ready", text = "Listo",          sound = "ReadyCheck" },
    { key = "tell",  text = "Susurro",        sound = "TellMessage" },
    { key = "fail",  text = "Error",          sound = "igQuestFailed" },
}
local SOUND_BY_KEY = {}
for i, s in ipairs(SOUNDS) do s.index = i; SOUND_BY_KEY[s.key] = s end

local function PlayAlertSound(key)
    local s = SOUND_BY_KEY[key]
    if not s or not H.db.sound then return end
    if s.sound then PlaySound(s.sound) elseif s.file then PlaySoundFile(s.file) end
end
-- Para otros modulos (barra de casteo)
H.ALERT_SOUNDS = SOUNDS
H.PlayAlertSound = PlayAlertSound

---------------------------------------------------------------------------
-- Alertas disponibles (orden de la pagina de configuracion)
---------------------------------------------------------------------------
local ALERTS = {
    { key = "finisher", class = "ROGUE", label = "5 combos: ¡FINALIZADOR!",          sound = "raid",  color = { 1.00, 0.45, 0.10 } },
    { key = "snd",      class = "ROGUE", label = "Hacer picadillo por vencer",        sound = "bell",  color = { 1.00, 0.82, 0.20 } },
    { key = "expose",   class = "ROGUE", label = "Exponer armadura por vencer o caída", sound = "bell", color = { 0.75, 0.75, 0.85 } },
    { key = "tott",     class = "ROGUE", label = "Volver las tornas",                 sound = "ready", color = { 0.95, 0.35, 0.95 } },
    { key = "poison",   class = "ROGUE", label = "Sin veneno al entrar en combate",   sound = "alarm", color = { 1.00, 0.25, 0.25 } },
    { key = "weapon",   label = "Proc de armas (Mangosta, Rabiar)",                   sound = "none",  color = { 0.35, 0.85, 1.00 } },
    { key = "trinket",  label = "Abalorio de uso listo (en combate)",                 sound = "tell",  color = { 0.40, 1.00, 0.55 } },
    { key = "lowhp",    label = "Vida baja",                                          sound = "raid",  color = { 1.00, 0.15, 0.15 } },
    { key = "threat",   label = "Amenaza alta: ¡Vas a sacar aggro!",                  sound = "raid",  color = { 1.00, 0.30, 0.15 } },
    { key = "aggro",    label = "Sacaste aggro (en grupo o a tu mascota)",          sound = "alarm", color = { 1.00, 0.15, 0.15 } },
    { key = "procs",    label = "Procs de tu lista (HUD > Procs)",                   sound = "bell",  color = { 0.45, 1.00, 0.35 } },
    { key = "missing",  label = "Falta un buff de tu lista al pelear",                sound = "alarm", color = { 1.00, 0.60, 0.15 } },
    { key = "aproc",    label = "Rastreador de auras: proc o contador lleno",      sound = "bell",  color = { 0.55, 0.85, 1.00 } },
    { key = "amissing", label = "Rastreador de auras: falta un aura al pelear",   sound = "alarm", color = { 1.00, 0.35, 0.20 } },
    { key = "aexpire",  label = "Rastreador de auras: aura por vencer",           sound = "bell",  color = { 1.00, 0.80, 0.25 } },
    { key = "reminder", label = "Recordatorios antes de pelear", noPage = true, sound = "tell", color = { 1.00, 0.75, 0.30 } },
}
local ALERT_BY_KEY = {}
for _, a in ipairs(ALERTS) do ALERT_BY_KEY[a.key] = a end

-- IDs de los buffs (los nombres se leen del juego, sirven en cualquier idioma)
local WEAPON_PROCS = { [28093] = true, [59620] = true }        -- Mangosta, Rabiar
local TOTT = { [52910] = true, [52914] = true, [52915] = true } -- Volver las tornas (rangos 1-3)
local SND_ID = 5171                                              -- Hacer picadillo
local EA_ID = 8647                                               -- Exponer armadura

local function SoundFor(key)
    return DB().sounds[key] or (ALERT_BY_KEY[key] and ALERT_BY_KEY[key].sound) or "none"
end

-- Para otros modulos (amenaza): sonido elegido de una alerta
H.AlertSoundFor = SoundFor

local function ClassOK(a) return not a.class or a.class == F.class end

---------------------------------------------------------------------------
-- Pantalla: mensajes, destello y brillo del HUD
---------------------------------------------------------------------------
local MAX_MSG = 3
local POP, FADE = 0.15, 0.5
local anchor, flash, glow
local msgs, active = {}, {}   -- active[1] es el mas nuevo
local flashT, flashDur = nil, 0.45

local function NewMessage()
    local m = CreateFrame("Frame", nil, anchor)
    m:SetWidth(520)
    m:SetHeight(40)
    m:EnableMouse(false)
    local t = m:CreateFontString(nil, "OVERLAY")
    t:SetPoint("CENTER", m, "CENTER", 0, 0)
    m.text = t
    m:Hide()
    return m
end

local function LayoutMessages()
    local size = DB().size
    for i, m in ipairs(active) do
        m.slotY = -(i - 1) * (size + 8) - size / 2
    end
end

function F:Show(text, color)
    local size = DB().size
    local m
    if #active >= MAX_MSG then
        m = tremove(active)
    else
        for _, x in ipairs(msgs) do
            if not x:IsShown() then m = x; break end
        end
        if not m then
            m = NewMessage()
            msgs[#msgs + 1] = m
        end
    end
    m.text:SetFont(H.FONT, size, "THICKOUTLINE")
    m.text:SetTextColor(color[1], color[2], color[3])
    m.text:SetText(text)
    m:SetHeight(size + 8)
    m.start = GetTime()
    m:SetAlpha(0)
    m:Show()
    tinsert(active, 1, m)
    LayoutMessages()
end

local function BuildFlash()
    flash = CreateFrame("Frame", nil, UIParent)
    flash:SetAllPoints(UIParent)
    flash:SetFrameStrata("BACKGROUND") -- encima del mundo, debajo de toda la interfaz
    flash:EnableMouse(false)
    local E = 150
    local function Edge(p1, p2, w, h)
        local t = flash:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(H.FLAT)
        t:SetBlendMode("ADD")
        t:SetPoint(p1, flash, p1, 0, 0)
        t:SetPoint(p2, flash, p2, 0, 0)
        if w then t:SetWidth(w) else t:SetHeight(h) end
        return t
    end
    flash.left   = Edge("TOPLEFT", "BOTTOMLEFT", E)
    flash.right  = Edge("TOPRIGHT", "BOTTOMRIGHT", E)
    flash.top    = Edge("TOPLEFT", "TOPRIGHT", nil, E)
    flash.bottom = Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, E)
    flash:Hide()
end

function F:Flash(c)
    if not DB().flash then return end
    if not flash then BuildFlash() end
    local r, g, b, a = c[1], c[2], c[3], 0.55
    flash.left:SetGradientAlpha("HORIZONTAL", r, g, b, a, r, g, b, 0)
    flash.right:SetGradientAlpha("HORIZONTAL", r, g, b, 0, r, g, b, a)
    flash.top:SetGradientAlpha("VERTICAL", r, g, b, 0, r, g, b, a)
    flash.bottom:SetGradientAlpha("VERTICAL", r, g, b, a, r, g, b, 0)
    flash:SetAlpha(0)
    flash:Show()
    flashT = GetTime()
end

-- Brillo alrededor del HUD con 5 combos (lo que quedo pendiente de la etapa 1)
local function BuildGlow()
    local mod = H.module
    if not mod or not mod.comboRow then return end
    glow = CreateFrame("Frame", nil, H.frame)
    glow:SetPoint("TOPLEFT", mod.comboRow, "TOPLEFT", -7, 7)
    glow:SetPoint("BOTTOMRIGHT", H.frame, "BOTTOMRIGHT", 7, -2)
    glow:SetFrameLevel(max(0, H.frame:GetFrameLevel() - 1))
    glow:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    glow:EnableMouse(false)
    local fill = glow:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", glow, "TOPLEFT", 4, -4)
    fill:SetPoint("BOTTOMRIGHT", glow, "BOTTOMRIGHT", -4, 4)
    fill:SetTexture(H.FLAT)
    fill:SetBlendMode("ADD")
    glow.fill = fill
    glow:Hide()
end

function F:UpdateGlow()
    if not glow then return end
    local on = DB().enabled and DB().glow and (self.cp or 0) >= 5
    if on then
        local c = H.db.rogue and H.db.rogue.combo5Color or { 1, 0.35, 0.1 }
        glow:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        glow.fill:SetVertexColor(c[1], c[2], c[3], 0.10)
        glow:Show()
    else
        glow:Hide()
    end
end

local function Animate(now)
    local dur = DB().duration
    for i = #active, 1, -1 do
        local m = active[i]
        local t = now - m.start
        if t >= dur + FADE then
            m:Hide()
            tremove(active, i)
            LayoutMessages()
        else
            local s = (t < POP) and (1.45 - 0.45 * t / POP) or 1
            local a
            if t < 0.08 then a = t / 0.08
            elseif t > dur then a = 1 - (t - dur) / FADE
            else a = 1 end
            m:SetScale(s)
            m:ClearAllPoints()
            m:SetPoint("CENTER", anchor, "TOP", 0, (m.slotY or 0) / s)
            m:SetAlpha(max(0, min(1, a)))
        end
    end
    if flashT then
        local t = now - flashT
        if t >= flashDur then
            flash:Hide()
            flashT = nil
        else
            flash:SetAlpha(sin(pi * t / flashDur))
        end
    end
    if glow and glow:IsShown() then
        glow:SetAlpha(0.55 + 0.45 * sin(now * 6))
    end
end

---------------------------------------------------------------------------
-- Disparo de alertas (con tiempo minimo entre alertas iguales)
---------------------------------------------------------------------------
local last = {}

function F:Fire(key, text, sub)
    local db = DB()
    local a = ALERT_BY_KEY[key]
    if not a or not db.enabled or db.off[key] or not ClassOK(a) then return end
    if UnitHasVehicleUI and UnitHasVehicleUI("player") then return end
    local now = GetTime()
    local tk = key .. (sub and ("#" .. sub) or "")
    if last[tk] and now - last[tk] < db.throttle then return end
    last[tk] = now
    self:Show(text, a.color)
    self:Flash(a.color)
    PlayAlertSound(SoundFor(key))
end

function F:Test()
    local saved = last
    last = {}
    local db = DB()
    local wasOn = db.enabled
    db.enabled = true
    local a = ALERT_BY_KEY[self.class == "ROGUE" and "finisher" or "procs"]
    self:Show(self.class == "ROGUE" and "¡FINALIZADOR!" or "¡Proc!", a.color)
    self:Show("Así se ven las alertas", { 1, 1, 1 })
    self:Flash(a.color)
    PlayAlertSound(SoundFor(a.key))
    db.enabled = wasOn
    last = saved
end

---------------------------------------------------------------------------
-- Buffs propios: procs nuevos, Hacer picadillo y "vistos recientemente"
---------------------------------------------------------------------------
local buffs          -- [spellId o nombre] = { name, icon, duration, expires, id }
local sndName, sndExp, sndWarned
local eaName, eaExp, eaWarned, eaGUID
F.recent = {}        -- procs vistos en esta sesion (para agregarlos a la lista)

local function MatchEntry(e, b)
    if e.id then return b.id == e.id end
    return e.name and b.name and b.name:lower() == e.name:lower()
end

local function InList(b)
    for _, e in ipairs(DB().list) do
        if MatchEntry(e, b) then return true end
    end
end

local function Remember(b)
    if not b.duration or b.duration <= 0 or b.duration > 180 or InList(b) then return end
    local r = F.recent
    for i = #r, 1, -1 do
        if (b.id and r[i].id == b.id) or (not b.id and r[i].name == b.name) then tremove(r, i) end
    end
    tinsert(r, 1, { id = b.id, name = b.name, icon = b.icon })
    while #r > 12 do tremove(r) end
    if F.procsPage and F.procsPage:IsVisible() and F.procsPage.refresh then F.procsPage.refresh() end
end

local function OnNewBuff(b)
    local db = DB()
    if b.id and WEAPON_PROCS[b.id] then
        F:Fire("weapon", "¡" .. b.name .. "!", b.id)
    elseif b.id and TOTT[b.id] then
        F:Fire("tott", "¡" .. b.name .. "!")
    end
    for _, e in ipairs(db.list) do
        if e.mode ~= "missing" and MatchEntry(e, b) then
            F:Fire("procs", "¡" .. b.name .. "!", e.id or e.name)
            break
        end
    end
    Remember(b)
end

function F:ScanBuffs()
    local cur = {}
    sndExp = nil
    for i = 1, 40 do
        local name, _, icon, _, _, duration, expires, _, _, _, spellId = UnitBuff("player", i)
        if not name then break end
        local b = { name = name, icon = icon, duration = duration, expires = expires, id = spellId }
        cur[spellId or name] = b
        if name == sndName and expires and expires > 0 then sndExp = expires end
    end
    if buffs then
        for k, b in pairs(cur) do
            if not buffs[k] then OnNewBuff(b) end
        end
    end
    buffs = cur
end

-- Exponer armadura tuya en el objetivo
function F:ScanTarget(changed)
    if self.class ~= "ROGUE" or not eaName then return end
    local guid = UnitGUID("target")
    local exp
    if guid and UnitCanAttack("player", "target") then
        local name, _, _, _, _, duration, expires, caster = UnitAura("target", eaName, nil, "HARMFUL|PLAYER")
        if name and (not caster or caster == "player") and duration and duration > 0 then exp = expires end
    end
    if not changed and not exp and eaExp and guid == eaGUID and UnitAffectingCombat("player")
        and not UnitIsDead("target") then
        self:Fire("expose", format("¡%s cayó!", eaName), "fall")
    end
    eaExp, eaGUID = exp, guid
end

function F:CheckExpose(now)
    if not eaExp or not UnitAffectingCombat("player") then return end
    local rem = eaExp - now
    if rem > 0 and rem <= DB().sndSec and eaWarned ~= eaExp then
        eaWarned = eaExp
        self:Fire("expose", format("¡%s por vencer!", eaName))
    end
end

function F:HasBuff(e)
    for _, b in pairs(buffs or {}) do
        if MatchEntry(e, b) then return true end
    end
end

---------------------------------------------------------------------------
-- Chequeos
---------------------------------------------------------------------------
function F:CheckCombo(fromEvent)
    local cp = 0
    if self.class == "ROGUE" and UnitExists("target") and UnitCanAttack("player", "target") then
        cp = GetComboPoints("player", "target") or 0
    end
    if fromEvent and cp >= 5 and (self.cp or 0) < 5 then
        self:Fire("finisher", "¡FINALIZADOR!")
    end
    self.cp = cp
    self:UpdateGlow()
end

function F:CheckSnD(now)
    if not sndExp or not UnitAffectingCombat("player") then return end
    local rem = sndExp - now
    if rem > 0 and rem <= DB().sndSec and sndWarned ~= sndExp then
        sndWarned = sndExp
        self:Fire("snd", format("¡%s por vencer!", sndName))
    end
end

local hpArmed = true
function F:CheckHealth()
    if UnitIsDeadOrGhost("player") then hpArmed = true; return end
    local mx = UnitHealthMax("player")
    if mx <= 0 then return end
    local pct = UnitHealth("player") / mx * 100
    local th = DB().hpPct
    if pct < th then
        if hpArmed then
            hpArmed = false
            self:Fire("lowhp", "¡VIDA BAJA!")
        end
    elseif pct > th + 10 then
        hpArmed = true
    end
end

local trinkets = { [13] = {}, [14] = {} }
function F:CheckTrinkets()
    for slot, st in pairs(trinkets) do
        local link = GetInventoryItemLink("player", slot)
        if link and GetItemSpell(link) then
            local start, dur, en = GetInventoryItemCooldown("player", slot)
            local onCD = en == 1 and start and start > 0 and dur and dur > 1.5
            if st.link ~= link then
                st.link = link -- recien equipado: sin aviso
            elseif st.onCD and not onCD and UnitAffectingCombat("player") then
                local name = GetItemInfo(link) or "Abalorio"
                self:Fire("trinket", "¡" .. name .. " listo!", slot)
            end
            st.onCD = onCD
        else
            st.link, st.onCD = nil, nil
        end
    end
end

function F:OnCombatStart()
    if UnitIsDeadOrGhost("player") then return end
    -- Venenos (picaro, desde nivel 20)
    if self.class == "ROGUE" and UnitLevel("player") >= 20 then
        local hasMH, _, _, hasOH = GetWeaponEnchantInfo()
        local miss = {}
        if GetInventoryItemLink("player", 16) and not hasMH then miss[#miss + 1] = "principal" end
        if GetInventoryItemLink("player", 17) and not hasOH then miss[#miss + 1] = "secundaria" end
        if #miss > 0 then
            self:Fire("poison", "¡SIN VENENO! (" .. table.concat(miss, " y ") .. ")")
        end
    end
    -- Buffs de la lista que tienen que estar
    for _, e in ipairs(DB().list) do
        if e.mode == "missing" and not self:HasBuff(e) then
            self:Fire("missing", "¡Sin " .. (e.name or "?") .. "!", e.id or e.name)
        end
    end
end

---------------------------------------------------------------------------
-- Construccion y eventos
---------------------------------------------------------------------------
function F:Create()
    local _, class = UnitClass("player")
    self.class = class
    sndName = GetSpellInfo(SND_ID)
    eaName = GetSpellInfo(EA_ID)

    anchor = CreateFrame("Frame", "ForeverHUDAlerts", UIParent)
    anchor:SetWidth(420)
    anchor:SetHeight(120)
    anchor:SetFrameStrata("HIGH")
    anchor:EnableMouse(false)
    H:RegisterMover("alerts", "Alertas", anchor)
    BuildGlow()

    local ev = CreateFrame("Frame")
    for _, e in ipairs({
        "UNIT_AURA", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_COMBO_POINTS",
        "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD",
    }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_AURA" then
            if unit == "player" then F:ScanBuffs()
            elseif unit == "target" then F:ScanTarget(false) end
        elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
            if unit == "player" then F:CheckHealth() end
        elseif event == "UNIT_COMBO_POINTS" then
            if unit == "player" then F:CheckCombo(true) end
        elseif event == "PLAYER_TARGET_CHANGED" then
            F:CheckCombo(false)
            F:ScanTarget(true)
        elseif event == "PLAYER_REGEN_DISABLED" then
            F:OnCombatStart()
        elseif event == "PLAYER_ENTERING_WORLD" then
            buffs = nil -- los buffs que ya tenes al entrar no cuentan como proc
            F:ScanBuffs()
            F:CheckCombo(false)
            F:CheckTrinkets()
        end
    end)

    local acc, accT = 0, 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        local now = GetTime()
        Animate(now)
        acc = acc + elapsed
        accT = accT + elapsed
        if acc >= 0.1 then
            acc = 0
            F:CheckSnD(now)
            F:CheckExpose(now)
        end
        if accT >= 0.25 then
            accT = 0
            F:CheckTrinkets()
        end
    end)

    H.commands["probar"] = function() F:Test() end
    H.commands["test"] = H.commands["probar"]
    H.commands["buffs"] = function() F:PrintBuffs() end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud probar         - mostrar una alerta de prueba"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud buffs          - tus buffs actuales con su ID (para la lista de procs)"
end

function F:Refresh()
    if not anchor then return end
    if not DB().enabled then
        for _, m in ipairs(active) do m:Hide() end
        wipe(active)
    end
    LayoutMessages()
    self:CheckCombo(false)
end

function F:PrintBuffs()
    H:Print("tus buffs actuales:")
    local n = 0
    for i = 1, 40 do
        local name, _, _, _, _, duration, _, _, _, _, spellId = UnitBuff("player", i)
        if not name then break end
        n = n + 1
        local d = (duration and duration > 0) and format(" (%d s)", duration) or ""
        H:Print(format("  |cffe6c34c%s|r  ID %s%s", name, tostring(spellId or "?"), d))
    end
    if n == 0 then H:Print("  (ninguno)") end
end

---------------------------------------------------------------------------
-- Lista de procs / buffs del usuario
---------------------------------------------------------------------------
function F:AddEntry(txt)
    txt = (txt or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if txt == "" then return end
    local e
    local id = tonumber(txt)
    if id then
        local name = GetSpellInfo(id)
        if not name then
            H:Print("no hay ningún hechizo con el ID " .. id .. ".")
            return
        end
        e = { id = id, name = name }
    else
        e = { name = txt }
    end
    for _, x in ipairs(DB().list) do
        if (e.id and x.id == e.id) or (not e.id and not x.id and x.name and x.name:lower() == e.name:lower()) then
            H:Print(e.name .. " ya está en la lista.")
            return
        end
    end
    e.mode = "proc"
    tinsert(DB().list, e)
    for i = #F.recent, 1, -1 do
        local r = F.recent[i]
        if (e.id and r.id == e.id) or (not e.id and r.name == e.name) then tremove(F.recent, i) end
    end
    return e
end

local function EntryIcon(e)
    if e.id then
        local _, _, icon = GetSpellInfo(e.id)
        if icon then return icon end
    end
    return e.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

---------------------------------------------------------------------------
-- Paginas de configuracion
---------------------------------------------------------------------------
local function SoundButton(C, p, x, y, key)
    local b = C:Button(p, x, y, 150, "", function() end,
        "Clic: siguiente sonido (y lo escuchás). Clic derecho: el anterior. Respeta la casilla de sonidos de General > General.")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.Refresh = function(self)
        local s = SOUND_BY_KEY[SoundFor(key)] or SOUNDS[1]
        self:SetText("Sonido: " .. s.text)
    end
    b:SetScript("OnClick", function(self, button)
        local cur = (SOUND_BY_KEY[SoundFor(key)] or SOUNDS[1]).index
        local n = #SOUNDS
        cur = (button == "RightButton") and ((cur - 2) % n + 1) or (cur % n + 1)
        DB().sounds[key] = SOUNDS[cur].key
        PlayAlertSound(SOUNDS[cur].key)
        self:Refresh()
    end)
    p.widgets[#p.widgets + 1] = b
    return b
end

function F:BuildAlertsPage(C, p)
    local db = DB
    local rogue = self.class == "ROGUE"
    local y = 0
    C:Header(p, 0, y, "Alertas en pantalla")
    y = y - 24
    C:Check(p, 0, y, "Activar alertas",
        function() return db().enabled end, function(v) db().enabled = v; H:ApplyAll() end)
    C:Check(p, 150, y, "Destello en pantalla",
        function() return db().flash end, function(v) db().flash = v end,
        "Un destello breve del color de la alerta en los bordes de la pantalla.")
    if rogue then
        C:Check(p, 310, y, "Brillo a 5 combos",
            function() return db().glow end, function(v) db().glow = v; F:UpdateGlow() end,
            "El HUD brilla con el color de 5 combos mientras los tengas.")
    end
    y = y - 30
    C:Slider(p, 0, y, "Tamaño del texto", 16, 48, 1,
        function() return db().size end, function(v) db().size = v; LayoutMessages() end, nil, 130)
    C:Slider(p, 155, y, "Duración", 0.8, 4, 0.1,
        function() return db().duration end, function(v) db().duration = v end,
        function(v) return format("%.1f s", v) end, 130)
    C:Button(p, 320, y - 12, 120, "Probar", function() F:Test() end,
        "Muestra una alerta de prueba. Para ubicarlas en la pantalla usá el modo mover.")
    y = y - 54

    C:Header(p, 0, y, "Qué avisar")
    y = y - 24
    for _, a in ipairs(ALERTS) do
        if ClassOK(a) and not a.noPage then -- noPage: se configura en su propia pagina
            C:Check(p, 0, y, a.label,
                function() return not db().off[a.key] end,
                function(v) db().off[a.key] = (not v) or nil end)
            SoundButton(C, p, 300, y - 1, a.key)
            y = y - 24
        end
    end
    y = y - 6

    C:Header(p, 0, y, "Ajustes")
    y = y - 24
    local x = 0
    if rogue then
        C:Slider(p, x, y, "Avisar al vencer con", 1, 6, 1,
            function() return db().sndSec end, function(v) db().sndSec = v end,
            function(v) return floor(v + 0.5) .. " s" end, 130,
            "Avisa cuando a Hacer picadillo o a tu Exponer armadura les quedan menos de estos segundos (solo en combate).")
        x = 155
    end
    C:Slider(p, x, y, "Vida baja", 10, 60, 5,
        function() return db().hpPct end, function(v) db().hpPct = v end,
        function(v) return floor(v + 0.5) .. "%" end, 130)
    C:Slider(p, x + 155, y, "Pausa entre iguales", 1, 15, 1,
        function() return db().throttle end, function(v) db().throttle = v end,
        function(v) return floor(v + 0.5) .. " s" end, 130,
        "Tiempo mínimo entre dos alertas iguales, para que no saturen.")
end

local ROWS, RECENT_ROWS = 8, 5

function F:BuildProcsPage(C, p)
    local y = 0
    C:Header(p, 0, y, "Procs y buffs de tu lista")
    y = y - 22
    C:Text(p, 0, y, "\"Al aparecer\" avisa cuando te entra el buff (un proc de abalorio, por ejemplo). " ..
        "\"Si falta\" avisa al entrar en combate si no lo tenés. Escribí el ID o el nombre exacto del buff " ..
        "(/fhud buffs muestra los tuyos con su ID).")
    y = y - 44

    local box = CreateFrame("EditBox", "ForeverHUDProcInput", p, "InputBoxTemplate")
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
    for i = 1, ROWS do
        local ry = y - (i - 1) * 24
        local r = {}
        r.icon = p:CreateTexture(nil, "ARTWORK")
        r.icon:SetWidth(18)
        r.icon:SetHeight(18)
        r.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 2, ry - 2)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetWidth(200)
        r.name:SetJustifyH("LEFT")
        r.mode = C:Button(p, 236, ry, 120, "", function()
            local e = DB().list[offset + i]
            if e then e.mode = (e.mode == "missing") and "proc" or "missing"; refresh() end
        end, "Clic para cambiar entre \"Al aparecer\" y \"Si falta al pelear\".")
        r.del = C:Button(p, 362, ry, 70, "Quitar", function()
            if DB().list[offset + i] then tremove(DB().list, offset + i); refresh() end
        end)
        rows[i] = r
    end
    y = y - ROWS * 24
    local empty = C:Text(p, 0, y + ROWS * 24 - 4, "La lista está vacía.")
    local pageText = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("TOPLEFT", p, "TOPLEFT", 60, y - 4)
    local prev = C:Button(p, 0, y, 26, "<", function() offset = max(0, offset - ROWS); refresh() end)
    local nextB = C:Button(p, 140, y, 26, ">", function() offset = offset + ROWS; refresh() end)
    y = y - 34

    C:Header(p, 0, y, "Vistos en esta sesión")
    y = y - 24
    local recentRows = {}
    for i = 1, RECENT_ROWS do
        local ry = y - (i - 1) * 24
        local r = {}
        r.icon = p:CreateTexture(nil, "ARTWORK")
        r.icon:SetWidth(18)
        r.icon:SetHeight(18)
        r.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 2, ry - 2)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetWidth(290)
        r.name:SetJustifyH("LEFT")
        r.add = C:Button(p, 362, ry, 70, "Agregar", function()
            local rec = F.recent[i]
            if rec then
                local e = F:AddEntry(rec.id and tostring(rec.id) or rec.name)
                if e and not e.id then e.icon = rec.icon end
                refresh()
            end
        end)
        recentRows[i] = r
    end
    local noRecent = C:Text(p, 0, y - 4,
        "Los buffs cortos que te entren (procs de abalorios, encantamientos, talentos) van apareciendo acá para agregarlos con un clic.")

    refresh = function()
        local list = DB().list
        local n = #list
        if offset >= n and offset > 0 then offset = max(0, floor((n - 1) / ROWS) * ROWS) end
        for i, r in ipairs(rows) do
            local e = list[offset + i]
            if e then
                r.icon:SetTexture(EntryIcon(e))
                r.icon:Show()
                r.name:SetText((e.name or "?") .. (e.id and ("  |cff888888" .. e.id .. "|r") or ""))
                r.name:Show()
                r.mode:SetText(e.mode == "missing" and "Si falta al pelear" or "Al aparecer")
                r.mode:Show()
                r.del:Show()
            else
                r.icon:Hide(); r.name:Hide(); r.mode:Hide(); r.del:Hide()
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
                r.icon:SetTexture(rec.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                r.icon:Show()
                r.name:SetText(rec.name .. (rec.id and ("  |cff888888" .. rec.id .. "|r") or ""))
                r.name:Show()
                r.add:Show()
            else
                r.icon:Hide(); r.name:Hide(); r.add:Hide()
            end
        end
        if #F.recent == 0 then noRecent:Show() else noRecent:Hide() end
    end
    p.refresh = refresh
    p.widgets[#p.widgets + 1] = { Refresh = function() refresh() end }
    self.procsPage = p
end

function F:ConfigPages()
    return {
        { key = "alerts", title = "Alertas", build = function(C, p) F:BuildAlertsPage(C, p) end },
        { key = "procs", title = "Procs", build = function(C, p) F:BuildProcsPage(C, p) end },
    }
end
