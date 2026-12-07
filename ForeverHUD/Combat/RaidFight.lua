-- ForeverHUD - Combat\RaidFight.lua
-- Etapa 8b, paso 8b.4: ventana de pelea con la vida de los jefes, el mana de
-- los sanadores y la lista de amenaza del jefe (para tanques).
-- El chequeo antes del pull (frascos, comida, buffs, ready check) se saco por
-- pedido del usuario (07/12).

local H = ForeverHUD
local F = {}
H:RegisterFeature("raidfight", F)

local floor, format, max, min = math.floor, string.format, math.max, math.min

H.defaults.pos.raidfight = { "TOPRIGHT", "TOPRIGHT", -230, -200 }
H.defaults.raidfight = {
    enabled = true,
    party = false,        -- tambien en grupo de 5
    bossHP = true,
    healMana = "always",  -- always | healer (si sos sanador) | never
    bossThreat = "tank",  -- always | tank (si sos tanque) | never
    scale = 1,
}

local function DB() return H.db.raidfight end

local function ClassRGB(class)
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.7, 0.7, 0.7
end

local function Units()
    local t = {}
    if GetNumRaidMembers() > 0 then
        for i = 1, GetNumRaidMembers() do t[#t + 1] = "raid" .. i end
    else
        t[1] = "player"
        for i = 1, GetNumPartyMembers() do t[#t + 1] = "party" .. i end
    end
    return t
end

local function InGroup()
    if GetNumRaidMembers() > 0 then return "raid" end
    if GetNumPartyMembers() > 0 then return "party" end
end

local function Role(unit)
    return H.RaidFrames and H.RaidFrames.Role and H.RaidFrames.Role(unit)
end


---------------------------------------------------------------------------
-- Ventana de pelea: jefes, mana de los sanadores, amenaza del jefe
---------------------------------------------------------------------------
local fight, fRows = nil, {}
local FROW = 15
local testFight
local fightHideAt

local function FRow(i)
    local r = CreateFrame("Frame", nil, fight)
    r:SetHeight(FROW - 1)
    r.bar = CreateFrame("StatusBar", nil, r)
    r.bar:SetAllPoints(r)
    r.bar:SetStatusBarTexture(H.BAR_TEX)
    r.bar:SetMinMaxValues(0, 1)
    r.bg = r.bar:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints(r.bar)
    r.bg:SetTexture(H.BAR_TEX)
    r.bg:SetVertexColor(0.08, 0.08, 0.1, 0.9)
    r.left = r.bar:CreateFontString(nil, "OVERLAY")
    r.left:SetFont(H.FONT, 10, "OUTLINE")
    r.left:SetPoint("LEFT", r.bar, "LEFT", 4, 0)
    r.left:SetJustifyH("LEFT")
    r.right = r.bar:CreateFontString(nil, "OVERLAY")
    r.right:SetFont(H.FONT, 10, "OUTLINE")
    r.right:SetPoint("RIGHT", r.bar, "RIGHT", -4, 0)
    r.right:SetJustifyH("RIGHT")
    r.head = r:CreateFontString(nil, "OVERLAY")
    r.head:SetFont(H.FONT, 10, "OUTLINE")
    r.head:SetPoint("LEFT", r, "LEFT", 2, 0)
    r.head:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
    fRows[i] = r
    return r
end

local function Bosses()
    local t = {}
    for i = 1, 4 do
        local u = "boss" .. i
        if UnitExists(u) and not UnitIsDead(u) then t[#t + 1] = u end
    end
    -- Sin marcos de jefe: tu objetivo, si es un jefe
    if #t == 0 and UnitExists("target") and UnitCanAttack("player", "target") and
        (UnitClassification("target") == "worldboss" or UnitLevel("target") == -1) and not UnitIsDead("target") then
        t[1] = "target"
    end
    return t
end

local function WantPart(mode, role)
    if mode == "always" then return true end
    if mode == "never" then return false end
    local my = H.RaidFrames and H.RaidFrames.MyRole and H.RaidFrames.MyRole()
    return my == role
end

-- Lineas: { head = texto } | { left, right, value, max, r, g, b }
local lines = {}
local function CollectFight()
    wipe(lines)
    if testFight then
        for _, l in ipairs(testFight) do lines[#lines + 1] = l end
        return
    end
    local db = DB()
    local bosses = Bosses()
    if db.bossHP and #bosses > 0 then
        lines[#lines + 1] = { head = "Jefes" }
        for _, u in ipairs(bosses) do
            local hp, mx = UnitHealth(u), max(1, UnitHealthMax(u))
            lines[#lines + 1] = { left = UnitName(u) or "?", right = floor(hp / mx * 100 + 0.5) .. "%",
                value = hp, max = mx, r = 0.75, g = 0.15, b = 0.1 }
        end
    end
    if WantPart(db.healMana, "HEALER") then
        local heals = {}
        for _, u in ipairs(Units()) do
            if UnitExists(u) and Role(u) == "HEALER" and UnitPowerType(u) == 0 then
                local mp, mx = UnitPower(u), max(1, UnitPowerMax(u))
                heals[#heals + 1] = { u = u, pct = mp / mx }
            end
        end
        if #heals > 0 then
            table.sort(heals, function(a, b) return a.pct < b.pct end)
            lines[#lines + 1] = { head = "Maná de los sanadores" }
            for _, h in ipairs(heals) do
                local _, class = UnitClass(h.u)
                local r, g, b = ClassRGB(class)
                local dead = UnitIsDeadOrGhost(h.u)
                lines[#lines + 1] = { left = UnitName(h.u) or "?",
                    right = dead and "|cff999999muerto|r" or (floor(h.pct * 100 + 0.5) .. "%"),
                    value = dead and 0 or h.pct, max = 1, r = 0.2, g = 0.4, b = 1, nr = r, ng = g, nb = b }
            end
        end
    end
    if WantPart(db.bossThreat, "TANK") and #bosses > 0 and UnitDetailedThreatSituation then
        local boss = bosses[1]
        local list = {}
        for _, u in ipairs(Units()) do
            if UnitExists(u) then
                local tanking, _, pct = UnitDetailedThreatSituation(u, boss)
                if pct and pct > 0 then list[#list + 1] = { u = u, pct = pct, tank = tanking } end
            end
        end
        if #list > 0 then
            table.sort(list, function(a, b) return a.pct > b.pct end)
            lines[#lines + 1] = { head = "Amenaza: " .. (UnitName(boss) or "jefe") }
            for i = 1, min(5, #list) do
                local e = list[i]
                local _, class = UnitClass(e.u)
                local r, g, b = ClassRGB(class)
                lines[#lines + 1] = { left = (e.tank and "> " or "") .. (UnitName(e.u) or "?"),
                    right = floor(e.pct + 0.5) .. "%", value = min(100, e.pct), max = 100,
                    r = r * 0.6, g = g * 0.6, b = b * 0.6, nr = r, ng = g, nb = b }
            end
        end
    end
end

local function DrawFight()
    if not fight or not fight:IsShown() then return end
    CollectFight()
    local y = -6
    for i, l in ipairs(lines) do
        local r = fRows[i] or FRow(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", fight, "TOPLEFT", 6, y)
        r:SetPoint("TOPRIGHT", fight, "TOPRIGHT", -6, y)
        if l.head then
            r.bar:Hide()
            r.head:SetText(l.head)
            r.head:Show()
            y = y - FROW
        else
            r.head:Hide()
            r.bar:Show()
            r.bar:SetMinMaxValues(0, l.max)
            r.bar:SetValue(l.value)
            r.bar:SetStatusBarColor(l.r, l.g, l.b)
            r.left:SetText(l.left)
            r.left:SetTextColor(l.nr or 1, l.ng or 1, l.nb or 1)
            r.right:SetText(l.right)
            y = y - FROW
        end
        r:Show()
    end
    for i = #lines + 1, #fRows do fRows[i]:Hide() end
    fight:SetHeight(max(20, -y + 6))
    if #lines == 0 then fight:SetAlpha(0) else fight:SetAlpha(1) end
end

local function FightWanted()
    local db = DB()
    if not db.enabled then return false end
    if testFight then return true end
    local g = InGroup()
    if not g or (g == "party" and not db.party) then return false end
    return true
end

local function BuildFight()
    fight = H:Panel(UIParent, 200, 60, 10)
    fight:SetFrameStrata("MEDIUM")
    local acc = 0
    fight:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.3 then return end
        acc = 0
        if fightHideAt and GetTime() > fightHideAt and not testFight then
            fightHideAt = nil
            fight:Hide()
            return
        end
        DrawFight()
    end)
    H:RegisterMover("raidfight", "Pelea (jefes, maná, amenaza)", fight, function() return DB().enabled end)
    fight:Hide()
end


---------------------------------------------------------------------------
-- Prueba
---------------------------------------------------------------------------
local function TestData()
    testFight = {
        { head = "Jefes" },
        { left = "Señor Tuétano", right = "64%", value = 0.64, max = 1, r = 0.75, g = 0.15, b = 0.1 },
        { head = "Maná de los sanadores" },
        { left = "Velen", right = "31%", value = 0.31, max = 1, r = 0.2, g = 0.4, b = 1, nr = 1, ng = 1, nb = 1 },
        { left = "Malfurion", right = "58%", value = 0.58, max = 1, r = 0.2, g = 0.4, b = 1, nr = 1, ng = 0.49, nb = 0.04 },
        { left = "Tirion", right = "82%", value = 0.82, max = 1, r = 0.2, g = 0.4, b = 1, nr = 0.96, ng = 0.55, nb = 0.73 },
        { head = "Amenaza: Señor Tuétano" },
        { left = "> Saurfang", right = "100%", value = 100, max = 100, r = 0.47, g = 0.37, b = 0.26, nr = 0.78, ng = 0.61, nb = 0.43 },
        { left = "Darion", right = "87%", value = 87, max = 100, r = 0.46, g = 0.07, b = 0.14, nr = 0.77, ng = 0.12, nb = 0.23 },
        { left = "Valeera", right = "61%", value = 61, max = 100, r = 0.6, g = 0.58, b = 0.25, nr = 1, ng = 0.96, nb = 0.41 },
    }
end


function F:Test(on)
    if on == nil then on = not testFight end
    if on then
        TestData()
        fight:Show()
        DrawFight()
    else
        testFight = nil
        fight:Hide()
    end
end

---------------------------------------------------------------------------
-- Crear y eventos
---------------------------------------------------------------------------
function F:Create()
    BuildFight()
    F:Refresh()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if fight:IsShown() and not testFight then fightHideAt = GetTime() + 5 end
        elseif FightWanted() then
            fightHideAt = nil
            fight:Show()
            DrawFight()
        end
    end)
    H.commands["pelea"] = function(arg)
        if arg == "prueba" or arg == "test" then
            F:Test()
            H:Print(testFight and "ventana de pelea de prueba. |cff999999/fhud pelea prueba|r otra vez la saca." or
                "prueba cerrada.")
        else
            local db = DB()
            db.enabled = not db.enabled
            F:Refresh()
            H:Print("ventana de pelea " .. (db.enabled and "|cff40ff40activada|r" or "|cffff4040desactivada|r"))
        end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud pelea          - ventana de pelea: jefes, maná de sanadores, amenaza (prueba: datos de prueba)"
end

function F:Refresh()
    if not fight then return end
    local db = DB()
    fight:SetScale(db.scale)
    if not db.enabled and not testFight then fight:Hide() end
    DrawFight()
end

function F:OnMoveMode(on)
    if on and not testFight and DB().enabled then
        F.moverTest = true
        F:Test(true)
    elseif not on and F.moverTest then
        F.moverTest = nil
        F:Test(false)
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "raidfight", title = "Banda: pelea", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Ventana de pelea")
        y = y - 24
        C:Check(p, 0, y, "Mostrar en combate", function() return db().enabled end, Set("enabled"),
            "Aparece al entrar en combate en banda y se va 5 s después de salir. Se ubica con el modo mover.")
        C:Check(p, 280, y, "También en grupo (5)", function() return db().party end, Set("party"))
        y = y - 24
        C:Check(p, 0, y, "Vida de los jefes", function() return db().bossHP end, Set("bossHP"),
            "De los marcos de jefe del juego (boss1 a boss4) o, si no hay, de tu objetivo si es un jefe.")
        C:Button(p, 280, y, 120, "Prueba", function() F:Test() end, "Muestra la ventana con datos de prueba " ..
            "(otro clic la saca). También: /fhud pelea prueba.")
        y = y - 34
        C:Dropdown(p, 20, y, "Maná de los sanadores", 150, {
            { text = "Siempre", value = "always" }, { text = "Si sos sanador", value = "healer" },
            { text = "Nunca", value = "never" },
        }, function() return db().healMana end, Set("healMana"))
        C:Dropdown(p, 280, y, "Amenaza del jefe", 150, {
            { text = "Siempre", value = "always" }, { text = "Si sos tanque", value = "tank" },
            { text = "Nunca", value = "never" },
        }, function() return db().bossThreat end, Set("bossThreat"))
        y = y - 50
        C:Slider(p, 0, y, "Escala", 0.6, 1.6, 0.05, function() return db().scale end, Set("scale"),
            function(v) return floor(v * 100 + 0.5) .. "%" end, 160)
        y = y - 44
        C:Text(p, 0, y, "|cff999999El rol (sanador o tanque) sale del buscador de mazmorras, del tanque principal " ..
            "de la banda o de la spec que ForeverHUD conoce de cada uno. La amenaza es la del juego (exacta).|r")
    end } }
end
