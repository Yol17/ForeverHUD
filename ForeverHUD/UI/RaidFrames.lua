-- ForeverHUD - UI\RaidFrames.lua
-- Marcos de grupo y banda (etapa 8b, paso 8b.1), estilo Grid/VuhDo con el
-- estilo A de los marcos (panel oscuro, borde dorado, barras planas).
--
-- Cada grupo de banda es un SecureGroupHeader de Blizzard: el juego arma la
-- lista de integrantes y los botones (apuntar con clic izquierdo, menu con el
-- derecho), asi funciona tambien cuando alguien entra o sale en combate.
-- ForeverHUD solo dibuja encima: vida que falta, mana, aggro, rango, muerto,
-- desconectado, debuffs que vos podes limpiar, rol y marca de banda.
--
-- Paso 8b.2: clic para curar (pagina Clics), curaciones entrantes con
-- LibHealComm-4.0 (en ForeverHUD\Libs) y las auras de tu clase en cada
-- integrante (Alma debilitada, Renovar, Señal de luz, Rejuvenecimiento...).
--
-- Limitacion del 3.3.5a: el tamaño, el orden y la posicion de la grilla no
-- se pueden cambiar en combate. Los cambios se aplican al salir de combate.

local H = ForeverHUD
local F = {}
H:RegisterFeature("raidframes", F)
H.RaidFrames = F

local floor, format, max, min = math.floor, string.format, math.max, math.min

H.defaults.pos.raid = { "TOPLEFT", "TOPLEFT", 24, -250 }
H.defaults.raidframes = {
    enabled = true,
    party = true,          -- tambien en grupo de 5
    hideBlizz = true,      -- ocultar los marcos de grupo de Blizzard
    groupsAs = "columns",  -- banda: un grupo por columna | por fila
    partyAs = "column",    -- grupo de 5: columna | fila
    hpText = "missing",    -- missing | pct | value | current | none  (current: 13000/15000)
    power = "mana",        -- mana | all | none
    powerText = true,      -- numeros sobre la barra de mana
    classColor = true,     -- vida del color de la clase (si no, verde oscuro y nombre de color)
    aggro = true,
    dispel = true,
    range = true,
    rangeAlpha = 0.4,
    role = "noDps",        -- all | noDps | none
    raidIcon = true,
    healerBig = true,      -- mas grande si sos sanador
    healerScale = 1.15,
    heals = true,          -- curaciones entrantes (LibHealComm-4.0)
    classAuras = true,     -- auras de tu clase en cada integrante
    arrow = "auto",        -- flecha hacia el jugador: auto (fuera de rango o con el mouse) | always | never
    distance = true,       -- metros al lado de la flecha (LibRangeCheck-2.0)
    nameAlign = "left",    -- left | center (nombre y vida)
    nameScale = 1,         -- tamaño de letra del nombre (x el automatico)
    hpScale = 1,           -- tamaño de letra de la vida
    aggroText = false,     -- ">> Nombre <<" con aggro (como VuhDo)
    dispelBg = true,       -- fondo de la barra del color del debuff que podes limpiar
    dispelName = false,    -- nombre del color de ese debuff
    timers = true,         -- segundos que le quedan, en grande, sobre los iconos
    smart = { rez = true, cleanse = true, brez = true, item = true }, -- clic inteligente (automatico)
    dispelShow = "auto",   -- auto | mine | all: que debuffs se muestran (auto: todos si tu clase no limpia nada)
    rangeSpell = "auto",   -- "auto" (unos 40 m) | "spell:<id>" | "name:<nombre>": fuera de rango segun ese hechizo
    -- Clic para curar: [modificador .. boton] = "target" | "menu" | "none" | "spell:<id>"
    clicks = { ["1"] = "target", ["2"] = "menu" },
    gap = 3,
    sizes = {
        party = { w = 124, h = 46, p = 11 },
        r10   = { w = 88, h = 42, p = 9 },
        r25   = { w = 74, h = 36, p = 7 },
        r40   = { w = 62, h = 30, p = 4 },
    },
}

local function DB() return H.db.raidframes end
local Short = H.Short

local MODES = { "party", "r10", "r25", "r40" }
local MODE_NAMES = { party = "Grupo (5)", r10 = "Banda de 10", r25 = "Banda de 25", r40 = "Banda de 40" }
local GROUPS = 8

---------------------------------------------------------------------------
-- Datos: roles, dispel, colores
---------------------------------------------------------------------------
-- Que tipos de debuff puede limpiar cada clase (3.3.5a)
local DISPEL = {
    PRIEST  = { Magic = true, Disease = true },
    PALADIN = { Magic = true, Poison = true, Disease = true },
    SHAMAN  = { Poison = true, Disease = true, Curse = true },
    DRUID   = { Curse = true, Poison = true },
    MAGE    = { Curse = true },
}
local DEBUFF_COLOR = {
    Magic   = { 0.20, 0.60, 1.00 },
    Curse   = { 0.60, 0.00, 1.00 },
    Disease = { 0.60, 0.40, 0.00 },
    Poison  = { 0.00, 0.60, 0.00 },
}

-- Rol por el arbol con mas puntos (nil: no se sabe, como el druida feral)
local SPEC_ROLE = {
    PRIEST = { "HEALER", "HEALER", "DAMAGER" }, PALADIN = { "HEALER", "TANK", "DAMAGER" },
    SHAMAN = { "DAMAGER", "DAMAGER", "HEALER" }, DRUID = { "DAMAGER", nil, "HEALER" },
    WARRIOR = { "DAMAGER", "DAMAGER", "TANK" }, DEATHKNIGHT = { "TANK", "DAMAGER", "DAMAGER" },
    ROGUE = { "DAMAGER", "DAMAGER", "DAMAGER" }, MAGE = { "DAMAGER", "DAMAGER", "DAMAGER" },
    WARLOCK = { "DAMAGER", "DAMAGER", "DAMAGER" }, HUNTER = { "DAMAGER", "DAMAGER", "DAMAGER" },
}
local ROLE_TEX = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local ROLE_COORD = {
    TANK    = { 0, 19 / 64, 22 / 64, 41 / 64 },
    HEALER  = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 },
    DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 },
}

-- Auras de tu clase que se ven en cada integrante (por ID: sirve en cualquier idioma).
-- any = de cualquiera (Alma debilitada y Abstención importan aunque las haya puesto otro)
local CLASS_AURAS = {
    PRIEST  = { { id = 6788, any = true, harm = true }, { id = 17 }, { id = 139 }, { id = 41635 } },
    PALADIN = { { id = 53563 }, { id = 53601 }, { id = 25771, any = true, harm = true } },
    SHAMAN  = { { id = 974 }, { id = 61295 } },
    DRUID   = { { id = 774 }, { id = 8936 }, { id = 33763 }, { id = 48438 } },
}
local MAX_CA = 4

-- Clic para curar
local MODS = { "", "shift-", "ctrl-", "alt-" }
local MOD_NAMES = { [""] = "Clic", ["shift-"] = "Shift", ["ctrl-"] = "Ctrl", ["alt-"] = "Alt" }
local BTN_NAMES = { "izquierdo", "derecho", "medio", "botón 4", "botón 5" }
-- Sugeridos por clase (solo se cargan los que conocés)
local CLICK_PRESETS = {
    PRIEST  = { ["shift-1"] = 17, ["ctrl-1"] = 139, ["alt-1"] = 2061, ["3"] = 33076, ["shift-2"] = 988,
        ["ctrl-2"] = 528, ["alt-2"] = 2050, ["shift-3"] = 596 },
    PALADIN = { ["shift-1"] = 19750, ["ctrl-1"] = 635, ["alt-1"] = 20473, ["3"] = 53563, ["shift-2"] = 4987,
        ["ctrl-2"] = 1022, ["alt-2"] = 53601, ["shift-3"] = 6940 },
    SHAMAN  = { ["shift-1"] = 331, ["ctrl-1"] = 8004, ["alt-1"] = 1064, ["3"] = 61295, ["shift-2"] = 51886,
        ["ctrl-2"] = 974, ["alt-2"] = 526 },
    DRUID   = { ["shift-1"] = 774, ["ctrl-1"] = 8936, ["alt-1"] = 5185, ["3"] = 33763, ["shift-2"] = 2782,
        ["ctrl-2"] = 2893, ["alt-2"] = 18562, ["shift-3"] = 48438, ["ctrl-3"] = 50464 },
}

-- Clic inteligente (automatico, en todos los clics): resucitar fuera de combate,
-- resucitar en combate y limpiar. cleanse: por tipo de debuff, el primero que conozcas.
local SMART = {
    PRIEST      = { rez = 2006, cleanse = { Magic = { 527 }, Disease = { 552, 528 } } },
    PALADIN     = { rez = 7328, cleanse = { Magic = { 4987 }, Poison = { 4987, 1152 }, Disease = { 4987, 1152 } } },
    SHAMAN      = { rez = 2008, cleanse = { Poison = { 51886, 526 }, Disease = { 51886, 526 }, Curse = { 51886 } } },
    DRUID       = { rez = 50769, brez = 20484, cleanse = { Curse = { 2782 }, Poison = { 2893, 8946 } } },
    DEATHKNIGHT = { brez = 61999 },
    MAGE        = { cleanse = { Curse = { 475 } } },
}
-- Objetos de ingenieria que resucitan (cualquier clase): Navaja del ejercito gnomico,
-- Cables de arranque goblin XL y Cables de arranque goblin
local REZ_ITEMS = { 40772, 18587, 7148 }
local function RezItem()
    for _, id in ipairs(REZ_ITEMS) do
        if GetItemCount(id) > 0 then return id end
    end
end

local HealComm = LibStub and LibStub("LibHealComm-4.0", true)
local RangeCheck = LibStub and LibStub("LibRangeCheck-2.0", true)
local ARROW_TEX = "Interface\\AddOns\\ForeverHUD\\Media\\Arrow"

local playerClass
local myDispel = {}

local function MySpecTab()
    local grp = GetActiveTalentGroup and GetActiveTalentGroup(false) or 1
    local best, bestPts = nil, 0
    for t = 1, 3 do
        local _, _, p = GetTalentTabInfo(t, false, false, grp)
        if (p or 0) > bestPts then best, bestPts = t, p end
    end
    return best
end

local function MyRole()
    local tab = MySpecTab()
    local m = SPEC_ROLE[playerClass or ""]
    return tab and m and m[tab]
end

-- Rol de un integrante: el del chequeo de roles o puesto a mano, el que eligio en el buscador de mazmorras, tanque
-- principal de la banda o, si no, su spec (si ForeverHUD ya la conoce)
local function Role(unit)
    -- Primero el que salio del chequeo de roles o se puso a mano (panel de lider)
    local manual = H.RaidRoles and H.RaidRoles[UnitName(unit) or ""]
    if manual then return manual end
    if UnitGroupRolesAssigned then
        local a, b, c = UnitGroupRolesAssigned(unit)
        if type(a) == "string" then
            if a ~= "NONE" and ROLE_COORD[a] then return a end
        elseif a then return "TANK" elseif b then return "HEALER" elseif c then return "DAMAGER" end
    end
    -- Solo en banda: en grupo de 5, GetPartyAssignment escribe en el chat
    -- "partyN no está en tu grupo" cada vez que se lo llama
    if GetPartyAssignment and GetNumRaidMembers() > 0 and UnitInRaid(unit) and GetPartyAssignment("MAINTANK", unit) then
        return "TANK"
    end
    if UnitIsUnit(unit, "player") then return MyRole() end
    local g = H.Gear and H.Gear.Get and H.Gear:Get(unit)
    if g and g.spec then
        local _, class = UnitClass(unit)
        local m = SPEC_ROLE[class or ""]
        return m and m[g.spec.tab]
    end
end

F.Role = Role   -- lo usan los cooldowns y la ventana de pelea
F.MyRole = MyRole

---------------------------------------------------------------------------
-- Clic para curar: atributos de los botones seguros
---------------------------------------------------------------------------
-- Nombre del hechizo de un valor guardado ("spell:<id>" o "name:<nombre>")
local function SpellOf(v)
    if type(v) ~= "string" then return nil end
    local id = v:match("^spell:(%d+)")
    if id then return (GetSpellInfo(tonumber(id))) end
    return v:match("^name:(.+)$")
end
F.SpellOf = SpellOf

-- Datos del clic inteligente (se calculan una vez por cambio de configuracion)
local smartCache
local function Smart()
    if smartCache then return smartCache end
    local def = SMART[playerClass or ""] or {}
    local opt = DB().smart
    local known = F.KnownNames()
    local function K(id) local n = GetSpellInfo(id); return n and known[n] and n end
    local sc = { cleanse = {} }
    sc.rez = opt.rez and def.rez and K(def.rez)
    sc.brez = opt.brez and def.brez and K(def.brez)
    sc.itemId = opt.item and RezItem()
    sc.item = sc.itemId and ("item:" .. sc.itemId)
    if opt.cleanse and def.cleanse then
        for dtype, ids in pairs(def.cleanse) do
            for _, id in ipairs(ids) do
                local n = K(id)
                if n then sc.cleanse[dtype] = n; break end
            end
        end
    end
    smartCache = sc
    return sc
end
F.SmartData = Smart

-- Un clic con hechizo (o el izquierdo, que apunta) pasa a ser una macro que primero
-- mira si el jugador abajo del mouse esta muerto: fuera de combate lo resucita; en
-- combate (solo en clics con hechizo) usa la resurreccion de combate. Si tu clase no
-- tiene, usa la Navaja del ejercito gnomico o los Cables de arranque (si los tenes).
local function SmartWrap(action, spellName)
    local sc = Smart()
    local lines, parts = {}, {}
    -- Resucitar con objeto donde no haya hechizo
    if sc.item then
        local cond
        local combatOK = spellName and not sc.brez
        local outOK = not sc.rez
        if combatOK and outOK then cond = "[target=mouseover,dead]"
        elseif combatOK then cond = "[target=mouseover,dead,combat]"
        elseif outOK then cond = "[target=mouseover,dead,nocombat]" end
        if cond then lines[#lines + 1] = "/use " .. cond .. " " .. sc.item end
    end
    if spellName and sc.brez then parts[#parts + 1] = "[target=mouseover,dead,combat] " .. sc.brez end
    if sc.rez then parts[#parts + 1] = "[target=mouseover,dead,nocombat] " .. sc.rez end
    if #lines == 0 and #parts == 0 then return nil end
    if spellName then
        parts[#parts + 1] = "[target=mouseover,nodead] " .. spellName
        lines[#lines + 1] = "/cast " .. table.concat(parts, "; ")
        return table.concat(lines, "\n")
    end
    -- Clic que apunta: apunta igual y, si esta muerto y no hay combate, resucita
    table.insert(lines, 1, "/target mouseover")
    if #parts > 0 then lines[#lines + 1] = "/cast " .. table.concat(parts, "; ") end
    return table.concat(lines, "\n")
end

-- Lista de { atributo, valor } segun la configuracion. Primero los comodines
-- (cualquier tecla + izquierdo apunta, + derecho abre el menu), despues lo propio.
function F.ClickAttributes()
    local out = { { "*type1", "target" }, { "*type2", "menu" } }
    local cl = DB().clicks
    for _, m in ipairs(MODS) do
        for b = 1, 5 do
            local v = cl[m .. b]
            if v == "smart" then v = (m == "" and b == 1) and "target" or nil end -- de la v1.21.5
            local wrap
            if v == "target" and m == "" and b == 1 then wrap = SmartWrap("target") end
            if wrap then
                out[#out + 1] = { m .. "type" .. b, "macro" }
                out[#out + 1] = { m .. "macrotext" .. b, wrap }
            elseif v == "target" or v == "menu" then
                out[#out + 1] = { m .. "type" .. b, v }
            elseif v == "rezitem" then
                out[#out + 1] = { m .. "type" .. b, "macro" }
                out[#out + 1] = { m .. "macrotext" .. b, "/use [target=mouseover] item:" .. (RezItem() or 40772) }
            elseif v == "none" then
                -- Una macro vacia: el clic no hace nada
                out[#out + 1] = { m .. "type" .. b, "macro" }
                out[#out + 1] = { m .. "macrotext" .. b, "" }
            elseif type(v) == "string" and (v:match("^spell:") or v:match("^name:")) then
                local name = SpellOf(v)
                if name then
                    local sw = SmartWrap("spell", name)
                    if sw then
                        out[#out + 1] = { m .. "type" .. b, "macro" }
                        out[#out + 1] = { m .. "macrotext" .. b, sw }
                    else
                        out[#out + 1] = { m .. "type" .. b, "spell" }
                        out[#out + 1] = { m .. "spell" .. b, name }
                    end
                end
            end
        end
    end
    return out
end

local rangeName, rangeKey
function F.RangeSpell()
    local v = DB().rangeSpell
    if v ~= rangeKey then rangeKey, rangeName = v, SpellOf(v) end
    return rangeName
end

-- Hechizos que conoces (por nombre, desde el libro)
function F.KnownNames()
    local t = {}
    local book = BOOKTYPE_SPELL or "spell"
    for tab = 1, (GetNumSpellTabs and GetNumSpellTabs() or 0) do
        local _, _, offset, num = GetSpellTabInfo(tab)
        for i = offset + 1, offset + num do
            local n = GetSpellName(i, book)
            if n then t[n] = true end
        end
    end
    return t
end

-- Limpiar con el clic izquierdo: fuera de combate, si el jugador tiene un debuff que
-- podes quitar, el clic izquierdo lo limpia. Al entrar en combate vuelve a lo normal
-- (el juego no deja cambiarlo en combate).
function F.SmartCleanse(btn)
    if InCombatLockdown() or not btn.cell then return end
    local dt = btn.cell.s.dType
    local spell = dt and myDispel[dt] and Smart().cleanse[dt]
    if spell and not btn.cell.s.dead then
        if btn.fhCleanse ~= spell then
            btn.fhCleanse = spell
            btn:SetAttribute("type1", "spell")
            btn:SetAttribute("spell1", spell)
        end
    elseif btn.fhCleanse then
        btn.fhCleanse = nil
        F.ApplyClicks(btn)
    end
end

-- Solo fuera de combate
function F.ApplyClicks(btn)
    if InCombatLockdown() then return end
    btn.fhCleanse = nil
    for _, m in ipairs(MODS) do
        for b = 1, 5 do
            btn:SetAttribute(m .. "type" .. b, nil)
            btn:SetAttribute(m .. "spell" .. b, nil)
            btn:SetAttribute(m .. "macrotext" .. b, nil)
        end
    end
    for _, kv in ipairs(F.ClickAttributes()) do btn:SetAttribute(kv[1], kv[2]) end
end

---------------------------------------------------------------------------
-- Modo actual (grupo, banda de 10, 25 o 40)
---------------------------------------------------------------------------
local preview -- modo de la vista previa ("party", "r10"...) o nil

local function Mode()
    local n = GetNumRaidMembers()
    if n > 0 then
        local _, itype, _, _, maxP = GetInstanceInfo()
        local size = (itype == "raid" and maxP and maxP > 0) and maxP or n
        if size <= 10 then return "r10" elseif size <= 25 then return "r25" end
        return "r40"
    end
    if GetNumPartyMembers() > 0 then return "party" end
end

local function Size(mode)
    local db = DB()
    local sz = db.sizes[mode] or db.sizes.r25
    local k = (db.healerBig and MyRole() == "HEALER") and db.healerScale or 1
    return floor(sz.w * k + 0.5), floor(sz.h * k + 0.5), sz.p
end

---------------------------------------------------------------------------
-- Celda: lo que se dibuja sobre cada boton
---------------------------------------------------------------------------
local function Font(parent, size, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(H.FONT, size, "OUTLINE")
    fs:SetJustifyH(justify or "CENTER")
    return fs
end

local function NewBar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture(H.BAR_TEX)
    b:SetMinMaxValues(0, 1)
    b:EnableMouse(false)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    b.bg:SetTexture(H.BAR_TEX)
    b.SetColor = function(self, r, g, bl, dim)
        self:SetStatusBarColor(r, g, bl)
        self.cr, self.cg, self.cb = r, g, bl
        dim = dim or 0.22
        self.bg:SetVertexColor(r * dim, g * dim, bl * dim, 0.95)
    end
    return b
end

local function BuildCell(btn)
    if btn.cell then return btn.cell end
    local c = CreateFrame("Frame", nil, btn)
    c:SetAllPoints(btn)
    c:EnableMouse(false)
    c:SetFrameLevel(btn:GetFrameLevel() + 1)
    c:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    c:SetBackdropColor(0.04, 0.04, 0.06, 0.92)
    c.health = NewBar(c)
    c.power = NewBar(c)
    -- Curaciones entrantes: franja verde clara a continuacion de la vida
    c.heal = c.health:CreateTexture(nil, "OVERLAY")
    c.heal:SetTexture(H.BAR_TEX)
    c.heal:SetVertexColor(0.35, 1, 0.45, 0.55)
    c.heal:Hide()
    local over = CreateFrame("Frame", nil, c)
    over:SetAllPoints(c)
    over:SetFrameLevel(c:GetFrameLevel() + 4)
    c.over = over
    c.name = Font(over, 10)
    c.status = Font(over, 9)
    c.ptext = Font(over, 8)
    -- Aggro: marco rojo grueso por fuera de la celda, que late
    c.glow = CreateFrame("Frame", nil, c)
    c.glow:SetPoint("TOPLEFT", c, "TOPLEFT", -2, 2)
    c.glow:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 2, -2)
    c.glow:SetFrameLevel(c:GetFrameLevel() + 6) -- encima del borde dorado (solo borde, sin fondo)
    c.glow:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    c.glow:SetBackdropBorderColor(1, 0.1, 0.05, 1)
    c.glow:EnableMouse(false)
    c.glow:Hide()
    c.aggro = over:CreateTexture(nil, "ARTWORK")
    c.aggro:SetTexture(H.FLAT)
    c.aggro:SetVertexColor(1, 0.1, 0.1, 0.9)
    c.role = over:CreateTexture(nil, "OVERLAY")
    c.role:SetTexture(ROLE_TEX)
    c.icon = over:CreateTexture(nil, "OVERLAY")
    c.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    c.arrow = over:CreateTexture(nil, "OVERLAY")
    c.arrow:SetTexture(ARROW_TEX)
    c.arrow:Hide()
    c.dist = Font(over, 9, "LEFT")
    c.hl = over:CreateTexture(nil, "OVERLAY")
    c.hl:SetTexture(H.FLAT)
    c.hl:SetVertexColor(1, 1, 1, 0.12)
    c.hl:SetPoint("TOPLEFT", c, "TOPLEFT", 3, -3)
    c.hl:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -3, 3)
    c.hl:Hide()
    -- Debuff que podes limpiar
    local d = CreateFrame("Frame", nil, over)
    d:SetFrameLevel(over:GetFrameLevel() + 1)
    d:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 } })
    d:SetBackdropColor(0, 0, 0, 1)
    d.tex = d:CreateTexture(nil, "ARTWORK")
    d.tex:SetPoint("TOPLEFT", d, "TOPLEFT", 1, -1)
    d.tex:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -1, 1)
    d.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    d.cd = CreateFrame("Cooldown", nil, d, "CooldownFrameTemplate")
    d.cd:SetAllPoints(d.tex)
    d.cd:SetReverse(true)
    d.cd.noCooldownCount = true -- que OmniCC y parecidos no le pongan numeros
    d.count = Font(d, 9, "RIGHT")
    d.timer = Font(d, 11, "CENTER")
    d.timer:SetPoint("CENTER", d, "CENTER", 0, 0)
    d.count:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 1, 0)
    d:Hide()
    c.debuff = d
    -- Auras de tu clase (arriba a la derecha, hacia la izquierda)
    c.ca = {}
    for i = 1, MAX_CA do
        local a = CreateFrame("Frame", nil, over)
        a:SetFrameLevel(over:GetFrameLevel() + 1)
        a:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
            insets = { left = 0, right = 0, top = 0, bottom = 0 } })
        a:SetBackdropColor(0, 0, 0, 1)
        a:SetBackdropBorderColor(0, 0, 0, 1)
        a.tex = a:CreateTexture(nil, "ARTWORK")
        a.tex:SetPoint("TOPLEFT", a, "TOPLEFT", 1, -1)
        a.tex:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", -1, 1)
        a.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        a.cd = CreateFrame("Cooldown", nil, a, "CooldownFrameTemplate")
        a.cd:SetAllPoints(a.tex)
        a.cd:SetReverse(true)
        a.cd.noCooldownCount = true
        a.count = Font(a, 8, "RIGHT")
        a.timer = Font(a, 9, "CENTER")
        a.timer:SetPoint("CENTER", a, "CENTER", 1, 0)
        a.count:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", 2, -1)
        a:Hide()
        c.ca[i] = a
    end
    c.s = {}
    btn.cell = c
    return c
end

-- Acomoda las partes de la celda segun su tamaño
local function LayoutCell(btn, w, h, p)
    local c = BuildCell(btn)
    c.w, c.h, c.p = w, h, p
    local showP = c.s.showPower
    local ph = showP and p or 0
    c.health:ClearAllPoints()
    c.health:SetPoint("TOPLEFT", c, "TOPLEFT", 3, -3)
    c.health:SetPoint("TOPRIGHT", c, "TOPRIGHT", -3, -3)
    c.health:SetHeight(max(4, h - 6 - (showP and (ph + 1) or 0)))
    c.power:ClearAllPoints()
    c.power:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 3, 3)
    c.power:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -3, 3)
    c.power:SetHeight(max(1, ph))
    if showP then c.power:Show() else c.power:Hide() end
    local hb = c.health
    local hh = max(4, h - 6 - (showP and (ph + 1) or 0))
    -- Dos renglones alineados a la izquierda: nombre arriba, vida abajo (mas chica)
    local db = DB()
    local fs = h >= 40 and 11 or (h >= 32 and 10 or 9)
    local nfs = max(6, floor(fs * (db.nameScale or 1) + 0.5))
    local hfs = max(6, floor(max(8, fs - 1) * (db.hpScale or 1) + 0.5))
    local ic = h >= 36 and 12 or 10
    local center = db.nameAlign == "center"
    c.ic, c.fs, c.center = ic, fs, center
    c.name:SetFont(H.FONT, nfs, "OUTLINE")
    c.status:SetFont(H.FONT, hfs, "OUTLINE")
    c.name:SetJustifyH(center and "CENTER" or "LEFT")
    c.status:SetJustifyH(center and "CENTER" or "LEFT")
    c.name:ClearAllPoints(); c.status:ClearAllPoints()
    c.name:SetHeight(nfs + 2)
    if center then
        -- Centrados: el nombre un poco arriba del medio y la vida abajo
        c.name:SetPoint("CENTER", hb, "CENTER", 0, hh >= 24 and floor(hfs / 2) + 1 or 3)
        c.name:SetWidth(max(20, w - 2 * ic - 8))
        c.status:SetPoint("TOP", c.name, "BOTTOM", 0, 0)
    else
        c.name:SetPoint("TOPLEFT", hb, "TOPLEFT", 3, -2)
        c.name:SetWidth(max(20, w - 12))
        c.status:SetPoint("BOTTOMLEFT", hb, "BOTTOMLEFT", 3, hh >= 24 and 3 or 1)
    end
    c.nameOff = nil -- DrawState lo corre si se ve el rol
    c.ptext:ClearAllPoints()
    c.ptext:SetPoint("CENTER", c.power, "CENTER", 0, 0)
    c.ptext:SetFont(H.FONT, max(7, min(9, ph)), "OUTLINE")
    c.aggro:ClearAllPoints()
    c.aggro:SetPoint("TOPLEFT", hb, "TOPLEFT", 0, 0)
    c.aggro:SetPoint("TOPRIGHT", hb, "TOPRIGHT", 0, 0)
    c.aggro:SetHeight(3)
    c.role:ClearAllPoints()
    c.role:SetPoint("TOPLEFT", hb, "TOPLEFT", 2, -2)
    c.role:SetWidth(ic); c.role:SetHeight(ic)
    -- Marca de banda arriba al medio, montada sobre el borde
    c.icon:ClearAllPoints()
    c.icon:SetPoint("CENTER", hb, "TOP", 0, -1)
    c.icon:SetWidth(ic + 2); c.icon:SetHeight(ic + 2)
    -- Flecha a la derecha, al medio; los metros a su izquierda
    local ar = max(14, min(24, floor(hh * 0.8)))
    c.arrow:ClearAllPoints()
    c.arrow:SetPoint("RIGHT", hb, "RIGHT", -1, 0)
    c.arrow:SetWidth(ar); c.arrow:SetHeight(ar)
    c.dist:ClearAllPoints()
    c.dist:SetJustifyH("RIGHT")
    c.dist:SetPoint("RIGHT", c.arrow, "LEFT", 2, -1)
    c.dist:SetFont(H.FONT, max(8, min(10, floor(ar * 0.45))), "OUTLINE")
    local as = max(9, min(16, floor(hh * 0.42)))
    for i, a in ipairs(c.ca) do
        a:ClearAllPoints()
        a:SetWidth(as); a:SetHeight(as)
        if i == 1 then
            a:SetPoint("TOPRIGHT", hb, "TOPRIGHT", -1, -1)
        else
            a:SetPoint("RIGHT", c.ca[i - 1], "LEFT", -1, 0)
        end
        a.count:SetFont(H.FONT, max(7, floor(as * 0.6)), "OUTLINE")
        a.timer:SetFont(H.FONT, max(8, floor(as * 0.75)), "OUTLINE")
    end
    local ds = max(12, min(22, floor(hh * 0.6)))
    c.debuff:ClearAllPoints()
    c.debuff:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", -1, 1)
    c.debuff:SetWidth(ds); c.debuff:SetHeight(ds)
    c.debuff.count:SetFont(H.FONT, max(7, floor(ds * 0.5)), "OUTLINE")
    c.debuff.timer:SetFont(H.FONT, max(9, floor(ds * 0.7)), "OUTLINE")
end

---------------------------------------------------------------------------
-- Dibujar desde c.s (los datos los llena Read o la vista previa)
---------------------------------------------------------------------------
local function ClassRGB(class)
    local cc = class and RAID_CLASS_COLORS[class]
    if cc then return cc.r, cc.g, cc.b end
    return 0.6, 0.6, 0.6
end

local function DrawHeal(c)
    local s = c.s
    local inc = s.heal or 0
    local mx = s.hpMax or 0
    if inc <= 0 or mx <= 0 or s.dead or s.off or not DB().heals then c.heal:Hide(); return end
    local hp = s.hp or 0
    local room = mx - hp
    local w = c.health:GetWidth() or 0
    local hw = floor(min(inc, room) / mx * w + 0.5)
    if room <= 0 or hw < 1 or w <= 0 then c.heal:Hide(); return end
    c.heal:ClearAllPoints()
    c.heal:SetPoint("TOPLEFT", c.health, "TOPLEFT", hp / mx * w, 0)
    c.heal:SetPoint("BOTTOMLEFT", c.health, "BOTTOMLEFT", hp / mx * w, 0)
    c.heal:SetWidth(hw)
    c.heal:Show()
end

-- Nombre: con ">> <<" si tiene aggro (opcional) y del color del debuff que podes limpiar (opcional)
function F.DrawName(c)
    local s, db = c.s, DB()
    local name = s.name or ""
    if s.aggro and db.aggroText and not s.dead then name = ">>" .. name .. "<<" end
    c.name:SetText(name)
    local col = s.dType and db.dispel and db.dispelName and DEBUFF_COLOR[s.dType]
    if s.off or s.dead then
        c.name:SetTextColor(0.6, 0.6, 0.6)
    elseif col then
        c.name:SetTextColor(min(1, col[1] + 0.35), min(1, col[2] + 0.35), min(1, col[3] + 0.35))
    elseif db.classColor then
        c.name:SetTextColor(1, 1, 1)
    else
        c.name:SetTextColor(ClassRGB(s.class))
    end
end

-- Fondo de la barra de vida del color del debuff que podes limpiar (como VuhDo)
function F.DrawTint(c)
    local s, db = c.s, DB()
    local col = s.dType and db.dispel and db.dispelBg and DEBUFF_COLOR[s.dType]
    if col and not s.dead and not s.off then
        c.health.bg:SetVertexColor(col[1] * 0.75, col[2] * 0.75, col[3] * 0.75, 1)
        c.tinted = true
    elseif c.tinted then
        c.tinted = nil
        local r, g, b = c.health.cr or 0.5, c.health.cg or 0.5, c.health.cb or 0.5
        c.health.bg:SetVertexColor(r * 0.22, g * 0.22, b * 0.22, 0.95)
    end
end

local function DrawHealth(c)
    local s, db = c.s, DB()
    local hb = c.health
    hb:SetMinMaxValues(0, max(1, s.hpMax or 1))
    if s.off or s.dead then
        hb:SetValue(0)
        hb:SetColor(0.45, 0.45, 0.45, 0.35)
    else
        hb:SetValue(s.hp or 0)
        if db.classColor then
            -- Un poco mas oscuro que el color de la clase, para que se lea el texto blanco
            local r, g, b = ClassRGB(s.class)
            hb:SetColor(r * 0.78, g * 0.78, b * 0.78)
        else
            hb:SetColor(0.15, 0.55, 0.2, 0.3)
        end
    end
    F.DrawName(c)
    -- Estado o vida
    local txt = ""
    if s.off then
        txt = "|cff999999Desc.|r"
    elseif s.dead then
        txt = s.ghost and "|cff999999Fantasma|r" or "|cffff5050Muerto|r"
    elseif s.hpMax and s.hpMax > 0 then
        local mode = db.hpText
        local hp, mx = s.hp or 0, s.hpMax
        if mode == "missing" then
            if hp < mx then txt = "|cffff9090-" .. Short(mx - hp) .. "|r" end
        elseif mode == "pct" then
            txt = floor(hp / mx * 100 + 0.5) .. "%"
        elseif mode == "value" then
            txt = Short(hp)
        elseif mode == "current" then
            -- Numeros enteros; si no entran en la celda, abreviados (13,0k/15,0k)
            txt = hp .. "/" .. mx
            if (c.w or 0) < 9 * #txt * 0.55 then txt = Short(hp) .. "/" .. Short(mx) end
        end
    end
    c.status:SetText(txt)
    c.tinted = true -- SetColor piso el fondo: se vuelve a calcular
    F.DrawTint(c)
    DrawHeal(c)
end

local function DrawPower(c)
    local s, db = c.s, DB()
    if not s.showPower then c.ptext:SetText(""); return end
    local pb = c.power
    local pm = s.pwMax or 0
    if pm <= 0 or s.off or s.dead then
        pb:SetMinMaxValues(0, 1); pb:SetValue(0); pb:SetColor(0.3, 0.3, 0.3)
        c.ptext:SetText("")
        return
    end
    pb:SetMinMaxValues(0, pm)
    pb:SetValue(s.pw or 0)
    local col = PowerBarColor and (PowerBarColor[s.ptoken or ""] or PowerBarColor[s.ptype or 0])
    if col then pb:SetColor(col.r, col.g, col.b) else pb:SetColor(0.3, 0.5, 1) end
    if db.powerText and (c.p or 0) >= 7 then
        if s.ptype == 0 then
            local pct = floor((s.pw or 0) / pm * 100 + 0.5) .. "%"
            -- En las celdas anchas (grupo) va el valor y el %; en banda solo el %
            c.ptext:SetText(((c.w or 0) >= 100) and (Short(s.pw or 0) .. "  " .. pct) or pct)
        else
            c.ptext:SetText(tostring(s.pw or 0))
        end
    else
        c.ptext:SetText("")
    end
end

-- Segundos que le quedan a un icono, en grande (rojo en los ultimos 3)
function F.Timer(ic)
    local left = ic.exp and DB().timers and (ic.exp - GetTime())
    if not left or left <= 0 then ic.timer:SetText(""); return end
    if left >= 60 then
        ic.timer:SetText(floor(left / 60 + 0.5) .. "m")
        ic.timer:SetTextColor(1, 1, 1)
    else
        ic.timer:SetText(tostring(floor(left + 0.99)))
        if left < 3 then ic.timer:SetTextColor(1, 0.3, 0.25) else ic.timer:SetTextColor(1, 1, 1) end
    end
end

local function TickTimers(c)
    if c.debuff:IsShown() and c.debuff.exp then F.Timer(c.debuff) end
    for _, a in ipairs(c.ca) do if a:IsShown() and a.exp then F.Timer(a) end end
end

local function DrawAura(c)
    local s, d = c.s, c.debuff
    if s.dIcon and DB().dispel then
        d.tex:SetTexture(s.dIcon)
        local col = DEBUFF_COLOR[s.dType or ""] or { 0.8, 0, 0 }
        d:SetBackdropBorderColor(col[1], col[2], col[3], 1)
        if s.dDur and s.dDur > 0 and s.dExp then
            d.cd:SetCooldown(s.dExp - s.dDur, s.dDur)
            d.cd:Show()
        else
            d.cd:Hide()
        end
        d.count:SetText((s.dCount and s.dCount > 1) and s.dCount or "")
        d.exp = (s.dDur and s.dDur > 0) and s.dExp or nil
        F.Timer(d)
        d:Show()
    else
        d:Hide()
    end
    local list = s.ca
    local on = DB().classAuras
    for i, a in ipairs(c.ca) do
        local e = on and list and list[i]
        if e then
            a.tex:SetTexture(e.icon)
            if e.dur and e.dur > 0 and e.exp then
                a.cd:SetCooldown(e.exp - e.dur, e.dur)
                a.cd:Show()
            else
                a.cd:Hide()
            end
            a.count:SetText((e.count and e.count > 1) and e.count or "")
            a.exp = (e.dur and e.dur > 0) and e.exp or nil
            F.Timer(a)
            -- Las que no son tuyas (Alma debilitada, Abstencion) con borde rojo
            if e.harm then a:SetBackdropBorderColor(0.9, 0.15, 0.1, 1) else a:SetBackdropBorderColor(0, 0, 0, 1) end
            a:Show()
        else
            a:Hide()
        end
    end
end

local function DrawState(c, btn)
    local s, db = c.s, DB()
    -- Borde: debuff que podes limpiar > aggro > tu objetivo > dorado tenue
    local col = s.dType and db.dispel and DEBUFF_COLOR[s.dType]
    if col then
        c:SetBackdropBorderColor(col[1], col[2], col[3], 1)
    elseif s.aggro and db.aggro then
        c:SetBackdropBorderColor(1, 0.15, 0.1, 1)
    elseif s.target then
        c:SetBackdropBorderColor(1, 1, 1, 1)
    else
        c:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.55)
    end
    if s.aggro and db.aggro and not s.dead then c.aggro:Show(); c.glow:Show() else c.aggro:Hide(); c.glow:Hide() end
    F.DrawName(c)
    F.DrawTint(c)
    -- Rol
    local r = s.role
    local mode = db.role
    if r and ROLE_COORD[r] and mode ~= "none" and not (mode == "noDps" and r == "DAMAGER") then
        local t = ROLE_COORD[r]
        c.role:SetTexCoord(t[1], t[2], t[3], t[4])
        c.role:Show()
    else
        c.role:Hide()
    end
    -- El nombre empieza despues del icono de rol (si se ve; alineado a la izquierda)
    local off = c.role:IsShown() and ((c.ic or 10) + 4) or 3
    if not c.center and c.nameOff ~= off then
        c.nameOff = off
        c.name:ClearAllPoints()
        c.name:SetPoint("TOPLEFT", c.health, "TOPLEFT", off, -2)
        c.name:SetWidth(max(20, (c.w or 70) - off - 9))
    end
    -- Marca de banda
    if s.raidIcon and db.raidIcon and SetRaidTargetIconTexture then
        SetRaidTargetIconTexture(c.icon, s.raidIcon)
        c.icon:Show()
    else
        c.icon:Hide()
    end
    -- Rango (la celda entera se atenua)
    local a = (db.range and s.oor) and db.rangeAlpha or 1
    c:SetAlpha(a)
end

---------------------------------------------------------------------------
-- Flecha hacia el jugador (como la de VuhDo): hacia donde esta y a cuantos metros
---------------------------------------------------------------------------
local cos, sin, atan2, pi = math.cos, math.sin, math.atan2, math.pi

-- Gira una textura cuadrada (la imagen apunta hacia arriba) en sentido horario
local function RotateTex(tex, a)
    local c, s = cos(a) * 0.5, sin(a) * 0.5
    -- esquina en pantalla v -> coordenada de textura 0.5 + R(-a) * v (y hacia abajo)
    local function P(vx, vy) return 0.5 + vx * c * 2 + vy * s * 2, 0.5 - vx * s * 2 + vy * c * 2 end
    local ulx, uly = P(-0.5, -0.5)
    local llx, lly = P(-0.5, 0.5)
    local urx, ury = P(0.5, -0.5)
    local lrx, lry = P(0.5, 0.5)
    tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

local function DrawArrow(c)
    local s = c.s
    local mode = DB().arrow
    local want = s.arrowA and not s.off and (mode == "always" or (mode == "auto" and (s.oor or c.hovered)))
    if not want then
        c.arrow:Hide(); c.dist:SetText("")
        return
    end
    RotateTex(c.arrow, s.arrowA)
    -- Dorada; roja si esta fuera de rango
    if s.oor then c.arrow:SetVertexColor(1, 0.45, 0.35) else c.arrow:SetVertexColor(1, 1, 1) end
    c.arrow:Show()
    c.dist:SetText((DB().distance and s.distText) or "")
end

-- Angulo (horario, desde adelante tuyo) y distancia de cada integrante
local function ReadArrow(c, unit)
    local s = c.s
    s.arrowA, s.distText = nil, nil
    if UnitIsUnit(unit, "player") then return end
    local px, py = GetPlayerMapPosition("player")
    local ux, uy = GetPlayerMapPosition(unit)
    if px and ux and (px ~= 0 or py ~= 0) and (ux ~= 0 or uy ~= 0) then
        -- Los mapas de zona son 3:2 (ancho:alto en metros), asi que x pesa 1,5
        local dx, dy = (ux - px) * 1.5, uy - py
        if dx ~= 0 or dy ~= 0 then
            local bearing = atan2(dx, -dy)              -- desde el norte, horario
            local facing = GetPlayerFacing and GetPlayerFacing() or 0 -- desde el norte, antihorario
            s.arrowA = bearing + facing
        end
    end
    if RangeCheck then
        local mn, mx = RangeCheck:GetRange(unit)
        if mx then s.distText = tostring(mx) elseif mn then s.distText = mn .. "+" end
    end
end

local function DrawAll(btn)
    local c = btn.cell
    if not c then return end
    DrawHealth(c)
    DrawPower(c)
    DrawAura(c)
    DrawState(c, btn)
    DrawArrow(c)
end

---------------------------------------------------------------------------
-- Leer los datos de una unidad
---------------------------------------------------------------------------
local function WantPower(ptype)
    local m = DB().power
    if m == "all" then return true end
    if m == "mana" then return ptype == 0 end
    return false
end

local function ReadHealth(c, unit)
    local s = c.s
    s.name = UnitName(unit)
    local _, class = UnitClass(unit)
    s.class = class
    s.hp, s.hpMax = UnitHealth(unit), UnitHealthMax(unit)
    s.off = not UnitIsConnected(unit)
    s.dead = UnitIsDeadOrGhost(unit) and true or false
    s.ghost = UnitIsGhost(unit) and true or false
end

-- Devuelve true si cambio si se muestra la barra de recurso (hay que reacomodar)
local function ReadPower(c, unit)
    local s = c.s
    local pt, token = UnitPowerType(unit)
    s.ptype, s.ptoken = pt, token
    s.pw, s.pwMax = UnitPower(unit), UnitPowerMax(unit)
    local want = WantPower(pt) and (s.pwMax or 0) > 0
    local changed = want ~= (s.showPower or false)
    s.showPower = want
    return changed
end

local caNames, caVersion -- nombres de las auras de clase en el idioma del cliente

-- (v1.49) Las auras de los marcos salen del Rastreador de auras (las que tienen
-- "En los marcos de banda"); si no esta, las de siempre.
local function ClassAuraDefs()
    local A = H.Auras
    if A and A.BandDefs and A.built then
        local defs, ver = A:BandDefs()
        return defs, ver
    end
    return CLASS_AURAS[playerClass or ""], 0
end

local function ReadClassAuras(c, unit)
    local s = c.s
    s.ca = s.ca or {}
    local list = s.ca
    local n = 0
    local defs, ver = ClassAuraDefs()
    if defs and DB().classAuras then
        if not caNames or caVersion ~= ver then
            caNames, caVersion = {}, ver
            for i, d in ipairs(defs) do caNames[i] = d.name or GetSpellInfo(d.id) end
        end
        for i, d in ipairs(defs) do
            local nm = caNames[i]
            if nm and n < MAX_CA then
                local filter = (d.harm and "HARMFUL" or "HELPFUL") .. (d.any and "" or "|PLAYER")
                local name, _, icon, count, _, dur, exp = UnitAura(unit, nm, nil, filter)
                if name then
                    n = n + 1
                    local e = list[n] or {}
                    list[n] = e
                    e.icon, e.count, e.dur, e.exp, e.harm = icon, count, dur, exp, d.harm
                end
            end
        end
    end
    for i = n + 1, #list do list[i] = nil end
end

local function ReadHeal(c, unit)
    local s = c.s
    s.heal = nil
    if not HealComm or not DB().heals then return end
    local g = UnitGUID(unit)
    if not g then return end
    local amt = HealComm:GetHealAmount(g, HealComm.ALL_HEALS, GetTime() + 3)
    if amt then s.heal = amt * (HealComm:GetHealModifier(g) or 1) end
end

local function ReadAura(c, unit)
    local s = c.s
    ReadClassAuras(c, unit)
    s.dIcon, s.dType, s.dCount, s.dDur, s.dExp = nil, nil, nil, nil, nil
    if not DB().dispel then return end
    local mode = DB().dispelShow
    local all = mode == "all" or (mode == "auto" and not next(myDispel))
    for i = 1, 40 do
        local name, _, icon, count, dtype, dur, exp = UnitDebuff(unit, i)
        if not name then break end
        if dtype and DEBUFF_COLOR[dtype] and (all or myDispel[dtype]) then
            s.dIcon, s.dType, s.dCount, s.dDur, s.dExp = icon, dtype, count, dur, exp
            return
        end
    end
end

local function ReadState(c, unit)
    local s = c.s
    local th = UnitThreatSituation and UnitThreatSituation(unit)
    s.aggro = th and th >= 2 or false
    s.target = UnitIsUnit(unit, "target") and true or false
    s.raidIcon = GetRaidTargetIndex(unit)
    if UnitIsUnit(unit, "player") then
        s.oor = false
    else
        local inR
        local rs = F.RangeSpell()
        local r = rs and IsSpellInRange and IsSpellInRange(rs, unit)
        if r == 1 then inR = true
        elseif r == 0 then inR = false
        else inR = UnitInRange and UnitInRange(unit) end
        s.oor = (not UnitIsVisible(unit)) or (not inR)
    end
end

---------------------------------------------------------------------------
-- Encabezados seguros (uno por grupo de banda)
---------------------------------------------------------------------------
local holder        -- contenedor que se mueve con el modo mover
local headers = {}
local buttons = {}  -- todos los botones creados por los encabezados
local byGUID = {}   -- [guid] = { boton, ... }
local pending       -- hay que reacomodar al salir de combate
local hiddenParent

local function Layout() end -- se define abajo

local menu
local function ShowMenu(btn)
    local unit = btn.unit or btn:GetAttribute("unit")
    if not unit or not UnitExists(unit) then return end
    if not menu then menu = CreateFrame("Frame", "ForeverHUDRaidMenu", UIParent, "UIDropDownMenuTemplate") end
    local which, name, id
    if UnitIsUnit(unit, "player") then
        which = "SELF"
    elseif unit:match("^raid%d") then
        which, name, id = "RAID_PLAYER", UnitName(unit), tonumber(unit:match("(%d+)"))
    elseif unit:match("^party%d") then
        which, id = "PARTY", tonumber(unit:match("(%d+)"))
    else
        return
    end
    -- El menu de Blizzard guarda "which" en el mismo desplegable que se inicializa:
    -- hay que pasarle ese marco (el primer argumento), no el que estaba abierto antes
    UIDropDownMenu_Initialize(menu, function(self)
        UnitPopup_ShowMenu(self or menu, which, unit, name, id)
    end, "MENU")
    ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end

local function OnEnter(self)
    if self.cell then
        self.cell.hl:Show()
        self.cell.hovered = true
        if self.unit then ReadArrow(self.cell, self.unit) end
        DrawArrow(self.cell)
    end
    local unit = self:GetAttribute("unit")
    if unit and UnitExists(unit) then
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetUnit(unit)
        GameTooltip:Show()
    end
end

local function OnLeave(self)
    if self.cell then
        self.cell.hl:Hide()
        self.cell.hovered = nil
        DrawArrow(self.cell)
    end
    GameTooltip:Hide()
end

-- Parte insegura de la preparacion de un boton (se puede hacer en combate)
local function InitButton(btn)
    if not btn or btn.fhInit then return end
    btn.fhInit = true
    buttons[#buttons + 1] = btn
    BuildCell(btn)
    btn.menu = ShowMenu
    ClickCastFrames = ClickCastFrames or {}
    ClickCastFrames[btn] = true -- para Clique u otros addons de clic para curar
    btn:HookScript("OnEnter", OnEnter)
    btn:HookScript("OnLeave", OnLeave)
    local w, h, p = Size(Mode() or preview or "r25")
    LayoutCell(btn, w, h, p)
    if not InCombatLockdown() then
        btn:RegisterForClicks("AnyUp")
        F.ApplyClicks(btn)
        btn:SetWidth(w); btn:SetHeight(h)
    else
        pending = true
    end
end

-- La parte segura corre dentro del juego al crear cada boton: tamaño y clics.
-- Los clics van escritos en el fragmento (se rearma al cambiarlos, fuera de combate).
local function InitSnippet()
    local lines = {
        "local header = self:GetParent()",
        "self:SetWidth(header:GetAttribute(\"fhw\") or 70)",
        "self:SetHeight(header:GetAttribute(\"fhh\") or 34)",
    }
    for _, kv in ipairs(F.ClickAttributes()) do
        lines[#lines + 1] = format("self:SetAttribute(%q, %q)", kv[1], kv[2])
    end
    lines[#lines + 1] = "header:CallMethod(\"FHInit\", self:GetName())"
    return table.concat(lines, "\n")
end

local function HeaderInit(header, b)
    local btn = (type(b) == "string" and _G[b]) or (type(b) == "table" and b) or nil
    if btn then InitButton(btn) end
end

local function CreateHeaders()
    if headers[1] or InCombatLockdown() then return end
    for i = 1, GROUPS do
        local hd = CreateFrame("Frame", "ForeverHUDRaidGroup" .. i, holder, "SecureGroupHeaderTemplate")
        hd.FHInit = HeaderInit
        hd.initialConfigFunction = function(a, b) HeaderInit(nil, b or a) end
        hd:SetAttribute("template", "SecureUnitButtonTemplate")
        hd:SetAttribute("templateType", "Button")
        hd:SetAttribute("initialConfigFunction", InitSnippet())
        hd:SetAttribute("showRaid", true)
        hd:SetAttribute("groupFilter", tostring(i))
        hd:SetAttribute("sortMethod", "INDEX")
        hd:SetAttribute("fhw", 70)
        hd:SetAttribute("fhh", 34)
        if i == 1 then
            hd:SetAttribute("showParty", DB().party and true or false)
            hd:SetAttribute("showPlayer", true)
        end
        headers[i] = hd
    end
end

-- Recorre los hijos de los encabezados (por si alguno no paso por FHInit)
local function ScanChildren()
    for _, hd in ipairs(headers) do
        local kids = { hd:GetChildren() }
        for _, k in ipairs(kids) do
            if not k.fhInit and k.GetAttribute and k:IsObjectType("Button") then InitButton(k) end
        end
    end
end

local function RebuildGUIDs()
    wipe(byGUID)
    for _, btn in ipairs(buttons) do
        if btn:IsVisible() and btn.guid then
            local t = byGUID[btn.guid]
            if not t then t = {}; byGUID[btn.guid] = t end
            t[#t + 1] = btn
        end
    end
end

local function FullUpdate(btn)
    local unit = btn.unit
    local c = btn.cell
    if not c or not unit or not UnitExists(unit) then return end
    ReadHealth(c, unit)
    if ReadPower(c, unit) then LayoutCell(btn, c.w, c.h, c.p) end
    ReadAura(c, unit)
    if DB().smart.cleanse then F.SmartCleanse(btn) end
    ReadHeal(c, unit)
    c.s.role = Role(unit)
    ReadState(c, unit)
    DrawAll(btn)
end

-- Cambio de integrantes: se detecta mirando el atributo "unit" de cada boton
local function SyncUnits()
    local changed = false
    for _, btn in ipairs(buttons) do
        if btn:IsVisible() then
            local unit = btn:GetAttribute("unit")
            local guid = unit and UnitGUID(unit)
            if unit ~= btn.unit or guid ~= btn.guid then
                btn.unit, btn.guid = unit, guid
                changed = true
                FullUpdate(btn)
            end
        elseif btn.guid then
            btn.guid, btn.unit = nil, nil
            changed = true
        end
    end
    if changed then RebuildGUIDs() end
end

local function ForGUIDOf(unit, fn)
    if not unit then return end
    local g = UnitGUID(unit)
    local t = g and byGUID[g]
    if not t then return end
    for _, btn in ipairs(t) do
        if btn.unit and btn.cell then fn(btn, btn.cell, btn.unit) end
    end
end

---------------------------------------------------------------------------
-- Marcos de grupo de Blizzard
---------------------------------------------------------------------------
local blizzHidden = false
local function BlizzParty(hide)
    if InCombatLockdown() then pending = true; return end
    if hide == blizzHidden then return end
    if not hiddenParent then
        hiddenParent = CreateFrame("Frame")
        hiddenParent:Hide()
    end
    for i = 1, MAX_PARTY_MEMBERS or 4 do
        local f = _G["PartyMemberFrame" .. i]
        if f then
            f:SetParent(hide and hiddenParent or UIParent)
            -- La mascota del grupo va pegada a su marco: le sigue
        end
    end
    blizzHidden = hide
end

---------------------------------------------------------------------------
-- Vista previa (marcos falsos, no seguros, para ver y ubicar la grilla)
---------------------------------------------------------------------------
local previewFrame
local previewButtons = {}
local FAKE_CLASSES = { "WARRIOR", "PALADIN", "PRIEST", "DRUID", "SHAMAN", "ROGUE", "MAGE", "WARLOCK",
    "HUNTER", "DEATHKNIGHT" }
local FAKE_NAMES = { "Thrall", "Jaina", "Uther", "Malfurion", "Rexxar", "Valeera", "Khadgar", "Guldan",
    "Sylvanas", "Darion", "Bolvar", "Tirion", "Velen", "Hamuul", "Nobundo", "Garona", "Medivh", "Wilfred",
    "Alleria", "Koltira", "Saurfang", "Turalyon", "Anduin", "Broll", "Drekthar", "Mathias", "Rhonin",
    "Kanrethad", "Nathanos", "Thassarian", "Varian", "Arthas", "Benedictus", "Fandral", "Aggra", "Shaw",
    "Modera", "Ritssyn", "Halduron", "Mograine" }
local FAKE_ROLE = { WARRIOR = "TANK", PALADIN = "HEALER", PRIEST = "HEALER", DRUID = "HEALER", SHAMAN = "HEALER",
    DEATHKNIGHT = "TANK" }

local function FakeUnit(i, total)
    local class = FAKE_CLASSES[(i - 1) % #FAKE_CLASSES + 1]
    if i == 1 then class = playerClass or class end
    local s = {}
    s.name = i == 1 and (UnitName("player") or "Vos") or FAKE_NAMES[(i - 1) % #FAKE_NAMES + 1]
    s.class = class
    s.hpMax = 22000 + (i * 1373) % 9000
    s.hp = s.hpMax
    if i % 3 == 0 then s.hp = floor(s.hpMax * (0.35 + (i % 5) * 0.12)) end
    if i == 7 then s.hp = floor(s.hpMax * 0.18) end
    s.dead = (i == 9 or i == 23)
    s.ghost = i == 23
    s.off = (i == 17)
    local mana = { PALADIN = 1, PRIEST = 1, DRUID = 1, SHAMAN = 1, MAGE = 1, WARLOCK = 1, HUNTER = 1 }
    if mana[class] then
        s.ptype, s.ptoken = 0, "MANA"
        s.pwMax = 18000 + (i * 911) % 8000
        s.pw = floor(s.pwMax * (0.25 + ((i * 37) % 70) / 100))
    elseif class == "WARRIOR" then
        s.ptype, s.ptoken, s.pwMax, s.pw = 1, "RAGE", 100, 40 + i % 50
    elseif class == "DEATHKNIGHT" then
        s.ptype, s.ptoken, s.pwMax, s.pw = 6, "RUNIC_POWER", 130, 60
    else
        s.ptype, s.ptoken, s.pwMax, s.pw = 3, "ENERGY", 100, 70 + i % 30
    end
    s.showPower = WantPower(s.ptype)
    s.aggro = (i == 2 or i == 12)
    s.target = (i == 4)
    s.oor = (i == 11 or i == 19 or i == 30 or i == 3)
    if s.oor then s.arrowA, s.distText = i * 0.9, (i == 3) and "35" or "40+" end
    s.raidIcon = (i == 2 and 8) or (i == 12 and 7) or nil
    s.role = FAKE_ROLE[class] or "DAMAGER"
    if class == "DRUID" and i % 2 == 0 then s.role = "DAMAGER" end
    -- Un par de debuffs de los que vos podes limpiar
    local dt
    if i == 5 or i == 14 or i == 26 then
        for _, t in ipairs({ "Magic", "Curse", "Poison", "Disease" }) do
            if myDispel[t] then dt = t; break end
        end
        dt = dt or "Magic"
    end
    if not s.dead and not s.off and s.hp < s.hpMax and i % 2 == 1 then
        s.heal = floor((s.hpMax - s.hp) * 0.6)
    end
    local defs = ClassAuraDefs()
    if defs and i % 4 ~= 0 and not s.dead and not s.off then
        s.ca = {}
        for k, d in ipairs(defs) do
            if (i + k) % 3 ~= 0 and #s.ca < MAX_CA then
                local _, _, icon = GetSpellInfo(d.id or d.name or "")
                s.ca[#s.ca + 1] = { icon = icon, dur = 15, exp = GetTime() + 4 + k * 2, harm = d.harm,
                    count = (d.id == 33763 or d.id == 41635) and 3 or nil }
            end
        end
    end
    if dt then
        s.dType = dt
        s.dIcon = (dt == "Magic" and "Interface\\Icons\\Spell_Shadow_ShadowWordPain")
            or (dt == "Curse" and "Interface\\Icons\\Spell_Shadow_CurseOfTounges")
            or (dt == "Poison" and "Interface\\Icons\\Ability_Rogue_DualWeild")
            or "Interface\\Icons\\Spell_Shadow_CallofBone"
        s.dDur, s.dExp, s.dCount = 20, GetTime() + 14, (i == 14) and 3 or 1
    end
    return s
end

local function PreviewCount(mode)
    return (mode == "party" and 5) or (mode == "r10" and 10) or (mode == "r25" and 25) or 40
end

local function ShowPreview()
    if not previewFrame then
        previewFrame = CreateFrame("Frame", nil, holder)
        previewFrame:SetAllPoints(holder)
        previewFrame:SetFrameLevel(holder:GetFrameLevel() + 10)
    end
    local mode = preview
    local db = DB()
    local w, h, p = Size(mode)
    local gap = db.gap
    local n = PreviewCount(mode)
    for i = 1, 40 do
        local b = previewButtons[i]
        if i <= n then
            if not b then
                b = CreateFrame("Button", nil, previewFrame)
                b:EnableMouse(false)
                BuildCell(b)
                previewButtons[i] = b
            end
            local c = b.cell
            c.s = FakeUnit(i, n)
            b:SetWidth(w); b:SetHeight(h)
            LayoutCell(b, w, h, p)
            -- Mismo orden que la grilla real
            local grp, idx = floor((i - 1) / 5), (i - 1) % 5
            local x, y
            if mode == "party" then
                if db.partyAs == "row" then x, y = idx * (w + gap), 0 else x, y = 0, -idx * (h + gap) end
            elseif db.groupsAs == "rows" then
                x, y = idx * (w + gap), -grp * (h + gap)
            else
                x, y = grp * (w + gap), -idx * (h + gap)
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", previewFrame, "TOPLEFT", x, y)
            DrawAll(b)
            b:Show()
        elseif b then
            b:Hide()
        end
    end
    previewFrame:Show()
end

local function HidePreview()
    if previewFrame then previewFrame:Hide() end
end

---------------------------------------------------------------------------
-- Acomodar la grilla (solo fuera de combate)
---------------------------------------------------------------------------
local function GroupsUsed(mode)
    if mode == "party" then return 1 end
    local used = (mode == "r10" and 2) or (mode == "r25" and 5) or GROUPS
    for i = 1, GetNumRaidMembers() do
        local _, _, sub = GetRaidRosterInfo(i)
        if sub and sub > used then used = sub end
    end
    return min(GROUPS, used)
end

local function Active()
    local db = DB()
    if not db.enabled then return false end
    local m = Mode()
    if not m then return false end
    if m == "party" and not db.party then return false end
    return true
end

Layout = function()
    if not holder then return end
    if InCombatLockdown() then pending = true; return end
    pending = false
    local db = DB()
    CreateHeaders()
    local mode = preview or Mode() or "r25"
    local w, h, p = Size(mode)
    local gap = db.gap
    local party = mode == "party"
    local rows = (party and db.partyAs == "row") or (not party and db.groupsAs == "rows")

    local snippet = InitSnippet()
    for i, hd in ipairs(headers) do
        if i == 1 then hd:SetAttribute("showParty", db.party and true or false) end
        hd:SetAttribute("initialConfigFunction", snippet)
        hd:SetAttribute("fhw", w)
        hd:SetAttribute("fhh", h)
        hd:ClearAllPoints()
        if rows then
            hd:SetAttribute("point", "LEFT")
            hd:SetAttribute("xOffset", gap)
            hd:SetAttribute("yOffset", 0)
            hd:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(i - 1) * (h + gap))
        else
            hd:SetAttribute("point", "TOP")
            hd:SetAttribute("xOffset", 0)
            hd:SetAttribute("yOffset", -gap)
            hd:SetPoint("TOPLEFT", holder, "TOPLEFT", (i - 1) * (w + gap), 0)
        end
    end
    -- Botones ya creados: tamaño nuevo (el encabezado los reacomoda al cambiar un atributo)
    ScanChildren()
    for _, btn in ipairs(buttons) do
        btn:SetWidth(w); btn:SetHeight(h)
        btn:RegisterForClicks("AnyUp")
        F.ApplyClicks(btn)
        LayoutCell(btn, w, h, p)
    end
    -- Mostrar u ocultar
    local on = db.enabled
    for _, hd in ipairs(headers) do
        if on then hd:Show() else hd:Hide() end
        -- Un atributo cualquiera fuerza al encabezado a volver a ubicar sus botones
        hd:SetAttribute("fhLayout", (hd:GetAttribute("fhLayout") or 0) + 1)
    end
    -- Tamaño del contenedor (para el recuadro del modo mover)
    -- (en grupo, una sola fila o columna de 5)
    local groups = party and 1 or GroupsUsed(mode)
    if rows then
        holder:SetWidth(5 * w + 4 * gap)
        holder:SetHeight(groups * h + (groups - 1) * gap)
    else
        holder:SetWidth(groups * w + (groups - 1) * gap)
        holder:SetHeight(5 * h + 4 * gap)
    end
    BlizzParty(db.enabled and db.party and db.hideBlizz)
    -- Refrescar todo
    for _, btn in ipairs(buttons) do btn.guid = nil end
    SyncUnits()
    if preview then ShowPreview() else HidePreview() end
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function UpdateDispel()
    wipe(myDispel)
    local t = DISPEL[playerClass or ""]
    if t then for k in pairs(t) do myDispel[k] = true end end
end

local HP_EVENTS = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true, UNIT_NAME_UPDATE = true }
local POWER_EVENTS = { UNIT_MANA = true, UNIT_RAGE = true, UNIT_ENERGY = true, UNIT_FOCUS = true,
    UNIT_RUNIC_POWER = true, UNIT_MAXMANA = true, UNIT_MAXRAGE = true, UNIT_MAXENERGY = true, UNIT_MAXFOCUS = true,
    UNIT_MAXRUNIC_POWER = true, UNIT_DISPLAYPOWER = true }

local lastRole = nil

function F:Create()
    local _, class = UnitClass("player")
    playerClass = class
    UpdateDispel()
    holder = CreateFrame("Frame", "ForeverHUDRaid", UIParent)
    holder:SetWidth(200)
    holder:SetHeight(100)
    holder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 24, -250)
    H:RegisterMover("raid", "Marcos de banda", holder, nil, { protected = true })
    H:ApplyMoverPosition("raid")

    local ev = CreateFrame("Frame")
    for e in pairs(HP_EVENTS) do ev:RegisterEvent(e) end
    for e in pairs(POWER_EVENTS) do ev:RegisterEvent(e) end
    for _, e in ipairs({ "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE", "RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED",
        "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
        "PARTY_MEMBER_ENABLE", "PARTY_MEMBER_DISABLE", "PLAYER_TALENT_UPDATE", "PARTY_LEADER_CHANGED",
        "PLAYER_ROLES_ASSIGNED", "UNIT_PORTRAIT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
        "PLAYER_REGEN_DISABLED", "LEARNED_SPELL_IN_TAB", "BAG_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e) -- alguno puede no existir en el cliente
    end
    ev:SetScript("OnEvent", function(_, event, unit)
        if HP_EVENTS[event] then
            ForGUIDOf(unit, function(btn, c, u) ReadHealth(c, u); ReadHeal(c, u); DrawHealth(c) end)
        elseif POWER_EVENTS[event] then
            ForGUIDOf(unit, function(btn, c, u)
                if ReadPower(c, u) then LayoutCell(btn, c.w, c.h, c.p); DrawAll(btn) else DrawPower(c) end
            end)
        elseif event == "UNIT_AURA" then
            ForGUIDOf(unit, function(btn, c, u)
                ReadAura(c, u); DrawAura(c); DrawState(c, btn)
                if DB().smart.cleanse then F.SmartCleanse(btn) end
            end)
        elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
            ForGUIDOf(unit, function(btn, c, u) ReadState(c, u); DrawState(c, btn) end)
        elseif event == "PARTY_MEMBER_ENABLE" or event == "PARTY_MEMBER_DISABLE" or event == "UNIT_PORTRAIT_UPDATE" then
            if unit then ForGUIDOf(unit, function(btn) FullUpdate(btn) end) end
        elseif event == "PLAYER_REGEN_DISABLED" then
            -- Justo antes del combate todavia se pueden cambiar los botones: el clic
            -- izquierdo que limpiaba vuelve a lo normal
            for _, btn in ipairs(buttons) do
                if btn.fhCleanse then btn.fhCleanse = nil; F.ApplyClicks(btn) end
            end
        elseif event == "BAG_UPDATE" then
            -- Si conseguis (o sacas) la Navaja o los Cables, se rearman los clics
            if DB().smart.item and (RezItem() or false) ~= (F.lastRezItem or false) then
                F.lastRezItem = RezItem()
                smartCache = nil
                if InCombatLockdown() then pending = true else Layout() end
            end
        elseif event == "LEARNED_SPELL_IN_TAB" then
            if InCombatLockdown() then pending = true else F:Refresh() end
        elseif event == "PLAYER_REGEN_ENABLED" then
            if pending then smartCache = nil; Layout() end
            for _, btn in ipairs(buttons) do if btn.unit and DB().smart.cleanse then F.SmartCleanse(btn) end end
        elseif event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
            local r = MyRole()
            if r ~= lastRole then lastRole = r; Layout() end
        elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            F.lastMode = F.lastMode or "none"
            local m = Mode() or "none"
            -- El tamaño cambia al pasar de grupo a banda o de 10 a 25
            if m ~= F.lastMode then F.lastMode = m; Layout() else ScanChildren() end
            H:After(0.1, SyncUnits)
            for _, btn in ipairs(buttons) do if btn.unit then btn.guid = nil end end
        else
            -- Objetivo, marcas, roles, lider: cosas de todos
            for _, btn in ipairs(buttons) do
                if btn.unit and btn.cell and btn:IsVisible() then
                    if event == "PLAYER_ROLES_ASSIGNED" then btn.cell.s.role = Role(btn.unit) end
                    ReadState(btn.cell, btn.unit)
                    DrawState(btn.cell, btn)
                end
            end
        end
    end)

    -- Curaciones entrantes
    if HealComm then
        local function Upd(guid)
            local t = guid and byGUID[guid]
            if not t then return end
            for _, btn in ipairs(t) do
                if btn.unit and btn.cell then ReadHeal(btn.cell, btn.unit); DrawHeal(btn.cell) end
            end
        end
        local function OnHeal(_, _, _, _, _, ...)
            for i = 1, select("#", ...) do Upd((select(i, ...))) end
        end
        for _, e in ipairs({ "HealComm_HealStarted", "HealComm_HealUpdated", "HealComm_HealDelayed",
            "HealComm_HealStopped" }) do
            HealComm.RegisterCallback(F, e, OnHeal)
        end
        HealComm.RegisterCallback(F, "HealComm_ModifierChanged", function(_, guid) Upd(guid) end)
        HealComm.RegisterCallback(F, "HealComm_GUIDDisappeared", function(_, guid) Upd(guid) end)
    end

    -- Integrantes nuevos, rango y amenaza se repasan seguido
    local acc, accScan, accArrow, accMap = 0, 0, 0, 0
    local pulse = 0
    ev:SetScript("OnUpdate", function(_, el)
        -- El marco de aggro late (entre 50% y 100%)
        pulse = pulse + el
        local pa = 0.75 + 0.25 * math.sin(pulse * 6)
        for _, btn in ipairs(buttons) do
            local c = btn.cell
            if c and c.glow:IsShown() then c.glow:SetAlpha(pa) end
        end
        for _, b in ipairs(previewButtons) do
            if b.cell and b.cell.glow:IsShown() then b.cell.glow:SetAlpha(pa) end
        end
        acc = acc + el
        accScan = accScan + el
        accArrow = accArrow + el
        accMap = accMap + el
        -- Flechas: cada 0,1 s, solo las que se ven (y el mapa en tu zona si el mapa del mundo esta cerrado)
        if accArrow >= 0.1 and DB().arrow ~= "never" then
            accArrow = 0
            if accMap > 3 then
                accMap = 0
                if not (WorldMapFrame and WorldMapFrame:IsShown()) then SetMapToCurrentZone() end
            end
            local mode = DB().arrow
            for _, btn in ipairs(buttons) do
                local c = btn.cell
                if btn.unit and c and btn:IsVisible() and (mode == "always" or c.s.oor or c.hovered) then
                    ReadArrow(c, btn.unit)
                    DrawArrow(c)
                elseif c and c.arrow:IsShown() then
                    DrawArrow(c)
                end
            end
        end
        if acc < 0.2 then return end
        acc = 0
        if accScan > 2 then
            accScan = 0
            if not InCombatLockdown() then ScanChildren() end
        end
        SyncUnits()
        if DB().timers then
            for _, btn in ipairs(buttons) do if btn.cell and btn:IsVisible() then TickTimers(btn.cell) end end
            for _, b in ipairs(previewButtons) do if b.cell and b:IsVisible() then TickTimers(b.cell) end end
        end
        for _, btn in ipairs(buttons) do
            local c = btn.cell
            if btn.unit and c and btn:IsVisible() then
                local s = c.s
                local oor, aggro, tgt = s.oor, s.aggro, s.target
                ReadState(c, btn.unit)
                if s.oor ~= oor or s.aggro ~= aggro or s.target ~= tgt then DrawState(c, btn); DrawArrow(c) end
                -- La spec de los demas llega despues (inspeccion o canal del addon)
                if not s.role then
                    s.role = Role(btn.unit)
                    if s.role then DrawState(c, btn) end
                end
            end
        end
    end)

    -- Si se juega con /reload en combate, los encabezados se crean al salir
    if InCombatLockdown() then pending = true else Layout() end
    lastRole = MyRole()
end

function F:Refresh()
    if not holder then return end
    smartCache = nil
    UpdateDispel()
    Layout()
    for _, btn in ipairs(buttons) do
        if btn.unit and btn.cell then FullUpdate(btn) end
    end
end

function F:SetPreview(mode)
    preview = mode
    if InCombatLockdown() then
        if mode then ShowPreview() else HidePreview() end
        return
    end
    Layout()
end

-- En el modo mover, sin grupo, se ve una banda de prueba para ubicarla
function F:OnMoveMode(on)
    if on and not Mode() and not preview then
        F.moverPreview = true
        F:SetPreview("r25")
    elseif not on and F.moverPreview then
        F.moverPreview = nil
        F:SetPreview(nil)
    end
end

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
local function Cmd(arg)
    arg = arg or ""
    local a, b = arg:match("^(%S*)%s*(.-)$")
    if a == "prueba" or a == "test" then
        local m = (b == "5" and "party") or (b == "10" and "r10") or (b == "40" and "r40") or (b == "25" and "r25")
        if not m and preview then
            F.moverPreview = nil
            F:SetPreview(nil)
            H:Print("vista previa de los marcos de banda cerrada.")
            return
        end
        m = m or "r25"
        F.moverPreview = nil
        F:SetPreview(m)
        H:Print("vista previa: " .. MODE_NAMES[m] .. ". |cff999999/fhud banda prueba|r otra vez la cierra.")
    elseif a == "on" or a == "off" or a == "" then
        local db = DB()
        if a == "on" then db.enabled = true elseif a == "off" then db.enabled = false else db.enabled = not db.enabled end
        F:Refresh()
        H:Print("marcos de grupo y banda " .. (db.enabled and "|cff40ff40activados|r" or "|cffff4040desactivados|r") ..
            (InCombatLockdown() and " (se aplica al salir de combate)" or ""))
        if H.Config then H.Config:RefreshAll() end
    else
        H:Print("uso: /fhud banda [on|off] o /fhud banda prueba [5|10|25|40]")
    end
end
H.commands["banda"] = Cmd
H.commands["raid"] = Cmd
H.commandHelp[#H.commandHelp + 1] = "  /fhud banda          - marcos de grupo y banda (on|off; prueba 5|10|25|40: vista previa)"

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local BuildClicks

local function AuraTip()
    local defs = ClassAuraDefs()
    if not defs or #defs == 0 then return "No hay auras con «En los marcos de banda» en tu lista (Mi personaje > Auras: qué vigilar)." end
    local t = {}
    for _, d in ipairs(defs) do
        local n = d.name or GetSpellInfo(d.id)
        if n then t[#t + 1] = n .. (d.any and " (de cualquiera)" or "") end
    end
    return "Arriba a la derecha de cada integrante, con su tiempo: " .. table.concat(t, ", ") ..
        ". Las que impiden volver a lanzar algo llevan borde rojo. Se eligen en Mi personaje > Auras: qué vigilar (\"En los marcos de banda\")."
end

-- Hechizos de tu libro, por pestaña: { { name = "Sagrado", spells = { {id, name, icon} } } }
local function SpellBook()
    local tabs = {}
    local book = BOOKTYPE_SPELL or "spell"
    for t = 1, (GetNumSpellTabs and GetNumSpellTabs() or 0) do
        local tname, _, offset, num = GetSpellTabInfo(t)
        local list, seen = {}, {}
        for i = offset + 1, offset + num do
            local sname = GetSpellName(i, book)
            local passive = IsPassiveSpell and IsPassiveSpell(i, book)
            -- Todos los no pasivos: Disipar magia, por ejemplo, el juego no lo marca como "de ayuda"
            if sname and not passive then
                local link = GetSpellLink(i, book)
                local id = link and tonumber(link:match("spell:(%d+)"))
                -- Por ID si el juego lo da (anda en cualquier idioma); si no, por nombre
                local value = id and ("spell:" .. id) or ("name:" .. sname)
                -- El ultimo rango es el mas alto
                if seen[sname] then list[seen[sname]].value = value
                else
                    list[#list + 1] = { value = value, name = sname, icon = GetSpellTexture(i, book) }
                    seen[sname] = #list
                end
            end
        end
        if #list > 0 then tabs[#tabs + 1] = { name = tname, spells = list } end
    end
    return tabs
end

local function ActionText(v)
    if not v then return "|cff999999(apuntar o menú)|r" end
    if v == "target" then return "Apuntar" end
    if v == "menu" then return "Menú" end
    if v == "none" then return "Nada" end
    if v == "smart" then return "Apuntar" end
    if v == "rezitem" then
        local _, _, _, _, _, _, _, _, _, icon = GetItemInfo(RezItem() or 40772)
        return (icon and ("|T" .. icon .. ":14|t ") or "") .. "Navaja / Cables"
    end
    if v == "auto" then return "Automático (40 m)" end
    local name = SpellOf(v)
    if not name then return "?" end
    local _, _, icon = GetSpellInfo(name)
    if icon then return "|T" .. icon .. ":14|t " .. name end
    return name .. " |cffff4040(no lo conocés)|r"
end

-- Para comparar nombres: minusculas, sin tildes y sin espacios de mas
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n" }
local function Norm(t)
    t = (t or ""):gsub("[\195][\128-\191]", function(ch) return ACCENTS[ch] or ch end)
    return (t:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- Ventanita para escribir el nombre de un hechizo
local function AskName(fn)
    StaticPopupDialogs["FOREVERHUD_SPELLNAME"] = StaticPopupDialogs["FOREVERHUD_SPELLNAME"] or {
        text = "Nombre del hechizo (como figura en tu libro):",
        button1 = ACCEPT or "Aceptar", button2 = CANCEL or "Cancelar",
        hasEditBox = 1, maxLetters = 60, timeout = 0, whileDead = 1, hideOnEscape = 1,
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
    StaticPopup_Show("FOREVERHUD_SPELLNAME", nil, nil, fn)
end

-- Desplegable de hechizos: opciones fijas, el libro por pestaña y "Escribir el nombre..."
local ddCount = 0
local function SpellDropdown(p, x, y, label, width, fixed, get, set)
    ddCount = ddCount + 1
    local t = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    t:SetText(label)
    local dd = CreateFrame("Frame", "ForeverHUDSpellDD" .. ddCount, p, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", p, "TOPLEFT", x - 16, y - 12)
    UIDropDownMenu_SetWidth(dd, width or 110)
    local function Set(v)
        CloseDropDownMenus()
        set(v)
        dd.Refresh()
    end
    UIDropDownMenu_Initialize(dd, function(_, level)
        level = level or 1
        local cur = get()
        local curName = SpellOf(cur)
        if level == 1 then
            for _, o in ipairs(fixed) do
                local info = UIDropDownMenu_CreateInfo()
                info.text, info.arg1 = o[1], o[2]
                info.checked = cur == o[2] or nil
                info.func = function(_, v) Set(v) end
                UIDropDownMenu_AddButton(info, 1)
            end
            dd.tabs = SpellBook()
            for i, tab in ipairs(dd.tabs) do
                local info = UIDropDownMenu_CreateInfo()
                info.text = tab.name
                info.hasArrow = true
                info.notCheckable = true
                info.value = i
                UIDropDownMenu_AddButton(info, 1)
            end
            local info = UIDropDownMenu_CreateInfo()
            info.text = "|cffe6c34cEscribir el nombre...|r"
            info.notCheckable = true
            info.func = function()
                CloseDropDownMenus()
                AskName(function(name)
                    -- Se busca en tu libro sin importar mayusculas, tildes ni espacios de mas,
                    -- y se guarda con el nombre exacto del libro (o por ID)
                    local want = Norm(name)
                    for _, tab in ipairs(SpellBook()) do
                        for _, sp in ipairs(tab.spells) do
                            if Norm(sp.name) == want then Set(sp.value); return end
                        end
                    end
                    -- Puede no estar en el libro (por ejemplo, un hechizo de mascota)
                    local link = GetSpellLink and GetSpellLink(name)
                    local id = link and tonumber(link:match("spell:(%d+)"))
                    if id then Set("spell:" .. id); return end
                    Set("name:" .. name)
                    H:Print("|cffffd040\"" .. name .. "\" no está en tu libro de hechizos con ese nombre:|r " ..
                        "se guarda igual, pero revisá cómo se escribe (por ejemplo, \"Secretos del oficio\").")
                end)
            end
            UIDropDownMenu_AddButton(info, 1)
        else
            local tab = dd.tabs and dd.tabs[UIDROPDOWNMENU_MENU_VALUE]
            if not tab then return end
            for _, sp in ipairs(tab.spells) do
                local info = UIDropDownMenu_CreateInfo()
                info.text = sp.name
                info.icon = sp.icon
                info.arg1 = sp.value
                info.checked = (curName == sp.name) or nil
                info.func = function(_, v) Set(v) end
                UIDropDownMenu_AddButton(info, 2)
            end
        end
    end)
    dd.Refresh = function() UIDropDownMenu_SetText(dd, ActionText(get())) end
    p.widgets[#p.widgets + 1] = dd
    return dd
end

local CLICK_FIXED = { { "Apuntar", "target" }, { "Menú", "menu" }, { "Nada", "none" },
    { "Resucitar con Navaja gnómica o Cables", "rezitem" } }
local function ClickDropdown(C, p, x, y, key, label, onSet)
    return SpellDropdown(p, x, y, label, 110, CLICK_FIXED,
        function() return DB().clicks[key] end,
        function(v) DB().clicks[key] = v; onSet() end)
end

function BuildClicks(C, p)
    local function Changed()
        if InCombatLockdown() then H:Print("los clics se aplican al salir de combate.") end
        F:Refresh()
    end
    local y = 0
    C:Header(p, 0, y, "Clic para curar")
    y = y - 22
    C:Text(p, 0, y, "|cff999999Qué hace cada clic sobre los marcos de grupo y banda. Los hechizos salen de tu " ..
        "libro (el rango más alto) y se lanzan sobre ese jugador. Solo se cambian fuera de combate.|r")
    y = y - 34
    local dds = {}
    for r, m in ipairs(MODS) do
        for b = 1, 3 do
            local label = (m == "" and "Clic " or (MOD_NAMES[m] .. " + ")) .. BTN_NAMES[b]
            dds[#dds + 1] = ClickDropdown(C, p, (b - 1) * 150 + 4, y, m .. b, label, Changed)
        end
        y = y - 40
    end
    for b = 4, 5 do
        dds[#dds + 1] = ClickDropdown(C, p, (b - 4) * 150 + 4, y, tostring(b), "Clic " .. BTN_NAMES[b], Changed)
    end
    y = y - 44
    C:Button(p, 0, y, 170, "Sugeridos para tu clase", function()
        local pre = CLICK_PRESETS[playerClass or ""]
        if not pre then H:Print("no hay clics sugeridos para tu clase.") return end
        local n = 0
        for k, id in pairs(pre) do
            local name = GetSpellInfo(id)
            -- GetSpellInfo por nombre solo devuelve algo si el hechizo esta en tu libro
            if name and GetSpellInfo(name) then DB().clicks[k] = "spell:" .. id; n = n + 1 end
        end
        H:Print(n .. " clics cargados. Clic izquierdo sigue apuntando y el derecho abre el menú.")
        for _, dd in ipairs(dds) do dd.Refresh() end
        Changed()
    end, "Shift, Ctrl y Alt con las curaciones, escudos y disipaciones de tu clase (los que conocés). " ..
        "No toca el clic izquierdo ni el derecho solos.")
    C:Button(p, 190, y, 130, "Borrar todo", function()
        DB().clicks = { ["1"] = "target", ["2"] = "menu" }
        for _, dd in ipairs(dds) do dd.Refresh() end
        Changed()
    end, "Vuelve a: clic izquierdo apunta, derecho abre el menú.")
    y = y - 30
    C:Text(p, 0, y, "|cff999999Con Clique también andan: ForeverHUD le avisa cuáles son sus marcos.|r")
    y = y - 22
    C:Header(p, 0, y, "Clic inteligente (automático, en todos los clics)")
    y = y - 22
    local function SmartSet(k) return function(v) DB().smart[k] = v; Changed() end end
    C:Check(p, 0, y, "Resucitar", function() return DB().smart.rez end, SmartSet("rez"),
        "Fuera de combate, cualquier clic sobre un muerto (también el izquierdo, que además lo apunta) " ..
        "lanza tu resurrección.")
    C:Check(p, 120, y, "Limpiar", function() return DB().smart.cleanse end, SmartSet("cleanse"),
        "Fuera de combate, el clic izquierdo sobre alguien con un debuff que podés quitar lanza tu " ..
        "disipación (Disipar magia, Limpiar, Limpiar espíritu, Remover maldición...). En combate el " ..
        "juego no deja cambiar el clic: ahí usá un clic con tu disipación.")
    C:Check(p, 230, y, "Resucitar en combate", function() return DB().smart.brez end, SmartSet("brez"),
        "En combate, los clics con hechizo sobre un muerto lanzan Renacer (druida) o Reanimar aliado " ..
        "(caballero de la muerte). El clic izquierdo solo no, para no gastarlo sin querer.")
    C:Check(p, 390, y, "Navaja", function() return DB().smart.item end, SmartSet("item"),
        "Si tenés la Navaja del ejército gnómico o los Cables de arranque goblin (ingeniería), resucita " ..
        "con eso donde tu clase no tiene resurrección: fuera de combate con cualquier clic y en combate " ..
        "con los clics con hechizo. También se puede poner en un clic: \"Resucitar con Navaja gnómica o Cables\".")
    y = y - 22
    C:Button(p, 0, y, 60, "Ver", function()
        local sc = Smart()
        local t = {}
        for k, v in pairs(sc.cleanse) do t[#t + 1] = k .. ": " .. v end
        local item = sc.itemId and (GetItemInfo(sc.itemId) or sc.item) or "no"
        H:Print("clic inteligente: resucitar " .. (sc.rez or "no") .. ", en combate " .. (sc.brez or "no") ..
            ", objeto " .. item .. ", limpiar " .. (#t > 0 and table.concat(t, ", ") or "no"))
    end, "Muestra en el chat qué hechizos y objetos usa.")
    y = y - 22
    C:Header(p, 0, y, "Alcance y flecha")
    y = y - 26
    SpellDropdown(p, 4, y, "Fuera de rango según", 160, { { "Automático (40 m)", "auto" } },
        function() return DB().rangeSpell end, function(v) DB().rangeSpell = v; F:Refresh() end)
    C:Text(p, 220, y - 4, "|cff999999El marco se atenúa (y la flecha se pone roja) cuando ese hechizo no " ..
        "llega. Elegí tu curación o, si no curás, uno que se lance sobre aliados (por ejemplo Secretos del " ..
        "oficio, 20 m).|r", 236)
    y = y - 50
    C:Dropdown(p, 20, y, "Flecha hacia el jugador", 160, {
        { text = "Fuera de rango o con el mouse", value = "auto" }, { text = "Siempre", value = "always" },
        { text = "Nunca", value = "never" },
    }, function() return DB().arrow end, function(v) DB().arrow = v; F:Refresh() end)
    C:Check(p, 220, y - 12, "Metros al lado de la flecha", function() return DB().distance end,
        function(v) DB().distance = v; F:Refresh() end,
        "Distancia aproximada (por ejemplo 35, o 40+ si está más lejos), medida con el alcance de " ..
        "hechizos y objetos. La flecha se ve donde el juego da la posición del grupo (no en algunas instancias).")
end

function F:ConfigPages()
    local function Pct(v) return floor(v * 100 + 0.5) .. "%" end
    return { { key = "raidframes", title = "Banda", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local editMode = Mode() or "party"
        local sizeSliders = {}
        local y = 0
        C:Header(p, 0, y, "Marcos de grupo y banda")
        y = y - 24
        C:Check(p, 0, y, "Usar los marcos de ForeverHUD", function() return db().enabled end, Set("enabled"),
            "Grilla con un grupo por columna, del color de cada clase, con la vida, " ..
            "el maná, aggro, rango y los debuffs que vos podés limpiar. Clic izquierdo: apuntar; derecho: menú.")
        C:Check(p, 260, y, "También en grupo (5)", function() return db().party end, Set("party"))
        y = y - 24
        C:Check(p, 0, y, "Ocultar los marcos de grupo de Blizzard", function() return db().hideBlizz end,
            Set("hideBlizz"), "Solo mientras se usan los de ForeverHUD en grupo.")
        y = y - 30
        C:Header(p, 0, y, "Tamaño")
        y = y - 24
        local modeDD = C:Dropdown(p, 20, y, "Tamaño de", 120, {
            { text = MODE_NAMES.party, value = "party" }, { text = MODE_NAMES.r10, value = "r10" },
            { text = MODE_NAMES.r25, value = "r25" }, { text = MODE_NAMES.r40, value = "r40" },
        }, function() return editMode end, function(v)
            editMode = v
            for _, sl in ipairs(sizeSliders) do sl:Refresh() end
            if preview then F:SetPreview(v) end
        end)
        local nowText = C:Text(p, 200, y - 2, "", 260)
        C:Button(p, 200, y - 16, 120, "Vista previa", function()
            if preview == editMode then F:SetPreview(nil) else F.moverPreview = nil; F:SetPreview(editMode) end
        end, "Muestra una grilla de prueba del tamaño elegido, para verla y ubicarla con el modo mover. " ..
            "Otro clic la cierra. También: /fhud banda prueba 5|10|25|40.")
        -- Al abrir la pagina se edita el tamaño que estas viendo
        p.onShow = function()
            local m = Mode()
            if m and not preview then editMode = m end
            nowText:SetText("|cff999999Ahora estás en: |r" .. (m and MODE_NAMES[m] or "sin grupo"))
            if modeDD.Refresh then modeDD.Refresh() end
            for _, sl in ipairs(sizeSliders) do sl:Refresh() end
        end
        y = y - 48
        local function SizeSet(k) return function(v) db().sizes[editMode][k] = v; F:Refresh() end end
        sizeSliders[1] = C:Slider(p, 0, y, "Ancho", 40, 200, 1, function() return db().sizes[editMode].w end, SizeSet("w"), nil, 150)
        sizeSliders[2] = C:Slider(p, 170, y, "Alto", 20, 80, 1, function() return db().sizes[editMode].h end, SizeSet("h"), nil, 150)
        sizeSliders[3] = C:Slider(p, 340, y, "Barra de maná", 2, 16, 1, function() return db().sizes[editMode].p end,
            SizeSet("p"), nil, 120, "Alto de la barra de recurso. Desde 7 se ven los números.")
        y = y - 44
        C:Check(p, 0, y, "Más grande si sos sanador", function() return db().healerBig end, Set("healerBig"),
            "Según tu spec (el árbol con más puntos): sacerdote Disciplina o Sagrado, paladín Sagrado, " ..
            "chamán y druida Restauración. Cambia solo al cambiar de spec (fuera de combate).")
        C:Slider(p, 260, y + 6, "Escala", 1, 1.5, 0.05, function() return db().healerScale end, Set("healerScale"),
            Pct, 150)
        y = y - 40
        C:Header(p, 0, y, "Orden")
        y = y - 24
        C:Dropdown(p, 20, y, "En banda", 150, {
            { text = "Un grupo por columna", value = "columns" }, { text = "Un grupo por fila", value = "rows" },
        }, function() return db().groupsAs end, Set("groupsAs"))
        C:Dropdown(p, 260, y, "En grupo", 150, {
            { text = "En columna", value = "column" }, { text = "En fila", value = "row" },
        }, function() return db().partyAs end, Set("partyAs"))
        y = y - 46
        C:Dropdown(p, 20, y, "Barra de recurso", 150, {
            { text = "Solo maná", value = "mana" }, { text = "Todos los recursos", value = "all" },
            { text = "Ninguna", value = "none" },
        }, function() return db().power end, Set("power"))
        C:Check(p, 260, y - 12, "Números sobre la barra de maná", function() return db().powerText end, Set("powerText"),
            "En grupo, valor y % (8,2k 82%); en banda, solo el %.")
        y = y - 50
        C:Text(p, 0, y, "|cff999999Textos, colores e íconos: Grupo y banda > Estilo de los marcos. Clics, rango y flecha: " ..
            "Grupo y banda > Curar con clics. En combate el juego no deja cambiar tamaños: se aplican al salir.|r")
    end }, { key = "raidstyle", title = "Banda: estilo", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Textos")
        y = y - 26
        C:Dropdown(p, 20, y, "Nombre y vida", 150, {
            { text = "A la izquierda", value = "left" }, { text = "Centrados", value = "center" },
        }, function() return db().nameAlign end, Set("nameAlign"))
        C:Dropdown(p, 260, y, "Vida", 150, {
            { text = "Lo que le falta (-3,2k)", value = "missing" }, { text = "Porcentaje", value = "pct" },
            { text = "Valor", value = "value" }, { text = "Actual / máxima (13000/15000)", value = "current" },
            { text = "Nada", value = "none" },
        }, function() return db().hpText end, Set("hpText"))
        y = y - 48
        C:Slider(p, 0, y, "Letra del nombre", 0.6, 1.6, 0.05, function() return db().nameScale end, Set("nameScale"),
            Pct, 200, "Tamaño de la letra del nombre (100% = el que va con el tamaño del marco).")
        C:Slider(p, 240, y, "Letra de la vida", 0.6, 1.6, 0.05, function() return db().hpScale end, Set("hpScale"),
            Pct, 200)
        y = y - 44
        C:Check(p, 0, y, ">> Nombre << con aggro", function() return db().aggroText end, Set("aggroText"),
            "Como el texto de aggro de VuhDo.")
        C:Check(p, 260, y, "Números de tiempo en los íconos", function() return db().timers end, Set("timers"),
            "Segundos que le quedan a cada debuff y a cada aura de tu clase, en grande sobre el ícono " ..
            "(en rojo los últimos 3).")
        y = y - 30
        C:Header(p, 0, y, "Colores")
        y = y - 24
        C:Check(p, 0, y, "Vida del color de la clase", function() return db().classColor end, Set("classColor"),
            "Apagado: barra verde oscuro y el nombre del color de la clase.")
        C:Check(p, 260, y, "Borde rojo con aggro", function() return db().aggro end, Set("aggro"))
        y = y - 24
        C:Check(p, 0, y, "Debuffs que podés limpiar", function() return db().dispel end, Set("dispel"),
            "Ícono del debuff y borde del color del tipo (magia azul, maldición violeta, veneno verde, " ..
            "enfermedad marrón). Automático: los que tu clase puede quitar o, si no quita ninguno " ..
            "(pícaro, guerrero...), todos.")
        C:Check(p, 260, y, "Fondo del color del debuff", function() return db().dispelBg end, Set("dispelBg"),
            "La parte vacía de la barra de vida toma el color del debuff, como en VuhDo.")
        y = y - 26
        C:Dropdown(p, 20, y, "Qué debuffs mostrar", 150, {
            { text = "Automático", value = "auto" }, { text = "Los que podés limpiar", value = "mine" },
            { text = "Todos (magia, maldición, veneno, enfermedad)", value = "all" },
        }, function() return db().dispelShow end, Set("dispelShow"))
        C:Check(p, 260, y - 12, "Nombre del color del debuff", function() return db().dispelName end, Set("dispelName"))
        y = y - 22
        y = y - 30
        C:Header(p, 0, y, "Íconos y avisos")
        y = y - 26
        C:Dropdown(p, 20, y, "Ícono de rol", 150, {
            { text = "Tanques y sanadores", value = "noDps" }, { text = "Todos", value = "all" },
            { text = "Ninguno", value = "none" },
        }, function() return db().role end, Set("role"))
        C:Check(p, 260, y - 12, "Marcas de banda", function() return db().raidIcon end, Set("raidIcon"))
        y = y - 48
        C:Check(p, 0, y, "Curaciones entrantes", function() return db().heals end, Set("heals"),
            "Franja verde clara a continuación de la vida con lo que le van a curar en los próximos 3 s " ..
            "(tus curaciones y las de los demás que usen un addon con LibHealComm, como Grid, VuhDo o ForeverHUD).")
        C:Check(p, 260, y, "Auras de tu clase", function() return db().classAuras end, Set("classAuras"),
            AuraTip())
        y = y - 24
        C:Check(p, 0, y, "Atenuar fuera de rango", function() return db().range end, Set("range"),
            "El rango se elige en Grupo y banda > Curar con clics (40 m o el de un hechizo tuyo).")
    end }, { key = "clicks", title = "Clics y alcance", build = BuildClicks } }
end
