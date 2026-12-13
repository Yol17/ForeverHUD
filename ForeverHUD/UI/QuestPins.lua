-- ForeverHUD - UI\QuestPins.lua
-- Etapa 10: misiones en el mapa, al estilo Questie, con la base de
-- ForeverHUD_Quests (datos de Questie-335, GPLv3, en español; addon aparte).
-- v1.36.0 (maqueta B2 elegida por el usuario):
--   mapa      ! para tomar (celeste: repetible o diaria; gris: nivel bajo), ? para
--             entregar, un número de color por misión y, de la elegida, los
--             puntos donde está cada PNJ u objeto (v1.36.1: sin zona sombreada);
--   pestañas  (v1.38.0) Ahora, Toda la zona, Buscar y Diario;
--   lista     tus misiones de la zona, las de otras zonas y las que podés tomar;
--   paneles   objetivos con su progreso, recompensa y descripción;
--   minimapa  ! ? y puntos cercanos;
--   ayudas    (v1.37.0) aceptar y entregar solo, avisos, sonidos, progreso de
--             los compañeros y marca en las nameplates;
--   tooltips  en bichos, objetos del mundo e ítems: para qué misión sirven.
-- Las reglas de qué misión se puede tomar siguen las de Questie (previas,
-- excluyentes, madre e hija, siguiente de la cadena, reputación, profesión...);
-- el código es propio. Las marcas se dibujan con H.Map (WorldMap.lua).

local H = ForeverHUD
local F = {}
H:RegisterFeature("quests", F)

local floor, format, ipairs, pairs, min, max, sqrt = math.floor, string.format, ipairs, pairs, math.min, math.max, math.sqrt
local band = bit and bit.band

H.defaults.quests = {
    available = true,    -- ! misiones para tomar
    lowLevel = false,    -- ! grises (de nivel bajo)
    repeatable = true,   -- ! celestes (repetibles y diarias)
    turnIn = true,       -- ? entregas
    objectives = true,   -- puntos y números de los objetivos
    allDots = false,     -- puntos de todas las misiones a la vez (no solo la elegida)
    minimap = true,
    minimapDots = true,
    tooltips = true,
    others = false,      -- lista: misiones de otras zonas desplegadas
    hidden = {},         -- misiones que escondiste (Mayús + clic en un !)
    gather = { ore = true, herb = true, chest = false, fish = false, only = true, record = true, minimap = true, off = {} }, -- v1.40.0
    gathered = {},       -- lo que juntaste: [mapa] = { { tipo, x, y, veces, cuándo }, ... }
    places = { vuelo = true, posada = true, buzon = true, establo = true, reparar = false, vende = true, prof = false,
        clase = true, banco = true, subasta = true, rutas = true }, -- botón "Lugares" del mapa (v1.39.0)
    diary = {},          -- diario: lo que aceptaste, entregaste, tus niveles y notas
    done = {},           -- última lista de misiones hechas que mandó el servidor
}
local function DB() return H.db.quests end

local ICON_AVAIL = "Interface\\GossipFrame\\AvailableQuestIcon"
local ICON_TURNIN = "Interface\\GossipFrame\\ActiveQuestIcon"
local DOT = "Interface\\AddOns\\ForeverHUD\\Media\\Dot"

-- Un color por misión: distintos también en claridad, sin el amarillo de ! y ?
local COLORS = {
    { 1, 0.35, 0.28 }, { 0.22, 0.86, 1 }, { 0.58, 0.94, 0.24 }, { 1, 0.48, 0.85 }, { 1, 0.62, 0.20 }, { 0.55, 0.62, 1 },
    { 0.20, 0.90, 0.65 }, { 0.80, 0.50, 1 }, { 1, 0.75, 0.70 }, { 0.75, 0.90, 1 }, { 0.80, 0.80, 0.45 }, { 0.90, 0.90, 0.90 },
}

local RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16, Tauren = 32, Gnome = 64, Troll = 128,
    BloodElf = 512, Draenei = 1024 }
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64,
    MAGE = 128, WARLOCK = 256, DRUID = 1024 }
-- Profesión -> hechizo que da su nombre en el idioma del cliente
local SKILL_SPELL = { [171] = 2259, [164] = 2018, [333] = 7411, [202] = 4036, [182] = 2366, [165] = 2108, [186] = 2575,
    [197] = 3908, [185] = 2550, [129] = 3273, [356] = 7620, [755] = 25229, [773] = 45357, [393] = 8613 }

local rev = 0            -- sube cada vez que cambia algo que afecta a las marcas
local states = {}        -- estado por mapa (se arma de nuevo cuando cambia rev)
local X = {}             -- ayudas (v1.37.0, más abajo): avisos, sonidos, compañeros, nameplates
local T = { tab = "now" }  -- pestañas de la lista (v1.38.0)
local Refresh            -- vuelve a dibujar (se define abajo)
local availRev = 0       -- ídem, solo para las que se pueden tomar
local availOf = {}       -- por mapa: { rev, lista, cantidad }
local function DirtyOwn() -- cambió qué falta en tus misiones
    rev = rev + 1
    states = {}
end
local function Dirty()    -- cambió también lo que podés tomar
    availRev = availRev + 1
    DirtyOwn()
end

---------------------------------------------------------------------------
-- Base de datos
---------------------------------------------------------------------------
local Q, N, O, I, MAPS
local failed
local startersIn = {}    -- [mapa] = { { tipo, id, lugares, misiones, clave }, ... }
local starterOf          -- ["n123"] = { id de misión, ... }
local function Data()
    if Q then return true end
    if failed then return false end
    local ok, reason = LoadAddOn("ForeverHUD_Quests")
    local db = ForeverHUDQuestsDB
    if not ok or not db or not db.quests or not db.npcs or not db.objects or not db.items then
        failed = true
        if reason == "MISSING" then
            H:Print("falta la carpeta |cffe6c34cForeverHUD_Quests|r en Interface\\AddOns (viene en el mismo zip). " ..
                "Si la acabás de copiar, cerrá el juego y volvé a abrirlo.")
        elseif reason == "DISABLED" then
            H:Print("ForeverHUD_Quests está desactivado: activalo en la pantalla de personajes > AddOns.")
        else
            H:Print("no se pudo cargar ForeverHUD_Quests (" .. tostring(reason) .. ").")
        end
        return false
    end
    Q, N, O, I = db.quests, db.npcs, db.objects, db.items
    MAPS = db.maps or {}
    if not db.maps then
        H:Print("la carpeta |cffe6c34cForeverHUD_Quests|r es de una versión anterior: reemplazala por la del zip.")
    end
    starterOf = {}
    for qid, q in pairs(Q) do
        for f = 6, 7 do
            if q[f] then
                for _, id in ipairs(q[f]) do
                    local k = (f == 6 and "n" or "o") .. id
                    local t = starterOf[k]
                    if not t then t = {}; starterOf[k] = t end
                    t[#t + 1] = qid
                end
            end
        end
    end
    for _, t in pairs(starterOf) do table.sort(t) end
    Dirty()
    return true
end

local function Entity(kind, id) if kind == "n" then return N[id] end return O[id] end
local function Spots(kind, id, key)
    local e = Entity(kind, id)
    local sp = e and e[kind == "n" and 5 or 2]
    return sp and sp[key]
end
local function Name(kind, id)
    local e = Entity(kind, id)
    return e and e[1] or "?"
end

---------------------------------------------------------------------------
-- Registro de misiones
---------------------------------------------------------------------------
local log, logOrder = {}, {}   -- [id] = { id, title, level, index, complete, failed, zone, boards = { { texto, listo, tipo } } }
local logSig
local ignoreUntil = 0

local function ScanLog()
    local new, order, zone, found = {}, {}, nil, 0
    local collapsed = {}
    local n, total = GetNumQuestLogEntries()
    for i = 1, n or 0 do
        local title, level, _, _, header, isCollapsed, complete, daily, id = GetQuestLogTitle(i)
        if header then
            zone = title
            if isCollapsed then collapsed[title] = true end
        elseif title then
            found = found + 1
            if not id or id == 0 then
                local link = GetQuestLink and GetQuestLink(i)
                id = link and tonumber(link:match("quest:(%d+)"))
            end
            if id then
                local boards = {}
                for j = 1, (GetNumQuestLeaderBoards(i) or 0) do
                    local text, kind, finished = GetQuestLogLeaderBoard(j, i)
                    boards[#boards + 1] = { text or "", finished and true or false, kind }
                end
                local done = complete == 1
                if not done and complete ~= -1 then
                    done = true
                    for _, b in ipairs(boards) do if not b[2] then done = false; break end end
                    -- sin objetivos: se entrega directo, salvo que falte el oro que pide
                    if done and #boards == 0 and GetQuestLogRequiredMoney and (GetQuestLogRequiredMoney(i) or 0) > GetMoney() then
                        done = false
                    end
                end
                new[id] = { id = id, title = title, level = level, index = i, complete = done, failed = complete == -1,
                    zone = zone, daily = daily, boards = boards }
                order[#order + 1] = id
            end
        end
    end
    return new, order, found, total or found, collapsed
end

-- El lugar en el registro cambia al plegar o entregar: se busca siempre de nuevo
local function LogIndex(id)
    for i = 1, (GetNumQuestLogEntries()) do
        local _, _, _, _, header, _, _, _, qid = GetQuestLogTitle(i)
        if not header and qid == id then return i end
    end
end

-- El juego no devuelve las misiones de las zonas plegadas en el registro: se
-- despliegan un instante, se hace lo que haga falta y se vuelven a plegar. Es
-- lento (Blizzard redibuja el seguimiento cada vez): solo cuando es necesario.
local function WithOpenLog(fn)
    local collapsed
    for i = 1, (GetNumQuestLogEntries()) do
        local title, _, _, _, header, isCollapsed = GetQuestLogTitle(i)
        if header and isCollapsed then collapsed = collapsed or {}; collapsed[title] = true end
    end
    if not collapsed or not ExpandQuestHeader or not CollapseQuestHeader then return fn() end
    ignoreUntil = GetTime() + 1
    local sel = GetQuestLogSelection and GetQuestLogSelection() or 0
    local selQuest = sel > 0 and select(9, GetQuestLogTitle(sel))
    ExpandQuestHeader(0)
    local ok, err = pcall(fn)
    for i = (GetNumQuestLogEntries()), 1, -1 do
        local title, _, _, _, header = GetQuestLogTitle(i)
        if header and collapsed[title] then CollapseQuestHeader(i) end
    end
    if selQuest and SelectQuestLogEntry then
        for i = 1, (GetNumQuestLogEntries()) do
            if select(9, GetQuestLogTitle(i)) == selQuest then SelectQuestLogEntry(i); break end
        end
    end
    if not ok then error(err, 0) end
end

-- Lee el registro. Si cambió solo un número (lo de cada baja), se anota en el
-- lugar y no se recalcula nada; si cambió qué falta hacer, se recalculan tus
-- misiones; si tomaste o dejaste una, también las que podés tomar.
local logTotal = 0
local logStale = false     -- hay misiones de zonas plegadas sin releer
local function ReadLog(force)
    local new, order, found, total = ScanLog()
    if found < total then
        local known = not force and logSig ~= nil and total == logTotal
        if known then
            for id in pairs(new) do if not log[id] then known = false end end
            if #logOrder ~= total then known = false end
        end
        if known then -- las plegadas quedan como estaban
            for _, id in ipairs(logOrder) do if not new[id] then new[id] = log[id] end end
            logStale = true
        else
            WithOpenLog(function() new, order = ScanLog() end)
            logStale = false
        end
    else
        logStale = false
    end
    logTotal = total

    local first = logSig == nil
    logSig = true
    local old = log
    local same, finish, text = true, false, false
    for id in pairs(old) do if not new[id] then same = false end end
    for id, st in pairs(new) do
        local o = old[id]
        if not o or o.failed ~= st.failed or #o.boards ~= #st.boards then
            same = false
        elseif o ~= st then
            if o.complete ~= st.complete then finish = true end
            for i, b in ipairs(st.boards) do
                if b[2] ~= o.boards[i][2] then finish = true end
                if b[1] ~= o.boards[i][1] then text = true end
            end
        end
    end
    if same and not finish and not text then return false end
    if not first then X.LogChanged(old, new) end
    -- se conservan las tablas de antes: las marcas ya calculadas apuntan a ellas
    for id, st in pairs(new) do
        local o = old[id]
        if o and o ~= st and #o.boards == #st.boards then
            for k, v in pairs(st) do if k ~= "boards" then o[k] = v end end
            for i, b in ipairs(st.boards) do o.boards[i][1], o.boards[i][2], o.boards[i][3] = b[1], b[2], b[3] end
            new[id] = o
        end
    end
    log = new
    if not same then
        logOrder = order
        Dirty()
    elseif finish then
        DirtyOwn()
    end
    return true
end

-- Avance de una misión de una zona plegada: se toma del aviso del juego
-- ("Vrykul asesinado: 10/15"), sin desplegar el registro
X.Message = function(msg)
    if not logStale and logTotal == 0 then return end
    local name, have, need = msg:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)")
    if not name then return end
    for _, st in pairs(log) do
        for _, b in ipairs(st.boards) do
            local n2, _, need2 = b[1]:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)")
            if n2 == name and need2 == need and not b[2] and not LogIndex(st.id) then
                if tonumber(have) >= tonumber(need) then return true end -- terminado: releer todo
                b[1] = format("%s: %s/%s", name, have, need)
                Refresh()
            end
        end
    end
end

---------------------------------------------------------------------------
-- ¿Qué misiones se pueden tomar?
---------------------------------------------------------------------------
local done = {}           -- [id] = true
local doneReady = false
local doneCount = 0
local reps = {}           -- [facción] = valor
local skills = {}         -- [nombre] = nivel
local raceBit, classBit

local repLimits           -- [facción] = { [valor] = true }: los que pide alguna misión
local function ReadReps()
    if not repLimits and Q then
        repLimits = {}
        for _, q in pairs(Q) do
            for _, r in ipairs({ q[21] and q[21].minRep or false, q[21] and q[21].maxRep or false }) do
                if r then repLimits[r[1]] = repLimits[r[1]] or {}; repLimits[r[1]][r[2]] = true end
            end
        end
    end
    local ids = ForeverHUDQuestsDB and ForeverHUDQuestsDB.factions
    if not ids or not GetNumFactions then return end
    if ReputationFrame and ReputationFrame:IsShown() and next(reps) then return end
    local closed = {}
    for i = 1, GetNumFactions() do
        local name, _, _, _, _, _, _, _, _, isCollapsed = GetFactionInfo(i)
        if name and isCollapsed then closed[name] = true end
    end
    if next(closed) then
        ignoreUntil = GetTime() + 1
        ExpandFactionHeader(0)
    end
    local changed
    for i = 1, GetNumFactions() do
        local name, _, _, _, _, value, _, _, header, _, hasRep = GetFactionInfo(i)
        local id = name and ids[name]
        if id and (not header or hasRep) then
            -- solo importa si cruzó lo que pide alguna misión (cada baja da reputación)
            local was = reps[id]
            if not was then
                changed = true
            elseif was ~= value and repLimits and repLimits[id] then
                for lim in pairs(repLimits[id]) do if (was >= lim) ~= (value >= lim) then changed = true end end
            end
            reps[id] = value
        end
    end
    if next(closed) then
        for i = GetNumFactions(), 1, -1 do
            local name, _, _, _, _, _, _, _, header = GetFactionInfo(i)
            if header and closed[name] then CollapseFactionHeader(i) end
        end
    end
    if changed then Dirty() end
end

local function ReadSkills()
    if not GetNumSkillLines then return end
    local prof = {} -- solo profesiones: las armas suben peleando
    for _, sp in pairs(SKILL_SPELL) do local name = GetSpellInfo(sp); if name then prof[name] = true end end
    for i = 1, GetNumSkillLines() do
        local name, header, _, rank = GetSkillLineInfo(i)
        if name and not header and prof[name] and skills[name] ~= rank then skills[name] = rank; Dirty() end
    end
end

local function AnyDone(t)
    for _, p in ipairs(t) do if done[p] then return true end end
    return false
end

-- Devuelve: se puede, es de nivel bajo, es repetible
local function Available(id, q, level)
    if done[id] or (log[id] and not log[id].failed) or DB().hidden[id] then return false end
    if q[3] and q[3] > level then return false end
    if q[4] and q[4] ~= 0 and band(q[4], raceBit) == 0 then return false end
    if q[5] and q[5] ~= 0 and band(q[5], classBit) == 0 then return false end
    if q[15] then
        if not AnyDone(q[15]) then return false end
    elseif q[14] then
        -- todas hechas; vale también haber hecho una que excluye a esa
        for _, p in ipairs(q[14]) do
            if not done[p] then
                local e = Q[p] and Q[p][16]
                if not e or not AnyDone(e) then return false end
            end
        end
    end
    if q[16] then for _, e in ipairs(q[16]) do if done[e] or log[e] then return false end end end
    if q[18] then
        local sp = SKILL_SPELL[q[18][1]]
        local name = sp and GetSpellInfo(sp)
        if not name or (skills[name] or 0) < (q[18][2] or 1) then return false end
    end
    local x = q[21]
    if x then
        if x.parent and not log[x.parent] then return false end
        if x.next and (done[x.next] or log[x.next]) then return false end
        if x.maxLvl and level > x.maxLvl then return false end
        if x.minRep and (not reps[x.minRep[1]] or reps[x.minRep[1]] < x.minRep[2]) then return false end
        if x.maxRep and (not reps[x.maxRep[1]] or reps[x.maxRep[1]] >= x.maxRep[2]) then return false end
        if x.spell and IsSpellKnown then
            local known = IsSpellKnown(math.abs(x.spell))
            if (x.spell > 0 and not known) or (x.spell < 0 and known) then return false end
        end
    end
    local low = q[2] and q[2] > 0 and q[2] < level - (GetQuestGreenRange and GetQuestGreenRange() or 8)
    return true, low and true or false, q[19] and true or false
end

local function Level(q) return (q[2] and q[2] > 0) and q[2] or (UnitLevel("player") or 1) end
-- Tipo de misión (v1.41.0): mazmorra, banda, élite... { nombre, color en tooltip, color en pergamino }
T.TAGS = { [1] = { "Élite", "ffd24a", "8a5200" }, [41] = { "JcJ", "d38cff", "5a2a8e" }, [62] = { "Banda", "ff8040", "a3330e" },
    [81] = { "Mazmorra", "6fb6ff", "1f4f9e" }, [82] = { "Evento", "7fe07f", "1d6b1d" }, [83] = { "Legendaria", "ff9b30", "8a4a00" },
    [84] = { "Escolta", "a0e0ff", "2a6a8a" }, [85] = { "Heroica", "d38cff", "5a2a8e" }, [88] = { "Banda (10)", "ff8040", "a3330e" },
    [89] = { "Banda (25)", "ff8040", "a3330e" } }
-- " (Mazmorra)" con color; dark: para el pergamino de la lista
T.DAILY = { "Diaria", "6fd0ff", "1d6b8a" }
T.WEEKLY = { "Semanal", "6fd0ff", "1d6b8a" }
-- (v1.41.1) también diaria y semanal (marcas de la misión: 4096 y 32768)
T.Period = function(qid)
    local q = Q and Q[qid]
    local f = q and q[21] and q[21].flags
    if f and band(f, 4096) > 0 then return T.DAILY end
    if f and band(f, 32768) > 0 then return T.WEEKLY end
end
T.Tag = function(qid, dark)
    local t = ForeverHUDQuestsDB and ForeverHUDQuestsDB.tags and ForeverHUDQuestsDB.tags[qid]
    local d, p = t and T.TAGS[t], T.Period(qid)
    if not d and not p then return "" end
    local out = ""
    for _, e in ipairs({ d or false, p or false }) do
        if e then out = out .. format("|cff%s%s|r", dark and e[3] or e[2], (out == "" and "" or ", ") .. e[1]) end
    end
    return " (" .. out .. ")"
end

local function QuestLine(qid)
    local q = Q[qid]
    if not q then return "?" end
    return format("|cffffd100[%s]|r %s", Level(q), q[1] or "?") .. T.Tag(qid)
end

---------------------------------------------------------------------------
-- Objetivos: de cada misión, qué PNJ u objetos sirven y cuánto falta
---------------------------------------------------------------------------
local function Board(st, name)
    if not name or name == "" then return end
    for _, b in ipairs(st.boards) do if b[1]:find(name, 1, true) then return b end end
end

-- Línea del registro que corresponde a un objetivo (por nombre; si no coincide,
-- la única que haya de ese tipo)
local function BoardFor(st, name, kind)
    local b = Board(st, name)
    if b then return b end
    local one, count = nil, 0
    for _, v in ipairs(st.boards) do if v[3] == kind then one = v; count = count + 1 end end
    if count == 1 then return one end
    if count == 0 and #st.boards == 1 then return st.boards[1] end
    if count > 1 then
        for _, v in ipairs(st.boards) do if v[3] == kind and not v[2] then return nil, false end end
        return nil, true -- todas las de ese tipo están listas
    end
end

-- each(tipo "n"/"o"/nil, id, renglón del registro, nombre, lugares propios)
local function EachTarget(qid, st, each)
    local q = Q[qid]
    if not q then return end
    local function go(kind, id, name, bkind, spots)
        local b, allDone
        if st then b, allDone = BoardFor(st, name, bkind) end
        if (b and b[2]) or allDone then return end
        each(kind, id, b, name, spots)
    end
    if q[11] then for _, id in ipairs(q[11]) do go("n", id, Name("n", id), "monster") end end
    if q[12] then for _, id in ipairs(q[12]) do go("o", id, Name("o", id), "object") end end
    if q[13] then
        for _, iid in ipairs(q[13]) do
            local it = I[iid]
            if it then
                if it[2] then for _, id in ipairs(it[2]) do go("n", id, it[1], "item") end end
                if it[3] then for _, id in ipairs(it[3]) do go("o", id, it[1], "item") end end
                if not it[2] and not it[3] and it[4] then for _, id in ipairs(it[4]) do go("n", id, it[1], "item") end end
            end
        end
    end
    local x = q[21]
    if x then
        if x.trig then go(nil, nil, "", "event", x.trig) end
        if x.extra then
            for _, e in ipairs(x.extra) do
                if e[2] then each(nil, nil, nil, e[1], e[2]) end
                if e[3] then for _, id in ipairs(e[3]) do each("n", id, nil, Name("n", id)) end end
                if e[4] then for _, id in ipairs(e[4]) do each("o", id, nil, Name("o", id)) end end
            end
        end
    end
end

-- Todos los puntos de una misión en un mapa: { { x, y, nombre, progreso }, ... }
local pointsOf = {}      -- [misión] = { [mapa] = { firma, puntos } }
local function QuestPoints(qid, st, key)
    local sig = "?"
    if st then
        sig = ""
        for _, b in ipairs(st.boards) do sig = sig .. (b[2] and "1" or "0") end
    end
    local cache = pointsOf[qid]
    if not cache then cache = {}; pointsOf[qid] = cache end
    local c = cache[key]
    if c and c[1] == sig and c[3] == st then return c[2] end
    local out = {}
    cache[key] = { sig, out, st }
    EachTarget(qid, st, function(kind, id, b, name, spots)
        local pts = spots and spots[key]
        if kind then pts = Spots(kind, id, key) end
        if not pts then return end
        local who = kind and Name(kind, id) or name
        if who == "" then who = "Lugar para explorar" end
        for i = 1, #pts - 1, 2 do out[#out + 1] = { pts[i] / 1000, pts[i + 1] / 1000, who, b } end
    end)
    return out
end

-- Saca los que quedarían pegados (distancia en partes del ancho del mapa)
local function Thin(pts, d, limit)
    local ck = d .. ":" .. limit
    if pts.thin and pts.thin[ck] then return pts.thin[ck] end
    local out
    repeat
        out = {}
        local d2 = d * d
        for _, p in ipairs(pts) do
            local ok = true
            for i = 1, #out do
                local o = out[i]
                local dx, dy = p[1] - o[1], (p[2] - o[2]) * 0.667
                if dx * dx + dy * dy < d2 then ok = false; break end
            end
            if ok then out[#out + 1] = p end
        end
        d = d * 1.35
    until #out <= limit
    pts.thin = pts.thin or {}
    pts.thin[ck] = out
    return out
end

-- Dónde va el número: el punto con más vecinos, así cae en el grupo más grande
local function Center(pts)
    if pts.center then return pts.center end
    local best, bn
    for i = 1, #pts, max(1, floor(#pts / 60)) do
        local p, n = pts[i], 0
        for _, o in ipairs(pts) do
            local dx, dy = p[1] - o[1], p[2] - o[2]
            if dx * dx + dy * dy < 0.0016 then n = n + 1 end
        end
        if not bn or n > bn then best, bn = p, n end
    end
    pts.center = best
    return best
end

---------------------------------------------------------------------------
-- Estado de un mapa: tus misiones ahí y las que podés tomar
---------------------------------------------------------------------------
local function MapKey()
    if not GetCurrentMapAreaID then return nil end
    local id = GetCurrentMapAreaID()
    if not id or id <= 0 then return nil end
    return id * 10 + (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0)
end

local function Enders(qid, key)
    local q, out = Q[qid], {}
    if not q then return out end
    for f = 9, 10 do
        local kind = f == 9 and "n" or "o"
        if q[f] then
            for _, id in ipairs(q[f]) do
                local pts = Spots(kind, id, key)
                if pts and pts[1] then out[#out + 1] = { pts[1] / 1000, pts[2] / 1000, Name(kind, id), kind, id } end
            end
        end
    end
    return out
end

local function StartersIn(key)
    local l = startersIn[key]
    if l then return l end
    l = {}
    for k, list in pairs(starterOf) do
        local kind, id = k:sub(1, 1), tonumber(k:sub(2))
        local pts = Spots(kind, id, key)
        if pts and pts[1] then l[#l + 1] = { kind, id, pts, list, k } end
    end
    startersIn[key] = l
    return l
end

local FillAvail
local function State(key)
    if states[key] then return states[key] end
    local s = { own = {}, avail = {}, quests = 0 }
    states[key] = s
    raceBit = RACE_BIT[select(2, UnitRace("player"))] or 0
    classBit = CLASS_BIT[select(2, UnitClass("player"))] or 0
    for _, qid in ipairs(logOrder) do
        local st = log[qid]
        local pts = not st.complete and QuestPoints(qid, st, key) or {}
        local ends = Enders(qid, key)
        if #pts > 0 or (st.complete and #ends > 0) then
            local e = { id = qid, st = st, pts = pts, ends = ends }
            s.own[#s.own + 1] = e
        end
    end
    local n = 0
    for _, e in ipairs(s.own) do
        if not e.st.complete then
            n = n + 1
            e.n = n
            e.color = COLORS[(n - 1) % #COLORS + 1]
        end
    end
    local c = availOf[key]
    if not c or c[1] ~= availRev then
        FillAvail(s, key)
        availOf[key] = { availRev, s.avail, s.quests }
    else
        s.avail, s.quests = c[2], c[3]
    end
    return s
end

-- para tomar, juntando los dadores que están pegados
FillAvail = function(s, key)
    local db, level = DB(), UnitLevel("player") or 1
    for _, v in ipairs(StartersIn(key)) do
        local kind, id, pts, list, k = v[1], v[2], v[3], v[4], v[5]
        do
            local qs, allLow, allRep = {}, true, true
            for _, qid in ipairs(list) do
                local ok, low, rep = Available(qid, Q[qid], level)
                if ok and (not low or db.lowLevel) and (not rep or db.repeatable) then
                    qs[#qs + 1] = { id = qid, low = low, rep = rep, who = Name(kind, id) }
                    if not low then allLow = false end
                    if not rep then allRep = false end
                end
            end
            if #qs > 0 then
                local x, y = pts[1] / 1000, pts[2] / 1000
                local g
                for _, o in ipairs(s.avail) do
                    local dx, dy = x - o.x, (y - o.y) * 0.667
                    if dx * dx + dy * dy < 0.00016 then g = o; break end
                end
                if not g then
                    g = { x = x, y = y, quests = {}, seen = {}, low = true, rep = true, key = k }
                    s.avail[#s.avail + 1] = g
                end
                for _, v in ipairs(qs) do
                    if not g.seen[v.id] then
                        g.seen[v.id] = true
                        g.quests[#g.quests + 1] = v
                        s.quests = s.quests + 1
                    end
                end
                g.low = g.low and allLow
                g.rep = g.rep and allRep
                if k < g.key then g.key = k end
            end
        end
    end
    for _, g in ipairs(s.avail) do
        table.sort(g.quests, function(a, b) if a.who ~= b.who then return a.who < b.who end return a.id < b.id end)
    end
    table.sort(s.avail, function(a, b) return a.key < b.key end)
end

---------------------------------------------------------------------------
-- Misión elegida
---------------------------------------------------------------------------
local selId, selAvail      -- selAvail: está para tomar (no en tu registro)
local openGroup = {}       -- grupos de "para tomar" desplegados en la lista
local scrollTo

local function Select(id, avail)
    selId, selAvail = id, avail and true or false
    T.tab, T.other = "now", nil
    Refresh()
end

local function Hide(id)
    DB().hidden[id] = true
    Dirty()
    H:Print("no se muestra más |cffffd100" .. (Q[id] and Q[id][1] or id) ..
        "|r. Para volver a ver las escondidas: |cffe6c34c/fhud misiones mostrar|r.")
    Refresh()
end

-- La elegida tiene que estar en el mapa que se ve; si no, la primera
local function CheckSelection(s)
    if selId then
        if selAvail then
            for _, g in ipairs(s.avail) do if g.seen[selId] then return g end end
        elseif log[selId] then
            for _, e in ipairs(s.own) do if e.id == selId then return e end end
        end
    end
    local e = s.own[1]
    selId, selAvail = e and e.id or nil, false
    return e
end

---------------------------------------------------------------------------
-- Tooltips de las marcas
---------------------------------------------------------------------------
local function Wrap(tt, text) tt:AddLine(text, 0.86, 0.86, 0.86, true) end

local function AvailTip(g)
    return function(tt)
        local shift = IsShiftKeyDown()
        local who
        tt:SetText(g.quests[1].who, 0.3, 1, 0.3)
        who = g.quests[1].who
        for _, v in ipairs(g.quests) do
            if v.who ~= who then who = v.who; tt:AddLine(who, 0.3, 1, 0.3) end
            tt:AddDoubleLine(QuestLine(v.id), v.rep and "Repetible" or (v.low and "Nivel bajo" or "Disponible"), 1, 1, 1,
                v.rep and 0.4 or (v.low and 0.6 or 1), v.rep and 0.7 or (v.low and 0.6 or 0.82), v.rep and 1 or (v.low and 0.6 or 0))
            if shift then
                if Q[v.id][20] then Wrap(tt, Q[v.id][20]) end
                local nx, c = Q[v.id][21] and Q[v.id][21].next, 0
                if nx then tt:AddLine("Sigue en la cadena:", 0.7, 0.7, 0.7) end
                while nx and Q[nx] and c < 12 do
                    tt:AddLine("   " .. QuestLine(nx), 1, 1, 1)
                    nx = Q[nx][21] and Q[nx][21].next
                    c = c + 1
                end
            end
        end
        tt:AddLine(shift and "Mayús + clic: no mostrar más" or "Mayús: más detalles.  Clic: verla en la lista", 0.6, 0.6, 0.6)
    end
end

local function EndTip(name, list)
    return function(tt)
        tt:SetText(name, 0.3, 1, 0.3)
        for _, qid in ipairs(list) do tt:AddDoubleLine(QuestLine(qid), "Entregar", 1, 1, 1, 1, 0.82, 0) end
    end
end

local function DotTip(e, p)
    return function(tt)
        tt:SetText(p[3], 1, 0.82, 0)
        tt:AddLine(format("[%d] %s", Level(Q[e.id]), e.st.title) .. T.Tag(e.id), e.color[1], e.color[2], e.color[3])
        if p[4] then tt:AddLine(p[4][1], 1, 1, 1) end
        X.PartyLines(tt, e.id, p[4])
    end
end

local function NumTip(e)
    return function(tt)
        tt:SetText(format("[%d] %s", Level(Q[e.id]), e.st.title) .. T.Tag(e.id), e.color[1], e.color[2], e.color[3])
        for _, b in ipairs(e.st.boards) do
            if b[2] then tt:AddLine(b[1], 0.5, 0.5, 0.5) else tt:AddLine(b[1], 1, 1, 1) end
        end
        X.PartyLines(tt, e.id)
        tt:AddLine("Clic: ver dónde está cada objetivo", 0.6, 0.6, 0.6)
    end
end

---------------------------------------------------------------------------
-- Marcas del mapa
---------------------------------------------------------------------------
local function AvailColor(g)
    if g.low then return { 0.6, 0.6, 0.6 } end
    if g.rep then return { 0.45, 0.75, 1 } end
end

local curState, curSel
local GOLD = { 1, 0.80, 0.25 }

local function Pins()
    curState, curSel = nil, nil
    if not Data() then return end
    local key = MapKey()
    if not key then
        if T.other then T.Sel({ own = {}, avail = {} }) end
        return
    end
    local s = State(key)
    local sel
    if T.other then sel = T.Sel(s) else sel = CheckSelection(s) end
    curState, curSel = s, sel
    local db = DB()
    local out = {}

    if db.objectives then
        local taken = {}
        for _, e in ipairs(s.own) do
            if #e.pts > 0 then
                local mine = sel == e
                if mine or db.allDots then
                    for _, p in ipairs(Thin(e.pts, 0.0092, mine and 220 or 90)) do
                        out[#out + 1] = { x = p[1], y = p[2], size = 7, icon = DOT, color = e.color, level = mine and 4 or 3,
                            tip = DotTip(e, p), onClick = function(_, button)
                                if button ~= "LeftButton" or mine then return false end
                                Select(e.id)
                            end }
                    end
                end
                -- número, corrido un poco para que no tape los puntos ni otro número
                local c = Center(e.pts)
                local x, y = c[1], c[2]
                for _, p in ipairs(e.pts) do -- al borde del grupo, a la derecha
                    if p[1] > x and p[1] - c[1] < 0.09 and math.abs(p[2] - y) < 0.03 then x = p[1] end
                end
                x = x + 0.028
                if x > 0.98 then x = c[1] - 0.028 end
                local tries = 0
                repeat
                    local hit = false
                    for _, t in ipairs(taken) do
                        if math.abs(t[1] - x) < 0.026 and math.abs(t[2] - y) < 0.038 then hit = true end
                    end
                    if hit then y = y + 0.04 end
                    tries = tries + 1
                until not hit or tries > 10
                taken[#taken + 1] = { x, y }
                out[#out + 1] = { x = min(0.985, x), y = min(0.97, y), size = mine and 20 or 17, icon = DOT, color = e.color,
                    text = tostring(e.n), level = mine and 8 or 7, tip = NumTip(e), onClick = function(_, button)
                        if button ~= "LeftButton" then return false end
                        Select(e.id)
                    end }
            end
        end
        -- la que está para tomar y elegiste: adónde te va a mandar
        if selId and selAvail then
            for _, p in ipairs(Thin(QuestPoints(selId, nil, key), 0.0092, 220)) do
                out[#out + 1] = { x = p[1], y = p[2], size = 7, icon = DOT, color = GOLD, level = 4,
                    title = p[3], lines = { QuestLine(selId) } }
            end
        end
    end

    if db.available then
        for _, g in ipairs(s.avail) do
            out[#out + 1] = { x = g.x, y = g.y, size = sel == g and 24 or 18, icon = ICON_AVAIL, color = AvailColor(g), gray = g.low or g.rep, level = 9,
                tip = AvailTip(g), onClick = function(_, button)
                    if button ~= "LeftButton" then return false end
                    if IsShiftKeyDown() then Hide(g.quests[1].id); return end
                    openGroup[g.key] = true
                    scrollTo = g.quests[1].id
                    Select(g.quests[1].id, true)
                end }
        end
    end

    if db.turnIn then
        local at = {}
        for _, e in ipairs(s.own) do
            if e.st.complete then
                for _, p in ipairs(e.ends) do
                    local k = p[4] .. p[5]
                    if not at[k] then at[k] = { p = p, list = {} } end
                    local t = at[k]
                    t.list[#t.list + 1] = e.id
                end
            end
        end
        for _, t in pairs(at) do
            out[#out + 1] = { x = t.p[1], y = t.p[2], size = 20, icon = ICON_TURNIN, level = 10, tip = EndTip(t.p[3], t.list),
                onClick = function(_, button)
                    if button ~= "LeftButton" then return false end
                    Select(t.list[1])
                end }
        end
    end
    T.Routes(out, s, key)
    T.AddPins(out, s, key)
    return out
end

---------------------------------------------------------------------------
-- Ventana: lista de misiones, objetivos, recompensa y descripción
---------------------------------------------------------------------------
local INK, INK2, RED, GREEN = { 0.15, 0.09, 0.03 }, { 0.29, 0.20, 0.09 }, { 0.36, 0.10, 0.03 }, { 0.08, 0.38, 0.08 }
local ui

local function Text(parent, size, color, w)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, size)
    t:SetTextColor(color[1], color[2], color[3])
    t:SetJustifyH("LEFT")
    t:SetJustifyV("TOP")
    if w then t:SetWidth(w) end
    return t
end

local function Scroll(name, parent, x, y, w, h)
    local s = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
    s.scrollBarHideable = true
    s:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    s:SetWidth(w)
    s:SetHeight(h)
    local c = CreateFrame("Frame", name .. "Child", s)
    c:SetWidth(w)
    c:SetHeight(h)
    s:SetScrollChild(c)
    s.child = c
    local bar = _G[name .. "ScrollBar"]
    if bar then bar:Hide() end
    return s
end

local LIST_W = 262
local function Row(i)
    local r = ui.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, ui.list.child)
    r:SetWidth(LIST_W)
    r:RegisterForClicks("LeftButtonUp")
    r:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(1, 1, 1, 0.25)
    hl:SetPoint("TOPLEFT", r, "TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -3, 3)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 7, -6)
    r.num = r:CreateFontString(nil, "OVERLAY")
    r.num:SetFont(H.FONT, 11)
    r.num:SetTextColor(0.08, 0.05, 0.02)
    r.num:SetPoint("CENTER", r.icon, "CENTER", 0, 0)
    r.title = Text(r, 11, INK, LIST_W - 40)
    r.title:SetPoint("TOPLEFT", r, "TOPLEFT", 32, -7)
    r.lines = {}
    r:SetScript("OnClick", function(self) if self.onClick then self.onClick() end end)
    r:SetScript("OnEnter", function(self)
        if not self.tip then return end
        local tt = WorldMapTooltip or GameTooltip
        tt:SetOwner(self, "ANCHOR_LEFT")
        self.tip(tt)
        tt:Show()
    end)
    r:SetScript("OnLeave", function() (WorldMapTooltip or GameTooltip):Hide() end)
    ui.rows[i] = r
    return r
end

local function FillRow(r, y, selected, title, lines)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", 0, -y)
    if selected then
        r:SetBackdropColor(1, 0.90, 0.58, 1)
        r:SetBackdropBorderColor(0.85, 0.55, 0.05, 1)
    else
        r:SetBackdropColor(0.97, 0.92, 0.80, 0.95)
        r:SetBackdropBorderColor(0.62, 0.50, 0.30, 0.9)
    end
    r.title:SetText(title)
    local h = 7 + r.title:GetHeight()
    for i, l in ipairs(lines) do
        local t = r.lines[i]
        if not t then t = Text(r, 10, INK2, LIST_W - 40); r.lines[i] = t end
        t:SetText(l[1])
        local c = l[2] or INK2
        t:SetTextColor(c[1], c[2], c[3])
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", r, "TOPLEFT", 32, -h - 2)
        t:Show()
        h = h + t:GetHeight() + 2
    end
    for i = #lines + 1, #r.lines do r.lines[i]:Hide() end
    h = max(30, h + 7)
    r:SetHeight(h)
    r:Show()
    return y + h + 4
end

local function Badge(r, e)
    r.icon:SetWidth(19); r.icon:SetHeight(19)
    if e.n then
        r.icon:SetTexture(DOT)
        r.icon:SetVertexColor(e.color[1], e.color[2], e.color[3])
        r.num:SetText(e.n)
    else
        r.icon:SetTexture(ICON_TURNIN)
        r.icon:SetVertexColor(1, 1, 1)
        r.num:SetText("")
    end
end

local function Coords(p) return format("%d, %d", floor(p[1] * 100 + 0.5), floor(p[2] * 100 + 0.5)) end

-- Otra zona: al hacer clic, el mapa va a donde están sus objetivos o su entrega
local function FindMap(qid, st)
    local count, best = {}, nil
    local function add(sp, w)
        if not sp then return end
        for key, pts in pairs(sp) do
            count[key] = (count[key] or 0) + #pts * w
            if not best or count[key] > count[best] then best = key end
        end
    end
    if not st.complete then
        EachTarget(qid, st, function(kind, id, _, _, spots)
            if kind then local e = Entity(kind, id); add(e and e[kind == "n" and 5 or 2], 1) else add(spots, 1) end
        end)
    end
    if not best and Q[qid] then
        for f = 9, 10 do
            if Q[qid][f] then
                for _, id in ipairs(Q[qid][f]) do
                    local e = Entity(f == 9 and "n" or "o", id)
                    add(e and e[f == 9 and 5 or 2], 1)
                end
            end
        end
    end
    return best
end

local function GoTo(qid)
    local st = log[qid]
    local key = st and FindMap(qid, st)
    if not key then
        H:Print("la base no tiene el lugar de |cffffd100" .. (st and st.title or "?") .. "|r.")
        return
    end
    selId, selAvail, scrollTo = qid, false, qid
    SetMapByID(floor(key / 10) - 1)
    if key % 10 > 0 and SetDungeonMapLevel then SetDungeonMapLevel(key % 10) end
    Refresh()
end

local function DrawList()
    local s = curState
    local n, y = 0, 0
    local pos = {}
    local function next_()
        n = n + 1
        local r = Row(n)
        r.icon:SetDesaturated(nil)
        return r
    end
    local heads = 0
    local function head(text)
        heads = heads + 1
        local t = ui.heads[heads]
        if not t then t = Text(ui.list.child, 13, RED, LIST_W); ui.heads[heads] = t end
        t:SetText(text)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", 3, -y - 2)
        t:Show()
        y = y + 20
        return t
    end
    local here = {}
    head(format("Tus misiones en la zona (%d)", s and #s.own or 0))
    if not s or #s.own == 0 then
        local r = next_()
        r.icon:SetTexture(nil); r.num:SetText(""); r.onClick, r.tip = nil, nil
        y = FillRow(r, y, false, s and "Ninguna con objetivos en este mapa" or "Elegí una zona en el mapa", {})
    end
    if s then
        for _, e in ipairs(s.own) do
            here[e.id] = true
            local r, lines = next_(), {}
            if e.st.complete then
                lines[1] = { "Entregar a " .. (e.ends[1] and e.ends[1][3] or "?"), GREEN }
            elseif e.st.failed then
                lines[1] = { "Fallada: abandonala y volvé a tomarla", RED }
            else
                for _, b in ipairs(e.st.boards) do lines[#lines + 1] = { b[1], b[2] and GREEN or INK2 } end
            end
            Badge(r, e)
            r.tip = nil
            r.onClick = function() H:Sound("igMainMenuOptionCheckBoxOn"); Select(e.id) end
            pos[e.id] = y
            y = FillRow(r, y, not selAvail and selId == e.id, format("[%d] %s", Level(Q[e.id]), e.st.title) .. T.Tag(e.id, true), lines)
        end
    end

    -- misiones de otras zonas (plegadas)
    local rest = {}
    for _, qid in ipairs(logOrder) do if not here[qid] then rest[#rest + 1] = qid end end
    if #rest > 0 then
        local r = next_()
        r.icon:SetTexture(DB().others and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
        r.icon:SetVertexColor(1, 1, 1); r.icon:SetWidth(16); r.icon:SetHeight(16)
        r.num:SetText(""); r.tip = nil
        r.onClick = function() DB().others = not DB().others; Refresh() end
        y = FillRow(r, y, false, format("En otras zonas (%d)", #rest), {})
        if DB().others then
            for _, qid in ipairs(rest) do
                local st = log[qid]
                r = next_()
                r.icon:SetTexture(st.complete and ICON_TURNIN or DOT)
                r.icon:SetWidth(st.complete and 18 or 10); r.icon:SetHeight(st.complete and 18 or 10)
                if st.complete then r.icon:SetVertexColor(1, 1, 1) else r.icon:SetVertexColor(0.6, 0.6, 0.6) end
                r.num:SetText(""); r.tip = nil
                r.onClick = function() GoTo(qid) end
                y = FillRow(r, y, false, format("[%d] %s", st.level or 0, st.title) .. T.Tag(qid, true),
                    { { (st.zone or "") .. (st.complete and " · lista para entregar" or ""), st.complete and GREEN or INK2 } })
            end
        end
    end

    -- para tomar
    if s and DB().available then
        y = y + 4
        head(format("Para tomar en la zona (%d)", s.quests))
        local px, py = GetPlayerMapPosition("player")
        local list = {}
        for _, g in ipairs(s.avail) do
            local dx, dy = g.x - (px or 0), (g.y - (py or 0)) * 0.667
            g.d = (px and (px > 0 or py > 0)) and dx * dx + dy * dy or 0
            list[#list + 1] = g
        end
        table.sort(list, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.key < b.key end)
        if #list == 0 then
            local r = next_()
            r.icon:SetTexture(nil); r.num:SetText(""); r.onClick, r.tip = nil, nil
            y = FillRow(r, y, false, "Ninguna por ahora", { { DB().lowLevel and "Ya hiciste las que podías tomar acá." or
                "Probá con \"De nivel bajo\", abajo." } })
        end
        for _, g in ipairs(list) do
            local col = AvailColor(g) or { 1, 1, 1 }
            local function icon(r)
                r.icon:SetTexture(ICON_AVAIL); r.icon:SetWidth(19); r.icon:SetHeight(19)
                r.icon:SetDesaturated((g.low or g.rep) and 1 or nil)
                r.icon:SetVertexColor(col[1], col[2], col[3]); r.num:SetText("")
            end
            local function one(v, indent)
                local r = next_()
                icon(r)
                r.tip = function(tt)
                    tt:SetText(QuestLine(v.id), 1, 1, 1)
                    if Q[v.id][20] then Wrap(tt, Q[v.id][20]) end
                    tt:AddLine("Mayús + clic: no mostrar más", 0.6, 0.6, 0.6)
                end
                r.onClick = function()
                    if IsShiftKeyDown() then Hide(v.id); return end
                    H:Sound("igMainMenuOptionCheckBoxOn")
                    Select(v.id, true)
                end
                pos[v.id] = y
                y = FillRow(r, y, selAvail and selId == v.id, format("[%d] %s", Level(Q[v.id]), Q[v.id][1]) .. T.Tag(v.id, true),
                    { { v.who .. " · " .. Coords({ g.x, g.y }) .. (v.rep and " · repetible" or "") } })
            end
            if #g.quests == 1 then
                one(g.quests[1])
            else
                local r = next_()
                icon(r)
                r.tip = nil
                r.onClick = function() openGroup[g.key] = not openGroup[g.key]; Refresh() end
                local who, seen = {}, {}
                for _, v in ipairs(g.quests) do if not seen[v.who] then seen[v.who] = true; who[#who + 1] = v.who end end
                local names = who[1] .. (#who == 2 and " y " .. who[2] or (#who > 2 and format(" y %d más", #who - 1) or ""))
                y = FillRow(r, y, false, format("%s%d misiones", openGroup[g.key] and "- " or "+ ", #g.quests),
                    { { names .. " · " .. Coords({ g.x, g.y }) } })
                if openGroup[g.key] then for _, v in ipairs(g.quests) do one(v) end end
            end
        end
    end
    for i = n + 1, #ui.rows do ui.rows[i]:Hide() end
    for i = heads + 1, #ui.heads do ui.heads[i]:Hide() end
    ui.list.child:SetHeight(max(1, y))
    ui.list:UpdateScrollChildRect()
    if scrollTo and pos[scrollTo] then
        local range = max(0, y - ui.list:GetHeight())
        local bar = _G["ForeverHUDMapListScrollBar"]
        if bar then bar:SetMinMaxValues(0, range); bar:SetValue(min(range, max(0, pos[scrollTo] - 40))) end
    end
    scrollTo = nil
end

-- Casillas de objetivos y recompensas
local function Slot(pool, parent, i)
    local b = pool[i]
    if b then return b end
    b = CreateFrame("Button", nil, parent)
    b:SetWidth(30)
    b:SetHeight(30)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints(b)
    b.tex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    local bd = b:CreateTexture(nil, "BACKGROUND")
    bd:SetTexture(0.35, 0.24, 0.08, 1)
    bd:SetPoint("TOPLEFT", b, "TOPLEFT", -1.5, 1.5)
    bd:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1.5, -1.5)
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetFont(H.FONT, 10, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, 1)
    b:SetScript("OnEnter", function(self)
        if not self.tip then return end
        local tt = WorldMapTooltip or GameTooltip
        tt:SetOwner(self, "ANCHOR_RIGHT")
        self.tip(tt)
        tt:Show()
    end)
    b:SetScript("OnLeave", function() (WorldMapTooltip or GameTooltip):Hide() end)
    pool[i] = b
    return b
end

local KIND_ICON = { monster = "Interface\\Icons\\Ability_DualWield", object = "Interface\\Icons\\INV_Misc_Gear_01",
    event = "Interface\\Icons\\INV_Misc_Map_01", reputation = "Interface\\Icons\\INV_Misc_Note_01",
    item = "Interface\\Icons\\INV_Misc_Bag_10", player = "Interface\\Icons\\Ability_DualWield" }

local function ItemIcon(q, text)
    if not q or not q[13] then return end
    for _, iid in ipairs(q[13]) do
        local it = I[iid]
        if it and it[1] and (text:find(it[1], 1, true) or #q[13] == 1) then
            return GetItemIcon and GetItemIcon(iid), iid
        end
    end
end

-- Lee algo de una misión del registro sin cambiar la que tenías elegida ahí
local function WithLog(index, fn)
    local old = GetQuestLogSelection and GetQuestLogSelection() or 0
    SelectQuestLogEntry(index)
    local ok, err = pcall(fn)
    if old and old > 0 and old ~= index then SelectQuestLogEntry(old) end
    if not ok then error(err, 0) end
end

local function Givers(q, from)
    local names, seen = {}, {}
    for f = from, from + 1 do
        if q[f] then
            for _, id in ipairs(q[f]) do
                local nm = Name((f == 6 or f == 9) and "n" or "o", id)
                if not seen[nm] then seen[nm] = true; names[#names + 1] = nm end
            end
        end
    end
    if #names == 0 then return nil end
    return names[1] .. (#names > 1 and format(" (o %d más)", #names - 1) or "")
end

local Index -- (más abajo: para qué sirve cada PNJ, objeto o ítem)

---------------------------------------------------------------------------
-- Pestañas de la lista (v1.38.0, maqueta "opción 1"): Ahora, Toda la zona,
-- Buscar y Diario. Lo que se elige en las tres últimas va en T.other
-- ({ type = "quest" / "n" / "o" / "i", id }) y se ve en el mapa y abajo.
---------------------------------------------------------------------------
do -- (bloque aparte: Lua no deja más de 200 locales en un archivo)
local READY, NOTREADY = "Interface\\RaidFrame\\ReadyCheck-Ready", "Interface\\RaidFrame\\ReadyCheck-NotReady"
local LOCK = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"
local ENT_ICON = { n = "Interface\\GossipFrame\\GossipGossipIcon", o = "Interface\\Icons\\INV_Misc_Gear_01",
    i = "Interface\\Icons\\INV_Misc_Bag_10" }
local ENT_NAME = { n = "PNJ", o = "Objeto del mundo", i = "Ítem" }
local ZQ                    -- [mapa] = { misión, ... }
T.open = { log = true, avail = true, lock = true, done = false, q = true, n = true, o = true, i = true }

local function ZoneName(key) return key and ForeverHUDQuestsDB.zoneNames and ForeverHUDQuestsDB.zoneNames[key] end

local function MyBits()
    raceBit = raceBit or RACE_BIT[select(2, UnitRace("player"))] or 0
    classBit = classBit or CLASS_BIT[select(2, UnitClass("player"))] or 0
end
local function ForMe(q)
    MyBits()
    return not (q[4] and q[4] ~= 0 and band(q[4], raceBit) == 0) and not (q[5] and q[5] ~= 0 and band(q[5], classBit) == 0)
end
T.ForMe = ForMe -- (v1.42.0) para la guía del registro
local function Repeats(q) return q[19] or (q[21] and q[21].flags and (band(q[21].flags, 4096) > 0 or band(q[21].flags, 32768) > 0)) end

-- En qué estado está cualquier misión: log, turn, done, avail, lock (falta algo
-- antes) o no (no es para vos). Además: por qué, y las previas que faltan.
T.Status = function(id)
    local q, st = Q[id], log[id]
    if st and not st.failed then return st.complete and "turn" or "log" end
    if done[id] then return "done" end
    MyBits()
    local level = UnitLevel("player") or 1
    if Available(id, q, level) then return "avail" end
    if DB().hidden[id] then return "no", "La escondiste con Mayús + clic." end
    if q[5] and q[5] ~= 0 and band(q[5], classBit) == 0 then return "no", "Es de otra clase." end
    if not ForMe(q) then return "no", "Es de la otra facción o de otra raza." end
    local x = q[21] or {}
    if q[16] then for _, e in ipairs(q[16]) do
        if done[e] or log[e] then return "no", "La reemplaza otra que elegiste: " .. (Q[e] and Q[e][1] or "?") .. "." end
    end end
    if x.next and (done[x.next] or log[x.next]) then
        return "no", "Ya seguiste con la siguiente: " .. (Q[x.next] and Q[x.next][1] or "?") .. "."
    end
    if x.maxLvl and level > x.maxLvl then return "no", "Era hasta nivel " .. x.maxLvl .. "." end
    if q[18] then
        local sp = SKILL_SPELL[q[18][1]]
        local name = sp and GetSpellInfo(sp)
        if not name or (skills[name] or 0) < (q[18][2] or 1) then
            return "no", "Pide la profesión " .. (name or "?") .. " (" .. (q[18][2] or 1) .. ")."
        end
    end
    local pre, any = {}, false
    if q[15] then
        if not AnyDone(q[15]) then
            for _, p in ipairs(q[15]) do if Q[p] and ForMe(Q[p]) then pre[#pre + 1] = p end end
            any = #pre > 1
            if #pre == 0 then return "no", "No se puede tomar con tu personaje." end
        end
    elseif q[14] then
        local miss = false
        for _, p in ipairs(q[14]) do
            local e = Q[p] and Q[p][16]
            if not done[p] and not (e and AnyDone(e)) then miss = true end
            if Q[p] then pre[#pre + 1] = p end
        end
        if not miss then pre = {} end
    end
    if #pre > 0 then
        local first, n = nil, 0
        for _, p in ipairs(pre) do if not done[p] then first = first or p; n = n + 1 end end
        local name = first and Q[first][1] or "otra misión"
        return "lock", "Falta: " .. name .. (n > 1 and (any and format(" (u otra de %d)", n - 1) or format(" y %d más", n - 1)) or ""), pre, any
    end
    if x.parent and not log[x.parent] then
        return "lock", "Se toma mientras hacés " .. (Q[x.parent] and Q[x.parent][1] or "otra"), { x.parent }
    end
    if q[3] and q[3] > level then return "lock", "Falta: nivel " .. q[3] end
    for _, r in ipairs({ x.minRep or false, x.maxRep or false }) do
        if r then
            for name, f in pairs(ForeverHUDQuestsDB.factions or {}) do
                if f == r[1] then return "lock", "Depende de tu reputación con " .. name end
            end
        end
    end
    return "no", "No se puede tomar con tu personaje."
end

-- Mapas ------------------------------------------------------------------
local function Best(sp, cur) -- el mapa con más puntos (o el que se está viendo, si tiene)
    local best
    for key, pts in pairs(sp or {}) do
        if key == cur then return key end
        if not best or #pts > #sp[best] then best = key end
    end
    return best
end

local function Sources(id) -- de dónde sale un ítem: { tipo, id }
    local it, out = I[id], {}
    if not it then return out end
    for _, f in ipairs({ 2, 3, 4 }) do
        if it[f] then for _, e in ipairs(it[f]) do out[#out + 1] = { f == 3 and "o" or "n", e } end end
    end
    return out
end

local function SpotsOf(kind, id) local e = Entity(kind, id); return e and e[kind == "n" and 5 or 2] end

T.MapFor = function(o, cur)
    if o.type == "quest" then
        local st = log[o.id]
        if st then return FindMap(o.id, st) end
        local best
        for f = 6, 7 do
            for _, id in ipairs(Q[o.id][f] or {}) do
                local k = Best(SpotsOf(f == 6 and "n" or "o", id), cur)
                if k == cur and k then return k end
                best = best or k
            end
        end
        return best or FindMap(o.id, { boards = {} })
    elseif o.type == "i" then
        local best, n
        for _, s in ipairs(Sources(o.id)) do
            local sp = SpotsOf(s[1], s[2])
            local k = Best(sp, cur)
            if k and k == cur then return k end
            if k and (not n or #sp[k] > n) then best, n = k, #sp[k] end
        end
        return best
    end
    return Best(SpotsOf(o.type, o.id), cur)
end

T.Pick = function(type_, id)
    H:Sound("igMainMenuOptionCheckBoxOn")
    T.other = { type = type_, id = id }
    local cur = MapKey()
    local key = T.MapFor(T.other, cur)
    if key and key ~= cur then
        SetMapByID(floor(key / 10) - 1)
        if key % 10 > 0 and SetDungeonMapLevel then SetDungeonMapLevel(key % 10) end
    end
    Refresh()
end

-- Qué queda elegido en el mapa cuando viene de una de estas pestañas
T.Sel = function(s)
    local o = T.other
    selId, selAvail = nil, false
    if o.type ~= "quest" then return end
    selId, selAvail = o.id, not log[o.id]
    for _, e in ipairs(s.own) do if e.id == o.id then return e end end
    for _, g in ipairs(s.avail) do if g.seen[o.id] then return g end end
end

T.AddPins = function(out, s, key)
    local o = T.other
    if not o then return end
    if o.type == "quest" then
        if log[o.id] then return end
        for _, g in ipairs(s.avail) do if g.seen[o.id] then return end end
        local code = T.Status(o.id)
        for f = 6, 7 do
            for _, id in ipairs(Q[o.id][f] or {}) do
                local kind = f == 6 and "n" or "o"
                local pts = Spots(kind, id, key)
                if pts and pts[1] then
                    out[#out + 1] = { x = pts[1] / 1000, y = pts[2] / 1000, size = 24, icon = ICON_AVAIL, level = 11, gray = true,
                        color = { 0.75, 0.75, 0.75 }, title = Name(kind, id),
                        lines = { QuestLine(o.id), code == "done" and "Ya la hiciste" or "Todavía no se puede tomar" } }
                end
            end
        end
        return
    end
    local list = o.type == "i" and Sources(o.id) or { { o.type, o.id } }
    local pts = {}
    for _, e in ipairs(list) do
        local sp = Spots(e[1], e[2], key)
        if sp then for i = 1, #sp - 1, 2 do pts[#pts + 1] = { sp[i] / 1000, sp[i + 1] / 1000, Name(e[1], e[2]) } end end
    end
    for _, p in ipairs(Thin(pts, 0.0092, 220)) do
        out[#out + 1] = { x = p[1], y = p[2], size = #pts < 4 and 11 or 8, icon = DOT, color = { 1, 0.35, 0.28 }, level = 11, title = p[3],
            lines = o.type == "i" and { I[o.id][1] } or nil }
    end
end

-- Renglones ----------------------------------------------------------------
local function Begin()
    local L = { n = 0, s = 0, y = 0 }
    function L.row()
        L.n = L.n + 1
        local r = Row(L.n)
        r.icon:SetDesaturated(nil)
        r.icon:SetVertexColor(1, 1, 1)
        r.icon:SetWidth(19); r.icon:SetHeight(19)
        r.num:SetText(""); r.tip, r.onClick = nil, nil
        return r
    end
    function L.section(text, count, key)
        L.s = L.s + 1
        local b = ui.secs[L.s]
        if not b then
            b = CreateFrame("Button", nil, ui.list.child)
            b:SetWidth(LIST_W); b:SetHeight(19)
            b.text = Text(b, 12, RED, LIST_W - 50)
            b.text:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -4)
            b.count = Text(b, 12, RED, 44)
            b.count:SetJustifyH("RIGHT")
            b.count:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, -4)
            b:SetScript("OnClick", function(self)
                if not self.key then return end
                T.open[self.key] = not T.open[self.key]
                Refresh()
            end)
            ui.secs[L.s] = b
        end
        b.key = key
        b.text:SetText((key and (T.open[key] and "- " or "+ ") or "") .. text)
        b.count:SetText(count or "")
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", 0, -L.y)
        b:Show()
        L.y = L.y + 22
        return not key or T.open[key]
    end
    function L.text(title, line)
        local r = L.row()
        r.icon:SetTexture(nil)
        L.y = FillRow(r, L.y, false, title, line and { { line } } or {})
    end
    function L.done()
        for i = L.n + 1, #ui.rows do ui.rows[i]:Hide() end
        for i = L.s + 1, #ui.secs do ui.secs[i]:Hide() end
        for _, h in ipairs(ui.heads) do h:Hide() end
        ui.list.child:SetHeight(max(1, L.y))
        ui.list:UpdateScrollChildRect()
    end
    return L
end

local function QuestIcon(r, id, code)
    if code == "log" or code == "turn" then
        for _, e in ipairs(curState and curState.own or {}) do if e.id == id then Badge(r, e); return end end
    end
    r.icon:SetTexture(code == "done" and READY or code == "lock" and LOCK or code == "avail" and ICON_AVAIL or
        code == "turn" and ICON_TURNIN or code == "log" and DOT or NOTREADY)
    if code == "log" then r.icon:SetVertexColor(0.7, 0.7, 0.7); r.icon:SetWidth(12); r.icon:SetHeight(12) end
end

local function IsOther(type_, id) return T.other and T.other.type == type_ and T.other.id == id end

local function QuestRow(L, id, code, line)
    local r = L.row()
    QuestIcon(r, id, code)
    r.onClick = function() T.Pick("quest", id) end
    if Q[id][20] then r.tip = function(tt) tt:SetText(QuestLine(id), 1, 1, 1); Wrap(tt, Q[id][20]) end end
    L.y = FillRow(r, L.y, IsOther("quest", id), format("[%d] %s", Level(Q[id]), Q[id][1]) .. T.Tag(id, true), line and { { line } } or {})
end

-- Toda la zona ---------------------------------------------------------------
local function ZoneQuests(key)
    if not ZQ then
        ZQ = {}
        local zones = ForeverHUDQuestsDB.zones or {}
        for id, q in pairs(Q) do
            if ForMe(q) and (q[6] or q[7]) then
                local k = q[17] and q[17] > 0 and zones[q[17]]
                if not k then
                    local sp = SpotsOf(q[6] and "n" or "o", (q[6] or q[7])[1])
                    k = Best(sp)
                end
                if k then ZQ[k] = ZQ[k] or {}; table.insert(ZQ[k], id) end
            end
        end
        for _, l in pairs(ZQ) do
            table.sort(l, function(a, b)
                local x, y = Q[a][2] or 0, Q[b][2] or 0
                if x ~= y then return x < y end
                return a < b
            end)
        end
    end
    return ZQ[key]
end

local zoneCache = {}
local function ZoneState(key)
    local c = zoneCache[key]
    if c and c.rev == rev then return c end
    c = { rev = rev, log = {}, avail = {}, lock = {}, done = {}, total = 0, finished = 0, why = {} }
    for _, id in ipairs(ZoneQuests(key) or {}) do
        local code, why = T.Status(id)
        if code ~= "no" then
            local list = c[code == "turn" and "log" or code]
            list[#list + 1] = id
            c.why[id] = why
            if not Repeats(Q[id]) then
                c.total = c.total + 1
                if code == "done" then c.finished = c.finished + 1 end
            end
        end
    end
    zoneCache[key] = c
    return c
end

T.DrawZone = function()
    local key = MapKey()
    local L = Begin()
    local c = key and ZoneQuests(key) and ZoneState(key)
    -- son cientos de renglones: si no cambió nada, quedan los que están
    local o = T.open
    local sig = table.concat({ key or 0, rev, availRev, T.other and T.other.type .. T.other.id or "", tostring(o.log), tostring(o.avail),
        tostring(o.lock), tostring(o.done) }, "/")
    if T.drawn == sig then if c and c.finished > 0 then ui.barFill:Show() end return end
    T.drawn = sig
    ui.zoneName:SetText(ZoneName(key) or "Toda la zona")
    if not c then
        ui.barFill:Hide(); ui.barText:SetText("")
        L.text("Elegí una zona en el mapa", "En los continentes y en algunos mapas no hay misiones propias.")
        L.done()
        return
    end
    local f = c.total > 0 and c.finished / c.total or 0
    if f > 0 then ui.barFill:SetWidth(max(1, (LIST_W - 4) * f)); ui.barFill:Show() else ui.barFill:Hide() end
    ui.barText:SetText(format("%d de %d hechas", c.finished, c.total))
    if #c.log > 0 and L.section("En tu registro", #c.log, "log") then
        for _, id in ipairs(c.log) do
            local st, line = log[id], nil
            if st.complete then line = "Lista para entregar"
            else for _, b in ipairs(st.boards) do if not b[2] then line = b[1]; break end end end
            QuestRow(L, id, st.complete and "turn" or "log", line)
        end
    end
    if #c.avail > 0 and L.section("Para tomar", #c.avail, "avail") then
        for _, id in ipairs(c.avail) do
            local who = Givers(Q[id], 6)
            QuestRow(L, id, "avail", (who or "?") .. (Repeats(Q[id]) and " · repetible" or ""))
        end
    end
    if #c.lock > 0 and L.section("Te falta algo antes", #c.lock, "lock") then
        for _, id in ipairs(c.lock) do QuestRow(L, id, "lock", c.why[id]) end
    end
    if #c.done > 0 and L.section("Hechas", #c.done, "done") then
        for _, id in ipairs(c.done) do QuestRow(L, id, "done") end
    end
    L.done()
end

-- Buscar -----------------------------------------------------------------------
local ACC = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n" }
local function Plain(t)
    if t:find("\195", 1, true) then t = t:gsub("\195[\128-\191]", ACC) end
    return t:lower()
end

local plain
T.Search = function(text)
    text = Plain((text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    T.found = nil
    T.query = text
    local num = tonumber(text)
    if #text < 3 and not num then return end
    if not plain then -- una sola vez: nombres sin tildes ni mayúsculas
        plain = { q = {}, n = {}, o = {}, i = {} }
        for k, t in pairs({ q = Q, n = N, o = O, i = I }) do
            for id, e in pairs(t) do if e[1] then plain[k][id] = Plain(e[1]) end end
        end
    end
    local res = {}
    for k, t in pairs(plain) do
        local l = {}
        for id, name in pairs(t) do
            if num and id == num or not num and name:find(text, 1, true) then
                local q = k == "q" and Q[id]
                if not q or log[id] or ForMe(q) and (q[6] or q[7] or q[8]) then l[#l + 1] = id end
            end
        end
        table.sort(l, function(a, b)
            local x, y = t[a], t[b]
            local p, r = x:sub(1, #text) == text, y:sub(1, #text) == text
            if p ~= r then return p end
            if x ~= y then return x < y end
            return a < b
        end)
        res[k] = l
    end
    T.found = res
end

local MAXR = 40
T.DrawFind = function()
    local L, f = Begin(), T.found
    if not f then
        L.text("Escribí al menos 3 letras", "Busca misiones, PNJ, objetos del mundo e ítems de misión. También por su número.")
        L.done()
        return
    end
    local any = false
    for _, d in ipairs({ { "q", "Misiones" }, { "n", "PNJ" }, { "o", "Objetos del mundo" }, { "i", "Ítems" } }) do
        local k, l = d[1], f[d[1]]
        if #l > 0 then
            any = true
            if L.section(d[2], #l, k) then
                for i = 1, min(#l, MAXR) do
                    local id = l[i]
                    if k == "q" then
                        local code, why = T.Status(id)
                        local zone = ZoneName(ForeverHUDQuestsDB.zones and ForeverHUDQuestsDB.zones[Q[id][17] or 0])
                        local line = code == "done" and "ya la hiciste" or code == "avail" and "para tomar" or
                            code == "log" and "en tu registro" or code == "turn" and "lista para entregar" or why
                        QuestRow(L, id, code, (zone and zone .. " · " or "") .. (line or ""))
                    else
                        local r = L.row()
                        r.icon:SetTexture(k == "i" and GetItemIcon and GetItemIcon(id) or ENT_ICON[k])
                        r.onClick = function() T.Pick(k, id) end
                        local line
                        if k == "i" then
                            local src = Sources(id)
                            line = #src == 0 and "No cae de ningún bicho conocido" or
                                format("%s%s", Name(src[1][1], src[1][2]), #src > 1 and format(" y %d más", #src - 1) or "")
                        else
                            line = ZoneName(Best(SpotsOf(k, id), MapKey())) or "Sin lugar conocido"
                        end
                        L.y = FillRow(r, L.y, IsOther(k, id), (k == "n" and N or k == "o" and O or I)[id][1], { { line } })
                    end
                end
                if #l > MAXR then L.text(format("Hay %d más", #l - MAXR), "Escribí un poco más para achicar la lista.") end
            end
        end
    end
    if not any then L.text("No encontré nada con ese nombre", "Algunos objetos del mundo están en inglés en la base.") end
    L.done()
end

-- Detalle de un PNJ, objeto o ítem
T.DrawEntity = function()
    local o = T.other
    local k, id = o.type, o.id
    local e = (k == "n" and N or k == "o" and O or I)[id]
    ui.track:Hide()
    ui.objHead:SetText("Te sirve para")
    local mine = {}
    local ix = Index()
    for _, v in ipairs((k == "n" and ix.n[id] or k == "o" and ix.o[e[1]] or k == "i" and ix.i[id]) or {}) do
        mine[#mine + 1] = (log[v[1]] and log[v[1]].title or "?") .. (v[2] and "\n   " .. v[2][1] or "")
    end
    ui.rewardText:ClearAllPoints()
    ui.rewardText:SetPoint("TOPLEFT", ui.items, "TOPLEFT", 12, -30)
    ui.rewardText:SetText(#mine > 0 and table.concat(mine, "\n") or "Ninguna de las misiones que tenés ahora.")
    ui.title:SetFont(H.FONT, #e[1] > 34 and 12 or 15)
    ui.title:SetText(e[1])
    local key = T.MapFor(o, MapKey())
    local lv = k == "n" and e[3] and e[3] > 0 and (e[4] and e[4] ~= e[3] and format(" · nivel %d a %d", e[3], e[4]) or " · nivel " .. e[3]) or ""
    ui.meta:SetText(ENT_NAME[k] .. lv .. " · " .. (ZoneName(key) or "sin lugar conocido"))
    local parts = {}
    if k == "n" and e[2] and e[2] ~= "" then parts[#parts + 1] = "<" .. e[2] .. ">" end
    if k == "i" then
        local src, names, seen = Sources(id), {}, {}
        for _, s in ipairs(src) do
            local nm = Name(s[1], s[2])
            if not seen[nm] then seen[nm] = true; names[#names + 1] = nm end
        end
        if #names > 0 then
            local more = #names - 8
            parts[#parts + 1] = "|cff5c1a08Sale de: |r" .. table.concat(names, ", ", 1, min(8, #names)) .. (more > 0 and format(" y %d más", more) or "")
        end
        if e[5] and e[5] > 0 and Q[e[5]] then parts[#parts + 1] = "|cff5c1a08Empieza la misión: |r" .. Q[e[5]][1] end
    else
        local give = {}
        for _, qid in ipairs(starterOf[k .. id] or {}) do
            local code = T.Status(qid)
            if code ~= "no" then
                give[#give + 1] = "   " .. Q[qid][1] .. (code == "done" and " (hecha)" or code == "avail" and " (para tomar)" or
                    code == "lock" and " (todavía no)" or " (la tenés)")
            end
        end
        if #give > 0 then parts[#parts + 1] = "|cff5c1a08Da estas misiones:|r\n" .. table.concat(give, "\n") end
    end
    parts[#parts + 1] = key and "Los puntos rojos del mapa son los lugares donde aparece." or "La base no tiene su lugar."
    ui.body:SetText(table.concat(parts, "\n\n"))
    ui.desc.child:SetHeight(ui.body:GetHeight() + 4)
    ui.desc:UpdateScrollChildRect()
end

-- Lo que hay que hacer antes (en lugar de objetivos y recompensa)
T.DrawPre = function(pre, any)
    ui.objHead:SetText(any and "Alcanza con una de estas" or "Antes tenés que hacer")
    local list = {}
    for _, p in ipairs(pre) do if Q[p] then list[#list + 1] = p end end
    for i = 1, min(#list, 5) do
        local id = list[i]
        local b = ui.pre[i]
        if not b then
            b = CreateFrame("Button", nil, ui.items)
            b:SetWidth(214); b:SetHeight(22)
            b:SetPoint("TOPLEFT", ui.items, "TOPLEFT", 11, -28 - (i - 1) * 24)
            b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
            b:SetBackdropColor(0.97, 0.92, 0.80, 0.95)
            b:SetBackdropBorderColor(0.62, 0.50, 0.30, 0.9)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetPoint("CENTER", b, "LEFT", 13, 0)
            b.num = b:CreateFontString(nil, "OVERLAY")
            b.num:SetFont(H.FONT, 9)
            b.num:SetTextColor(0.08, 0.05, 0.02)
            b.num:SetPoint("CENTER", b.icon, "CENTER", 0, 0)
            b.title = Text(b, 10, INK, 184)
            b.title:SetHeight(12)
            b.title:SetPoint("LEFT", b, "LEFT", 26, 0)
            b:SetScript("OnClick", function(self) T.Pick("quest", self.id) end)
            ui.pre[i] = b
        end
        b.id = id
        b.num:SetText("")
        b.icon:SetVertexColor(1, 1, 1)
        QuestIcon(b, id, (T.Status(id)))
        b.icon:SetWidth(16); b.icon:SetHeight(16)
        b.title:SetText((i == 5 and #list > 5) and format("%s (y %d más)", Q[id][1], #list - 5) or Q[id][1])
        b:Show()
    end
end

-- Diario --------------------------------------------------------------------------
local MONTH = { "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre",
    "noviembre", "diciembre" }
local WHAT = { A = { "Aceptaste ", ICON_AVAIL }, T = { "Entregaste ", READY }, X = { "Abandonaste ", NOTREADY },
    L = { "Subiste a nivel ", "Interface\\Icons\\Spell_Holy_SurgeOfLight" }, N = { "", "Interface\\Icons\\INV_Misc_Note_01" } }

-- { momento, qué, misión / nivel / texto, zona, nombre de la misión }
T.Log = function(what, value, title)
    local d = DB().diary
    d[#d + 1] = { time(), what, value, GetRealZoneText() or "", title }
    while #d > 600 do table.remove(d, 1) end
    if T.tab == "diary" then Refresh() end
end

T.When = function(id) -- cuándo la entregaste, si el diario lo sabe
    local d = DB().diary
    for i = #d, 1, -1 do if d[i][2] == "T" and d[i][3] == id then return date("%d/%m, %H:%M", d[i][1]) end end
end

T.DrawDiary = function()
    local L, d = Begin(), DB().diary
    if #d == 0 then
        L.text("Todavía no hay nada anotado", "Desde ahora se anotan las misiones que aceptás, entregás o abandonás, tus niveles y tus notas.")
    end
    local today, yesterday = date("%Y%m%d"), date("%Y%m%d", time() - 86400)
    local day
    for i = #d, max(1, #d - 199), -1 do
        local e = d[i]
        local k = date("%Y%m%d", e[1])
        if k ~= day then
            day = k
            local text = tonumber(date("%d", e[1])) .. " de " .. MONTH[tonumber(date("%m", e[1]))]
            L.section((k == today and "Hoy, " or k == yesterday and "Ayer, " or "") .. text)
        end
        local w = WHAT[e[2]] or WHAT.N
        local r = L.row()
        r.icon:SetTexture(w[2])
        local quest = (e[2] == "A" or e[2] == "T" or e[2] == "X") and Q[e[3]]
        if quest then
            r.onClick = function() T.Pick("quest", e[3]) end
        elseif e[2] == "N" then
            r.tip = function(tt) tt:SetText("Mayús + clic: borrar la nota", 0.8, 0.8, 0.8) end
            r.onClick = function()
                if not IsShiftKeyDown() then return end
                for j, v in ipairs(d) do if v == e then table.remove(d, j); break end end
                Refresh()
            end
        end
        local name = (e[2] == "L" or e[2] == "N") and tostring(e[3]) or (quest and quest[1] or e[5] or "?")
        L.y = FillRow(r, L.y, quest and IsOther("quest", e[3]) and T.row == e, w[1] .. name, { { date("%H:%M", e[1]) .. " · " .. (e[4] or "") } })
        if quest then
            local pick = r.onClick
            r.onClick = function() T.row = e; pick() end
        end
    end
    L.done()
end

-- Barra de pestañas y lo que va arriba de la lista ---------------------------------
local TABS = { { "now", "Ahora", 58 }, { "zone", "Toda la zona", 96 }, { "find", "Buscar", 64 }, { "diary", "Diario", 60 } }
T.Set = function(tab)
    T.tab = tab
    T.other = nil
    ui.find:ClearFocus(); ui.note:ClearFocus()
    local bar = _G["ForeverHUDMapListScrollBar"]
    if bar then bar:SetValue(0) end
    ui.list:SetVerticalScroll(0)
    Refresh()
end

T.Layout = function()
    if T.PlaceButton then T.PlaceButton() end
    for _, b in ipairs(ui.tabs) do
        local on = b.tab == T.tab
        b:SetBackdropColor(on and 0.48 or 0.12, on and 0.35 or 0.09, on and 0.13 or 0.06, 1)
        b:SetBackdropBorderColor(on and 0.95 or 0.55, on and 0.82 or 0.45, on and 0.5 or 0.28, 1)
        if on then b.text:SetTextColor(1, 1, 1) else b.text:SetTextColor(1, 0.82, 0) end
    end
    local top = T.tab == "now" and 8 or 50
    ui.list:ClearAllPoints()
    ui.list:SetPoint("TOPLEFT", ui.listPanel, "TOPLEFT", 8, -top)
    ui.list:SetHeight(514 - top)
    local function show(f, v) if v then f:Show() else f:Hide() end end
    for _, f in ipairs({ ui.zoneName, ui.bar, ui.barText }) do show(f, T.tab == "zone") end
    if T.tab ~= "zone" then ui.barFill:Hide() end
    show(ui.find, T.tab == "find")
    show(ui.note, T.tab == "diary")
    show(ui.hint, T.tab == "find" or T.tab == "diary")
    ui.hint:SetText(T.tab == "find" and "Buscar misión, PNJ, objeto o ítem" or "Escribí una nota y apretá Enter")
    show(ui.low, T.tab == "now")
end

local function Edit(name, panel)
    local e = CreateFrame("EditBox", name, panel, "InputBoxTemplate")
    e:SetAutoFocus(false)
    e:SetWidth(LIST_W - 6)
    e:SetHeight(20)
    e:SetPoint("TOPLEFT", panel, "TOPLEFT", 15, -25)
    e:SetMaxLetters(80)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnHide", function(self) self:ClearFocus() end)
    return e
end

T.Build = function(win)
    local panel = win.list
    ui.listPanel, ui.secs, ui.pre, ui.tabs = panel, {}, {}, {}
    local x = 600
    for i, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, win)
        b:SetWidth(t[3]); b:SetHeight(26)
        b:SetPoint("TOPLEFT", win, "TOPLEFT", x, -60)
        x = x + t[3] + 3
        b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        b.text = b:CreateFontString(nil, "OVERLAY")
        b.text:SetFont(H.FONT, 11)
        b.text:SetPoint("CENTER", b, "CENTER", 0, 1)
        b.text:SetText(t[2])
        b.tab = t[1]
        b:SetScript("OnClick", function(self) H:Sound("igCharacterInfoTab"); T.Set(self.tab) end)
        ui.tabs[i] = b
    end
    ui.zoneName = Text(panel, 13, RED, LIST_W)
    ui.zoneName:SetPoint("TOPLEFT", panel, "TOPLEFT", 11, -9)
    ui.bar = panel:CreateTexture(nil, "ARTWORK")
    ui.bar:SetTexture(0.23, 0.17, 0.09, 1)
    ui.bar:SetPoint("TOPLEFT", panel, "TOPLEFT", 9, -27)
    ui.bar:SetWidth(LIST_W); ui.bar:SetHeight(17)
    ui.barFill = panel:CreateTexture(nil, "OVERLAY")
    ui.barFill:SetTexture(H.BAR_TEX)
    ui.barFill:SetVertexColor(0.25, 0.62, 0.2)
    ui.barFill:SetPoint("TOPLEFT", ui.bar, "TOPLEFT", 2, -2)
    ui.barFill:SetHeight(13)
    local over = CreateFrame("Frame", nil, panel)
    over:SetAllPoints(panel)
    ui.barText = over:CreateFontString(nil, "OVERLAY")
    ui.barText:SetFont(H.FONT, 10, "OUTLINE")
    ui.barText:SetPoint("CENTER", ui.bar, "CENTER", 0, 0)
    ui.hint = Text(panel, 10, INK2, LIST_W)
    ui.hint:SetPoint("TOPLEFT", panel, "TOPLEFT", 11, -10)

    ui.find = Edit("ForeverHUDMapFind", panel)
    local turn = 0
    ui.find:SetScript("OnTextChanged", function(self)
        turn = turn + 1
        local my = turn
        H:After(0.3, function()
            if my ~= turn or not Q then return end
            T.Search(self:GetText())
            T.other = nil
            Refresh()
        end)
    end)
    ui.find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    ui.note = Edit("ForeverHUDMapNote", panel)
    T.BuildPlaces(win)
    T.BuildGather(win, _G["ForeverHUDMapPlaces"])
    ui.note:SetScript("OnEnterPressed", function(self)
        local text = self:GetText()
        self:ClearFocus()
        if text and text:find("%S") then self:SetText(""); T.Log("N", text) end
    end)
end

T.Draw = function()
    T.Layout()
    if T.tab ~= "zone" then T.drawn = nil end
    if T.tab == "zone" then T.DrawZone()
    elseif T.tab == "find" then T.DrawFind()
    elseif T.tab == "diary" then T.DrawDiary()
    else
        for _, b in ipairs(ui.secs) do b:Hide() end
        DrawList()
    end
end
end

---------------------------------------------------------------------------
-- Lugares (v1.39.0, maqueta "A"): vuelos, posadas, buzones, establos, reparar,
-- vendedores, instructores, banco y subasta, con el botón "Lugares" arriba del
-- mapa. Y las rutas de los PNJ que caminan (como Questie).
---------------------------------------------------------------------------
do
local TRK = "Interface\\Minimap\\Tracking\\"
local KINDS = { -- máscara (la de la base), clave, nombre, ícono
    { 1, "vuelo", "Maestros de vuelo", TRK .. "FlightMaster" },
    { 2, "posada", "Posaderos", TRK .. "Innkeeper" },
    { 4, "buzon", "Buzones", TRK .. "Mailbox" },
    { 8, "establo", "Maestros de establos", TRK .. "StableMaster" },
    { 16, "reparar", "Reparar", TRK .. "Repair" },
    { 32, "vende", "Vendedores", "Interface\\GossipFrame\\VendorGossipIcon" },
    { 64, "prof", "Instructores de profesión", TRK .. "Profession" },
    { 512, "clase", "Instructores de tu clase", TRK .. "Class" },
    { 128, "banco", "Banco", TRK .. "Banker" },
    { 256, "subasta", "Subasta", TRK .. "Auctioneer" },
}
local ARROW = "Interface\\AddOns\\ForeverHUD\\Media\\Arrow"
local BG = { 0.10, 0.07, 0.04 }
local cache = {}

local function Opt() return DB().places end

-- en el orden en que se elige el ícono de un PNJ que hace varias cosas
local PRIO = { 1, 2, 4, 128, 256, 512, 64, 8, 16, 32 }
local KIND_OF = {}
for _, k in ipairs(KINDS) do KIND_OF[k[1]] = k end

-- Cada PNJ en su lugar real; solo se juntan los del mismo tipo que están
-- casi encima (con un número)
local function Groups(key)
    local list = ForeverHUDQuestsDB.towns and ForeverHUDQuestsDB.towns[key]
    if not list then return end
    local o = Opt()
    local fac = UnitFactionGroup("player") == "Alliance" and 1 or 2
    local cls = CLASS_BIT[select(2, UnitClass("player"))] or 0
    local on = 0
    for _, k in ipairs(KINDS) do if o[k[2]] then on = on + k[1] end end
    local sig = key .. ":" .. on .. ":" .. fac .. ":" .. cls
    if cache[sig] then return cache[sig] end
    local out = {}
    for i = 1, #list - 5, 6 do
        local m, id, x, y, f, c = list[i], list[i + 1], list[i + 2], list[i + 3], list[i + 4], list[i + 5]
        if band(f, fac) > 0 then
            if band(m, 512) > 0 and band(c, cls) == 0 then m = m - 512 end
            m = band(m, on)
            local kind
            for _, p in ipairs(PRIO) do if band(m, p) > 0 then kind = p; break end end
            if kind then
                local g
                for _, e in ipairs(out) do
                    if e.kind == kind then
                        local dx, dy = x - e.x0, (y - e.y0) * 0.667
                        if dx * dx + dy * dy < 64 then g = e; break end
                    end
                end
                if not g then g = { kind = kind, x0 = x, y0 = y, ids = {}, seen = {} }; out[#out + 1] = g end
                if id == 0 or not g.seen[id] then
                    g.seen[id] = true
                    g.ids[#g.ids + 1] = id
                end
            end
        end
    end
    for _, g in ipairs(out) do g.x, g.y = g.x0 / 1000, g.y0 / 1000 end
    cache[sig] = out
    return out
end

local function PlaceTip(k, ids)
    return function(tt)
        tt:SetText(k[3] .. (#ids > 1 and " (" .. #ids .. ")" or ""), 1, 0.82, 0)
        if k[1] == 4 then tt:AddLine("Buzón", 1, 1, 1); return end
        for i = 1, min(#ids, 12) do
            local e = N[ids[i]]
            if e then tt:AddLine(e[1] .. (e[2] and e[2] ~= "" and " |cffb0b0b0<" .. e[2] .. ">|r" or ""), 1, 1, 1) end
        end
        if #ids > 12 then tt:AddLine(format("y %d más", #ids - 12), 0.7, 0.7, 0.7) end
    end
end

T.Places = function()
    if not Data() then return end
    local key = MapKey()
    local groups = key and Groups(key)
    if not groups then return end
    local w = max(1, WorldMapButton:GetWidth())
    local k = H.Map.K and H.Map.K() or 1
    local out = {}
    for _, g in ipairs(groups) do
        local kd = KIND_OF[g.kind]
        local tip = PlaceTip(kd, g.ids)
        out[#out + 1] = { x = g.x, y = g.y, size = 15, icon = DOT, color = BG, level = 1, tip = tip }
        out[#out + 1] = { x = g.x, y = g.y, size = 11, icon = kd[4], level = 2, tip = tip }
        if #g.ids > 1 then
            local d = 7 * k / w
            out[#out + 1] = { x = g.x + d, y = g.y - d * 1.5, size = 10, icon = DOT, color = { 1, 0.82, 0.25 },
                text = tostring(#g.ids), level = 3, tip = tip }
        end
    end
    return out
end

-- Rutas -------------------------------------------------------------------------
local function Route(out, path, strong, name)
    local w, h = WorldMapButton:GetWidth(), WorldMapButton:GetHeight()
    local k = H.Map.K and H.Map.K() or 1
    local col = strong and { 1, 0.3, 0.2, 0.95 } or { 1, 0.86, 0.45, 0.8 }
    local dist, nextArrow = 0, 40 * k
    local lines = { strong and "Camina por la línea roja; las flechas dicen hacia dónde." or "Camina por acá." }
    for i = 1, #path - 3, 2 do
        local x1, y1, x2, y2 = path[i] / 1000, path[i + 1] / 1000, path[i + 2] / 1000, path[i + 3] / 1000
        out[#out + 1] = { line = { x1, y1, x2, y2 }, width = strong and 3 or 2, color = col }
        local dx, dy = (x2 - x1) * w, (y2 - y1) * h
        local len = sqrt(dx * dx + dy * dy)
        dist = dist + len
        if strong and len > 0 and dist >= nextArrow then
            nextArrow = dist + 80 * k
            out[#out + 1] = { x = (x1 + x2) / 2, y = (y1 + y2) / 2, size = 13, icon = ARROW, color = col, level = 6,
                rot = math.atan2(dx, -dy), title = name, lines = lines }
        end
    end
end

T.Routes = function(out, s, key)
    local R = ForeverHUDQuestsDB.routes
    if not R then return end
    local want = {}
    if Opt().rutas then
        for _, g in ipairs(s.avail) do
            if g.key:sub(1, 1) == "n" then want[tonumber(g.key:sub(2))] = false end
        end
        if selId and Q[selId] then
            EachTarget(selId, log[selId], function(kind, id) if kind == "n" then want[id] = false end end)
        end
    end
    if T.other and T.other.type == "n" then want[T.other.id] = true end
    local n = 0
    for id, strong in pairs(want) do
        local paths = R[id] and R[id][key]
        if paths and n < 12 then
            n = n + 1
            for _, p in ipairs(paths) do Route(out, p, strong, Name("n", id)) end
        end
    end
end

-- Botón "Lugares" y su menú ------------------------------------------------------
local btn, menu
local function CloseMenu() if menu then menu:Hide(); menu.catch:Hide() end end
local function Changed()
    cache = {}
    H.Map:Refresh()
end
local function MenuRow(i, k, label, icon)
    local r = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate")
    r:SetWidth(22); r:SetHeight(22)
    r:SetPoint("TOPLEFT", menu, "TOPLEFT", 10, -26 - (i - 1) * 22 - (k == "rutas" and 8 or 0))
    if icon then
        local t = r:CreateTexture(nil, "ARTWORK")
        t:SetWidth(16); t:SetHeight(16)
        t:SetPoint("LEFT", r, "RIGHT", 2, 0)
        t:SetTexture(icon)
        if k == "rutas" then t:SetVertexColor(1, 0.42, 0.3) end
    end
    local fs = r:CreateFontString(nil, "OVERLAY")
    fs:SetFont(H.FONT, 11)
    fs:SetPoint("LEFT", r, "RIGHT", 22, 0)
    fs:SetText(label)
    r.label = fs
    r.key = k
    r:SetScript("OnClick", function(self)
        Opt()[self.key] = self:GetChecked() and true or false
        H:Sound(self:GetChecked() and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        Changed()
    end)
    menu.rows[#menu.rows + 1] = r
end

local function OpenMenu()
    if menu and menu:IsShown() then CloseMenu(); return end
    if not menu then
        local win = btn:GetParent()
        local catch = CreateFrame("Button", nil, win)
        catch:SetAllPoints(UIParent)
        catch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catch:SetScript("OnClick", CloseMenu)
        menu = CreateFrame("Frame", nil, win)
        menu.catch, menu.rows = catch, {}
        menu:EnableMouse(true)
        menu:SetWidth(236)
        menu:SetHeight(26 + 11 * 22 + 8 + 30)
        menu:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
        menu:SetBackdropColor(0.06, 0.05, 0.04, 0.97)
        menu:SetBackdropBorderColor(0.75, 0.58, 0.28, 1)
        local t = menu:CreateFontString(nil, "OVERLAY")
        t:SetFont(H.FONT, 12)
        t:SetTextColor(1, 0.82, 0)
        t:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -9)
        t:SetText("Mostrar en el mapa")
        for i, k in ipairs(KINDS) do MenuRow(i, k[2], k[3], k[4]) end
        MenuRow(#KINDS + 1, "rutas", "Rutas de PNJ que caminan", ARROW)
        local line = menu:CreateTexture(nil, "ARTWORK")
        line:SetTexture(0.45, 0.38, 0.25, 0.8)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -26 - #KINDS * 22 - 3)
        line:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -12, -26 - #KINDS * 22 - 3)
        local note = menu:CreateFontString(nil, "OVERLAY")
        note:SetFont(H.FONT, 10)
        note:SetTextColor(0.7, 0.7, 0.7)
        note:SetWidth(212)
        note:SetJustifyH("LEFT")
        note:SetPoint("BOTTOMLEFT", menu, "BOTTOMLEFT", 12, 9)
        note:SetText("Banco, subasta e instructores de clase: solo en las ciudades.")
        win:HookScript("OnHide", CloseMenu)
    end
    for _, r in ipairs(menu.rows) do r:SetChecked(Opt()[r.key] and true or false) end
    menu.catch:SetFrameStrata("FULLSCREEN")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
    menu.catch:Show()
    menu:Show()
end

T.BuildPlaces = function(win)
    btn = CreateFrame("Button", "ForeverHUDMapPlaces", win)
    btn:SetWidth(112); btn:SetHeight(22)
    btn:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    btn:SetBackdropColor(0.09, 0.07, 0.05, 1)
    btn:SetBackdropBorderColor(0.95, 0.82, 0.5, 1)
    local t = btn:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 11)
    t:SetTextColor(1, 1, 1)
    t:SetPoint("LEFT", btn, "LEFT", 9, 0)
    t:SetText("Lugares")
    local a = btn:CreateTexture(nil, "OVERLAY")
    a:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    a:SetWidth(18); a:SetHeight(18)
    a:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(1, 0.82, 0, 0.15)
    hl:SetAllPoints(btn)
    btn:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        local ok, err = pcall(OpenMenu)
        if not ok then H:Print("|cffff4040error en el menú Lugares:|r " .. tostring(err)) end
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Lugares", 1, 0.82, 0)
        GameTooltip:AddLine("Vuelos, posadas, buzones, vendedores, instructores y PNJ que caminan.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- a la derecha de "Alejar", o del menú de pisos si está
T.PlaceButton = function()
    if not btn then return end
    btn:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 20)
    local after = WorldMapLevelDropDown and WorldMapLevelDropDown:IsShown() and WorldMapLevelDropDown or WorldMapZoomOutButton
    btn:ClearAllPoints()
    if after == WorldMapZoomOutButton then
        btn:SetPoint("LEFT", after, "RIGHT", 6, 0)
    else
        btn:SetPoint("LEFT", after, "RIGHT", -10, 2)
    end
end
end

---------------------------------------------------------------------------
-- Recolección (v1.40.0, maqueta "A"): minerales, hierbas, cofres y bancos de
-- peces en el mapa y en el minimapa, como GatherMate. Los lugares vienen de la
-- base de Questie; lo que juntás se anota solo (db.quests.gathered).
---------------------------------------------------------------------------
do
local KIND = { -- clase de la base: clave de la opción, nombre, ícono si no hay ítem
    { "ore", "Minerales", "Interface\\Icons\\INV_Ore_Copper_01", "Mineral" },
    { "herb", "Hierbas", "Interface\\Icons\\INV_Misc_Flower_02", "Hierba" },
    { "chest", "Cofres", "Interface\\Icons\\INV_Box_01", "Cofre" },
    { "fish", "Bancos de peces", "Interface\\Icons\\INV_Misc_Fish_02", "Banco de peces" },
}
local PROF = { { "Minería", "Mining" }, { "Herboristería", "Herbalism" }, nil, { "Pesca", "Fishing" } }
local gskill = {}
local cache = {}
local function Opt() return DB().gather end
local function GD() return ForeverHUDQuestsDB and ForeverHUDQuestsDB.gather end

T.GatherSkills = function()
    if not GetNumSkillLines then return end
    for i = 1, GetNumSkillLines() do
        local name, header, _, rank = GetSkillLineInfo(i)
        if name and not header then
            for k, p in pairs(PROF) do if name == p[1] or name == p[2] then gskill[k] = rank end end
        end
    end
    cache = {}
end

local function TypeIcon(t)
    local ty = GD().types[t]
    return ty[2] > 0 and GetItemIcon and GetItemIcon(ty[2]) or KIND[ty[1]][3]
end

local function CanGather(ty)
    if ty[1] == 3 then return true end
    if ty[1] == 4 then return (gskill[4] or 0) > 0 end
    return (gskill[ty[1]] or 0) >= max(1, ty[3])
end

-- ¿se muestra este tipo?
local function Shown(t)
    local ty = GD().types[t]
    local o = Opt()
    if not o[KIND[ty[1]][1]] or o.off[t] then return false end
    if o.only and not CanGather(ty) then return false end
    return true
end

local function Mine(key) return DB().gathered[key] end

-- Lugares del mapa: los de la base y los tuyos, con lo que juntaste en cada uno
local function Spots(key)
    local g = GD()
    if not g then return end
    local o = Opt()
    local sig = key .. (o.ore and "o" or "") .. (o.herb and "h" or "") .. (o.chest and "c" or "") .. (o.fish and "f" or "") ..
        (o.only and "1" or "0") .. (T.gatherRev or 0)
    if cache[key] and cache[key].sig == sig then return cache[key] end
    local out = { sig = sig }
    local mine = Mine(key) or {}
    local used = {}
    for _, e in ipairs(g.nodes[key] or {}) do
        local ts = {}
        for j = 3, #e do if Shown(e[j]) then ts[#ts + 1] = e[j] end end
        if #ts > 0 then
            table.sort(ts, function(a, b) return g.types[a][3] < g.types[b][3] end)
            local spot = { x = e[1], y = e[2], types = ts }
            for i, m in ipairs(mine) do
                if not used[i] and math.abs(m[2] - e[1]) <= 8 and math.abs(m[3] - e[2]) <= 8 and g.types[m[1]][1] == g.types[ts[1]][1] then
                    used[i] = true
                    spot.n, spot.last = (spot.n or 0) + m[4], max(spot.last or 0, m[5])
                end
            end
            out[#out + 1] = spot
        end
    end
    for i, m in ipairs(mine) do
        if not used[i] and g.types[m[1]] and Shown(m[1]) then
            out[#out + 1] = { x = m[2], y = m[3], types = { m[1] }, n = m[4], last = m[5], own = true }
        end
    end
    cache[key] = out
    return out
end

local function Ago(t)
    local d = time() - t
    if d < 3600 then return format("hace %d min", max(1, floor(d / 60))) end
    if d < 86400 then return format("hace %d h", floor(d / 3600)) end
    return format("hace %d días", floor(d / 86400))
end

local function SpotTip(spot)
    return function(tt)
        local g = GD()
        local ty1 = g.types[spot.types[1]]
        tt:SetText(KIND[ty1[1]][4], 1, 0.82, 0)
        for _, t in ipairs(spot.types) do
            local ty = g.types[t]
            local need = ""
            if ty[1] <= 2 and ty[3] > 1 then
                local ok = CanGather(ty)
                need = format("  %s%s %d|r", ok and "|cff9d9d9d" or "|cffff4040", PROF[ty[1]][1], ty[3])
            end
            tt:AddLine(ty[4] .. need, 1, 1, 1)
        end
        if #spot.types > 1 then tt:AddLine("Comparten el lugar: sale uno de estos.", 0.7, 0.7, 0.7, true) end
        if spot.n then
            tt:AddLine(format("Lo juntaste acá %d %s, la última %s.", spot.n, spot.n == 1 and "vez" or "veces", Ago(spot.last)), 0.6, 0.9, 0.6, true)
        end
    end
end

T.Gather = function()
    if not Data() or not GD() then return end
    local key = MapKey()
    local spots = key and Spots(key)
    if not spots then return end
    -- (v1.40.1) sin zoom eran cientos pegados: se deja uno cada ~14 px de
    -- pantalla (los tuyos primero); al acercar aparecen los demás
    local w, h = max(1, WorldMapButton:GetWidth()), max(1, WorldMapButton:GetHeight())
    local k = H.Map.K and H.Map.K() or 1
    local cw, ch = 14 * k / w * 1000, 14 * k / h * 1000
    local out, taken = {}, {}
    local function put(s)
        local cx, cy = floor(s.x / cw), floor(s.y / ch)
        for dx = -1, 1 do
            for dy = -1, 1 do
                local o = taken[(cx + dx) .. ":" .. (cy + dy)]
                if o and math.abs(o.x - s.x) < cw and math.abs(o.y - s.y) < ch then return end
            end
        end
        taken[cx .. ":" .. cy] = s
        out[#out + 1] = { x = s.x / 1000, y = s.y / 1000, size = 9, icon = TypeIcon(s.types[1]), level = 1, tip = SpotTip(s) }
    end
    for _, s in ipairs(spots) do if s.n then put(s) end end
    for _, s in ipairs(spots) do if not s.n then put(s) end end
    return out
end

-- Minimapa: se suman a la lista de QuestPins (MiniBuild)
-- (v1.40.2) El addon no puede saber si una veta o una hierba está de verdad
-- (eso solo lo ve el rastreo del juego). Entonces, en el minimapa: si tenés
-- prendido Buscar minerales / Buscar hierbas / Buscar tesoros / pesca, los de
-- ese tipo los muestra solo el juego (los reales); y lo que juntaste hace
-- menos de 5 minutos no aparece (todavía no reapareció).
local RECENT = 300
local function Tracked()
    local t = {}
    for i = 1, (GetNumTrackingTypes and GetNumTrackingTypes() or 0) do
        local name, tex, active = GetTrackingInfo(i)
        if active then
            local s = ((tex or "") .. " " .. (name or "")):lower()
            if s:find("earthquake") or s:find("mineral") then t[1] = true end
            if s:find("flower") or s:find("hierba") or s:find("herb") then t[2] = true end
            if s:find("treasure") or s:find("tesoro") then t[3] = true end
            if s:find("fish") or s:find("pesca") or s:find("peces") then t[4] = true end
        end
    end
    return t
end
T.MiniGather = function(add, key)
    if not Opt().minimap or not GD() then return end
    local tr, now, g = Tracked(), time(), GD()
    for _, s in ipairs(Spots(key) or {}) do
        local kind = g.types[s.types[1]][1]
        if not tr[kind] and not (s.last and now - s.last < RECENT) then
            add(s.x / 1000, s.y / 1000, 9, TypeIcon(s.types[1]), nil, SpotTip(s))
        end
    end
end

-- (v1.69) Para la flecha de los rayos de luz (UI\Beams.lua): lugares de la base
-- del mapa (sin tus filtros del mapa), de los tipos pedidos (want[1..4]).
-- Devuelve { x, y, nombre, tipo 1-4, ícono }.
local arrowCache = {}
H.GatherArrowNodes = function(key, want, onlyCan)
    if not key or not Data() or not GD() then return end
    if not next(gskill) then T.GatherSkills() end
    local sig = key .. (want[1] and "o" or "") .. (want[2] and "h" or "") .. (want[3] and "c" or "") ..
        (want[4] and "f" or "") .. (onlyCan and "1" or "0")
    for k = 1, 4 do sig = sig .. ":" .. (gskill[k] or 0) end
    if arrowCache.sig == sig then return arrowCache.list end
    local g, out = GD(), {}
    for _, e in ipairs(g.nodes[key] or {}) do
        for j = 3, #e do
            local ty = g.types[e[j]]
            if ty and want[ty[1]] and (not onlyCan or CanGather(ty)) then
                out[#out + 1] = { e[1] / 1000, e[2] / 1000, ty[4], ty[1], TypeIcon(e[j]) }
                break
            end
        end
    end
    arrowCache.sig, arrowCache.list = sig, out
    return out
end

local function Changed()
    cache = {}
    if T.MiniDirty then T.MiniDirty() end
    H.Map:Refresh()
end

-- Anotar lo que juntás --------------------------------------------------------------
local castKind, castAt = nil, 0
local CAST = {}
T.GatherEvent = function(e, a1, a2)
    local g = GD()
    if not g then return end
    if e == "SKILL_LINES_CHANGED" then T.GatherSkills(); Changed(); return end
    if e == "MINIMAP_UPDATE_TRACKING" then if T.MiniDirty then T.MiniDirty() end; return end
    if e == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 ~= "player" then return end
        if not CAST[1] then
            CAST[GetSpellInfo(2575) or "?"] = 1  -- Minería
            CAST[GetSpellInfo(2366) or "?"] = 2  -- Herboristería
            CAST[1] = true
        end
        if CAST[a2] then castKind, castAt = CAST[a2], GetTime() end
        return
    end
    if e ~= "LOOT_OPENED" or not castKind or GetTime() - castAt > 4 or not Opt().record then return end
    local kind = castKind
    castKind = nil
    -- qué salió: el tipo es el de ese ítem (si hay varios, el de menor nivel)
    local items = {}
    for i = 1, GetNumLootItems() do
        local link = GetLootSlotLink(i)
        local id = link and tonumber(link:match("item:(%d+)"))
        if id then items[id] = true end
    end
    local best
    for t, ty in ipairs(g.types) do
        if ty[1] == kind and items[ty[2]] and (not best or ty[3] < g.types[best][3]) then best = t end
    end
    if not best then return end
    if not WorldMapFrame:IsShown() then SetMapToCurrentZone() end
    local key = MapKey()
    local px, py = GetPlayerMapPosition("player")
    if not key or not px or (px == 0 and py == 0) then return end
    local x, y = floor(px * 1000 + 0.5), floor(py * 1000 + 0.5)
    local l = DB().gathered[key] or {}
    DB().gathered[key] = l
    for _, m in ipairs(l) do
        if m[1] == best and math.abs(m[2] - x) <= 8 and math.abs(m[3] - y) <= 8 then
            m[4], m[5] = m[4] + 1, time()
            T.gatherRev = (T.gatherRev or 0) + 1
            Changed()
            H:After(RECENT + 2, function() if T.MiniDirty then T.MiniDirty() end end)
            return
        end
    end
    l[#l + 1] = { best, x, y, 1, time() }
    T.gatherRev = (T.gatherRev or 0) + 1
    Changed()
    H:After(RECENT + 2, function() if T.MiniDirty then T.MiniDirty() end end)
end

-- Botón "Recolección" y su menú ------------------------------------------------------
local btn, menu
local function CloseMenu() if menu then menu:Hide(); menu.catch:Hide() end end

local function Row(i)
    local r = menu.rows[i]
    if r then return r end
    r = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate")
    r:SetWidth(22); r:SetHeight(22)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(16); r.icon:SetHeight(16)
    r.icon:SetPoint("LEFT", r, "RIGHT", 2, 0)
    r.label = r:CreateFontString(nil, "OVERLAY")
    r.label:SetFont(H.FONT, 11)
    r.label:SetPoint("LEFT", r, "RIGHT", 22, 0)
    r:SetScript("OnClick", function(self)
        local on = self:GetChecked() and true or false
        H:Sound(on and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        self.set(on)
        Changed()
        if self.reopen then CloseMenu(); T.OpenGather() end
    end)
    menu.rows[i] = r
    return r
end

local function Head(i, text)
    local h = menu.heads[i]
    if not h then
        h = menu:CreateFontString(nil, "OVERLAY")
        h:SetFont(H.FONT, 12)
        h:SetTextColor(1, 0.82, 0)
        menu.heads[i] = h
    end
    h:SetText(text)
    return h
end

T.OpenGather = function()
    if menu and menu:IsShown() then CloseMenu(); return end
    if not Data() or not GD() then H:Print("todavía no se cargó la base de misiones."); return end
    T.GatherSkills()
    if not menu then
        local win = btn:GetParent()
        local catch = CreateFrame("Button", nil, win)
        catch:SetAllPoints(UIParent)
        catch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catch:SetScript("OnClick", CloseMenu)
        menu = CreateFrame("Frame", nil, win)
        menu.catch, menu.rows, menu.heads = catch, {}, {}
        menu:EnableMouse(true)
        menu:SetWidth(280)
        menu:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
        menu:SetBackdropColor(0.06, 0.05, 0.04, 0.97)
        menu:SetBackdropBorderColor(0.75, 0.58, 0.28, 1)
        win:HookScript("OnHide", CloseMenu)
    end
    for _, r in ipairs(menu.rows) do r:Hide() end
    for _, h in ipairs(menu.heads) do h:Hide() end
    local g, o, y, n, nh = GD(), Opt(), 8, 0, 0
    -- tipos que hay en este mapa, por clase
    local key = MapKey()
    local here = {}
    for _, e in ipairs(key and g.nodes[key] or {}) do for j = 3, #e do here[e[j]] = true end end
    for _, m in ipairs(key and Mine(key) or {}) do here[m[1]] = true end
    local function row(label, checked, set, icon, reopen, sub)
        n = n + 1
        local r = Row(n)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", menu, "TOPLEFT", sub and 26 or 10, -y)
        r.icon:SetTexture(icon)
        if icon then r.icon:Show() else r.icon:Hide() end
        r.label:ClearAllPoints()
        r.label:SetPoint("LEFT", r, "RIGHT", icon and 22 or 2, 0)
        r.label:SetText(label)
        r:SetChecked(checked and true or false)
        r.set, r.reopen = set, reopen
        r:Show()
        y = y + 21
    end
    local function head(text)
        nh = nh + 1
        local h = Head(nh, text)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -y - 4)
        h:Show()
        y = y + 20
    end
    head("Mostrar en el mapa")
    for k, kd in ipairs(KIND) do
        row(kd[2], o[kd[1]], function(v) o[kd[1]] = v end, kd[3], true)
        if o[kd[1]] and k <= 2 then
            local list = {}
            for t in pairs(here) do if g.types[t][1] == k then list[#list + 1] = t end end
            table.sort(list, function(a, b) return g.types[a][3] < g.types[b][3] end)
            for _, t in ipairs(list) do
                local ty = g.types[t]
                local ok = CanGather(ty)
                row(format("%s %s(%d)|r", ty[4], ok and "|cff9d9d9d" or "|cffff6060", ty[3]), not o.off[t],
                    function(v) o.off[t] = (not v) or nil end, TypeIcon(t), false, true)
            end
        end
    end
    y = y + 6
    head("Opciones")
    row("Solo lo que puedo juntar (según tu profesión)", o.only, function(v) o.only = v end, nil, true)
    row("Anotar lo que junto (se suma a la base)", o.record, function(v) o.record = v end)
    row("También en el minimapa", o.minimap, function(v) o.minimap = v end)
    nh = nh + 1
    local note = Head(nh, "")
    note:SetFont(H.FONT, 10)
    note:SetTextColor(0.7, 0.7, 0.7)
    note:SetWidth(256)
    note:SetJustifyH("LEFT")
    note:SetText("En el minimapa, con Buscar minerales o Buscar hierbas prendido, ese tipo lo muestra el juego: solo los que están de verdad.")
    note:ClearAllPoints()
    note:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -y - 4)
    note:Show()
    y = y + 30
    menu:SetHeight(y + 10)
    menu.catch:SetFrameStrata("FULLSCREEN")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
    menu.catch:Show()
    menu:Show()
end

T.BuildGather = function(win, after)
    btn = CreateFrame("Button", "ForeverHUDMapGather", win)
    btn:SetWidth(128); btn:SetHeight(22)
    btn:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    btn:SetBackdropColor(0.09, 0.07, 0.05, 1)
    btn:SetBackdropBorderColor(0.95, 0.82, 0.5, 1)
    btn:SetPoint("LEFT", after, "RIGHT", 4, 0)
    local t = btn:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 11)
    t:SetTextColor(1, 1, 1)
    t:SetPoint("LEFT", btn, "LEFT", 9, 0)
    t:SetText("Recolección")
    local a = btn:CreateTexture(nil, "OVERLAY")
    a:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    a:SetWidth(18); a:SetHeight(18)
    a:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(1, 0.82, 0, 0.15)
    hl:SetAllPoints(btn)
    btn:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        local ok, err = pcall(T.OpenGather)
        if not ok then H:Print("|cffff4040error en el menú Recolección:|r " .. tostring(err)) end
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Recolección", 1, 0.82, 0)
        GameTooltip:AddLine("Minerales, hierbas, cofres y bancos de peces en el mapa y el minimapa.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    T.gatherBtn = btn
end
end

local function DrawDetail()
    for _, b in ipairs(ui.objs) do b:Hide() end
    for _, b in ipairs(ui.rewards) do b:Hide() end
    for _, b in ipairs(ui.pre) do b:Hide() end
    ui.rewardHead:Hide(); ui.rewardText:SetText("")
    if T.other and T.other.type ~= "quest" then T.DrawEntity(); return end
    local q = selId and Q and Q[selId]
    local st = selId and not selAvail and log[selId]
    if not q or (not st and not selAvail) then
        ui.objHead:SetText("Objetivos de la misión")
        ui.title:SetText("Elegí una misión")
        ui.meta:SetText("")
        ui.body:SetText("Las que tenés en esta zona y las que podés tomar están en la lista de la derecha.")
        ui.desc.child:SetHeight(ui.body:GetHeight() + 4)
        ui.track:Hide()
        return
    end

    local code, why, pre, any
    if not st then code, why, pre, any = T.Status(selId) end
    local locked = code == "lock" and pre and #pre > 0
    if locked then T.DrawPre(pre, any) end

    -- objetivos
    local list = {}
    if locked then
        -- en su lugar, lo que hay que hacer antes
    elseif st then
        for _, b in ipairs(st.boards) do
            local name, have, need = b[1]:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)")
            local icon, iid
            if b[3] == "item" then icon, iid = ItemIcon(q, b[1]) end
            list[#list + 1] = { icon or KIND_ICON[b[3] or "event"] or KIND_ICON.event, have and (have .. "/" .. need) or "",
                b[2], b[1], iid }
        end
    else
        if q[13] then for _, iid in ipairs(q[13]) do
            local it = I[iid]
            if it then list[#list + 1] = { GetItemIcon and GetItemIcon(iid) or KIND_ICON.item, "", false, it[1], iid } end
        end end
        if q[11] then list[#list + 1] = { KIND_ICON.monster, "", false,
            Name("n", q[11][1]) .. (#q[11] > 1 and format(" y %d más", #q[11] - 1) or "") } end
        if q[12] then list[#list + 1] = { KIND_ICON.object, "", false,
            Name("o", q[12][1]) .. (#q[12] > 1 and format(" y %d más", #q[12] - 1) or "") } end
    end
    if not locked then ui.objHead:SetText(#list > 0 and "Objetivos de la misión" or "Sin objetivos: se entrega directo") end
    for i = 1, min(#list, 6) do
        local l = list[i]
        local b = Slot(ui.objs, ui.items, i)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", ui.items, "TOPLEFT", 12 + (i - 1) * 36, -28)
        b.tex:SetTexture(l[1])
        b.count:SetText(l[2])
        if l[3] then b.count:SetTextColor(0.4, 1, 0.4) else b.count:SetTextColor(1, 1, 1) end
        b.tip = function(tt)
            tt:SetText(l[4], 1, 0.82, 0, 1, true)
            if l[3] then tt:AddLine("Listo", 0.4, 1, 0.4) end
        end
        b:Show()
    end

    -- recompensa
    if not locked then ui.rewardHead:Show() end
    local desc
    local index = st and LogIndex(selId)
    local function fill(index)
        local rest, n, choose = {}, 0, 0
        WithLog(index, function()
            local text, goal = GetQuestLogQuestText()
            desc = { goal, text }
            local function add(kind, i, name, tex, count, quality)
                n = n + 1
                if n > 6 then return end
                local b = Slot(ui.rewards, ui.items, n)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", ui.items, "TOPLEFT", 12 + (n - 1) * 36, -84)
                b.tex:SetTexture(tex)
                b.count:SetText(count and count > 1 and count or "")
                b.count:SetTextColor(1, 1, 1)
                local id = selId
                b.tip = function(tt)
                    local function show()
                        local ix = LogIndex(id)
                        if ix then WithLog(ix, function()
                            if kind == "spell" then tt:SetQuestLogRewardSpell() else tt:SetQuestLogItem(kind, i) end
                        end) end
                    end
                    if LogIndex(id) then show() else WithOpenLog(show) end
                end
                b:Show()
            end
            for i = 1, GetNumQuestLogChoices() or 0 do
                local name, tex, count, quality = GetQuestLogChoiceInfo(i)
                choose = choose + 1
                add("choice", i, name, tex, count, quality)
            end
            for i = 1, GetNumQuestLogRewards() or 0 do
                local name, tex, count, quality = GetQuestLogRewardInfo(i)
                add("reward", i, name, tex, count, quality)
            end
            if GetQuestLogRewardSpell then
                local tex, name = GetQuestLogRewardSpell()
                if tex then add("spell", 1, name, tex) end
            end
            local money = GetQuestLogRewardMoney and GetQuestLogRewardMoney() or 0
            if money > 0 then rest[#rest + 1] = GetCoinTextureString and GetCoinTextureString(money, 10) or H.Money(money) end
            local xp = GetQuestLogRewardXP and GetQuestLogRewardXP() or 0
            if xp > 0 and (UnitLevel("player") or 1) < (MAX_PLAYER_LEVEL or 80) then rest[#rest + 1] = xp .. " de experiencia" end
            local honor = GetQuestLogRewardHonor and GetQuestLogRewardHonor() or 0
            if honor > 0 then rest[#rest + 1] = honor .. " de honor" end
        end)
        ui.rewardHead:SetText(choose > 1 and "Recompensa: elegís una" or "Recompensa")
        ui.rewardText:ClearAllPoints()
        ui.rewardText:SetPoint("TOPLEFT", ui.items, "TOPLEFT", 12, n > 0 and -122 or -86)
        ui.rewardText:SetText(table.concat(rest, "   "))
        if n == 0 and #rest == 0 then ui.rewardText:SetText("Sin objetos ni oro.") end
    end
    if index then
        fill(index)
    elseif st then
        WithOpenLog(function() local ix = LogIndex(selId); if ix then fill(ix) end end)
    elseif not locked then
        ui.rewardHead:SetText("Recompensa")
        ui.rewardText:ClearAllPoints()
        ui.rewardText:SetPoint("TOPLEFT", ui.items, "TOPLEFT", 12, -86)
        ui.rewardText:SetText(code == "done" and "Ya la cobraste." or "El juego recién la muestra cuando hablás con " .. (Givers(q, 6) or "quien te la da") .. ".")
    end

    -- descripción
    ui.title:SetText(st and st.title or q[1])
    for _, size in ipairs({ 15, 13, 11 }) do -- nombres largos, en letra más chica
        ui.title:SetFont(H.FONT, size)
        if ui.title:GetStringWidth() <= 314 then break end
    end
    local tg = ForeverHUDQuestsDB.tags and T.TAGS[ForeverHUDQuestsDB.tags[selId] or 0]
    local pd = T.Period(selId)
    ui.meta:SetText(format("Nivel %d · %s%s%s", Level(q), tg and format("|cff%s%s|r · ", tg[3], tg[1]) or "",
        pd and format("|cff%s%s|r · ", pd[3], pd[1]) or "", st and (st.complete and "Lista para entregar" or "En tu registro") or
        code == "done" and ("Ya la hiciste" .. (T.When(selId) and " (" .. T.When(selId) .. ")" or "")) or
        code == "lock" and "Todavía no se puede tomar" or code == "no" and "No la podés tomar" or "Para tomar"))
    local parts = {}
    local goal = desc and desc[1] and desc[1] ~= "" and desc[1] or q[20]
    if why and not locked then parts[#parts + 1] = "|cff5c1a08" .. why .. "|r" end
    if goal then parts[#parts + 1] = goal end
    local a, b = Givers(q, 6), Givers(q, 9)
    if a and a == b then
        parts[#parts + 1] = "|cff5c1a08" .. (st and "Te la dio y se entrega a: " or "Te la da y se entrega a: ") .. "|r" .. a
    else
        if a then parts[#parts + 1] = "|cff5c1a08" .. (st and "Te la dio: " or "Te la da: ") .. "|r" .. a end
        if b then parts[#parts + 1] = "|cff5c1a08Se entrega a: |r" .. b end
    end
    if desc and desc[2] and desc[2] ~= "" then parts[#parts + 1] = desc[2] end
    ui.body:SetText(table.concat(parts, "\n\n"))
    ui.desc.child:SetHeight(ui.body:GetHeight() + 4)
    ui.desc:UpdateScrollChildRect()
    if ui.lastSel ~= selId then
        ui.lastSel = selId
        ui.desc:SetVerticalScroll(0)
        local bar = _G["ForeverHUDMapDescScrollBar"]
        if bar then bar:SetValue(0) end
    end
    if index then
        ui.track:Show()
        ui.track:SetChecked(IsQuestWatched(index) and true or false)
    else
        ui.track:Hide()
    end
end

local function FooterCheck(name, parent, label, onClick)
    local c = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
    c:SetWidth(22)
    c:SetHeight(22)
    local t = _G[name .. "Text"]
    t:SetFontObject(GameFontNormalSmall)
    t:SetText(label)
    c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false, self) end)
    return c, t
end

local function BuildUI(win)
    ui = { rows = {}, heads = {}, objs = {}, rewards = {}, items = win.items }
    ui.list = Scroll("ForeverHUDMapList", win.list, 8, 8, LIST_W, 506)
    T.Build(win)
    ui.objHead = Text(win.items, 12, RED, 212)
    ui.objHead:SetPoint("TOPLEFT", win.items, "TOPLEFT", 11, -10)
    ui.rewardHead = Text(win.items, 12, RED, 212)
    ui.rewardHead:SetPoint("TOPLEFT", win.items, "TOPLEFT", 11, -66)
    ui.rewardText = Text(win.items, 10, INK, 212)
    ui.title = Text(win.desc, 15, RED, 320)
    ui.title:SetPoint("TOPLEFT", win.desc, "TOPLEFT", 12, -10)
    ui.title:SetHeight(18)
    ui.meta = Text(win.desc, 10, INK2, 320)
    ui.meta:SetPoint("TOPLEFT", win.desc, "TOPLEFT", 12, -29)
    ui.desc = Scroll("ForeverHUDMapDesc", win.desc, 12, 45, 300, 101)
    ui.body = Text(ui.desc.child, 11, INK, 298)
    ui.body:SetPoint("TOPLEFT", ui.desc.child, "TOPLEFT", 0, 0)
    ui.body:SetSpacing(2)

    local t
    ui.track = FooterCheck("ForeverHUDMapTrack", win, TRACK_QUEST or "Seguir misión", function(v, self)
        local ix = selId and LogIndex(selId)
        if not ix then return end
        if InCombatLockdown() then
            self:SetChecked(not v)
            H:Print("en combate no se puede cambiar el seguimiento de misiones.")
            return
        end
        if v then
            if GetNumQuestWatches() >= (MAX_WATCHABLE_QUESTS or 25) then
                self:SetChecked(false)
                UIErrorsFrame:AddMessage(format(QUEST_WATCH_TOO_MANY or "%d", MAX_WATCHABLE_QUESTS or 25), 1, 0.1, 0.1, 1)
                return
            end
            AddQuestWatch(ix)
        else
            RemoveQuestWatch(ix)
        end
        if WatchFrame_Update then WatchFrame_Update() end
    end)
    ui.track:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 12, 9)
    ui.show, t = FooterCheck("ForeverHUDMapShow", win, SHOW_QUEST_OBJECTIVES_ON_MAP_TEXT or "Mostrar objetivos de misión", function(v)
        DB().objectives = v
        -- la casilla de Blizzard también maneja los números del seguimiento
        local b = WorldMapQuestShowObjectives
        if b and not InCombatLockdown() and (b:GetChecked() and true or false) ~= v then b:Click() end
        Refresh()
    end)
    ui.show:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 250, 9)
    ui.low, t = FooterCheck("ForeverHUDMapLow", win, "De nivel bajo", function(v)
        DB().lowLevel = v
        Dirty()
        Refresh()
    end)
    ui.low:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 598, 9)
end

local function DrawUI()
    if not ui or not H.db.worldmap.single then return end
    ui.show:SetChecked(DB().objectives)
    ui.low:SetChecked(DB().lowLevel)
    if not Q then return end
    T.Draw()
    DrawDetail()
end

Refresh = function()
    if H.Map and WorldMapFrame and WorldMapFrame:IsShown() then H.Map:Refresh() end
end

---------------------------------------------------------------------------
-- Minimapa
---------------------------------------------------------------------------
local mini = { pins = {}, near = {}, rev = -1 }
local OUT = { [0] = 466.67, 400, 333.33, 266.67, 200, 133.33 }
local IN = { [0] = 300, 240, 180, 120, 80, 50 }

T.MiniDirty = function() mini.rev = -1 end
local function MiniHide(from) for i = from, #mini.pins do mini.pins[i]:Hide() end end

local function MiniPin(i)
    local b = mini.pins[i]
    if b then return b end
    b = CreateFrame("Frame", nil, Minimap)
    b:SetFrameLevel(Minimap:GetFrameLevel() + 3)
    b:EnableMouse(true)
    b.tex = b:CreateTexture(nil, "OVERLAY")
    b.tex:SetAllPoints(b)
    b:SetScript("OnEnter", function(self)
        if not self.data then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        self.data.tip(GameTooltip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    mini.pins[i] = b
    return b
end

local function MiniBuild(key, dims)
    local s, db, l = State(key), DB(), {}
    local function add(x, y, size, icon, color, tip, gray)
        l[#l + 1] = { x * dims[1], y * dims[2], size, icon, color, tip = tip, gray = gray }
    end
    if db.minimap and db.minimapDots and db.objectives then
        for _, e in ipairs(s.own) do
            for _, p in ipairs(Thin(e.pts, 9 / dims[1], 400)) do add(p[1], p[2], 7, DOT, e.color, DotTip(e, p)) end
        end
    end
    if db.minimap and db.available then for _, g in ipairs(s.avail) do add(g.x, g.y, 13, ICON_AVAIL, AvailColor(g), AvailTip(g), g.low or g.rep) end end
    if db.minimap and db.turnIn then
        for _, e in ipairs(s.own) do
            if e.st.complete then for _, p in ipairs(e.ends) do add(p[1], p[2], 13, ICON_TURNIN, nil, EndTip(p[3], { e.id })) end end
        end
    end
    if T.MiniGather then T.MiniGather(add, key) end
    mini.list, mini.key, mini.rev, mini.nearAt = l, key, rev, 0
end

local function MiniUpdate()
    if not (DB().minimap or DB().gather.minimap) or not Q or not Minimap:IsVisible() then MiniHide(1); return end
    local key = MapKey()
    local dims = key and MAPS[key]
    local px, py = GetPlayerMapPosition("player")
    if not dims or not px or (px == 0 and py == 0) then
        -- con el mapa cerrado se vuelve a tu zona (cada tanto: no en todas las instancias hay posición)
        local now = GetTime()
        if not WorldMapFrame:IsShown() and now - (mini.setAt or 0) > 3 then mini.setAt = now; SetMapToCurrentZone() end
        MiniHide(1)
        return
    end
    if key ~= mini.key or mini.rev ~= rev then MiniBuild(key, dims) end
    local x0, y0 = px * dims[1], py * dims[2]
    local now = GetTime()
    if now - (mini.nearAt or 0) > 1 then
        mini.nearAt = now
        wipe(mini.near)
        for _, p in ipairs(mini.list) do
            local dx, dy = p[1] - x0, p[2] - y0
            if dx * dx + dy * dy < 72900 and #mini.near < 200 then mini.near[#mini.near + 1] = p end
        end
    end
    local zoom = Minimap:GetZoom()
    local inside = tonumber(GetCVar("minimapZoom")) ~= zoom
    if GetCVar("minimapZoom") == GetCVar("minimapInsideZoom") then inside = IsIndoors and IsIndoors() end
    local yards = (inside and IN or OUT)[zoom] or 466.67
    local half = Minimap:GetWidth() / 2
    local k = half * 2 / yards
    local cosF, sinF = 1, 0
    if GetCVar("rotateMinimap") == "1" then
        local f = GetPlayerFacing() or 0
        cosF, sinF = math.cos(f), math.sin(f)
    end
    local ms = H.db.minimapskin
    local square = (GetMinimapShape and GetMinimapShape() == "SQUARE") or (ms and ms.enabled and ms.style and ms.square)
    local n = 0
    for _, p in ipairs(mini.near) do
        local dx, dy = (p[1] - x0) * k, -(p[2] - y0) * k
        local x, y = dx * cosF + dy * sinF, -dx * sinF + dy * cosF
        local lim = half - 4
        local ok
        if square then ok = math.abs(x) < lim and math.abs(y) < lim else ok = x * x + y * y < lim * lim end
        if ok then
            n = n + 1
            local b = MiniPin(n)
            if b.data ~= p then
                b.data = p
                b:SetWidth(p[3]); b:SetHeight(p[3])
                b.tex:SetTexture(p[4])
                b.tex:SetDesaturated(p.gray and 1 or nil)
                local c = p[5]
                if c then b.tex:SetVertexColor(c[1], c[2], c[3]) else b.tex:SetVertexColor(1, 1, 1) end
            end
            b:ClearAllPoints()
            b:SetPoint("CENTER", Minimap, "CENTER", x, y)
            b:Show()
        end
    end
    MiniHide(n + 1)
end

---------------------------------------------------------------------------
-- Tooltips de bichos, objetos del mundo e ítems
---------------------------------------------------------------------------
local idx, idxRev = nil, -1
Index = function()
    if idxRev == rev and idx then return idx end
    idx, idxRev = { n = {}, o = {}, i = {} }, rev
    local function put(t, k, qid, b)
        local l = t[k]
        if not l then l = {}; t[k] = l end
        for _, v in ipairs(l) do if v[1] == qid then return end end
        l[#l + 1] = { qid, b }
    end
    for _, qid in ipairs(logOrder) do
        local st = log[qid]
        if not st.complete and Q[qid] then
            EachTarget(qid, st, function(kind, id, b)
                if kind == "n" then put(idx.n, id, qid, b) elseif kind == "o" then put(idx.o, Name("o", id), qid, b) end
            end)
            if Q[qid][13] then
                for _, iid in ipairs(Q[qid][13]) do
                    local b = I[iid] and BoardFor(st, I[iid][1], "item")
                    put(idx.i, iid, qid, b)
                end
            end
        end
    end
    return idx
end

local function AddQuestLines(tt, list)
    if not list then return false end
    local added = false
    for _, v in ipairs(list) do
        local title = log[v[1]] and log[v[1]].title
        local dup = false -- el juego ya pone algunas: no repetirlas
        for i = 1, tt:NumLines() do
            local fs = _G[tt:GetName() .. "TextLeft" .. i]
            local t = fs and fs:GetText()
            if t and title and t:find(title, 1, true) then dup = true; break end
        end
        if title and not dup then
            tt:AddLine(format("[%d] %s", Level(Q[v[1]]), title) .. T.Tag(v[1]), 1, 0.82, 0)
            if v[2] then tt:AddLine("   " .. v[2][1], 1, 1, 1) end
            X.PartyLines(tt, v[1], v[2])
            added = true
        end
    end
    return added
end

local function OnUnit(tt)
    if not Q or not DB().tooltips then return end
    local _, unit = tt:GetUnit()
    unit = unit or "mouseover"
    if UnitIsPlayer(unit) then return end
    local guid = UnitGUID(unit)
    local kind = guid and tonumber(guid:sub(5, 5), 16)
    kind = kind and kind % 8
    if kind ~= 3 and kind ~= 5 then return end
    local id = tonumber(guid:sub(6, 12), 16)
    local added = AddQuestLines(tt, Index().n[id])
    -- misiones que te puede dar
    local give = starterOf["n" .. id]
    if give and DB().available then
        raceBit = raceBit or RACE_BIT[select(2, UnitRace("player"))] or 0
        classBit = classBit or CLASS_BIT[select(2, UnitClass("player"))] or 0
        local level, c = UnitLevel("player") or 1, 0
        for _, qid in ipairs(give) do
            local ok, low = Available(qid, Q[qid], level)
            if ok and (not low or DB().lowLevel) and c < 6 then
                c = c + 1
                tt:AddDoubleLine(QuestLine(qid), "Disponible", 1, 1, 1, 1, 0.82, 0)
                added = true
            end
        end
    end
    if added then tt:Show() end
end

local function OnItem(tt)
    if not Q or not DB().tooltips then return end
    local _, link = tt:GetItem()
    local id = link and tonumber(link:match("item:(%d+)"))
    if id and AddQuestLines(tt, Index().i[id]) then tt:Show() end
end

local lastObject
local function OnObject(tt)
    if not Q or not DB().tooltips or tt:GetUnit() or tt:GetItem() then return end
    if tt:GetOwner() ~= UIParent then return end -- los objetos del mundo no tienen dueño propio
    local fs = _G[tt:GetName() .. "TextLeft1"]
    local name = fs and fs:GetText()
    if not name or lastObject then return end
    lastObject = true
    if AddQuestLines(tt, Index().o[name]) then tt:Show() end
    lastObject = nil
end

---------------------------------------------------------------------------
-- Misiones hechas
---------------------------------------------------------------------------
local asked = 0
local function AskDone()
    if doneReady or not QueryQuestsCompleted then return end
    asked = asked + 1
    QueryQuestsCompleted()
    H:After(25, function()
        if doneReady then return end
        if asked < 3 then
            AskDone()
        else
            H:Print("|cffff8040el servidor no contestó qué misiones hiciste|r: pueden faltar ! de misiones que siguen a otra. " ..
                "Se usa la última lista guardada (" .. doneCount .. ").")
        end
    end)
end

local function CountDone()
    doneCount = 0
    for _ in pairs(done) do doneCount = doneCount + 1 end
end

local function MarkDone(id)
    if not id or done[id] then return end
    if Q and Q[id] and Q[id][19] then return end -- las repetibles se pueden volver a tomar
    done[id] = true
    DB().done[id] = true
    doneCount = doneCount + 1
    Dirty()
end

local function Report()
    if not Data() then return end
    H:Print(format("misiones hechas: |cffffffff%d|r (%s).  En tu registro: |cffffffff%d|r.", doneCount,
        doneReady and "las mandó el servidor" or "guardadas; el servidor todavía no contestó", #logOrder))
    local hid = 0
    for _ in pairs(DB().hidden) do hid = hid + 1 end
    local key = MapKey()
    if key then
        local s = State(key)
        local low, level = 0, UnitLevel("player") or 1
        for _, v in ipairs(StartersIn(key)) do
            for _, qid in ipairs(v[4]) do
                local ok, l = Available(qid, Q[qid], level)
                if ok and l then low = low + 1 end
            end
        end
        H:Print(format("mapa %s (%d): |cffffffff%d|r tuyas, |cffffffff%d|r para tomar, %d de nivel bajo%s.",
            GetMapInfo and GetMapInfo() or "?", key, #s.own, s.quests, low, DB().lowLevel and "" or " sin mostrar"))
    end
    if hid > 0 then H:Print(hid .. " escondidas por vos. /fhud misiones mostrar las trae de vuelta.") end
end

local function Cmd(arg)
    if (arg or ""):lower():find("mostrar") then
        wipe(DB().hidden)
        Dirty()
        Refresh()
        H:Print("se vuelven a mostrar todas las misiones que habías escondido.")
    else
        Report()
    end
end

---------------------------------------------------------------------------
-- Ayudas (v1.37.0): aceptar y entregar solo, avisos, sonidos, progreso de los
-- compañeros y marca en las nameplates.
---------------------------------------------------------------------------
H.defaults.questhelp = {
    accept = false,        -- aceptar solo
    acceptLow = false,     -- también las de nivel bajo
    turnIn = false,        -- entregar solo (si no hay que elegir recompensa)
    rejectStrangers = false, -- rechazar las que comparten desconocidos
    rejectBG = false,      -- rechazar las que comparten en campos de batalla
    announce = false,      -- avisar al grupo
    annRaid = false,       -- también en banda
    annObjective = true, annComplete = true, annAccept = false, annAbandon = false,
    starter = true,        -- avisarte si un objeto que juntaste empieza una misión
    sndObjective = true, sndComplete = true, sndProgress = false,
    party = true,          -- compartir el progreso con quien use ForeverHUD
    plates = true,         -- marca en las nameplates
}
local function HB() return H.db.questhelp end

-- PNJ y misiones que no conviene aceptar ni entregar solos (los que excluye
-- Questie: escoltas, entregas repetidas y elecciones que no se deshacen)
local NO_NPC, NO_QUEST = {}, {}
for id in ([[7802 12944 14567 14828 14921 15192 15378 15380 15458 15498 15499 15500 15503 15539 15700 15701 15731
15733 15734 15735 15736 15737 15738 15739 15761 15762 15763 15764 15765 15766 15767 15768 15909 18166
18253 18471 19935 19936 25112 25163]]):gmatch("%d+") do NO_NPC[tonumber(id)] = true end
for id in ([[155 219 309 349 434 435 648 660 665 667 731 836 863 889 898 938 945 976 994 995 1120 1121 1144 1222 1270
1273 1324 1393 1440 1560 2199 2742 2767 2845 2904 2948 2950 3367 3375 3382 3525 3982 4083 4121 4245 4261
4322 4491 4770 4781 4901 4904 4962 4963 4966 5042 5043 5044 5045 5046 5063 5067 5068 5166 5167 5203 5321
5713 5821 5943 5944 6132 6403 6482 6523 6544 6641 7046 7637 8196 8288 8367 8371 8385 8388 8548 8572 8573
8574 9212 9338 9446 9528 9729 9752 9868 9879 10051 10052 10191 10218 10310 10337 10346 10347 10406 10425
10451 10551 10552 10898 10922 10975 11085 11109 11110 11111 11112 11113 11114 11189 11241 11570 11673
11705 11733 11930 12082 12174 12567 12570 12618 12656 12671 12832 13221 13229 13284 13301 13481 13482
13926 13927]]):gmatch("%d+") do NO_QUEST[tonumber(id)] = true end

local function NpcId(unit)
    local guid = UnitGUID(unit)
    local kind = guid and tonumber(guid:sub(5, 5), 16)
    kind = kind and kind % 8
    if kind == 3 or kind == 5 then return tonumber(guid:sub(6, 12), 16) end
end

local function InBG()
    local inside, kind = IsInInstance()
    return inside and (kind == "pvp" or kind == "arena")
end

-- Sonidos ------------------------------------------------------------------
local SND = {
    sndComplete = "Sound\\Creature\\Peon\\PeonBuildingComplete1.wav",
    sndObjective = "Sound\\Interface\\iQuestUpdate.wav",
    sndProgress = "Sound\\Interface\\AuctionWindowOpen.wav",
}
local function Play(kind) if HB()[kind] and H.db.sound then PlaySoundFile(SND[kind]) end end

-- Avisos al grupo ------------------------------------------------------------
local function Say(text)
    local db = HB()
    if not db.announce or InBG() then return end
    local ch
    if GetNumRaidMembers() > 0 then ch = db.annRaid and "RAID" or nil
    elseif GetNumPartyMembers() > 0 then ch = "PARTY" end
    if ch then SendChatMessage("{rt1} ForeverHUD: " .. text, ch) end
end

local function Link(id)
    local i = LogIndex(id)
    return i and GetQuestLink and GetQuestLink(i) or (log[id] and log[id].title) or (Q and Q[id] and Q[id][1]) or "?"
end

-- Progreso de los compañeros --------------------------------------------------
local COMM = "FHUDQ"
local mates = {}        -- [nombre] = { [misión] = { "3/15", "0/1" } o "C" }
local toSend = {}
local function CanShare() return HB().party and GetNumPartyMembers() > 0 and GetNumRaidMembers() == 0 and not InBG() end

local function Pack(id)
    local st = log[id]
    if not st then return id .. ":X" end
    if st.complete then return id .. ":C" end
    local t = {}
    for i, b in ipairs(st.boards) do
        local a, n = b[1]:match("(%d+)%s*/%s*(%d+)")
        t[i] = a and (a .. "/" .. n) or (b[2] and "1/1" or "0/1")
    end
    return id .. ":" .. table.concat(t, ",")
end

local function Flush()
    if not CanShare() then wipe(toSend); return end
    local msg = "S"
    for id in pairs(toSend) do
        local p = Pack(id)
        if #msg + #p > 220 then SendAddonMessage(COMM, msg, "PARTY"); msg = "S" end
        msg = msg .. ";" .. p
    end
    if #msg > 1 then SendAddonMessage(COMM, msg, "PARTY") end
    wipe(toSend)
end

local function Receive(msg, sender)
    if sender == UnitName("player") then return end
    if msg == "Q" then
        if CanShare() then
            for _, id in ipairs(logOrder) do toSend[id] = true end
            H:After(1 + math.random() * 2, Flush)
        end
        return
    end
    if msg:sub(1, 1) ~= "S" then return end
    local t = mates[sender] or {}
    mates[sender] = t
    for id, data in msg:gmatch(";(%d+):([^;]*)") do
        id = tonumber(id)
        if data == "X" then t[id] = nil
        elseif data == "C" then t[id] = "C"
        else
            local l = {}
            for v in data:gmatch("[^,]+") do l[#l + 1] = v end
            t[id] = l
        end
    end
end

local lastParty = 0
local function PartyChanged()
    local n = GetNumRaidMembers() == 0 and GetNumPartyMembers() or 0
    local here = {}
    for i = 1, n do local name = UnitName("party" .. i); if name then here[name] = true end end
    for name in pairs(mates) do if not here[name] then mates[name] = nil end end
    if n > lastParty and CanShare() then
        SendAddonMessage(COMM, "Q", "PARTY")
        for _, id in ipairs(logOrder) do toSend[id] = true end
        H:After(2, Flush)
    end
    lastParty = n
end

-- Renglones con cuánto lleva cada compañero (b: objetivo; nil: todos)
X.PartyLines = function(tt, qid, b)
    if not HB().party then return end
    local st = log[qid]
    local index
    if b and st then for i, v in ipairs(st.boards) do if v[1] == b[1] then index = i end end end
    for name, t in pairs(mates) do
        local d = t[qid]
        if d then
            local text
            if d == "C" then text = "completa"
            elseif index then text = d[index]
            else text = table.concat(d, "  ") end
            if text then
                local _, class = UnitClass(name)
                local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
                tt:AddLine("   " .. name .. ": " .. text, c and c.r or 0.6, c and c.g or 0.8, c and c.b or 1)
            end
        end
    end
end

-- Cambios en el registro -------------------------------------------------------
X.LogChanged = function(old, new)
    -- al entrar o cambiar de zona el registro llega de a partes: no es un avance
    if not X.ready then return end
    local progress, objective, complete
    for id, st in pairs(new) do
        local o = old[id]
        local changed = not o or o.complete ~= st.complete
        if not o then
            T.Log("A", id, st.title)
            if HB().annAccept then Say("acepté " .. Link(id)) end
        else
            for i, b in ipairs(st.boards) do
                local v = o.boards[i]
                if v and v[1] ~= b[1] then changed = true end
                if v and b[2] and not v[2] then
                    objective = true
                    if HB().annObjective and not st.complete then Say("listo " .. b[1] .. " de " .. Link(id)) end
                elseif v and v[1] ~= b[1] then
                    local x, y = tonumber(v[1]:match("(%d+)%s*/")), tonumber(b[1]:match("(%d+)%s*/"))
                    if x and y and y > x then progress = true end
                end
            end
            if st.complete and not o.complete then
                complete = true
                if HB().annComplete then Say("completé " .. Link(id)) end
            end
        end
        if changed then toSend[id] = true end
    end
    for id, st in pairs(old) do
        if not new[id] then
            toSend[id] = true
            -- diario: entregada (recién se cobró) o abandonada
            if T.leaving == st.title then T.Log("X", id, st.title); T.leaving, T.turning = nil, nil
            elseif T.turning == id then T.Log("T", id, st.title); T.turning = nil end
        end
    end
    -- un solo sonido: el del cambio más importante
    if complete then Play("sndComplete") elseif objective then Play("sndObjective") elseif progress then Play("sndProgress") end
    if next(toSend) then H:After(1, Flush) end
end

-- Marca en las nameplates: el color y el número de la misión en el mapa -----------
-- (v1.69) X.PlateInfo es lo mismo sin mirar la opción de la marca: lo usan los
-- rayos de luz (UI\Beams.lua), que tienen su propia opción. Guarda también el
-- renglón del registro (b) para mostrar cuánto falta.
local plateNames, plateRev, plateKey
X.PlateInfo = function(name)
    if not name or not Q then return end
    -- con el mapa abierto puede estar mirando otra zona: se queda con la última
    local key = not WorldMapFrame:IsShown() and MapKey() or plateKey
    if plateRev ~= rev or plateKey ~= key then
        plateRev, plateKey, plateNames = rev, key, {}
        local num = {}
        if key then for _, e in ipairs(State(key).own) do if e.n then num[e.id] = e end end end
        for id, l in pairs(Index().n) do
            local nm = Name("n", id)
            for _, v in ipairs(l) do
                local e = num[v[1]]
                if e and (not plateNames[nm] or not plateNames[nm].n or e.n < plateNames[nm].n) then
                    plateNames[nm] = { n = e.n, color = e.color, b = v[2] }
                elseif not plateNames[nm] then
                    plateNames[nm] = { color = { 1, 0.82, 0 }, b = v[2] }
                end
            end
        end
    end
    return plateNames[name]
end
X.PlateMark = function(name)
    if not HB().plates then return end
    return X.PlateInfo(name)
end
H.QuestPlateMark = function(name) return X.PlateMark(name) end

-- (v1.69) Para los rayos de luz y la flecha (UI\Beams.lua) ---------------------
H.QuestBeamInfo = function(name)
    if not Q and not Data() then return end
    return X.PlateInfo(name)
end
H.QuestMapKey = function() return MapKey() end
H.QuestMapDims = function(key)
    if not key or (not Q and not Data()) then return end
    return MAPS[key]
end
-- Objetivos sin terminar y entregas del mapa: { x, y, nombre, color =, sub =, turnin = }
H.QuestArrowPoints = function(key)
    if not key or (not Q and not Data()) then return end
    local out = {}
    for _, e in ipairs(State(key).own) do
        if e.st.complete then
            for _, p in ipairs(e.ends) do
                out[#out + 1] = { p[1], p[2], p[3], turnin = true, sub = "Entregar: " .. (e.st.title or "?"),
                    icon = "Interface\\GossipFrame\\ActiveQuestIcon" }
            end
        else
            for _, p in ipairs(e.pts) do
                out[#out + 1] = { p[1], p[2], p[3], color = e.color, sub = (p[4] and p[4][1]) or e.st.title,
                    icon = "Interface\\GossipFrame\\AvailableQuestIcon" }
            end
        end
    end
    return out
end

-- Aceptar y entregar solo ------------------------------------------------------
local paused = false
local lastTry = { title = nil, at = 0, n = 0 }

-- Mayús al hablar con el PNJ: por esa vez, no hace nada solo
local function Running()
    if IsShiftKeyDown() then paused = true end
    return not paused
end

local function WindowsClosed()
    return not (GossipFrame and GossipFrame:IsShown()) and not (QuestFrame and QuestFrame:IsShown())
end

-- Freno: si la misma misión vuelve a aparecer enseguida, deja de insistir
local function Again(title)
    local now = GetTime()
    if lastTry.title == title and now - lastTry.at < 4 then
        lastTry.n = lastTry.n + 1
    else
        lastTry.title, lastTry.n = title, 1
    end
    lastTry.at = now
    return lastTry.n > 2
end

local function InLog(title)
    for id, st in pairs(log) do if st.title == title then return id, st end end
end

-- La misión que ofrece este PNJ con ese título
local function Offered(title)
    local npc = NpcId("npc") or NpcId("target")
    local l = npc and starterOf and starterOf["n" .. npc]
    if not l then return end
    local any
    for _, id in ipairs(l) do
        if Q[id][1] == title then
            any = any or id
            if not done[id] and not log[id] then return id end
        end
    end
    return any
end

local function AllowedNpc()
    local id = NpcId("npc") or NpcId("target")
    return not (id and NO_NPC[id])
end

local function WantAccept(title, trivial, daily, repeatable)
    if trivial and not HB().acceptLow then return false end
    if repeatable and not daily then return false end -- donaciones y canjes: se podrían repetir solos
    local id = Offered(title)
    return not (id and NO_QUEST[id])
end

local function WantTurnIn(title)
    local id = InLog(title)
    return not (id and NO_QUEST[id])
end

local function OnGossip()
    if not Running() or not AllowedNpc() then return end
    if HB().turnIn then
        local t = { GetGossipActiveQuests() }
        for i = 1, select("#", GetGossipActiveQuests()) / 4 do
            local title = t[i * 4 - 3]
            local _, st = InLog(title)
            if title and (t[i * 4] or (st and st.complete)) and WantTurnIn(title) and not Again(title) then
                SelectGossipActiveQuest(i)
                return
            end
        end
    end
    if HB().accept then
        local t = { GetGossipAvailableQuests() }
        for i = 1, select("#", GetGossipAvailableQuests()) / 5 do
            local title = t[i * 5 - 4]
            if title and WantAccept(title, t[i * 5 - 2], t[i * 5 - 1], t[i * 5]) and not Again(title) then
                SelectGossipAvailableQuest(i)
                return
            end
        end
    end
end

local function OnGreeting()
    if not Running() or not AllowedNpc() then return end
    if HB().turnIn then
        for i = 1, GetNumActiveQuests() do
            local title, complete = GetActiveTitle(i)
            local _, st = InLog(title)
            if (complete or (st and st.complete)) and WantTurnIn(title) and not Again(title) then SelectActiveQuest(i); return end
        end
    end
    if HB().accept then
        for i = 1, GetNumAvailableQuests() do
            local title = GetAvailableTitle(i)
            local trivial, daily, repeatable = GetAvailableQuestInfo(i)
            if WantAccept(title, trivial, daily, repeatable) and not Again(title) then SelectAvailableQuest(i); return end
        end
    end
end

local function IsKnown(unit)
    local name = UnitName(unit)
    if UnitIsInMyGuild and UnitIsInMyGuild(unit) then return true end
    for i = 1, GetNumFriends() or 0 do if GetFriendInfo(i) == name then return true end end
    return false
end

local function OnDetail()
    if UnitIsPlayer("questnpc") then -- la comparte otro jugador
        if (HB().rejectBG and InBG()) or (HB().rejectStrangers and not IsKnown("questnpc")) then
            H:Print(format("rechazada \"%s\", que compartió %s.", GetTitleText() or "?", UnitName("questnpc") or "?"))
            DeclineQuest()
        end
        return
    end
    if not HB().accept or not Running() or not AllowedNpc() then return end
    if QuestGetAutoAccept and QuestGetAutoAccept() then return end -- ya la aceptó el juego
    if QuestFlagsPVP and QuestFlagsPVP() then return end           -- el juego pide confirmar
    local title = GetTitleText()
    local id = Offered(title)
    local q = id and Q[id]
    if not q then return end -- no está en la base: que decida el jugador
    local flags = q[21] and q[21].flags or 0
    local daily = band(flags, 4096) > 0 or band(flags, 32768) > 0
    local low = (q[2] or 0) > 0 and q[2] < (UnitLevel("player") or 1) - GetQuestGreenRange()
    if not WantAccept(title, low, daily, q[19]) then return end
    AcceptQuest()
end

local function OnProgress()
    if not HB().turnIn or not Running() or not AllowedNpc() or not WantTurnIn(GetTitleText()) then return end
    if not IsQuestCompletable() or (GetQuestMoneyToGet() or 0) > 0 then return end
    CompleteQuest()
end

local function OnComplete()
    if not HB().turnIn or not Running() or not AllowedNpc() or not WantTurnIn(GetTitleText()) then return end
    local n = GetNumQuestChoices() or 0
    if n > 1 or (GetQuestMoneyToGet() or 0) > 0 then return end -- elegir o pagar, siempre a mano
    GetQuestReward(n)
end

-- Un objeto del botín empieza una misión --------------------------------------------
local function OnLoot(msg)
    if not HB().starter or not Q then return end
    local mine = false
    for _, f in ipairs({ LOOT_ITEM_SELF, LOOT_ITEM_PUSHED_SELF }) do
        local head = f and f:match("^(.-)%%s")
        if head and head ~= "" and msg:sub(1, #head) == head then mine = true end
    end
    if not mine then return end
    local id = tonumber(msg:match("item:(%d+)"))
    local quest = id and I[id] and I[id][5]
    if quest and quest > 0 and Q[quest] and not done[quest] and not log[quest] then
        H:Print(format("%s empieza la misión |cffffd100%s|r: clic derecho en el objeto para leerla.",
            msg:match("(|c%x+|Hitem.-|h|r)") or I[id][1], Q[quest][1]))
    end
end

X.Create = function(safe)
    local ev = CreateFrame("Frame")
    local on = {
        GOSSIP_SHOW = OnGossip, QUEST_GREETING = OnGreeting, QUEST_DETAIL = OnDetail, QUEST_PROGRESS = OnProgress,
        QUEST_COMPLETE = OnComplete, CHAT_MSG_LOOT = OnLoot, PARTY_MEMBERS_CHANGED = PartyChanged,
        RAID_ROSTER_UPDATE = PartyChanged,
        PLAYER_ENTERING_WORLD = function()
            X.ready = false
            X.turn = (X.turn or 0) + 1
            local turn = X.turn
            H:After(10, function() if X.turn == turn then X.ready = true end end)
        end,
        QUEST_ACCEPT_CONFIRM = function() -- escolta que empezó alguien del grupo
            if HB().accept and not IsShiftKeyDown() then ConfirmAcceptQuest(); StaticPopup_Hide("QUEST_ACCEPT") end
        end,
        CHAT_MSG_ADDON = function(prefix, msg, _, sender) if prefix == COMM then Receive(msg, sender) end end,
    }
    on.QUEST_FINISHED = function() H:After(0.5, function() if WindowsClosed() then paused = false end end) end
    on.GOSSIP_CLOSED = on.QUEST_FINISHED
    for e, fn in pairs(on) do on[e] = safe(e, fn); ev:RegisterEvent(e) end
    ev:SetScript("OnEvent", function(_, e, ...) on[e](...) end)
    hooksecurefunc("AbandonQuest", function()
        local name = GetAbandonQuestName and GetAbandonQuestName()
        T.leaving = name
        if name and HB().annAbandon then Say("abandoné " .. name) end
    end)
    H:After(10, PartyChanged)
end

X.Page = { key = "questhelp", title = "Misiones: ayudas", section = "ui", short = "Misiones (ayudas)", build = function(C, p)
    local function Set(k) return function(v) HB()[k] = v end end
    local function Get(k) return function() return HB()[k] end end
    local function SetSound(k) return function(v) HB()[k] = v; if v then PlaySoundFile(SND[k]) end end end
    local y = 0
    local function check(x, k, label, tip, set) C:Check(p, x, y, label, Get(k), (set or Set)(k), tip); y = y - 24 end
    C:Header(p, 0, y, "Hacer solo")
    y = y - 22
    check(0, "accept", "Aceptar las misiones al hablar con el PNJ",
        "Mantené Mayús al hablarle para que esa vez no haga nada. No acepta escoltas, JcJ ni canjes repetibles.")
    check(20, "acceptLow", "También las de nivel bajo")
    check(0, "turnIn", "Entregar las misiones completas",
        "Si hay que elegir una recompensa o pagar oro, lo deja para vos. Con Mayús, esa vez no hace nada.")
    check(0, "rejectStrangers", "Rechazar las que comparte alguien que no es amigo ni de tu hermandad")
    check(0, "rejectBG", "Rechazar las que comparten en campos de batalla")
    y = y - 6
    C:Header(p, 0, y, "Avisos")
    y = y - 22
    check(0, "announce", "Avisar en el chat del grupo", "Lo leen tus compañeros. Elegí abajo qué se avisa.")
    check(20, "annRaid", "También en banda")
    check(20, "annObjective", "Cuando terminás un objetivo")
    check(20, "annComplete", "Cuando completás una misión")
    check(20, "annAccept", "Cuando aceptás una")
    check(20, "annAbandon", "Cuando abandonás una")
    check(0, "starter", "Avisarte si un objeto que juntaste empieza una misión")
    y = y - 6
    C:Header(p, 0, y, "Sonidos, compañeros y nameplates")
    y = y - 22
    check(0, "sndComplete", "Sonido al completar una misión", nil, SetSound)
    check(0, "sndObjective", "Sonido al terminar un objetivo", nil, SetSound)
    check(0, "sndProgress", "Sonido en cada avance", nil, SetSound)
    check(0, "party", "Progreso de tus compañeros en los tooltips", "Solo de los que también usan ForeverHUD en tu grupo.")
    check(0, "plates", "Marca en las nameplates de los bichos que te sirven",
        "El mismo color y número que tiene la misión en el mapa.")
end }

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function Safe(name, fn)
    local told
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok and not told then
            told = true
            H:Print("|cffff4040error en misiones (" .. name .. "):|r " .. tostring(err))
        end
    end
end

function F:Create()
    if not H.Map then return end
    for id in pairs(DB().done) do done[id] = true end
    CountDone()
    H.Map.onWindow = BuildUI
    H.Map.onRefresh = DrawUI
    H.Map:Register("quests", "Misiones (para tomar, entregas y objetivos)", Pins)
    H.Map:Register("places", "Lugares: vuelos, posadas, buzones, vendedores, instructores", T.Places)
    H.Map:Register("gather", "Recolección: minerales, hierbas, cofres y bancos de peces", T.Gather)
    local gev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "LOOT_OPENED", "SKILL_LINES_CHANGED", "MINIMAP_UPDATE_TRACKING" }) do gev:RegisterEvent(e) end
    gev:SetScript("OnEvent", Safe("recolección", function(_, e, a1, a2) T.GatherEvent(e, a1, a2) end))

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_QUERY_COMPLETE", "QUEST_LOG_UPDATE", "PLAYER_LEVEL_UP",
        "UPDATE_FACTION", "SKILL_LINES_CHANGED", "ZONE_CHANGED_NEW_AREA", "UI_INFO_MESSAGE" }) do
        ev:RegisterEvent(e)
    end
    local pending = {}
    local function Soon(key, sec, fn)
        if pending[key] then return end
        pending[key] = true
        H:After(sec, function() pending[key] = nil; fn() end)
    end
    ev:SetScript("OnEvent", Safe("eventos", function(_, e, msg)
        if e == "PLAYER_ENTERING_WORLD" then
            -- la base se carga unos segundos después de entrar, no al abrir el mapa
            Soon("data", 6, function()
                if Data() then ReadReps(); ReadSkills(); T.GatherSkills(); ReadLog(); Refresh() end
            end)
            if not doneReady then Soon("done", 3, AskDone) end
        elseif e == "QUEST_QUERY_COMPLETE" then
            local t = {}
            local r = GetQuestsCompleted(t)
            if type(r) == "table" then t = r end
            local n = 0
            for _ in pairs(t) do n = n + 1 end
            if n > 0 or not next(done) then
                wipe(done)
                wipe(DB().done)
                for id in pairs(t) do done[id] = true; DB().done[id] = true end
            end
            CountDone()
            doneReady = true
            Dirty()
            Refresh()
        elseif e == "ZONE_CHANGED_NEW_AREA" then
            if not WorldMapFrame:IsShown() then SetMapToCurrentZone() end
        elseif e == "UPDATE_FACTION" then
            if GetTime() > ignoreUntil and Q then Soon("rep", 30, ReadReps) end
        elseif e == "SKILL_LINES_CHANGED" then
            if Q then Soon("skill", 3, ReadSkills) end
        elseif e == "UI_INFO_MESSAGE" then
            if X.Message(msg or "") then Soon("log", 0.5, function() if ReadLog(true) then Refresh() end end) end
        elseif e == "PLAYER_LEVEL_UP" then
            T.Log("L", tonumber(msg) or UnitLevel("player"))
            Soon("level", 1, function() Dirty(); Refresh() end)
        else
            if GetTime() < ignoreUntil then return end
            Soon("log", 0.5, function() if ReadLog() then Refresh() end end)
        end
    end))

    -- Misión entregada: queda como hecha sin esperar al servidor. El cliente
    -- 3.3.5 no tiene GetQuestID: se busca por el título en el registro.
    if GetQuestReward then
        hooksecurefunc("GetQuestReward", function()
            local title = GetTitleText and GetTitleText()
            for id, st in pairs(log) do if st.title == title then T.turning = id; MarkDone(id); break end end
        end)
    end
    -- Botón "Mostrar mapa" del registro: queda elegida esa misión
    if WorldMap_OpenToQuest then
        hooksecurefunc("WorldMap_OpenToQuest", function(id)
            if log[id] then selId, selAvail, scrollTo, T.tab, T.other = id, false, id, "now", nil; Refresh() end
        end)
    end

    -- Al abrir el mapa se relee lo de las zonas plegadas, si quedó algo pendiente
    WorldMapFrame:HookScript("OnShow", Safe("registro", function()
        if logStale and ReadLog(true) then Refresh() end
    end))

    local drv, acc = CreateFrame("Frame", nil, Minimap), 0
    local update = Safe("minimapa", MiniUpdate)
    drv:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.07 then return end
        acc = 0
        update()
    end)

    GameTooltip:HookScript("OnTooltipSetUnit", Safe("tooltip", OnUnit))
    GameTooltip:HookScript("OnTooltipSetItem", Safe("tooltip", OnItem))
    ItemRefTooltip:HookScript("OnTooltipSetItem", Safe("tooltip", OnItem))
    GameTooltip:HookScript("OnShow", Safe("tooltip", OnObject))

    X.Create(Safe)

    H.commands["misiones"] = Cmd
    H.commands["buscar"] = function(arg)
        if not Data() or not H.db.worldmap.single then return end
        if not WorldMapFrame:IsShown() then ToggleFrame(WorldMapFrame) end
        if not ui then return end
        T.Set("find")
        ui.find:SetText(arg or "")
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud buscar texto - busca una misión, PNJ, objeto o ítem y lo muestra en el mapa"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud misiones   - cuántas misiones hechas mandó el servidor y cuántas hay para tomar acá"
end

function F:Refresh() Dirty(); Refresh() end

function F:ConfigPages()
    return { { key = "quests", title = "Misiones en el mapa", section = "ui", short = "Misiones (mapa)", build = function(C, p)
        local function Set(k) return function(v) DB()[k] = v; Dirty(); Refresh() end end
        local function Get(k) return function() return DB()[k] end end
        local y = 0
        C:Header(p, 0, y, "Mapa del mundo")
        y = y - 24
        C:Check(p, 0, y, "! Misiones que podés tomar", Get("available"), Set("available"))
        y = y - 26
        C:Check(p, 20, y, "También las de nivel bajo (grises)", Get("lowLevel"), Set("lowLevel"))
        y = y - 26
        C:Check(p, 20, y, "También las repetibles y diarias (celestes)", Get("repeatable"), Set("repeatable"))
        y = y - 26
        C:Check(p, 0, y, "? Dónde entregar tus misiones completas", Get("turnIn"), Set("turnIn"))
        y = y - 26
        C:Check(p, 0, y, "Objetivos de tus misiones", Get("objectives"), Set("objectives"),
            "Un número de color por misión. De la que elijas en la lista se ven los puntos de cada PNJ u objeto.")
        y = y - 26
        C:Check(p, 20, y, "Puntos de todas las misiones a la vez", Get("allDots"), Set("allDots"),
            "Apagado, solo los de la misión elegida.")
        y = y - 34
        C:Header(p, 0, y, "Minimapa y tooltips")
        y = y - 24
        C:Check(p, 0, y, "Misiones en el minimapa", Get("minimap"), Set("minimap"))
        y = y - 26
        C:Check(p, 20, y, "También los objetivos", Get("minimapDots"), Set("minimapDots"))
        y = y - 26
        C:Check(p, 0, y, "En los tooltips, para qué misión sirve cada bicho u objeto", Get("tooltips"), Set("tooltips"))
        y = y - 34
        C:Button(p, 0, y, 210, "Mostrar las escondidas", function() Cmd("mostrar") end,
            "Mayús + clic sobre un ! esconde esa misión. Este botón las trae a todas de vuelta.")
        C:Button(p, 220, y, 150, "Revisar misiones", function() Report() end,
            "Escribe en el chat cuántas misiones hechas mandó el servidor y cuántas hay para tomar en este mapa.")
        y = y - 34
        C:Text(p, 0, y, "|cff999999Datos: ForeverHUD_Quests (de Questie-335, GPLv3, en español). " ..
            "En un servidor privado puede haber misiones que no coincidan.|r")
    end }, X.Page }
end

---------------------------------------------------------------------------
-- Para la guía del registro de misiones (QuestGuide.lua, v1.42.0)
---------------------------------------------------------------------------
do
    H.QuestAPI = {
        Data = function() return Data() end,
        Status = function(id) return T.Status(id) end,
        ForMe = function(q) return T.ForMe(q) end,
        Done = function(id) return done[id] and true or false end,
        InLog = function(id) return log[id] and true or false end,
        Tag = function(id, dark) return T.Tag(id, dark) end,
        -- Lleva el mapa del addon a la misión (como la pestaña Buscar)
        Show = function(id)
            if not Data() then return end
            if not (H.db.worldmap and H.db.worldmap.single) then
                H:Print("para ver la misión en el mapa, prendé la opción del mapa en una sola ventana (/fhud).")
                return
            end
            if not WorldMapFrame:IsShown() then ToggleFrame(WorldMapFrame) end
            if not ui then return end
            T.Set("find")
            T.Pick("quest", id)
        end,
    }
end
