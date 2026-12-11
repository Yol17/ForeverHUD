-- ForeverHUD - herramientas/questie/build.lua
-- Arma la base de datos de ForeverHUD_Quests a partir de Questie-335
-- (https://github.com/corang/questie, GPLv3), con las mismas correcciones
-- que aplica Questie en WotLK y los nombres en español (esES).
--
-- Uso (desde una copia de Questie-335 con Database/, Compat/, Modules/ y
-- Localization/lookups/Wotlk/*/esES.lua):
--   lua5.1 build.lua RUTA_QUESTIE CARPETA_SALIDA
-- Escribe en CARPETA_SALIDA: Quests.lua, Npcs.lua, Objects.lua, Items.lua.

local QZ, OUT = arg[1], arg[2]
assert(QZ and OUT, "uso: lua5.1 build.lua RUTA_QUESTIE CARPETA_SALIDA")

---------------------------------------------------------------------------
-- Entorno mínimo para poder cargar los archivos de Questie
---------------------------------------------------------------------------
local dummy
dummy = setmetatable({}, {
    __index = function() return dummy end,
    __call = function() return dummy end,
})
setmetatable(_G, { __index = function(_, k) return dummy end })

GetLocale = function() return "esES" end
local modules = {}
QuestieLoader = {
    CreateModule = function(_, name) modules[name] = modules[name] or {}; return modules[name] end,
    ImportModule = function(_, name) modules[name] = modules[name] or {}; return modules[name] end,
}
Questie = {
    IsWotlk = true, IsTBC = false, IsClassic = false, IsSoD = false, IsEra = false, IsHardcore = false,
    db = { global = {}, profile = {}, char = {} },
    Debug = function() end, Warning = function() end, Error = function() end,
}
local corrections, blacklists = {}, {}
QuestieCompat = setmetatable({
    Is335 = true,
    WOW_PROJECT_ID = 11, WOW_PROJECT_CLASSIC = 2, WOW_PROJECT_BURNING_CRUSADE_CLASSIC = 5, WOW_PROJECT_WRATH_CLASSIC = 11,
    RegisterCorrection = function(db, fn) corrections[#corrections + 1] = { db, fn } end,
    RegisterBlacklist = function(kind, fn) blacklists[#blacklists + 1] = { kind, fn } end,
}, { __index = function() return dummy end })
WOW_PROJECT_ID = 11
WOW_PROJECT_CLASSIC = 2
WOW_PROJECT_BURNING_CRUSADE_CLASSIC = 5
WOW_PROJECT_WRATH_CLASSIC = 11

local function load(path, required)
    local f, err = loadfile(QZ .. "/" .. path)
    if not f then
        if required then error(err) end
        io.stderr:write("aviso: " .. tostring(err) .. "\n")
        return
    end
    local ok, e = pcall(f)
    if not ok then
        if required then error(path .. ": " .. tostring(e)) end
        io.stderr:write("aviso: " .. path .. ": " .. tostring(e) .. "\n")
    end
end

local l10nMod = QuestieLoader:CreateModule("l10n")
l10nMod.questLookup, l10nMod.npcNameLookup, l10nMod.objectLookup, l10nMod.itemLookup = {}, {}, {}, {}
setmetatable(l10nMod, { __call = function(_, text) return text end })

-- Claves y constantes (las zonas primero: QuestieDB.lua las usa)
load("Database/Zones/zoneTables.lua", true)
do
    local Zm = modules.ZoneDB
    if Zm and Zm.private and not Zm.zoneIDs then Zm.zoneIDs = Zm.private.zoneIDs end
end
load("Database/QuestieDB.lua")
load("Database/questDB.lua")
load("Database/npcDB.lua")
load("Database/objectDB.lua")
load("Database/itemDB.lua")
load("Database/Constants.lua")
load("Database/Zones/zoneTables.lua", true)
load("Modules/QuestieProfessions.lua")
do
    local Zm = modules.ZoneDB
    if Zm and Zm.private and not Zm.zoneIDs then Zm.zoneIDs = Zm.private.zoneIDs end
end
-- Base de WotLK (incluye Vanilla y TBC)
for _, f in ipairs({ "wotlkQuestDB", "wotlkNpcDB", "wotlkObjectDB", "wotlkItemDB" }) do
    load("Database/Wotlk/" .. f .. ".lua", true)
end
-- Correcciones
for _, f in ipairs({ "QuestieCorrections", "classicQuestReputationFixes", "classicQuestFixes", "classicNPCFixes",
    "classicItemFixes", "classicObjectFixes", "tbcQuestFixes", "tbcNPCFixes", "tbcItemFixes", "tbcObjectFixes",
    "wotlkQuestFixes", "wotlkNPCFixes", "wotlkItemFixes", "wotlkObjectFixes", "QuestieQuestBlacklist",
    "QuestieNPCBlacklist", "QuestieItemBlacklist" }) do
    local p = "Database/Corrections/" .. f .. ".lua"
    if f == "classicQuestReputationFixes" then p = "Database/Corrections/Automatic/" .. f .. ".lua" end
    load(p)
end
load("Database/Corrections/Automatic/itemStartFixes.lua")
load("Compat/Corrections.lua")
load("Compat/UiMapData.lua", true)
QuestieCompat.LoadUiMapData(11)
-- Nombres en español
for _, f in ipairs({ "lookupQuests", "lookupNpcs", "lookupObjects", "lookupItems" }) do
    load("Localization/lookups/Wotlk/" .. f .. "/esES.lua")
end

local DB = modules.QuestieDB
local ZoneDB = modules.ZoneDB
local l10n = modules.l10n

local function data(s)
    if type(s) == "string" then return assert(loadstring(s))() end
    return s
end
DB.questData = data(DB.questData)
DB.npcData = data(DB.npcData)
DB.objectData = data(DB.objectData)
DB.itemData = data(DB.itemData)

local function apply(name, fixes, noOverwrite, noNew)
    if type(fixes) ~= "table" then return end
    local t = DB[name]
    for id, d in pairs(fixes) do
        if not t[id] and not noNew then t[id] = {} end
        if t[id] then
            for k, v in pairs(d) do
                if not noOverwrite or t[id][k] == nil then t[id][k] = v end
            end
        end
    end
end
local function call(mod, fn)
    local m = modules[mod]
    if not m or type(m[fn]) ~= "function" then io.stderr:write("aviso: falta " .. mod .. ":" .. fn .. "\n"); return nil end
    local ok, r = pcall(m[fn], m)
    if not ok then io.stderr:write("aviso: " .. mod .. ":" .. fn .. ": " .. tostring(r) .. "\n"); return nil end
    return r
end

-- Mismo orden que QuestieCorrections:Initialize en WotLK
call("QuestieQuestFixes", "LoadMissingQuests")
apply("questData", call("QuestieClassicQuestReputationFixes", "Load"))
apply("questData", call("QuestieQuestFixes", "Load"))
apply("npcData", call("QuestieNPCFixes", "Load"))
apply("itemData", call("QuestieItemFixes", "Load"))
apply("objectData", call("QuestieObjectFixes", "Load"))
apply("questData", call("QuestieTBCQuestFixes", "Load"))
apply("npcData", call("QuestieTBCNpcFixes", "Load"))
apply("itemData", call("QuestieTBCItemFixes", "Load"))
apply("objectData", call("QuestieTBCObjectFixes", "Load"))
apply("questData", call("QuestieWotlkQuestFixes", "Load"))
apply("npcData", call("QuestieWotlkNpcFixes", "LoadAutomatics"))
apply("npcData", call("QuestieWotlkNpcFixes", "Load"))
apply("itemData", call("QuestieWotlkItemFixes", "Load"))
apply("objectData", call("QuestieWotlkObjectFixes", "Load"))
apply("itemData", call("QuestieItemStartFixes", "LoadAutomaticQuestStarts"), true, true)
for _, c in ipairs(corrections) do
    local ok, r = pcall(c[2])
    if ok then apply(c[1], r) end
end

-- Misiones ocultas
local hidden = {}
local function addHidden(t, onlyIfNil)
    if type(t) ~= "table" then return end
    for id, v in pairs(t) do
        if not onlyIfNil or hidden[id] == nil then hidden[id] = v end
    end
end
local QB = modules.QuestieQuestBlacklist
if QB then
    if type(QB.Load) == "function" then local ok, r = pcall(QB.Load, QB); if ok then addHidden(r) end end
    if type(QB.LoadAutoBlacklistWotlk) == "function" then
        local ok, r = pcall(QB.LoadAutoBlacklistWotlk); if ok then addHidden(r, true) end
    end
end
for _, b in ipairs(blacklists) do
    if b[1] == "hiddenQuests" then local ok, r = pcall(b[2]); if ok then addHidden(r) end end
end

-- Facción por el dador (como Questie)
local QK, NK, OK_, IK = DB.questKeys, DB.npcKeys, DB.objectKeys, DB.itemKeys
local ALL_ALLIANCE = DB.raceKeys and DB.raceKeys.ALL_ALLIANCE or 1101
local ALL_HORDE = DB.raceKeys and DB.raceKeys.ALL_HORDE or 690
for _, q in pairs(DB.questData) do
    local r = q[QK.requiredRaces]
    if (not r or r == 0) and q[QK.startedBy] and q[QK.startedBy][1] then
        local a, h = false, false
        for _, id in pairs(q[QK.startedBy][1]) do
            local n = DB.npcData[id]
            local f = n and n[NK.friendlyToFaction]
            if f == "H" then h = true elseif f == "A" then a = true elseif f == "AH" then a, h = true, true end
        end
        if a ~= h then q[QK.requiredRaces] = a and ALL_ALLIANCE or ALL_HORDE end
    end
end

---------------------------------------------------------------------------
-- Zonas de Questie (AreaTable) -> mapa de 3.3.5 (GetCurrentMapAreaID*10 + piso)
---------------------------------------------------------------------------
local Z = ZoneDB.private
local mapKeyCache = {}
local function MapKey(areaId)
    if mapKeyCache[areaId] ~= nil then return mapKeyCache[areaId] or nil end
    local a = areaId
    if Z.subZoneToParentZone and Z.subZoneToParentZone[a] then a = Z.subZoneToParentZone[a] end
    local ui = Z.areaIdToUiMapId and Z.areaIdToUiMapId[a]
    local md = ui and QuestieCompat.UiMapData[ui]
    local key = md and md.mapID and md.mapID > 0 and math.floor(md.mapID * 10 + 0.5) or false
    mapKeyCache[areaId] = key
    return key or nil
end

-- Lugares: { [mapKey] = { x1, y1, x2, y2, ... } } con x, y en 0-1000
local function Spawns(sp)
    if type(sp) ~= "table" then return nil end
    local out, any = {}, false
    for zone, list in pairs(sp) do
        local key = MapKey(zone)
        if key and type(list) == "table" then
            local t = out[key] or {}
            for _, c in ipairs(list) do
                local x, y = c[1], c[2]
                if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
                    t[#t + 1] = math.floor(x * 10 + 0.5)
                    t[#t + 1] = math.floor(y * 10 + 0.5)
                end
            end
            if #t > 0 then out[key] = t; any = true end
        end
    end
    return any and out or nil
end

---------------------------------------------------------------------------
-- Qué se exporta
---------------------------------------------------------------------------
local needNpc, needObj, needItem = {}, {}, {}
local function ids(t, into)
    if type(t) ~= "table" then return nil end
    local r = {}
    for _, id in pairs(t) do
        if type(id) == "number" then r[#r + 1] = id; if into then into[id] = true end end
    end
    table.sort(r)
    return #r > 0 and r or nil
end
local function objIds(list, into)
    if type(list) ~= "table" then return nil end
    local r = {}
    for _, o in pairs(list) do
        local id = type(o) == "table" and o[1] or o
        if type(id) == "number" then r[#r + 1] = id; into[id] = true end
    end
    return #r > 0 and r or nil
end

local Lq = l10n.questLookup and l10n.questLookup.esES or {}
local Ln = l10n.npcNameLookup and l10n.npcNameLookup.esES or {}
local Lo = l10n.objectLookup and l10n.objectLookup.esES or {}
local Li = l10n.itemLookup and l10n.itemLookup.esES or {}

local quests, nq = {}, 0
for id, q in pairs(DB.questData) do
    if not hidden[id] and type(q[QK.name]) == "string" then
        local st, en, ob = q[QK.startedBy] or {}, q[QK.finishedBy] or {}, q[QK.objectives] or {}
        local kc = {}
        if type(ob[5]) == "table" then
            for _, k in pairs(ob[5]) do
                if type(k) == "table" and type(k[1]) == "table" then
                    for _, n in pairs(k[1]) do if type(n) == "number" then kc[#kc + 1] = n end end
                end
            end
        end
        local oN = objIds(ob[1], needNpc) or {}
        for _, n in ipairs(kc) do oN[#oN + 1] = n; needNpc[n] = true end
        local es = Lq[id]
        local text = es and es[3] and es[3][1] or (q[QK.objectivesText] and q[QK.objectivesText][1])
        -- v1.36.0: el texto va más largo (es la descripción de las misiones para tomar) y
        -- no se corta en medio de una letra con tilde (dos bytes)
        if type(text) == "string" and #text > 600 then
            text = text:sub(1, 597)
            while #text > 0 and text:byte(#text) >= 128 do text = text:sub(1, -2) end
            text = text .. "..."
        end
        local trig = type(q[QK.triggerEnd]) == "table" and q[QK.triggerEnd][2] and Spawns(q[QK.triggerEnd][2]) or nil
        local extra
        if type(q[QK.extraObjectives]) == "table" then
            for _, e in pairs(q[QK.extraObjectives]) do
                if type(e) == "table" then
                    local sp, n, o = Spawns(e[1]), {}, {}
                    if type(e[5]) == "table" then
                        for _, r in pairs(e[5]) do
                            if type(r) == "table" and type(r[2]) == "number" then
                                if r[1] == "monster" then n[#n + 1] = r[2]; needNpc[r[2]] = true
                                elseif r[1] == "object" then o[#o + 1] = r[2]; needObj[r[2]] = true end
                            end
                        end
                    end
                    if sp or #n > 0 or #o > 0 then
                        extra = extra or {}
                        extra[#extra + 1] = { type(e[3]) == "string" and e[3] or "", sp, #n > 0 and n or nil, #o > 0 and o or nil }
                    end
                end
            end
        end
        local function pair(t) return type(t) == "table" and type(t[1]) == "number" and { t[1], t[2] or 0 } or nil end
        quests[id] = {
            name = es and es[1] or q[QK.name],
            lvl = q[QK.questLevel], min = q[QK.requiredLevel],
            races = q[QK.requiredRaces], classes = q[QK.requiredClasses],
            sN = ids(st[1], needNpc), sO = ids(st[2], needObj), sI = ids(st[3], needItem),
            eN = ids(en[1], needNpc), eO = ids(en[2], needObj),
            oN = #oN > 0 and oN or nil, oO = objIds(ob[2], needObj), oI = objIds(ob[3], needItem),
            preG = ids(q[QK.preQuestGroup]), preS = ids(q[QK.preQuestSingle]), excl = ids(q[QK.exclusiveTo]),
            zone = q[QK.zoneOrSort], skill = type(q[QK.requiredSkill]) == "table" and q[QK.requiredSkill] or nil,
            rep = q[QK.specialFlags] and (q[QK.specialFlags] % 2 == 1) or nil,
            text = text,
            minRep = pair(q[QK.requiredMinRep]), maxRep = pair(q[QK.requiredMaxRep]),
            nextQ = q[QK.nextQuestInChain], parent = q[QK.parentQuest], flags = q[QK.questFlags],
            maxLvl = q[QK.requiredMaxLevel], spell = q[QK.requiredSpell], trig = trig, extra = extra,
            children = q[QK.childQuests],
        }
        nq = nq + 1
    end
end

-- La hija solo se puede tomar con la madre en el registro
for id, q in pairs(quests) do
    if type(q.children) == "table" then
        for _, c in pairs(q.children) do if quests[c] and (not quests[c].parent or quests[c].parent == 0) then quests[c].parent = id end end
    end
end

-- Objetos de misión: de dónde caen (y esos bichos y objetos también se exportan)
local items = {}
for id in pairs(needItem) do
    local it = DB.itemData[id]
    if it then
        items[id] = {
            name = Li[id] or it[IK.name],
            nD = ids(it[IK.npcDrops], needNpc), oD = ids(it[IK.objectDrops], needObj),
            vD = ids(it[IK.vendors], needNpc), sQ = it[IK.startQuest],
        }
    end
end

---------------------------------------------------------------------------
-- Lugares (v1.39.0): vuelos, posadas, buzones, establos, reparar, vendedores,
-- instructores, banco y subasta. Como Questie (Modules/QuestieMenu).
---------------------------------------------------------------------------
load("Modules/QuestieMenu/ClassTrainers.lua")
load("Modules/QuestieMenu/Mailboxes.lua")
local TF = modules.Townsfolk or {}
local function has(f, m) return math.floor(f / m) % 2 == 1 end
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64,
    MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local classOf = {}
if TF.GetClassTrainers then
    for c, list in pairs(TF.GetClassTrainers()) do
        for _, id in ipairs(list) do if CLASS_BIT[c] then classOf[id] = (classOf[id] or 0) + CLASS_BIT[c] end end
    end
end
-- máscara: 1 vuelo, 2 posada, 4 buzón, 8 establo, 16 reparar, 32 vende, 64 profesión, 128 banco, 256 subasta, 512 clase
local towns, nt = {}, 0
local FACN = { A = 1, H = 2, AH = 3 }
local function putTown(mask, id, sp, fac, cls)
    if type(sp) ~= "table" then return end
    for zone, list in pairs(sp) do
        local key = MapKey(zone)
        if key and type(list) == "table" then
            local t = towns[key] or {}
            towns[key] = t
            for _, c in ipairs(list) do
                if type(c) == "table" and type(c[1]) == "number" and c[1] >= 0 then
                    for _, v in ipairs({ mask, id, math.floor(c[1] * 10 + 0.5), math.floor(c[2] * 10 + 0.5), fac, cls }) do t[#t + 1] = v end
                    nt = nt + 1
                end
            end
        end
    end
end
for id, n in pairs(DB.npcData) do
    local f = tonumber(n[NK.npcFlags]) or 0
    local fac = FACN[n[NK.friendlyToFaction]]
    local name, sub = n[NK.name], n[NK.subName]
    if fac and type(name) == "string" and name:sub(1, 5) ~= "[DND]" then
        local hasSub = type(sub) == "string" and #sub > 1
        local m = 0
        if has(f, 8192) then m = m + 1 end
        if has(f, 65536) then m = m + 2 end
        if has(f, 4194304) then m = m + 8 end
        if has(f, 4096) then m = m + 16 end
        if has(f, 128) and hasSub and not has(f, 8192) then m = m + 32 end
        if classOf[id] then m = m + 512
        elseif has(f, 16) and hasSub then m = m + 64 end
        if has(f, 131072) then m = m + 128 end
        if has(f, 2097152) then m = m + 256 end
        if m > 0 then needNpc[id] = true; putTown(m, id, n[NK.spawns], fac, classOf[id] or 0) end
    end
end
if TF.GetMailboxes then
    local FT = DB.factionTemplate or {}
    for _, id in ipairs(TF.GetMailboxes()) do
        local o = DB.objectData[id]
        if o then
            local fid, fac = o[OK_.factionID] or 0, 3
            local t = FT[fid]
            if fid ~= 0 and t then
                local h, a = math.floor(t / 4) % 4 == 0, (math.floor(t / 2) % 2 == 0 and math.floor(t / 8) % 2 == 0)
                if h and not a then fac = 2 elseif a and not h then fac = 1 end
            end
            putTown(4, 0, o[OK_.spawns], fac, 0)
        end
    end
end

local npcs = {}
for id in pairs(needNpc) do
    local n = DB.npcData[id]
    if n then
        local es = Ln[id]
        npcs[id] = { name = es and es[1] or n[NK.name], sub = es and es[2] or n[NK.subName],
            lmin = n[NK.minLevel], lmax = n[NK.maxLevel], sp = Spawns(n[NK.spawns]), wp = n[NK.waypoints] }
    end
end
---------------------------------------------------------------------------
-- Recolección (v1.40.0): minerales, hierbas, cofres y bancos de peces, con los
-- lugares de objetos de Questie (como GatherMate). Clase: 1 mineral, 2 hierba,
-- 3 cofre, 4 peces.
---------------------------------------------------------------------------
local ORES = { -- nombre en inglés (contiene), ítem, nivel de Minería; los más largos primero
    { "Dark Iron Deposit", 11370, 230 }, { "Fel Iron Deposit", 23424, 300 }, { "Small Thorium Vein", 10620, 245 },
    { "Rich Thorium Vein", 10620, 275 }, { "Rich Adamantite Deposit", 23425, 350 }, { "Adamantite Deposit", 23425, 325 },
    { "Rich Cobalt Deposit", 36909, 375 }, { "Cobalt Deposit", 36909, 350 }, { "Pure Saronite Deposit", 36912, 450 },
    { "Rich Saronite Deposit", 36912, 425 }, { "Saronite Deposit", 36912, 400 }, { "Titanium Vein", 36910, 450 },
    { "Khorium Vein", 23426, 375 }, { "Nethercite Deposit", 32464, 275 }, { "Copper Vein", 2770, 1 }, { "Tin Vein", 2771, 65 },
    { "Incendicite Mineral Vein", 3340, 65 }, { "Silver Vein", 2775, 75 }, { "Lesser Bloodstone Deposit", 4278, 75 },
    { "Iron Deposit", 2772, 125 }, { "Indurium Mineral Vein", 5833, 150 }, { "Gold Vein", 2776, 155 },
    { "Mithril Deposit", 3858, 175 }, { "Truesilver Deposit", 7911, 230 },
}
local HERBS = { -- nombre exacto, ítem, nivel de Herboristería
    { "Peacebloom", 2447, 1 }, { "Silverleaf", 765, 1 }, { "Bloodthistle", 22710, 1 }, { "Earthroot", 2449, 15 },
    { "Mageroyal", 785, 50 }, { "Briarthorn", 2450, 70 }, { "Stranglekelp", 3820, 85 }, { "Bruiseweed", 2453, 100 },
    { "Wild Steelbloom", 3355, 115 }, { "Grave Moss", 3369, 120 }, { "Kingsblood", 3356, 125 }, { "Liferoot", 3357, 150 },
    { "Fadeleaf", 3818, 160 }, { "Goldthorn", 3821, 170 }, { "Khadgar's Whisker", 3358, 185 }, { "Wintersbite", 3819, 195 },
    { "Firebloom", 4625, 205 }, { "Purple Lotus", 8831, 210 }, { "Arthas' Tears", 8836, 220 }, { "Sungrass", 8838, 230 },
    { "Blindweed", 8839, 235 }, { "Ghost Mushroom", 8845, 245 }, { "Gromsblood", 8846, 250 }, { "Golden Sansam", 13464, 260 },
    { "Dreamfoil", 13463, 270 }, { "Mountain Silversage", 13465, 280 }, { "Plaguebloom", 13466, 285 }, { "Icecap", 13467, 290 },
    { "Black Lotus", 13468, 300 }, { "Felweed", 22785, 300 }, { "Dreaming Glory", 22786, 315 }, { "Ragveil", 22787, 325 },
    { "Terocone", 22789, 325 }, { "Flame Cap", 22788, 335 }, { "Ancient Lichen", 22790, 340 }, { "Netherbloom", 22791, 350 },
    { "Netherdust Bush", 32468, 350 }, { "Nightmare Vine", 22792, 365 }, { "Mana Thistle", 22793, 375 },
    { "Goldclover", 36901, 350 }, { "Firethorn", 39970, 360 }, { "Tiger Lily", 36904, 375 }, { "Talandra's Rose", 36907, 385 },
    { "Adder's Tongue", 36903, 400 }, { "Frozen Herb", 36905, 415 }, { "Lichbloom", 36905, 425 }, { "Icethorn", 36906, 435 },
    { "Frost Lotus", 36908, 450 },
}
local CHESTS = { ["Battered Chest"] = true, ["Tattered Chest"] = true, ["Solid Chest"] = true, ["Large Battered Chest"] = true,
    ["Large Solid Chest"] = true, ["Large Iron Bound Chest"] = true, ["Large Mithril Bound Chest"] = true,
    ["Bound Fel Iron Chest"] = true, ["Bound Adamantite Chest"] = true, ["Solid Fel Iron Chest"] = true,
    ["Solid Adamantite Chest"] = true, ["Adamantite Bound Chest"] = true }
local herbBy = {}
for _, h in ipairs(HERBS) do herbBy[h[1]] = h end
local gTypes, gTypeOf, gNodes, gn = {}, {}, {}, 0
local function gType(en, kind, item, skill, es)
    if gTypeOf[en] then return gTypeOf[en] end
    gTypes[#gTypes + 1] = { kind, item or 0, skill or 0, es }
    gTypeOf[en] = #gTypes
    return #gTypes
end
for id, o in pairs(DB.objectData) do
    local name = o[OK_.name]
    if type(name) == "string" then
        local base = name:gsub("^Ooze Covered ", "")
        local t
        for _, r in ipairs(ORES) do
            if base:find(r[1], 1, true) then
                local es = Li[r[2]] or base
                local extra = base:find("^Rich") and " (rico)" or base:find("^Small") and " (pequeño)" or base:find("^Pure") and " (puro)" or ""
                t = gType(base, 1, r[2], r[3], es .. extra)
                break
            end
        end
        if not t and herbBy[base] then local h = herbBy[base]; t = gType(base, 2, h[2], h[3], Li[h[2]] or base) end
        if not t and CHESTS[base] then t = gType(base, 3, 0, 0, Lo[id] or base) end
        if not t and (base:find(" School$") or base == "Floating Wreckage" or base == "Floating Debris") then
            t = gType(base, 4, 0, 0, Lo[id] or ("Banco de peces (" .. base .. ")"))
        end
        if t then
            local sp = Spawns(o[OK_.spawns])
            for key, pts in pairs(sp or {}) do
                local l = gNodes[key] or {}
                gNodes[key] = l
                for i = 1, #pts - 1, 2 do
                    local x, y, spot = pts[i], pts[i + 1], nil
                    for _, e in ipairs(l) do
                        if gTypes[e[3]][1] == gTypes[t][1] and math.abs(e[1] - x) <= 4 and math.abs(e[2] - y) <= 4 then spot = e; break end
                    end
                    if not spot then l[#l + 1] = { x, y, t }; gn = gn + 1
                    else
                        local have = false
                        for j = 3, #spot do if spot[j] == t then have = true end end
                        if not have then spot[#spot + 1] = t end
                    end
                end
            end
        end
    end
end

local objs = {}
for id in pairs(needObj) do
    local o = DB.objectData[id]
    if o then objs[id] = { name = Lo[id] or o[OK_.name], sp = Spawns(o[OK_.spawns]) } end
end

---------------------------------------------------------------------------
-- Escritura (Lua compacto)
---------------------------------------------------------------------------
local function S(v)
    if type(v) == "string" then return (string.format("%q", v):gsub("\\\n", "\\n")) end
    if type(v) == "number" then return tostring(v) end
    if type(v) == "boolean" then return v and "true" or "false" end
    if v == nil then return "nil" end
    error("tipo " .. type(v))
end
local function L(t) -- lista de números
    if not t then return "nil" end
    local r = {}
    for i, v in ipairs(t) do r[i] = tostring(v) end
    return "{" .. table.concat(r, ",") .. "}"
end
local function SP(sp)
    if not sp then return "nil" end
    local keys = {}
    for k in pairs(sp) do keys[#keys + 1] = k end
    table.sort(keys)
    local r = {}
    for _, k in ipairs(keys) do r[#r + 1] = "[" .. k .. "]=" .. L(sp[k]) end
    return "{" .. table.concat(r, ",") .. "}"
end
local function sorted(t)
    local k = {}
    for id in pairs(t) do k[#k + 1] = id end
    table.sort(k)
    return k
end
local HEAD = "-- Generado por herramientas/questie/build.lua a partir de Questie-335 (GPLv3). No editar a mano.\n"

local f = assert(io.open(OUT .. "/Quests.lua", "w"))
f:write(HEAD, "local Q = {}\nForeverHUDQuestsDB.quests = Q\n")
-- campos: 1 nombre, 2 nivel, 3 nivel mínimo, 4 razas, 5 clases, 6 dadores (pnj), 7 dadores (objeto),
-- 8 dadores (ítem), 9 entrega (pnj), 10 entrega (objeto), 11 objetivo pnj, 12 objetivo objeto,
-- 13 objetivo ítem, 14 previas (todas), 15 previa (alguna), 16 excluyentes, 17 zona, 18 profesión {id, nivel},
-- 19 repetible, 20 texto, 21 datos que tienen pocas misiones (o nil):
--   { minRep = {facción, valor}, maxRep = {facción, valor}, next = siguiente, parent = madre, flags = marcas,
--     maxLvl = nivel máximo, spell = hechizo (negativo: no tenerlo), trig = lugares de explorar,
--     extra = { { texto, lugares, {pnj}, {objeto} }, ... } }
for _, id in ipairs(sorted(quests)) do
    local q = quests[id]
    local sk = q.skill and ("{" .. S(q.skill[1]) .. "," .. S(q.skill[2]) .. "}") or "nil"
    f:write("Q[", id, "]={", S(q.name), ",", S(q.lvl), ",", S(q.min), ",", S(q.races), ",", S(q.classes), ",",
        L(q.sN), ",", L(q.sO), ",", L(q.sI), ",", L(q.eN), ",", L(q.eO), ",", L(q.oN), ",", L(q.oO), ",", L(q.oI), ",",
        L(q.preG), ",", L(q.preS), ",", L(q.excl), ",", S(q.zone), ",", sk, ",", S(q.rep), ",", S(q.text))
    local x = {}
    if q.minRep then x[#x + 1] = "minRep=" .. L(q.minRep) end
    if q.maxRep then x[#x + 1] = "maxRep=" .. L(q.maxRep) end
    for _, k in ipairs({ { "next", q.nextQ }, { "parent", q.parent }, { "flags", q.flags }, { "maxLvl", q.maxLvl }, { "spell", q.spell } }) do
        if type(k[2]) == "number" and k[2] ~= 0 then x[#x + 1] = k[1] .. "=" .. k[2] end
    end
    if q.trig then x[#x + 1] = "trig=" .. SP(q.trig) end
    if q.extra then
        local r = {}
        for _, e in ipairs(q.extra) do r[#r + 1] = "{" .. S(e[1]) .. "," .. SP(e[2]) .. "," .. L(e[3]) .. "," .. L(e[4]) .. "}" end
        x[#x + 1] = "extra={" .. table.concat(r, ",") .. "}"
    end
    if #x > 0 then f:write(",{", table.concat(x, ","), "}") end
    f:write("}\n")
end
-- Tamaño de cada mapa en metros del juego (para el minimapa): [mapa*10+piso] = { ancho, alto }
f:write("ForeverHUDQuestsDB.maps = {")
do
    local ks, mm = {}, {}
    for _, md in pairs(QuestieCompat.UiMapData) do
        if type(md) == "table" and type(md.mapID) == "number" and md.mapID > 0 and (md[1] or 0) > 0 and (md[2] or 0) > 0 then
            local k = math.floor(md.mapID * 10 + 0.5)
            if not mm[k] then ks[#ks + 1] = k end
            mm[k] = { math.floor(md[1] + 0.5), math.floor(md[2] + 0.5) }
        end
    end
    table.sort(ks)
    for _, k in ipairs(ks) do f:write("[", k, "]=", L(mm[k]), ",") end
end
f:write("}\n-- Zona de la misión (campo 17) -> mapa\nForeverHUDQuestsDB.zones = {")
do
    local ks = {}
    local seen = {}
    for _, q in pairs(quests) do
        if type(q.zone) == "number" and q.zone > 0 and not seen[q.zone] then seen[q.zone] = true; ks[#ks + 1] = q.zone end
    end
    table.sort(ks)
    for _, z in ipairs(ks) do local k = MapKey(z); if k then f:write("[", z, "]=", k, ",") end end
end
f:write("}\n-- Nombre de cada mapa en español\nForeverHUDQuestsDB.zoneNames = {")
do
    l10nMod.translations = rawget(l10nMod, "translations") or {}
    for _, n in ipairs({ "Battlegrounds", "Dungeons", "EasternKingdoms", "Kalimdor", "Northrend", "Outland", "Raids" }) do
        load("Localization/Translations/Zones/" .. n .. ".lua")
    end
    local tr = rawget(l10nMod, "translations") or {}
    local names, ks = {}, {}
    for _, md in pairs(QuestieCompat.UiMapData) do
        if type(md) == "table" and type(md.mapID) == "number" and md.mapID > 0 and type(md.name) == "string" then
            local k = math.floor(md.mapID * 10 + 0.5)
            local t = tr[md.name]
            local es = type(t) == "table" and type(t.esES) == "string" and t.esES or md.name
            if not names[k] then ks[#ks + 1] = k; names[k] = es end
        end
    end
    table.sort(ks)
    for _, k in ipairs(ks) do f:write("[", k, "]=", S(names[k]), ",") end
end
f:write("}\n-- Tipo de misión (v1.41.0): 1 élite, 41 JcJ, 62 banda, 81 mazmorra, 82 evento, 83 legendaria,\n-- 84 escolta, 85 heroica, 88 banda de 10, 89 banda de 25\nForeverHUDQuestsDB.tags = {")
do
    load("Compat/QuestTag.lua")
    local qt = rawget(QuestieCompat, "QuestTag") or {}
    for _, id in ipairs(sorted(quests)) do
        local t = qt[id]
        if type(t) == "number" and t > 0 then f:write("[", id, "]=", t, ",") end
    end
end
f:write("}\n-- Nombre de facción (esES) -> número\nForeverHUDQuestsDB.factions = {")
do
    load("Compat/FactionId.lua")
    local ks = {}
    for n, id in pairs(rawget(QuestieCompat, "FactionId") or {}) do if type(n) == "string" then ks[#ks + 1] = n end end
    table.sort(ks)
    for _, n in ipairs(ks) do f:write("[", S(n), "]=", QuestieCompat.FactionId[n], ",") end
end
f:write("}\n")
f:close()

f = assert(io.open(OUT .. "/Npcs.lua", "w"))
f:write(HEAD, "local N = {}\nForeverHUDQuestsDB.npcs = N\n-- campos: 1 nombre, 2 subtítulo, 3 nivel mín, 4 nivel máx, 5 lugares { [mapa*10+piso] = { x, y, ... } (0-1000) }\n")
local nn = 0
for _, id in ipairs(sorted(npcs)) do
    local n = npcs[id]
    f:write("N[", id, "]={", S(n.name), ",", S(n.sub), ",", S(n.lmin), ",", S(n.lmax), ",", SP(n.sp), "}\n")
    nn = nn + 1
end
-- Rutas de los PNJ que caminan: [pnj] = { [mapa] = { { x, y, x, y, ... }, ... } }
f:write("local R = {}\nForeverHUDQuestsDB.routes = R\n")
local nr = 0
for _, id in ipairs(sorted(npcs)) do
    local wp = npcs[id].wp
    if type(wp) == "table" then
        local parts = {}
        local zs = {}
        for z in pairs(wp) do if type(z) == "number" then zs[#zs + 1] = z end end
        table.sort(zs)
        local byKey, keys = {}, {}
        for _, z in ipairs(zs) do
            local key = MapKey(z)
            if key and type(wp[z]) == "table" then
                for _, path in ipairs(wp[z]) do
                    local t, lx, ly = {}, nil, nil
                    if type(path) == "table" then
                        for _, c in ipairs(path) do
                            if type(c) == "table" and type(c[1]) == "number" and c[1] >= 0 then
                                local x, y = math.floor(c[1] * 10 + 0.5), math.floor(c[2] * 10 + 0.5)
                                if not lx or math.abs(x - lx) + math.abs(y - ly) >= 6 then
                                    t[#t + 1] = x; t[#t + 1] = y; lx, ly = x, y
                                end
                            end
                        end
                    end
                    if #t >= 4 then
                        if not byKey[key] then byKey[key] = {}; keys[#keys + 1] = key end
                        table.insert(byKey[key], L(t))
                    end
                end
            end
        end
        table.sort(keys)
        for _, k in ipairs(keys) do parts[#parts + 1] = "[" .. k .. "]={" .. table.concat(byKey[k], ",") .. "}" end
        if #parts > 0 then f:write("R[", id, "]={", table.concat(parts, ","), "}\n"); nr = nr + 1 end
    end
end
-- Lugares: [mapa] = { máscara, pnj (0: buzón), x, y, facción (1 Alianza, 2 Horda, 3 las dos), clases, ... }
f:write("local T = {}\nForeverHUDQuestsDB.towns = T\n")
for _, k in ipairs(sorted(towns)) do f:write("T[", k, "]=", L(towns[k]), "\n") end
print(string.format("rutas %d, lugares %d", nr, nt))
f:close()

f = assert(io.open(OUT .. "/Objects.lua", "w"))
f:write(HEAD, "local O = {}\nForeverHUDQuestsDB.objects = O\n-- campos: 1 nombre, 2 lugares\n")
local no = 0
for _, id in ipairs(sorted(objs)) do
    f:write("O[", id, "]={", S(objs[id].name), ",", SP(objs[id].sp), "}\n")
    no = no + 1
end
-- Recolección: tipos { clase, ítem, nivel de profesión, nombre } y lugares
-- [mapa] = { { x, y, tipo, tipo... }, ... } (los que comparten el lugar van juntos)
f:write("local G = { types = {}, nodes = {} }\nForeverHUDQuestsDB.gather = G\n")
for i, t in ipairs(gTypes) do f:write("G.types[", i, "]={", t[1], ",", t[2], ",", t[3], ",", S(t[4]), "}\n") end
for _, k in ipairs(sorted(gNodes)) do
    local r = {}
    for _, e in ipairs(gNodes[k]) do r[#r + 1] = L(e) end
    f:write("G.nodes[", k, "]={", table.concat(r, ","), "}\n")
end
print(string.format("recolección: %d tipos, %d lugares", #gTypes, gn))
f:close()

f = assert(io.open(OUT .. "/Items.lua", "w"))
f:write(HEAD, "local I = {}\nForeverHUDQuestsDB.items = I\n-- campos: 1 nombre, 2 cae de pnj, 3 cae de objeto, 4 lo venden, 5 empieza misión\n")
local ni = 0
for _, id in ipairs(sorted(items)) do
    local it = items[id]
    f:write("I[", id, "]={", S(it.name), ",", L(it.nD), ",", L(it.oD), ",", L(it.vD), ",", S(it.sQ), "}\n")
    ni = ni + 1
end
f:close()

local nh = 0
for _ in pairs(hidden) do nh = nh + 1 end
print(string.format("misiones %d (ocultas %d), pnj %d, objetos %d, ítems %d", nq, nh, nn, no, ni))
