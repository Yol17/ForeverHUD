-- ForeverHUD - UI\QuestGuide.lua
-- Registro de misiones propio con el estilo del mapa del addon (v1.43.0).
-- v1.42.0 puso una guía tipo wiki dentro del registro de Blizzard (maqueta C);
-- al probarla el usuario pidió que se pareciera al mapa, "más amplia y
-- entendible". Eligió la maqueta "1" (lista a la izquierda y página grande a
-- la derecha) con la pestaña "Mis misiones" de la maqueta "3":
--   - Mis misiones: tus misiones en recuadros por zona (número de color y
--     avance), y a la derecha su detalle: objetivos, recompensa, descripción
--     y "Es parte de ...: paso N de M" con el botón "Ver en la Guía".
--     Abandonar, Compartir y Seguir abajo de la lista.
--   - Guía: legendarios, misiones de clase, accesos, monturas, cadenas
--     largas, reputaciones, eventos, diarias y profesiones; cada entrada con su
--     página: qué es, quién la puede hacer, cómo empieza, qué hace falta, la
--     cadena en dos columnas (hechas, la que sigue y las que faltan) y el paso
--     elegido con "Ver en el mapa".
-- La tecla L abre esta ventana en lugar del registro de Blizzard (se puede
-- apagar en la configuración: entonces se abre con /fhud registro).
-- Datos: ForeverHUD_Quests (por H.QuestAPI, en QuestPins.lua) y la tabla HAND
-- de acá abajo (objetos importantes, accesos y monturas, armada a mano).

local H = ForeverHUD
local F = {}
H:RegisterFeature("questguide", F)

H.defaults.questguide = {
    enabled = true, -- la tecla L abre esta ventana (si no, el registro de Blizzard)
    open = {},      -- categorías y grupos abiertos de la guía
    pos = nil,      -- dónde quedó la ventana
}
local function DB() return H.db.questguide end

local band = bit.band
local format, floor, min, max = string.format, math.floor, math.min, math.max
local tinsert, tsort = table.insert, table.sort


---------------------------------------------------------------------------
-- Tabla a mano: objetos importantes (por la misión con la que empieza y las
-- misiones con las que termina; la cadena del medio sale sola de la base).
--   start = primera misión (opcional), ends = { última(s) }, item = id del
--   objeto, sub = qué es, note = aclaración, off = por qué no se puede hacer.
---------------------------------------------------------------------------
local HAND = {
    legend = {
        { name = "Agonía de Sombras", start = 24545, ends = { 24549 }, item = 49623,
            sub = "Hacha de dos manos legendaria",
            note = "Se hace en la Ciudadela de la Corona de Hielo, en banda de 25." },
        { name = "Quel'Delar", start = { 14443, 24554 }, ends = { 24795, 24796, 24798, 24799, 24800, 24801 },
            sub = "Arma legendaria a elección",
            note = "Empieza con la empuñadura maltrecha, que cae en las mazmorras de la Ciudadela de la Corona de Hielo (Foso de Saron, Forja de Almas y Cámaras de Reflexión)." },
        { name = "Val'anyr, Martillo de los antiguos reyes", start = 13622, ends = { 13629 }, item = 46017,
            sub = "Maza legendaria de sanador",
            note = "Hacen falta 30 fragmentos de Val'anyr, que caen en Ulduar (25)." },
        { name = "Trueno Furioso", start = 7785, ends = { 7787 }, item = 19019,
            sub = "Espada legendaria",
            note = "Hacen falta las dos vinculaciones que caen en el Núcleo de Magma." },
        { name = "Atiesh, el gran báculo del guardián", start = 9250, ends = { 9251, 9257, 9269, 9270, 9271 },
            sub = "Bastón legendario",
            off = "Depende de la Naxxramas de nivel 60, que no está en 3.3.5." },
    },
    keys = {
        { name = "El Planetario Celestial (Algalon, Ulduar 10)", ends = { 13607 } },
        { name = "El Planetario Celestial (Algalon, Ulduar 25)", ends = { 13816 } },
        { name = "La llave heroica del Iris de enfoque (Malygos 25)", ends = { 13375 } },
    },
    mounts = {
        { name = "Corcel vil (Brujo)", ends = { 3631, 4487, 4488, 4489, 4490 } },
        { name = "Corcel nefasto xorothiano (Brujo)", ends = { 7631 } },
        { name = "Dracos Ala Abisal", ends = { 11109, 11110, 11111, 11112, 11113, 11114 },
            note = "Hace falta Exaltado con Ala Abisal (Valle Sombraluna)." },
    },
}

for _, l in pairs(HAND) do for _, e in ipairs(l) do e.hand = true end end

-- Categorías de Questie que no son zonas (zona negativa)
local SORTS = {
    [-22] = "Festividades", [-241] = "Torneo Argenta", [-284] = "Especiales", [-344] = "Legendarias",
    [-364] = "Feria de la Luna Negra", [-365] = "Guerra de Ahn'Qiraj", [-366] = "Festival Lunar",
    [-367] = "Reputación", [-368] = "Invasión de la Plaga", [-369] = "Festival de Fuego del Solsticio de Verano",
    [-370] = "Fiesta de la Cerveza", [-374] = "Jardín Noble", [-375] = "Generosidad del Peregrino",
    [-376] = "Amor en el aire", [-1] = "Épicas", [-25] = "Campos de batalla",
}
local EVENT_SORTS = { -22, -364, -366, -369, -370, -374, -375, -376, -241, -368, -365, -284 }
-- Profesiones: id de habilidad de Questie (campo 18) y su categoría
local SKILLS = { [171] = "Alquimia", [164] = "Herrería", [333] = "Encantamiento", [202] = "Ingeniería",
    [182] = "Herboristería", [165] = "Peletería", [186] = "Minería", [197] = "Sastrería", [185] = "Cocina",
    [129] = "Primeros auxilios", [356] = "Pesca", [755] = "Joyería", [773] = "Inscripción", [393] = "Desuello" }
local SKILL_SORT = { [-181] = 171, [-182] = 165, [-201] = 202, [-101] = 356, [-304] = 185, [-324] = 129,
    [-264] = 197, [-121] = 164, [-373] = 755, [-371] = 773, [-24] = 182 }

local RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16, Tauren = 32, Gnome = 64, Troll = 128,
    BloodElf = 512, Draenei = 1024 }
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64,
    MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local CLASS_ES = { WARRIOR = "Guerrero", PALADIN = "Paladín", HUNTER = "Cazador", ROGUE = "Pícaro", PRIEST = "Sacerdote",
    DEATHKNIGHT = "Caballero de la Muerte", SHAMAN = "Chamán", MAGE = "Mago", WARLOCK = "Brujo", DRUID = "Druida" }
local ALL_CLASSES = 2047
local ALLIANCE, HORDE = 1101, 690

local READY = "Interface\\RaidFrame\\ReadyCheck-Ready"
local NOTREADY = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local LOCK = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"
local ICON = { done = READY, avail = "Interface\\GossipFrame\\AvailableQuestIcon",
    turn = "Interface\\GossipFrame\\ActiveQuestIcon", log = "Interface\\GossipFrame\\IncompleteQuestIcon",
    lock = LOCK, no = NOTREADY }

local CATS = {
    { key = "legend", name = "Legendarios", hand = "legend" },
    { key = "class", name = "Misiones de clase" },
    { key = "keys", name = "Accesos a bandas", hand = "keys" },
    { key = "mounts", name = "Monturas por misión", hand = "mounts" },
    { key = "chains", name = "Cadenas largas por zona" },
    { key = "rep", name = "Reputaciones" },
    { key = "events", name = "Eventos y festividades" },
    { key = "daily", name = "Diarias y semanales" },
    { key = "prof", name = "Profesiones" },
}

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
local Q, N, O
local function API() return H.QuestAPI end
local function Data()
    if Q then return true end
    local api = API()
    if not api or not api.Data() then return false end
    local db = ForeverHUDQuestsDB
    Q, N, O = db.quests, db.npcs, db.objects
    return Q ~= nil
end

local myRace, myClass, myToken
local function Bits()
    if myRace then return end
    myRace = RACE_BIT[select(2, UnitRace("player"))] or 0
    myToken = select(2, UnitClass("player"))
    myClass = CLASS_BIT[myToken] or 0
end
local function RaceOK(q) return not (q[4] and q[4] ~= 0 and band(q[4], myRace) == 0) end
local function ClassOK(q, cls) return not (q[5] and q[5] ~= 0 and band(q[5], cls or myClass) == 0) end
local function Fits(q, cls) return q and RaceOK(q) and ClassOK(q, cls) end
local function Repeats(q)
    local f = q[21] and q[21].flags
    return q[19] or (f and (band(f, 4096) > 0 or band(f, 32768) > 0))
end
local function Starts(q) return q[6] or q[7] or q[8] end
local function Done(id) return API().Done(id) end

local function ZoneOf(q)
    local z = q and q[17]
    if not z then return nil end
    if z < 0 then return SORTS[z] end
    local db = ForeverHUDQuestsDB
    local key = db.zones and db.zones[z]
    return key and db.zoneNames and db.zoneNames[key]
end
-- objetos que en la base están en inglés y dan muchas misiones
local OBJ_ES = { ["Wanted!"] = "un cartel de Se busca", ["Wanted Poster"] = "un cartel de Se busca",
    ["Wanted Board"] = "un tablón de Se busca", ["Bounty Board"] = "un tablón de recompensas",
    ["Notice Board"] = "un tablón de anuncios" }
local function Npc(list, kind)
    local id = list and list[1]
    local e = id and (kind == "n" and N or O)[id]
    local name = e and e[1]
    if name and kind == "o" then name = OBJ_ES[name] or name end
    return name
end
local function Giver(q) return Npc(q[6], "n") or Npc(q[7], "o") end
local function Ender(q) return Npc(q[9], "n") or Npc(q[10], "o") end

local ACC = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n" }
local function Plain(t)
    t = t or ""
    if t:find("\195", 1, true) then t = t:gsub("\195[\128-\191]", ACC) end
    return t:lower()
end

-- Grafo de previas: fwd[a] = misiones que se abren después de a; pre[b] = las de antes
local G
local function Graph()
    if G then return G end
    G = { fwd = {}, pre = {}, prevn = {} }
    local function link(a, b)
        if a == b or not Q[a] or not Q[b] then return end
        local f = G.fwd[a]
        if not f then f = {}; G.fwd[a] = f end
        f[#f + 1] = b
        local p = G.pre[b]
        if not p then p = {}; G.pre[b] = p end
        p[#p + 1] = a
    end
    for id, q in pairs(Q) do
        if q[14] then for _, p in ipairs(q[14]) do link(p, id) end end
        if q[15] then for _, p in ipairs(q[15]) do link(p, id) end end
        if q[21] and q[21].next and Q[q[21].next] then
            link(id, q[21].next)
            G.prevn[q[21].next] = G.prevn[q[21].next] or {}
            tinsert(G.prevn[q[21].next], id)
        end
    end
    return G
end

local LIMIT = 80
local function Walk(from, dir, ok, out)
    local queue, i, n = { from }, 1, 0
    while queue[i] and n < LIMIT do
        local id = queue[i]
        i = i + 1
        for _, nx in ipairs(G[dir][id] or {}) do
            if not out[nx] and ok(nx) then
                out[nx] = true
                n = n + 1
                queue[#queue + 1] = nx
            end
        end
    end
    return out
end

-- (v1.43.2) Las previas de verdad: todas las del campo 14 ("pide todas"), una sola
-- del campo 15 ("pide una de estas": la que hiciste, o la primera que es para
-- vos) y la anterior por "siguiente". Antes se tomaban todas las del 15 y se
-- metían ramas que no hacían falta.
local function Ancestors(from, ok, out)
    local queue, i, n = { from }, 1, 0
    local function add(p)
        if p and not out[p] and Q[p] and ok(p) then
            out[p] = true
            n = n + 1
            queue[#queue + 1] = p
        end
    end
    while queue[i] and n < LIMIT do
        local q = Q[queue[i]]
        local id = queue[i]
        i = i + 1
        for _, p in ipairs(q[14] or {}) do add(p) end
        if q[15] then
            local pick
            for _, p in ipairs(q[15]) do
                if Q[p] and ok(p) then
                    if Done(p) then pick = p; break end
                    pick = pick or p
                end
            end
            add(pick)
        end
        for _, p in ipairs(G.prevn[id] or {}) do add(p) end
    end
    return out
end

-- Orden: primero las que no dependen de otra del grupo
local function Order(set)
    local list, depth = {}, {}
    for id in pairs(set) do list[#list + 1] = id; depth[id] = 0 end
    for _ = 1, #list do
        local changed = false
        for _, id in ipairs(list) do
            for _, p in ipairs(G.pre[id] or {}) do
                if set[p] and depth[p] + 1 > depth[id] then depth[id] = depth[p] + 1; changed = true end
            end
        end
        if not changed then break end
    end
    tsort(list, function(a, b)
        if depth[a] ~= depth[b] then return depth[a] < depth[b] end
        local la, lb = Q[a][2] or 0, Q[b][2] or 0
        if la ~= lb then return la < lb end
        return a < b
    end)
    return list
end

-- La cadena de una entrada: { ids en orden }, y si es de otra clase
local function Chain(e)
    if e.chain then return e.chain, e.other end
    Graph()
    local opens
    local function build(cls)
        opens = nil
        local function ok(id) local q = Q[id]; return Fits(q, cls) and (e.rep or not Repeats(q)) end
        local set = {}
        if e.quest then
            -- (v1.43.1) antes se juntaba todo lo que se abría después (una zona
            -- entera, como Corona de Hielo, salía como "cadena" de 91 pasos).
            -- Ahora: las previas que pide de verdad, y hacia adelante solo
            -- mientras se abra una sola misión; donde se abren varias, se corta
            -- y se avisa ("Después se abren ...").
            if Q[e.quest] then
                set[e.quest] = true
                Ancestors(e.quest, ok, set)
                local cur = e.quest
                for _ = 1, LIMIT do
                    local kids, seen = {}, {}
                    for _, nx in ipairs(G.fwd[cur] or {}) do
                        if not seen[nx] and not set[nx] and ok(nx) then seen[nx] = true; kids[#kids + 1] = nx end
                    end
                    if #kids == 1 then
                        cur = kids[1]
                        set[cur] = true
                    else
                        if #kids > 1 then opens = kids end
                        break
                    end
                end
            end
        else
            local up = {}
            for _, id in ipairs(e.ends or {}) do
                if Q[id] and Fits(Q[id], cls) then up[id] = true; Ancestors(id, ok, up) end
            end
            if e.start then
                -- tiene que estar la primera (si no, la cadena no es para este personaje)
                local starts = type(e.start) == "table" and e.start or { e.start }
                for _, s in ipairs(starts) do
                    if up[s] then
                        local down = { [s] = true }
                        Walk(s, "fwd", function(id) return up[id] end, down)
                        set = down
                        break
                    end
                end
            else
                set = up
            end
        end
        return set
    end
    local set = build(e.cls)
    local other = false
    if not next(set) then set = build(ALL_CLASSES); other = true end
    e.chain, e.other, e.opens = Order(set), other and not e.cls, opens
    return e.chain, e.other
end

---------------------------------------------------------------------------
-- Categorías armadas desde la base (una sola vez)
---------------------------------------------------------------------------
local groupsOf = {}

-- (v1.43.1) todas las misiones del conjunto (no solo la primera de cada cadena),
-- por nivel; las que tienen el mismo nombre (versiones por facción) una vez
local function All(set, cls, rep)
    local out, seen = {}, {}
    for id in pairs(set) do
        local q = Q[id]
        local k = q[1] .. "|" .. (q[2] or 0)
        if not seen[k] or id < seen[k].quest then
            if seen[k] then seen[k].quest = id
            else
                -- nivel 0 o -1 (la misión sube con vos): se ordena por el nivel desde el que se toma
                local lv = (q[2] and q[2] > 0) and q[2] or q[3]
                local e = { name = q[1], quest = id, cls = cls, rep = rep, level = lv }
                seen[k] = e
                out[#out + 1] = e
            end
        end
    end
    tsort(out, function(a, b)
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
        return a.name < b.name
    end)
    return out
end

local function SortGroups(list)
    tsort(list, function(a, b) return a.name < b.name end)
    return list
end

local BUILD = {}
-- (v1.43.1) "De la clase": las de la categoría de clase de Questie (instructor e
-- historia de la clase) y las de nivel bajo solo para esa clase. "Equipo y
-- bandas": las otras que puede tomar solo esa clase (o dos), como las de
-- Naxxramas, Ahn'Qiraj o Zul'Gurub. Las que son "para todas menos una" (una
-- versión para el Caballero de la Muerte y otra para el resto) no son de clase.
local CLASS_SORT = { WARRIOR = -81, PALADIN = -141, HUNTER = -261, ROGUE = -162, PRIEST = -262, DEATHKNIGHT = -372,
    SHAMAN = -82, MAGE = -161, WARLOCK = -61, DRUID = -263 }
local function Classes(mask)
    local n = 0
    for _, b in pairs(CLASS_BIT) do if band(mask, b) > 0 then n = n + 1 end end
    return n
end
BUILD.class = function()
    local out = {}
    for _, tok in ipairs(CLASSES) do
        local cb, sort, own, gear = CLASS_BIT[tok], CLASS_SORT[tok], {}, {}
        for id, q in pairs(Q) do
            if RaceOK(q) and Starts(q) then
                local m = q[5] or 0
                if q[17] == sort and (m == 0 or band(m, cb) > 0) then
                    own[id] = true
                elseif m ~= 0 and band(m, cb) > 0 and Classes(m) <= 2 then
                    if Classes(m) == 1 and (q[2] or 0) > 0 and q[2] < 60 then own[id] = true else gear[id] = true end
                end
            end
        end
        local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[tok]) or CLASS_ES[tok]
        local g1 = { key = tok, name = name, entries = All(own, cb) }
        local g2 = { key = tok .. "-gear", name = name .. ": equipo y bandas", entries = All(gear, cb) }
        if tok == myToken then
            tinsert(out, 1, g2); tinsert(out, 1, g1)
        else
            out[#out + 1] = g1; out[#out + 1] = g2
        end
    end
    return out
end
BUILD.prof = function()
    local sets = {}
    for id, q in pairs(Q) do
        local sk = (q[18] and q[18][1]) or (q[17] and SKILL_SORT[q[17]])
        if sk and SKILLS[sk] and Fits(q) and Starts(q) then
            sets[sk] = sets[sk] or {}
            sets[sk][id] = true
        end
    end
    local out = {}
    for sk, set in pairs(sets) do out[#out + 1] = { key = tostring(sk), name = SKILLS[sk], entries = All(set, nil, true) } end
    return SortGroups(out)
end
BUILD.events = function()
    local sets = {}
    for id, q in pairs(Q) do
        if q[17] and SORTS[q[17]] and Fits(q) and Starts(q) then
            sets[q[17]] = sets[q[17]] or {}
            sets[q[17]][id] = true
        end
    end
    local out = {}
    for _, s in ipairs(EVENT_SORTS) do
        if sets[s] then out[#out + 1] = { key = tostring(s), name = SORTS[s], entries = All(sets[s], nil, true) } end
    end
    return out
end
BUILD.daily = function()
    local byZone = {}
    for id, q in pairs(Q) do
        local f = q[21] and q[21].flags
        if f and (band(f, 4096) > 0 or band(f, 32768) > 0) and Fits(q) and Starts(q) then
            local z = ZoneOf(q) or "Otras"
            byZone[z] = byZone[z] or {}
            local l = byZone[z]
            l[#l + 1] = { name = q[1], quest = id, rep = true, level = q[2],
                tag = band(f, 32768) > 0 and "semanal" or "diaria" }
        end
    end
    local out = {}
    for z, l in pairs(byZone) do
        tsort(l, function(a, b) return a.name < b.name end)
        out[#out + 1] = { key = z, name = z, entries = l }
    end
    return SortGroups(out)
end
BUILD.rep = function()
    local names, sets = {}, {}
    for name, fid in pairs(ForeverHUDQuestsDB.factions or {}) do names[fid] = name end
    for id, q in pairs(Q) do
        local r = q[21] and q[21].minRep
        if r and names[r[1]] and Fits(q) and Starts(q) then
            sets[r[1]] = sets[r[1]] or {}
            sets[r[1]][id] = true
        end
    end
    local out = {}
    for fid, set in pairs(sets) do out[#out + 1] = { key = tostring(fid), name = names[fid], entries = All(set, nil, true) } end
    return SortGroups(out)
end
BUILD.chains = function()
    local function ok(id) local q = Q[id]; return Fits(q) and not Repeats(q) end
    local byZone = {}
    for id, q in pairs(Q) do
        if ok(id) and Starts(q) and G.fwd[id] then
            local root = true
            for _, p in ipairs(G.pre[id] or {}) do if ok(p) then root = false; break end end
            if root then
                local e = { name = q[1], quest = id, level = q[2] }
                local n = #Chain(e)
                if n >= 6 then
                    e.size = n
                    local z = ZoneOf(q) or "Otras"
                    byZone[z] = byZone[z] or {}
                    local l = byZone[z]
                    l[#l + 1] = e
                end
            end
        end
    end
    local out = {}
    for z, l in pairs(byZone) do
        tsort(l, function(a, b) if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end return a.name < b.name end)
        out[#out + 1] = { key = z, name = z, entries = l }
    end
    return SortGroups(out)
end

local function Groups(cat)
    if not groupsOf[cat.key] then
        Graph()
        local ok, res = pcall(BUILD[cat.key])
        if not ok then
            H:Print("|cffff4040error en la guía (" .. cat.key .. "):|r " .. tostring(res))
            res = {}
        end
        groupsOf[cat.key] = res
    end
    return groupsOf[cat.key]
end

---------------------------------------------------------------------------
-- Filas de la lista de la guía
---------------------------------------------------------------------------
local rows = {}
local selected            -- entrada elegida (su página está a la derecha)
local query               -- texto del buscador (sin tildes), o nil

local function IsOpen(key)
    local v = DB().open[key]
    if v == nil then return key == "class:" .. (myToken or "") end
    return v
end

local function Search(text)
    local out = {}
    for id, q in pairs(Q) do
        if q[1] and Fits(q) and Starts(q) and Plain(q[1]):find(text, 1, true) then
            out[#out + 1] = { name = q[1], quest = id, level = q[2], rep = true }
        end
    end
    tsort(out, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.quest < b.quest end)
    return out
end

local function BuildRows()
    wipe(rows)
    if not Data() then
        rows[1] = { kind = "note", name = "Falta la base de misiones (ForeverHUD_Quests)." }
        return
    end
    Bits()
    if query then
        local found = Search(query)
        rows[#rows + 1] = { kind = "cat", key = "found", name = format("Resultados (%d)", #found), fixed = true }
        for i = 1, min(#found, 100) do rows[#rows + 1] = { kind = "entry", e = found[i], depth = 1 } end
        if #found > 100 then rows[#rows + 1] = { kind = "note", name = format("Hay %d más: escribí un poco más.", #found - 100) } end
        return
    end
    for _, cat in ipairs(CATS) do
        local open = IsOpen(cat.key)
        rows[#rows + 1] = { kind = "cat", key = cat.key, name = cat.name, open = open }
        if open then
            if cat.hand then
                for _, e in ipairs(HAND[cat.hand]) do rows[#rows + 1] = { kind = "entry", e = e, depth = 1 } end
            else
                for _, g in ipairs(Groups(cat)) do
                    local k = cat.key .. ":" .. g.key
                    local gopen = IsOpen(k)
                    rows[#rows + 1] = { kind = "sub", key = k, name = format("%s (%d)", g.name, #g.entries), open = gopen }
                    if gopen then
                        for _, e in ipairs(g.entries) do rows[#rows + 1] = { kind = "entry", e = e, depth = 2 } end
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- La ventana (mismas medidas, marco, pergamino y filas que el mapa)
---------------------------------------------------------------------------
local WIN_W, WIN_H = 902, 640
local LIST_W = 262                 -- como la lista del mapa
local PW = 540                     -- ancho útil de la página
local INK, INK2, RED, GREEN = { 0.15, 0.09, 0.03 }, { 0.29, 0.20, 0.09 }, { 0.36, 0.10, 0.03 }, { 0.08, 0.38, 0.08 }
local GREY, ORANGE, GOLD = { 0.38, 0.34, 0.28 }, { 0.62, 0.30, 0.0 }, { 0.55, 0.36, 0.0 }
local PARCH = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal"
local DOT = "Interface\\AddOns\\ForeverHUD\\Media\\Dot"
local QICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local COLORS = { -- los mismos del mapa: un color por misión
    { 1, 0.35, 0.28 }, { 0.22, 0.86, 1 }, { 0.58, 0.94, 0.24 }, { 1, 0.48, 0.85 }, { 1, 0.62, 0.20 }, { 0.55, 0.62, 1 },
    { 0.20, 0.90, 0.65 }, { 0.80, 0.50, 1 }, { 1, 0.75, 0.70 }, { 0.75, 0.90, 1 }, { 0.80, 0.80, 0.45 }, { 0.90, 0.90, 0.90 },
}

local win
local ui = { rows = {}, secs = {}, fs = {}, cards = {}, items = {} }
local tab = "log"
local logQid, logIdx          -- misión tuya elegida (id y su lugar en el registro)
local Draw, DrawPage

local function Text(parent, size, color, w)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, size)
    t:SetTextColor(color[1], color[2], color[3])
    t:SetJustifyH("LEFT")
    t:SetJustifyV("TOP")
    if w then t:SetWidth(w) end
    return t
end

local function Parchment(parent, x, y, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    f:SetWidth(w); f:SetHeight(h)
    f:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.89, 0.80, 0.60, 1)
    f:SetBackdropBorderColor(0.75, 0.58, 0.28, 1)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetTexture(PARCH)
    t:SetAlpha(0.35)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
    t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
    return f
end

-- recuadro como las filas del mapa (crema con borde marrón; dorado si está elegido)
local function BoxColor(f, on)
    if on then
        f:SetBackdropColor(1, 0.90, 0.58, 1)
        f:SetBackdropBorderColor(0.85, 0.55, 0.05, 1)
    else
        f:SetBackdropColor(0.97, 0.92, 0.80, 0.95)
        f:SetBackdropBorderColor(0.62, 0.50, 0.30, 0.9)
    end
end
local function Boxed(f)
    f:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    BoxColor(f, false)
end

-- botón como las pestañas del mapa
local function Btn(parent, text, w, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(24)
    b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(H.FONT, 11)
    b.text:SetPoint("CENTER", b, "CENTER", 0, 1)
    b.text:SetText(text)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(1, 0.82, 0, 0.15)
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    b.SetOn = function(self, on)
        self:SetBackdropColor(on and 0.48 or 0.12, on and 0.35 or 0.09, on and 0.13 or 0.06, 1)
        self:SetBackdropBorderColor(on and 0.95 or 0.55, on and 0.82 or 0.45, on and 0.5 or 0.28, 1)
        if on then self.text:SetTextColor(1, 1, 1) else self.text:SetTextColor(1, 0.82, 0) end
    end
    b.SetEnabledLook = function(self, on)
        if on then self:Enable(); self:SetAlpha(1) else self:Disable(); self:SetAlpha(0.45) end
    end
    b:SetOn(false)
    b:SetScript("OnClick", function(self, button) H:Sound("igMainMenuOptionCheckBoxOn"); onClick(self, button) end)
    return b
end

local function Scroll(name, parent, x, y, w, h)
    local s = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
    s.scrollBarHideable = true
    s:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    s:SetWidth(w); s:SetHeight(h)
    local c = CreateFrame("Frame", name .. "Child", s)
    c:SetWidth(w); c:SetHeight(h)
    s:SetScrollChild(c)
    s.child = c
    return s
end

local function Tip(owner, fill)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    fill(GameTooltip)
    GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Lista de la izquierda: títulos de sección y filas en recuadros
---------------------------------------------------------------------------
local function Sec(i)
    local b = ui.secs[i]
    if b then return b end
    b = CreateFrame("Button", nil, ui.list.child)
    b:SetWidth(LIST_W); b:SetHeight(20)
    b.text = Text(b, 12, RED, LIST_W - 50)
    b.text:SetPoint("LEFT", b, "LEFT", 2, 0)
    b.count = Text(b, 11, RED)
    b.count:SetJustifyH("RIGHT")
    b.count:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(0.6, 0.3, 0.1, 0.12)
    hl:SetAllPoints(b)
    b:SetScript("OnClick", function(self) if self.onClick then H:Sound("igMainMenuOptionCheckBoxOn"); self.onClick() end end)
    ui.secs[i] = b
    return b
end

local function Row(i)
    local r = ui.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, ui.list.child)
    r:SetWidth(LIST_W)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Boxed(r)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(1, 1, 1, 0.25)
    hl:SetPoint("TOPLEFT", r, "TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -3, 3)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 7, -7)
    r.num = r:CreateFontString(nil, "OVERLAY")
    r.num:SetFont(H.FONT, 11)
    r.num:SetTextColor(0.08, 0.05, 0.02)
    r.num:SetPoint("CENTER", r.icon, "CENTER", 0, 0)
    r.title = Text(r, 12, INK, LIST_W - 58)
    r.title:SetPoint("TOPLEFT", r, "TOPLEFT", 38, -7)
    r.lines = {}
    r:SetScript("OnClick", function(self, button) if self.onClick then self.onClick(button) end end)
    r:SetScript("OnEnter", function(self) if self.tip then Tip(self, self.tip) end end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ui.rows[i] = r
    return r
end

-- icon: { tex, color = {r,g,b} | nil, num = texto | nil, size }
local function FillRow(r, y, on, icon, title, tcolor, lines)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", 0, -y)
    r:SetWidth(LIST_W)
    BoxColor(r, on)
    local sz = icon.size or 24
    r.icon:SetWidth(sz); r.icon:SetHeight(sz)
    r.icon:SetTexture(icon.tex)
    r.icon:SetTexCoord(icon.crop and 0.07 or 0, icon.crop and 0.93 or 1, icon.crop and 0.07 or 0, icon.crop and 0.93 or 1)
    if icon.color then r.icon:SetVertexColor(icon.color[1], icon.color[2], icon.color[3]) else r.icon:SetVertexColor(1, 1, 1) end
    r.icon:SetDesaturated(icon.grey and true or false)
    r.num:SetText(icon.num or "")
    r.title:SetText(title)
    local c = tcolor or INK
    r.title:SetTextColor(c[1], c[2], c[3])
    local h = 7 + r.title:GetHeight()
    for i, l in ipairs(lines) do
        local t = r.lines[i]
        if not t then t = Text(r, 10.5, INK2, LIST_W - 58); r.lines[i] = t end
        t:SetText(l[1])
        local lc = l[2] or INK2
        t:SetTextColor(lc[1], lc[2], lc[3])
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", r, "TOPLEFT", 38, -h - 2)
        t:Show()
        h = h + t:GetHeight() + 2
    end
    for i = #lines + 1, #r.lines do r.lines[i]:Hide() end
    h = max(38, h + 8)
    r:SetHeight(h)
    r:Show()
    return y + h + 4
end

---------------------------------------------------------------------------
-- Página de la derecha: piezas que se reusan en cada dibujo
---------------------------------------------------------------------------
local P = { fs = 0, cards = 0, items = 0 }
local function PText(size, color, w)
    P.fs = P.fs + 1
    local t = ui.fs[P.fs]
    if not t then t = Text(ui.page.child, size, color, w); ui.fs[P.fs] = t end
    t:SetFont(H.FONT, size)
    t:SetTextColor(color[1], color[2], color[3])
    t:SetWidth(w or PW)
    t:SetJustifyH("LEFT")
    t:ClearAllPoints()
    t:Show()
    return t
end

local function Card()
    P.cards = P.cards + 1
    local c = ui.cards[P.cards]
    if not c then
        c = CreateFrame("Button", nil, ui.page.child)
        c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        Boxed(c)
        c.icon = c:CreateTexture(nil, "ARTWORK")
        c.num = c:CreateFontString(nil, "OVERLAY")
        c.num:SetFont(H.FONT, 11)
        c.num:SetTextColor(1, 1, 1)
        c.num:SetPoint("CENTER", c.icon, "CENTER", 0, 0)
        c:SetScript("OnClick", function(self, button) if self.onClick then self.onClick(button) end end)
        c:SetScript("OnEnter", function(self) if self.tip then Tip(self, self.tip) end end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        ui.cards[P.cards] = c
    end
    c:SetFrameLevel(ui.page.child:GetFrameLevel() + 1)
    c.onClick, c.tip = nil, nil
    c.icon:Hide(); c.num:SetText("")
    if c.segs then for _, sg in ipairs(c.segs) do sg:Hide() end end
    if c.fs then for _, t in ipairs(c.fs) do t:Hide() end end
    c.fsn = 0
    if c.fill then c.fill:Hide() end
    c:EnableMouse(false)
    BoxColor(c, false)
    c:ClearAllPoints()
    c:Show()
    return c
end

-- texto dentro de una tarjeta (cada tarjeta tiene los suyos, por encima de ella)
local function CText(card, size, color, w, x, y)
    card.fs = card.fs or {}
    card.fsn = (card.fsn or 0) + 1
    local t = card.fs[card.fsn]
    if not t then t = Text(card, size, color, w); card.fs[card.fsn] = t end
    t:SetFont(H.FONT, size)
    t:SetTextColor(color[1], color[2], color[3])
    t:SetWidth(w)
    t:SetJustifyH("LEFT")
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
    t:Show()
    return t
end

local function ItemButton()
    P.items = P.items + 1
    local b = ui.items[P.items]
    if not b then
        b = CreateFrame("Button", nil, ui.page.child)
        b:SetWidth(36); b:SetHeight(36)
        b.tex = b:CreateTexture(nil, "ARTWORK")
        b.tex:SetAllPoints(b)
        b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
        b.border = b:CreateTexture(nil, "OVERLAY")
        b.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        b.border:SetBlendMode("ADD")
        b.border:SetWidth(64); b.border:SetHeight(64)
        b.border:SetPoint("CENTER", b, "CENTER", 0, 0)
        b:SetScript("OnEnter", function(self) if self.tip then Tip(self, self.tip) end end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self)
            if self.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link) end
        end)
        ui.items[P.items] = b
    end
    b:SetFrameLevel(ui.page.child:GetFrameLevel() + 3)
    b.tip, b.link = nil, nil
    b.count:SetText("")
    b.border:Hide()
    b:ClearAllPoints()
    b:Show()
    return b
end

local function PageBegin()
    P.fs, P.cards, P.items = 0, 0, 0
    ui.mapBtn:Hide(); ui.guideBtn:Hide(); ui.itemBtn:Hide()
end
local function PageEnd(height)
    for i = P.fs + 1, #ui.fs do ui.fs[i]:Hide() end
    for i = P.cards + 1, #ui.cards do ui.cards[i]:Hide() end
    for i = P.items + 1, #ui.items do ui.items[i]:Hide() end
    ui.page.child:SetHeight(max(10, height))
end

-- tarjetas lado a lado del mismo alto: list = { {title, body}, ... }
local function CardRow(y, list)
    local n = #list
    local gap = 10
    local w = floor((PW - gap * (n - 1)) / n)
    local hmax, made = 0, {}
    for i, it in ipairs(list) do
        local c = Card()
        c:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", (i - 1) * (w + gap), -y)
        c:SetWidth(w)
        local t = CText(c, 12, RED, w - 20, 10, 8)
        t:SetText(it[1])
        local b = CText(c, 11, INK, w - 20, 10, 12 + t:GetHeight())
        b:SetText(it[2])
        local h = 20 + t:GetHeight() + b:GetHeight()
        hmax = max(hmax, h)
        made[i] = c
    end
    for _, c in ipairs(made) do c:SetHeight(hmax) end
    return y + hmax + 12
end

---------------------------------------------------------------------------
-- Datos de una misión de la base (para las dos pestañas)
---------------------------------------------------------------------------
local function ClassList(mask)
    if not mask or mask == 0 then return nil end
    local t = {}
    for _, tok in ipairs(CLASSES) do
        if band(mask, CLASS_BIT[tok]) > 0 then t[#t + 1] = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[tok]) or CLASS_ES[tok] end
    end
    if #t == #CLASSES then return nil end
    return table.concat(t, ", ")
end

-- " · Banda (25)" (el tipo, con el color del mapa)
local function Tag(id)
    local t = API().Tag(id, true) or ""
    local inner = t:match("^ %((.*)%)$")
    return inner and (" · " .. inner) or t
end

-- (v1.43.1) la cadena sin los pasos que no son para vos (la versión de la otra
-- facción o de otra clase, o una que ya no se puede porque hiciste la otra)
local function Visible(e)
    local chain, other = Chain(e)
    if other or e.cls then return chain, other end
    local keep = {}
    for _, id in ipairs(chain) do if API().Status(id) ~= "no" then keep[#keep + 1] = id end end
    if #keep == 0 then return chain, other end
    return keep, other
end

-- (v1.43.3) "Qué hace falta", explicado según los tipos de la cadena
local NEED = {
    { "Banda", "Se hace en banda: hace falta un grupo de banda." },
    { "Heroica", "Se hace en una mazmorra en dificultad heroica." },
    { "Mazmorra", "Se hace en una mazmorra, con un grupo de 5." },
    { "Élite", "Hay enemigos de élite: conviene ir en grupo." },
    { "JcJ", "Es de JcJ (contra jugadores)." },
    { "Escolta", "Hay que escoltar a alguien: no te alejes." },
    { "Semanal", "Se puede repetir una vez por semana." },
    { "Diaria", "Se puede repetir una vez por día." },
}
local function NeedText(chain, single)
    local found = {}
    for _, id in ipairs(chain) do
        local tg = Tag(id):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        for _, n in ipairs(NEED) do if tg:find(n[1], 1, true) then found[n[1]] = true end end
    end
    local out = {}
    for _, n in ipairs(NEED) do
        if found[n[1]] then
            local t = n[2]
            if not single and n[1] ~= "Diaria" and n[1] ~= "Semanal" then t = "Algunos pasos: " .. t:sub(1, 1):lower() .. t:sub(2) end
            out[#out + 1] = t
        end
    end
    if found.Banda then
        for i = #out, 1, -1 do if out[i]:find("élite", 1, true) then table.remove(out, i) end end
    end
    if #out == 0 then return nil end
    return table.concat(out, "|n")
end

local STATUS_TEXT = { done = "Hecha", log = "En tu registro", turn = "Lista para entregar", avail = "Para tomar ahora" }
local STATUS_COLOR = { done = GREEN, avail = GOLD, log = GOLD, turn = GOLD }

-- ¿De qué entrada a mano es parte esta misión? (para "Es parte de")
local handOf
local function HandOf(qid)
    if not handOf then
        handOf = {}
        for _, l in pairs(HAND) do
            for _, e in ipairs(l) do
                for _, id in ipairs(Chain(e)) do handOf[id] = handOf[id] or e end
            end
        end
    end
    return handOf[qid]
end

---------------------------------------------------------------------------
-- Pestaña "Mis misiones"
---------------------------------------------------------------------------
local function LogQid(i)
    local link = GetQuestLink(i)
    local id = link and tonumber(link:match("quest:(%d+)"))
    return id
end

local function LogItems()
    local out, n = {}, 0
    local num = GetNumQuestLogEntries() or 0
    for i = 1, num do
        local title, level, tag, group, isHeader, collapsed, complete, daily = GetQuestLogTitle(i)
        if title then
            if isHeader then
                out[#out + 1] = { kind = "head", index = i, title = title, collapsed = collapsed, count = 0 }
            else
                n = n + 1
                local h = out[#out]
                for k = #out, 1, -1 do if out[k].kind == "head" then out[k].count = out[k].count + 1; break end end
                out[#out + 1] = { kind = "quest", index = i, title = title, level = level, tag = tag, group = group,
                    complete = complete, daily = daily, qid = LogQid(i), n = n }
            end
        end
    end
    return out
end

local function LogTitle(e)
    local tag = e.tag
    if e.daily then tag = tag and (tag .. ", " .. (DAILY or "Diaria")) or (DAILY or "Diaria") end
    if e.group and e.group > 1 and tag then tag = tag .. " " .. e.group end
    return format("[%d] %s%s", e.level or 0, e.title, tag and ("  |cff7a2a0a(" .. tag .. ")|r") or "")
end

local function LogLines(e)
    local lines = {}
    if e.complete and e.complete > 0 then
        local q = Q and e.qid and Q[e.qid]
        local en = q and Ender(q)
        lines[1] = { en and ("Completa: volvé con " .. en) or "Completa: volvé a entregarla", GREEN }
        return lines
    elseif e.complete and e.complete < 0 then
        lines[1] = { "Fracasada", RED }
        return lines
    end
    local nb = GetNumQuestLeaderBoards(e.index) or 0
    for j = 1, min(nb, 2) do
        local text, _, done = GetQuestLogLeaderBoard(j, e.index)
        if text then lines[#lines + 1] = { text, done and GREEN or INK2 } end
    end
    if nb > 2 then lines[#lines + 1] = { format("y %d más", nb - 2), INK2 } end
    return lines
end

local function DrawLogList()
    local items = LogItems()
    local y, nr, ns = 4, 0, 0
    -- la elegida: por id (el lugar cambia al plegar zonas o tomar misiones)
    local found
    for _, e in ipairs(items) do
        if e.kind == "quest" and ((logQid and e.qid == logQid) or (not logQid and e.index == logIdx)) then found = e end
    end
    if not found then
        for _, e in ipairs(items) do if e.kind == "quest" then found = e; break end end
    end
    logIdx = found and found.index or nil
    logQid = found and found.qid or nil
    for _, e in ipairs(items) do
        if e.kind == "head" then
            ns = ns + 1
            local b = Sec(ns)
            b:ClearAllPoints()
            b:SetWidth(LIST_W)
            b:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", 0, -(y + (ns > 1 and 4 or 0)))
            b.text:SetFont(H.FONT, 12)
            b.text:SetTextColor(RED[1], RED[2], RED[3])
            b.text:SetText((e.collapsed and "+ " or "– ") .. e.title)
            b.count:SetText(e.count > 0 and e.count or "")
            b.onClick = function()
                if e.collapsed then ExpandQuestHeader(e.index) else CollapseQuestHeader(e.index) end
            end
            b:Show()
            y = y + 24 + (ns > 1 and 4 or 0)
        else
            nr = nr + 1
            local r = Row(nr)
            local icon
            if e.complete and e.complete > 0 then
                icon = { tex = "Interface\\GossipFrame\\ActiveQuestIcon", size = 22 }
            else
                icon = { tex = DOT, color = COLORS[(e.n - 1) % #COLORS + 1], num = e.n, size = 22 }
            end
            y = FillRow(r, y, e == found, icon, LogTitle(e), INK, LogLines(e))
            r.onClick = function(button)
                logQid, logIdx = e.qid, e.index
                if button == "RightButton" and e.qid then API().Show(e.qid) end
                Draw()
            end
            r.tip = function(tt)
                tt:SetText(e.title, 1, 0.82, 0)
                tt:AddLine("Clic: ver el detalle. Clic derecho: verla en el mapa.", 0.7, 0.7, 0.7, true)
            end
        end
    end
    if #items == 0 then
        ns = ns + 1
        local b = Sec(ns)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", 0, -y)
        b.text:SetText("No tenés misiones. Mirá la Guía.")
        b.count:SetText("")
        b.onClick = function() tab = "guide"; Draw() end
        b:Show()
        y = y + 24
    end
    for i = nr + 1, #ui.rows do ui.rows[i]:Hide() end
    for i = ns + 1, #ui.secs do ui.secs[i]:Hide() end
    ui.list.child:SetHeight(y + 8)
    local _, numQuests = GetNumQuestLogEntries()
    ui.count:SetText(format("Misiones: %d/%d", numQuests or 0, MAX_QUESTLOG_QUESTS or 25))
end

local function DrawLogButtons()
    local i = logIdx
    local ok = i and i > 0
    ui.abandon:SetEnabledLook(ok)
    ui.track:SetEnabledLook(ok)
    ui.push:SetEnabledLook(ok and GetQuestLogPushable and (function() SelectQuestLogEntry(i); return GetQuestLogPushable() end)() and (GetNumPartyMembers() or 0) > 0)
    ui.track.text:SetText(ok and IsQuestWatched(i) and "Dejar de seguir" or "Seguir")
end

-- "Es parte de": tarjeta con la cadena en segmentos y "Ver en la Guía"
local function PartOf(y, qid)
    if not (Q and qid and Q[qid]) then return y end
    local hand = HandOf(qid)
    local e = hand or { quest = qid, name = Q[qid][1] }
    local chain = Visible(e)
    if #chain < 2 then return y end
    local pos = 0
    for k, id in ipairs(chain) do if id == qid then pos = k end end
    local c = Card()
    BoxColor(c, true)
    c:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
    c:SetWidth(PW)
    local name = hand and hand.name or "una cadena"
    local t = CText(c, 12, INK, PW - 150, 12, 9)
    t:SetText(format("Es parte de %s: paso %d de %d%s", hand and ("|cff9a4a00" .. name .. "|r") or name, pos, #chain,
        pos == #chain and " (la última)" or ""))
    -- un segmento por paso (hasta 20): hechos en verde, este en dorado
    c.segs = c.segs or {}
    -- (v1.43.2) si hay más de 20, se ven los 20 alrededor de tu paso
    local nseg = min(#chain, 20)
    local from = max(1, min(pos - 10, #chain - nseg + 1))
    local sw = min(26, floor((PW - 170) / nseg) - 3)
    for k = 1, nseg do
        local sg = c.segs[k]
        if not sg then sg = c:CreateTexture(nil, "ARTWORK"); c.segs[k] = sg end
        local id = chain[from + k - 1]
        if id == qid then sg:SetTexture(0.88, 0.69, 0.13, 1)
        elseif Done(id) then sg:SetTexture(0.25, 0.54, 0.16, 1)
        else sg:SetTexture(0.72, 0.63, 0.44, 1) end
        sg:SetWidth(sw); sg:SetHeight(6)
        sg:ClearAllPoints()
        sg:SetPoint("TOPLEFT", c, "TOPLEFT", 12 + (k - 1) * (sw + 3), -(16 + t:GetHeight()))
        sg:Show()
    end
    c:SetHeight(max(48, 24 + t:GetHeight() + 14))
    local gb = ui.guideBtn
    gb:SetParent(c)
    gb:ClearAllPoints()
    gb:SetPoint("RIGHT", c, "RIGHT", -10, 0)
    gb:SetFrameLevel(c:GetFrameLevel() + 2)
    gb.entry = e
    gb:Show()
    return y + c:GetHeight() + 12
end

local function DrawLogPage()
    PageBegin()
    local i = logIdx
    if not i then
        local t = PText(13, INK2)
        t:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -4)
        t:SetText("Elegí una misión de la lista.")
        PageEnd(40)
        return
    end
    SelectQuestLogEntry(i)
    local title, level, tag = GetQuestLogTitle(i)
    local qid = logQid
    local q = Q and qid and Q[qid]
    local y = 0
    local t = PText(18, RED)
    t:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
    t:SetText(title or "")
    y = y + t:GetHeight() + 4
    local parts = { "Nivel " .. (level or 0) }
    if tag then parts[#parts + 1] = "|cff7a2a0a" .. tag .. "|r" end
    local z = q and ZoneOf(q)
    if z then parts[#parts + 1] = z end
    if q then
        local gv, en = Giver(q), Ender(q)
        if gv and gv == en then parts[#parts + 1] = "la da y se entrega: " .. gv
        else
            if gv then parts[#parts + 1] = "la da: " .. gv end
            if en then parts[#parts + 1] = "se entrega a: " .. en end
        end
    end
    local sub = PText(11, INK2)
    sub:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
    sub:SetText(table.concat(parts, " · "))
    y = y + sub:GetHeight() + 12

    y = PartOf(y, qid)

    -- Objetivos y recompensa, lado a lado
    local desc, objectives = GetQuestLogQuestText()
    local half = floor((PW - 10) / 2)
    local co = Card()
    co:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
    co:SetWidth(half)
    local h1 = CText(co, 12.5, RED, half - 20, 10, 8); h1:SetText(QUEST_OBJECTIVES or "Objetivos")
    local oy = 12 + h1:GetHeight()
    local ot = CText(co, 11, INK, half - 20, 10, oy); ot:SetText(objectives or "")
    oy = oy + ot:GetHeight() + 6
    local nb = GetNumQuestLeaderBoards(i) or 0
    for j = 1, nb do
        local text, _, done = GetQuestLogLeaderBoard(j, i)
        if text then
            local l = CText(co, 11, done and GREEN or INK, half - 26, 14, oy)
            l:SetText("• " .. text)
            oy = oy + l:GetHeight() + 3
        end
    end
    local cr = Card()
    cr:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", half + 10, -y)
    cr:SetWidth(half)
    local h2 = CText(cr, 12.5, RED, half - 20, 10, 8); h2:SetText(REWARDS or "Recompensas")
    local ry = 12 + h2:GetHeight()
    local nChoice, nReward = GetNumQuestLogChoices() or 0, GetNumQuestLogRewards() or 0
    local money = GetQuestLogRewardMoney() or 0
    local function items(kind, n, label)
        if n == 0 then return end
        local l = CText(cr, 11, INK2, half - 20, 10, ry); l:SetText(label)
        ry = ry + l:GetHeight() + 4
        local x = 10
        for k = 1, n do
            local name, tex, count, quality
            if kind == "choice" then name, tex, count, quality = GetQuestLogChoiceInfo(k) else name, tex, count, quality = GetQuestLogRewardInfo(k) end
            if x + 36 > half - 6 then x = 10; ry = ry + 40 end
            local b = ItemButton()
            b:SetParent(cr)
            b:SetFrameLevel(cr:GetFrameLevel() + 2)
            b:SetPoint("TOPLEFT", cr, "TOPLEFT", x, -ry)
            b.tex:SetTexture(tex)
            if count and count > 1 then b.count:SetText(count) end
            local qc = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
            if qc and quality > 1 then b.border:SetVertexColor(qc.r, qc.g, qc.b); b.border:Show() end
            b.link = GetQuestLogItemLink and GetQuestLogItemLink(kind, k)
            b.tip = function(tt) tt:SetQuestLogItem(kind, k) end
            x = x + 40
        end
        ry = ry + 42
    end
    items("choice", nChoice, "Elegí una:")
    items("reward", nReward, nChoice > 0 and "Y además:" or "Vas a recibir:")
    if money > 0 then
        local l = CText(cr, 11, INK, half - 20, 10, ry)
        l:SetText(GetCoinTextureString and GetCoinTextureString(money) or (floor(money / 10000) .. " oro"))
        ry = ry + l:GetHeight() + 4
    end
    if nChoice == 0 and nReward == 0 and money == 0 then
        local l = CText(cr, 11, INK2, half - 20, 10, ry); l:SetText("Sin objetos ni oro.")
        ry = ry + l:GetHeight() + 4
    end
    local hh = max(oy, ry) + 8
    co:SetHeight(hh); cr:SetHeight(hh)
    y = y + hh + 12

    -- Descripción
    if desc and desc ~= "" then
        local cd = Card()
        cd:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
        cd:SetWidth(PW)
        local h3 = CText(cd, 12.5, RED, PW - 20, 10, 8); h3:SetText(QUEST_DESCRIPTION or "Descripción")
        local dt = CText(cd, 11.5, INK, PW - 24, 10, 12 + h3:GetHeight()); dt:SetText(desc)
        cd:SetHeight(22 + h3:GetHeight() + dt:GetHeight())
        y = y + cd:GetHeight() + 12
    end
    if qid then
        local mb = ui.mapBtn
        mb:SetParent(ui.page.child)
        mb:ClearAllPoints()
        mb:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
        mb.qid = qid
        mb:Show()
        y = y + 34
    end
    PageEnd(y + 6)
end

---------------------------------------------------------------------------
-- Pestaña "Guía"
---------------------------------------------------------------------------
local function EntryIcon(e)
    if e.item and GetItemIcon then
        local tex = GetItemIcon(e.item)
        if tex then return { tex = tex, crop = true, size = 26, grey = e.off } end
    end
    if e.hand then return { tex = "Interface\\Icons\\INV_Misc_Book_09", crop = true, size = 26, grey = e.off } end
    if e.quest and Done(e.quest) and not e.size then return { tex = READY, size = 20 } end
    return { tex = QICON, size = 22 }
end

local function EntryLines(e)
    local lines = {}
    local q = e.quest and Q[e.quest]
    if e.hand then
        local chain = Visible(e)
        local n = 0
        for _, id in ipairs(chain) do if Done(id) then n = n + 1 end end
        local first = chain[1] and Q[chain[1]]
        local z = first and first[17] and first[17] > 0 and ZoneOf(first) or nil
        if e.off then lines[1] = { e.off, GREY }
        else lines[1] = { (z and (z .. " · ") or "") .. format("%d de %d pasos", n, #chain), INK2 } end
    else
        local parts = {}
        if e.level and e.level > 0 then parts[#parts + 1] = "Nivel " .. e.level end
        local z = q and ZoneOf(q)
        if z then parts[#parts + 1] = z end
        if e.size then parts[#parts + 1] = e.size .. " pasos"
        elseif q then
            local chain = Chain(e)
            if #chain > 1 then
                for k, id in ipairs(chain) do if id == e.quest then parts[#parts + 1] = format("paso %d de %d", k, #chain) end end
            end
        end
        if e.tag then parts[#parts + 1] = e.tag end
        if q and Done(e.quest) and not e.size then parts[#parts + 1] = "hecha" end
        lines[1] = { table.concat(parts, " · "), INK2 }
    end
    return lines
end

local function DrawGuideList()
    BuildRows()
    local y, nr, ns = 4, 0, 0
    for _, r in ipairs(rows) do
        if r.kind == "cat" or r.kind == "sub" or r.kind == "note" then
            ns = ns + 1
            local b = Sec(ns)
            local ind = r.kind == "sub" and 12 or 0
            local gap = (r.kind == "cat" and ns > 1) and 6 or 0
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", ind, -(y + gap))
            b:SetWidth(LIST_W - ind)
            local name, count = r.name, ""
            if r.kind == "sub" then name, count = r.name:match("^(.*) %((%d+)%)$"); name = name or r.name; count = count or "" end
            if r.kind == "cat" and r.key == "found" then name, count = "Resultados", r.name:match("(%d+)") or "" end
            b.text:SetText(r.kind == "note" and r.name or ((r.fixed and "" or (r.open and "– " or "+ ")) .. name))
            b.text:SetFont(H.FONT, r.kind == "cat" and 12.5 or 11.5)
            if r.kind == "sub" then b.text:SetTextColor(INK2[1], INK2[2], INK2[3]) else b.text:SetTextColor(RED[1], RED[2], RED[3]) end
            b.count:SetText(count)
            b.onClick = (r.kind ~= "note" and not r.fixed) and function()
                DB().open[r.key] = not r.open
                DrawGuideList()
            end or nil
            b:Show()
            y = y + 22 + gap
        else
            nr = nr + 1
            local e = r.e
            local row = Row(nr)
            local tcolor = e.hand and (e.off and GREY or ORANGE) or INK
            y = FillRow(row, y, selected == e, EntryIcon(e), e.name, tcolor, EntryLines(e))
            row:ClearAllPoints()
            local ind = r.depth == 2 and 12 or 0
            row:SetPoint("TOPLEFT", ui.list.child, "TOPLEFT", ind, -(y - row:GetHeight() - 4))
            row:SetWidth(LIST_W - ind)
            row.onClick = function(button)
                if button == "RightButton" and e.quest then API().Show(e.quest); return end
                selected = e
                e.step = nil
                ui.page:SetVerticalScroll(0)
                Draw()
            end
            row.tip = function(tt)
                tt:SetText(e.name, 1, 0.82, 0)
                if e.sub then tt:AddLine(e.sub, 1, 1, 1, true) end
                if e.quest and Q[e.quest] and Q[e.quest][20] then tt:AddLine(Q[e.quest][20], 0.9, 0.9, 0.9, true) end
                tt:AddLine("Clic: ver su página." .. (e.quest and " Clic derecho: verla en el mapa." or ""), 0.7, 0.7, 0.7, true)
            end
        end
    end
    for i = nr + 1, #ui.rows do ui.rows[i]:Hide() end
    for i = ns + 1, #ui.secs do ui.secs[i]:Hide() end
    ui.list.child:SetHeight(y + 8)
end

local function DrawGuidePage()
    PageBegin()
    local e = selected
    if not e then
        local t = PText(18, RED)
        t:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, 0)
        t:SetText("Guía de misiones")
        local b = PText(12, INK)
        b:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -30)
        b:SetText("Elegí una entrada de la izquierda: legendarios, misiones de clase, accesos a bandas, monturas, cadenas largas, reputaciones, eventos, diarias o profesiones.|n|nCada página muestra quién la puede hacer, cómo empieza y la cadena paso a paso: lo que ya hiciste, la que sigue y lo que falta, con la zona y el PNJ.|n|nArriba podés buscar cualquier misión por su nombre.")
        PageEnd(200)
        return
    end
    local chain, other = Visible(e)
    local first = chain[1] and Q[chain[1]]
    local single = #chain == 1
    local y = 0

    -- Encabezado: ícono, nombre, qué es, y el avance a la derecha
    -- "la que sigue": la que estás haciendo (en tu registro o lista para
    -- entregar); si no tenés ninguna, la primera que podés tomar
    local codes, nDone, nextId, availId = {}, 0, nil, nil
    for _, id in ipairs(chain) do
        local code, why = API().Status(id)
        codes[id] = { code, why }
        if code == "done" then nDone = nDone + 1
        elseif not nextId and (code == "log" or code == "turn") then nextId = id
        elseif not availId and code == "avail" then availId = id end
    end
    -- (v1.43.3) La base a veces pide de más (por ejemplo, los tres carteles de
    -- "Se busca" antes de "A Caída del Dragón", y alcanza con uno): si ya hiciste
    -- o tenés un paso, lo que quedó sin hacer antes de él no hacía falta y pasa
    -- a "Opcional" (no cuenta para el avance ni para "la que sigue").
    local optional, inSet = {}, {}
    for _, id in ipairs(chain) do inSet[id] = true end
    for _, id in ipairs(chain) do
        local c0 = codes[id][1]
        if c0 == "done" or c0 == "log" or c0 == "turn" then
            local stack, seen = { id }, {}
            while #stack > 0 do
                local cur = table.remove(stack)
                for _, p in ipairs(G.pre[cur] or {}) do
                    if inSet[p] and not seen[p] then
                        seen[p] = true
                        if codes[p][1] ~= "done" then optional[p] = true end
                        stack[#stack + 1] = p
                    end
                end
            end
        end
    end
    if nextId and optional[nextId] then nextId = nil end
    if not nextId then
        availId = nil
        for _, id in ipairs(chain) do
            local c0 = codes[id][1]
            if not optional[id] and (c0 == "log" or c0 == "turn") then nextId = id; break end
            if not optional[id] and c0 == "avail" and not availId then availId = id end
        end
    end
    nextId = nextId or availId
    local nOpt = 0
    for _ in pairs(optional) do nOpt = nOpt + 1 end
    local icon = EntryIcon(e)
    local ib = ui.itemBtn
    ib:SetParent(ui.page.child)
    ib:ClearAllPoints()
    ib:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
    ib.tex:SetTexture(icon.tex)
    ib.tex:SetTexCoord(icon.crop and 0.07 or 0, icon.crop and 0.93 or 1, icon.crop and 0.07 or 0, icon.crop and 0.93 or 1)
    ib.tex:SetDesaturated(icon.grey and true or false)
    ib.item = e.item
    ib:Show()
    local title, tc = e.name, e.hand and ORANGE or RED
    if e.item then
        local name, _, quality = GetItemInfo(e.item)
        if name then
            title = name
            local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
            if qc then tc = { qc.r * 0.7, qc.g * 0.7, qc.b * 0.7 } end
        end
    end
    local tw = single and PW - 56 or PW - 220
    local t = PText(19, tc, tw)
    t:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 52, -2)
    t:SetText(title)
    local sub = e.sub
    if first then
        local extra = {}
        if not e.sub and first[2] and first[2] > 0 then extra[#extra + 1] = "Nivel " .. first[2] end
        local tg = Tag(chain[1]):gsub("^ · ", "")
        if tg ~= "" then extra[#extra + 1] = tg end
        local zz = ZoneOf(first)
        if zz then extra[#extra + 1] = zz end
        sub = (sub and (sub .. " · ") or "") .. table.concat(extra, " · ")
    end
    local st = PText(11, INK2, tw)
    st:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -3)
    st:SetText(sub or "")
    if not single and #chain > 0 then
        local pt = PText(13, GREEN, 160)
        pt:SetJustifyH("RIGHT")
        pt:SetPoint("TOPRIGHT", ui.page.child, "TOPRIGHT", 0, -6)
        pt:SetText(format("%d de %d pasos", nDone, #chain - nOpt))
        local bar = Card()
        bar:SetPoint("TOPRIGHT", ui.page.child, "TOPRIGHT", 0, -26)
        bar:SetWidth(160); bar:SetHeight(12)
        bar:SetBackdropColor(0.78, 0.69, 0.48, 1)
        bar:SetBackdropBorderColor(0.55, 0.42, 0.22, 1)
        if not bar.fill then
            bar.fill = bar:CreateTexture(nil, "ARTWORK")
            bar.fill:SetTexture(H.BAR_TEX)
            bar.fill:SetVertexColor(0.25, 0.62, 0.2)
        end
        local fill = bar.fill
        fill:ClearAllPoints()
        fill:SetPoint("LEFT", bar, "LEFT", 2, 0)
        fill:SetHeight(8)
        fill:SetWidth(max(1, 156 * min(1, nDone / max(1, #chain - nOpt))))
        if nDone > 0 then fill:Show() else fill:Hide() end
    end
    y = y + max(48, 8 + t:GetHeight() + st:GetHeight()) + 12

    -- Quién la puede hacer / Cómo empieza / Qué hace falta
    local who = ClassList(first and first[5])
    local race = first and first[4]
    local fac = race and race ~= 0 and (band(race, HORDE) == 0 and "Solo Alianza" or band(race, ALLIANCE) == 0 and "Solo Horda") or nil
    local whoText = (who or "Todas las clases") .. (fac and (". " .. fac) or "") ..
        ((first and first[3] and first[3] > 1) and (". Desde nivel " .. first[3]) or "") .. "."
    if other then whoText = whoText .. "|n|cff8a1a10Tu clase no puede hacerla.|r" end
    local cards = { { "Quién la puede hacer", whoText } }
    if first then
        local gv = Giver(first)
        local zz = ZoneOf(first)
        local how
        if single then
            how = gv and ("La da: " .. gv .. (zz and (", " .. zz) or "") .. ".") or (first[8] and "Empieza con un objeto que cae en el mundo." or "")
            local en = Ender(first)
            if en then how = how .. "|nSe entrega a: " .. en .. "." end
        elseif gv then
            how = format("%s.|nLa da: %s%s.", first[1], gv, zz and (", " .. zz) or "")
        else
            how = first[1] .. ".|nEmpieza con un objeto que cae en el mundo."
        end
        cards[#cards + 1] = { single and "Dónde" or "Cómo empieza", how }
    end
    local need = e.off or e.note
    if not need and first then need = NeedText(chain, single) end
    if need then cards[#cards + 1] = { e.off and "No se puede hacer" or "Qué hace falta", need } end
    y = CardRow(y, cards)

    if #chain == 0 then
        local nt = PText(12, GREY)
        nt:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
        nt:SetText("No hay misiones de esto para tu personaje en la base.")
        PageEnd(y + 30)
        return
    end

    if not e.step or not codes[e.step] then
        e.step = nextId
        if not e.step then for _, id in ipairs(chain) do if codes[id][1] ~= "done" then e.step = id; break end end end
        e.step = e.step or chain[1]
    end

    -- La cadena, en dos columnas (de arriba abajo: 1 a la mitad, después el resto)
    if not single then
        local h = PText(14, RED)
        h:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
        h:SetText("La cadena")
        y = y + h:GetHeight() + 8
        local colW = floor((PW - 12) / 2)
        local half = math.ceil(#chain / 2)
        local colY = { y, y }
        for k, id in ipairs(chain) do
            local col = k <= half and 1 or 2
            local q = Q[id]
            local code = codes[id][1]
            local c = Card()
            c:EnableMouse(true)
            c:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", (col - 1) * (colW + 12), -colY[col])
            c:SetWidth(colW)
            BoxColor(c, id == e.step)
            c.icon:ClearAllPoints()
            c.icon:SetPoint("TOPLEFT", c, "TOPLEFT", 8, -8)
            c.icon:SetWidth(20); c.icon:SetHeight(20)
            c.icon:SetTexture(ICON[code] or LOCK)
            c.icon:SetVertexColor(1, 1, 1)
            c.icon:SetDesaturated(code == "lock")
            c.icon:Show()
            local tcol = code == "done" and GREEN or (code == "lock" or code == "no") and GREY or INK
            local tt = CText(c, 11.5, tcol, colW - 42, 34, 7)
            tt:SetText(k .. ". " .. q[1])
            local line
            if id == nextId then line = "|cff8a5a00La que sigue · " .. (STATUS_TEXT[code] or "") .. "|r"
            elseif code == "done" then line = "Hecha"
            elseif optional[id] then line = "Opcional: no hacía falta para seguir"
            else
                local z = ZoneOf(q)
                line = (z or "") .. Tag(id)
                line = line:gsub("^ · ", "")
                if line == "" then line = STATUS_TEXT[code] or codes[id][2] or "" end
            end
            local lt = CText(c, 10, INK2, colW - 42, 34, 9 + tt:GetHeight())
            lt:SetText(line)
            local ch = max(36, 16 + tt:GetHeight() + lt:GetHeight())
            c:SetHeight(ch)
            colY[col] = colY[col] + ch + 6
            c.onClick = function(button)
                if button == "RightButton" then API().Show(id); return end
                e.step = id
                DrawPage()
            end
            c.tip = function(t2)
                t2:SetText(q[1], 1, 0.82, 0)
                local cd = codes[id]
                t2:AddLine(STATUS_TEXT[cd[1]] or cd[2] or "", 1, 1, 1, true)
                t2:AddLine("Clic: ver el paso abajo. Clic derecho: verlo en el mapa.", 0.7, 0.7, 0.7, true)
            end
        end
        y = max(colY[1], colY[2]) + 8
    end
    -- donde se corta la cadena porque se abren varias a la vez
    if e.opens and #e.opens > 0 then
        local names = {}
        for k = 1, min(#e.opens, 8) do names[k] = Q[e.opens[k]][1] end
        local more = #e.opens > 8 and format(" y %d más", #e.opens - 8) or ""
        y = CardRow(y, { { format("Después se abren %d misiones", #e.opens),
            table.concat(names, ", ") .. more .. ". Buscalas en el mapa o por su nombre arriba." } })
    end

    -- El paso elegido
    local sid = e.step
    local q = sid and Q[sid]
    if q then
        local c = Card()
        c:SetPoint("TOPLEFT", ui.page.child, "TOPLEFT", 0, -y)
        c:SetWidth(PW)
        local w = PW - 170
        local cy = 10
        if not single then
            local k = 0
            for n, id in ipairs(chain) do if id == sid then k = n end end
            local tt = CText(c, 14, RED, w, 12, cy)
            tt:SetText(k .. ". " .. q[1])
            cy = cy + tt:GetHeight() + 3
        end
        local parts = {}
        if q[2] and q[2] > 0 then parts[#parts + 1] = "Nivel " .. q[2] end
        local tg = Tag(sid):gsub("^ · ", "")
        if tg ~= "" then parts[#parts + 1] = tg end
        local zz = ZoneOf(q)
        if zz then parts[#parts + 1] = zz end
        local s1 = CText(c, 10.5, INK2, w, 12, cy)
        s1:SetText(table.concat(parts, " · "))
        cy = cy + s1:GetHeight() + 6
        local lines = {}
        local gv, en = Giver(q), Ender(q)
        if single then
            -- quién la da ya está en la tarjeta "Dónde"
            local tt = CText(c, 14, RED, w, 12, 10)
            tt:SetText("Qué hay que hacer")
            cy = 10 + tt:GetHeight() + 6
            s1:Hide()
        elseif gv and gv == en then lines[#lines + 1] = "La da y se entrega a: " .. gv .. "."
        else
            if gv then lines[#lines + 1] = "La da: " .. gv .. "." end
            if en then lines[#lines + 1] = "Se entrega a: " .. en .. "." end
        end
        if q[8] and not gv and not single then lines[#lines + 1] = "Empieza con un objeto." end
        if q[20] then lines[#lines + 1] = q[20] end
        local cd = codes[sid]
        local stt = STATUS_TEXT[cd[1]] or cd[2]
        if stt then
            local col = STATUS_COLOR[cd[1]]
            local hex = col and format("|cff%02x%02x%02x", col[1] * 255, col[2] * 255, col[3] * 255) or "|cff8a1a10"
            lines[#lines + 1] = hex .. stt .. "|r"
        end
        local body = CText(c, 11.5, INK, w, 12, cy)
        body:SetText(table.concat(lines, "|n"))
        cy = cy + body:GetHeight() + 10
        c:SetHeight(max(60, cy))
        local mb = ui.mapBtn
        mb:SetParent(c)
        mb:ClearAllPoints()
        mb:SetPoint("TOPRIGHT", c, "TOPRIGHT", -12, -12)
        mb:SetFrameLevel(c:GetFrameLevel() + 2)
        mb.qid = sid
        mb:Show()
        y = y + c:GetHeight() + 10
    end
    PageEnd(y + 6)
end

DrawPage = function()
    if not win then return end
    local ok, err = pcall(tab == "log" and DrawLogPage or DrawGuidePage)
    if not ok then H:Print("|cffff4040error en el registro (página):|r " .. tostring(err)) end
end

Draw = function()
    if not win or not win:IsShown() then return end
    ui.tabLog:SetOn(tab == "log")
    ui.tabGuide:SetOn(tab == "guide")
    local guide = tab == "guide"
    if guide then ui.find:Show(); ui.count:Hide() else ui.find:Hide(); ui.find:ClearFocus(); ui.count:Show() end
    for _, b in ipairs({ ui.abandon, ui.push, ui.track }) do if guide then b:Hide() else b:Show() end end
    ui.listPanel:SetHeight(guide and 562 or 528)
    ui.list:SetHeight(guide and 548 or 514)
    if not Data() then
        H:Print("falta la base de misiones (ForeverHUD_Quests).")
    end
    Bits()
    local ok, err = pcall(guide and DrawGuideList or DrawLogList)
    if not ok then H:Print("|cffff4040error en el registro (lista):|r " .. tostring(err)) end
    if not guide then pcall(DrawLogButtons) end
    DrawPage()
end

---------------------------------------------------------------------------
-- Armado de la ventana
---------------------------------------------------------------------------
local function SavePos()
    local p, _, rp, x, y = win:GetPoint(1)
    if p then DB().pos = { p, rp, x, y } end
end

local function Build()
    if win then return end
    win = CreateFrame("Frame", "ForeverHUDQuestLog", UIParent)
    win:SetWidth(WIN_W); win:SetHeight(WIN_H)
    win:SetScale((H.db.worldmap and H.db.worldmap.mapScale) or 0.95)
    local p = DB().pos
    if p then win:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else win:SetPoint("CENTER", UIParent, "CENTER", 0, 20) end
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    local bg = win:CreateTexture(nil, "BORDER")
    bg:SetTexture(0.12, 0.10, 0.08, 0.85)
    bg:SetPoint("TOPLEFT", win, "TOPLEFT", 7, -7)
    bg:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -7, 7)
    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", win, "TOP", 0, -12)
    title:SetText(QUEST_LOG or "Registro de misiones")
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -3, -3)
    local drag = CreateFrame("Frame", nil, win)
    drag:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -6)
    drag:SetPoint("TOPRIGHT", win, "TOPRIGHT", -34, -6)
    drag:SetHeight(24)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() win:StartMoving() end)
    drag:SetScript("OnDragStop", function() win:StopMovingOrSizing(); SavePos() end)
    tinsert(UISpecialFrames, "ForeverHUDQuestLog")
    win:Hide()

    ui.tabLog = Btn(win, "Mis misiones", 110, function() tab = "log"; Draw() end)
    ui.tabLog:SetHeight(26)
    ui.tabLog:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -34)
    ui.tabGuide = Btn(win, "Guía", 80, function() tab = "guide"; Draw() end)
    ui.tabGuide:SetHeight(26)
    ui.tabGuide:SetPoint("LEFT", ui.tabLog, "RIGHT", 4, 0)

    local find = CreateFrame("EditBox", "ForeverHUDQuestLogFind", win, "InputBoxTemplate")
    find:SetAutoFocus(false)
    find:SetWidth(240); find:SetHeight(20)
    find:SetPoint("LEFT", ui.tabGuide, "RIGHT", 18, 0)
    find:SetMaxLetters(40)
    local hint = find:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", find, "LEFT", 2, 0)
    hint:SetText("Buscar misión por su nombre")
    local turn = 0
    find:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        if txt == "" then hint:Show() else hint:Hide() end
        turn = turn + 1
        local my = turn
        H:After(0.3, function()
            if my ~= turn then return end
            local pl = Plain((txt:gsub("^%s+", ""):gsub("%s+$", "")))
            query = #pl >= 3 and pl or nil
            ui.list:SetVerticalScroll(0)
            if tab == "guide" then pcall(DrawGuideList) end
        end)
    end)
    find:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    ui.find = find

    ui.count = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ui.count:SetPoint("TOPRIGHT", win, "TOPRIGHT", -18, -42)

    ui.listPanel = Parchment(win, 11, 66, 292, 528)
    ui.list = Scroll("ForeverHUDQuestLogList", ui.listPanel, 8, 7, LIST_W + 2, 514)
    ui.pagePanel = Parchment(win, 308, 66, 583, 562)
    ui.page = Scroll("ForeverHUDQuestLogPage", ui.pagePanel, 12, 10, PW + 2, 542)
    for _, s in ipairs({ ui.list, ui.page }) do
        local bar = _G[s:GetName() .. "ScrollBar"]
        if bar then bar:ClearAllPoints(); bar:SetPoint("TOPLEFT", s, "TOPRIGHT", 2, -16); bar:SetPoint("BOTTOMLEFT", s, "BOTTOMRIGHT", 2, 16) end
    end

    ui.abandon = Btn(win, "Abandonar", 92, function()
        if not logIdx then return end
        SelectQuestLogEntry(logIdx)
        SetAbandonQuest()
        local name = GetAbandonQuestName and GetAbandonQuestName() or ""
        StaticPopup_Show("ABANDON_QUEST", name)
    end)
    ui.abandon:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -600)
    ui.push = Btn(win, "Compartir", 92, function()
        if not logIdx then return end
        SelectQuestLogEntry(logIdx)
        QuestLogPushQuest()
    end)
    ui.push:SetPoint("LEFT", ui.abandon, "RIGHT", 4, 0)
    ui.track = Btn(win, "Seguir", 98, function()
        local i = logIdx
        if not i then return end
        if IsQuestWatched(i) then
            RemoveQuestWatch(i)
        elseif (GetNumQuestWatches() or 0) >= (MAX_WATCHABLE_QUESTS or 5) then
            UIErrorsFrame:AddMessage(format(QUEST_WATCH_TOO_MANY or "Solo se pueden seguir %d misiones.", MAX_WATCHABLE_QUESTS or 5), 1, 0.1, 0.1, 1)
        else
            AddQuestWatch(i)
        end
        if WatchFrame_Update then WatchFrame_Update() elseif QuestWatch_Update then QuestWatch_Update() end
        Draw()
    end)
    ui.track:SetPoint("LEFT", ui.push, "RIGHT", 4, 0)

    ui.mapBtn = Btn(ui.page.child, "Ver en el mapa", 140, function(self) if self.qid then API().Show(self.qid) end end)
    ui.guideBtn = Btn(ui.page.child, "Ver en la Guía", 120, function(self)
        if not self.entry then return end
        selected = self.entry
        selected.step = logQid
        for _, cat in ipairs(CATS) do
            if cat.hand then
                for _, e in ipairs(HAND[cat.hand]) do if e == selected then DB().open[cat.key] = true end end
            end
        end
        tab = "guide"
        ui.page:SetVerticalScroll(0)
        Draw()
    end)

    local ib = CreateFrame("Button", nil, ui.page.child)
    ib:SetWidth(44); ib:SetHeight(44)
    ib.tex = ib:CreateTexture(nil, "ARTWORK")
    ib.tex:SetPoint("TOPLEFT", ib, "TOPLEFT", 3, -3)
    ib.tex:SetPoint("BOTTOMRIGHT", ib, "BOTTOMRIGHT", -3, 3)
    ib:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    ib:SetBackdropColor(0.12, 0.09, 0.06, 1)
    ib:SetBackdropBorderColor(1, 0.5, 0, 1)
    ib:SetScript("OnEnter", function(self)
        if not self.item then return end
        Tip(self, function(tt) tt:SetHyperlink("item:" .. self.item) end)
    end)
    ib:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ib:SetScript("OnClick", function(self)
        if self.item and IsModifiedClick("CHATLINK") then
            local _, link = GetItemInfo(self.item)
            if link then ChatEdit_InsertLink(link) end
        end
    end)
    ui.itemBtn = ib

    -- (los sonidos de abrir y cerrar ya los pone el registro de Blizzard)
    win:SetScript("OnShow", function() Draw() end)
    win:SetScript("OnHide", function() ui.find:ClearFocus() end)
end

local function Open(t, index)
    Build()
    if t then tab = t end
    if index and index > 0 then
        local _, _, _, _, isHeader = GetQuestLogTitle(index)
        if not isHeader then logIdx, logQid = index, LogQid(index) end
    end
    if win:IsShown() then Draw() else win:Show() end
end

local function Toggle()
    Build()
    if win:IsShown() then win:Hide() else Open() end
end

---------------------------------------------------------------------------
-- Enganche: la tecla L (y todo lo que abre el registro de Blizzard) abre esta
---------------------------------------------------------------------------
local function Safe(name, fn)
    local told
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok and not told then
            told = true
            H:Print("|cffff4040error en el registro (" .. name .. "):|r " .. tostring(err))
        end
    end
end

local hooked = false
local function Hook()
    if hooked or not QuestLogFrame then return end
    hooked = true
    QuestLogFrame:HookScript("OnShow", Safe("abrir", function()
        if not DB().enabled then return end
        local sel = GetQuestLogSelection and GetQuestLogSelection() or 0
        HideUIPanel(QuestLogFrame)
        Build()
        -- abierta y con la misma misión: la tecla L la cierra; si viene de otra
        -- misión (clic en el seguimiento), muestra esa
        if win:IsShown() and (sel == 0 or sel == logIdx) then
            win:Hide()
        else
            Open("log", sel)
        end
    end))
    -- el detalle suelto de Blizzard (clic en el seguimiento con el registro cerrado)
    if QuestLogDetailFrame then
        QuestLogDetailFrame:HookScript("OnShow", Safe("detalle", function()
            if not DB().enabled then return end
            local sel = GetQuestLogSelection and GetQuestLogSelection() or 0
            HideUIPanel(QuestLogDetailFrame)
            Open("log", sel)
        end))
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE", "PARTY_MEMBERS_CHANGED", "QUEST_QUERY_COMPLETE" }) do ev:RegisterEvent(e) end
    local pending
    ev:SetScript("OnEvent", function()
        if pending or not win or not win:IsShown() then return end
        pending = true
        H:After(0.25, Safe("actualizar", function()
            pending = false
            if tab == "log" then Draw() elseif selected then DrawPage() end
        end))
    end)
end

function F:Create()
    Hook()
    H.commands["registro"] = function() Toggle() end
    H.commands["guia"] = function() Open("guide") end
end

function F:Refresh() end

F.Open, F.Toggle = Open, Toggle

function F:ConfigPages()
    return { { key = "questguide", title = "Registro de misiones", section = "ui", short = "Registro de misiones", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Registro de misiones (L)")
        y = y - 24
        C:Check(p, 0, y, "La tecla L abre el registro con el estilo del mapa",
            function() return DB().enabled end, function(v) DB().enabled = v end,
            "Mis misiones (con objetivos, recompensa y de qué cadena es parte cada una) y la Guía: legendarios, misiones de clase, accesos, monturas, cadenas largas, reputaciones, eventos, diarias y profesiones. Apagado, la L abre el registro de Blizzard y este se abre con /fhud registro.")
        y = y - 34
        C:Text(p, 0, y, "|cff999999/fhud registro abre o cierra la ventana; /fhud guia la abre en la Guía. En una entrada o un paso: clic derecho = verlo en el mapa del addon.|r")
    end } }
end
