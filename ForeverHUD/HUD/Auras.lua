-- ForeverHUD - HUD\Auras.lua
-- Rastreador de auras para todas las clases (estilo WeakAuras liviano).
-- Cada aura va en un grupo y cada grupo se arma como quiera el usuario:
-- forma (barras, iconos, texto o contador), lugar (pegado al HUD, al costado,
-- al lado del marco del objetivo o suelto), hacia donde crece, tamaños, textos,
-- orden, cuando se ve, brillo y aviso de vencimiento. Tambien la fila de
-- cooldowns, los totems del chaman y los buffs que se pueden purgar.
-- Lo que vigila cada clase por defecto esta en HUD\Clases.lua.

local H = ForeverHUD
local A = {}
H:RegisterFeature("auras", A)
H.Auras = A

local floor, ceil, max, min, format, GetTime = math.floor, math.ceil, math.max, math.min, string.format, GetTime
local W = H.WIDTH

H.defaults.aura = {
    over = {},          -- cambios a las auras de la clase: [clave] = { off, group, unit, mine, harm, color, warn... }
    custom = {},        -- auras agregadas por el usuario
    groups = {},        -- ajustes de cada grupo
    order = {},         -- orden de los grupos
    nextId = 1,
    weaponWarn = true,  -- chaman: aviso de encantamiento de arma
    weaponMin = 3,      -- minutos
    previewMove = true, -- (v1.47) vista previa en el modo mover
    previewCfg = true,  -- (v1.47) vista previa con las paginas de auras abiertas
    icdAuto = true,     -- (v1.60) reconocer solos los abalorios y encantamientos con cooldown interno
    icdIgnore = {},     -- (v1.60) los que quitaste de la lista (no se vuelven a agregar solos)
}

-- (v1.48) Un armado para cada juego de talentos (principales y secundarios)
H.defaults.specLayouts = {
    enabled = false,
    auras = true,       -- lista de auras y grupos (con sus lugares)
    cds = true,         -- fila de cooldowns
    pos = false,        -- posiciones de todo lo de la pantalla (ForeverHUD y Blizzard)
    current = nil,      -- juego de talentos que esta cargado ahora (1 o 2)
    saved = {},         -- [1] / [2] = armado guardado
}

---------------------------------------------------------------------------
-- Grupos que trae el addon (cada uno se puede cambiar entero)
---------------------------------------------------------------------------
local PRESETS = {
    counter = { label = "Contador (como los combos)", form = "pips", anchor = "above", grow = "down",
        barW = W + 6, barH = 12, icon = 14, gap = 3, font = 10, name = false, time = false, stacks = true,
        iconShow = false, sort = "list", show = "always", glow = true, flash = false, warnSec = 0 },
    procs = { label = "Procs", form = "icons", anchor = "above", grow = "center",
        barW = 160, barH = 14, icon = 34, gap = 6, font = 14, name = false, time = true, stacks = true,
        iconShow = true, sort = "list", show = "always", glow = true, flash = false, warnSec = 0 },
    under = { label = "Debajo del HUD", form = "bars", anchor = "below", grow = "down",
        barW = W - 16, barH = 8, icon = 14, gap = 0, font = 9, name = true, time = true, stacks = true,
        iconShow = true, sort = "list", show = "always", glow = false, flash = true, warnSec = 3 },
    totems = { label = "Tótems", kind = "totems", form = "icons", anchor = "below", grow = "center",
        barW = 160, barH = 10, icon = 26, gap = 4, font = 10, name = false, time = true, stacks = false,
        iconShow = true, sort = "list", show = "always", glow = false, flash = false, warnSec = 0 },
    buffs = { label = "Tus buffs", form = "icons", anchor = "left", grow = "down",
        barW = 140, barH = 12, icon = 26, gap = 3, font = 11, name = false, time = true, stacks = true,
        iconShow = true, sort = "list", show = "always", glow = false, flash = true, warnSec = 3 },
    -- (v1.60) cooldowns internos: dorada mientras dura el efecto, gris mientras espera, verde lista
    icd = { label = "Abalorios y encantamientos", form = "bars", anchor = "below", grow = "down",
        barW = W - 16, barH = 10, icon = 14, gap = 2, font = 9, name = true, time = true, stacks = false,
        iconShow = true, sort = "list", show = "target", glow = false, flash = false, warnSec = 0 },
    purge = { label = "Purgar (buffs de magia del objetivo)", kind = "purge", form = "icons", anchor = "target", grow = "right",
        barW = 140, barH = 12, icon = 24, gap = 3, font = 10, name = false, time = true, stacks = true,
        iconShow = true, sort = "list", show = "always", glow = true, flash = false, warnSec = 0 },
}
local PRESET_ORDER = { "counter", "procs", "under", "icd", "totems", "buffs", "purge" }
A.PRESETS = PRESETS

local OPT = {
    form = {
        { value = "bars", text = "Barras con tiempo" }, { value = "icons", text = "Íconos con contador" },
        { value = "text", text = "Solo texto grande" }, { value = "pips", text = "Contador (como combos)" },
    },
    anchor = {
        { value = "below", text = "Debajo del HUD" }, { value = "above", text = "Arriba del HUD" },
        { value = "left", text = "A la izquierda del HUD" }, { value = "right", text = "A la derecha del HUD" },
        { value = "target", text = "Al lado del marco del objetivo" }, { value = "free", text = "Suelto (modo mover)" },
    },
    grow = {
        { value = "down", text = "Hacia abajo" }, { value = "up", text = "Hacia arriba" },
        { value = "right", text = "Hacia la derecha" }, { value = "left", text = "Hacia la izquierda" },
        { value = "center", text = "En fila, desde el centro" },
    },
    sort = { { value = "list", text = "Como en la lista" }, { value = "time", text = "La que vence primero" } },
    show = {
        { value = "always", text = "Siempre" }, { value = "combat", text = "Solo en combate" },
        { value = "target", text = "En combate o con enemigo" },
    },
    unit = {
        { value = "player", text = "En vos" }, { value = "target", text = "En el objetivo" },
        { value = "focus", text = "En el foco" }, { value = "group", text = "En el grupo" },
        { value = "pet", text = "En tu mascota" },
    },
}
OPT.addUnit = {
    { value = "player", text = "En vos" }, { value = "target", text = "En el objetivo" },
    { value = "focus", text = "En el foco" }, { value = "group", text = "En el grupo" },
    { value = "pet", text = "En tu mascota" }, { value = "cd", text = "Cooldown (hechizo)" },
    { value = "icd", text = "Cooldown interno (abalorio)" },
}
OPT.show = OPT.show
OPT.auraShow = {
    { value = "present", text = "Cuando está" }, { value = "missing", text = "Cuando falta (en gris)" },
    { value = "always", text = "Siempre (gris si falta)" },
}
OPT.cdShow = {
    { value = "ready", text = "Solo cuando está listo (con brillo)" }, { value = "cd", text = "Solo mientras se recarga" },
    { value = "always", text = "Siempre" },
}
A.OPT = OPT
local UNIT_SHORT = { player = "Vos", target = "Objetivo", focus = "Foco", group = "Grupo", pet = "Mascota" }

local function DB() return H.db.aura end

---------------------------------------------------------------------------
-- Errores al chat (el mismo mensaje como mucho cada 30 s)
---------------------------------------------------------------------------
local lastErr = {}
local function Report(where, err)
    local k = where .. tostring(err)
    local now = GetTime()
    if lastErr[k] and now - lastErr[k] < 30 then return end
    lastErr[k] = now
    H:Print("|cffff4040ERROR en auras (" .. where .. "):|r " .. tostring(err))
end
local function Safe(where, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then Report(where, err) end
end
A.Safe = Safe

local function Fire(key, text, sub)
    local F = H.features.alerts
    if F and F.Fire then Safe("alerta", F.Fire, F, key, text, sub) end
end

local function SpecOK(spec, cur)
    if not spec then return true end
    if type(spec) == "number" then return spec == cur end
    for _, s in ipairs(spec) do if s == cur then return true end end
    return false
end
A.SpecOK = SpecOK

local function Known(name)
    -- GetSpellInfo(nombre) solo devuelve algo si el hechizo esta en tu libro
    return name and GetSpellInfo(name) ~= nil
end

---------------------------------------------------------------------------
-- Lista de auras: las de la clase (con los cambios del usuario) y las propias
---------------------------------------------------------------------------
local FIELDS = { "unit", "harm", "mine", "group", "color", "max", "warnMissing", "warnProc", "warnExpire", "warnFull", "off", "spec", "band",
    "show", "minStacks", "maxStacks", "below", "type", "cdShow", "icd" }

local function Flatten(d)
    local e = {}
    for k, v in pairs(d) do e[k] = v end
    if d.warn then
        e.warnMissing = d.warn.missing or nil
        e.warnProc = d.warn.proc or nil
        e.warnExpire = d.warn.expire or nil
        e.warnFull = d.warn.full or nil
        e.warn = nil
    end
    return e
end

function A:BuildEntries()
    local db = DB()
    local all, act = {}, {}
    local cls = H.AuraClasses and H.AuraClasses[self.class]
    if cls and cls.auras then
        for _, d in ipairs(cls.auras) do
            local e = Flatten(d)
            e.key = d.key or tostring(d.id)
            local o = db.over[e.key]
            if o then for _, f in ipairs(FIELDS) do if o[f] ~= nil then e[f] = o[f] end end end
            all[#all + 1] = e
        end
    end
    for _, c in ipairs(db.custom) do
        local e = {}
        for k, v in pairs(c) do e[k] = v end
        e.custom = true
        all[#all + 1] = e
    end
    for i, e in ipairs(all) do
        e.index = i
        if e.id then
            local n, _, ic = GetSpellInfo(e.id)
            e.name = n or e.name
            e.icon = ic or e.icon
        end
        if e.type == "combo" and not e.name then e.name = "Puntos de combo" end
        if e.type == "item" and not e.name and e.item then e.name = GetItemInfo(e.item) end
        if e.off == false then e.off = nil end
        -- (v1.60) uno reconocido solo que no salta hace una semana (te sacaste el abalorio)
        if e.type == "icd" and e.auto and e.seen and time and time() - e.seen > 604800 then e.stale = true end
        if not e.off and not e.stale and e.name and SpecOK(e.spec, self.spec) then act[#act + 1] = e end
    end
    self.all, self.entries = all, act
    self.hasCDEntries = nil
    for _, e in ipairs(act) do if e.type == "cd" or e.type == "item" then self.hasCDEntries = true end end
    self.bandVersion = (self.bandVersion or 0) + 1
end

-- (v1.49) Auras para los marcos de banda: las de tu lista con "En los marcos de banda"
-- (de cualquiera si no es "solo las mias"). Las usa UI\RaidFrames.lua.
function A:BandDefs()
    local out = {}
    for _, e in ipairs(self.entries or {}) do
        if e.band and e.name then
            out[#out + 1] = { id = e.id, name = e.name, harm = e.harm, any = not e.mine }
        end
    end
    return out, self.bandVersion or 0
end

-- Cambia un campo de un aura (en las de la clase se guarda como cambio aparte)
function A:SetField(e, field, value)
    local db = DB()
    if e.custom then
        for _, c in ipairs(db.custom) do
            if c.key == e.key then c[field] = value end
        end
    else
        db.over[e.key] = db.over[e.key] or {}
        db.over[e.key][field] = value
    end
    e[field] = value
    self:Refresh()
end

function A:AddCustom(text, unit, opts)
    local db = DB()
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end
    local id, name = tonumber(text), nil
    if id then
        name = GetSpellInfo(id)
        if not name then H:Print("no encontré el hechizo con ID " .. id .. ".") return end
    else
        name = text
    end
    unit = unit or "player"
    if unit == "cd" then
        -- (v1.50) un cooldown en un grupo (por ejemplo, "solo cuando esta listo")
        if not id and not GetSpellInfo(name) then H:Print("para un cooldown, el hechizo tiene que estar en tu libro (o usá su ID).") return end
        opts = opts or {}
        opts.type, opts.cdShow, opts.group = "cd", opts.cdShow or "ready", opts.group or "procs"
        unit = "player"
    elseif unit == "icd" then
        -- (v1.60) el buff que da un abalorio o encantamiento; el tiempo lo aprende entre dos procs
        opts = opts or {}
        opts.type, opts.group = "icd", opts.group or "icd"
        unit = "player"
    end
    local c = { key = "c" .. db.nextId, id = id, name = (not id) and name or nil, unit = unit,
        harm = (unit == "target" or unit == "focus") or nil, mine = (unit ~= "player") or nil,
        group = (unit == "player") and "buffs" or "under" }
    if unit == "player" and opts and opts.type == "icd" then c.mine = nil end
    for _, c2 in ipairs(db.custom) do
        if (id and c2.id == id) or (not id and c2.name and c2.name:lower() == name:lower()) then
            H:Print(name .. " ya está en tu lista.")
            return
        end
    end
    if opts then for k, v in pairs(opts) do c[k] = v end end
    db.nextId = db.nextId + 1
    db.custom[#db.custom + 1] = c
    self:Refresh()
    H:Print("agregada a la lista: " .. name .. ".")
    return c.key
end

function A:Remove(e)
    local db = DB()
    if e.custom then
        if e.auto and e.id then db.icdIgnore[e.id] = true end
        for i = #db.custom, 1, -1 do if db.custom[i].key == e.key then tremove(db.custom, i) end end
        self:Refresh()
    else
        self:SetField(e, "off", not e.off or nil)
    end
end

function A:RestoreClass()
    local db = DB()
    wipe(db.over)
    wipe(db.custom)
    if db.icdIgnore then wipe(db.icdIgnore) end
    self:Refresh()
end

---------------------------------------------------------------------------
-- Grupos
---------------------------------------------------------------------------
function A:EnsureGroups()
    local db = DB()
    for _, key in ipairs(PRESET_ORDER) do
        if type(db.groups[key]) ~= "table" then db.groups[key] = H.DeepCopy(PRESETS[key]) end
        local s = db.groups[key]
        for k, v in pairs(PRESETS[key]) do if s[k] == nil then s[k] = H.DeepCopy(v) end end
    end
    -- orden: los guardados primero, despues los que falten
    local seen, order = {}, {}
    for _, key in ipairs(db.order) do
        if db.groups[key] and not seen[key] then order[#order + 1] = key; seen[key] = true end
    end
    for _, key in ipairs(PRESET_ORDER) do
        if not seen[key] then order[#order + 1] = key; seen[key] = true end
    end
    for key in pairs(db.groups) do
        if not seen[key] then order[#order + 1] = key; seen[key] = true end
    end
    db.order = order
    for _, key in ipairs(order) do self:GroupFrame(key) end
end

function A:GroupFrame(key)
    self.groups = self.groups or {}
    local g = self.groups[key]
    if g then return g end
    g = { key = key, pool = {}, items = {} }
    local f = CreateFrame("Frame", nil, H.frame)
    f:SetWidth(1)
    f:SetHeight(1)
    f:EnableMouse(false)
    f:Hide()
    g.frame = f
    local mk = "aura_" .. key
    self.nGroups = (self.nGroups or 0) + 1
    H.defaults.pos[mk] = H.defaults.pos[mk] or { "CENTER", "CENTER", 220, 140 - self.nGroups * 30 }
    H:RegisterMover(mk, "Auras: " .. ((DB().groups[key] or {}).label or key), f,
        function() local s = DB().groups[key]; return s and s.anchor == "free" end, {
            scaled = true,
            page = "auragroups",
            beforePage = function() A.cfgGroup = key end,
            -- pegado al HUD tambien se elige (si se ve) y al arrastrarlo pasa a "Suelto"
            selectable = function() return DB().groups[key] and f:IsShown() and f:GetWidth() > 2 end,
            detach = function() DB().groups[key].anchor = "free" end,
            quick = function() return A:QuickItems(key) end,
        })
    self.groups[key] = g
    return g
end

function A:NewGroup()
    local db = DB()
    local n = 1
    while db.groups["g" .. n] do n = n + 1 end
    local key = "g" .. n
    local s = H.DeepCopy(PRESETS.buffs)
    s.label = "Grupo " .. n
    s.anchor = "free"
    s.grow = "right"
    db.groups[key] = s
    db.order[#db.order + 1] = key
    self:GroupFrame(key)
    self:Refresh()
    if H.moveMode then H:SetMoveMode(true) end
    return key
end

function A:DeleteGroup(key)
    local db = DB()
    if PRESETS[key] or not db.groups[key] then return end
    db.groups[key] = nil
    for i = #db.order, 1, -1 do if db.order[i] == key then tremove(db.order, i) end end
    -- las auras de ese grupo vuelven a "Debajo del HUD"
    for _, o in pairs(db.over) do if o.group == key then o.group = nil end end
    for _, c in ipairs(db.custom) do if c.group == key then c.group = "under" end end
    local g = self.groups[key]
    if g then g.frame:Hide() end
    self:Refresh()
end

function A:ResetGroup(key)
    local db = DB()
    if PRESETS[key] then
        db.groups[key] = H.DeepCopy(PRESETS[key])
    elseif db.groups[key] then
        local label = db.groups[key].label
        db.groups[key] = H.DeepCopy(PRESETS.buffs)
        db.groups[key].label, db.groups[key].anchor = label, "free"
    end
    self:Refresh()
end

-- Grupos para elegir en la configuracion (los especiales de clase solo si corresponden)
function A:GroupOptions(includeSpecial)
    local db, cls = DB(), H.AuraClasses and H.AuraClasses[self.class] or {}
    local out = {}
    for _, key in ipairs(db.order) do
        local s = db.groups[key]
        local special = s and s.kind
        local ok = s and (not special or (includeSpecial and ((special == "totems" and cls.totems) or (special == "purge" and cls.purge))))
        if ok then out[#out + 1] = { value = key, text = s.label or key } end
    end
    if not includeSpecial then out[#out + 1] = { value = "none", text = "Solo en los marcos de banda" } end
    return out
end

---------------------------------------------------------------------------
-- Elementos: barra, icono, texto y contador
---------------------------------------------------------------------------
local GLOW_TEX = "Interface\\Buttons\\UI-ActionButton-Border"
local QMARK = "Interface\\Icons\\INV_Misc_QuestionMark"

local function NewBar(parent)
    local b = H:Bar(parent, 100, 8, 1, 1, 1, 8)
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = ic
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", b.bar, "LEFT", 3, 0)
    b.text:SetJustifyH("LEFT")
    b.form = "bars"
    return b
end

local function NewIcon(parent)
    local f = H:Panel(parent, 26, 26, 8)
    local ic = f:CreateTexture(nil, "ARTWORK")
    ic:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
    ic:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = ic
    local cd = CreateFrame("Cooldown", nil, f)
    cd:SetAllPoints(ic)
    cd:SetReverse(true)
    f.cd = cd
    local tf = CreateFrame("Frame", nil, f)
    tf:SetAllPoints(f)
    tf:SetFrameLevel(cd:GetFrameLevel() + 2)
    f.time = tf:CreateFontString(nil, "OVERLAY")
    f.time:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.count = tf:CreateFontString(nil, "OVERLAY")
    f.count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 2)
    f.label = tf:CreateFontString(nil, "OVERLAY")
    f.label:SetPoint("TOP", f, "BOTTOM", 0, -1)
    local gl = tf:CreateTexture(nil, "OVERLAY")
    gl:SetTexture(GLOW_TEX)
    gl:SetBlendMode("ADD")
    gl:SetPoint("CENTER", f, "CENTER", 0, 0)
    gl:Hide()
    f.glow = gl
    f.form = "icons"
    return f
end

local function NewText(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(60)
    f:SetHeight(30)
    f:EnableMouse(false)
    f.time = f:CreateFontString(nil, "OVERLAY")
    f.time:SetPoint("TOP", f, "TOP", 0, 0)
    f.label = f:CreateFontString(nil, "OVERLAY")
    f.label:SetPoint("TOP", f.time, "BOTTOM", 0, -1)
    f.form = "text"
    return f
end

local function NewPips(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(100)
    f:SetHeight(12)
    f:EnableMouse(false)
    f.pips = {}
    f.form = "pips"
    return f
end

local NEW = { bars = NewBar, icons = NewIcon, text = NewText, pips = NewPips }

-- Tamaños del elemento segun los ajustes del grupo; devuelve ancho, alto y corrimiento x
local function Style(el, s)
    if el.form == "bars" then
        el:SetWidth(s.barW + 6)
        el.width = s.barW
        el:SetBarHeight(s.barH, s.font)
        el.icon:ClearAllPoints()
        el.icon:SetWidth(s.icon)
        el.icon:SetHeight(s.icon)
        el.icon:SetPoint("RIGHT", el, "LEFT", -1, 0)
        if s.iconShow then el.icon:Show() else el.icon:Hide() end
        local ix = s.iconShow and (s.icon + 1) or 0
        return s.barW + 6 + ix, max(s.barH + 6, s.iconShow and s.icon or 0), ix
    elseif el.form == "icons" then
        el:SetWidth(s.icon)
        el:SetHeight(s.icon)
        el.time:SetFont(H.FONT, s.font, "OUTLINE")
        el.count:SetFont(H.FONT, max(8, floor(s.font * 0.85)), "OUTLINE")
        el.label:SetFont(H.FONT, max(7, floor(s.font * 0.75)), "OUTLINE")
        el.glow:SetWidth(s.icon * 1.85)
        el.glow:SetHeight(s.icon * 1.85)
        local lh = (s.name or s.kind == "totems") and (max(7, floor(s.font * 0.75)) + 3) or 0
        return s.icon, s.icon + lh, 0
    elseif el.form == "text" then
        local big = max(10, s.font * 2)
        el.time:SetFont(H.FONT, big, "THICKOUTLINE")
        el.label:SetFont(H.FONT, max(8, s.font), "OUTLINE")
        local w = max(60, s.barW * 0.6)
        el:SetWidth(w)
        el:SetHeight(big + (s.name and (s.font + 2) or 0))
        return w, big + (s.name and (s.font + 2) or 0), 0
    else -- pips
        el:SetWidth(s.barW)
        el:SetHeight(s.barH)
        return s.barW, s.barH, 0
    end
end

local function SetPips(el, n, mx, color, s)
    local gap = 3
    local pw = (s.barW - gap * (mx - 1)) / mx
    for i = 1, max(mx, #el.pips) do
        local p = el.pips[i]
        if i <= mx then
            if not p then
                p = H:Panel(el, pw, s.barH, 8)
                local fill = p:CreateTexture(nil, "ARTWORK")
                fill:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -2)
                fill:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 2)
                fill:SetTexture(H.BAR_TEX)
                p.fill = fill
                el.pips[i] = p
            end
            p:SetWidth(pw)
            p:SetHeight(s.barH)
            p:ClearAllPoints()
            p:SetPoint("LEFT", el, "LEFT", (i - 1) * (pw + gap), 0)
            p.fill:SetVertexColor(color[1], color[2], color[3])
            if i <= n then p.fill:Show() else p.fill:Hide() end
            local g = H.GOLD
            if n >= mx and s.glow then
                p:SetBackdropBorderColor(min(1, color[1] + 0.3), min(1, color[2] + 0.3), min(1, color[3] + 0.3), 1)
            else
                p:SetBackdropBorderColor(g[1], g[2], g[3], i <= n and 0.95 or 0.5)
            end
            p:Show()
        elseif p then
            p:Hide()
        end
    end
end

local function FmtTime(rem, decimals)
    if not rem or rem <= 0 then return "" end
    if rem >= 3600 then return ceil(rem / 3600) .. "h" end
    if rem >= 60 then return ceil(rem / 60) .. "m" end
    if rem < decimals then return format("%.1f", rem) end
    return tostring(floor(rem + 0.5))
end

---------------------------------------------------------------------------
-- Lectura de auras
---------------------------------------------------------------------------
local unitsBuf = {}
local function GroupUnits()
    wipe(unitsBuf)
    local n = GetNumRaidMembers and GetNumRaidMembers() or 0
    if n > 0 then
        for i = 1, n do unitsBuf[i] = "raid" .. i end
    else
        unitsBuf[1] = "player"
        local p = GetNumPartyMembers and GetNumPartyMembers() or 0
        for i = 1, p do unitsBuf[i + 1] = "party" .. i end
    end
    return unitsBuf
end
local function InGroup()
    return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 or (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0
end

local function Look(unit, e)
    local filter = (e.harm and "HARMFUL" or "HELPFUL") .. (e.mine and "|PLAYER" or "")
    local name, _, icon, count, _, duration, expires = UnitAura(unit, e.name, nil, filter)
    if name then return true, icon, count, duration, expires end
end

function A:Scan()
    if self.IcdDetect then Safe("abalorios", self.IcdDetect, self) end
    local quiet = not self.ready
    local inCombat = UnitAffectingCombat("player")
    for _, e in ipairs(self.entries) do
        local on, icon, count, dur, exp, who
        local u = e.unit or "player"
        if e.group == "none" or e.type == "cd" or e.type == "combo" or e.type == "item" then
            -- solo para los marcos de banda, o un cooldown (se mira al armar los grupos)
        elseif u == "group" then
            for _, gu in ipairs(GroupUnits()) do
                if UnitExists(gu) then
                    on, icon, count, dur, exp = Look(gu, e)
                    if on then who = UnitName(gu); break end
                end
            end
        elseif u == "player" or UnitExists(u) then
            on, icon, count, dur, exp = Look(u, e)
        end
        e.active = on or nil
        if e.type == "icd" then self:IcdProc(e, on, dur, exp) end
        if on then
            e.aicon, e.count, e.dur, e.exp, e.who = icon, count or 0, dur or 0, exp or 0, who
            if e.exp ~= e.lastExp then e.expFired = nil; e.lastExp = e.exp end
            if not e.wasActive and e.warnProc and not quiet then Fire("aproc", "¡" .. e.name .. "!", e.key) end
            if e.max and e.count >= e.max then
                if not e.fullFired and e.warnFull and not quiet then Fire("aproc", "¡" .. e.name .. " x" .. e.count .. "!", e.key) end
                e.fullFired = true
            else
                e.fullFired = nil
            end
        else
            e.fullFired = nil
            -- se cayo en combate: aviso (si la tenias que tener)
            if e.wasActive and e.warnMissing and inCombat and not quiet and self:MissingApplies(e) then
                Fire("amissing", "¡Sin " .. e.name .. "!", e.key)
            end
        end
        e.wasActive = e.active
    end
    self.ready = true
end

function A:MissingApplies(e)
    if not e.warnMissing or not Known(e.name) then return false end
    if UnitIsDeadOrGhost("player") then return false end
    if e.unit == "group" then return InGroup() end
    if e.unit == "target" then return UnitExists("target") and UnitCanAttack("player", "target") end
    if e.unit == "focus" then return UnitExists("focus") end
    if e.unit == "pet" then return UnitExists("pet") end
    return true
end

---------------------------------------------------------------------------
-- Que se muestra en cada grupo
---------------------------------------------------------------------------
-- (v1.47) Vista previa: los grupos se llenan con auras de ejemplo para
-- verlos y acomodarlos fuera de combate (modo mover o paginas de auras).
function A:PreviewOn()
    local db = H.db and H.db.aura
    if not db then return false end
    return (H.moveMode and db.previewMove) or (db.previewCfg and self:CfgVisible()) or self.previewForced or false
end

-- (v1.60.1) Una pagina de auras se ve de verdad en pantalla. Antes alcanzaba con
-- que se hubiera refrescado (la configuracion refresca todas sus paginas aunque
-- este cerrada) y la vista previa quedaba prendida para siempre.
function A:CfgVisible()
    if not self.cfgOpen then return false end
    for _, p in ipairs(self.cfgPages or {}) do
        if p:IsVisible() then return true end
    end
    self.cfgOpen = false
    return false
end

function A:SetPreview(v)
    self.previewForced = v and true or nil
    self.dirty = true
end

local SAMPLE_TOTEMS = {
    { "Tótem de tierra", "Interface\\Icons\\Spell_Nature_StoneSkinTotem" },
    { "Tótem de fuego", "Interface\\Icons\\Spell_Fire_SearingTotem" },
    { "Tótem de agua", "Interface\\Icons\\Spell_Nature_ManaRegenTotem" },
    { "Tótem de aire", "Interface\\Icons\\Spell_Nature_Windfury" },
}

function A:AddPreview()
    local db = DB()
    local now = GetTime()
    local cls = H.AuraClasses and H.AuraClasses[self.class] or {}
    for _, e in ipairs(self.entries) do
        if not e.active and e.group ~= "none" and e.type ~= "cd" and e.type ~= "combo" and e.type ~= "item" and e.type ~= "icd" and (e.show or "present") == "present" then
            local key = (e.group and db.groups[e.group] and not db.groups[e.group].kind) and e.group or "under"
            local g = self.groups[key]
            if g then
                local i = e.index or 1
                local dur = 30
                local count = e.max and min(e.max, 3 + (i % 3)) or ((i % 3 == 0) and 3 or 0)
                g.items[#g.items + 1] = { name = e.name, icon = e.aicon or e.icon, count = count, dur = dur,
                    exp = now + 4 + ((i * 7) % 25), color = e.color, max = e.max, entry = e, order = i, preview = true }
            end
        end
    end
    for _, key in ipairs(db.order) do
        local s, g = db.groups[key], self.groups[key]
        if s and g and #g.items == 0 then
            if s.kind == "totems" and cls.totems then
                for i, t in ipairs(SAMPLE_TOTEMS) do
                    g.items[#g.items + 1] = { name = t[1], icon = t[2], count = 0, dur = 120, exp = now + 30 * i,
                        warn = (i == 3) or nil, label = (i == 3) and "|cffff5040lejos|r" or nil, preview = true }
                end
            elseif s.kind == "purge" and cls.purge then
                g.items[#g.items + 1] = { name = "Buff de ejemplo", icon = "Interface\\Icons\\Spell_Holy_PowerWordShield",
                    count = 0, dur = 30, exp = now + 20, glowColor = { 0.55, 0.80, 1.00 }, preview = true }
            elseif key == "icd" then
                self:IcdPreview(g.items, now)
            elseif not s.kind and H.moveMode and not self:GroupUsed(key) and s.anchor == "free" then
                -- un grupo propio todavia sin auras: un ejemplo para ver su tamaño
                g.items[#g.items + 1] = { name = "Ejemplo", icon = QMARK, count = 0, dur = 30, exp = now + 15, preview = true }
            end
        end
    end
end

local function ShowOK(s)
    if H.moveMode or A:PreviewOn() then return true end
    if s.show == "combat" then return UnitAffectingCombat("player") end
    if s.show == "target" then
        return UnitAffectingCombat("player") or (UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target"))
    end
    return true
end

local totemBuffs = {}   -- [nombre del totem] = nombre del buff que da (lo aprende al verlo)
local function PlayerBuffNames()
    local t = {}
    for i = 1, 40 do
        local name, _, _, _, _, dur = UnitBuff("player", i)
        if not name then break end
        if not dur or dur == 0 then t[#t + 1] = name end
    end
    return t
end

function A:TotemItems(list)
    local names
    for slot = 1, 4 do
        local have, name, start, dur, icon = GetTotemInfo(slot)
        if have and name and name ~= "" and dur and dur > 0 then
            names = names or PlayerBuffNames()
            local ln, inRange = name:lower(), nil
            local learned = totemBuffs[name]
            for _, bn in ipairs(names) do
                local lb = bn:lower()
                if ln:find(lb, 1, true) or lb:find(ln, 1, true) then inRange = true; totemBuffs[name] = bn; break end
            end
            local far = learned and not inRange
            list[#list + 1] = { name = name, icon = icon, count = 0, dur = dur, exp = start + dur,
                warn = far, label = far and "|cffff5040lejos|r" or nil, short = true }
        end
    end
end

function A:PurgeItems(list)
    if not (UnitExists("target") and UnitCanAttack("player", "target")) then return end
    for i = 1, 40 do
        local name, _, icon, count, dtype, dur, exp = UnitBuff("target", i)
        if not name then break end
        if dtype == "Magic" then
            list[#list + 1] = { name = name, icon = icon, count = count or 0, dur = dur or 0, exp = exp or 0,
                glowColor = { 0.55, 0.80, 1.00 } }
        end
    end
end

local function ByTime(a, b)
    local ea = (a.exp and a.exp > 0) and a.exp or 1e12
    local eb = (b.exp and b.exp > 0) and b.exp or 1e12
    if ea == eb then return (a.order or 0) < (b.order or 0) end
    return ea < eb
end

-- (v1.50) Condiciones: que se ve de cada aura (o cooldown) ahora mismo
function A:ItemFor(e, now)
    if e.type == "icd" then return self:IcdItem(e, now) end
    if e.type == "item" then
        -- (v1.58) cuantos objetos tenes (por ejemplo, fragmentos de alma)
        local n = GetItemCount(e.item) or 0
        local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(e.item)
        return { name = e.name or name or "?", icon = icon or (GetItemIcon and GetItemIcon(e.item)) or e.icon, count = n,
            dur = 0, exp = 0, color = e.color, entry = e, order = e.index, showCount = true, warn = (n == 0) or nil }
    end
    if e.type == "combo" then
        -- (v1.53) combos sobre tu objetivo (druida en forma felina): se ven con combos o en forma felina
        local n = (GetComboPoints and GetComboPoints("player", "target")) or 0
        local cat = GetShapeshiftFormID and GetShapeshiftFormID() == 1
        if n >= (e.max or 5) then
            if e.warnFull and not e.fullFired and self.ready then Fire("aproc", "¡" .. (e.name or "Combos") .. " x" .. n .. "!", e.key) end
            e.fullFired = true
        else
            e.fullFired = nil
        end
        if n == 0 and not cat then return nil end
        return { name = e.name or "Combos", icon = e.icon, count = n, dur = 0, exp = 0, color = e.color,
            max = e.max or 5, entry = e, order = e.index }
    end
    if e.type == "cd" then
        if not Known(e.name) then return nil end
        local start, dur, enabled = GetSpellCooldown(e.name)
        local onCD = start and dur and dur > 1.5 and enabled == 1
        local mode = e.cdShow or "ready"
        if onCD and mode == "ready" then return nil end
        if not onCD and mode == "cd" then return nil end
        local _, _, icon = GetSpellInfo(e.name)
        local it = { name = e.name, icon = icon or e.icon, count = 0, color = e.color, entry = e, order = e.index }
        if onCD then
            it.dur, it.exp, it.dim = dur, start + dur, true
        else
            it.dur, it.exp, it.glowColor = 0, 0, { 1, 0.85, 0.2 }
        end
        return it
    end
    local show = e.show or "present"
    if e.active then
        if show == "missing" then return nil end
        local c = e.count or 0
        if e.minStacks and e.minStacks > 0 and c < e.minStacks then return nil end
        if e.maxStacks and e.maxStacks > 0 and c > e.maxStacks then return nil end
        if e.below and e.below > 0 then
            self.timeCond = true
            if not (e.exp and e.exp > 0 and e.exp - now <= e.below) then return nil end
        end
        return { name = e.name, icon = e.aicon or e.icon, count = e.count, dur = e.dur,
            exp = e.exp, color = e.color, who = e.who, max = e.max, entry = e, order = e.index }
    end
    if show == "missing" or show == "always" then
        -- falta: se ve en gris (solo si es un hechizo que conocés o la agregaste vos)
        if e.custom or Known(e.name) or not e.id then
            return { name = e.name, icon = e.aicon or e.icon, count = 0, dur = 0, exp = 0,
                color = e.color, entry = e, order = e.index, missing = true }
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- (v1.60) Cooldowns internos de abalorios y encantamientos. Los conocidos se
-- reconocen la primera vez que saltan (por el ID del buff); los demas se
-- agregan a mano y el tiempo se aprende midiendo entre dos procs.
---------------------------------------------------------------------------
do
    -- [ID del buff que da] = segundos de cooldown interno
    local ICD_DB = {
        [59626] = 35,                                   -- Magia negra (encantamiento de arma)
        [55637] = 60, [55767] = 60, [55775] = 60,       -- Bordados de capa: tejido de luz, brillo oscuro, guardia de espada
        [60229] = 45, [60233] = 45, [60234] = 45, [60235] = 45, -- Carta de la Luna Negra: Grandeza
        [60494] = 45,                                   -- Maldición agonizante
        [65019] = 45,                                   -- Runa de piedra de Mjolnir
        [64772] = 45,                                   -- Estela del cometa
        [60492] = 45,                                   -- Abrazo de la araña
        [64713] = 45,                                   -- Llamarada de los cielos
        [60064] = 45,                                   -- Reloj de sol del exiliado
        [65014] = 45,                                   -- Infusor de pirita
        [60437] = 45,                                   -- Peaje lúgubre
        [60302] = 45,                                   -- Piedra de afilar de meteorito
        [71401] = 45, [71541] = 45,                     -- Calavera colmillosusurrante
        [75458] = 45, [75456] = 45,                     -- Escama de crepúsculo afilada
        [75466] = 45, [75473] = 45,                     -- Escama de crepúsculo carbonizada
        [71605] = 100, [71636] = 100,                   -- Filacteria del Exánime sin nombre
        [67708] = 45, [67703] = 45, [67773] = 45, [67772] = 45, -- Veredicto / Elección de la muerte
        [71484] = 105, [71485] = 105, [71486] = 105, [71487] = 105, [71491] = 105, [71492] = 105, -- Voluntad del Portador de la Muerte
        [71556] = 105, [71557] = 105, [71558] = 105, [71559] = 105, [71560] = 105, [71561] = 105, -- (heroico)
    }
    A.ICD_DB = ICD_DB
    A.icdLast = {}

    local function Record(key)
        for _, c in ipairs(DB().custom) do if c.key == key then return c end end
    end

    -- Busca en tus buffs uno conocido que todavia no este en la lista
    function A:IcdDetect()
        local db = DB()
        if db.icdAuto == false then return end
        local added
        for i = 1, 40 do
            local name, _, _, _, _, _, _, _, _, _, id = UnitBuff("player", i)
            if not name then break end
            local sec = id and ICD_DB[id]
            if sec and not db.icdIgnore[id] then
                local key = "i" .. id
                local c = Record(key)
                if not c then
                    db.custom[#db.custom + 1] = { key = key, id = id, type = "icd", icd = sec, group = "icd",
                        unit = "player", auto = true, seen = time and time() or nil }
                    added = true
                    H:Print("cooldown interno de " .. name .. " (" .. sec .. " s) en «Abalorios y encantamientos».")
                end
            end
        end
        if added then self:BuildEntries() end
    end

    -- Un proc nuevo: arranca la espera y, si no sabe el tiempo, lo aprende
    function A:IcdProc(e, on, dur, exp)
        if not on or e.wasActive then return end
        local now = GetTime()
        local start = (exp and dur and exp > 0 and dur > 0) and (exp - dur) or now
        local last = self.icdLast[e.key]
        if last and start - last < 1 then return end   -- el mismo proc (se volvio a armar la lista)
        self.icdLast[e.key] = start
        local c = Record(e.key)
        if c and time then c.seen = time(); e.seen = c.seen end
        if last and not e.icd then
            local gap = floor(start - last + 0.5)
            if gap >= 10 and gap <= 300 and (not e.icdLearned or gap < e.icdLearned) then
                e.icdLearned = gap
                if c then c.icdLearned = gap end
                H:Print("cooldown interno de " .. (e.name or "?") .. ": " .. gap .. " s (aprendido).")
            end
        end
    end

    function A:IcdItem(e, now)
        local icd = e.icd or e.icdLearned
        local last = self.icdLast[e.key]
        local it = { name = e.name, icon = e.aicon or e.icon, count = 0, entry = e, order = e.index }
        if e.active then
            it.dur, it.exp, it.color = e.dur or 0, e.exp or 0, e.color or { 0.85, 0.65, 0.15 }
        elseif last and icd and now < last + icd then
            it.dur, it.exp, it.rise, it.dim, it.color = icd, last + icd, true, true, { 0.42, 0.42, 0.42 }
        elseif last and not icd then
            it.dur, it.exp, it.dim, it.color, it.rtext = 0, 0, true, { 0.42, 0.42, 0.42 }, "aprendiendo"
        else
            it.dur, it.exp, it.color, it.rtext = 0, 0, { 0.22, 0.62, 0.22 }, "listo"
        end
        return it
    end

    local SAMPLES = {
        { "Escama de crepúsculo", "Interface\\Icons\\Spell_Nature_Lightning" },
        { "Bordado de tejido de luz", "Interface\\Icons\\Spell_Holy_MagicalSentry" },
        { "Magia negra", "Interface\\Icons\\Spell_Shadow_ShadowWordPain" },
    }
    function A:IcdPreview(list, now)
        list[#list + 1] = { name = SAMPLES[1][1], icon = SAMPLES[1][2], count = 0, dur = 15, exp = now + 11,
            color = { 0.85, 0.65, 0.15 }, preview = true }
        list[#list + 1] = { name = SAMPLES[2][1], icon = SAMPLES[2][2], count = 0, dur = 60, exp = now + 38,
            rise = true, dim = true, color = { 0.42, 0.42, 0.42 }, preview = true }
        list[#list + 1] = { name = SAMPLES[3][1], icon = SAMPLES[3][2], count = 0, dur = 0, exp = 0,
            color = { 0.22, 0.62, 0.22 }, rtext = "listo", preview = true }
    end
end

function A:CollectAll()
    local db = DB()
    local cls = H.AuraClasses and H.AuraClasses[self.class] or {}
    for _, key in ipairs(db.order) do
        local g = self.groups[key]
        if g then wipe(g.items) end
    end
    if not H.db.auras then return end
    local now = GetTime()
    self.timeCond = nil
    for _, e in ipairs(self.entries) do
        if e.group ~= "none" then
            local it = self:ItemFor(e, now)
            if it then
                local key = (e.group and db.groups[e.group] and not db.groups[e.group].kind) and e.group or "under"
                local g = self.groups[key]
                if g then g.items[#g.items + 1] = it end
            end
        end
    end
    if self:ItemsWhere() == "bars" and self.groups.icd and db.groups.icd then self:UseItems(self.groups.icd.items) end
    if self:PreviewOn() then self:AddPreview() end
    for _, key in ipairs(db.order) do
        local s, g = db.groups[key], self.groups[key]
        if s and g then
            if s.kind == "totems" and cls.totems and not (self:PreviewOn() and #g.items > 0) then self:TotemItems(g.items)
            elseif s.kind == "purge" and cls.purge then self:PurgeItems(g.items) end
            if s.sort == "time" then table.sort(g.items, ByTime) end
            if not ShowOK(s) then
                if key == "icd" then
                    -- (v1.61.1) fuera de combate igual se ve lo que esta activo o recargandose
                    for i = #g.items, 1, -1 do
                        local it = g.items[i]
                        if not (it.dur and it.dur > 0) then tremove(g.items, i) end
                    end
                else
                    wipe(g.items)
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
-- El grupo tiene algo para mostrar con tu clase y rama (aunque ahora este vacio)
function A:GroupUsed(key)
    local s = DB().groups[key]
    if not s then return false end
    local cls = H.AuraClasses and H.AuraClasses[self.class] or {}
    if s.kind == "totems" then return cls.totems and true or false end
    if s.kind == "purge" then return cls.purge and true or false end
    if key == "icd" and DB().icdAuto ~= false then return true end
    for _, e in ipairs(self.entries or {}) do
        if (e.group or "under") == key then return true end
    end
    return false
end

function A:RenderGroup(key)
    local s, g = DB().groups[key], self.groups[key]
    if not s or not g then return end
    local form = s.form
    if s.kind then form = "icons" end
    if form == "pips" then
        -- el contador muestra el primero que tenga maximo (o lo trata como 5)
        local list = {}
        for _, it in ipairs(g.items) do list[#list + 1] = it; break end
        g.shown = list
    else
        g.shown = g.items
    end
    local pool = g.pool[form]
    if not pool then pool = {}; g.pool[form] = pool end
    for f, p in pairs(g.pool) do
        if f ~= form then for _, el in ipairs(p) do el:Hide() end end
    end
    local n = #g.shown
    local ew, eh, ix = 0, 0, 0
    for i = 1, max(n, #pool) do
        local el = pool[i]
        if i <= n then
            if not el then el = NEW[form](g.frame); pool[i] = el end
            ew, eh, ix = Style(el, s)
            self:Fill(el, g.shown[i], s)
            el:Show()
        elseif el then
            el:Hide()
        end
    end
    if n == 0 then
        if H.moveMode and (s.anchor == "free" or self:GroupUsed(key)) then
            -- en el modo mover se ve el lugar que ocupa, para poder elegirlo y configurarlo
            local w, h = 90, 24
            if form == "bars" then w, h = s.barW + 6, s.barH + 6
            elseif form == "pips" then w, h = s.barW, s.barH
            elseif form == "icons" then w, h = max(s.icon * 3 + s.gap * 2, 60), s.icon end
            g.frame:SetWidth(w); g.frame:SetHeight(max(h, 16)); g.frame:Show()
            g.visible = true
            return
        else
            g.frame:SetWidth(1); g.frame:SetHeight(1); g.frame:Hide()
        end
        g.visible = false
        return
    end
    -- posiciones
    local gap = s.gap
    local horiz = (s.grow == "right" or s.grow == "left" or s.grow == "center")
    local tw = horiz and (n * ew + (n - 1) * gap) or ew
    local th = horiz and eh or (n * eh + (n - 1) * gap)
    for i = 1, n do
        local el = pool[i]
        local x, y
        if s.grow == "down" then x, y = 0, (i - 1) * (eh + gap)
        elseif s.grow == "up" then x, y = 0, (n - i) * (eh + gap)
        elseif s.grow == "left" then x, y = (n - i) * (ew + gap), 0
        else x, y = (i - 1) * (ew + gap), 0 end
        el:ClearAllPoints()
        if form == "bars" then
            local bh = s.barH + 6
            el:SetPoint("TOPLEFT", g.frame, "TOPLEFT", x + ix, -y - floor((eh - bh) / 2))
        else
            el:SetPoint("TOPLEFT", g.frame, "TOPLEFT", x, -y)
        end
    end
    g.frame:SetWidth(max(1, tw))
    g.frame:SetHeight(max(1, th))
    g.frame:Show()
    g.visible = true
end

function A:Fill(el, it, s)
    el.item = it
    local c = it.color or (it.entry and it.entry.color) or { 0.85, 0.70, 0.25 }
    local gray = (it.missing or it.dim) and true or false
    if el.icon then el.icon:SetDesaturated(gray) end
    el:SetAlpha(it.missing and 0.65 or 1)
    if el.form == "bars" then
        el.icon:SetTexture(it.icon or QMARK)
        if it.missing then el:SetColor(0.45, 0.45, 0.45) else el:SetColor(c[1], c[2], c[3]) end
        local txt = s.name and it.name or ""
        if s.stacks and it.count and (it.count > 1 or it.showCount) then txt = txt .. " x" .. it.count end
        if it.who and it.who ~= UnitName("player") then txt = txt .. " · " .. it.who end
        if it.missing then txt = txt .. " (falta)" end
        el.text:SetText(txt)
        if it.dur and it.dur > 0 then el.bar:SetMinMaxValues(0, it.dur) else el.bar:SetMinMaxValues(0, 1); el.bar:SetValue(it.missing and 0 or 1) end
    elseif el.form == "icons" then
        el.icon:SetTexture(it.icon or QMARK)
        el.count:SetText((s.stacks and it.count and (it.count > 1 or it.showCount)) and it.count or "")
        local lbl = it.label or (s.name and it.name) or ""
        el.label:SetText(lbl)
        if it.label then el.label:Show() elseif s.name then el.label:Show() else el.label:Hide() end
        if it.dur and it.dur > 0 and it.exp and it.exp > 0 then
            CooldownFrame_SetTimer(el.cd, it.exp - it.dur, it.dur, 1)
        else
            el.cd:Hide()
        end
        local gc = it.glowColor or { 1, 0.85, 0.2 }
        el.glow:SetVertexColor(gc[1], gc[2], gc[3])
        if s.glow or it.glowColor then el.glow:Show() else el.glow:Hide() end
        if it.warn then el:SetBackdropBorderColor(1, 0.2, 0.15, 1) else el:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.95) end
        if not s.time then el.time:SetText("") end
    elseif el.form == "text" then
        el.label:SetText(s.name and it.name or "")
        el.time:SetTextColor(c[1], c[2], c[3])
    else
        local mx = it.max or 5
        SetPips(el, min(mx, it.count or 0), mx, c[1] and c or { 0.48, 0.69, 1 }, s)
    end
end

-- Cada 0,1 s: tiempos, barras y vencimientos
function A:UpdateTimers()
    local now = GetTime()
    local db = DB()
    local pulse = 0.55 + 0.45 * math.sin(now * 8)
    for _, key in ipairs(db.order) do
        local s, g = db.groups[key], self.groups[key]
        if s and g and g.visible then
            local form = s.kind and "icons" or s.form
            for i, it in ipairs(g.shown) do
                local el = g.pool[form] and g.pool[form][i]
                if el and el:IsShown() then
                    if it.preview and it.exp and it.exp <= now then
                        it.exp = now + (it.dur or 30)
                        if el.form == "icons" and it.dur then CooldownFrame_SetTimer(el.cd, now, it.dur, 1) end
                    end
                    local rem = (it.exp and it.exp > 0) and (it.exp - now) or nil
                    local ws = (it.entry and it.entry.warnExpire) or s.warnSec or 0
                    local low = rem and ws > 0 and rem <= ws and not it.rise
                    if low and not it.preview and it.entry and it.entry.warnExpire and not it.entry.expFired then
                        it.entry.expFired = true
                        Fire("aexpire", "¡" .. it.name .. " por vencer!", it.entry.key)
                    end
                    if it.rise and rem and rem <= 0 and not it.preview then A.dirty = true end
                    if el.form == "bars" then
                        if rem and it.dur > 0 and it.rise then
                            -- (v1.60) esperando el cooldown interno: la barra se llena
                            el.bar:SetValue(max(0, min(it.dur, it.dur - rem)))
                            el.rtext:SetText(s.time and ("listo en " .. FmtTime(max(rem, 0.1), 10)) or "")
                        elseif rem and it.dur > 0 then
                            el.bar:SetValue(max(0, rem))
                            el.rtext:SetText(s.time and FmtTime(rem, 10) or "")
                        else
                            el.rtext:SetText(it.rtext or "")
                        end
                        if low then
                            el:SetBackdropBorderColor(1, 0.2, 0.15, s.flash and pulse or 1)
                            el.rtext:SetTextColor(1, 0.4, 0.35)
                        else
                            el:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.95)
                            el.rtext:SetTextColor(1, 1, 1)
                        end
                    elseif el.form == "icons" then
                        if s.time then el.time:SetText(rem and FmtTime(rem, 3) or "") end
                        if low then
                            el.time:SetTextColor(1, 0.35, 0.3)
                            el:SetBackdropBorderColor(1, 0.2, 0.15, s.flash and pulse or 1)
                        elseif not it.warn then
                            el.time:SetTextColor(1, 1, 1)
                            el:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.95)
                        end
                        if el.glow:IsShown() then el.glow:SetAlpha(pulse) end
                    elseif el.form == "text" then
                        el.time:SetText(rem and FmtTime(rem, 10) or (it.count and it.count > 1 and it.count or "•"))
                        el:SetAlpha((low and s.flash) and pulse or 1)
                    end
                end
            end
        end
    end
    self:UpdateCDTimers(now, pulse)
end

---------------------------------------------------------------------------
-- Ubicacion de los grupos
---------------------------------------------------------------------------
function A:Anchor()
    local db = DB()
    local prev = H.swingBox or H.frame
    local mod = H.module
    for _, key in ipairs(db.order) do
        local s, g = db.groups[key], self.groups[key]
        if s and g and g.visible and s.anchor == "below" then
            g.frame:ClearAllPoints()
            g.frame:SetPoint("TOP", prev, "BOTTOM", 0, -2)
            prev = g.frame
        end
    end
    if self.cdRow then
        self.cdRow:ClearAllPoints()
        if H.db.cdDetached then
            H:ApplyMoverPosition("cd")
        else
            self.cdRow:SetPoint("TOP", prev, "BOTTOM", 0, -4)
        end
    end
    local top = H.topSlot or H.frame
    if mod and mod.comboRow and mod.comboRow:IsShown() then top = mod.comboRow end
    for _, key in ipairs(db.order) do
        local s, g = db.groups[key], self.groups[key]
        if s and g and g.visible and s.anchor == "above" then
            g.frame:ClearAllPoints()
            g.frame:SetPoint("BOTTOM", top, "TOP", 0, 3)
            top = g.frame
        end
    end
    if mod and mod.warn then
        mod.warn:ClearAllPoints()
        mod.warn:SetPoint("BOTTOM", top, "TOP", 0, 4)
        top = mod.warn
    end
    self.warn:ClearAllPoints()
    self.warn:SetPoint("BOTTOM", top, "TOP", 0, 4)
    local left, right = H.frame, H.frame
    for _, key in ipairs(db.order) do
        local s, g = db.groups[key], self.groups[key]
        if s and g and g.frame:IsShown() then
            if s.anchor == "left" then
                g.frame:ClearAllPoints()
                g.frame:SetPoint("RIGHT", left, "LEFT", left == H.frame and -8 or -4, 0)
                left = g.frame
            elseif s.anchor == "right" then
                g.frame:ClearAllPoints()
                g.frame:SetPoint("LEFT", right, "RIGHT", right == H.frame and 8 or 4, 0)
                right = g.frame
            elseif s.anchor == "target" then
                g.frame:ClearAllPoints()
                if TargetFrame then
                    g.frame:SetPoint("TOPLEFT", TargetFrame, "TOPRIGHT", -2, -12)
                else
                    g.frame:SetPoint("CENTER", UIParent, "CENTER", 200, 200)
                end
            elseif s.anchor == "free" then
                H:ApplyMoverPosition("aura_" .. key)
            end
        end
    end
end

function A:Render()
    if not self.built then return end
    self:CollectAll()
    for _, key in ipairs(DB().order) do self:RenderGroup(key) end
    self:Anchor()
    self:UpdateTimers()
    self:UpdateCooldowns()
end

---------------------------------------------------------------------------
-- Avisos de texto (arriba del HUD): lo que falta y el arma del chaman
---------------------------------------------------------------------------
function A:UpdateWarn()
    local parts = {}
    local inCombat = UnitAffectingCombat("player")
    if H.db.auras then
        for _, e in ipairs(self.entries) do
            if not e.active and e.warnMissing and inCombat and self:MissingApplies(e) then
                parts[#parts + 1] = "|cffff4030¡Sin " .. e.name .. "!|r"
            end
        end
    end
    local cls = H.AuraClasses and H.AuraClasses[self.class]
    local db = DB()
    if cls and cls.weapons and db.weaponWarn and not UnitIsDeadOrGhost("player") then
        local want = cls.weapons[self.spec]
        if want then
            local hasMH, mhExp, _, hasOH, ohExp = GetWeaponEnchantInfo()
            local limit = (db.weaponMin or 3) * 60000
            local function check(slot, id, has, exp, label)
                if not id then return end
                local name = GetSpellInfo(id)
                if not Known(name) or not GetInventoryItemLink("player", slot) then return end
                if slot == 17 and OffhandHasWeapon and not OffhandHasWeapon() then return end
                if not has then
                    parts[#parts + 1] = "|cffff4040" .. label .. ": SIN " .. name:upper() .. "|r"
                elseif exp and exp < limit then
                    local sec = floor(exp / 1000)
                    parts[#parts + 1] = format("|cffffd040%s: %d:%02d|r", label, floor(sec / 60), sec % 60)
                end
            end
            check(16, want.mh, hasMH, mhExp, "Principal")
            check(17, want.oh, hasOH, ohExp, "Secundaria")
        end
    end
    -- (v1.56) cazador (y quien tenga pet = true): sin mascota en combate o mascota descontenta
    if cls and cls.pet and not UnitIsDeadOrGhost("player") and not UnitOnTaxi("player") and db.petWarn ~= false then
        if not UnitExists("pet") then
            if inCombat then parts[#parts + 1] = "|cffff4030¡Sin mascota!|r" end
        elseif UnitIsDead("pet") then
            parts[#parts + 1] = "|cffff4030¡Mascota muerta!|r"
        elseif GetPetHappiness and GetPetHappiness() == 1 then
            parts[#parts + 1] = "|cffff9030¡Mascota descontenta!|r"
        end
    end
    local txt = table.concat(parts, "    ")
    if txt ~= self.warnText then
        self.warnText = txt
        self.warn:SetText(txt)
    end
end

function A:WantVisible()
    return (self.warnText or "") ~= ""
end

---------------------------------------------------------------------------
-- Fila de cooldowns (la misma de antes, ahora para todas las clases)
---------------------------------------------------------------------------
local CD_GAP, CD_MIN = 3, 14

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
    local c = tf:CreateFontString(nil, "OVERLAY")
    c:SetFont(H.FONT, 9, "OUTLINE")
    c:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 2)
    b.count = c
    local gl = tf:CreateTexture(nil, "OVERLAY")
    gl:SetTexture(GLOW_TEX)
    gl:SetBlendMode("ADD")
    gl:SetPoint("CENTER", b, "CENTER", 0, 0)
    gl:SetVertexColor(1, 0.85, 0.2)
    gl:Hide()
    b.glow = gl
    return b
end

-- Lista de cooldowns de la clase (todas las ramas), normalizada
function A:CooldownList()
    local cls = H.AuraClasses and H.AuraClasses[self.class]
    local out = {}
    if cls and cls.cooldowns then
        for _, c in ipairs(cls.cooldowns) do
            if type(c) == "number" then out[#out + 1] = { id = c } else out[#out + 1] = c end
        end
    end
    return out
end

function A:BuildCooldowns()
    if not self.cdRow then return end
    for _, b in ipairs(self.cdButtons) do b:Hide() end
    wipe(self.activeCDs)
    local hidden = H.db.cdHidden
    local n = 0
    for _, c in ipairs(self:CooldownList()) do
        local name = GetSpellInfo(c.id)
        local known, tex
        if name and not hidden[c.id] and SpecOK(c.spec, self.spec) then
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
            b.spell, b.def, b.slot = name, c, nil
            b.glowName = c.glow and GetSpellInfo(c.glow.id) or nil
            b.icon:SetTexture(tex)
            b.cdStart = nil
            b.cd:Hide()
            b.count:SetText("")
            self.activeCDs[n] = b
        end
    end
    -- (v1.61) abalorios de uso y cosas de ingenieria equipadas: al final de la fila
    -- o (v1.61.1, por defecto) en las barras de "Abalorios y encantamientos"
    local where = self:ItemsWhere()
    self.useSlots = {}
    if where ~= "off" then
        for _, slot in ipairs(self.ITEM_SLOTS) do
            local tex = self:UsableSlot(slot)
            if tex and self:ItemHidden(slot) then tex = nil end
            if tex then self.useSlots[#self.useSlots + 1] = slot end
            if tex and where == "row" then
                n = n + 1
                local b = self.cdButtons[n]
                if not b then
                    b = NewCDButton(self.cdRow)
                    self.cdButtons[n] = b
                end
                b.spell, b.def, b.slot, b.glowName = nil, nil, slot, nil
                b.icon:SetTexture(tex)
                b.cdStart = nil
                b.cd:Hide()
                b.count:SetText("")
                self.activeCDs[n] = b
            end
        end
    end
    self:LayoutCooldowns()
end

-- (v1.61) Abalorios (13, 14), guantes, cinturon, botas, capa y casco: los que
-- tienen "Uso:" (abalorios de uso e inventos de ingenieria como los Aceleradores
-- de hipervelocidad, que van en el tooltip del objeto y no siempre en GetItemSpell)
A.ITEM_SLOTS = { 13, 14, 10, 6, 8, 15, 1 }

-- (v1.61.2) Los que destildaste en la pagina Abalorios y encantamientos (por ID de objeto)
function A:ItemHidden(slot)
    local link = GetInventoryItemLink("player", slot)
    local id = link and tonumber(link:match("item:(%d+)"))
    return id and H.db.cdItemHidden[id] and true or false
end

-- (v1.61.1) Donde van: "bars" (barras de Abalorios y encantamientos), "row" (fila de cooldowns) u "off"
function A:ItemsWhere()
    local w = H.db.cdItemsWhere
    if w then return w end
    return (H.db.cdItems == false) and "off" or "bars"
end

-- (v1.61.1) Los objetos de uso como barras: dorada con su efecto puesto, gris
-- llenandose mientras se recarga y verde cuando esta listo
function A:UseItems(list)
    for _, slot in ipairs(self.useSlots or {}) do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local name = GetItemInfo(link)
            local it = { name = name or link:match("%[(.-)%]") or "?", icon = GetInventoryItemTexture("player", slot) or QMARK,
                count = 0, order = 1000 + slot }
            local spell = GetItemSpell and GetItemSpell(link)
            local bn, bdur, bexp
            if spell then
                local _
                bn, _, _, _, _, bdur, bexp = UnitAura("player", spell, nil, "HELPFUL")
            end
            local start, dur, en = GetInventoryItemCooldown("player", slot)
            if bn and bdur and bdur > 0 and bexp and bexp > 0 then
                it.dur, it.exp, it.color = bdur, bexp, { 0.85, 0.65, 0.15 }
            elseif start and dur and dur > 1.5 and en == 1 then
                it.dur, it.exp, it.rise, it.dim, it.color = dur, start + dur, true, true, { 0.42, 0.42, 0.42 }
            else
                it.dur, it.exp, it.color, it.rtext = 0, 0, { 0.22, 0.62, 0.22 }, "listo"
            end
            list[#list + 1] = it
        end
    end
end
do
    local tip
    local function HasUse(slot)
        if not tip then
            tip = CreateFrame("GameTooltip", "ForeverHUDUseTip", nil, "GameTooltipTemplate")
            tip:SetOwner(UIParent, "ANCHOR_NONE")
        end
        tip:ClearLines()
        tip:SetOwner(UIParent, "ANCHOR_NONE")
        tip:SetInventoryItem("player", slot)
        for i = 2, tip:NumLines() do
            local fs = _G["ForeverHUDUseTipTextLeft" .. i]
            local t = fs and fs:GetText()
            if t and (t:find("^Uso:") or t:find("^Use:")) then return true end
        end
        return false
    end
    function A:UsableSlot(slot)
        local link = GetInventoryItemLink("player", slot)
        if not link then return nil end
        local use = GetItemSpell and GetItemSpell(link)
        if not use then
            local ok, r = pcall(HasUse, slot)
            use = ok and r
        end
        if not use then return nil end
        return GetInventoryItemTexture("player", slot) or QMARK
    end
end

-- Una sola fila: si no entran al tamaño elegido, se achican (hasta 14 px);
-- si ni asi entran, pasan a dos filas.
function A:LayoutCooldowns()
    local db = H.db
    local n = #self.activeCDs
    local size = db.cdSize
    local avail = W + 6
    local perRow
    if n == 0 or not db.cds then
        self.cdRow:SetHeight(1)
        self.cdRow:Hide()
        return
    end
    self.cdRow:Show()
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
        b.count:SetFont(H.FONT, max(7, floor(size * 0.38)), "OUTLINE")
        b.glow:SetWidth(size * 1.85)
        b.glow:SetHeight(size * 1.85)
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

function A:UpdateCooldowns()
    if not self.cdRow then return end
    for _, b in ipairs(self.activeCDs) do
        local start, dur, enabled
        if b.slot then start, dur, enabled = GetInventoryItemCooldown("player", b.slot)
        else start, dur, enabled = GetSpellCooldown(b.spell) end
        local ready = true
        if start and dur and dur > 1.5 and enabled == 1 then
            ready = false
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
            local usable, noPower = true, nil
            if b.spell then usable, noPower = IsUsableSpell(b.spell) end
            if noPower then
                b.icon:SetVertexColor(0.45, 0.45, 1)
            elseif not usable then
                b.icon:SetVertexColor(0.5, 0.5, 0.5)
            else
                b.icon:SetVertexColor(1, 1, 1)
            end
        end
        -- brillo: listo y con el aura pedida (por ejemplo, Ráfaga de lava con tu Choque de llamas)
        local gdef = b.def and b.def.glow
        local glow = false
        if ready and gdef and b.glowName and UnitExists(gdef.unit or "target") then
            glow = Look(gdef.unit or "target", { name = b.glowName, harm = gdef.harm, mine = gdef.mine }) and true or false
        end
        if glow then b.glow:Show() else b.glow:Hide() end
        if b.def and b.def.item then
            local cnt = GetItemCount(b.def.item) or 0
            b.count:SetText(cnt)
            if cnt == 0 then b.count:SetTextColor(1, 0.3, 0.3) else b.count:SetTextColor(1, 1, 1) end
        end
    end
end

function A:UpdateCDTimers(now, pulse)
    for _, b in ipairs(self.activeCDs or {}) do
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
        if b.glow:IsShown() then b.glow:SetAlpha(pulse) end
    end
end

-- Al separar los cooldowns del HUD, quedan donde estaban (no saltan)
function A:SetDetached(v)
    if v and not H.db.cdDetached and self.cdRow then
        local cx, cy = self.cdRow:GetCenter()
        if cx and cy then H.db.pos.cd = { "CENTER", "BOTTOMLEFT", cx, cy } end
    end
    H.db.cdDetached = v
    H:ApplyAll()
end

---------------------------------------------------------------------------
-- Talentos: que rama tenes (la de mas puntos)
---------------------------------------------------------------------------
function A:DetectSpec()
    local best, pts = 1, -1
    local grp = GetActiveTalentGroup and GetActiveTalentGroup() or 1
    for i = 1, 3 do
        local _, _, p = GetTalentTabInfo(i, false, false, grp)
        p = tonumber(p) or 0
        if p > pts then best, pts = i, p end
    end
    self.spec = best
    self.specName = GetTalentTabInfo(best, false, false, grp) or ("Rama " .. best)
end

---------------------------------------------------------------------------
-- (v1.48) Armado por talentos: al cambiar de talentos (doble talento) se
-- guarda el armado actual y se carga el de los otros talentos.
---------------------------------------------------------------------------
local CD_KEYS = { "cds", "cdSize", "cdOneRow", "cdDetached", "cdHidden" }
local AURA_KEYS = { "groups", "order", "over", "custom", "nextId" }

local function ActiveGroup() return GetActiveTalentGroup and GetActiveTalentGroup() or 1 end
A.ActiveGroup = ActiveGroup

function A:Snapshot()
    local L, db = H.db.specLayouts, H.db
    local DC = H.DeepCopy
    local t = {}
    if L.pos then
        t.pos = DC(db.pos)
        t.blizz = DC(db.blizz)
    end
    if L.auras then
        t.aura = {}
        for _, k in ipairs(AURA_KEYS) do t.aura[k] = DC(db.aura[k]) end
        t.auraPos = {}
        for k, v in pairs(db.pos) do if type(k) == "string" and k:find("^aura_") then t.auraPos[k] = DC(v) end end
    end
    if L.cds then
        t.cd = {}
        for _, k in ipairs(CD_KEYS) do t.cd[k] = DC(db[k]) end
        t.cdPos = DC(db.pos.cd)
    end
    return t
end

function A:Restore(t)
    local L, db = H.db.specLayouts, H.db
    local DC = H.DeepCopy
    if t.pos and L.pos then
        db.pos = DC(t.pos)
        if t.blizz then db.blizz = DC(t.blizz) end
    end
    if t.aura and L.auras then
        for _, k in ipairs(AURA_KEYS) do if t.aura[k] ~= nil then db.aura[k] = DC(t.aura[k]) end end
        for k, v in pairs(t.auraPos or {}) do db.pos[k] = DC(v) end
    end
    if t.cd and L.cds then
        for _, k in ipairs(CD_KEYS) do if t.cd[k] ~= nil then db[k] = DC(t.cd[k]) end end
        if t.cdPos then db.pos.cd = DC(t.cdPos) end
    end
end

local function GroupName(g)
    local tree, pts = nil, -1
    for i = 1, 3 do
        local name, _, p = GetTalentTabInfo(i, false, false, g)
        p = tonumber(p) or 0
        if p > pts then tree, pts = name, p end
    end
    local base = (g == 2) and "talentos secundarios" or "talentos principales"
    if tree and pts > 0 then return base .. " (" .. tree .. ")" end
    return base
end
A.GroupName = GroupName

function A:SwitchLayout()
    local L = H.db.specLayouts
    local now = ActiveGroup()
    if not L.enabled then L.current = now; return end
    if not L.current then L.current = now; return end
    if L.current == now then return end
    -- guarda lo de antes y carga lo de ahora (si nunca se guardo, queda el mismo armado)
    L.saved[L.current] = self:Snapshot()
    local t = L.saved[now]
    L.current = now
    if t then
        self:Restore(t)
        H:Print("armado de tus " .. GroupName(now) .. " cargado.")
    else
        H:Print("tus " .. GroupName(now) .. " todavía no tienen armado propio: queda el mismo hasta que lo cambies.")
    end
    if H.moveMode then H:SetMoveMode(false) end
    H:ApplyAll()
end

-- Copia el armado actual a los otros talentos
function A:CopyLayoutToOther()
    local L = H.db.specLayouts
    local other = (ActiveGroup() == 1) and 2 or 1
    L.saved[other] = self:Snapshot()
    H:Print("armado copiado a tus " .. GroupName(other) .. ".")
end

function A:ForgetOther()
    local L = H.db.specLayouts
    local other = (ActiveGroup() == 1) and 2 or 1
    L.saved[other] = nil
end

---------------------------------------------------------------------------
-- Construccion, eventos y configuracion general
---------------------------------------------------------------------------
-- Pasa lo que el Picaro tenia ocultado o recoloreado en sus barras (hasta la v1.44)
function A:MigrateRogue()
    local db = DB()
    if db.rogueMigrated then return end
    db.rogueMigrated = true
    local r = H.db.rogue
    if not r then return end
    for id, off in pairs(r.auraOff or {}) do
        if off then
            local k = tostring(id)
            db.over[k] = db.over[k] or {}
            db.over[k].off = true
        end
    end
    for id, c in pairs(r.auraColor or {}) do
        local k = tostring(id)
        db.over[k] = db.over[k] or {}
        db.over[k].color = c
    end
end

-- (v1.49) La lista de la pagina Procs (Alertas) pasa al rastreador: una sola lista
function A:MigrateAlertsList()
    local db = DB()
    if db.alertsMigrated then return end
    db.alertsMigrated = true
    local al = H.db.alerts
    if not al or type(al.list) ~= "table" or #al.list == 0 then return end
    local n = 0
    for _, e in ipairs(al.list) do
        local missing = (e.mode == "missing")
        local c = { key = "c" .. db.nextId, id = e.id, name = (not e.id) and e.name or nil, unit = "player",
            group = missing and "buffs" or "procs", warnProc = (not missing) or nil, warnMissing = missing or nil }
        db.nextId = db.nextId + 1
        db.custom[#db.custom + 1] = c
        n = n + 1
    end
    al.listOld = al.list   -- copia por las dudas
    al.list = {}
    if n > 0 then H:Print(n .. " auras de tu lista de Procs pasaron al Rastreador de auras (Mi personaje > Auras y efectos).") end
end

-- Esta en tu lista (para los "vistos en esta sesion" de la pagina Procs)
function A:HasEntry(id, name)
    for _, e in ipairs(self.all or {}) do
        if not e.off and ((id and e.id == id) or (name and e.name and e.name:lower() == name:lower())) then return true end
    end
    return false
end

function A:Create()
    local _, class = UnitClass("player")
    self.class = class
    self.cdButtons, self.activeCDs = {}, {}
    self:DetectSpec()
    self:MigrateRogue()
    self:MigrateAlertsList()

    local warn = H.frame:CreateFontString(nil, "OVERLAY")
    warn:SetFont(H.FONT, 12, "OUTLINE")
    warn:SetPoint("BOTTOM", H.topSlot or H.frame, "TOP", 0, 20)
    self.warn = warn

    local cdRow = CreateFrame("Frame", nil, H.frame)
    cdRow:SetWidth(W + 6)
    cdRow:SetHeight(H.db.cdSize)
    cdRow:EnableMouse(false)
    self.cdRow = cdRow
    H:RegisterMover("cd", "Cooldowns", cdRow, function() return H.db.cds and H.db.cdDetached end, {
        scaled = true,
        page = "cooldowns",
        selectable = function() return H.db.cds and cdRow:IsShown() end,
        detach = function() H.db.cdDetached = true end,
        quick = function()
            local db = function() return H.db end
            return {
                H.QuickNum(db, "cdSize", "Tamaño de los íconos", 14, 40, 1),
                H.QuickBool(db, "cdOneRow", "Una sola fila"),
                H.QuickBool(db, "cdDetached", "Separados del HUD", function(v) A:SetDetached(v) end),
            }
        end,
    })

    self:EnsureGroups()
    self:BuildEntries()
    self.built = true

    -- (v1.61.1) /fhud abalorios: que objetos de uso ve y donde los muestra
    H.commands["abalorios"] = function()
        local names = { [13] = "abalorio 1", [14] = "abalorio 2", [10] = "guantes", [6] = "cinturón", [8] = "botas", [15] = "capa", [1] = "casco" }
        local where = A:ItemsWhere()
        H:Print("objetos de uso (se muestran " .. (where == "bars" and "en las barras de Abalorios y encantamientos" or where == "row" and "en la fila de cooldowns" or "apagados") .. "):")
        local any
        for _, slot in ipairs(A.ITEM_SLOTS) do
            local link = GetInventoryItemLink("player", slot)
            if link then
                local ok = A:UsableSlot(slot)
                H:Print("  " .. names[slot] .. ": " .. link .. (ok and " |cff40ff40se usa|r" or " |cff999999no tiene «Uso:»|r"))
                any = true
            end
        end
        if not any then H:Print("  no tenés nada equipado en esas ranuras.") end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud abalorios      - qué abalorios y cosas de ingeniería de uso detecta"

    local ev = CreateFrame("Frame")
    for _, e in ipairs({
        "UNIT_AURA", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_TOTEM_UPDATE",
        "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE",
        "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "SPELLS_CHANGED", "PLAYER_LEVEL_UP",
        "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED",
        "UNIT_INVENTORY_CHANGED", "BAG_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_UNGHOST",
        "UNIT_COMBO_POINTS", "UPDATE_SHAPESHIFT_FORM", "UNIT_PET", "UNIT_HAPPINESS", "BAG_UPDATE_COOLDOWN",
    }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, unit) Safe(event, A.OnEvent, A, event, unit) end)
    local acc, accW = 0, 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        accW = accW + elapsed
        if A.dirty then
            A.dirty = false
            Safe("scan", A.Scan, A)
            Safe("dibujo", A.Render, A)
        end
        if acc >= 0.1 then
            acc = 0
            Safe("tiempos", A.UpdateTimers, A)
        end
        if accW >= 0.5 then
            accW = 0
            Safe("avisos", A.UpdateWarn, A)
            if A.dirtyGroup then A.dirtyGroup = false; A.dirty = true end
            if A.timeCond then A.dirty = true end
        end
    end)
    self.dirty = true
end

function A:OnEvent(event, unit)
    if event == "UNIT_AURA" then
        if unit == "player" or unit == "target" or unit == "focus" or unit == "pet" then
            self.dirty = true
        elseif unit and (unit:find("^party") or unit:find("^raid")) then
            self.dirtyGroup = true   -- el grupo se revisa como mucho cada 0,5 s
        end
    elseif event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_USABLE" or event == "BAG_UPDATE" or event == "BAG_UPDATE_COOLDOWN" then
        self:UpdateCooldowns()
        if self.hasCDEntries or (self.useSlots and #self.useSlots > 0) then self.dirty = true end
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" then
        self:BuildEntries()
        self:BuildCooldowns()
        self.dirty = true
    elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
        self:SwitchLayout()
        local old = self.spec
        self:DetectSpec()
        if old ~= self.spec then self:Refresh() end
    elseif event == "PLAYER_TALENT_UPDATE" or event == "CHARACTER_POINTS_CHANGED" then
        local old = self.spec
        self:DetectSpec()
        if old ~= self.spec then self:Refresh() end
    elseif event == "UNIT_PET" or event == "UNIT_HAPPINESS" then
        self.dirty = true
        self:UpdateWarn()
    elseif event == "UNIT_INVENTORY_CHANGED" then
        if unit == "player" then
            self:UpdateWarn()
            -- (v1.61) te cambiaste un abalorio o los guantes: la fila se vuelve a armar
            self:BuildCooldowns()
            self:UpdateCooldowns()
            self:Anchor()
            self.dirty = true
            if H.moveMode then H:SetMoveMode(true) end
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        self.dirty = true
        self:Scan()
        for _, e in ipairs(self.entries) do
            if not e.active and self:MissingApplies(e) then Fire("amissing", "¡Sin " .. e.name .. "!", e.key) end
        end
        self:UpdateWarn()
    elseif event == "PLAYER_ENTERING_WORLD" then
        self:SwitchLayout()
        self:DetectSpec()
        self:Refresh()
    else
        self.dirty = true
        if event == "PLAYER_REGEN_ENABLED" then self:UpdateWarn() end
    end
end

-- Al cambiar algo de la configuracion
function A:Refresh()
    if not self.built then return end
    self:EnsureGroups()
    self:BuildEntries()
    self:BuildCooldowns()
    for key, g in pairs(self.groups) do
        local s = DB().groups[key]
        if s then
            -- vuelve a aplicar los tamaños a todo lo ya creado
            for _, p in pairs(g.pool) do for _, el in ipairs(p) do Style(el, s) end end
        else
            g.frame:Hide()
        end
    end
    self:Scan()
    self:Render()
    self:UpdateWarn()
end

-- Opciones rapidas de un grupo (ventanita y clic derecho del modo mover)
function A:QuickItems(key)
    local function S() return DB().groups[key] or {} end
    local function Set(field) return function(v) local s = DB().groups[key]; if s then s[field] = v; H:ApplyAll() end end end
    local function Get(field) return function() return S()[field] end end
    local s = S()
    local items = {}
    if not s.kind then items[#items + 1] = { kind = "cycle", label = "Forma", values = OPT.form, get = Get("form"), set = Set("form") } end
    items[#items + 1] = { kind = "cycle", label = "Dónde va", values = OPT.anchor, get = Get("anchor"), set = Set("anchor") }
    items[#items + 1] = { kind = "cycle", label = "Crece", values = OPT.grow, get = Get("grow"), set = Set("grow") }
    items[#items + 1] = { kind = "cycle", label = "Cuándo se ve", values = OPT.show, get = Get("show"), set = Set("show") }
    if s.form == "bars" and not s.kind then
        items[#items + 1] = { kind = "slider", label = "Ancho de barra", min = 40, max = 400, step = 2, get = Get("barW"), set = Set("barW") }
        items[#items + 1] = { kind = "slider", label = "Alto de barra", min = 4, max = 30, step = 1, get = Get("barH"), set = Set("barH") }
    elseif s.form == "pips" and not s.kind then
        items[#items + 1] = { kind = "slider", label = "Ancho", min = 40, max = 400, step = 2, get = Get("barW"), set = Set("barW") }
        items[#items + 1] = { kind = "slider", label = "Alto", min = 4, max = 30, step = 1, get = Get("barH"), set = Set("barH") }
    end
    if s.form ~= "pips" or s.kind then
        items[#items + 1] = { kind = "slider", label = "Ícono", min = 10, max = 64, step = 1, get = Get("icon"), set = Set("icon") }
    end
    items[#items + 1] = { kind = "slider", label = "Letra", min = 6, max = 24, step = 1, get = Get("font"), set = Set("font") }
    items[#items + 1] = { kind = "check", label = "Nombre", get = Get("name"), set = Set("name") }
    items[#items + 1] = { kind = "check", label = "Tiempo", get = Get("time"), set = Set("time") }
    items[#items + 1] = { kind = "check", label = "Brillo", get = Get("glow"), set = Set("glow") }
    return items
end

function A:OnMoveMode(on)
    if not self.built then return end
    self:Render()
    -- los lugares vacios recien aparecieron: que el modo mover los vea para poder elegirlos
    if on and not self.mmGuard then
        self.mmGuard = true
        local ok, err = pcall(H.SetMoveMode, H, true)
        self.mmGuard = false
        if not ok then Report("modo mover", err) end
    end
end

---------------------------------------------------------------------------
-- Paginas de configuracion
---------------------------------------------------------------------------
local ROWS = 8
local PW = 500

local function Refresh(p)
    for _, w in ipairs(p.widgets) do if w.Refresh then w:Refresh() end end
end

local function TreeName(i)
    local grp = GetActiveTalentGroup and GetActiveTalentGroup() or 1
    return GetTalentTabInfo(i, false, false, grp) or ("rama " .. i)
end
local function SpecText(spec)
    if not spec then return nil end
    if type(spec) == "number" then return TreeName(spec) end
    local t = {}
    for _, i in ipairs(spec) do t[#t + 1] = TreeName(i) end
    return table.concat(t, " y ")
end

-- Vista previa mientras la pagina esta abierta (se apaga al cambiar de pagina o cerrar)
function A:PreviewHook(C, p)
    A.cfgPages = A.cfgPages or {}
    A.cfgPages[#A.cfgPages + 1] = p
    p:HookScript("OnHide", function() A.cfgOpen = false; A.dirty = true end)
end

function A:BuildListPage(C, p)
    local selKey, pageN = nil, 1
    local function Sel()
        for _, e in ipairs(A.all or {}) do if e.key == selKey then return e end end
    end
    local y = 0
    C:Header(p, 0, y, "Tu lista de efectos")
    y = y - 24
    C:Check(p, 0, y, "Usar el rastreador de auras",
        function() return H.db.auras end, function(v) H.db.auras = v; A:Refresh() end,
        "Barras, íconos y avisos de las auras de tu lista. La fila de cooldowns (recargas) está en Cooldowns y abalorios.")
    local specFS = C:Text(p, 260, y - 5, "", 240)
    y = y - 30
    C:Button(p, 0, y, 190, "Restaurar la lista de la clase", function()
        C:Confirm("¿Volver a la lista que trae tu clase? Se pierden las auras agregadas y los cambios.", function()
            A:RestoreClass()
            selKey = nil
            Refresh(p)
        end)
    end, "Vuelve a la lista por defecto de tu clase (la de cada rama de talentos).")
    C:Button(p, 196, y, 120, "Cómo se ven...", function() C:Select("auragroups") end,
        "Forma, lugar, tamaños y textos de cada grupo.")
    local cls = H.AuraClasses and H.AuraClasses[A.class]
    if cls and cls.pet then
        C:Check(p, 326, y + 2, "Aviso de mascota",
            function() return DB().petWarn ~= false end, function(v) DB().petWarn = v; A:UpdateWarn() end,
            "Avisa arriba del HUD si estás en combate sin mascota, si se murió o si está descontenta.")
    end
    if cls and cls.weapons then
        C:Check(p, 326, y + 2, "Aviso de arma",
            function() return DB().weaponWarn end, function(v) DB().weaponWarn = v; A:UpdateWarn() end,
            "Avisa arriba del HUD si te falta el encantamiento de arma de tu rama o está por vencer.")
    end
    y = y - 34

    -- Agregar
    C:Text(p, 0, y - 4, "Agregar (ID o nombre):", 140)
    local eb = CreateFrame("EditBox", "ForeverHUDAuraAdd", p, "InputBoxTemplate")
    eb:SetAutoFocus(false)
    eb:SetWidth(120)
    eb:SetHeight(20)
    eb:SetPoint("TOPLEFT", p, "TOPLEFT", 148, y)
    local addUnit = "player"
    C:Dropdown(p, 280, y + 12, "", 100, OPT.addUnit, function() return addUnit end, function(v) addUnit = v end)
    local function DoAdd()
        local key = A:AddCustom(eb:GetText(), addUnit)
        if key then
            eb:SetText("")
            eb:ClearFocus()
            selKey = key
            local n = 0
            for _, e in ipairs(A.all or {}) do if not e.off and SpecOK(e.spec, A.spec) then n = n + 1 end end
            pageN = max(1, ceil(n / ROWS))
            Refresh(p)
        end
    end
    eb:SetScript("OnEnterPressed", DoAdd)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    C:Button(p, 420, y, 70, "Agregar", DoAdd, "El ID sale con /fhud buffs o en Wowhead. Por nombre sirve para auras que no están en tu libro de hechizos.")
    y = y - 30

    C:Header(p, 0, y, "Tu lista (clic en una para editarla)")
    y = y - 20
    local rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, p)
        r:SetWidth(PW)
        r:SetHeight(22)
        r:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y - (i - 1) * 23)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(r)
        bg:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.18)
        bg:Hide()
        r.bg = bg
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(r)
        hl:SetTexture(1, 1, 1, 0.06)
        local ic = r:CreateTexture(nil, "ARTWORK")
        ic:SetWidth(18)
        ic:SetHeight(18)
        ic:SetPoint("LEFT", r, "LEFT", 2, 0)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.icon = ic
        local nm = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        nm:SetPoint("LEFT", ic, "RIGHT", 6, 0)
        nm:SetWidth(190)
        nm:SetJustifyH("LEFT")
        r.name = nm
        local info = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        info:SetPoint("LEFT", r, "LEFT", 220, 0)
        info:SetWidth(240)
        info:SetJustifyH("LEFT")
        r.info = info
        local del = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
        del:SetWidth(26)
        del:SetHeight(20)
        del:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        r.del = del
        r:SetScript("OnClick", function(self)
            if self.e then selKey = self.e.key; Refresh(p) end
        end)
        del:SetScript("OnClick", function()
            if r.e then A:Remove(r.e); Refresh(p) end
        end)
        rows[i] = r
    end
    y = y - ROWS * 23 - 2
    local prevB = C:Button(p, 0, y, 30, "<", function() pageN = max(1, pageN - 1); Refresh(p) end)
    local pageFS = C:Text(p, 40, y - 5, "", 140)
    local nextB = C:Button(p, 180, y, 30, ">", function() pageN = pageN + 1; Refresh(p) end)
    y = y - 30

    local edTitle = C:Header(p, 0, y, "Elegí un aura de la lista")
    y = y - 22
    local function set(field) return function(v) local e = Sel(); if e then A:SetField(e, field, v); Refresh(p) end end end
    local function get(field, def) return function() local e = Sel(); if e and e[field] ~= nil then return e[field] end return def end end
    C:Dropdown(p, 0, y, "Grupo", 130, function() return A:GroupOptions(false) end, get("group", "under"), set("group"))
    C:Dropdown(p, 175, y, "Dónde", 110, OPT.unit, get("unit", "player"), set("unit"))
    C:Color(p, 350, y - 12, "Color", function() local e = Sel(); return (e and e.color) or { 0.85, 0.70, 0.25 } end, set("color"))
    y = y - 44
    C:Check(p, 0, y, "Solo las mías", get("mine", false), function(v) set("mine")(v or nil) end,
        "Solo la que lanzaste vos (por ejemplo, tu Choque de llamas y no el de otro chamán).")
    C:Check(p, 140, y, "Es un debuff", get("harm", false), function(v) set("harm")(v or nil) end,
        "Tildado: busca entre los perjuiciales. Destildado: entre los beneficiosos.")
    C:Check(p, 280, y, "En los marcos de banda", get("band", false), function(v) set("band")(v or nil) end,
        "También se ve arriba a la derecha de cada integrante que la tenga, con su tiempo. Si no es «solo las mías», de cualquiera.")
    y = y - 26
    C:Check(p, 0, y, "Avisar al entrar (proc)", get("warnProc", false), function(v) set("warnProc")(v or nil) end,
        "Alerta en pantalla cuando aparece (sonido y color en Mi personaje > Avisos en pantalla).")
    C:Slider(p, 250, y + 6, "Avisar al vencer (s, 0 = no)", 0, 10, 1, get("warnExpire", 0),
        function(v) set("warnExpire")(v > 0 and v or nil) end, nil, 200,
        "Alerta en pantalla cuando le quedan menos segundos que esto.")
    y = y - 26
    C:Check(p, 0, y, "Avisar si falta en combate", get("warnMissing", false), function(v) set("warnMissing")(v or nil) end,
        "Texto rojo arriba del HUD y alerta al entrar en combate o si se cae.")
    C:Button(p, 250, y, 140, "Condiciones...", function()
        if selKey then A.selKey = selKey end
        C:Select("auracond")
    end, "Cuándo se muestra: cuando está o cuando falta, stacks mínimos o máximos, poco tiempo, o (en los cooldowns) solo cuando está listo.")

    A:PreviewHook(C, p)
    p.onShow = function()
        A.cfgOpen = true
        A.dirty = true
        A:BuildEntries()
        -- primero las de tu rama, despues las quitadas y las de otras ramas
        local all = {}
        for _, e in ipairs(A.all or {}) do if not e.off and SpecOK(e.spec, A.spec) then all[#all + 1] = e end end
        for _, e in ipairs(A.all or {}) do if e.off or not SpecOK(e.spec, A.spec) then all[#all + 1] = e end end
        local pages = max(1, ceil(#all / ROWS))
        if pageN > pages then pageN = pages end
        specFS:SetText("|cffaaaaaaLista para:|r " .. (A.specName or "?"))
        for i, r in ipairs(rows) do
            local e = all[(pageN - 1) * ROWS + i]
            r.e = e
            if e then
                r.icon:SetTexture(e.aicon or e.icon or QMARK)
                local other = not SpecOK(e.spec, A.spec)
                local col = (e.off or other) and "|cff808080" or ""
                r.name:SetText(col .. (e.name or "?") .. ((e.off or other) and "|r" or ""))
                local gs = DB().groups[e.group or "under"]
                local info = (UNIT_SHORT[e.unit or "player"] or "") .. " · " .. ((gs and gs.label) or "Debajo del HUD")
                if e.type == "cd" then info = "Cooldown · " .. ((gs and gs.label) or "Debajo del HUD") end
                if e.type == "icd" then
                    local t = e.icd or e.icdLearned
                    info = "Cooldown interno · " .. (t and (t .. " s") or "aprendiendo")
                end
                if e.group == "none" then info = "Solo en los marcos de banda" elseif e.band then info = info .. " · banda" end
                if e.off then info = "|cff808080quitada|r"
                elseif other then info = "|cff808080solo " .. SpecText(e.spec) .. "|r" end
                if e.custom then info = info .. " |cff60c0ff(tuya)|r" end
                r.info:SetText(info)
                r.icon:SetDesaturated((e.off or other) and true or false)
                r.del:SetText(e.off and "+" or "X")
                if e.key == selKey then r.bg:Show() else r.bg:Hide() end
                r:Show()
            else
                r:Hide()
            end
        end
        pageFS:SetText("Página " .. pageN .. " de " .. pages)
        if pageN > 1 then prevB:Enable() else prevB:Disable() end
        if pageN < pages then nextB:Enable() else nextB:Disable() end
        local e = Sel()
        edTitle:SetText(e and ("Editando: |cffffffff" .. (e.name or "?") .. "|r") or "Elegí un aura de la lista para editarla")
    end
end

function A:BuildGroupsPage(C, p)
    local gsel = "under"
    local function S() return DB().groups[gsel] end
    local function get(field, def) return function() local s = S(); if s and s[field] ~= nil then return s[field] end return def end end
    local function set(field)
        return function(v)
            local s = S()
            if not s then return end
            s[field] = v
            A:Refresh()
            if field == "anchor" and H.moveMode then H:SetMoveMode(true) end
        end
    end
    local y = 0
    C:Header(p, 0, y, "Grupos de efectos")
    y = y - 20
    C:Text(p, 0, y, "Cada aura va en un grupo. Cada grupo se arma como quieras; los «Suelto» se acomodan con el Modo mover.")
    y = y - 36
    C:Dropdown(p, 0, y, "Grupo", 170, function() return A:GroupOptions(true) end,
        function() return gsel end, function(v) gsel = v; Refresh(p) end)
    C:Button(p, 225, y - 12, 100, "Nuevo grupo", function() gsel = A:NewGroup(); Refresh(p) end,
        "Crea un grupo suelto. Después elegí ese grupo en las auras que quieras poner ahí.")
    local delB = C:Button(p, 330, y - 12, 70, "Borrar", function()
        if PRESETS[gsel] then return end
        C:Confirm("¿Borrar el grupo? Sus auras vuelven a «Debajo del HUD».", function()
            A:DeleteGroup(gsel); gsel = "under"; Refresh(p)
        end)
    end, "Solo los grupos que creaste vos.")
    C:Button(p, 405, y - 12, 90, "Por defecto", function() A:ResetGroup(gsel); Refresh(p) end,
        "Vuelve este grupo a como venía.")
    y = y - 44
    C:Text(p, 0, y - 4, "Nombre:", 60)
    local nb = CreateFrame("EditBox", "ForeverHUDAuraGroupName", p, "InputBoxTemplate")
    nb:SetAutoFocus(false)
    nb:SetWidth(170)
    nb:SetHeight(20)
    nb:SetPoint("TOPLEFT", p, "TOPLEFT", 64, y)
    nb:SetScript("OnEnterPressed", function(self)
        local s = S()
        local t = self:GetText()
        if s and t ~= "" then s.label = t end
        self:ClearFocus()
        Refresh(p)
    end)
    nb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); Refresh(p) end)
    y = y - 28
    C:Dropdown(p, 0, y, "Forma", 150, OPT.form, get("form", "bars"), set("form"))
    C:Dropdown(p, 250, y, "Dónde va", 170, OPT.anchor, get("anchor", "below"), set("anchor"))
    y = y - 44
    C:Dropdown(p, 0, y, "Crece", 150, OPT.grow, get("grow", "down"), set("grow"))
    C:Dropdown(p, 250, y, "Orden", 170, OPT.sort, get("sort", "list"), set("sort"))
    y = y - 44
    C:Dropdown(p, 0, y, "Cuándo se ve", 150, OPT.show, get("show", "always"), set("show"))
    y = y - 46
    C:Slider(p, 0, y, "Ancho de barra", 40, 400, 2, get("barW", 160), set("barW"), nil, 200)
    C:Slider(p, 250, y, "Alto de barra", 4, 30, 1, get("barH", 10), set("barH"), nil, 200)
    y = y - 48
    C:Slider(p, 0, y, "Tamaño de ícono", 10, 64, 1, get("icon", 26), set("icon"), nil, 200)
    C:Slider(p, 250, y, "Separación", 0, 20, 1, get("gap", 3), set("gap"), nil, 200)
    y = y - 48
    C:Slider(p, 0, y, "Letra", 6, 24, 1, get("font", 10), set("font"), nil, 200)
    C:Slider(p, 250, y, "Por vencer: menos de (s)", 0, 10, 1, get("warnSec", 0), set("warnSec"), nil, 200,
        "Borde rojo (y parpadeo si está tildado) cuando quedan menos segundos que esto. 0 = nunca.")
    y = y - 50
    C:Check(p, 0, y, "Nombre", get("name", true), set("name"))
    C:Check(p, 125, y, "Tiempo", get("time", true), set("time"))
    C:Check(p, 250, y, "Stacks o cargas", get("stacks", true), set("stacks"))
    C:Check(p, 375, y, "Ícono en barras", get("iconShow", true), set("iconShow"))
    y = y - 26
    C:Check(p, 0, y, "Brillo", get("glow", false), set("glow"), "Brillo dorado de Blizzard alrededor del ícono (y del contador lleno).")
    C:Check(p, 125, y, "Parpadeo al vencer", get("flash", false), set("flash"))
    C:Check(p, 280, y, "Vista previa al editar",
        function() return DB().previewCfg end, function(v) DB().previewCfg = v; A.dirty = true end,
        "Mientras estas pestañas están abiertas, los grupos se llenan con auras de ejemplo para ver cómo quedan.")
    local note = C:Text(p, 0, y - 30, "")
    A:PreviewHook(C, p)
    p.onShow = function()
        A.cfgOpen = true
        A.dirty = true
        if A.cfgGroup then gsel = A.cfgGroup; A.cfgGroup = nil end
        if not DB().groups[gsel] then gsel = "under" end
        local s = S()
        nb:SetText(s and s.label or "")
        if PRESETS[gsel] then delB:Disable() else delB:Enable() end
        if s and s.kind == "totems" then
            note:SetText("|cffaaaaaaTótems: tiempo de cada uno y «lejos» si te alejaste y perdiste su efecto.|r")
        elseif s and s.kind == "purge" then
            note:SetText("|cffaaaaaaPurgar: buffs de magia del enemigo que tenés de objetivo.|r")
        else
            note:SetText("")
        end
    end
end

function A:BuildCooldownPage(C, p)
    local db = function() return H.db end
    local function Apply() H:ApplyAll() end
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
        function() return db().cdDetached end, function(v) A:SetDetached(v) end,
        "Separados, no se achican: quedan en una fila del tamaño elegido, donde los pongas.")
    y = y - 32
    C:Slider(p, 0, y, "Tamaño de los íconos", 14, 40, 1,
        function() return db().cdSize end, function(v) db().cdSize = v; Apply() end)
    y = y - 58
    C:Button(p, 0, y + 6, 230, "Abalorios y encantamientos...", function() C:Select("trinkets") end,
        "Los abalorios de uso, las cosas de ingeniería y los de cooldown interno tienen su propia página.")
    y = y - 30
    C:Header(p, 0, y, "Cuáles mostrar")
    y = y - 20
    C:Text(p, 0, y, "En gris los que todavía no aprendiste o son de otra rama: aparecen solos cuando correspondan, si están tildados.")
    y = y - 30
    local list = {}
    for _, c in ipairs(A:CooldownList()) do
        local name, _, icon = GetSpellInfo(c.id)
        if name then list[#list + 1] = { id = c.id, name = name, icon = icon, spec = c.spec } end
    end
    local half = ceil(#list / 2)
    for i, s in ipairs(list) do
        local col = (i <= half) and 0 or 250
        local row = (i <= half) and (i - 1) or (i - half - 1)
        local cb = C:Check(p, col, y - row * 22, s.name,
            function() return not db().cdHidden[s.id] end,
            function(v)
                db().cdHidden[s.id] = (not v) or nil
                A:BuildCooldowns()
                A:UpdateCooldowns()
                A:Anchor()
                if H.moveMode then H:SetMoveMode(true) end
            end, "Muestra u oculta esta habilidad en la fila de cooldowns (la espera para volver a usarla).")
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
            local ok = GetSpellInfo(s.name) ~= nil and SpecOK(s.spec, A.spec)
            if ok then cb.label:SetTextColor(1, 1, 1) else cb.label:SetTextColor(0.5, 0.5, 0.5) end
            ic:SetDesaturated(not ok)
        end
    end
end

-- (v1.61.2) Pagina propia: donde van los de uso, cuales se muestran y los de cooldown interno
function A:BuildTrinketPage(C, p)
    local y = 0
    local function Rebuild()
        A:BuildCooldowns(); A:UpdateCooldowns(); A:Anchor(); A.dirty = true
        if H.moveMode then H:SetMoveMode(true) end
    end
    C:Header(p, 0, y, "Abalorios de uso y de ingeniería")
    y = y - 34
    C:Dropdown(p, 0, y, "Dónde se ven (los que dicen «Uso:»)", 230, {
        { value = "bars", text = "En las barras de Abalorios y encantamientos" },
        { value = "row", text = "En la fila de cooldowns (íconos)" },
        { value = "off", text = "No mostrar" },
    }, function() return A:ItemsWhere() end, function(v) H.db.cdItemsWhere = v; Rebuild() end)
    y = y - 50
    C:Header(p, 0, y, "Qué mostrar")
    y = y - 20
    C:Text(p, 0, y, "Tildá los que querés ver. Los de uso salen de tu equipo; los de cooldown interno, de los que ya saltaron alguna vez.")
    y = y - 38
    local ROWSN = 9
    local rows, list = {}, {}
    for i = 1, ROWSN do
        local r = {}
        local cb = C:Check(p, 0, y - (i - 1) * 24, "",
            function()
                local d = r.d
                if not d then return false end
                if d.kind == "use" then return not H.db.cdItemHidden[d.id] end
                return not d.e.off
            end,
            function(v)
                local d = r.d
                if not d then return end
                if d.kind == "use" then
                    H.db.cdItemHidden[d.id] = (not v) or nil
                    Rebuild()
                else
                    A:SetField(d.e, "off", (not v) or nil)
                end
            end, "Muestra u oculta este abalorio o invento en la fila.")
        local ic = p:CreateTexture(nil, "ARTWORK")
        ic:SetWidth(18)
        ic:SetHeight(18)
        ic:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cb.label:ClearAllPoints()
        cb.label:SetPoint("LEFT", ic, "RIGHT", 4, 0)
        cb.label:SetWidth(220)
        cb.label:SetJustifyH("LEFT")
        local info = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        info:SetPoint("TOPLEFT", p, "TOPLEFT", 280, y - (i - 1) * 24 - 6)
        info:SetWidth(220)
        info:SetJustifyH("LEFT")
        r.cb, r.icon, r.info = cb, ic, info
        rows[i] = r
    end
    local empty = C:Text(p, 0, y - 4, "|cff999999Todavía nada: no tenés puesto nada de uso y ningún abalorio con cooldown interno saltó todavía.|r")
    y = y - ROWSN * 24 - 10
    local SLOTNAME = { [13] = "abalorio", [14] = "abalorio", [10] = "guantes", [6] = "cinturón", [8] = "botas", [15] = "capa", [1] = "casco" }
    p.onShow = function()
        wipe(list)
        for _, slot in ipairs(A.ITEM_SLOTS) do
            local link = GetInventoryItemLink("player", slot)
            local id = link and tonumber(link:match("item:(%d+)"))
            if id and A:UsableSlot(slot) then
                list[#list + 1] = { kind = "use", id = id, name = GetItemInfo(link) or link:match("%[(.-)%]") or "?",
                    icon = GetInventoryItemTexture("player", slot), info = "de uso · " .. SLOTNAME[slot] }
            end
        end
        for _, e in ipairs(A.all or {}) do
            if e.type == "icd" and not e.stale then
                local t = e.icd or e.icdLearned
                list[#list + 1] = { kind = "icd", e = e, name = e.name or "?", icon = e.icon,
                    info = "cooldown interno · " .. (t and (t .. " s") or "aprendiendo") }
            end
        end
        for i, r in ipairs(rows) do
            local d = list[i]
            r.d = d
            if d then
                r.cb.label:SetText(d.name)
                r.icon:SetTexture(d.icon or QMARK)
                r.info:SetText("|cffaaaaaa" .. d.info .. "|r")
                r.cb:Show(); r.icon:Show(); r.info:Show()
            else
                r.cb:Hide(); r.icon:Hide(); r.info:Hide()
            end
        end
        if #list == 0 then empty:Show() else empty:Hide() end
    end
    A:BuildIcdSection(C, p, y)
end

-- (v1.60) Abalorios y encantamientos con cooldown interno
function A:BuildIcdSection(C, p, y)
    local sel
    local function List()
        local out = {}
        for _, e in ipairs(A.all or {}) do
            if e.type == "icd" then out[#out + 1] = { value = e.key, text = e.name or "?" } end
        end
        if #out == 0 then out[1] = { value = "", text = "(todavía ninguno)" } end
        return out
    end
    local function Sel()
        for _, e in ipairs(A.all or {}) do if e.type == "icd" and e.key == sel then return e end end
        for _, e in ipairs(A.all or {}) do if e.type == "icd" then sel = e.key; return e end end
    end
    C:Header(p, 0, y, "Abalorios y encantamientos (cooldown interno)")
    y = y - 24
    C:Check(p, 0, y, "Reconocer solos los conocidos",
        function() return DB().icdAuto ~= false end, function(v) DB().icdAuto = v; A:Refresh() end,
        "La primera vez que salta un abalorio o encantamiento conocido (Grandeza, Escamas de crepúsculo, Magia negra, " ..
        "los bordados de capa...) aparece en el grupo «Abalorios y encantamientos». Otro lo agregás en el rastreador con «Cooldown interno».")
    C:Button(p, 300, y, 150, "Grupo y barras...", function() A.cfgGroup = "icd"; C:Select("auragroups") end,
        "Forma, lugar y tamaño del grupo. También se mueve desde el modo mover.")
    y = y - 32
    C:Dropdown(p, 0, y, "Cuál", 170, List, function() local e = Sel(); return e and e.key or "" end,
        function(v) sel = v; Refresh(p) end)
    C:Slider(p, 230, y + 6, "Cooldown interno (s, 0 = aprender)", 0, 180, 1,
        function() local e = Sel(); return e and (e.icd or 0) or 0 end,
        function(v) local e = Sel(); if e then A:SetField(e, "icd", v > 0 and v or nil) end end, nil, 230,
        "En 0 lo aprende solo: mide el tiempo entre dos procs y se queda con el más corto.")
    y = y - 50
    return y
end

-- (v1.50) Condiciones de cada aura
function A:BuildCondPage(C, p)
    local function Sel()
        for _, e in ipairs(A.all or {}) do if e.key == A.selKey then return e end end
    end
    local function IsCD() local e = Sel(); return e and e.type == "cd" end
    local function set(field) return function(v) local e = Sel(); if e then A:SetField(e, field, v); Refresh(p) end end end
    local function get(field, def) return function() local e = Sel(); if e and e[field] ~= nil then return e[field] end return def end end
    local y = 0
    C:Header(p, 0, y, "Condiciones de cada aura")
    y = y - 20
    C:Text(p, 0, y, "Cuándo se muestra cada aura de tu lista. Por ejemplo: Exponer armadura solo con menos de 5 stacks, " ..
        "Hacer picadillo solo en sus últimos 5 segundos, un escudo solo cuando falta, o un cooldown solo cuando está listo.")
    y = y - 50
    C:Dropdown(p, 0, y, "Aura", 200, function()
        local out = {}
        for _, e in ipairs(A.all or {}) do
            if not e.off and SpecOK(e.spec, A.spec) then out[#out + 1] = { value = e.key, text = (e.name or "?") .. (e.type == "cd" and " (cooldown)" or "") } end
        end
        return out
    end, function() return A.selKey end, function(v) A.selKey = v; Refresh(p) end)
    C:Button(p, 330, y - 12, 160, "Volver a la lista", function() C:Select("auras") end)
    y = y - 50
    C:Dropdown(p, 0, y, "Mostrar", 240,
        function() return IsCD() and OPT.cdShow or OPT.auraShow end,
        function() local e = Sel(); if not e then return nil end; if e.type == "cd" then return e.cdShow or "ready" end return e.show or "present" end,
        function(v) local e = Sel(); if not e then return end; A:SetField(e, e.type == "cd" and "cdShow" or "show", v); Refresh(p) end)
    y = y - 52
    C:Slider(p, 0, y, "Stacks mínimos (0 = sin límite)", 0, 20, 1, get("minStacks", 0),
        function(v) set("minStacks")(v > 0 and v or nil) end, nil, 200, "Solo se muestra con esta cantidad de stacks o más.")
    C:Slider(p, 250, y, "Stacks máximos (0 = sin límite)", 0, 20, 1, get("maxStacks", 0),
        function(v) set("maxStacks")(v > 0 and v or nil) end, nil, 200, "Solo se muestra con esta cantidad de stacks o menos (por ejemplo, 4 para ver cuándo falta llegar a 5).")
    y = y - 52
    C:Slider(p, 0, y, "Solo si le quedan menos de (s, 0 = siempre)", 0, 60, 1, get("below", 0),
        function(v) set("below")(v > 0 and v or nil) end, nil, 200, "Se muestra recién cuando le queda poco tiempo.")
    y = y - 50
    local note = C:Text(p, 0, y, "")
    p.onShow = function()
        A:BuildEntries()
        local e = Sel()
        if not e then
            for _, x in ipairs(A.all or {}) do if not x.off and SpecOK(x.spec, A.spec) then A.selKey = x.key; break end end
            e = Sel()
        end
        if not e then note:SetText("|cff999999Tu lista está vacía.|r")
        elseif e.type == "cd" then note:SetText("|cffaaaaaaEs un cooldown: los stacks y el tiempo no se usan. Con «Solo cuando está listo» aparece con brillo cuando lo podés usar.|r")
        else note:SetText("|cffaaaaaaLas condiciones de stacks y tiempo valen mientras el aura está. «Cuando falta» la muestra en gris cuando no la tenés.|r") end
    end
end

function A:BuildSpecPage(C, p)
    local function L() return H.db.specLayouts end
    local y = 0
    C:Header(p, 0, y, "Un armado para cada juego de talentos")
    y = y - 22
    C:Text(p, 0, y, "Con doble talento, cada uno (principales y secundarios) guarda su propio armado y se carga solo al cambiar de talentos. Así, por ejemplo, Mejora y Restauración pueden tener el HUD distinto.")
    y = y - 50
    C:Check(p, 0, y, "Usar un armado distinto para cada juego de talentos",
        function() return L().enabled end,
        function(v)
            L().enabled = v
            L().current = ActiveGroup()
            p.onShow()
        end)
    y = y - 32
    C:Header(p, 0, y, "Qué cambia con los talentos")
    y = y - 22
    C:Check(p, 0, y, "Auras y grupos (lista, forma, lugar y tamaños)",
        function() return L().auras end, function(v) L().auras = v end)
    y = y - 24
    C:Check(p, 0, y, "Fila de cooldowns (tamaño, cuáles y dónde)",
        function() return L().cds end, function(v) L().cds = v end)
    y = y - 24
    C:Check(p, 0, y, "Posiciones de todo (HUD, marcos, barras, ventanas y Blizzard)",
        function() return L().pos end, function(v) L().pos = v end,
        "Útil si, por ejemplo, de sanador querés los marcos de banda al medio y de DPS a un costado.")
    y = y - 36
    local status = C:Text(p, 0, y, "")
    y = y - 52
    local copyB = C:Button(p, 0, y, 240, "Copiar este armado a los otros talentos", function()
        A:CopyLayoutToOther()
        p.onShow()
    end, "Los otros talentos arrancan con lo mismo que tenés ahora; después los cambiás cuando estés en ellos.")
    local forgetB = C:Button(p, 250, y, 240, "Borrar el armado de los otros talentos", function()
        C:Confirm("¿Borrar el armado guardado de tus otros talentos? Al cambiar, se quedan con el armado que tengas en ese momento.", function()
            A:ForgetOther()
            p.onShow()
        end)
    end)
    p.onShow = function()
        local cur = ActiveGroup()
        local other = (cur == 1) and 2 or 1
        local saved = L().saved[other] and "|cff60ff60sí|r" or "|cff999999todavía no|r"
        if L().enabled then
            status:SetText("Ahora: |cffe6c34c" .. GroupName(cur) .. "|r.\nArmado guardado de tus " .. GroupName(other) .. ": " .. saved .. ".")
            copyB:Enable()
            if L().saved[other] then forgetB:Enable() else forgetB:Disable() end
        else
            status:SetText("|cff999999Apagado: el mismo armado para todos tus talentos.|r")
            copyB:Disable()
            forgetB:Disable()
        end
    end
end

---------------------------------------------------------------------------
-- (v1.62) Exportar e importar el armado como texto. El texto se lee con un
-- lector propio (no se ejecuta nada), asi que pegar el de otro es seguro.
-- Formato: FHUD1:CLASE:datos:control (datos sin espacios ni "|").
---------------------------------------------------------------------------
do
    local sbyte, schar, tconcat = string.byte, string.char, table.concat
    local function Esc(str)
        return (str:gsub("[%%;{}|%s%c]", function(c) return format("%%%02X", sbyte(c)) end))
    end
    local function Ser(v, out)
        local tv = type(v)
        if tv == "number" then out[#out + 1] = "n" .. tostring(v) .. ";"
        elseif tv == "boolean" then out[#out + 1] = v and "T" or "F"
        elseif tv == "string" then out[#out + 1] = "s" .. Esc(v) .. ";"
        elseif tv == "table" then
            out[#out + 1] = "{"
            for k, x in pairs(v) do
                local tk, tx = type(k), type(x)
                if (tk == "string" or tk == "number") and (tx == "string" or tx == "number" or tx == "boolean" or tx == "table") then
                    Ser(k, out); Ser(x, out)
                end
            end
            out[#out + 1] = "}"
        end
    end
    local function Parse(str, i, depth)
        if depth > 30 then error("demasiado anidado") end
        local c = str:sub(i, i)
        if c == "n" then
            local j = str:find(";", i, true); if not j then error("número cortado") end
            local n = tonumber(str:sub(i + 1, j - 1)); if not n then error("número inválido") end
            return n, j + 1
        elseif c == "T" then return true, i + 1
        elseif c == "F" then return false, i + 1
        elseif c == "s" then
            local j = str:find(";", i, true); if not j then error("texto cortado") end
            local v = str:sub(i + 1, j - 1):gsub("%%(%x%x)", function(h) return schar(tonumber(h, 16)) end)
            return v, j + 1
        elseif c == "{" then
            local t = {}
            i = i + 1
            while true do
                local d = str:sub(i, i)
                if d == "}" then return t, i + 1 end
                if d == "" then error("falta el final") end
                local k, v
                k, i = Parse(str, i, depth + 1)
                v, i = Parse(str, i, depth + 1)
                if type(k) == "table" then error("clave inválida") end
                t[k] = v
            end
        end
        error("carácter inesperado en " .. i)
    end
    local function Sum(str)
        local n = 0
        for i = 1, #str do n = (n * 31 + sbyte(str, i)) % 65521 end
        return format("%04X", n)
    end

    local EXTRA_CD = { "cdItemsWhere", "cdItemHidden" }

    function A:ExportText(withPos)
        local db, DC = H.db, H.DeepCopy
        local t = { v = 1, class = self.class, aura = {}, cd = {} }
        for _, k in ipairs(AURA_KEYS) do t.aura[k] = DC(db.aura[k]) end
        t.aura.icdAuto = db.aura.icdAuto
        for _, k in ipairs(CD_KEYS) do t.cd[k] = DC(db[k]) end
        for _, k in ipairs(EXTRA_CD) do t.cd[k] = DC(db[k]) end
        if withPos then
            t.auraPos = {}
            for k, v in pairs(db.pos) do if type(k) == "string" and k:find("^aura_") then t.auraPos[k] = DC(v) end end
            t.cdPos = DC(db.pos.cd)
        end
        local out = {}
        Ser(t, out)
        local data = tconcat(out)
        local full = "FHUD1:" .. (self.class or "?") .. ":" .. data .. ":" .. Sum(data)
        -- en renglones, para que se lea y se copie mejor
        local lines = {}
        for i = 1, #full, 76 do lines[#lines + 1] = full:sub(i, i + 75) end
        return tconcat(lines, "\n")
    end

    local CLASSNAME = { WARRIOR = "Guerrero", PALADIN = "Paladín", HUNTER = "Cazador", ROGUE = "Pícaro", PRIEST = "Sacerdote",
        DEATHKNIGHT = "Caballero de la Muerte", SHAMAN = "Chamán", MAGE = "Mago", WARLOCK = "Brujo", DRUID = "Druida" }

    -- Devuelve true y un mensaje, o false y por que no
    function A:ImportText(text, withPos)
        text = (text or ""):gsub("%s", "")
        if text == "" then return false, "el cuadro está vacío: pegá el texto con Ctrl+V." end
        local cls, data, sum = text:match("^FHUD1:(%u+):(.+):(%x%x%x%x)$")
        if not cls then return false, "no es un texto de ForeverHUD (o está incompleto)." end
        if Sum(data) ~= sum:upper() then return false, "el texto está cortado o cambiado: copialo de nuevo entero." end
        local ok, t = pcall(function()
            local v, j = Parse(data, 1, 0)
            if j ~= #data + 1 then error("sobra texto") end
            return v
        end)
        if not ok or type(t) ~= "table" then return false, "no se pudo leer el texto (" .. tostring(t) .. ")." end
        local db, DC = H.db, H.DeepCopy
        local same = (cls == self.class)
        local a = type(t.aura) == "table" and t.aura or {}
        local function tbl(k) return type(a[k]) == "table" end
        if same then
            for _, k in ipairs({ "groups", "order", "over", "custom" }) do if tbl(k) then db.aura[k] = DC(a[k]) end end
            if type(a.nextId) == "number" then db.aura.nextId = a.nextId end
            if a.icdAuto ~= nil then db.aura.icdAuto = a.icdAuto and true or false end
        else
            -- de otra clase: solo los grupos (forma, lugar y tamaños), no la lista de auras
            if tbl("groups") then db.aura.groups = DC(a.groups) end
            if tbl("order") then db.aura.order = DC(a.order) end
        end
        local c = type(t.cd) == "table" and t.cd or {}
        for _, k in ipairs({ "cds", "cdOneRow", "cdDetached" }) do if type(c[k]) == "boolean" then db[k] = c[k] end end
        if type(c.cdSize) == "number" then db.cdSize = max(14, min(40, c.cdSize)) end
        if type(c.cdItemsWhere) == "string" then db.cdItemsWhere = c.cdItemsWhere end
        if same then
            if type(c.cdHidden) == "table" then db.cdHidden = DC(c.cdHidden) end
            if type(c.cdItemHidden) == "table" then db.cdItemHidden = DC(c.cdItemHidden) end
        end
        if withPos then
            for k, v in pairs(type(t.auraPos) == "table" and t.auraPos or {}) do
                if type(k) == "string" and k:find("^aura_") and type(v) == "table" then db.pos[k] = DC(v) end
            end
            if type(t.cdPos) == "table" then db.pos.cd = DC(t.cdPos) end
        end
        if H.moveMode then H:SetMoveMode(false) end
        H:ApplyAll()
        self:Refresh()
        local who = CLASSNAME[cls] or cls
        if same then
            local n = 0
            for _ in pairs(db.aura.groups) do n = n + 1 end
            return true, "armado importado: " .. #db.aura.custom .. " auras propias y " .. n .. " grupos."
        end
        return true, "el texto es de " .. who .. ": se cargaron los grupos y los cooldowns, y tu lista de auras quedó como estaba."
    end
end

function A:BuildExportPage(C, p)
    local withPos = true
    local y = 0
    C:Header(p, 0, y, "Exportar tu armado")
    y = y - 20
    C:Text(p, 0, y, "Copia tu lista de auras, los grupos (forma, lugar y tamaños), los cooldowns y los abalorios elegidos, " ..
        "para pasarlo a otro personaje o a un amigo.")
    y = y - 34
    C:Check(p, 0, y, "Incluir dónde está cada cosa (grupos sueltos y cooldowns separados)",
        function() return withPos end, function(v) withPos = v end,
        "Destildado, el que importa conserva sus lugares y solo toma lo demás.")
    y = y - 30
    local box
    local status
    C:Button(p, 0, y, 150, "Generar texto", function()
        box:SetText(A:ExportText(withPos))
        box:SetFocus()
        box:HighlightText()
        status:SetText("|cff40ff40Listo: Ctrl+C para copiarlo.|r")
    end, "Lo pone en el cuadro de abajo, ya seleccionado.")
    C:Button(p, 160, y, 150, "Importar", function()
        local text = box:GetText()
        C:Confirm("¿Cambiar tu armado de auras por el del texto? Lo de ahora se pierde (si querés, exportalo antes).", function()
            local ok, msg = A:ImportText(text, withPos)
            if ok then
                status:SetText("|cff40ff40" .. msg .. "|r")
                H:Print(msg)
            else
                status:SetText("|cffff5040" .. msg .. "|r")
            end
        end)
    end, "Pegá el texto en el cuadro (Ctrl+V) y tocá Importar. Si es de otra clase, solo se cargan los grupos y los cooldowns.")
    C:Button(p, 320, y, 100, "Borrar", function() box:SetText(""); box:SetFocus(); status:SetText("") end,
        "Vacía el cuadro para pegar otro texto.")
    y = y - 30
    -- cuadro de texto con barra para bajar
    local holder = H:Panel(p, 486, 230, 8)
    holder:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
    local sf = CreateFrame("ScrollFrame", "ForeverHUDAuraExportScroll", holder, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", holder, "TOPLEFT", 8, -8)
    sf:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -28, 8)
    box = CreateFrame("EditBox", nil, sf)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetMaxLetters(0)
    box:SetFontObject(ChatFontNormal)
    box:SetWidth(440)
    box:SetHeight(214)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged", function(self)
        local sb = _G["ForeverHUDAuraExportScrollScrollBar"]
        if sb and sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
    end)
    sf:SetScrollChild(box)
    holder:EnableMouse(true)
    holder:SetScript("OnMouseDown", function() box:SetFocus() end)
    y = y - 238
    status = C:Text(p, 0, y, "")
    y = y - 20
    C:Text(p, 0, y, "|cffaaaaaaPara importar: pegá el texto en el cuadro con Ctrl+V y tocá Importar. Si es de otra clase, " ..
        "se cargan los grupos y los cooldowns y tu lista de auras queda como estaba.|r")
end

function A:ConfigPages()
    return {
        { key = "auracond", title = "Condiciones de auras", build = function(C, p) A:BuildCondPage(C, p) end },
        { key = "auraspec", title = "Armado por talentos", build = function(C, p) A:BuildSpecPage(C, p) end },
        { key = "auraexport", title = "Exportar e importar el armado", build = function(C, p) A:BuildExportPage(C, p) end },
        { key = "auras", title = "Rastreador de auras", build = function(C, p) A:BuildListPage(C, p) end },
        { key = "auragroups", title = "Grupos de auras", build = function(C, p) A:BuildGroupsPage(C, p) end },
        { key = "cooldowns", title = "Cooldowns", build = function(C, p) A:BuildCooldownPage(C, p) end },
        { key = "trinkets", title = "Abalorios y encantamientos", build = function(C, p) A:BuildTrinketPage(C, p) end },
    }
end

---------------------------------------------------------------------------
-- (v1.59) Debuffs de banda en el jefe: un panel al lado del objetivo con
-- cada tipo de debuff (armadura, daño de hechizos, crítico...). Por defecto
-- muestra solo lo que el jefe tiene; con opciones, tambien lo que falta
-- (y quien de tu banda lo puede poner) o solo lo que falta.
---------------------------------------------------------------------------
do
    local RD = {}
    H:RegisterFeature("raiddebuffs", RD)
    H.RaidDebuffs = RD
    H.defaults.raiddebuffs = {
        enabled = true,
        mode = "present",   -- present (lo que tiene) | all (todo) | missing (solo lo que falta)
        onlyBoss = true,    -- solo con jefes (si no, cualquier enemigo de elite)
        scale = 1,
    }
    H.defaults.pos.raiddebuffs = { "TOPLEFT", "TOPLEFT", 500, -24 }
    local function DB() return H.db.raiddebuffs end

    -- Cada tipo: los debuffs que lo cumplen (cualquiera de ellos) y que clase lo pone
    local CATS = {
        { label = "Armadura −20%",            spells = { { 7386, "WARRIOR" }, { 8647, "ROGUE" }, { 55754, "HUNTER" } } },
        { label = "Armadura −5%",             spells = { { 770, "DRUID" }, { 16857, "DRUID" }, { 702, "WARLOCK" }, { 3043, "HUNTER" } } },
        { label = "Daño físico +4%",          spells = { { 29859, "WARRIOR" }, { 58413, "ROGUE" } } },
        { label = "Crítico de hechizos +5%",  spells = { { 22959, "MAGE" }, { 12579, "MAGE" }, { 17800, "WARLOCK" } } },
        { label = "Daño de hechizos +13%",    spells = { { 1490, "WARLOCK" }, { 51735, "DEATHKNIGHT" }, { 60433, "DRUID" } } },
        { label = "Golpe de hechizos +3%",    spells = { { 33198, "PRIEST" }, { 770, "DRUID" } } },
        { label = "Sangrado +30%",            spells = { { 33876, "DRUID" }, { 33878, "DRUID" }, { 46856, "WARRIOR" } } },
        { label = "Crítico +3%",              spells = { { 21183, "PALADIN" }, { 58410, "ROGUE" }, { 30708, "SHAMAN" } } },
        { label = "Menos poder de ataque",    spells = { { 1160, "WARRIOR" }, { 99, "DRUID" }, { 702, "WARLOCK" }, { 26017, "PALADIN" } } },
        { label = "Menos velocidad de ataque", spells = { { 6343, "WARRIOR" }, { 55095, "DEATHKNIGHT" }, { 58179, "DRUID" }, { 68055, "PALADIN" } } },
        { label = "Curación −50%",            spells = { { 12294, "WARRIOR" }, { 13218, "ROGUE" }, { 19434, "HUNTER" } } },
    }
    RD.CATS = CATS
    local CLASS_ES = { WARRIOR = "Guerrero", ROGUE = "Pícaro", HUNTER = "Cazador", DRUID = "Druida", WARLOCK = "Brujo", MAGE = "Mago",
        DEATHKNIGHT = "Caballero de la Muerte", PRIEST = "Sacerdote", PALADIN = "Paladín", SHAMAN = "Chamán" }
    local MODES = { { value = "present", text = "Solo lo que tiene" }, { value = "all", text = "Todo (lo que tiene y lo que falta)" },
        { value = "missing", text = "Solo lo que falta" } }
    RD.MODES = MODES
    local TEX_OK, TEX_NO, TEX_NONE = "Interface\\RaidFrame\\ReadyCheck-Ready", "Interface\\RaidFrame\\ReadyCheck-NotReady", "Interface\\RaidFrame\\ReadyCheck-Waiting"
    local ROW_H, W = 30, 290

    local function Classes()
        local t = {}
        local _, me = UnitClass("player")
        t[me or ""] = true
        local n = GetNumRaidMembers and GetNumRaidMembers() or 0
        if n > 0 then
            for i = 1, n do local _, c = UnitClass("raid" .. i); if c then t[c] = true end end
        else
            for i = 1, (GetNumPartyMembers and GetNumPartyMembers() or 0) do local _, c = UnitClass("party" .. i); if c then t[c] = true end end
        end
        return t
    end

    local function Wanted()
        if not DB().enabled then return false end
        if H.moveMode then return true end
        if not UnitExists("target") or not UnitCanAttack("player", "target") or UnitIsDead("target") then return false end
        if DB().onlyBoss then
            local cl = UnitClassification("target")
            return cl == "worldboss" or UnitLevel("target") == -1
        end
        local cl = UnitClassification("target")
        return cl == "worldboss" or cl == "elite" or cl == "rareelite" or UnitLevel("target") == -1
    end

    -- Estado de cada tipo: ok (con el debuff que hay), miss (falta y alguien lo puede poner) o none (nadie lo tiene)
    function RD:State()
        local out = {}
        local cls = Classes()
        local sample = H.moveMode and not (UnitExists("target") and UnitCanAttack("player", "target"))
        for i, c in ipairs(CATS) do
            local st = { cat = c, i = i }
            for _, s in ipairs(c.spells) do
                local nm, _, ic = GetSpellInfo(s[1])
                st.icon = st.icon or ic
                if nm and not st.found then
                    local name, _, icon, count = UnitDebuff("target", nm)
                    if name then st.found, st.icon, st.count = name, icon, count end
                end
            end
            if sample then
                -- vista de ejemplo en el modo mover
                if i % 3 ~= 0 then st.found = GetSpellInfo(c.spells[1][1]) end
            end
            local who, seen = {}, {}
            for _, s in ipairs(c.spells) do
                if cls[s[2]] and not seen[s[2]] then seen[s[2]] = true; who[#who + 1] = CLASS_ES[s[2]] or s[2] end
            end
            st.who = who
            st.state = st.found and "ok" or ((#who > 0 or sample) and "miss" or "none")
            out[#out + 1] = st
        end
        return out
    end

    function RD:Row(i)
        local r = self.rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, self.frame)
        r:SetWidth(W - 16)
        r:SetHeight(ROW_H)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetWidth(22)
        r.icon:SetHeight(22)
        r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.label = r:CreateFontString(nil, "OVERLAY")
        r.label:SetFont(H.FONT, 11, "OUTLINE")
        r.label:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 6, 1)
        r.label:SetWidth(W - 70)
        r.label:SetJustifyH("LEFT")
        r.sub = r:CreateFontString(nil, "OVERLAY")
        r.sub:SetFont(H.FONT, 9, "OUTLINE")
        r.sub:SetPoint("TOPLEFT", r.label, "BOTTOMLEFT", 0, -2)
        r.sub:SetWidth(W - 70)
        r.sub:SetJustifyH("LEFT")
        r.mark = r:CreateTexture(nil, "OVERLAY")
        r.mark:SetWidth(16)
        r.mark:SetHeight(16)
        r.mark:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        self.rows[i] = r
        return r
    end

    function RD:Update()
        local f = self.frame
        if not f then return end
        if not Wanted() then f:Hide(); return end
        local mode = DB().mode or "present"
        local list = self:State()
        local n, okN, avail = 0, 0, 0
        for _, st in ipairs(list) do
            if st.state ~= "none" then avail = avail + 1 end
            if st.state == "ok" then okN = okN + 1 end
            local show = (mode == "all") or (mode == "present" and st.state == "ok") or (mode == "missing" and st.state == "miss")
            if show then
                n = n + 1
                local r = self:Row(n)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -26 - (n - 1) * ROW_H)
                r.icon:SetTexture(st.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                if st.state == "ok" then
                    r.icon:SetDesaturated(false); r.icon:SetAlpha(1)
                    r.label:SetTextColor(0.92, 0.88, 0.78)
                    r.sub:SetText("|cffa89c84" .. st.found .. ((st.count and st.count > 1) and (" x" .. st.count) or "") .. "|r")
                    r.mark:SetTexture(TEX_OK)
                elseif st.state == "miss" then
                    r.icon:SetDesaturated(true); r.icon:SetAlpha(0.6)
                    r.label:SetTextColor(1, 0.69, 0.63)
                    r.sub:SetText("|cffff7060FALTA|r |cffa89c84· " .. (#st.who > 0 and table.concat(st.who, ", ") or "ejemplo") .. "|r")
                    r.mark:SetTexture(TEX_NO)
                else
                    r.icon:SetDesaturated(true); r.icon:SetAlpha(0.3)
                    r.label:SetTextColor(0.5, 0.5, 0.5)
                    r.sub:SetText("|cff777777nadie de la banda lo puede poner|r")
                    r.mark:SetTexture(TEX_NONE)
                end
                r.label:SetText(st.cat.label)
                r:Show()
            end
        end
        for i = n + 1, #self.rows do self.rows[i]:Hide() end
        f.title:SetText("Debuffs en el jefe · " .. okN .. " de " .. avail)
        if n == 0 then
            f.empty:SetText(mode == "missing" and "|cff60e060No falta nada.|r" or "|cff999999Ningún debuff de banda todavía.|r")
            f.empty:Show()
        else
            f.empty:Hide()
        end
        f:SetHeight(32 + max(n, 1) * ROW_H)
        f:Show()
    end

    function RD:Create()
        local f = H:Panel(UIParent, W, 60, 12)
        f:SetFrameStrata("MEDIUM")
        f:EnableMouse(false)
        f.title = f:CreateFontString(nil, "OVERLAY")
        f.title:SetFont(H.FONT, 12, "OUTLINE")
        f.title:SetTextColor(1, 0.82, 0)
        f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -8)
        f.empty = f:CreateFontString(nil, "OVERLAY")
        f.empty:SetFont(H.FONT, 10, "OUTLINE")
        f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -30)
        f:Hide()
        self.frame, self.rows = f, {}
        H:RegisterMover("raiddebuffs", "Debuffs en el jefe", f, function() return DB().enabled end, {
            page = "raiddebuffs",
            quick = function()
                local T = function() return DB() end
                return {
                    H.QuickCycle(T, "mode", "Mostrar", MODES),
                    H.QuickBool(T, "onlyBoss", "Solo con jefes"),
                    H.QuickNum(T, "scale", "Escala", 0.6, 1.6, 0.05, "dec"),
                }
            end,
        })
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UNIT_AURA", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
            ev:RegisterEvent(e)
        end
        ev:SetScript("OnEvent", function(_, event, unit)
            if event == "UNIT_AURA" and unit ~= "target" then return end
            Safe("debuffs del jefe", RD.Update, RD)
        end)
    end

    function RD:Refresh()
        if not self.frame then return end
        self.frame:SetScale(DB().scale or 1)
        H:ApplyMoverPosition("raiddebuffs")
        Safe("debuffs del jefe", RD.Update, RD)
    end

    function RD:OnMoveMode()
        Safe("debuffs del jefe", RD.Update, RD)
    end

    function RD:ConfigPages()
        return { { key = "raiddebuffs", title = "Debuffs en el jefe", build = function(C, p)
            local y = 0
            C:Header(p, 0, y, "Debuffs de banda en el jefe")
            y = y - 20
            C:Text(p, 0, y, "Un panel al lado del objetivo con cada tipo de debuff de banda (armadura, daño de hechizos, crítico, " ..
                "velocidad de ataque, curación...). Cuenta el tipo, venga de quien venga. Se ubica con el modo mover.")
            y = y - 46
            C:Check(p, 0, y, "Mostrar el panel", function() return DB().enabled end, function(v) DB().enabled = v; RD:Refresh(); if H.moveMode then H:SetMoveMode(true) end end)
            C:Check(p, 250, y, "Solo con jefes", function() return DB().onlyBoss end, function(v) DB().onlyBoss = v; RD:Refresh() end,
                "Destildado: también con enemigos de élite.")
            y = y - 36
            C:Dropdown(p, 0, y, "Mostrar", 250, MODES, function() return DB().mode end, function(v) DB().mode = v; RD:Refresh() end)
            y = y - 50
            C:Slider(p, 0, y, "Escala", 0.6, 1.6, 0.05, function() return DB().scale end, function(v) DB().scale = v; RD:Refresh() end, nil, 200)
            y = y - 50
            C:Text(p, 0, y, "«Todo» y «Solo lo que falta» dicen quién de tu banda lo puede poner; en gris lo que nadie tiene.")
        end } }
    end
end
