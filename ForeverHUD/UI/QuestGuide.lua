-- ForeverHUD - UI\QuestGuide.lua
-- v1.42.0: guía tipo wiki dentro del registro de misiones de Blizzard (L).
-- Maqueta "C", elegida por el usuario el 10/12: debajo de tus misiones aparece
-- la sección "Guía" con categorías plegables (como las zonas del registro); al
-- elegir una entrada, el panel de la derecha muestra su página: qué es, quién
-- la puede hacer, cómo empieza y la cadena paso a paso (hechas, la que sigue y
-- las que faltan), con zona, PNJ, tipo y "Ver en el mapa".
--
-- El registro de Blizzard no cambia: su lista solo se achica cuando la guía
-- está abierta, y la página propia ocupa el lugar del detalle mientras se mira
-- la guía (al elegir una misión tuya vuelve el detalle de Blizzard).
-- Datos: ForeverHUD_Quests (por H.QuestAPI, en QuestPins.lua) y la tabla HAND
-- de acá abajo (objetos importantes, accesos y monturas, armada a mano).

local H = ForeverHUD
local F = {}
H:RegisterFeature("questguide", F)

H.defaults.questguide = {
    enabled = true,
    shown = false,  -- sección Guía abierta
    open = {},      -- categorías y grupos abiertos
}
local function DB() return H.db.questguide end

local band = bit.band
local format, floor, min, max = string.format, math.floor, math.min, math.max
local tinsert, tsort = table.insert, table.sort

local ROW_H = 16
local LIST_TOP = -75          -- QuestLogScrollFrame en QuestLogFrame
local LIST_H = 335
local HEAD_H = 22             -- barra "Guía" con el buscador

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
local function Npc(list, kind)
    local id = list and list[1]
    local e = id and (kind == "n" and N or O)[id]
    return e and e[1]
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
    G = { fwd = {}, pre = {} }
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
        if q[21] and q[21].next then link(id, q[21].next) end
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
    local function build(cls)
        local function ok(id) local q = Q[id]; return Fits(q, cls) and (e.rep or not Repeats(q)) end
        local set = {}
        if e.quest then
            if Q[e.quest] then
                set[e.quest] = true
                Walk(e.quest, "pre", ok, set)
                Walk(e.quest, "fwd", ok, set)
            end
        else
            local up = {}
            for _, id in ipairs(e.ends or {}) do
                if Q[id] and Fits(Q[id], cls) then up[id] = true; Walk(id, "pre", ok, up) end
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
    e.chain, e.other = Order(set), other and not e.cls
    return e.chain, e.other
end

---------------------------------------------------------------------------
-- Categorías armadas desde la base (una sola vez)
---------------------------------------------------------------------------
local groupsOf = {}

-- Entradas de un conjunto: una por cada misión que no depende de otra del conjunto
local function Roots(set, cls, rep)
    local out = {}
    for id in pairs(set) do
        local root = true
        for _, p in ipairs(G.pre[id] or {}) do if set[p] then root = false; break end end
        if root then out[#out + 1] = { name = Q[id][1], quest = id, cls = cls, rep = rep, level = Q[id][2] } end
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
BUILD.class = function()
    local out = {}
    for _, tok in ipairs(CLASSES) do
        local cb, set = CLASS_BIT[tok], {}
        for id, q in pairs(Q) do
            if q[5] and q[5] ~= 0 and band(q[5], cb) > 0 and RaceOK(q) and Starts(q) then set[id] = true end
        end
        local g = { key = tok, name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[tok]) or CLASS_ES[tok],
            entries = Roots(set, cb) }
        if tok == myToken then tinsert(out, 1, g) else out[#out + 1] = g end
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
    for sk, set in pairs(sets) do out[#out + 1] = { key = tostring(sk), name = SKILLS[sk], entries = Roots(set, nil, true) } end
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
        if sets[s] then out[#out + 1] = { key = tostring(s), name = SORTS[s], entries = Roots(sets[s], nil, true) } end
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
    for fid, set in pairs(sets) do out[#out + 1] = { key = tostring(fid), name = names[fid], entries = Roots(set, nil, true) } end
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
                local n = 0
                for _ in pairs(Walk(id, "fwd", ok, {})) do n = n + 1 end
                if n + 1 >= 8 then
                    local z = ZoneOf(q) or "Otras"
                    byZone[z] = byZone[z] or {}
                    local l = byZone[z]
                    l[#l + 1] = { name = q[1], quest = id, level = q[2], size = n + 1 }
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
        if q[1] and RaceOK(q) and Starts(q) and Plain(q[1]):find(text, 1, true) then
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
-- Ventana: lista (abajo de tus misiones) y página (en el lugar del detalle)
---------------------------------------------------------------------------
local ui = {}
local pageOn = false

local function FO(n) return _G[n] or GameFontBlack end
local fonts = {}
local function Font(name, r, g, b, base)
    if not fonts[name] then
        local f = CreateFont("ForeverHUDGuide" .. name)
        f:SetFontObject(base or QuestDifficulty_Standard or GameFontNormalLeft)
        f:SetTextColor(r, g, b)
        fonts[name] = f
    end
    return fonts[name]
end

local function EntryColor(e)
    local chain = e.chain
    if e.hand then
        if e.off then return Font("Off", 0.5, 0.5, 0.5), 0.5, 0.5, 0.5 end
        return Font("Orange", 1, 0.5, 0), 1, 0.5, 0
    end
    if e.quest and Done(e.quest) and not (chain and #chain > 1) then
        return Font("Done", 0.5, 0.5, 0.5), 0.5, 0.5, 0.5
    end
    local c = GetQuestDifficultyColor(e.level and e.level > 0 and e.level or UnitLevel("player"))
    return c.font, c.r, c.g, c.b
end

local function EntryTag(e)
    if e.hand then
        local chain = Chain(e)
        local n = 0
        for _, id in ipairs(chain) do if Done(id) then n = n + 1 end end
        return format("%d/%d", n, #chain)
    end
    if e.size then return format("%d pasos", e.size) end
    if e.tag then return e.tag end
    if e.quest and Done(e.quest) then return "hecha" end
    if e.level and e.level > 0 then return "nivel " .. e.level end
end

local ShowPage, HidePage, DrawPage

local function DrawList()
    if not ui.list then return end
    local nVis = ui.nVis or 0
    local offset = FauxScrollFrame_GetOffset(ui.scroll) or 0
    for i = 1, #ui.rows do
        local b, r = ui.rows[i], rows[i + offset]
        if i > nVis or not r then
            b:Hide()
        else
            b.row = r
            b.tag:Hide(); b.groupMates:Hide(); b.check:Hide()
            b.sel:Hide()
            local indent = r.kind == "sub" and 14 or r.kind == "entry" and (r.depth == 2 and 24 or 8) or 0
            b.normalText:ClearAllPoints()
            b.normalText:SetPoint("LEFT", b, "LEFT", 20 + indent, 0)
            local nt = b:GetNormalTexture()
            if r.kind == "cat" or r.kind == "sub" then
                b:SetText(r.name)
                if r.fixed then
                    b:SetNormalTexture("")
                    b:SetHighlightTexture("")
                else
                    b:SetNormalTexture(r.open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
                    b:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
                end
                nt = b:GetNormalTexture()
                if nt then nt:ClearAllPoints(); nt:SetPoint("LEFT", b, "LEFT", 3 + indent, 0) end
                local ht = b:GetHighlightTexture()
                if ht then ht:ClearAllPoints(); ht:SetPoint("LEFT", b, "LEFT", 3 + indent, 0) end
                local font = r.kind == "cat" and Font("Cat", 1, 0.82, 0, GameFontNormalLeft) or QuestDifficulty_Header
                b:SetNormalFontObject(font)
                b.r, b.g, b.b = 1, 0.82, 0
            elseif r.kind == "note" then
                b:SetText("  " .. r.name)
                b:SetNormalTexture(""); b:SetHighlightTexture("")
                b:SetNormalFontObject(Font("Done", 0.5, 0.5, 0.5))
            else
                local e = r.e
                b:SetText(e.name)
                b:SetNormalTexture(""); b:SetHighlightTexture("")
                local font, cr, cg, cb = EntryColor(e)
                b:SetNormalFontObject(font)
                b.r, b.g, b.b = cr, cg, cb
                local tag = EntryTag(e)
                if tag then
                    b.tag:SetText("(" .. tag .. ")")
                    b.tag:SetTextColor(cr, cg, cb)
                    b.tag:Show()
                end
                if selected == e then
                    b.sel:SetVertexColor(cr, cg, cb)
                    b.sel:Show()
                    b.tag:SetTextColor(1, 1, 1)
                end
            end
            QuestLogTitleButton_Resize(b)
            b:Show()
        end
    end
    FauxScrollFrame_Update(ui.scroll, #rows, nVis, ROW_H)
end

-- Alto de cada parte: la lista de Blizzard se achica cuando la guía está abierta
local function Layout()
    if not ui.list then return end
    local on = DB().enabled
    local listH = LIST_H
    if on then
        if DB().shown then
            local n = GetNumQuestLogEntries() or 0
            listH = max(2, min(n, 8)) * ROW_H + 2
        else
            listH = LIST_H - HEAD_H
        end
    end
    QuestLogScrollFrame:SetHeight(listH)
    if not on then
        ui.list:Hide()
        HidePage()
        return
    end
    ui.list:ClearAllPoints()
    ui.list:SetPoint("TOPLEFT", QuestLogFrame, "TOPLEFT", 19, LIST_TOP - listH)
    ui.list:SetWidth(305)
    local h = LIST_H - listH
    ui.list:SetHeight(h)
    ui.list:Show()
    ui.head:SetNormalTexture(DB().shown and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
    if DB().shown then
        ui.find:Show()
        ui.nVis = floor((h - HEAD_H) / ROW_H)
        ui.scroll:SetHeight(ui.nVis * ROW_H)
        DrawList()
    else
        ui.find:Hide()
        ui.nVis = 0
        ui.scroll:Hide()
        for _, b in ipairs(ui.rows) do b:Hide() end
    end
end

-- Lo que sobresale de la lista de Blizzard (más abajo de su alto) no se ve ni se cliquea
local function ClipBlizzard()
    if not ui.list or not DB().enabled then return end
    local buttons = QuestLogScrollFrame.buttons
    if not buttons then return end
    local hgt, vs = QuestLogScrollFrame:GetHeight(), QuestLogScrollFrame:GetVerticalScroll() or 0
    for i, b in ipairs(buttons) do
        if (i - 1) * ROW_H - vs > hgt - 4 then b:Hide() end
    end
    if DB().shown and EmptyQuestLogFrame and EmptyQuestLogFrame:IsShown() then EmptyQuestLogFrame:Hide() end
    if pageOn then QuestLogHighlightFrame:Hide() end
end

local function Refresh()
    if not ui.list or not QuestLogFrame:IsShown() then return end
    if DB().shown then BuildRows() end
    Layout()
    if QuestLog_Update then QuestLog_Update() end
end

local function MakeRow(i, parent)
    local b = CreateFrame("Button", "ForeverHUDGuideRow" .. i, parent, "QuestLogTitleButtonTemplate")
    b:UnregisterAllEvents()
    b:SetScript("OnEvent", nil)
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
    b.sel:SetBlendMode("ADD")
    b.sel:SetAllPoints(b)
    b.sel:Hide()
    b:SetScript("OnClick", function(self, button)
        local r = self.row
        if not r then return end
        if r.kind == "cat" or r.kind == "sub" then
            if r.fixed then return end
            DB().open[r.key] = not r.open
            BuildRows()
            DrawList()
        elseif r.kind == "entry" then
            if button == "RightButton" and r.e.quest then
                API().Show(r.e.quest)
                return
            end
            selected = r.e
            r.e.step = nil
            ShowPage()
            DrawList()
        end
    end)
    b:SetScript("OnEnter", function(self)
        local r = self.row
        if not r or r.kind ~= "entry" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(r.e.name, 1, 0.82, 0)
        if r.e.quest and Q[r.e.quest] then
            local z = ZoneOf(Q[r.e.quest])
            if z then GameTooltip:AddLine(z, 1, 1, 1) end
            if Q[r.e.quest][20] then GameTooltip:AddLine(Q[r.e.quest][20], 0.9, 0.9, 0.9, true) end
        elseif r.e.sub then
            GameTooltip:AddLine(r.e.sub, 1, 1, 1)
        end
        GameTooltip:AddLine("Clic: ver su página." .. (r.e.quest and " Clic derecho: verla en el mapa." or ""), 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function BuildList()
    local f = CreateFrame("Frame", "ForeverHUDGuide", QuestLogFrame)
    f:SetFrameLevel(QuestLogScrollFrame:GetFrameLevel() + 10)
    ui.list = f
    -- barra de arriba: "Guía", con +/- y el buscador
    local head = CreateFrame("Button", nil, f)
    head:SetHeight(HEAD_H)
    head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    head:SetNormalTexture("Interface\\Buttons\\UI-PlusButton-Up")
    local nt = head:GetNormalTexture()
    nt:SetWidth(16); nt:SetHeight(16)
    nt:ClearAllPoints(); nt:SetPoint("LEFT", head, "LEFT", 3, 0)
    head:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    local ht = head:GetHighlightTexture()
    ht:SetWidth(16); ht:SetHeight(16)
    ht:ClearAllPoints(); ht:SetPoint("LEFT", head, "LEFT", 3, 0)
    local line = head:CreateTexture(nil, "ARTWORK")
    line:SetTexture(0.55, 0.45, 0.28, 0.8)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", head, "TOPLEFT", 2, 0)
    line:SetPoint("TOPRIGHT", head, "TOPRIGHT", -2, 0)
    local label = head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", head, "LEFT", 22, 0)
    label:SetText("Guía")
    head:SetScript("OnClick", function()
        DB().shown = not DB().shown
        H:Sound("igMainMenuOptionCheckBoxOn")
        Refresh()
    end)
    head:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Guía de misiones", 1, 0.82, 0)
        GameTooltip:AddLine("Legendarios, misiones de clase, accesos, monturas, cadenas largas, reputaciones, eventos, diarias y profesiones, con la cadena paso a paso.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    head:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ui.head = head

    local find = CreateFrame("EditBox", "ForeverHUDGuideFind", head, "InputBoxTemplate")
    find:SetAutoFocus(false)
    find:SetWidth(170); find:SetHeight(18)
    find:SetPoint("RIGHT", head, "RIGHT", -4, 0)
    find:SetMaxLetters(40)
    local hint = find:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", find, "LEFT", 2, 0)
    hint:SetText("Buscar en la guía")
    local turn = 0
    find:SetScript("OnTextChanged", function(self)
        local t = self:GetText() or ""
        if t == "" then hint:Show() else hint:Hide() end
        turn = turn + 1
        local my = turn
        H:After(0.3, function()
            if my ~= turn then return end
            local p = Plain(t:gsub("^%s+", ""):gsub("%s+$", ""))
            query = #p >= 3 and p or nil
            FauxScrollFrame_SetOffset(ui.scroll, 0)
            _G[ui.scroll:GetName() .. "ScrollBar"]:SetValue(0)
            BuildRows()
            DrawList()
        end)
    end)
    find:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    ui.find = find

    local scroll = CreateFrame("ScrollFrame", "ForeverHUDGuideScroll", f, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -HEAD_H)
    scroll:SetWidth(305)
    scroll:SetScript("OnVerticalScroll", function(self, value)
        FauxScrollFrame_OnVerticalScroll(self, value, ROW_H, DrawList)
    end)
    ui.scroll = scroll
    ui.rows = {}
    local maxRows = floor((LIST_H - HEAD_H) / ROW_H)
    for i = 1, maxRows do
        local b = MakeRow(i, f)
        b:SetFrameLevel(scroll:GetFrameLevel() + 2)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -HEAD_H - (i - 1) * ROW_H)
        ui.rows[i] = b
    end
end

---------------------------------------------------------------------------
-- Página de una entrada (en el lugar del detalle de Blizzard)
---------------------------------------------------------------------------
local PAGE_W = 290
local pool = { fs = {}, bt = {} }
local used = { fs = 0, bt = 0 }

local function FS(font, r, g, b, w)
    used.fs = used.fs + 1
    local s = pool.fs[used.fs]
    if not s then
        s = ui.page.child:CreateFontString(nil, "OVERLAY")
        s:SetJustifyH("LEFT")
        pool.fs[used.fs] = s
    end
    s:SetFontObject(font or FO("QuestFont"))
    s:SetTextColor(r or 0, g or 0, b or 0)
    s:SetWidth(w or PAGE_W)
    s:ClearAllPoints()
    s:Show()
    return s
end

local function StepButton()
    used.bt = used.bt + 1
    local b = pool.bt[used.bt]
    if not b then
        b = CreateFrame("Button", nil, ui.page.child)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetWidth(14); b.icon:SetHeight(14)
        b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -1)
        b.text = b:CreateFontString(nil, "OVERLAY")
        b.text:SetFontObject(FO("QuestFont"))
        b.text:SetJustifyH("LEFT")
        b.text:SetPoint("TOPLEFT", b, "TOPLEFT", 20, 0)
        b.text:SetWidth(PAGE_W - 22)
        b.hl = b:CreateTexture(nil, "BACKGROUND")
        b.hl:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
        b.hl:SetBlendMode("ADD")
        b.hl:SetAllPoints(b)
        b.hl:SetVertexColor(0.85, 0.65, 0.2)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        pool.bt[used.bt] = b
    end
    b:ClearAllPoints()
    b:Show()
    return b
end

local function Tag(id)
    local t = API().Tag(id, true) or ""
    local inner = t:match("^ %((.*)%)$")
    return inner and (" · " .. inner) or t
end

local STATUS_TEXT = { done = "Hecha", log = "En tu registro", turn = "Lista para entregar", avail = "Para tomar ahora" }

local function ClassList(mask)
    if not mask or mask == 0 then return nil end
    local t = {}
    for _, tok in ipairs(CLASSES) do
        if band(mask, CLASS_BIT[tok]) > 0 then t[#t + 1] = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[tok]) or CLASS_ES[tok] end
    end
    if #t == #CLASSES then return nil end
    return table.concat(t, ", ")
end

DrawPage = function()
    local e = selected
    if not e or not ui.page then return end
    used.fs, used.bt = 0, 0
    local c = ui.page.child
    local y = -4
    local function Put(obj, x, gap)
        obj:SetPoint("TOPLEFT", c, "TOPLEFT", x or 0, y)
        y = y - (obj:GetHeight() or 12) - (gap or 4)
    end
    local DARK = { 0.25, 0.15, 0.02 }

    local chain, other = Chain(e)
    local first = chain[1] and Q[chain[1]]
    local last = chain[#chain] and Q[chain[#chain]]

    -- Título (con el objeto, si tiene)
    local title = e.name
    local tr, tg, tb = 0, 0, 0
    if e.item then
        local name, _, quality = GetItemInfo(e.item)
        if name then
            title = name
            local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
            if qc then tr, tg, tb = qc.r * 0.75, qc.g * 0.75, qc.b * 0.75 end
        end
        local ib = ui.itemButton
        ib.item = e.item
        ib.tex:SetTexture(GetItemIcon and GetItemIcon(e.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
        ib:ClearAllPoints()
        ib:SetPoint("TOPLEFT", c, "TOPLEFT", 0, y)
        ib:Show()
        local t = FS(FO("QuestTitleFont"), tr, tg, tb, PAGE_W - 44)
        t:SetText(title)
        t:SetPoint("TOPLEFT", c, "TOPLEFT", 44, y - 2)
        y = y - max(40, (t:GetHeight() or 20) + 6)
    else
        ui.itemButton:Hide()
        local t = FS(FO("QuestTitleFont"), 0, 0, 0)
        t:SetText(title)
        Put(t, 0, 4)
    end

    -- Qué es
    local sub = e.sub
    if not sub and first then
        local lv = first[2] and first[2] > 0 and ("Nivel " .. first[2]) or nil
        sub = (lv or "") .. Tag(chain[1])
        if not lv then sub = sub:gsub("^ · ", "") end
        local z = ZoneOf(first)
        if z then sub = sub .. (sub ~= "" and " · " or "") .. z end
    end
    if sub and sub ~= "" then local s = FS(FO("QuestFontNormalSmall"), DARK[1], DARK[2], DARK[3]); s:SetText(sub); Put(s, 0, 8) end

    if e.off then local s = FS(FO("QuestFont"), 0.55, 0.08, 0.05); s:SetText(e.off); Put(s, 0, 8) end

    -- Quién la puede hacer
    local mask = first and first[5]
    local who = ClassList(mask)
    local race = first and first[4]
    local fac = race and race ~= 0 and (band(race, HORDE) == 0 and "Solo Alianza" or band(race, ALLIANCE) == 0 and "Solo Horda") or nil
    if who or fac or other then
        local h = FS(FO("QuestTitleFont"), 0, 0, 0); h:SetText("Quién la puede hacer"); Put(h, 0, 2)
        local s = FS(FO("QuestFont"), 0, 0, 0)
        local txt = (who or "Todas las clases") .. (fac and (" · " .. fac) or "")
        if other then txt = txt .. "|n|cff8a1a10Tu clase no puede hacerla.|r" end
        s:SetText(txt)
        Put(s, 0, 8)
    end

    if e.note then local s = FS(FO("QuestFont"), 0, 0, 0); s:SetText(e.note); Put(s, 0, 8) end

    if #chain == 0 then
        local s = FS(FO("QuestFont"), 0.3, 0.3, 0.3); s:SetText("No hay misiones de esto para tu personaje en la base.")
        Put(s, 0, 8)
        c:SetHeight(-y + 10)
        return
    end

    -- Cómo empieza
    local single = #chain == 1
    local giver = first and Giver(first)
    if not single and (giver or first[8]) then
        local h = FS(FO("QuestTitleFont"), 0, 0, 0); h:SetText("Cómo empieza"); Put(h, 0, 2)
        local s = FS(FO("QuestFont"), 0, 0, 0)
        local z = ZoneOf(first)
        if giver then
            s:SetText(format("Primera misión: %s.|nLa da: %s%s.", first[1], giver, z and (", " .. z) or ""))
        else
            s:SetText(format("Primera misión: %s.|nEmpieza con un objeto que cae en el mundo.", first[1]))
        end
        Put(s, 0, 8)
    end

    -- La cadena
    local nDone, nextId = 0, nil
    local codes = {}
    for _, id in ipairs(chain) do
        local code, why = API().Status(id)
        codes[id] = { code, why }
        if code == "done" then nDone = nDone + 1
        elseif not nextId and (code == "avail" or code == "log" or code == "turn") then nextId = id end
    end
    if not e.step or not codes[e.step] then
        e.step = nextId
        if not e.step then for _, id in ipairs(chain) do if codes[id][1] ~= "done" then e.step = id; break end end end
        e.step = e.step or chain[1]
    end
    local lastZone
    if not single then
        local h = FS(FO("QuestTitleFont"), 0, 0, 0)
        h:SetText(format("La cadena: %d de %d", nDone, #chain))
        Put(h, 0, 4)
    end
    for i, id in ipairs(single and {} or chain) do
        local q = Q[id]
        local z = ZoneOf(q) or "Otras"
        if #chain > 1 and z ~= lastZone then
            lastZone = z
            local zs = FS(FO("QuestFontNormalSmall"), 0.45, 0.12, 0.04)
            zs:SetText(z)
            Put(zs, 4, 2)
        end
        local code = codes[id][1]
        local b = StepButton()
        b.icon:SetTexture(ICON[code] or LOCK)
        b.icon:SetDesaturated(code == "lock")
        local tr2, tg2, tb2 = 0, 0, 0
        if code == "done" then tr2, tg2, tb2 = 0.1, 0.4, 0.1
        elseif code == "lock" or code == "no" then tr2, tg2, tb2 = 0.35, 0.32, 0.28 end
        b.text:SetTextColor(tr2, tg2, tb2)
        local txt = (#chain > 1 and (i .. ". ") or "") .. q[1] .. (Tag(id) or "")
        if id == nextId then txt = txt .. " |cff8a5a00· la que sigue|r" end
        b.text:SetText(txt)
        b:SetWidth(PAGE_W)
        b:SetHeight((b.text:GetHeight() or 14) + 3)
        if id == e.step then b.hl:Show() else b.hl:Hide() end
        b.id = id
        b:SetScript("OnClick", function(self, button)
            if button == "RightButton" then API().Show(self.id); return end
            e.step = self.id
            DrawPage()
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(Q[self.id][1], 1, 0.82, 0)
            local cd = codes[self.id]
            GameTooltip:AddLine(STATUS_TEXT[cd[1]] or cd[2] or "", 1, 1, 1, true)
            GameTooltip:AddLine("Clic: ver el paso. Clic derecho: verlo en el mapa.", 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        Put(b, 0, 1)
    end

    -- El paso elegido
    local sid = e.step
    local q = sid and Q[sid]
    if q then
        if not single then
            y = y - 8
            local hh = FS(FO("QuestTitleFont"), 0, 0, 0)
            hh:SetText(q[1])
            Put(hh, 0, 2)
        end
        local parts = {}
        if q[2] and q[2] > 0 then parts[#parts + 1] = "Nivel " .. q[2] end
        local z = ZoneOf(q)
        if z then parts[#parts + 1] = z end
        if not single then
            local s = FS(FO("QuestFontNormalSmall"), DARK[1], DARK[2], DARK[3])
            s:SetText(table.concat(parts, " · ") .. Tag(sid))
            Put(s, 0, 4)
        end
        local lines = {}
        local gv, en = Giver(q), Ender(q)
        if gv then lines[#lines + 1] = "La da: " .. gv end
        if q[8] and not gv then lines[#lines + 1] = "Empieza con un objeto." end
        if en then lines[#lines + 1] = "Se entrega a: " .. en end
        if q[20] then lines[#lines + 1] = q[20] end
        local cd = codes[sid]
        local st = STATUS_TEXT[cd[1]] or cd[2]
        if st then lines[#lines + 1] = (cd[1] == "done" and "|cff1a661a" or cd[1] == "avail" and "|cff8a5a00" or "|cff8a1a10") .. st .. "|r" end
        local body = FS(FO("QuestFont"), 0, 0, 0)
        body:SetText(table.concat(lines, "|n"))
        Put(body, 0, 8)
        local mb = ui.mapButton
        mb.id = sid
        mb:ClearAllPoints()
        mb:SetPoint("TOPLEFT", c, "TOPLEFT", 0, y)
        mb:Show()
        y = y - 30
    else
        ui.mapButton:Hide()
    end

    for i = used.fs + 1, #pool.fs do pool.fs[i]:Hide() end
    for i = used.bt + 1, #pool.bt do pool.bt[i]:Hide() end
    c:SetHeight(-y + 10)
end

local function BuildPage()
    local p = CreateFrame("ScrollFrame", "ForeverHUDGuidePage", QuestLogFrame, "UIPanelScrollFrameTemplate")
    p:SetWidth(298); p:SetHeight(333)
    p:SetPoint("TOPRIGHT", QuestLogFrame, "TOPRIGHT", -32, -77)
    local c = CreateFrame("Frame", nil, p)
    c:SetWidth(298); c:SetHeight(333)
    p:SetScrollChild(c)
    p.child = c
    p:Hide()
    ui.page = p

    local ib = CreateFrame("Button", nil, c)
    ib:SetWidth(38); ib:SetHeight(38)
    ib.tex = ib:CreateTexture(nil, "ARTWORK")
    ib.tex:SetAllPoints(ib)
    ib:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.item)
        GameTooltip:Show()
    end)
    ib:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ib:SetScript("OnClick", function(self)
        if IsModifiedClick("CHATLINK") then
            local _, link = GetItemInfo(self.item)
            if link then ChatEdit_InsertLink(link) end
        end
    end)
    ui.itemButton = ib

    local mb = CreateFrame("Button", "ForeverHUDGuideMapButton", c, "UIPanelButtonTemplate")
    mb:SetWidth(140); mb:SetHeight(22)
    mb:SetText("Ver en el mapa")
    mb:SetScript("OnClick", function(self) if self.id then API().Show(self.id) end end)
    ui.mapButton = mb
end

ShowPage = function()
    if not ui.page then return end
    pageOn = true
    QuestLogDetailScrollFrame:Hide()
    QuestLogHighlightFrame:Hide()
    ui.page:Show()
    ui.page:SetVerticalScroll(0)
    local ok, err = pcall(DrawPage)
    if not ok then H:Print("|cffff4040error en la guía (página):|r " .. tostring(err)) end
    if QuestLogControlPanel_UpdateState then QuestLogControlPanel_UpdateState() end
end

HidePage = function()
    if not pageOn then return end
    pageOn = false
    selected = nil
    if ui.page then ui.page:Hide() end
    if ui.list and ui.list:IsShown() then DrawList() end
end

---------------------------------------------------------------------------
-- Enganche con el registro de Blizzard
---------------------------------------------------------------------------
local function Safe(name, fn)
    local told
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok and not told then
            told = true
            H:Print("|cffff4040error en la guía (" .. name .. "):|r " .. tostring(err))
        end
    end
end

local hooked = false
local function Hook()
    if hooked or not QuestLogFrame or not QuestLogScrollFrame then return end
    hooked = true
    BuildList()
    BuildPage()

    hooksecurefunc("QuestLog_Update", Safe("lista", function()
        if not QuestLogFrame:IsShown() then return end
        ClipBlizzard()
    end))
    -- al moverse la lista de Blizzard se llama a su update guardado: que pase por el enganche
    QuestLogScrollFrame.update = QuestLog_Update

    hooksecurefunc("QuestLog_SetSelection", Safe("selección", function(i)
        if not pageOn or not i or i == 0 then return end
        local _, _, _, _, isHeader = GetQuestLogTitle(i)
        if isHeader then return end
        HidePage()
        QuestLogDetailScrollFrame:Show()
    end))
    hooksecurefunc("QuestLog_UpdateQuestDetails", Safe("detalle", function()
        if pageOn and QuestLogFrame:IsShown() then QuestLogDetailScrollFrame:Hide() end
    end))
    if QuestLogControlPanel_UpdateState then
        hooksecurefunc("QuestLogControlPanel_UpdateState", Safe("botones", function()
            if pageOn and QuestLogFrame:IsShown() then
                QuestLogFrameAbandonButton:Disable()
                QuestLogFrameTrackButton:Disable()
                QuestLogFramePushQuestButton:Disable()
            end
        end))
    end
    QuestLogFrame:HookScript("OnShow", Safe("abrir", function()
        if DB().shown then BuildRows() end
        Layout()
        QuestLog_Update()
    end))
    QuestLogFrame:HookScript("OnHide", Safe("cerrar", function()
        if ui.find then ui.find:ClearFocus() end
        HidePage()
    end))
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("QUEST_LOG_UPDATE")
    ev:RegisterEvent("QUEST_QUERY_COMPLETE")
    local pending
    ev:SetScript("OnEvent", function()
        if pending or not QuestLogFrame:IsShown() then return end
        pending = true
        H:After(0.5, Safe("actualizar", function()
            pending = false
            if not QuestLogFrame:IsShown() then return end
            local before = QuestLogScrollFrame:GetHeight()
            Layout()
            if math.abs(QuestLogScrollFrame:GetHeight() - before) > 0.5 then QuestLog_Update() end
            if pageOn then DrawPage() end
        end))
    end)
end

function F:Create()
    Hook()
end

function F:Refresh()
    if not hooked then return end
    if QuestLogFrame:IsShown() then Refresh() else Layout() end
end

function F:ConfigPages()
    return { { key = "questguide", title = "Guía de misiones", section = "ui", short = "Guía de misiones", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Registro de misiones (L)")
        y = y - 24
        C:Check(p, 0, y, "Guía debajo de tus misiones",
            function() return DB().enabled end, function(v) DB().enabled = v; F:Refresh() end,
            "Legendarios, misiones de clase, accesos, monturas, cadenas largas, reputaciones, eventos, diarias y profesiones, con la cadena paso a paso. Usa la base de ForeverHUD_Quests.")
        y = y - 34
        C:Text(p, 0, y, "|cff999999Clic en \"Guía\" (abajo de la lista) la abre o la cierra. En una entrada: clic = su página; clic derecho = verla en el mapa del addon.|r")
    end } }
end
