-- ForeverHUD - UI\Gear.lua
-- Nivel de objeto y GearScore (calculo propio con la formula clasica de
-- 3.3.5a), en tu panel de personaje (C) y en la ventana de inspeccionar:
-- numero de nivel sobre cada objeto, borde del color de la calidad,
-- promedio y GearScore abajo, y aviso en rojo de lo que falta
-- (encantamientos, gemas y hebilla). Tambien consulta el equipo de otros
-- jugadores (de a uno, con pausa) para mostrarlo en el tooltip.

local H = ForeverHUD
local F = {}
H:RegisterFeature("gear", F)
H.Gear = F

local floor, format, max, min = math.floor, string.format, math.max, math.min

H.defaults.gear = {
    share = true,          -- compartir tu GearScore y spec con el grupo (y recibir el de los demas)
    panel = true,          -- nivel de objeto en tu panel de personaje
    inspect = true,        -- tambien al inspeccionar
    border = true,         -- borde del color de la calidad
    itemGS = true,         -- GearScore de cada objeto, arriba del ícono (v1.30.0)
    missing = true,        -- avisos de encantamientos, gemas y hebilla
    missingMaxOnly = true, -- solo en nivel 80
    summary = true,        -- promedio y GearScore abajo del panel
}

local function DB() return H.db.gear end

local CACHE_TIME = 600     -- segundos que se guarda el equipo de otro jugador
local COMM = "FHUD1"       -- prefijo de los mensajes entre jugadores con ForeverHUD
local INSPECT_GAP = 1.5    -- pausa minima entre consultas al servidor

---------------------------------------------------------------------------
-- Ranuras
---------------------------------------------------------------------------
local SLOTS = {
    { 1, "Head", "Cabeza" }, { 2, "Neck", "Cuello" }, { 3, "Shoulder", "Hombros" },
    { 15, "Back", "Espalda" }, { 5, "Chest", "Pecho" }, { 4, "Shirt", "Camisa" },
    { 19, "Tabard", "Tabardo" }, { 9, "Wrist", "Muñecas" }, { 10, "Hands", "Manos" },
    { 6, "Waist", "Cintura" }, { 7, "Legs", "Piernas" }, { 8, "Feet", "Pies" },
    { 11, "Finger0", "Anillo 1" }, { 12, "Finger1", "Anillo 2" },
    { 13, "Trinket0", "Abalorio 1" }, { 14, "Trinket1", "Abalorio 2" },
    { 16, "MainHand", "Mano derecha" }, { 17, "SecondaryHand", "Mano izquierda" },
    { 18, "Ranged", "A distancia" },
}
local SLOT_NAME = {}
for _, s in ipairs(SLOTS) do SLOT_NAME[s[1]] = s[3] end
F.SLOTS, F.SLOT_NAME = SLOTS, SLOT_NAME

---------------------------------------------------------------------------
-- GearScore: formula clasica de 3.3.5a
---------------------------------------------------------------------------
local SLOT_MOD = {
    INVTYPE_RELIC = 0.3164, INVTYPE_TRINKET = 0.5625, INVTYPE_2HWEAPON = 2.0,
    INVTYPE_WEAPONMAINHAND = 1.0, INVTYPE_WEAPONOFFHAND = 1.0, INVTYPE_RANGED = 0.3164,
    INVTYPE_THROWN = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_SHIELD = 1.0,
    INVTYPE_WEAPON = 1.0, INVTYPE_HOLDABLE = 1.0, INVTYPE_HEAD = 1.0, INVTYPE_NECK = 0.5625,
    INVTYPE_SHOULDER = 0.75, INVTYPE_CHEST = 1.0, INVTYPE_ROBE = 1.0, INVTYPE_WAIST = 0.75,
    INVTYPE_LEGS = 1.0, INVTYPE_FEET = 0.75, INVTYPE_WRIST = 0.5625, INVTYPE_HAND = 0.75,
    INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625, INVTYPE_BODY = 0,
}
-- { A, B } por calidad: nivel de objeto mayor a 120 (A) o menor (B)
local FORM_A = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73.0, 1.0 } }
local FORM_B = { [4] = { 26.0, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8.0, 2.0 }, [1] = { 0.0, 2.25 } }
local GS_SCALE = 1.8618

-- Devuelve: puntaje, nivel de objeto, calidad, tipo de ranura (nil si el
-- objeto todavia no esta en la cache del cliente)
function F.ItemScore(link)
    if not link then return nil end
    local _, _, q, ilvl, _, _, _, _, loc = GetItemInfo(link)
    if not q then return nil end
    local mod = SLOT_MOD[loc]
    if not mod then return 0, ilvl, q, loc end
    local rar, lvl, qs = q, ilvl, 1
    if rar == 5 then qs, rar = 1.3, 4
    elseif rar <= 1 then qs, rar = 0.005, 2
    elseif rar == 7 then rar, lvl = 3, 187.05 end -- reliquia (BoA)
    local f = (lvl > 120 and FORM_A or FORM_B)[rar]
    if not f then return 0, ilvl, q, loc end
    local s = floor(((lvl - f[1]) / f[2]) * mod * GS_SCALE * qs)
    return max(0, s), ilvl, q, loc
end

-- Colores por rango, como el GearScore original
local GS_COLORS = {
    { 0, 0.55, 0.55, 0.55 }, { 1000, 1, 1, 1 }, { 2000, 0.12, 1, 0 }, { 3000, 0, 0.44, 0.87 },
    { 4000, 0.64, 0.21, 0.93 }, { 5000, 1, 0.5, 0 }, { 6000, 1, 0.25, 0.1 },
}
function F.GSColor(gs)
    gs = gs or 0
    if gs >= GS_COLORS[#GS_COLORS][1] then
        local c = GS_COLORS[#GS_COLORS]
        return c[2], c[3], c[4]
    end
    for i = 1, #GS_COLORS - 1 do
        local a, b = GS_COLORS[i], GS_COLORS[i + 1]
        if gs < b[1] then
            local t = (gs - a[1]) / (b[1] - a[1])
            return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
        end
    end
    return 1, 1, 1
end

local function Hex(r, g, b) return format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end
function F.GSText(gs) return Hex(F.GSColor(gs)) .. tostring(gs or 0) .. "|r" end

-- Color del nivel de objeto promedio, con la misma escala que su GearScore
-- aproximado (200 = verde, 232 = azul, 245 = violeta, 264 = naranja)
function F.ILvlColor(il)
    local steps = { { 0, 0.6, 0.6, 0.6 }, { 187, 1, 1, 1 }, { 213, 0.12, 1, 0 }, { 232, 0, 0.44, 0.87 },
        { 245, 0.64, 0.21, 0.93 }, { 264, 1, 0.5, 0 } }
    il = il or 0
    local c = steps[1]
    for _, s in ipairs(steps) do if il >= s[1] then c = s end end
    return c[2], c[3], c[4]
end

---------------------------------------------------------------------------
-- Ranuras de gemas (del objeto base, sin gemas puestas)
---------------------------------------------------------------------------
local scan = CreateFrame("GameTooltip", "ForeverHUDScanTip", nil, "GameTooltipTemplate")
scan:SetOwner(WorldFrame, "ANCHOR_NONE")

-- Pide al servidor un objeto que todavia no esta en la cache del cliente
local function Query(link)
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    scan:ClearLines()
    pcall(scan.SetHyperlink, scan, link)
end

local SOCKET_KEYS = { "EMPTY_SOCKET_RED", "EMPTY_SOCKET_YELLOW", "EMPTY_SOCKET_BLUE",
    "EMPTY_SOCKET_META", "EMPTY_SOCKET_PRISMATIC", "EMPTY_SOCKET_NO_COLOR" }
local socketCache = {}

local function Sockets(id)
    if socketCache[id] then return socketCache[id] end
    local base = "item:" .. id .. ":0:0:0:0:0:0:0"
    local n
    if GetItemStats then
        local ok, stats = pcall(GetItemStats, base)
        if ok and type(stats) == "table" then
            n = 0
            for _, k in ipairs(SOCKET_KEYS) do n = n + (stats[k] or 0) end
        end
    end
    if not n then
        -- Sin GetItemStats: se cuentan las lineas "Ranura roja", etc. del tooltip
        local names = {}
        for _, k in ipairs(SOCKET_KEYS) do if _G[k] then names[_G[k]] = true end end
        scan:SetOwner(WorldFrame, "ANCHOR_NONE")
        scan:ClearLines()
        pcall(scan.SetHyperlink, scan, base)
        n = 0
        for i = 2, scan:NumLines() do
            local fs = _G["ForeverHUDScanTipTextLeft" .. i]
            local t = fs and fs:GetText()
            if t and names[t] then n = n + 1 end
        end
    end
    if GetItemInfo(id) then socketCache[id] = n end
    return n
end

---------------------------------------------------------------------------
-- Profesiones propias (encantador: anillos; herrero: huecos extra)
---------------------------------------------------------------------------
local prof = {}
local function UpdateProfessions()
    prof = {}
    local ench, smith = GetSpellInfo(7411), GetSpellInfo(2018)
    for i = 1, GetNumSkillLines() do
        local name = GetSkillLineInfo(i)
        if name and name == ench then prof.ench = true end
        if name and name == smith then prof.smith = true end
    end
end

-- Ranuras que se encantan siempre en WotLK
local ENCH = { [1] = true, [3] = true, [5] = true, [7] = true, [8] = true, [9] = true,
    [10] = true, [15] = true, [16] = true }
local OFF_ENCH = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true,
    INVTYPE_2HWEAPON = true }

local function Enchantable(slot, loc, class, me)
    if ENCH[slot] then return true end
    if slot == 17 then return OFF_ENCH[loc] or false end
    if slot == 18 then return class == "HUNTER" and (loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT") end
    if slot == 11 or slot == 12 then return me and prof.ench or false end
    return false
end

local function ParseLink(link)
    local id, ench, g1, g2, g3, g4 = link:match("item:(%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)")
    if not id then
        id = link:match("item:(%d+)")
        return tonumber(id), 0, 0
    end
    local gems = 0
    for _, g in ipairs({ g1, g2, g3, g4 }) do if tonumber(g) and tonumber(g) > 0 then gems = gems + 1 end end
    return tonumber(id), tonumber(ench) or 0, gems
end

---------------------------------------------------------------------------
-- Lectura del equipo de una unidad
---------------------------------------------------------------------------
-- Resultado: { gs, ilvl, items = { [ranura] = {...} }, miss = { e, g, h },
--   incomplete, class, level, check (si corresponde avisar faltantes) }
function F:Scan(unit)
    local _, class = UnitClass(unit)
    local me = UnitIsUnit(unit, "player")
    local level = UnitLevel(unit) or 0
    local r = { items = {}, gs = 0, ilvl = 0, miss = { e = 0, g = 0, h = false },
        class = class, level = level, name = UnitName(unit) }
    r.check = not DB().missingMaxOnly or level >= 80

    local function Loc(link)
        if not link then return nil end
        return select(9, GetItemInfo(link))
    end
    local mh, oh = GetInventoryItemLink(unit, 16), GetInventoryItemLink(unit, 17)
    local titan = (mh and oh and (Loc(mh) == "INVTYPE_2HWEAPON" or Loc(oh) == "INVTYPE_2HWEAPON")) and 0.5 or 1

    local sum, slots = 0, 0
    for slot = 1, 19 do
        local link = GetInventoryItemLink(unit, slot)
        if not link and GetInventoryItemTexture(unit, slot) then r.incomplete = true end
        if link then
            local s, il, q, loc = F.ItemScore(link)
            if not s then
                r.incomplete = true
                Query(link)
            else
                local it = { link = link, ilvl = il, q = q, loc = loc, gs = 0 }
                r.items[slot] = it
                if slot ~= 4 and slot ~= 19 then
                    if class == "HUNTER" and slot == 16 then s = s * 0.3164 end
                    if class == "HUNTER" and slot == 18 then s = s * 5.3224 end
                    if class == "HUNTER" and slot == 17 then s = s * 0.3164 end
                    if slot == 16 or slot == 17 then s = s * titan end
                    it.gs = floor(s)
                    r.gs = r.gs + s
                    -- Promedio: las reliquias (BoA) no cuentan
                    if q ~= 7 then
                        sum, slots = sum + (il or 0), slots + 1
                        -- Arma de dos manos sin mano izquierda: cuenta doble
                        if slot == 16 and loc == "INVTYPE_2HWEAPON" and not oh then sum, slots = sum + (il or 0), slots + 1 end
                    end
                end
                -- Que falta
                local id, ench, gems = ParseLink(link)
                local miss = {}
                if Enchantable(slot, loc, class, me) and ench == 0 then
                    miss.e = true
                    r.miss.e = r.miss.e + 1
                end
                local sockets = id and Sockets(id) or 0
                local want = sockets
                if slot == 6 then want = want + 1 end
                if me and prof.smith and (slot == 9 or slot == 10) then want = want + 1 end
                if gems < want then
                    local g = want - gems
                    if slot == 6 and gems <= sockets then
                        miss.h = true
                        r.miss.h = true
                        g = g - 1
                    end
                    if g > 0 then
                        miss.g = g
                        r.miss.g = r.miss.g + g
                    end
                end
                it.miss = miss
            end
        elseif slot ~= 4 and slot ~= 19 and not (slot == 17 and mh and Loc(mh) == "INVTYPE_2HWEAPON") then
            slots = slots + 1 -- ranura vacia: cuenta como 0
        end
    end
    r.gs = floor(r.gs)
    r.ilvl = slots > 0 and sum / slots or 0
    return r
end

-- Texto corto de lo que le falta a un objeto (E G H) y largo para el tooltip
local function MissShort(m)
    if not m then return "" end
    local t = {}
    if m.e then t[#t + 1] = "E" end
    if m.g then t[#t + 1] = (m.g > 1 and m.g or "") .. "G" end
    if m.h then t[#t + 1] = "H" end
    return table.concat(t, " ")
end

local function MissLong(m)
    if not m then return nil end
    local t = {}
    if m.e then t[#t + 1] = "encantamiento" end
    if m.g then t[#t + 1] = m.g > 1 and (m.g .. " gemas") or "gema" end
    if m.h then t[#t + 1] = "hebilla (o su gema)" end
    if #t == 0 then return nil end
    return "Falta: " .. table.concat(t, ", ")
end

function F.MissSummary(r)
    if not r or not r.check then return nil end
    local t = {}
    local m = r.miss
    if m.e > 0 then t[#t + 1] = m.e == 1 and "1 encantamiento" or (m.e .. " encantamientos") end
    if m.g > 0 then t[#t + 1] = m.g == 1 and "1 gema" or (m.g .. " gemas") end
    if m.h then t[#t + 1] = "hebilla" end
    if #t == 0 then return "|cff40ff40Nada que encantar ni engarzar|r" end
    return "|cffff4040Falta: " .. table.concat(t, ", ") .. "|r"
end

---------------------------------------------------------------------------
-- Spec: el arbol de talentos con mas puntos
---------------------------------------------------------------------------
local SPEC_NAMES = {
    DEATHKNIGHT = { "Sangre", "Escarcha", "Profano" }, DRUID = { "Equilibrio", "Combate feral", "Restauración" },
    HUNTER = { "Bestias", "Puntería", "Supervivencia" }, MAGE = { "Arcano", "Fuego", "Escarcha" },
    PALADIN = { "Sagrado", "Protección", "Reprensión" }, PRIEST = { "Disciplina", "Sagrado", "Sombra" },
    ROGUE = { "Asesinato", "Combate", "Sutileza" }, SHAMAN = { "Elemental", "Mejora", "Restauración" },
    WARLOCK = { "Aflicción", "Demonología", "Destrucción" }, WARRIOR = { "Armas", "Furia", "Protección" },
}
F.SPEC_NAMES = SPEC_NAMES

-- Lee los talentos propios (inspect = false) o del jugador inspeccionado (true)
local function ReadSpec(inspect, class)
    local grp = GetActiveTalentGroup and GetActiveTalentGroup(inspect) or 1
    local pts, best, bestPts, icon = {}, 1, -1, nil
    for t = 1, 3 do
        local _, tex, p = GetTalentTabInfo(t, inspect, false, grp)
        pts[t] = p or 0
        if (p or 0) > bestPts then best, bestPts, icon = t, p or 0, tex end
    end
    if bestPts <= 0 then return nil end
    local names = SPEC_NAMES[class or ""]
    return { tab = best, name = names and names[best] or ("Árbol " .. best), icon = icon, pts = pts }
end

function F.SpecText(sp)
    if not sp then return nil end
    return (sp.icon and ("|T" .. sp.icon .. ":14|t ") or "") .. sp.name .. " |cff999999" ..
        table.concat(sp.pts, "/") .. "|r"
end

---------------------------------------------------------------------------
-- Cache de otros jugadores y consultas al servidor
---------------------------------------------------------------------------
local cache = {}      -- [guid] = resultado de Scan + time
local listeners = {}
local me
local pending, wanted
local lastNotify = 0

function F:OnResult(fn) listeners[#listeners + 1] = fn end
local function Notify(guid, r) for _, fn in ipairs(listeners) do pcall(fn, guid, r) end end

function F:Mine()
    if not me then
        me = self:Scan("player")
        me.spec = ReadSpec(false, me.class)
    end
    return me
end

-- Devuelve el resultado guardado de una unidad (nil si no se consulto)
function F:Get(unit)
    if not unit or not UnitIsPlayer(unit) then return nil end
    if UnitIsUnit(unit, "player") then return self:Mine() end
    local c = cache[UnitGUID(unit) or ""]
    if c and GetTime() - c.time < CACHE_TIME then return c end
end

local function UnitByGUID(guid)
    for _, u in ipairs({ "mouseover", "target", "focus" }) do
        if UnitGUID(u) == guid then return u end
    end
    for i = 1, GetNumRaidMembers() do
        if UnitGUID("raid" .. i) == guid then return "raid" .. i end
    end
    for i = 1, GetNumPartyMembers() do
        if UnitGUID("party" .. i) == guid then return "party" .. i end
    end
end

local function InspectOpen() return InspectFrame and InspectFrame:IsShown() end

-- Consulta el equipo de un jugador cercano (de a uno, con pausa entre consultas)
function F:Request(unit, combatOK)
    if not unit or not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return end
    local guid = UnitGUID(unit)
    if not guid then return end
    local c = cache[guid]
    if c and GetTime() - c.time < CACHE_TIME and not c.incomplete then return end
    if InspectOpen() then return end -- no le cambia el jugador a tu ventana de inspeccionar
    if InCombatLockdown() and not combatOK then return end
    if not CanInspect(unit) or not CheckInteractDistance(unit, 1) then return end
    if pending and GetTime() - pending.t < 3 then
        wanted = guid
        return
    end
    local wait = INSPECT_GAP - (GetTime() - lastNotify)
    if wait > 0 then
        wanted = guid
        H:After(wait + 0.05, function()
            if wanted ~= guid then return end
            wanted = nil
            local u = UnitByGUID(guid)
            if u then F:Request(u, combatOK) end
        end)
        return
    end
    pending = { guid = guid, t = GetTime(), tries = 0 }
    lastNotify = GetTime()
    NotifyInspect(unit)
end

local function ReadPending()
    if not pending then return end
    local guid = pending.guid
    local u = UnitByGUID(guid)
    if not u then pending = nil; return end
    local r = F:Scan(u)
    if r.incomplete and pending.tries < 3 then
        pending.tries = pending.tries + 1
        H:After(0.8, ReadPending)
        return
    end
    pending = nil
    r.time = GetTime()
    r.spec = ReadSpec(true, r.class) or (cache[guid] and cache[guid].spec)
    cache[guid] = r
    Notify(guid, r)
    -- Si mientras tanto se pidio otro, sigue con ese
    if wanted then
        local w = wanted
        wanted = nil
        local wu = UnitByGUID(w)
        if wu then H:After(INSPECT_GAP, function()
            local u2 = UnitByGUID(w)
            if u2 then F:Request(u2) end
        end) end
    end
end

---------------------------------------------------------------------------
-- Compartir con el grupo: los que usan ForeverHUD se mandan su GearScore,
-- nivel de objeto y spec por el canal de addons (sirve aunque esten lejos)
---------------------------------------------------------------------------
local lastSend, lastAnswer = 0, {}

local function GroupChannel()
    if GetNumRaidMembers() > 0 then return "RAID" end
    if GetNumPartyMembers() > 0 then return "PARTY" end
end

local function MyMessage()
    local r = F:Mine()
    local sp = r.spec
    return format("D:%d:%.1f:%d:%s", r.gs or 0, r.ilvl or 0, sp and sp.tab or 0,
        sp and table.concat(sp.pts, "/") or "0/0/0")
end

function F:Broadcast(force)
    if not DB().share then return end
    local ch = GroupChannel()
    if not ch then return end
    if not force and GetTime() - lastSend < 8 then
        if not F.sendQueued then
            F.sendQueued = true
            H:After(8, function() F.sendQueued = false; F:Broadcast(true) end)
        end
        return
    end
    lastSend = GetTime()
    SendAddonMessage(COMM, MyMessage(), ch)
end

-- Pide los datos a un jugador del grupo (por susurro de addon)
function F:Ask(unit)
    if not DB().share or not unit or not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return end
    if not (UnitInParty(unit) or UnitInRaid(unit)) then return end
    local name, realm = UnitName(unit)
    if not name or (realm and realm ~= "") then return end
    local key = "ask:" .. name
    if lastAnswer[key] and GetTime() - lastAnswer[key] < 30 then
        return GetTime() - lastAnswer[key] < 3 -- recien preguntado: la respuesta puede estar llegando
    end
    lastAnswer[key] = GetTime()
    SendAddonMessage(COMM, "Q", "WHISPER", name)
    return true
end

local function OnAddonMessage(msg, channel, sender)
    if not DB().share or sender == UnitName("player") then return end
    if msg == "Q" then
        if lastAnswer[sender] and GetTime() - lastAnswer[sender] < 10 then return end
        lastAnswer[sender] = GetTime()
        SendAddonMessage(COMM, MyMessage(), "WHISPER", sender)
        return
    end
    local gs, il, tab, pts = msg:match("^D:(%d+):([%d%.]+):(%d):(%d+/%d+/%d+)")
    if not gs then return end
    local guid = UnitGUID(sender)
    if not guid then return end
    local _, class = UnitClass(sender)
    local old = cache[guid]
    -- Si ya lo inspeccionamos hace poco, eso vale mas (tiene el detalle de cada objeto)
    if old and old.items and GetTime() - old.time < 60 then
        old.shared = true
        return
    end
    local p = {}
    for n in pts:gmatch("%d+") do p[#p + 1] = tonumber(n) end
    tab = tonumber(tab)
    local names = SPEC_NAMES[class or ""]
    local r = { gs = tonumber(gs), ilvl = tonumber(il), name = sender, class = class, time = GetTime(), shared = true,
        spec = tab > 0 and { tab = tab, name = names and names[tab] or ("Árbol " .. tab), pts = p } or nil }
    cache[guid] = r
    Notify(guid, r)
end

---------------------------------------------------------------------------
-- Dibujo sobre las ranuras del panel
---------------------------------------------------------------------------
local function Overlay(btn)
    if btn.fhudGear then return btn.fhudGear end
    local o = CreateFrame("Frame", nil, btn)
    o:SetAllPoints(btn)
    o:SetFrameLevel(btn:GetFrameLevel() + 3)
    o:EnableMouse(false)
    local w = btn:GetWidth() or 37
    o.border = o:CreateTexture(nil, "OVERLAY")
    o.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    o.border:SetBlendMode("ADD")
    o.border:SetWidth(w * 1.75)
    o.border:SetHeight(w * 1.75)
    o.border:SetPoint("CENTER", btn, "CENTER", 0, 0)
    o.ilvl = o:CreateFontString(nil, "OVERLAY")
    o.ilvl:SetFont(H.FONT, 11, "OUTLINE")
    o.ilvl:SetPoint("BOTTOM", btn, "BOTTOM", 0, 2)
    o.gs = o:CreateFontString(nil, "OVERLAY")
    o.gs:SetFont(H.FONT, 9, "OUTLINE")
    o.gs:SetPoint("TOP", btn, "TOP", 0, -2)
    o.warn = o:CreateFontString(nil, "OVERLAY")
    o.warn:SetFont(H.FONT, 10, "OUTLINE")
    o.warn:SetPoint("CENTER", btn, "CENTER", 0, 0)
    o.warn:SetTextColor(1, 0.2, 0.2)
    btn.fhudGear = o
    btn:HookScript("OnEnter", function(self)
        local txt = self.fhudMiss
        if txt and GameTooltip:IsOwned(self) then
            GameTooltip:AddLine(txt, 1, 0.25, 0.25)
            GameTooltip:Show()
        end
    end)
    return o
end

local function Paint(prefix, r, enabled)
    local db = DB()
    for _, s in ipairs(SLOTS) do
        local btn = _G[prefix .. s[2] .. "Slot"]
        if btn then
            local o = Overlay(btn)
            local it = r and r.items[s[1]]
            btn.fhudMiss = nil
            if not enabled or not it then
                o:Hide()
            else
                o:Show()
                local c = ITEM_QUALITY_COLORS[it.q] or ITEM_QUALITY_COLORS[1]
                if db.border and it.q and it.q >= 2 then
                    o.border:SetVertexColor(c.r, c.g, c.b, 0.9)
                    o.border:Show()
                else
                    o.border:Hide()
                end
                if s[1] == 4 or s[1] == 19 or it.q == 7 or not it.ilvl then
                    o.ilvl:SetText("")
                else
                    o.ilvl:SetText(it.ilvl)
                    o.ilvl:SetTextColor(c.r, c.g, c.b)
                end
                if db.itemGS and it.gs and it.gs > 0 and s[1] ~= 4 and s[1] ~= 19 then
                    o.gs:SetText(it.gs)
                    o.gs:SetTextColor(F.GSColor(it.gs * 17))
                else
                    o.gs:SetText("")
                end
                if db.missing and r.check then
                    o.warn:SetText(MissShort(it.miss))
                    btn.fhudMiss = MissLong(it.miss)
                else
                    o.warn:SetText("")
                end
            end
        end
    end
end

-- Cuadro con el promedio y el GearScore, abajo del modelo
local function SummaryBox(model)
    if model.fhudSum then return model.fhudSum end
    local b = H:Panel(model, 214, 34, 10)
    b:SetPoint("BOTTOM", model, "BOTTOM", 0, 4)
    b:SetFrameLevel(model:GetFrameLevel() + 5)
    b.l1 = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.l1:SetPoint("TOP", b, "TOP", 0, -6)
    b.l2 = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.l2:SetPoint("TOP", b.l1, "BOTTOM", 0, -2)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("ForeverHUD: equipo", 1, 0.82, 0)
        GameTooltip:AddLine("Nivel de objeto promedio de las 17 ranuras (la camisa y el tabardo no cuentan; " ..
            "una vacía cuenta 0 y un arma de dos manos sin mano izquierda cuenta doble). " ..
            "GearScore con la fórmula clásica de 3.3.5a.", 1, 1, 1, true)
        if DB().missing then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Sobre cada objeto: abajo el nivel, arriba su GearScore y en el medio, en rojo, lo que falta (E encantamiento, G gema, H hebilla).", 1, 0.35, 0.35, true)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    model.fhudSum = b
    return b
end

local function PaintSummary(model, r, enabled)
    if not model then return end
    local b = SummaryBox(model)
    if not enabled or not DB().summary or not r then b:Hide(); return end
    -- En tu panel, la columna de estadísticas ya muestra el nivel y el GearScore
    local cp = H.db.charpanel
    if model == CharacterModelFrame and cp and (cp.side or cp.enabled) then b:Hide(); return end
    local ir, ig, ib = F.ILvlColor(r.ilvl)
    b.l1:SetText(format("Nivel de objeto %s%.1f|r    GearScore %s", Hex(ir, ig, ib), r.ilvl, F.GSText(r.gs)) ..
        (r.incomplete and "  |cff999999(cargando...)|r" or ""))
    local m = DB().missing and F.MissSummary(r)
    b.l2:SetText(m or "")
    b:SetHeight(m and 34 or 22)
    b:Show()
end

---------------------------------------------------------------------------
-- Tu panel (C) y la ventana de inspeccionar
---------------------------------------------------------------------------
local playerRetry = 0
function F:UpdatePlayer()
    me = self:Scan("player")
    if not PaperDollFrame then return end
    local on = DB().panel
    Paint("Character", me, on)
    PaintSummary(CharacterModelFrame, me, on)
    if me.incomplete and playerRetry < 5 then
        playerRetry = playerRetry + 1
        H:After(1, function() if PaperDollFrame:IsShown() then F:UpdatePlayer() end end)
    else
        playerRetry = 0
    end
end

local inspectRetry = 0
function F:UpdateInspect()
    if not InspectFrame or not InspectFrame:IsShown() then return end
    local unit = InspectFrame.unit
    local on = DB().inspect
    if not unit or not UnitExists(unit) then
        Paint("Inspect", nil, false)
        PaintSummary(InspectModelFrame, nil, false)
        return
    end
    local r = self:Scan(unit)
    Paint("Inspect", r, on)
    PaintSummary(InspectModelFrame, r, on)
    local guid = UnitGUID(unit)
    if not r.incomplete and guid then
        r.time = GetTime()
        r.spec = ReadSpec(true, r.class) or (cache[guid] and cache[guid].spec)
        cache[guid] = r
        Notify(guid, r)
    end
    if r.incomplete and inspectRetry < 6 then
        inspectRetry = inspectRetry + 1
        H:After(0.6, function() F:UpdateInspect() end)
    else
        inspectRetry = 0
    end
end

local function HookInspect()
    if F.inspectHooked or not InspectPaperDollFrame then return end
    F.inspectHooked = true
    InspectPaperDollFrame:HookScript("OnShow", function() inspectRetry = 0; F:UpdateInspect() end)
    InspectFrame:HookScript("OnHide", function() inspectRetry = 0 end)
end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
function F:Create()
    UpdateProfessions()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED", "INSPECT_TALENT_READY",
        "ADDON_LOADED", "SKILL_LINES_CHANGED", "PLAYER_ENTERING_WORLD", "CHAT_MSG_ADDON",
        "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED" }) do
        ev:RegisterEvent(e)
    end
    local groupSize = 0
    ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
        if event == "CHAT_MSG_ADDON" then
            if arg1 == COMM then OnAddonMessage(arg2, arg3, arg4) end
        elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
            -- Alguien entro al grupo: se mandan los datos (una vez, con pausa)
            local n = GetNumRaidMembers() > 0 and GetNumRaidMembers() or GetNumPartyMembers()
            if n > groupSize then F:Broadcast() end
            groupSize = n
        elseif event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
            me = nil
            F:Broadcast()
        elseif event == "PLAYER_EQUIPMENT_CHANGED" or (event == "UNIT_INVENTORY_CHANGED" and arg1 == "player") then
            me = nil
            if PaperDollFrame:IsShown() then F:UpdatePlayer() end
            if event == "PLAYER_EQUIPMENT_CHANGED" then F:Broadcast() end
        elseif event == "UNIT_INVENTORY_CHANGED" then
            if InspectFrame and InspectFrame:IsShown() and arg1 and InspectFrame.unit
                and UnitIsUnit(arg1, InspectFrame.unit) then
                F:UpdateInspect()
            end
        elseif event == "INSPECT_TALENT_READY" then
            if InspectOpen() then
                H:After(0.2, function() F:UpdateInspect() end)
            end
            if pending then H:After(0.3, ReadPending) end
        elseif event == "ADDON_LOADED" then
            if arg1 == "Blizzard_InspectUI" then HookInspect() end
        elseif event == "SKILL_LINES_CHANGED" then
            UpdateProfessions()
            me = nil
        elseif event == "PLAYER_ENTERING_WORLD" then
            me = nil
            H:After(5, function() F:Broadcast(true) end)
        end
    end)
    if IsAddOnLoaded("Blizzard_InspectUI") then HookInspect() end
    PaperDollFrame:HookScript("OnShow", function() playerRetry = 0; F:UpdatePlayer() end)

    -- Consulta que se colgo (el servidor no respondio)
    local watch = CreateFrame("Frame")
    local acc = 0
    watch:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 1 then return end
        acc = 0
        if pending and GetTime() - pending.t > 4 then pending = nil end
    end)

    H.commands["equipo"] = function(arg) F:Report(arg) end
    H.commands["gs"] = H.commands["equipo"]
    H.commandHelp[#H.commandHelp + 1] = "  /fhud equipo         - tu nivel de objeto, GearScore y lo que falta (o el de tu objetivo)"
end

function F:Refresh()
    me = nil
    if PaperDollFrame and PaperDollFrame:IsShown() then self:UpdatePlayer() end
    if InspectOpen() then self:UpdateInspect() end
end

-- /fhud equipo: resumen en el chat
function F:Report()
    local unit, r = "player", nil
    if UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then
        r = self:Get("target")
        if r then unit = "target" else
            self:Request("target", true)
            H:Print("consultando el equipo de " .. (UnitName("target") or "?") .. "; probá de nuevo en un momento. Mientras, el tuyo:")
        end
    end
    if unit == "player" then me = nil; r = self:Mine() end
    H:Print(format("%s: nivel de objeto %.1f, GearScore %s%s", unit == "player" and "Vos" or (r.name or "?"),
        r.ilvl, F.GSText(r.gs), r.incomplete and " |cff999999(faltan cargar objetos)|r" or ""))
    if r.spec then DEFAULT_CHAT_FRAME:AddMessage("   Spec: " .. F.SpecText(r.spec)) end
    if r.shared and not r.items then
        DEFAULT_CHAT_FRAME:AddMessage("   |cff999999(lo mandó su ForeverHUD; para ver objeto por objeto, inspeccionalo de cerca)|r")
        return
    end
    if not r.check then return end
    local any = false
    for _, s in ipairs(SLOTS) do
        local it = r.items[s[1]]
        local txt = it and MissLong(it.miss)
        if txt then
            any = true
            DEFAULT_CHAT_FRAME:AddMessage("   " .. s[3] .. " " .. it.link .. ": |cffff4040" .. txt:gsub("^Falta: ", "") .. "|r")
        end
    end
    if not any then DEFAULT_CHAT_FRAME:AddMessage("   |cff40ff40Nada que encantar ni engarzar.|r") end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "gear", title = "Equipo", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Panel de personaje (C) e inspeccionar")
        y = y - 24
        C:Check(p, 0, y, "Nivel de objeto sobre cada objeto de tu panel",
            function() return db().panel end, Set("panel"))
        y = y - 26
        C:Check(p, 20, y, "GearScore de cada objeto (arriba del ícono)",
            function() return db().itemGS end, Set("itemGS"),
            "El puntaje que suma ese objeto al GearScore total, del color del rango.")
        y = y - 26
        C:Check(p, 0, y, "También en la ventana de inspeccionar",
            function() return db().inspect end, Set("inspect"))
        y = y - 26
        C:Check(p, 0, y, "Borde del color de la calidad",
            function() return db().border end, Set("border"), "Verde, azul, épico o legendario.")
        y = y - 26
        C:Check(p, 0, y, "Promedio y GearScore abajo del panel",
            function() return db().summary end, Set("summary"))
        y = y - 26
        C:Check(p, 0, y, "Avisar en rojo lo que falta (encantamientos, gemas, hebilla)",
            function() return db().missing end, Set("missing"),
            "Sobre cada objeto: E encantamiento, G gema, H hebilla en el cinturón. " ..
            "En tus anillos solo si sos encantador, y los huecos extra de muñecas y manos solo si sos herrero.")
        y = y - 26
        C:Check(p, 20, y, "Solo en nivel 80",
            function() return db().missingMaxOnly end, Set("missingMaxOnly"),
            "Mientras subís de nivel no tiene sentido encantar todo.")
        y = y - 26
        C:Check(p, 0, y, "Compartir GearScore y spec con el grupo",
            function() return db().share end, function(v) db().share = v; if v then F:Broadcast(true) end end,
            "Los que usan ForeverHUD se mandan su GearScore, nivel de objeto y spec por el canal de addons " ..
            "del grupo o la banda. Así ves el de cada uno aunque esté lejos (para el detalle objeto por objeto " ..
            "igual hay que inspeccionarlo de cerca).")
        y = y - 36
        local mine = C:Text(p, 0, y, "", nil, "GameFontHighlight")
        local miss = C:Text(p, 0, y - 18, "")
        C:Button(p, 0, y - 42, 150, "Detalle en el chat", function() F:Report() end, "También: /fhud equipo")
        p.widgets[#p.widgets + 1] = { Refresh = function()
            me = nil
            local r = F:Mine()
            mine:SetText(format("Ahora: nivel de objeto %.1f, GearScore %s", r.ilvl, F.GSText(r.gs)))
            miss:SetText(F.MissSummary(r) or "")
        end }
    end } }
end
