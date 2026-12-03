-- ForeverHUD - Combat\Threat.lua
-- Medidor de amenaza. Una barra fina justo arriba de tu vida con tu % de
-- amenaza sobre el objetivo (100% = le sacas el aggro al que lo tiene).
-- Verde, amarillo desde el 80% y rojo desde el 95%, con aviso
-- "¡Vas a sacar aggro!" y sugerencia de clase (en picaro: Amago).
-- A la derecha, el % sobre el foco. Opcional: lista del top 5 del grupo.
-- Usa la API oficial de 3.3.5a (UnitDetailedThreatSituation): el dato es exacto.

local H = ForeverHUD
local F = {}
H:RegisterFeature("threat", F)

local floor, min, max, format = math.floor, math.min, math.max, string.format
local GetTime = GetTime

H.defaults.pos.threat     = { "CENTER", "CENTER", 0, -175 }
H.defaults.pos.threatList = { "CENTER", "CENTER", 250, -220 }
H.defaults.threat = {
    enabled = true,
    height = 10,            -- alto de la barra
    width = 200,            -- ancho cuando esta separada del HUD
    detached = false,       -- separada del HUD (se mueve aparte)
    solo = false,           -- tambien sin grupo (solo siempre tenes el aggro)
    focus = true,           -- % sobre el foco a la derecha
    warn = 80,              -- amarillo desde
    high = 95,              -- rojo y aviso desde
    suggest = true,         -- sugerir como bajar la amenaza
    colLow  = { 0.30, 0.75, 0.30 },
    colWarn = { 1.00, 0.78, 0.10 },
    colHigh = { 1.00, 0.22, 0.15 },
    list = true,            -- top del grupo (solo en grupo)
    listRows = 5,
}

local function DB() return H.db.threat end
local function Alerts() return H.features.alerts end

-- Para bajar la amenaza, por clase (IDs; los nombres se leen del juego).
-- Se sugiere el primero que conozcas y tengas listo.
local DROPS = {
    ROGUE   = { 1966, 57934, 1856 },   -- Amago, Secretos del oficio, Esfumarse
    HUNTER  = { 34477, 5384 },         -- Redireccion, Fingir muerte
    MAGE    = { 66 },                  -- Invisibilidad
    PRIEST  = { 586 },                 -- Desvanecerse
    WARLOCK = { 29858 },               -- Quebrantar alma
    DRUID   = { 8998 },                -- Agazapar (gato)
    PALADIN = { 1038 },                -- Mano de salvacion
}

local function InGroup()
    return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
end

-- % de amenaza de una unidad sobre un mob, o nil si no esta en su lista
local function Read(unit, mob)
    if not UnitDetailedThreatSituation then return end
    local tanking, _, pct, _, value = UnitDetailedThreatSituation(unit, mob)
    if not pct then return end
    return pct, tanking and true or false, value or 0
end

local function Hostile(unit)
    return UnitExists(unit) and UnitCanAttack("player", unit) and not UnitIsDead(unit)
end

local function ColorFor(pct, tanking)
    local db = DB()
    if tanking or pct >= db.high then return db.colHigh end
    if pct >= db.warn then return db.colWarn end
    return db.colLow
end

local function Suggestion()
    for _, id in ipairs(DROPS[F.class] or {}) do
        local name = GetSpellInfo(id)
        if name and GetSpellInfo(name) then -- esta en tu libro de hechizos
            local start, dur = GetSpellCooldown(name)
            local onCD = start and start > 0 and dur and dur > 1.5
            if not onCD and IsUsableSpell(name) then return name end
        end
    end
end

---------------------------------------------------------------------------
-- Barra (arriba de la vida, o suelta)
---------------------------------------------------------------------------
local bar, list
local state = { armed = true }

local function Wanted()
    local db = DB()
    if not db.enabled then return false end
    if H.moveMode or F.test then return true end
    return db.solo or InGroup()
end

function F:Layout()
    local db = DB()
    local slot = H.topSlot
    local w = db.detached and db.width or H.WIDTH
    bar:SetWidth(w + 6)
    bar.width = w
    bar:SetBarHeight(db.height, max(8, min(14, floor(db.height * 0.9))))
    bar:ClearAllPoints()
    if not Wanted() then
        bar:Hide()
        slot:SetHeight(1)
        return
    end
    bar:Show()
    if db.detached then
        slot:SetHeight(1)
        H:ApplyMoverPosition("threat")
    else
        -- 1 px de separacion con la vida; los combos quedan arriba de la barra
        slot:SetHeight(db.height + 8)
        bar:SetPoint("TOP", slot, "TOP", 0, 0)
    end
end

-- Al separarla del HUD queda donde estaba (no salta)
function F:SetDetached(v)
    if v and not DB().detached then
        local cx, cy = bar:GetCenter()
        if cx and cy then H.db.pos.threat = { "CENTER", "BOTTOMLEFT", cx, cy } end
    end
    DB().detached = v
    H:ApplyAll()
end

local function Draw(pct, tanking, fpct, ftank)
    local c = ColorFor(pct, tanking)
    bar:SetColor(c[1], c[2], c[3])
    bar.bar:SetValue(min(100, pct))
    bar:SetAlpha(1)
    if tanking then
        bar.text:SetText("¡AGGRO!  " .. floor(pct + 0.5) .. "%")
    else
        bar.text:SetText(floor(pct + 0.5) .. "%")
    end
    if fpct then
        local fc = ColorFor(fpct, ftank)
        bar.rtext:SetText(format("|cff%02x%02x%02xF %d%%|r", floor(fc[1] * 255), floor(fc[2] * 255), floor(fc[3] * 255), floor(fpct + 0.5)))
    else
        bar.rtext:SetText("")
    end
end

local function DrawEmpty()
    bar.bar:SetValue(0)
    bar.text:SetText("")
    bar.rtext:SetText("")
    bar:SetAlpha(0.35)
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
local function CheckAlerts(pct, tanking, guid, group)
    local db = DB()
    local a = Alerts()
    if guid ~= state.guid then
        -- Objetivo nuevo: no avisa por lo que ya pasaba con el anterior
        state.guid = guid
        state.armed = pct < db.high
        state.tanking = tanking
        return
    end
    if not tanking and pct >= db.high then
        if state.armed then
            state.armed = false
            if a then
                local tip = db.suggest and Suggestion()
                a:Fire("threat", "¡Vas a sacar aggro!" .. (tip and ("  Usá " .. tip) or ""))
            end
        end
    elseif pct < db.warn then
        state.armed = true
    end
    if tanking and not state.tanking and group and a then
        a:Fire("aggro", "¡Sacaste aggro!")
    end
    state.tanking = tanking
end

---------------------------------------------------------------------------
-- Lista del grupo (top 5 sobre tu objetivo)
---------------------------------------------------------------------------
local LIST_W, ROW_H = 180, 15
local units = {}

local function GroupUnits()
    wipe(units)
    local nr = GetNumRaidMembers()
    if nr > 0 then
        for i = 1, nr do
            units[#units + 1] = "raid" .. i
            units[#units + 1] = "raidpet" .. i
        end
    else
        units[#units + 1] = "player"
        units[#units + 1] = "pet"
        for i = 1, GetNumPartyMembers() do
            units[#units + 1] = "party" .. i
            units[#units + 1] = "partypet" .. i
        end
    end
    return units
end

local function BuildList()
    list = H:Panel(H.frame, LIST_W + 10, 40)
    list:SetFrameStrata("LOW")
    list.title = list:CreateFontString(nil, "OVERLAY")
    list.title:SetFont(H.FONT, 10, "OUTLINE")
    list.title:SetPoint("TOPLEFT", list, "TOPLEFT", 7, -6)
    list.title:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
    list.title:SetText("Amenaza")
    list.rows = {}
    list:Hide()
end

local function ListRow(i)
    local r = list.rows[i]
    if r then return r end
    r = CreateFrame("StatusBar", nil, list)
    r:SetStatusBarTexture(H.BAR_TEX)
    r:SetMinMaxValues(0, 100)
    r:SetWidth(LIST_W)
    r:SetHeight(ROW_H - 2)
    r:SetPoint("TOPLEFT", list, "TOPLEFT", 5, -20 - (i - 1) * ROW_H)
    local bg = r:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(r)
    bg:SetTexture(H.FLAT)
    bg:SetVertexColor(0, 0, 0, 0.4)
    r.name = r:CreateFontString(nil, "OVERLAY")
    r.name:SetFont(H.FONT, 10, "OUTLINE")
    r.name:SetPoint("LEFT", r, "LEFT", 3, 0)
    r.name:SetWidth(LIST_W - 50)
    r.name:SetJustifyH("LEFT")
    r.pct = r:CreateFontString(nil, "OVERLAY")
    r.pct:SetFont(H.FONT, 10, "OUTLINE")
    r.pct:SetPoint("RIGHT", r, "RIGHT", -3, 0)
    list.rows[i] = r
    return r
end

local function ShowList(entries)
    local n = min(#entries, DB().listRows)
    if n == 0 then list:Hide(); return end
    for i = 1, n do
        local e, r = entries[i], ListRow(i)
        local cc = e.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.class]
        if cc then r:SetStatusBarColor(cc.r * 0.7, cc.g * 0.7, cc.b * 0.7, 0.9)
        else r:SetStatusBarColor(0.45, 0.45, 0.45, 0.9) end
        r:SetValue(min(100, e.pct))
        r.name:SetText((e.tanking and "|cffff4040> |r" or "") .. (e.name or "?"))
        if e.me then r.name:SetTextColor(1, 0.85, 0.3) else r.name:SetTextColor(1, 1, 1) end
        r.pct:SetText(e.tanking and "aggro" or (floor(e.pct + 0.5) .. "%"))
        r:Show()
    end
    for i = n + 1, #list.rows do list.rows[i]:Hide() end
    list:SetHeight(24 + n * ROW_H)
    list:Show()
end

local entries = {}
local function UpdateList()
    local db = DB()
    if not db.enabled or not db.list or F.test or H.moveMode then return end
    if not InGroup() or not Hostile("target") then list:Hide(); return end
    wipe(entries)
    for _, u in ipairs(GroupUnits()) do
        if UnitExists(u) then
            local pct, tanking, value = Read(u, "target")
            if pct and (value > 0 or tanking) then
                local _, class = UnitClass(u)
                entries[#entries + 1] = { name = UnitName(u), pct = pct, tanking = tanking, value = value,
                    class = UnitIsPlayer(u) and class or nil, me = UnitIsUnit(u, "player") }
            end
        end
    end
    table.sort(entries, function(a, b)
        if a.tanking ~= b.tanking then return a.tanking end
        return a.value > b.value
    end)
    ShowList(entries)
end

---------------------------------------------------------------------------
-- Actualizacion
---------------------------------------------------------------------------
local function Update(now)
    if not bar or not bar:IsShown() then
        if list then list:Hide() end
        return
    end
    local db = DB()

    -- Prueba: la amenaza sube de 0 a 110% en 4 segundos
    if F.test then
        local t = now - F.test
        if t > 6 then
            F.test = nil
            state.guid = nil
            list:Hide()
            F:Layout()
        else
            local pct = min(110, t / 4 * 110)
            local tanking = pct >= 100
            Draw(pct, tanking, db.focus and 40 or nil, false)
            CheckAlerts(pct, tanking, "test", true)
            if db.list then
                ShowList({
                    { name = UnitName("player"), pct = pct, tanking = tanking, me = true, class = F.class },
                    { name = "Tanque", pct = tanking and 90 or 100, tanking = not tanking, class = "WARRIOR" },
                    { name = "Mago", pct = 62, class = "MAGE" },
                    { name = "Cazador", pct = 48, class = "HUNTER" },
                    { name = "Sacerdote", pct = 21, class = "PRIEST" },
                })
            end
            return
        end
    end
    if H.moveMode then return end

    local pct, tanking
    if Hostile("target") then pct, tanking = Read("player", "target") end
    local fpct, ftank
    if db.focus and Hostile("focus") and not UnitIsUnit("focus", "target") then
        fpct, ftank = Read("player", "focus")
    end
    if pct then
        Draw(pct, tanking, fpct, ftank)
        CheckAlerts(pct, tanking, UnitGUID("target"), InGroup())
    elseif fpct then
        -- Sin amenaza sobre el objetivo, pero si sobre el foco
        Draw(0, false, fpct, ftank)
        bar.text:SetText("")
    else
        DrawEmpty()
        state.guid = nil
    end
    UpdateList()
end

---------------------------------------------------------------------------
-- Modo mover, prueba y construccion
---------------------------------------------------------------------------
function F:OnMoveMode(on)
    if not bar then return end
    self:Layout()
    if on and bar:IsShown() then
        Draw(72, false, DB().focus and 35 or nil, false)
        if DB().list then
            ShowList({
                { name = UnitName("player"), pct = 72, me = true, class = F.class },
                { name = "Tanque", pct = 100, tanking = true, class = "WARRIOR" },
                { name = "Mago", pct = 55, class = "MAGE" },
            })
        end
    else
        list:Hide()
        Update(GetTime())
    end
end

function F:Test()
    if not DB().enabled then
        H:Print("el medidor de amenaza está apagado (página Amenaza).")
        return
    end
    self.test = GetTime()
    state.guid = nil
    self:Layout()
end

function F:Create()
    local _, class = UnitClass("player")
    self.class = class

    bar = H:Bar(H.frame, H.WIDTH, DB().height, 0.3, 0.75, 0.3, 8)
    bar.bar:SetMinMaxValues(0, 100)
    bar.rtext:SetJustifyH("RIGHT")
    H:RegisterMover("threat", "Amenaza", bar,
        function() return DB().enabled and DB().detached end, { scaled = true })

    BuildList()
    H:RegisterMover("threatList", "Lista de amenaza", list,
        function() return DB().enabled and DB().list end, { scaled = true })

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function() F:Layout() end)

    local acc = 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.15 then return end
        acc = 0
        Update(GetTime())
    end)

    H.commands["amenaza"] = function() F:Test() end
    H.commands["threat"] = H.commands["amenaza"]
    H.commandHelp[#H.commandHelp + 1] = "  /fhud amenaza        - prueba del medidor de amenaza (sube hasta sacar aggro)"
end

function F:Refresh()
    if not bar then return end
    self:Layout()
    if not DB().list and list then list:Hide() end
    H:ApplyMoverPosition("threatList")
    if H.moveMode then self:OnMoveMode(true) else Update(GetTime()) end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local function SoundButton(C, p, x, y, key)
    local sounds = H.ALERT_SOUNDS or { { key = "none", text = "Sin sonido" } }
    local function Cur()
        local k = H.AlertSoundFor and H.AlertSoundFor(key) or "none"
        for i, s in ipairs(sounds) do
            if s.key == k then return s, i end
        end
        return sounds[1], 1
    end
    local b = C:Button(p, x, y, 150, "", function() end,
        "Clic: siguiente sonido (y lo escuchás). Clic derecho: el anterior. Es el mismo de la página Alertas.")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.Refresh = function(self) self:SetText("Sonido: " .. Cur().text) end
    b:SetScript("OnClick", function(self, button)
        local _, cur = Cur()
        local n = #sounds
        cur = (button == "RightButton") and ((cur - 2) % n + 1) or (cur % n + 1)
        H.db.alerts.sounds[key] = sounds[cur].key
        if H.PlayAlertSound then H.PlayAlertSound(sounds[cur].key) end
        self:Refresh()
    end)
    p.widgets[#p.widgets + 1] = b
    return b
end

local function Apply() H:ApplyAll() end
local function Pct(v) return floor(v + 0.5) .. "%" end

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Medidor de amenaza")
    y = y - 24
    C:Check(p, 0, y, "Activar", function() return db().enabled end, function(v) db().enabled = v; Apply() end)
    C:Check(p, 110, y, "También sin grupo", function() return db().solo end,
        function(v) db().solo = v; Apply() end,
        "Solo siempre tenés el aggro, así que por defecto la barra aparece únicamente en grupo o banda.")
    C:Button(p, 320, y, 110, "Probar", function() F:Test() end,
        "La amenaza sube de 0 a 110% en 4 segundos: se ven los colores y el aviso. También: /fhud amenaza.")
    y = y - 26
    C:Check(p, 0, y, "Separada del HUD (se mueve aparte en el modo mover)",
        function() return db().detached end, function(v) F:SetDetached(v) end,
        "Pegada al HUD queda justo arriba de tu vida, con los combos arriba de ella.")
    y = y - 26
    C:Check(p, 0, y, "Mostrar el % sobre el foco a la derecha (F 45%)",
        function() return db().focus end, function(v) db().focus = v end)
    y = y - 30
    C:Slider(p, 0, y, "Alto", 6, 20, 1,
        function() return db().height end, function(v) db().height = v; Apply() end, nil, 130)
    C:Slider(p, 155, y, "Ancho (separada)", 120, 320, 10,
        function() return db().width end, function(v) db().width = v; Apply() end, nil, 130)
    y = y - 52

    C:Header(p, 0, y, "Colores y avisos")
    y = y - 30
    C:Slider(p, 0, y, "Amarillo desde", 50, 95, 5,
        function() return db().warn end,
        function(v) db().warn = v; if db().high < v then db().high = v end end, Pct, 130)
    C:Slider(p, 155, y, "Rojo y aviso desde", 70, 100, 5,
        function() return db().high end,
        function(v) db().high = v; if db().warn > v then db().warn = v end end, Pct, 130)
    y = y - 52
    C:Color(p, 0, y, "Bajo", function() return db().colLow end, function(c) db().colLow = c end)
    C:Color(p, 110, y, "Amarillo", function() return db().colWarn end, function(c) db().colWarn = c end)
    C:Color(p, 230, y, "Rojo / aggro", function() return db().colHigh end, function(c) db().colHigh = c end)
    y = y - 32
    local function AlertCheck(key, label, tip)
        C:Check(p, 0, y, label,
            function() return not H.db.alerts.off[key] end,
            function(v) H.db.alerts.off[key] = (not v) or nil end, tip)
        SoundButton(C, p, 300, y - 1, key)
        y = y - 24
    end
    AlertCheck("threat", "Aviso: ¡Vas a sacar aggro!",
        "Texto grande y sonido al llegar al rojo, una vez. Vuelve a avisar cuando bajás del amarillo.")
    AlertCheck("aggro", "Aviso: ¡Sacaste aggro! (en grupo)")
    local drops = DROPS[self.class]
    if drops then
        local names = {}
        for _, id in ipairs(drops) do names[#names + 1] = GetSpellInfo(id) end
        C:Check(p, 0, y, "Sugerir cómo bajarla: " .. table.concat(names, ", "),
            function() return db().suggest end, function(v) db().suggest = v end,
            "En el aviso, el primero de estos que conozcas y tengas listo.")
        y = y - 24
    end
    C:Text(p, 0, y - 2, "|cff999999Los avisos usan el tamaño y el destello de la página Alertas (y se apagan si apagás las alertas).|r")
    y = y - 26

    C:Header(p, 0, y, "Lista del grupo")
    y = y - 24
    C:Check(p, 0, y, "Mostrar el top del grupo sobre tu objetivo",
        function() return db().list end, function(v) db().list = v; Apply() end,
        "Solo en grupo o banda. En dorado vos; » marca quién tiene el aggro. Se ubica con el modo mover.")
    C:Slider(p, 300, y + 4, "Filas", 3, 10, 1,
        function() return db().listRows end, function(v) db().listRows = v end, nil, 120)
end

function F:ConfigPages()
    return { { key = "threat", title = "Amenaza", build = function(C, p) F:BuildPage(C, p) end } }
end
