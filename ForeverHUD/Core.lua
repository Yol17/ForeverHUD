-- ForeverHUD - Core.lua
-- HUD de combate estilo WoW: Forever para WotLK 3.3.5a (Interface 30300)
-- Solo muestra informacion: no reemplaza ni oculta ningun frame de Blizzard,
-- y no captura clics (todo el juego sigue funcionando igual).

ForeverHUD = ForeverHUD or {}
local H = ForeverHUD
H.version = "1.70.0"
H.modules = {}
H.features = {}    -- modulos generales (minimapa, barras de accion...), para todas las clases
H.featureOrder = {}
H.panels = {}      -- paneles con el estilo (para recolorear borde y fondo)
H.movers = {}      -- elementos que se pueden mover en el modo mover
H.moverOrder = {}
H.commands = {}     -- comandos extra que suman los modulos (/fhud <cmd>)
H.commandHelp = {}

local floor, format, max, min, abs = math.floor, string.format, math.max, math.min, math.abs

H.FONT    = "Fonts\\FRIZQT__.TTF"
H.BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"
H.FLAT    = "Interface\\Buttons\\WHITE8X8"
H.BORDER  = "Interface\\Tooltips\\UI-Tooltip-Border"
H.GOLD    = { 0.95, 0.78, 0.30 }
H.WIDTH   = 230

H.POWER_COLORS = {
    [0] = { 0.25, 0.50, 1.00 }, -- mana
    [1] = { 0.90, 0.20, 0.20 }, -- ira
    [2] = { 1.00, 0.55, 0.25 }, -- enfoque
    [3] = { 1.00, 0.88, 0.25 }, -- energia
    [6] = { 0.00, 0.82, 1.00 }, -- poder runico
}
H.POWER_NAMES = { [0] = "maná", [1] = "ira", [2] = "enfoque", [3] = "energía", [6] = "poder rúnico" }
local POWER_COLORS = H.POWER_COLORS

H.defaults = {
    dbVersion = 2,
    pos = {
        hud = { "CENTER", "CENTER", 0, -220 },
        cd  = { "CENTER", "CENTER", 0, -330 },
        bars  = { "BOTTOM", "BOTTOM", 0, 16 },
        micro = { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 14 },
        bags  = { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 54 },
    },
    scale = 1,
    alpha = 1,           -- transparencia general
    bgAlpha = 0.78,      -- opacidad del fondo de los paneles
    borderColor = { 0.95, 0.78, 0.30 },
    fade = true,         -- se atenua fuera de combate
    fadeAlpha = 0.35,
    sound = true,
    moveSnap = true,     -- grilla con iman en el modo mover
    hpHeight = 14,
    hpText = "both",     -- both | value | pct | none
    hpClassColor = false,
    powerHeight = 18,
    powerFont = 15,
    powerColors = {},
    swing = true,        -- temporizador de golpe blanco
    cds = true,          -- fila de cooldowns (modulo de clase)
    cdSize = 22,
    cdOneRow = true,
    cdDetached = false,
    cdHidden = {},
    cdItemHidden = {},  -- (v1.61.2) abalorios y cosas de ingenieria que no se muestran (por ID de objeto)
    cdItems = true,     -- (v1.61) abalorios de uso y de ingenieria (en 1.61.1 lo reemplaza cdItemsWhere)
    auras = true,        -- barras de auras (modulo de clase)
    minimap = { show = true, angle = 200 },
    bars = {
        enabled = true,      -- barras de accion apiladas al medio
        hideArt = true,      -- grifos y fondo de la barra original
        order = "br,bl,main",-- filas de arriba hacia abajo
        size = 36,
        gap = 4,
        moveMicro = true,    -- menu (botones de personaje, hechizos, etc.)
        moveBags = true,
        moveExtras = true,   -- mascota, posturas, totems y barra de casteo arriba de las filas
    },
    rogue = {
        showCombos = true,
        comboColor = { 1, 0.8, 0.15 },
        combo5Color = { 1, 0.35, 0.1 },
        poisonWarn = true,
        poisonMin = 3,
        auraOff = {},
        auraColor = {},
    },
}

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
function H:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffe6c34cForeverHUD|r: " .. tostring(msg))
end

function H:Sound(name)
    if self.db and self.db.sound then PlaySound(name) end
end

function H:RegisterModule(class, mod)
    self.modules[class] = mod
end

-- Modulos generales: Create() al entrar, Refresh() al cambiar la configuracion,
-- ConfigPages() opcional para sumar paginas a la ventana.
function H:RegisterFeature(key, mod)
    if not self.features[key] then self.featureOrder[#self.featureOrder + 1] = key end
    self.features[key] = mod
end

function H:EachFeature(fn)
    for _, key in ipairs(self.featureOrder) do fn(self.features[key], key) end
end

function H.Short(n)
    if n >= 1e6 then return format("%.1fM", n / 1e6)
    elseif n >= 1e4 then return format("%.1fk", n / 1e3) end
    return tostring(n)
end

-- Oro con colores: 12o 34p 5c (sin las partes en cero)
function H.Money(c)
    c = floor((c or 0) + 0.5)
    local neg = c < 0
    if neg then c = -c end
    local g, s, cp = floor(c / 10000), floor(c / 100) % 100, c % 100
    local t = {}
    if g > 0 then t[#t + 1] = format("|cffffd700%do|r", g) end
    if s > 0 then t[#t + 1] = format("|cffc7c7cf%dp|r", s) end
    if cp > 0 or #t == 0 then t[#t + 1] = format("|cffeda55f%dc|r", cp) end
    return (neg and "-" or "") .. table.concat(t, " ")
end

-- Ejecuta fn dentro de sec segundos (el 3.3.5a no trae C_Timer)
local timers = {}
local timerFrame = CreateFrame("Frame")
timerFrame:Hide()
timerFrame:SetScript("OnUpdate", function(self)
    local now = GetTime()
    for i = #timers, 1, -1 do
        local t = timers[i]
        if t and now >= t.at then
            tremove(timers, i)
            local ok, err = pcall(t.fn)
            if not ok then H:Print("|cffff4040ERROR:|r " .. tostring(err)) end
        end
    end
    if #timers == 0 then self:Hide() end
end)
function H:After(sec, fn)
    timers[#timers + 1] = { at = GetTime() + (sec or 0), fn = fn }
    timerFrame:Show()
end

local function DeepCopy(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k, v in pairs(t) do r[k] = DeepCopy(v) end
    return r
end
H.DeepCopy = DeepCopy

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = DeepCopy(v) else CopyDefaults(v, dst[k]) end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

-- v1.0.x guardaba la posicion en point/relPoint/x/y
local function Migrate(db)
    if next(db) == nil or db.dbVersion then return end
    if db.point then
        local old = { db.point, db.relPoint or db.point, db.x or 0, db.y or 0 }
        local untouched = old[1] == "CENTER" and old[2] == "CENTER" and old[3] == 0 and old[4] == -170
        if not untouched then db.pos = { hud = old } end -- si nunca lo movio, toma la nueva posicion
    end
    db.point, db.relPoint, db.x, db.y = nil, nil, nil, nil
end

-- v1.29.0 (etapa 9.R): vuelve el aspecto de Blizzard en ventanas, talentos,
-- panel de personaje, mapa, chat, minimapa y botones; los plus siguen. Se
-- hace una sola vez: después cada uno elige en la configuración.
local function MigrateLook(db)
    if db.look9r then return end
    db.look9r = true
    if db.skins then db.skins.enabled = false end
    if db.talents then db.talents.enabled = false end
    if db.charpanel then db.charpanel.enabled = false end
    if db.worldmap then db.worldmap.enabled = false end
    if db.chat then db.chat.style = false; db.chat.hideButtons = false end
    if db.minimapskin then db.minimapskin.style = false end
    if db.buttons then db.buttons.style = false end
end

function H:InitDB()
    ForeverHUDDB = ForeverHUDDB or {}
    Migrate(ForeverHUDDB)
    self.db = CopyDefaults(self.defaults, ForeverHUDDB)
    self.db.dbVersion = 2
    MigrateLook(self.db)
end

-- Panel oscuro translucido con borde dorado fino (look Forever)
function H:Panel(parent, w, h, edge, noStyle)
    edge = edge or 10
    local inset = floor(edge / 4 + 0.5)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w)
    f:SetHeight(h)
    f:SetBackdrop({
        bgFile = self.FLAT, edgeFile = self.BORDER, tile = false, edgeSize = edge,
        insets = { left = inset, right = inset, top = inset, bottom = inset },
    })
    f:SetBackdropColor(0.04, 0.04, 0.06, self.db and self.db.bgAlpha or 0.78)
    f:SetBackdropBorderColor(self.GOLD[1], self.GOLD[2], self.GOLD[3], 0.95)
    f:EnableMouse(false)
    if not noStyle then self.panels[#self.panels + 1] = f end
    return f
end

function H:ApplyStyle()
    local c = self.db.borderColor
    self.GOLD[1], self.GOLD[2], self.GOLD[3] = c[1], c[2], c[3]
    for _, p in ipairs(self.panels) do
        p:SetBackdropColor(0.04, 0.04, 0.06, self.db.bgAlpha)
        p:SetBackdropBorderColor(c[1], c[2], c[3], p.borderA or 0.95)
    end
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
    shine:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.15)

    local text = over:CreateFontString(nil, "OVERLAY")
    text:SetPoint("CENTER", bar, "CENTER", 0, 0)
    local rtext = over:CreateFontString(nil, "OVERLAY")
    rtext:SetPoint("RIGHT", bar, "RIGHT", -3, 0)

    holder.bar, holder.bg, holder.over = bar, bg, over
    holder.text, holder.rtext, holder.width = text, rtext, w
    holder.SetColor = function(_, cr, cg, cb)
        bar:SetStatusBarColor(cr, cg, cb)
        bg:SetVertexColor(cr * 0.2, cg * 0.2, cb * 0.2, 0.9)
    end
    -- Cambia el alto de la barra (y el tamaño del texto) sin reconstruirla
    holder.SetBarHeight = function(_, nh, fs)
        holder:SetHeight(nh + 6)
        shine:SetHeight(max(1, floor(nh / 2)))
        local size = fs or max(8, floor(nh * 0.8))
        text:SetFont(H.FONT, size, "OUTLINE")
        rtext:SetFont(H.FONT, size, "OUTLINE")
        holder.h = nh
    end
    holder:SetBarHeight(h)
    holder:SetColor(r or 1, g or 1, b or 1)
    return holder
end

---------------------------------------------------------------------------
-- Elementos movibles
---------------------------------------------------------------------------
-- isActive (opcional): funcion que dice si el elemento se posiciona solo
-- (por ejemplo, los cooldowns solo cuando estan separados del HUD).
-- opts.protected: tiene botones de Blizzard anclados, no se mueve en combate.
-- opts.scaled: usa la escala del HUD (sus coordenadas se ajustan al cambiarla).
-- (v1.46) Modo mover con opciones:
-- opts.quick: funcion que devuelve las opciones rapidas (ventanita y clic derecho).
-- opts.page: pagina de la configuracion con todas sus opciones.
-- opts.selectable: se puede elegir aunque este pegado a otra cosa (sin moverse solo).
-- opts.detach: al arrastrarlo estando pegado, lo separa (pasa a moverse solo).
-- Si no vienen, se usan las de H.MOVER_EXTRAS[key].
function H:RegisterMover(key, label, frame, isActive, opts)
    if not self.movers[key] then self.moverOrder[#self.moverOrder + 1] = key end
    opts = opts or {}
    local x = (H.MOVER_EXTRAS and H.MOVER_EXTRAS[key]) or {}
    self.movers[key] = { key = key, label = label, frame = frame, isActive = isActive,
        protected = opts.protected, scaled = opts.scaled,
        quick = opts.quick or x.quick, page = opts.page or x.page,
        selectable = opts.selectable or x.selectable, detach = opts.detach or x.detach,
        beforePage = opts.beforePage or x.beforePage }
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
end

function H:MoverActive(m)
    return not m.isActive or m.isActive()
end

-- Se puede elegir en el modo mover: se mueve solo, o esta pegado pero tiene opciones
function H:MoverSelectable(m)
    if self:MoverActive(m) then return true end
    if m.selectable then
        local ok, r = pcall(m.selectable)
        return ok and r and true or false
    end
    return false
end

function H:ApplyMoverPosition(key)
    local m = self.movers[key]
    if not m then return end
    local p = self.db.pos[key] or self.defaults.pos[key]
    if not p then return end
    if m.protected and InCombatLockdown() then
        self.pendingPositions = true -- se aplica al salir de combate
        return
    end
    m.frame:ClearAllPoints()
    m.frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

function H:SaveMoverPosition(key)
    local f = self.movers[key].frame
    local p, _, rp, x, y = f:GetPoint()
    self.db.pos[key] = { p, rp or p, x, y }
end

function H:ResetPosition(key)
    self.db.pos[key] = DeepCopy(self.defaults.pos[key])
    local m = self.movers[key]
    if m and self:MoverActive(m) then self:ApplyMoverPosition(key) end
end

-- Restablece todo: lo de ForeverHUD y lo de Blizzard que se haya movido
function H:ResetPositions(silent)
    for _, key in ipairs(self.moverOrder) do self:ResetPosition(key) end
    self:EachFeature(function(f) if f.ResetMoves then f:ResetMoves() end end)
    if not silent then self:Print("todo volvió a su lugar original.") end
    if self.RefreshSelection then self:RefreshSelection() end
end

-- Relacion entre la escala del elemento y la de UIParent
function H:Rel(f)
    local u = UIParent:GetEffectiveScale()
    if not f or u == 0 then return 1 end
    return f:GetEffectiveScale() / u
end

-- Grilla con iman: cuanto hay que correr un rectangulo (en unidades de
-- UIParent) para que un borde o el centro quede sobre una linea de la
-- grilla o sobre el borde de la pantalla.
H.GRID_STEP = 32
local SNAP_DIST = 8
function H:SnapDelta(l, r, b, t)
    if not self.db.moveSnap or not l then return 0, 0 end
    local step = self.GRID_STEP
    local function Best(vals, center, size)
        local best
        for _, v in ipairs(vals) do
            local g = center + floor((v - center) / step + 0.5) * step
            for _, target in ipairs({ g, 0, size }) do
                local d = target - v
                if not best or abs(d) < abs(best) then best = d end
            end
        end
        if best and abs(best) <= SNAP_DIST then return best end
        return 0
    end
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    return Best({ l, r, (l + r) / 2 }, w / 2, w), Best({ b, t, (b + t) / 2 }, h / 2, h)
end

-- Mover un elemento propio de a un pixel (flechas del teclado)
local function MoverNudge(m, dx, dy)
    if m.protected and InCombatLockdown() then return end
    local p = H.db.pos[m.key]
    if type(p) ~= "table" then
        p = DeepCopy(H.defaults.pos[m.key])
        if not p then return end
        H.db.pos[m.key] = p
    end
    local s = H:Rel(m.frame)
    p[3] = (p[3] or 0) + dx / s
    p[4] = (p[4] or 0) + dy / s
    H:ApplyMoverPosition(m.key)
end

---------------------------------------------------------------------------
-- Frame principal
---------------------------------------------------------------------------
local hud = CreateFrame("Frame", "ForeverHUDFrame", UIParent)
H.frame = hud
hud:SetWidth(H.WIDTH + 6)
hud:SetHeight(54)
hud:SetFrameStrata("LOW")
hud:EnableMouse(false)
hud:Hide()

local hp, pw, swingBox, mhBar, ohBar
local playerGUID, playerClass

local function Build()
    local W = H.WIDTH
    local db = H.db

    hp = H:Bar(hud, W, db.hpHeight, 0.2, 0.8, 0.2)
    hp:SetPoint("TOP", hud, "TOP", 0, 0)

    pw = H:Bar(hud, W, db.powerHeight, 1, 0.88, 0.25)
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

    -- Espacio justo arriba de la vida, para el medidor de amenaza
    -- (Combat\Threat.lua). El modulo de clase (combos) va arriba de este espacio.
    -- Vacio mide 1 px y su borde de arriba coincide con el de la vida.
    local topSlot = CreateFrame("Frame", nil, hud)
    topSlot:SetWidth(W + 6)
    topSlot:SetHeight(1)
    topSlot:SetPoint("BOTTOM", hp, "TOP", 0, -1)
    topSlot:EnableMouse(false)
    H.hpBar, H.topSlot, H.swingBox = hp, topSlot, swingBox

    H:RegisterMover("hud", "HUD principal", hud, nil, { scaled = true })

    local mod = H.modules[playerClass]
    if mod then
        H.module = mod
        mod:Create(hud, topSlot, swingBox)
    end

    H:EachFeature(function(f, key)
        local ok, err = pcall(f.Create, f)
        if not ok then H:Print("|cffff4040ERROR en " .. key .. ":|r " .. tostring(err)) end
    end)
end

local lastPType

function H:Layout()
    local db = self.db
    hp:SetBarHeight(db.hpHeight)
    pw:SetBarHeight(db.powerHeight, db.powerFont)
    hud:SetHeight(hp.h + pw.h + 29)
    if db.swing then swingBox:Show() else swingBox:Hide() end
    lastPType = nil -- fuerza a recolorear el recurso
end

function H:ApplyPositions()
    hud:SetScale(self.db.scale)
    for _, key in ipairs(self.moverOrder) do
        if self:MoverActive(self.movers[key]) then self:ApplyMoverPosition(key) end
    end
end

-- Cambia la escala manteniendo el HUD en el mismo lugar de la pantalla
function H:SetScale(s)
    local old = self.db.scale or 1
    if old ~= s then
        for key, m in pairs(self.movers) do
            local p = self.db.pos[key]
            if m.scaled and type(p) == "table" and p[3] then
                p[3] = p[3] * old / s
                p[4] = p[4] * old / s
            end
        end
    end
    self.db.scale = s
    self:ApplyPositions()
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
    local cc = H.db.hpClassColor and RAID_CLASS_COLORS and RAID_CLASS_COLORS[playerClass]
    if cc then
        hp:SetColor(cc.r, cc.g, cc.b)
    else
        local r, g
        if pct > 0.5 then r, g = (1 - pct) * 2, 1 else r, g = 1, pct * 2 end
        hp:SetColor(r * 0.9, g * 0.8, 0.15)
    end
    local mode = H.db.hpText
    if UnitIsDeadOrGhost("player") then
        hp.text:SetText("Muerto")
    elseif mode == "value" then
        hp.text:SetText(format("%s / %s", H.Short(cur), H.Short(mx)))
    elseif mode == "pct" then
        hp.text:SetText(format("%d%%", floor(pct * 100 + 0.5)))
    elseif mode == "none" then
        hp.text:SetText("")
    else
        hp.text:SetText(format("%s / %s   %d%%", H.Short(cur), H.Short(mx), floor(pct * 100 + 0.5)))
    end
end

function H:PowerColor(pt)
    return self.db.powerColors[pt] or POWER_COLORS[pt] or POWER_COLORS[0]
end

local function UpdatePower()
    local pt = UnitPowerType("player")
    local cur, mx = UnitPower("player"), UnitPowerMax("player")
    if mx <= 0 then mx = 1 end
    if pt ~= lastPType then
        local c = H:PowerColor(pt)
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
    if H.moveMode then return 1 end
    local base = H.db.alpha or 1
    if not H.db.fade then return base end
    if UnitAffectingCombat("player") then return base end
    if UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target") then return base end
    if UnitHealth("player") < UnitHealthMax("player") then return base end
    local pt = UnitPowerType("player")
    local p, pm = UnitPower("player"), UnitPowerMax("player")
    if pt == 1 or pt == 6 then
        if p > 0 then return base end
    elseif p < pm then
        return base
    end
    if H.module and H.module.WantVisible and H.module:WantVisible() then return base end
    return min(base, H.db.fadeAlpha)
end

---------------------------------------------------------------------------
-- Modo mover: desbloquea todo a la vez, con una grilla de guia.
-- Clic: elegir un elemento (despues se mueve con las flechas, Shift = 10 px).
-- Arrastrar: moverlo (con iman a la grilla). Clic derecho: a su lugar original.
-- En combate, lo protegido (barras de accion, marcos de unidad y de grupo)
-- queda bloqueado hasta salir de combate; lo demas se sigue pudiendo mover.
---------------------------------------------------------------------------
local guide, toolbar
local sel = {}            -- controles del elemento elegido
local GOLD_HEX = "|cffe6c34c"
local nudgeOwner

local NUDGE = { { "UP", 0, 1 }, { "DOWN", 0, -1 }, { "LEFT", -1, 0 }, { "RIGHT", 1, 0 } }

local function BuildNudge()
    nudgeOwner = CreateFrame("Frame", "ForeverHUDNudgeOwner", UIParent)
    for _, n in ipairs(NUDGE) do
        for _, step in ipairs({ 1, 10 }) do
            local b = CreateFrame("Button", "ForeverHUDNudge" .. n[1] .. step, UIParent)
            b:SetWidth(1)
            b:SetHeight(1)
            b:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
            b:EnableMouse(false)
            local dx, dy = n[2] * step, n[3] * step
            b:SetScript("OnClick", function() H:Nudge(dx, dy) end)
        end
    end
end

-- Las flechas mueven el elemento elegido solo mientras el modo mover esta
-- abierto y fuera de combate (en combate el juego no deja tocar los atajos).
function H:UpdateNudgeBindings(clearOnly)
    if not nudgeOwner then BuildNudge() end
    if InCombatLockdown() then return end
    ClearOverrideBindings(nudgeOwner)
    if clearOnly or not self.moveMode or not self.selected then return end
    for _, n in ipairs(NUDGE) do
        SetOverrideBindingClick(nudgeOwner, true, n[1], "ForeverHUDNudge" .. n[1] .. "1")
        SetOverrideBindingClick(nudgeOwner, true, "SHIFT-" .. n[1], "ForeverHUDNudge" .. n[1] .. "10")
    end
end

function H:Nudge(dx, dy)
    local h = self.selected
    if not h or not self.moveMode then return end
    if h.Locked and h:Locked() then return end
    h:Nudge(dx, dy)
    self:RefreshSelection()
end

-- h: elemento elegido. Tiene label, Nudge(dx, dy) y, opcionales, Locked(),
-- SetSelected(on), IsAvailable(), Reset() y GetScale/SetScale,
-- GetAlpha/SetAlpha, GetHidden/SetHidden (los de Blizzard).
function H:Select(h)
    local old = self.selected
    self.selected = h
    if old and old ~= h and old.SetSelected then old:SetSelected(false) end
    if h and h.SetSelected then h:SetSelected(true) end
    self:UpdateNudgeBindings()
    self:RefreshSelection()
end

local function Fmt2(v) return format("%.2f", v) end
local function FmtPct(v) return floor(v * 100 + 0.5) .. "%" end

local function BuildGuide()
    guide = CreateFrame("Frame", nil, UIParent)
    guide:SetAllPoints(UIParent)
    guide:SetFrameStrata("BACKGROUND")
    guide:EnableMouse(false)
    local step = H.GRID_STEP
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    local g = H.GOLD
    local function Line(vertical, off, center)
        local t = guide:CreateTexture(nil, "BACKGROUND")
        if center then
            t:SetTexture(g[1], g[2], g[3], 0.6)
        else
            t:SetTexture(1, 1, 1, (floor(abs(off) / step) % 4 == 0) and 0.14 or 0.05)
        end
        if vertical then
            t:SetWidth(center and 2 or 1)
            t:SetPoint("TOP", guide, "TOP", off, 0)
            t:SetPoint("BOTTOM", guide, "BOTTOM", off, 0)
        else
            t:SetHeight(center and 2 or 1)
            t:SetPoint("LEFT", guide, "LEFT", 0, off)
            t:SetPoint("RIGHT", guide, "RIGHT", 0, off)
        end
    end
    for i = 0, floor(w / 2 / step) do
        Line(true, i * step, i == 0)
        if i > 0 then Line(true, -i * step) end
    end
    for i = 0, floor(h / 2 / step) do
        Line(false, i * step, i == 0)
        if i > 0 then Line(false, -i * step) end
    end
    guide:Hide()
    toolbar = H:Panel(UIParent, 560, 150, 14, true)
    toolbar:SetBackdropColor(0.04, 0.04, 0.06, 0.95)
    toolbar:SetFrameStrata("FULLSCREEN_DIALOG")
    toolbar:SetPoint("TOP", UIParent, "TOP", 0, -100)
    toolbar:EnableMouse(true)
    toolbar:SetMovable(true)
    toolbar:SetClampedToScreen(true)
    toolbar:RegisterForDrag("LeftButton")
    toolbar:SetScript("OnDragStart", function(self) self:StartMoving() end)
    toolbar:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    local t = toolbar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOP", toolbar, "TOP", 0, -10)
    t:SetText("ForeverHUD: modo mover")
    local s = toolbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetPoint("TOP", t, "BOTTOM", 0, -3)
    s:SetText("Arrastrá para mover. Clic: elegir y ver sus opciones (flechas = 1 px, Shift = 10 px). Clic derecho: menú.")
    local s2 = toolbar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    s2:SetPoint("TOP", s, "BOTTOM", 0, -2)
    s2:SetText("|cff60ff60Verde|r: ForeverHUD   |cff60a0ffAzul|r: Blizzard   |cffff6060Rojo|r: bloqueado en combate   (esta ventana también se arrastra)")

    local function Check(name, text, x, y, set)
        local cb = CreateFrame("CheckButton", name, toolbar, "UICheckButtonTemplate")
        cb:SetWidth(22)
        cb:SetHeight(22)
        cb:SetPoint("TOPLEFT", toolbar, "TOPLEFT", x, y)
        local fs = _G[name .. "Text"]
        fs:SetFontObject(GameFontHighlightSmall)
        fs:SetText(text)
        cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
        return cb
    end
    local function Slider(name, label, minV, maxV, step, x, y, fmt, onSet)
        local sl = CreateFrame("Slider", name, toolbar, "OptionsSliderTemplate")
        sl:SetWidth(150)
        sl:SetHeight(16)
        sl:SetPoint("TOPLEFT", toolbar, "TOPLEFT", x, y)
        sl:SetMinMaxValues(minV, maxV)
        sl:SetValueStep(step)
        _G[name .. "Low"]:SetText(fmt(minV))
        _G[name .. "High"]:SetText(fmt(maxV))
        local title = _G[name .. "Text"]
        local function Title(v) title:SetText(label .. ": " .. GOLD_HEX .. fmt(v) .. "|r") end
        sl:SetScript("OnValueChanged", function(self, v)
            v = tonumber(format("%.2f", floor(v / step + 0.5) * step))
            Title(v)
            if self.refreshing then return end
            if v ~= self.last then
                self.last = v
                onSet(v)
            end
        end)
        sl.SetTo = function(self, v)
            self.refreshing = true
            self.last = v
            self:SetValue(v)
            Title(v)
            self.refreshing = false
        end
        return sl
    end

    toolbar.snap = Check("ForeverHUDMoveSnap", "Grilla con imán", 14, -58,
        function(v) H.db.moveSnap = v end)
    toolbar.blizz = Check("ForeverHUDMoveBlizz", "Mostrar los marcos de Blizzard", 170, -58,
        function(v)
            if H.db.screen then H.db.screen.showBlizz = v end
            H:SetMoveMode(true)
        end)
    -- (v1.47) auras de ejemplo en los grupos mientras acomodas
    toolbar.preview = Check("ForeverHUDMovePreview", "Vista previa de auras", 400, -58,
        function(v)
            if H.db.aura then H.db.aura.previewMove = v end
            local A = H.features.auras
            if A and A.Render then pcall(A.Render, A) end
            H:SetMoveMode(true)
        end)

    local line = toolbar:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.3)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", toolbar, "TOPLEFT", 14, -84)
    line:SetPoint("TOPRIGHT", toolbar, "TOPRIGHT", -14, -84)

    sel.name = toolbar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    sel.name:SetPoint("TOPLEFT", toolbar, "TOPLEFT", 16, -92)
    sel.name:SetWidth(528)
    sel.name:SetJustifyH("LEFT")
    local function Btn(name, text, w, x, fn)
        local b = CreateFrame("Button", name, toolbar, "UIPanelButtonTemplate")
        b:SetWidth(w)
        b:SetHeight(22)
        b:SetPoint("BOTTOM", toolbar, "BOTTOM", x, 10)
        b:SetText(text)
        b:SetScript("OnClick", fn)
    end
    Btn("ForeverHUDMoveDone", "Listo", 90, -170, function() H:SetMoveMode(false) end)
    Btn("ForeverHUDMoveReset", "Restablecer todo", 150, -30, function()
        local function Do() H:ResetPositions() end
        if H.Config then
            H.Config:Confirm("¿Devolver TODO a su lugar original? (ForeverHUD y los marcos de Blizzard que moviste)", Do)
        else
            Do()
        end
    end)
    Btn("ForeverHUDMoveConfig", "Configuración", 120, 130, function() if H.Config then H.Config:Open("screen") end end)
    toolbar:Hide()
end

function H:RefreshSelection()
    if not toolbar then return end
    toolbar.snap:SetChecked(self.db.moveSnap and true or false)
    if self.db.aura then
        toolbar.preview:Show()
        toolbar.preview:SetChecked(self.db.aura.previewMove and true or false)
    else
        toolbar.preview:Hide()
    end
    if self.db.screen then
        toolbar.blizz:Show()
        toolbar.blizz:SetChecked(self.db.screen.showBlizz and true or false)
    else
        toolbar.blizz:Hide()
    end
    local h = self.selected
    if not h then
        sel.name:SetText("|cff999999Hacé clic en un elemento para elegirlo y ver sus opciones.|r")
        if self.HideQuick then self:HideQuick() end
        return
    end
    local locked = h.Locked and h:Locked()
    sel.name:SetText("Elegido: " .. GOLD_HEX .. h.label .. "|r" ..
        (locked and "   |cffff6060(bloqueado hasta salir de combate)|r" or ""))
    if self.ShowQuick then self:ShowQuick(h) end
end

local function OverlayLook(m)
    local o = m.overlay
    if not o then return end
    if m.protected and InCombatLockdown() then
        o:SetBackdropColor(0.8, 0.1, 0.1, 0.30)
        o:SetBackdropBorderColor(1, 0.3, 0.3, 0.9)
    elseif H.selected == m then
        o:SetBackdropColor(0.1, 0.8, 0.2, 0.40)
        o:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    else
        o:SetBackdropColor(0.1, 0.8, 0.2, 0.30)
        o:SetBackdropBorderColor(0.3, 1, 0.4, 0.9)
    end
end

local function GetOverlay(m)
    if m.overlay then return m.overlay end
    m.Nudge = MoverNudge
    m.Locked = function(self) return self.protected and InCombatLockdown() end
    m.SetSelected = function(self) OverlayLook(self) end
    m.IsAvailable = function(self) return H:MoverSelectable(self) end
    m.Reset = function(self) H:ResetPosition(self.key) end
    local o = CreateFrame("Frame", nil, UIParent)
    o:SetFrameStrata("DIALOG")
    o:SetFrameLevel(20)
    o:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    o:EnableMouse(true)
    local t = o:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 11, "OUTLINE")
    t:SetPoint("CENTER", o, "CENTER", 0, 0)
    t:SetText("|cff60ff60" .. m.label .. "|r")
    o:SetScript("OnMouseDown", function(_, btn)
        if btn ~= "LeftButton" then return end
        H:Select(m)
        if m:Locked() then
            H:Print(m.label .. ": bloqueado en combate (el juego no deja moverlo hasta salir).")
            return
        end
        if not H:MoverActive(m) then
            -- esta pegado a otra cosa: al arrastrarlo se separa donde esta
            if not m.detach then return end
            o.pendingDetach = true
            o.downX, o.downY = GetCursorPosition()
            return
        end
        m.frame:StartMoving()
        o.moving = true
    end)
    o:SetScript("OnUpdate", function()
        if not o.pendingDetach then return end
        if not IsMouseButtonDown("LeftButton") then o.pendingDetach = nil; return end
        local x, y = GetCursorPosition()
        if math.abs(x - o.downX) + math.abs(y - o.downY) < 8 then return end
        o.pendingDetach = nil
        local cx, cy = m.frame:GetCenter()
        if cx then H.db.pos[m.key] = { "CENTER", "BOTTOMLEFT", cx, cy } end
        local ok, err = pcall(m.detach)
        if not ok then H:Print("|cffff4040ERROR al separar " .. m.label .. ":|r " .. tostring(err)) return end
        H:ApplyMoverPosition(m.key)
        m.frame:StartMoving()
        o.moving = true
        o.detached = true
        H:Print(m.label .. ": ahora se mueve aparte (en sus opciones lo podés volver a pegar).")
    end)
    o:SetScript("OnMouseUp", function(_, btn)
        if o.moving then
            m.frame:StopMovingOrSizing()
            m.frame:SetUserPlaced(false)
            o.moving = false
            H:SaveMoverPosition(m.key)
            local s = H:Rel(m.frame)
            local l, r, b, tp = m.frame:GetLeft(), m.frame:GetRight(), m.frame:GetBottom(), m.frame:GetTop()
            if l and r and b and tp then
                local dx, dy = H:SnapDelta(l * s, r * s, b * s, tp * s)
                if dx ~= 0 or dy ~= 0 then MoverNudge(m, dx, dy) end
            end
            if o.detached then o.detached = nil; H:ApplyAll() end
        elseif btn == "RightButton" then
            H:Select(m)
            H:OpenMoveMenu(m)
            return
        end
        o.pendingDetach = nil
        H:RefreshSelection()
    end)
    o:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(m.label, 1, 0.82, 0)
        GameTooltip:AddLine("Arrastrar: mover (con imán a la grilla)", 1, 1, 1)
        GameTooltip:AddLine("Clic: elegir, ver sus opciones y mover con las flechas", 1, 1, 1)
        GameTooltip:AddLine("Clic derecho: menú de opciones", 1, 1, 1)
        if not H:MoverActive(m) and m.detach then GameTooltip:AddLine("Está pegado: arrastralo para separarlo.", 0.7, 0.9, 1) end
        if m.protected then GameTooltip:AddLine("En combate queda bloqueado.", 1, 0.5, 0.5) end
        GameTooltip:Show()
    end)
    o:SetScript("OnLeave", function() GameTooltip:Hide() end)
    m.overlay = o
    return o
end

function H:RefreshMoveLook()
    if not self.moveMode then return end
    for _, key in ipairs(self.moverOrder) do OverlayLook(self.movers[key]) end
    self:EachFeature(function(f, key)
        if f.OnMoveLook then
            local ok, err = pcall(f.OnMoveLook, f)
            if not ok then H:Print("|cffff4040ERROR en " .. key .. ":|r " .. tostring(err)) end
        end
    end)
    self:RefreshSelection()
end

function H:SetMoveMode(on)
    if not self.built then return end
    if not guide then BuildGuide() end
    self.moveMode = on and true or false
    for _, key in ipairs(self.moverOrder) do
        local m = self.movers[key]
        if self.moveMode and self:MoverSelectable(m) then
            local o = GetOverlay(m)
            o:ClearAllPoints()
            o:SetAllPoints(m.frame)
            OverlayLook(m)
            o:Show()
        elseif m.overlay then
            if m.overlay.moving then
                m.frame:StopMovingOrSizing()
                m.frame:SetUserPlaced(false)
                m.overlay.moving = false
                self:SaveMoverPosition(key)
            end
            m.overlay:Hide()
        end
    end
    self:EachFeature(function(f, key)
        if f.OnMoveMode then
            local ok, err = pcall(f.OnMoveMode, f, self.moveMode)
            if not ok then H:Print("|cffff4040ERROR en " .. key .. ":|r " .. tostring(err)) end
        end
    end)
    if self.moveMode then
        guide:Show(); toolbar:Show()
        hud:SetAlpha(1)
        local h = self.selected
        if h and h.IsAvailable and not h:IsAvailable() then self:Select(nil) end
    else
        guide:Hide(); toolbar:Hide()
        if self.selected then self:Select(nil) end
    end
    self:UpdateNudgeBindings()
    self:RefreshSelection()
end

---------------------------------------------------------------------------
-- Aplicar toda la configuracion
---------------------------------------------------------------------------
local function UpdateAll()
    UpdateHealth()
    UpdatePower()
end

function H:ApplyAll()
    if not self.built then return end
    self:ApplyStyle()
    self:Layout()
    self:ApplyPositions()
    if self.module and self.module.Refresh then self.module:Refresh() end
    self:EachFeature(function(f, key)
        if f.Refresh then
            local ok, err = pcall(f.Refresh, f)
            if not ok then H:Print("|cffff4040ERROR en " .. key .. ":|r " .. tostring(err)) end
        end
    end)
    UpdateAll()
    if self.moveMode then self:SetMoveMode(true) end
end

---------------------------------------------------------------------------
-- Perfiles: cada personaje tiene lo suyo; se guarda una copia en la
-- cuenta para poder copiarla desde otro personaje.
---------------------------------------------------------------------------
function H:CharKey()
    return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?")
end

local function Store()
    ForeverHUDGlobal = ForeverHUDGlobal or {}
    ForeverHUDGlobal.chars = ForeverHUDGlobal.chars or {}
    return ForeverHUDGlobal.chars
end

function H:SnapshotProfile()
    if not self.db then return end
    Store()[self:CharKey()] = { class = playerClass, data = DeepCopy(self.db) }
end

function H:StoredProfiles()
    local list, me = {}, self:CharKey()
    for key, v in pairs(Store()) do
        if key ~= me and type(v) == "table" and v.data then
            list[#list + 1] = { key = key, class = v.class }
        end
    end
    table.sort(list, function(a, b) return a.key < b.key end)
    return list
end

local function ReplaceDB(data)
    wipe(ForeverHUDDB)
    for k, v in pairs(data) do ForeverHUDDB[k] = v end
    Migrate(ForeverHUDDB)
    H.db = CopyDefaults(H.defaults, ForeverHUDDB)
    H.db.dbVersion = 2
    MigrateLook(H.db)
    H:ApplyAll()
    H:SnapshotProfile()
    if H.Config then H.Config:RefreshAll() end
end

function H:CopyProfileFrom(key)
    local src = Store()[key]
    if not src or not src.data then return end
    ReplaceDB(DeepCopy(src.data))
    self:Print("configuración copiada de " .. key .. ".")
end

-- Solo las posiciones (de ForeverHUD y de los marcos de Blizzard)
function H:CopyPositionsFrom(key)
    local src = Store()[key]
    if not src or not src.data then return end
    self.db.pos = DeepCopy(src.data.pos or {})
    self.db.blizz = DeepCopy(src.data.blizz or {})
    CopyDefaults(self.defaults, self.db)
    self:ApplyAll()
    self:SnapshotProfile()
    if self.Config then self.Config:RefreshAll() end
    self:Print("posiciones copiadas de " .. key .. ".")
end

function H:DeleteStoredProfile(key)
    Store()[key] = nil
end

function H:ResetAll()
    ReplaceDB({})
    self:Print("configuración reiniciada.")
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local driver = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")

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
        if arg1 == "ForeverHUD" then H:InitDB() end
    elseif event == "PLAYER_LOGIN" then
        if not H.db then H:InitDB() end
        playerGUID = UnitGUID("player")
        local _, class = UnitClass("player")
        playerClass = class
        local ok, err = pcall(Build)
        if not ok then
            H:Print("|cffff4040ERROR al construir el HUD:|r " .. tostring(err))
            H:Print("Copiá este mensaje y pasáselo a Claude.")
            return
        end
        H.built = true
        local ok2, err2 = pcall(H.ApplyAll, H)
        if not ok2 then
            H:Print("|cffff4040ERROR al aplicar la configuración:|r " .. tostring(err2))
        end
        H:SnapshotProfile()
        for _, e in ipairs({
            "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_DISPLAYPOWER",
            "UNIT_MANA", "UNIT_RAGE", "UNIT_ENERGY", "UNIT_RUNIC_POWER",
            "UNIT_MAXMANA", "UNIT_MAXRAGE", "UNIT_MAXENERGY", "UNIT_MAXRUNIC_POWER",
            "PLAYER_ENTERING_WORLD", "COMBAT_LOG_EVENT_UNFILTERED",
            "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE",
            "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT",
        }) do
            self:RegisterEvent(e)
        end
        hud:SetAlpha(1)
        hud:Show()
        UpdateAll()
        driver:SetScript("OnUpdate", OnUpdate)
        H:Print("v" .. H.version .. " cargado. Escribí /fhud para abrir la configuración.")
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
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Todavia no hay bloqueo de combate: se sueltan las flechas ahora
        H:UpdateNudgeBindings(true)
        if H.moveMode then
            H:RefreshMoveLook()
            H:Print("en combate: barras de acción, marcos de unidad y grupo quedan bloqueados hasta salir de combate.")
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if H.pendingPositions then
            H.pendingPositions = nil
            H:ApplyPositions()
        end
        if H.moveMode then
            H:UpdateNudgeBindings()
            H:RefreshMoveLook()
        end
    elseif event == "PLAYER_LOGOUT" then
        H:SnapshotProfile()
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

local function Changed()
    H:ApplyAll()
    if H.Config then H.Config:RefreshAll() end
end

SLASH_FOREVERHUD1 = "/fhud"
SLASH_FOREVERHUD2 = "/foreverhud"
SlashCmdList["FOREVERHUD"] = function(msg)
    local cmd, arg = (msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    arg = (arg or ""):lower()
    local db = H.db
    if not H.built then
        H:Print("el HUD no se pudo construir; revisá el error que salió al entrar.")
        return
    end
    if cmd == "" or cmd == "config" or cmd == "opciones" then
        if H.Config then H.Config:Toggle() end
    elseif cmd == "unlock" or cmd == "move" or cmd == "mover" then
        H:SetMoveMode(true)
    elseif cmd == "lock" then
        H:SetMoveMode(false)
    elseif cmd == "scale" then
        local s = tonumber(arg)
        if s and s >= 0.5 and s <= 2 then
            H:SetScale(s)
            if H.Config then H.Config:RefreshAll() end
            H:Print("escala " .. s)
        else
            H:Print("uso: /fhud scale 0.5 - 2")
        end
    elseif cmd == "fade" then
        db.fade = OnOff(arg, db.fade); H:Print("atenuado fuera de combate " .. State(db.fade)); Changed()
    elseif cmd == "swing" then
        db.swing = OnOff(arg, db.swing); H:Print("swing timer " .. State(db.swing)); Changed()
    elseif cmd == "cd" then
        db.cds = OnOff(arg, db.cds); H:Print("cooldowns " .. State(db.cds)); Changed()
    elseif cmd == "auras" then
        db.auras = OnOff(arg, db.auras); H:Print("barras de auras " .. State(db.auras)); Changed()
    elseif cmd == "reset" then
        if arg == "meter" or arg == "medidor" or arg == "daño" or arg == "dano" then
            if H.features.meter and H.features.meter.Reset then H.features.meter:Reset() end
        elseif arg == "" then
            H:ResetAll()
        else
            H:Print("uso: /fhud reset (toda la configuración) o /fhud reset meter (borrar las peleas del medidor)")
        end
    elseif H.commands[cmd] then
        H.commands[cmd](arg)
    else
        H:Print("comandos:")
        H:Print("  /fhud                - abrir la configuración")
        H:Print("  /fhud mover | lock   - modo mover (todo lo de la pantalla)")
        H:Print("  /fhud scale 1.2      - tamaño (0.5 a 2)")
        H:Print("  /fhud fade on|off    - atenuar fuera de combate")
        H:Print("  /fhud swing on|off   - temporizador de golpe blanco")
        H:Print("  /fhud cd on|off      - fila de cooldowns")
        H:Print("  /fhud auras on|off   - barras de SnD / Ruptura / etc.")
        H:Print("  /fhud reset          - volver a la configuración por defecto")
        for _, line in ipairs(H.commandHelp) do H:Print(line) end
    end
end
