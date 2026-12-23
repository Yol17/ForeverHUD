-- ForeverHUD - Combat\Meter.lua
-- (v1.70) Motor del medidor estilo Details: registra a todo el grupo o banda
-- desde el registro de combate (COMBAT_LOG_EVENT_UNFILTERED) y arma una pelea
-- por cada combate (jefe o trash), hasta db.maxSegs, mas el total.
-- Por cada jugador guarda: daño hecho (con sus mascotas y guardianes), curacion,
-- sobrecuracion, escudos (estimados), curacion recibida, daño recibido, fuego
-- amigo, interrupciones, disipaciones, CC roto, resurrecciones, defensivos,
-- muertes (con los ultimos golpes y curas), tiempo activo de auras y una linea
-- de tiempo para el grafico. Las ventanas estan en Combat\MeterUI.lua.
-- Limites del 3.3.5a: el registro solo trae lo que pasa a ~50 m; el juego no
-- dice cuanto absorbe cada escudo (se reparte al escudo mas viejo activo) ni de
-- quien es cada mascota (se toma de las mascotas del grupo y de las invocaciones).

local H = ForeverHUD
local M = {}
H.Meter = M

local floor, max = math.floor, math.max
local band = bit.band
local GetTime, pairs, ipairs, type, tremove, tinsert = GetTime, pairs, ipairs, type, table.remove, table.insert

H.defaults.pos.meter1 = { "RIGHT", "RIGHT", -40, -80 }
H.defaults.pos.meter2 = { "RIGHT", "RIGHT", -40, 120 }
H.defaults.pos.meter3 = { "RIGHT", "RIGHT", -360, -80 }
H.defaults.pos.meter4 = { "RIGHT", "RIGHT", -360, 120 }
H.defaults.pos.meterDetail = { "CENTER", "CENTER", -260, 60 }
H.defaults.meter = {
    enabled = true,       -- registra (apagado no mide nada y oculta las ventanas)
    autoCurrent = true,   -- al empezar una pelea, las ventanas vuelven a la actual
    pets = true,          -- mascotas, guardianes y totems (suman al dueño)
    absorbs = true,       -- escudos estimados (suman a la curacion)
    auras = true,         -- tiempo activo de auras
    maxSegs = 20,         -- peleas guardadas (mas el total)
    keep = true,          -- guardar las peleas al salir del juego
    deathSecs = 10,       -- segundos antes de la muerte en el registro
    reportLines = 5,
    windows = {
        { view = "damage", shown = true, locked = false, rows = 8, width = 300, scale = 1 },
    },
}

function M.DB() return H.db.meter end
local DB = M.DB

M.SWING_NAME, M.SWING_ID = "Cuerpo a cuerpo", 6603
local SWING_NAME, SWING_ID = M.SWING_NAME, M.SWING_ID

-- Banderas del registro de combate
local MINE, PARTY, RAID = 0x1, 0x2, 0x4
local GROUPMASK = MINE + PARTY + RAID
local TYPE_PLAYER = COMBATLOG_OBJECT_TYPE_PLAYER or 0x400
local PETMASK = (COMBATLOG_OBJECT_TYPE_PET or 0x1000) + (COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x2000)
local FRIENDLY = COMBATLOG_OBJECT_REACTION_FRIENDLY or 0x10

local DAMAGE = {
    SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, RANGE_DAMAGE = true,
    DAMAGE_SHIELD = true, SPELL_BUILDING_DAMAGE = true,
}
local MISSED = {
    SPELL_MISSED = true, SPELL_PERIODIC_MISSED = true, RANGE_MISSED = true, DAMAGE_SHIELD_MISSED = true,
}
M.MISS_NAMES = {
    MISS = "Fallado", DODGE = "Esquivado", PARRY = "Parado", BLOCK = "Bloqueado",
    RESIST = "Resistido", ABSORB = "Absorbido", IMMUNE = "Inmune", EVADE = "Evadido",
    DEFLECT = "Desviado", REFLECT = "Reflejado",
}
local ENV_TYPES = { FALLING = "Caída", DROWNING = "Ahogo", FATIGUE = "Fatiga", FIRE = "Fuego",
    LAVA = "Lava", SLIME = "Baba" }

-- Escudos que absorben daño (se reconocen por nombre: todos los rangos)
local SHIELD_IDS = {
    17,     -- Palabra de poder: escudo
    47753,  -- Égida divina
    58597,  -- Escudo sagrado (lo que absorbe)
    11426,  -- Barrera de hielo
    1463,   -- Escudo de maná
    543,    -- Custodia contra el fuego
    6143,   -- Custodia contra la escarcha
    6229,   -- Custodia contra las Sombras
    48707,  -- Caparazón antimagia
    64413,  -- Protección de los Reyes Antiguos (Val'anyr)
    7812,   -- Sacrificio (abisario)
}

-- Defensivos propios de cada clase (vista Defensivos y registro de muerte)
local DEF_IDS = {
    ROGUE = { 26669, 31224, 26889 },              -- Evasión, Capa de las Sombras, Esfumarse
    WARRIOR = { 871, 12975, 55694, 23920, 2565 },  -- Muro de escudo, Último recurso, Regeneración enfurecida, Reflejo, Bloquear con escudo
    PALADIN = { 642, 498, 48788 },                 -- Escudo divino, Protección divina, Imposición de manos
    HUNTER = { 19263, 5384 },                      -- Disuasión, Fingir muerte
    MAGE = { 45438, 66 },                          -- Bloque de hielo, Invisibilidad
    PRIEST = { 47585, 586, 48173, 33206 },         -- Dispersión, Desvanecerse, Rezo desesperado, Supresión de dolor
    WARLOCK = { 47891 },                           -- Custodia contra las Sombras
    SHAMAN = { 30823 },                            -- Ira chamanística
    DRUID = { 22812, 61336, 22842 },               -- Piel de corteza, Instintos de supervivencia, Regeneración frenética
    DEATHKNIGHT = { 48792, 48707, 55233, 49222, 49039 }, -- Entereza ligada al hielo, Caparazón antimagia, Sangre vampírica, Escudo de huesos, Exánime
}

local SHIELDS, DEFS, CLASS_DEFS = {}, {}, {}
M.CLASS_DEFS = CLASS_DEFS
local function LoadSpellNames()
    for _, id in ipairs(SHIELD_IDS) do
        local n = GetSpellInfo(id)
        if n then SHIELDS[n] = true end
    end
    for class, ids in pairs(DEF_IDS) do
        CLASS_DEFS[class] = {}
        for _, id in ipairs(ids) do
            local n = GetSpellInfo(id)
            if n then DEFS[n] = true; CLASS_DEFS[class][#CLASS_DEFS[class] + 1] = n end
        end
    end
end

---------------------------------------------------------------------------
-- Datos guardados
---------------------------------------------------------------------------
-- ForeverHUDMeterDB = { v = 2, nextId, segs = { seg (1 = la ultima) }, total = seg }
-- seg   = { id, start, dur, name, boss, killed, actors = { [guid] = actor },
--           enemies = { [nombre] = { amt, by = { [guid] = amt } } }, deaths = { ... } }
-- actor = { name, class, dmg, heal, over, absorb, taken, healTaken, ff, int, disp, cc, rez, def, deaths,
--           spells, heals, takenS, takenFrom, targets, healT, healFrom, ffT, util, auras, tl }
--           (las tablas se crean recien al usarlas)
local data
local live           -- la pelea en curso (es data.segs[1] mientras dura)
local playerGUID
M.dirty = true

local function NewSeg(now)
    data.nextId = (data.nextId or 0) + 1
    return { id = data.nextId, start = now, dur = 0, actors = {}, enemies = {}, deaths = {} }
end

local function NewTotal()
    return { id = 0, total = true, dur = 0, actors = {}, enemies = {}, deaths = {} }
end

function M:Data() return data end
function M:Live() return live end

-- Pelea por id: nil = la ultima (o la actual), 0 = total
function M:Seg(id)
    if not data then return end
    if id == 0 then return data.total end
    if id == nil then return data.segs[1] end
    for _, s in ipairs(data.segs) do
        if s.id == id then return s end
    end
end

function M:Dur(seg, now)
    if not seg then return 0 end
    now = now or GetTime()
    if seg.total then
        local d = seg.dur or 0
        if live then d = d + (now - live.start) end
        return d
    end
    if seg == live then return now - seg.start end
    return seg.dur or 0
end

-- El enemigo al que mas le pego el grupo
local function TopEnemy(seg)
    local best, bv = nil, 0
    for name, e in pairs(seg.enemies or {}) do
        if e.amt > bv then best, bv = name, e.amt end
    end
    return best
end

function M:SegName(seg)
    if not seg then return "Sin datos" end
    if seg.total then return "Total" end
    if seg.boss then return seg.boss end
    return seg.name or TopEnemy(seg) or "Pelea"
end

local function Sub(t, k)
    local v = t[k]
    if not v then v = {}; t[k] = v end
    return v
end
M.Sub = Sub

---------------------------------------------------------------------------
-- Grupo: quien es quien, y de quien es cada mascota
---------------------------------------------------------------------------
local roster = {}    -- guid -> { name, class, unit }
local petOwner = {}  -- guid de mascota, guardian o totem -> guid del dueño
M.roster = roster

local function AddUnit(u, pu)
    local g = UnitGUID(u)
    if not g then return end
    local _, class = UnitClass(u)
    roster[g] = { name = UnitName(u), class = class, unit = u }
    if pu then
        local pg = UnitGUID(pu)
        if pg then petOwner[pg] = g end
    end
end

local function RefreshRoster()
    wipe(roster)
    local nr = GetNumRaidMembers()
    if nr > 0 then
        for i = 1, nr do AddUnit("raid" .. i, "raidpet" .. i) end
    else
        AddUnit("player", "pet")
        for i = 1, GetNumPartyMembers() do AddUnit("party" .. i, "partypet" .. i) end
    end
    if playerGUID and not roster[playerGUID] then AddUnit("player", "pet") end
end

-- Jugador del grupo que no esta en la lista todavia (la lista de banda tarda)
local function Guest(guid, name)
    local class
    if GetPlayerInfoByGUID then
        local ok, _, cl = pcall(GetPlayerInfoByGUID, guid)
        if ok then class = cl end
    end
    local r = { name = name or "?", class = class }
    roster[guid] = r
    return r
end

-- Guid del jugador al que se le cuenta (y el nombre de la mascota, si es una)
local function OwnerOf(guid, flags, name)
    if not guid then return end
    if roster[guid] then return guid end
    local o = petOwner[guid]
    if o then
        if not DB().pets then return end
        if petOwner[o] then o = petOwner[o] end
        return o, name or "Mascota"
    end
    if flags and band(flags, GROUPMASK) ~= 0 then
        if band(flags, TYPE_PLAYER) ~= 0 then
            Guest(guid, name)
            return guid
        end
        if band(flags, MINE) ~= 0 and band(flags, PETMASK) ~= 0 then
            if not DB().pets then return end
            return playerGUID, name or "Mascota"
        end
    end
end

local function Actor(seg, guid)
    local a = seg.actors[guid]
    if a then return a end
    local r = roster[guid] or Guest(guid)
    a = { name = r.name or "?", class = r.class, dmg = 0, heal = 0, over = 0, absorb = 0, taken = 0,
          healTaken = 0, ff = 0, int = 0, disp = 0, cc = 0, rez = 0, def = 0, deaths = 0 }
    if guid == playerGUID then a.me = true end
    seg.actors[guid] = a
    return a
end

---------------------------------------------------------------------------
-- Jefes: numeros de NPC de ForeverHUD_Dungeons, y los marcos boss1-4
---------------------------------------------------------------------------
local bossNpc       -- npc -> { name, need }
local function NpcID(guid)
    if not guid or #guid < 12 then return end
    return tonumber(guid:sub(9, 12), 16)
end

local function BossTable()
    if bossNpc then return bossNpc end
    local D = ForeverHUDDungeons
    if not (D and D.data) then return nil end
    bossNpc = {}
    for _, inst in pairs(D.data) do
        for _, b in ipairs(inst.bosses or {}) do
            local e = { name = b.name, need = (b.all and b.npcs) and #b.npcs or 1 }
            if b.npc then bossNpc[b.npc] = e end
            for _, n in ipairs(b.npcs or {}) do bossNpc[n] = e end
        end
    end
    return bossNpc
end

local function CheckBoss(seg, guid)
    if not seg or seg.boss or not guid then return end
    local bt = BossTable()
    local e = bt and bt[NpcID(guid)]
    if e then seg.boss = e.name end
end

---------------------------------------------------------------------------
-- Escudos activos (para repartir lo absorbido) y auras activas
---------------------------------------------------------------------------
local shields = {}    -- guid del que tiene el escudo -> { { src, srcG, spell, id }, ... } (el mas viejo primero)
local auraOn = {}     -- guid -> { [nombre] = { id, kind, t = { [guid destino] = true }, n } }

local function AuraStart(g, name, st, now)
    if not live then return end
    for _, seg in ipairs({ live, data.total }) do
        local au = Sub(Actor(seg, g), "auras")
        local e = au[name]
        if not e then
            e = { id = st.id, kind = st.kind, up = 0, apps = 0 }
            au[name] = e
        end
        if not e.since then
            e.since = now
            e.apps = e.apps + 1
        end
    end
end

local function AuraStop(g, name, now)
    if not live then return end
    for _, seg in ipairs({ live, data.total }) do
        local a = seg.actors[g]
        local e = a and a.auras and a.auras[name]
        if e and e.since then
            e.up = e.up + (now - e.since)
            e.since = nil
        end
    end
end

local function AuraApply(g, name, id, kind, dst, now)
    local list = Sub(auraOn, g)
    local st = list[name]
    if not st then
        st = { id = id, kind = kind, t = {}, n = 0 }
        list[name] = st
    end
    if st.t[dst] then return end
    st.t[dst] = true
    st.n = st.n + 1
    if st.n == 1 then AuraStart(g, name, st, now) end
end

local function AuraRemove(g, name, dst, now)
    local st = auraOn[g] and auraOn[g][name]
    if not st or not st.t[dst] then return end
    st.t[dst] = nil
    st.n = st.n - 1
    if st.n <= 0 then
        st.n = 0
        AuraStop(g, name, now)
    end
end

-- Un enemigo murio: se le sacan todos los debuffs que tenia
local function AuraClearTarget(dst, now)
    for g, list in pairs(auraOn) do
        for name, st in pairs(list) do
            if st.t[dst] then AuraRemove(g, name, dst, now) end
        end
    end
end

-- Al empezar una pelea: los buffs que cada uno ya tenia puestos
local function SeedBuffs(now)
    for g, r in pairs(roster) do
        local u = r.unit
        if u and UnitExists(u) then
            for i = 1, 40 do
                local name, _, _, _, _, _, _, _, _, _, id = UnitBuff(u, i)
                if not name then break end
                AuraApply(g, name, id, "BUFF", g, now)
            end
        end
    end
end

---------------------------------------------------------------------------
-- Ultimos golpes y curas de cada uno (para el registro de muerte)
---------------------------------------------------------------------------
local recent = {}   -- guid -> lista de eventos (los ultimos 30)

local function HpPct(guid)
    local r = roster[guid]
    local u = r and r.unit
    if not u or not UnitExists(u) then return end
    local mx = UnitHealthMax(u)
    if not mx or mx <= 0 then return end
    return floor(UnitHealth(u) / mx * 100 + 0.5)
end

local function Push(guid, kind, amt, spell, src, crit, now)
    local l = Sub(recent, guid)
    l[#l + 1] = { t = now, k = kind, a = amt, s = spell, src = src, c = crit, hp = HpPct(guid) }
    if #l > 30 then tremove(l, 1) end
end

---------------------------------------------------------------------------
-- Peleas
---------------------------------------------------------------------------
local function GroupInCombat()
    if UnitAffectingCombat("player") then return true end
    if UnitExists("pet") and UnitAffectingCombat("pet") then return true end
    for _, r in pairs(roster) do
        if r.unit and UnitExists(r.unit) and UnitAffectingCombat(r.unit) then return true end
    end
    return false
end
M.GroupInCombat = GroupInCombat

local function Activity(seg)
    for _, a in pairs(seg.actors) do
        if a.dmg + a.heal + a.taken + a.absorb > 0 then return true end
    end
    return false
end

M.onFightStart = {}   -- funciones que llama la UI al empezar una pelea

local function StartFight(now)
    if live or not DB().enabled then return end
    local s = NewSeg(now)
    tinsert(data.segs, 1, s)
    while #data.segs > (DB().maxSegs or 20) + 1 do tremove(data.segs) end
    live = s
    if DB().auras then
        pcall(SeedBuffs, now)
        -- Las auras que ya estaban puestas empiezan a contar en esta pelea
        for g, list in pairs(auraOn) do
            for name, st in pairs(list) do
                if st.n > 0 then AuraStart(g, name, st, now) end
            end
        end
    end
    for _, fn in ipairs(M.onFightStart) do pcall(fn, s) end
    M.dirty = true
end

local function EndFight(now)
    local s = live
    if not s then return end
    for g, list in pairs(auraOn) do
        for name, st in pairs(list) do
            if st.n > 0 then AuraStop(g, name, now) end
        end
    end
    live = nil
    s.dur = max(0, now - s.start)
    if not Activity(s) then
        -- Pelea sin nada (te pegaron y nadie hizo nada): no pisa la anterior
        for i, x in ipairs(data.segs) do
            if x == s then tremove(data.segs, i) break end
        end
    else
        data.total.dur = (data.total.dur or 0) + s.dur
        if not s.boss then s.name = TopEnemy(s) end
    end
    while #data.segs > (DB().maxSegs or 20) do tremove(data.segs) end
    M.dirty = true
end

function M:Reset(silent)
    live = nil
    data.segs = {}
    data.total = NewTotal()
    wipe(recent)
    for _, list in pairs(auraOn) do
        for _, st in pairs(list) do st.n = 0; wipe(st.t) end
    end
    M.dirty = true
    if GroupInCombat() then StartFight(GetTime()) end
    if not silent then H:Print("medidor reiniciado: se borraron todas las peleas.") end
end

---------------------------------------------------------------------------
-- Registro de cada cosa (en la pelea actual y en el total)
---------------------------------------------------------------------------
local function Spell(tbl, key, id, school)
    local e = tbl[key]
    if not e then
        e = { id = id, school = school or 1, n = 0, amt = 0, crit = 0, critAmt = 0, max = 0, maxCrit = 0, tick = 0, miss = 0 }
        tbl[key] = e
    end
    return e
end

local function Hit(e, amount, crit, periodic)
    e.amt = e.amt + amount
    e.n = e.n + 1
    if periodic then e.tick = e.tick + 1 end
    if crit then
        e.crit = e.crit + 1
        e.critAmt = e.critAmt + amount
        if amount > e.maxCrit then e.maxCrit = amount end
    elseif amount > e.max then
        e.max = amount
    end
end

local BUCKET = 3 -- segundos por columna del grafico
M.BUCKET = BUCKET
local function Tl(a, seg, kind, amount, now)
    if seg.total or not seg.start then return end
    local tl = Sub(Sub(a, "tl"), kind)
    local i = floor((now - seg.start) / BUCKET) + 1
    if i < 1 then i = 1 end
    tl[i] = (tl[i] or 0) + amount
end

local function SpellKey(key, petName)
    if petName then return key .. " (" .. petName .. ")" end
    return key
end

local function Cur()
    if not data.segs[1] then
        tinsert(data.segs, 1, NewSeg(GetTime()))
    end
    return data.segs[1]
end

local function Each(fn, ...)
    fn(Cur(), ...)
    fn(data.total, ...)
end

local function DoDamage(seg, sa, petName, key, id, school, amount, crit, periodic, dn, now)
    local a = Actor(seg, sa)
    a.dmg = a.dmg + amount
    if petName then a.petDmg = (a.petDmg or 0) + amount end
    local e = Spell(Sub(a, "spells"), SpellKey(key, petName), id, school)
    Hit(e, amount, crit, periodic)
    if petName then e.pet = petName end
    if dn then
        local tg = Sub(a, "targets")
        tg[dn] = (tg[dn] or 0) + amount
        local en = seg.enemies[dn]
        if not en then en = { amt = 0, by = {} }; seg.enemies[dn] = en end
        en.amt = en.amt + amount
        en.by[sa] = (en.by[sa] or 0) + amount
    end
    Tl(a, seg, "d", amount, now)
end

local function DoMiss(seg, sa, petName, key, id, school, missType)
    local a = Actor(seg, sa)
    local e = Spell(Sub(a, "spells"), SpellKey(key, petName), id, school)
    e.miss = e.miss + 1
    if petName then e.pet = petName end
    if missType then
        local mt = Sub(e, "mt")
        mt[missType] = (mt[missType] or 0) + 1
    end
end

local function DoTaken(seg, dg, key, id, school, amount, crit, src, now)
    local a = Actor(seg, dg)
    a.taken = a.taken + amount
    local e = Spell(Sub(a, "takenS"), src and (key .. " (" .. src .. ")") or key, id, school)
    Hit(e, amount, crit)
    e.src = src
    if src then
        local ts = Sub(a, "takenFrom")
        ts[src] = (ts[src] or 0) + amount
    end
    Tl(a, seg, "t", amount, now)
end

local function DoFF(seg, sa, dn, amount)
    local a = Actor(seg, sa)
    a.ff = a.ff + amount
    local t = Sub(a, "ffT")
    t[dn] = (t[dn] or 0) + amount
end

local function DoHeal(seg, sa, petName, key, id, school, eff, over, crit, periodic, dn, now)
    local a = Actor(seg, sa)
    a.heal = a.heal + eff
    a.over = a.over + over
    local e = Spell(Sub(a, "heals"), SpellKey(key, petName), id, school)
    Hit(e, eff, crit, periodic)
    e.over = (e.over or 0) + over
    if dn and eff > 0 then
        local t = Sub(a, "healT")
        t[dn] = (t[dn] or 0) + eff
    end
    if eff > 0 then Tl(a, seg, "h", eff, now) end
end

local function DoHealTaken(seg, dg, eff, src)
    local a = Actor(seg, dg)
    a.healTaken = a.healTaken + eff
    local t = Sub(a, "healFrom")
    local k = src or "?"
    t[k] = (t[k] or 0) + eff
end

local function DoAbsorb(seg, sa, spell, id, amount, dn, now)
    local a = Actor(seg, sa)
    a.absorb = a.absorb + amount
    local e = Spell(Sub(a, "heals"), spell, id, 2)
    e.amt = e.amt + amount
    e.n = e.n + 1
    e.abs = (e.abs or 0) + amount
    if dn then
        local t = Sub(a, "healT")
        t[dn] = (t[dn] or 0) + amount
    end
    Tl(a, seg, "h", amount, now)
end

local function DoUtil(seg, sa, field, what)
    local a = Actor(seg, sa)
    a[field] = a[field] + 1
    local u = Sub(Sub(a, "util"), field)
    what = what or "?"
    u[what] = (u[what] or 0) + 1
end

-- Lo absorbido se le cuenta al escudo mas viejo que tenga puesto
local function Absorbed(dg, dn, amount, now)
    if not live or not DB().absorbs or not amount or amount <= 0 then return end
    local list = shields[dg]
    local e = list and list[1]
    if not e then return end
    Each(DoAbsorb, e.src, e.spell, e.id, amount, dn, now)
end

local function Death(dg, dn, now)
    local r = roster[dg]
    if r and r.unit and UnitIsFeignDeath and UnitIsFeignDeath(r.unit) then return end
    local cur = Cur()
    local secs = DB().deathSecs or 10
    local ev = {}
    for _, x in ipairs(recent[dg] or {}) do
        if now - x.t <= secs then
            ev[#ev + 1] = { dt = x.t - now, k = x.k, a = x.a, s = x.s, src = x.src, c = x.c, hp = x.hp }
        end
    end
    local killer
    for i = #ev, 1, -1 do
        if ev[i].k == "d" then killer = ev[i]; break end
    end
    local d = { guid = dg, name = (r and r.name) or dn or "?", class = r and r.class,
        t = cur.start and max(0, now - cur.start) or 0, ev = ev,
        killer = killer and ((killer.s or "?") .. (killer.src and (" (" .. killer.src .. ")") or "")) or nil }
    -- Defensivos de su clase que no uso en esta pelea
    local a = cur.actors[dg]
    local used = (a and a.util and a.util.def) or {}
    local unused = {}
    for _, n in ipairs(CLASS_DEFS[d.class or ""] or {}) do
        if not used[n] then unused[#unused + 1] = n end
    end
    d.unused = unused
    for _, seg in ipairs({ cur, data.total }) do
        local ac = Actor(seg, dg)
        ac.deaths = ac.deaths + 1
        seg.deaths[#seg.deaths + 1] = d
        if #seg.deaths > 60 then tremove(seg.deaths, 1) end
    end
    recent[dg] = nil
end

---------------------------------------------------------------------------
-- Registro de combate
---------------------------------------------------------------------------
local function OnCombatLog(event, sg, sn, sf, dg, dn, df, ...)
    local now = GetTime()

    if event == "SPELL_SUMMON" then
        local o = OwnerOf(sg, sf, sn)
        if o and dg then petOwner[dg] = o end
        return
    elseif event == "UNIT_DIED" or event == "UNIT_DESTROYED" then
        if roster[dg] then
            if event == "UNIT_DIED" then Death(dg, dn, now) end
        else
            petOwner[dg] = nil
            AuraClearTarget(dg, now)
            shields[dg] = nil
            local bt = BossTable()
            local e = bt and bt[NpcID(dg)]
            local s = live or data.segs[1]
            if e and s then
                s.boss = s.boss or e.name
                s.bossDead = (s.bossDead or 0) + 1
                if s.bossDead >= e.need then s.killed = true end
            end
        end
        M.dirty = true
        return
    end

    local sa, petName = OwnerOf(sg, sf, sn)
    local dgroup = roster[dg] and true or false
    if not sa and not dgroup then return end
    if not live and GroupInCombat() then StartFight(now) end
    local hostile = band(df or 0, FRIENDLY) == 0 and not dgroup

    local key, id, school, amount, over, absorbed, crit, periodic, missType, extra, _
    if event == "SWING_DAMAGE" then
        amount, _, school, _, _, absorbed, crit = ...
        key, id = SWING_NAME, SWING_ID
    elseif DAMAGE[event] then
        id, key, school, amount, _, _, _, _, absorbed, crit = ...
        periodic = event == "SPELL_PERIODIC_DAMAGE"
    elseif event == "ENVIRONMENTAL_DAMAGE" then
        local etype
        etype, amount, _, school, _, _, absorbed, crit = ...
        key, id = ENV_TYPES[etype or ""] or "Entorno", 0
    elseif event == "SWING_MISSED" then
        missType, extra = ...
        key, id, school = SWING_NAME, SWING_ID, 1
    elseif MISSED[event] then
        id, key, school, missType, extra = ...
    elseif event == "SPELL_HEAL" or event == "SPELL_PERIODIC_HEAL" then
        if not live then return end
        id, key, school, amount, over, absorbed, crit = ...
        local eff = max(0, (amount or 0) - (over or 0))
        local who = (sa and roster[sa] and roster[sa].name) or sn
        if sa and not hostile then
            Each(DoHeal, sa, petName, key, id, school, eff, over or 0, crit, event == "SPELL_PERIODIC_HEAL", dn, now)
        end
        if dgroup and eff > 0 then
            Each(DoHealTaken, dg, eff, who)
            Push(dg, "h", eff, key, who, crit, now)
        end
        M.dirty = true
        return
    elseif event == "SPELL_AURA_APPLIED" or event == "SPELL_AURA_REMOVED" then
        local auraType
        id, key, school, auraType = ...
        if not key then return end
        local on = event == "SPELL_AURA_APPLIED"
        if SHIELDS[key] and dgroup then
            local l = Sub(shields, dg)
            for i = #l, 1, -1 do
                if l[i].spell == key and l[i].srcG == sg then tremove(l, i) end
            end
            if on and sa then l[#l + 1] = { src = sa, srcG = sg, spell = key, id = id } end
        end
        if DB().auras then
            if auraType == "BUFF" and dgroup then
                if on then AuraApply(dg, key, id, "BUFF", dg, now) else AuraRemove(dg, key, dg, now) end
            elseif auraType == "DEBUFF" and sa and not petName and hostile then
                if on then AuraApply(sa, key, id, "DEBUFF", dg, now) else AuraRemove(sa, key, dg, now) end
            end
        end
        return
    elseif not live or not sa then
        return
    elseif event == "SPELL_INTERRUPT" then
        local _, _, _, _, xname = ...
        Each(DoUtil, sa, "int", xname)
        M.dirty = true
        return
    elseif event == "SPELL_DISPEL" or event == "SPELL_STOLEN" then
        local _, _, _, _, xname = ...
        Each(DoUtil, sa, "disp", xname)
        M.dirty = true
        return
    elseif event == "SPELL_AURA_BROKEN" or event == "SPELL_AURA_BROKEN_SPELL" then
        if hostile then
            local _, aname = ...
            Each(DoUtil, sa, "cc", aname)
            M.dirty = true
        end
        return
    elseif event == "SPELL_RESURRECT" then
        Each(DoUtil, sa, "rez", dn)
        M.dirty = true
        return
    elseif event == "SPELL_CAST_SUCCESS" then
        local _, sname = ...
        if not petName and sname and DEFS[sname] then
            Each(DoUtil, sa, "def", sname)
            M.dirty = true
        end
        return
    else
        return
    end

    -- Daño y fallos. Fuera de pelea solo cuenta tu daño suelto a enemigos
    -- (un tic que llega despues del combate), que va a la ultima pelea.
    if amount then
        if live then
            CheckBoss(live, dg)
            CheckBoss(live, sg)
            if absorbed and absorbed > 0 and dgroup then Absorbed(dg, dn, absorbed, now) end
        end
        if amount <= 0 then return end
        if sa then
            if hostile then
                if live or data.segs[1] then
                    Each(DoDamage, sa, petName, key, id, school, amount, crit, periodic, dn, now)
                end
            elseif live and dgroup and dg ~= sa and dg ~= sg then
                Each(DoFF, sa, dn or "?", amount)   -- fuego amigo (no cuenta el daño a uno mismo)
            end
        end
        if dgroup and live then
            local src = (event ~= "ENVIRONMENTAL_DAMAGE") and sn or nil
            Each(DoTaken, dg, key, id, school, amount, crit, src, now)
            Push(dg, "d", amount, key, src, crit, now)
        elseif dgroup then
            Push(dg, "d", amount, key, sn, crit, now)
        end
    else
        if missType == "ABSORB" and dgroup then Absorbed(dg, dn, extra, now) end
        if sa and hostile and live then
            Each(DoMiss, sa, petName, key, id, school, missType)
        end
    end
    M.dirty = true
end

---------------------------------------------------------------------------
-- Carga, eventos y reloj
---------------------------------------------------------------------------
local function CloseAuras(seg)
    for _, a in pairs(seg.actors or {}) do
        for _, e in pairs(a.auras or {}) do e.since = nil end
    end
end

local function LoadData()
    ForeverHUDMeterDB = ForeverHUDMeterDB or {}
    data = ForeverHUDMeterDB
    if data.v ~= 2 then
        -- Datos del medidor viejo (solo tuyo): no sirven para el nuevo
        wipe(data)
        data.v = 2
    end
    if type(data.segs) ~= "table" then data.segs = {} end
    if type(data.total) ~= "table" then data.total = NewTotal() end
    for _, s in ipairs(data.segs) do
        s.dur = s.dur or 0
        s.actors = s.actors or {}
        s.enemies = s.enemies or {}
        s.deaths = s.deaths or {}
        CloseAuras(s)
    end
    data.total.actors = data.total.actors or {}
    data.total.enemies = data.total.enemies or {}
    data.total.deaths = data.total.deaths or {}
    CloseAuras(data.total)
end

local ev = CreateFrame("Frame")
M.frame = ev
local outSince

function M:Enable(on)
    if on then
        ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    else
        ev:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        if live then EndFight(GetTime()) end
    end
end

function M:Init()
    if data then return end
    playerGUID = UnitGUID("player")
    LoadSpellNames()
    LoadData()
    RefreshRoster()
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_LOGOUT", "PARTY_MEMBERS_CHANGED",
        "RAID_ROSTER_UPDATE", "UNIT_PET", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ADDON_LOADED" }) do
        ev:RegisterEvent(e)
    end
    self:Enable(DB().enabled)
end

ev:SetScript("OnEvent", function(_, event, ...)
    if not data then return end
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local ok, err = pcall(OnCombatLog, select(2, ...))
        if not ok and not M.errShown then
            M.errShown = true
            H:Print("|cffff4040ERROR en el medidor:|r " .. tostring(err))
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        StartFight(GetTime())
    elseif event == "PLAYER_LOGOUT" then
        if live then EndFight(GetTime()) end
        if not DB().keep then
            data.segs = {}
            data.total = NewTotal()
        end
    elseif event == "ADDON_LOADED" then
        if (...) == "ForeverHUD_Dungeons" then bossNpc = nil end
    else
        RefreshRoster()
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then bossNpc = nil end
    end
end)

local acc = 0
ev:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed
    if acc < 0.25 or not data then return end
    acc = 0
    if not live then outSince = nil return end
    local now = GetTime()
    -- Jefe por los marcos de jefe (boss1-4)
    if not live.boss then
        for i = 1, 4 do
            if UnitExists("boss" .. i) then
                live.boss = UnitName("boss" .. i)
                break
            end
        end
    end
    if GroupInCombat() then
        outSince = nil
    else
        outSince = outSince or now
        if now - outSince >= 1 then
            EndFight(outSince)
            outSince = nil
        end
    end
    M.dirty = true
end)

-- Para el simulador
M._OnCombatLog = OnCombatLog
M._EndFight = EndFight
M._StartFight = StartFight
M._RefreshRoster = RefreshRoster
