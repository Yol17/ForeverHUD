-- ForeverHUD - UI\QuestPins.lua
-- Etapa 10.2 y 10.3 (v1.35.0): misiones en el mapa del mundo, al estilo
-- Questie, con la base de ForeverHUD_Quests (datos de Questie-335, GPLv3,
-- en español; addon aparte que se carga solo cuando hace falta).
--   !  amarillo: misión que podés tomar (gris: de nivel bajo, opcional)
--   ?  amarillo: dónde se entrega una misión tuya ya completa
--   puntos: dónde están los objetivos de tus misiones sin completar
--           (rojo: bichos; azul: objetos; naranja: de dónde cae un objeto)
-- Las marcas se dibujan con el sistema de H.Map (WorldMap.lua).

local H = ForeverHUD
local F = {}
H:RegisterFeature("quests", F)

local floor, format, ipairs, pairs, min = math.floor, string.format, ipairs, pairs, math.min
local band = bit and bit.band

H.defaults.quests = {
    available = true,   -- ! misiones para tomar
    lowLevel = false,   -- ! grises (de nivel bajo)
    turnIn = true,      -- ? entregas
    objectives = true,  -- puntos de los objetivos
}
local function DB() return H.db.quests end

local ICON_AVAIL = "Interface\\GossipFrame\\AvailableQuestIcon"
local ICON_TURNIN = "Interface\\GossipFrame\\ActiveQuestIcon"
local ICON_DOT = "Interface\\AddOns\\ForeverHUD\\Media\\Dot"
local MAX_POINTS = 40 -- por objetivo y por mapa

local RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16, Tauren = 32, Gnome = 64, Troll = 128,
    BloodElf = 512, Draenei = 1024 }
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64,
    MAGE = 128, WARLOCK = 256, DRUID = 1024 }

---------------------------------------------------------------------------
-- Base de datos
---------------------------------------------------------------------------
local Q, N, O, I
local failed
local function Data()
    if Q then return true end
    if failed then return false end
    local ok, reason = LoadAddOn("ForeverHUD_Quests")
    if not ok or not ForeverHUDQuestsDB or not ForeverHUDQuestsDB.quests then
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
    Q, N, O, I = ForeverHUDQuestsDB.quests, ForeverHUDQuestsDB.npcs, ForeverHUDQuestsDB.objects, ForeverHUDQuestsDB.items
    return true
end

---------------------------------------------------------------------------
-- Estado del personaje
---------------------------------------------------------------------------
local completed = {}       -- [id] = true
local completedReady = false
local log = {}             -- [id] = { complete = bool, title, boards = { {text, finished}, ... } }

local function ReadLog()
    log = {}
    local n = GetNumQuestLogEntries and GetNumQuestLogEntries() or 0
    for i = 1, n do
        local title, _, _, _, header, _, complete, _, id = GetQuestLogTitle(i)
        if not header and title then
            if not id then
                local link = GetQuestLink and GetQuestLink(i)
                id = link and tonumber(link:match("quest:(%d+)"))
            end
            if id then
                local boards = {}
                for j = 1, (GetNumQuestLeaderBoards(i) or 0) do
                    local text, _, finished = GetQuestLogLeaderBoard(j, i)
                    boards[#boards + 1] = { text or "", finished and true or false }
                end
                local done = complete == 1
                if not done and complete ~= -1 and #boards > 0 then
                    done = true
                    for _, b in ipairs(boards) do if not b[2] then done = false; break end end
                end
                log[id] = { complete = done, title = title, boards = boards }
            end
        end
    end
end

local raceBit, classBit
local function Me()
    if not raceBit then
        raceBit = RACE_BIT[select(2, UnitRace("player"))] or 0
        classBit = CLASS_BIT[select(2, UnitClass("player"))] or 0
    end
    return UnitLevel("player") or 1
end

local function Done(id) return completed[id] end

-- ¿Se puede tomar? (y si es de nivel bajo)
local function Available(id, q, level)
    if completed[id] or log[id] then return false end
    if q[3] and q[3] > level then return false end
    if q[18] then return false end -- requiere profesión
    if band and q[4] and q[4] ~= 0 and band(q[4], raceBit) == 0 then return false end
    if band and q[5] and q[5] ~= 0 and band(q[5], classBit) == 0 then return false end
    if q[14] then for _, p in ipairs(q[14]) do if not Done(p) then return false end end end
    if q[15] then
        local any = false
        for _, p in ipairs(q[15]) do if Done(p) then any = true; break end end
        if not any then return false end
    end
    if q[16] then for _, e in ipairs(q[16]) do if completed[e] or log[e] then return false end end end
    local low = q[2] and q[2] > 0 and q[2] < level - (GetQuestGreenRange and GetQuestGreenRange() or 8)
    return true, low
end

---------------------------------------------------------------------------
-- Mapa
---------------------------------------------------------------------------
local function MapKey()
    if not GetCurrentMapAreaID then return nil end
    local id = GetCurrentMapAreaID()
    if not id or id <= 0 then return nil end
    return id * 10 + (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0)
end

-- Dadores por mapa (se arma una vez por mapa)
local startersByMap = {}
local function Starters(key)
    local s = startersByMap[key]
    if s then return s end
    s = {}
    local function add(kind, id, qid)
        local e = kind == "n" and N[id] or O[id]
        local sp = e and e[kind == "n" and 5 or 2]
        local pts = sp and sp[key]
        if not pts then return end
        local k = kind .. id
        local g = s[k]
        if not g then g = { kind = kind, id = id, pts = pts, quests = {} }; s[k] = g end
        g.quests[#g.quests + 1] = qid
    end
    for qid, q in pairs(Q) do
        if q[6] then for _, id in ipairs(q[6]) do add("n", id, qid) end end
        if q[7] then for _, id in ipairs(q[7]) do add("o", id, qid) end end
    end
    startersByMap[key] = s
    return s
end

local function Name(kind, id)
    local e = kind == "n" and N[id] or O[id]
    return e and e[1] or "?"
end

local function QuestLine(qid)
    local q = Q[qid]
    if not q then return "?" end
    local lv = (q[2] and q[2] > 0) and q[2] or q[3] or "?"
    return format("|cffffd100[%s]|r %s", lv, q[1] or "?")
end

local function AddPoints(out, pts, max, make)
    local n = #pts / 2
    local step = n > max and (n / max) or 1
    local i = 1
    while i <= n do
        local j = floor(i)
        local x, y = pts[j * 2 - 1], pts[j * 2]
        if x and y then out[#out + 1] = make(x / 1000, y / 1000) end
        i = i + step
    end
end

local function Pins()
    if not Data() then return end
    local key = MapKey()
    if not key then return end
    local db = DB()
    local level = Me()
    local out = {}

    -- ! para tomar
    if db.available then
        for _, g in pairs(Starters(key)) do
            local lines, any, allLow = {}, false, true
            for _, qid in ipairs(g.quests) do
                local ok, low = Available(qid, Q[qid], level)
                if ok and (not low or db.lowLevel) then
                    any = true
                    if not low then allLow = false end
                    lines[#lines + 1] = QuestLine(qid) .. (low and " |cff999999(gris)|r" or "")
                    local t = Q[qid][20]
                    if t and #g.quests <= 3 then lines[#lines + 1] = "|cffb0b0b0" .. t .. "|r" end
                end
            end
            if any then
                local title = Name(g.kind, g.id)
                local color = allLow and { 0.6, 0.6, 0.6 } or nil
                AddPoints(out, g.pts, 3, function(x, y)
                    return { x = x, y = y, size = 18, icon = ICON_AVAIL, color = color, title = title, lines = lines,
                        hint = "Misión para tomar" }
                end)
            end
        end
    end

    -- ? entregas y puntos de objetivos de tus misiones
    for qid, st in pairs(log) do
        local q = Q[qid]
        if q then
            if st.complete then
                if db.turnIn then
                    local function ender(kind, id)
                        local e = kind == "n" and N[id] or O[id]
                        local sp = e and e[kind == "n" and 5 or 2]
                        local pts = sp and sp[key]
                        if pts then
                            AddPoints(out, pts, 3, function(x, y)
                                return { x = x, y = y, size = 18, icon = ICON_TURNIN, title = Name(kind, id),
                                    lines = { "Entregar: " .. QuestLine(qid) }, hint = "Misión completa" }
                            end)
                        end
                    end
                    if q[9] then for _, id in ipairs(q[9]) do ender("n", id) end end
                    if q[10] then for _, id in ipairs(q[10]) do ender("o", id) end end
                end
            elseif db.objectives then
                local function progress(name)
                    for _, b in ipairs(st.boards) do
                        if name and b[1]:find(name, 1, true) then return b[1], b[2] end
                    end
                end
                local function dots(kind, id, color, label)
                    local e = kind == "n" and N[id] or O[id]
                    local sp = e and e[kind == "n" and 5 or 2]
                    local pts = sp and sp[key]
                    if not pts then return end
                    local name = e[1]
                    local prog, finished = progress(label or name)
                    if finished then return end
                    local lines = { name }
                    if prog then lines[#lines + 1] = prog end
                    AddPoints(out, pts, MAX_POINTS, function(x, y)
                        return { x = x, y = y, size = 11, icon = ICON_DOT, color = color, title = st.title, lines = lines }
                    end)
                end
                if q[11] then for _, id in ipairs(q[11]) do dots("n", id, { 1, 0.25, 0.2 }) end end
                if q[12] then for _, id in ipairs(q[12]) do dots("o", id, { 0.3, 0.6, 1 }) end end
                if q[13] then
                    for _, iid in ipairs(q[13]) do
                        local it = I[iid]
                        if it then
                            local iname = it[1]
                            if it[2] then for _, id in ipairs(it[2]) do dots("n", id, { 1, 0.6, 0.1 }, iname) end end
                            if it[3] then for _, id in ipairs(it[3]) do dots("o", id, { 0.3, 0.6, 1 }, iname) end end
                        end
                    end
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function Refresh()
    if H.Map and WorldMapFrame and WorldMapFrame:IsShown() then H.Map:Refresh() end
end

function F:Create()
    if not H.Map then return end
    H.Map:Register("quests", "Misiones (para tomar, entregas y objetivos)", Pins)

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_QUERY_COMPLETE", "QUEST_LOG_UPDATE", "PLAYER_LEVEL_UP" }) do
        ev:RegisterEvent(e)
    end
    local pending
    ev:SetScript("OnEvent", function(_, e)
        if e == "PLAYER_ENTERING_WORLD" then
            if not completedReady and QueryQuestsCompleted then
                H:After(3, function() QueryQuestsCompleted() end)
            end
            ReadLog()
        elseif e == "QUEST_QUERY_COMPLETE" then
            if GetQuestsCompleted then
                local t = {}
                GetQuestsCompleted(t)
                for id in pairs(t) do completed[id] = true end
                completedReady = true
            end
            Refresh()
        else
            if pending then return end
            pending = true
            H:After(0.5, function()
                pending = false
                ReadLog()
                Refresh()
            end)
        end
    end)
    -- Misión entregada: queda como hecha sin esperar al servidor
    if GetQuestReward then
        hooksecurefunc("GetQuestReward", function()
            local id = GetQuestID and GetQuestID()
            if id and id > 0 then completed[id] = true end
        end)
    end
    -- La base se carga la primera vez que se abre el mapa
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function()
            if not Q and Data() then Refresh() end
        end)
    end
end

function F:Refresh() Refresh() end

function F:ConfigPages()
    return { { key = "quests", title = "Misiones en el mapa", section = "ui", short = "Misiones (mapa)", build = function(C, p)
        local function Set(k) return function(v) DB()[k] = v; Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Misiones en el mapa del mundo")
        y = y - 24
        C:Check(p, 0, y, "! Misiones que podés tomar", function() return DB().available end, Set("available"))
        y = y - 26
        C:Check(p, 20, y, "También las de nivel bajo (grises)", function() return DB().lowLevel end, Set("lowLevel"))
        y = y - 26
        C:Check(p, 0, y, "? Dónde entregar tus misiones completas", function() return DB().turnIn end, Set("turnIn"))
        y = y - 26
        C:Check(p, 0, y, "Puntos de los objetivos de tus misiones", function() return DB().objectives end, Set("objectives"),
            "Rojo: bichos a matar. Azul: objetos para usar o juntar. Naranja: bichos de los que cae lo que pide la misión.")
        y = y - 34
        C:Text(p, 0, y, "|cff999999Datos: ForeverHUD_Quests (de Questie-335, GPLv3, en español). " ..
            "En un servidor privado puede haber misiones que no coincidan.|r")
    end } }
end
