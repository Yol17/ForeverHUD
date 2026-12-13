-- ForeverHUD - UI\Nameplates.lua
-- Nameplates con el estilo dorado (etapa 9, paso 9.1).
-- Reskin de las placas de Blizzard: siguen siendo las mismas (clic para
-- apuntar, mostrar con V / Shift+V / Ctrl+V), solo cambia el aspecto.
--   - Barra de vida fina con panel y borde dorado, vida en número y/o %.
--   - Nombre y nivel arriba ("+" si es élite, calavera si es jefe).
--   - Combos encima de tu objetivo.
--   - Borde por amenaza: rojo si el mob te pega a vos, naranja si estás por
--     sacarle el aggro (modo tanque: al revés, rojo si lo perdiste).
--   - Barra de casteo chica con ícono y nombre del hechizo; gris con candado
--     si no se puede interrumpir.
--
-- En 3.3.5a las placas no tienen unidad ("nameplate1" no existe): son hijos
-- sin nombre de WorldFrame. Se reconocen por su textura de borde y se leen sus
-- partes (barra de vida, casteo, nombre, nivel, brillo de amenaza).

local H = ForeverHUD
local F = {}
H:RegisterFeature("nameplates", F)

local floor, format, max, select = math.floor, string.format, math.max, select

H.defaults.nameplates = {
    enabled = true,
    width = 110,
    height = 10,
    text = "both",        -- both | value | pct | none
    nameSize = 9,
    level = true,
    combos = true,
    threat = true,
    tank = false,         -- modo tanque: rojo si NO tenés el aggro
    cast = true,
    castHeight = 8,
    targetGlow = true,    -- borde más claro en tu objetivo
}

local function DB() return H.db.nameplates end

local BORDER_TEX = "Interface\\Tooltips\\Nameplate-Border"
local plates = {}         -- placa -> datos
local active = false      -- se aplicó el estilo en esta sesión
local lastChildren = 0

local Short = H.Short

---------------------------------------------------------------------------
-- Reconocer placas
---------------------------------------------------------------------------
local function IsPlate(f)
    if f:GetName() then return false end
    local r = select(2, f:GetRegions())
    return r and r.GetObjectType and r:GetObjectType() == "Texture" and r:GetTexture() == BORDER_TEX
end

local function Hide(tex)
    if not tex then return end
    tex:SetTexture(nil)
    tex:SetAlpha(0)
end

---------------------------------------------------------------------------
-- Textos y colores
---------------------------------------------------------------------------
local function HealthText(p)
    local hb = p.health
    local mode = DB().text
    if mode == "none" then p.hpText:SetText(""); return end
    local cur = hb:GetValue() or 0
    local _, mx = hb:GetMinMaxValues()
    mx = mx or 0
    if mx <= 0 then p.hpText:SetText(""); return end
    local pct = floor(cur / mx * 100 + 0.5)
    -- Si el juego da la vida en %, no tiene sentido mostrar "valor"
    if mx == 100 or mode == "pct" then
        p.hpText:SetText(pct .. "%")
    elseif mode == "value" then
        p.hpText:SetText(Short(cur))
    else
        p.hpText:SetText(cur >= mx and Short(cur) or format("%s  %d%%", Short(cur), pct))
    end
end

local function IsTarget(p)
    if not UnitExists("target") then return false end
    if p.frame:GetAlpha() < 0.99 then return false end
    local n = p.name:GetText()
    return n ~= nil and n == UnitName("target")
end

-- 0 nada, 1 amenaza alta (sin aggro), 2 aggro inseguro, 3 aggro seguro
local function ThreatStatus(p, isTarget)
    if isTarget and UnitThreatSituation then
        local s = UnitThreatSituation("player", "target")
        if s then return s end
        return 0
    end
    local g = p.glow
    if not g or not g:IsShown() then return 0 end
    local _, gg = g:GetVertexColor()
    if gg < 0.2 then return 3 elseif gg < 0.8 then return 2 end
    return 1
end

local function BorderColor(p, isTarget)
    local db = DB()
    if db.threat then
        local s = ThreatStatus(p, isTarget)
        if db.tank then
            if s == 1 then return 1, 0.15, 0.1 end           -- lo perdiste
            if s == 2 then return 1, 0.55, 0.1 end           -- te lo están sacando
        else
            if s >= 2 then return 1, 0.15, 0.1 end           -- te pega a vos
            if s == 1 then return 1, 0.55, 0.1 end           -- estás por sacarlo
        end
    end
    local c = H.GOLD
    if isTarget and db.targetGlow then return 1, 0.95, 0.7 end
    return c[1] * 0.75, c[2] * 0.75, c[3] * 0.75
end

---------------------------------------------------------------------------
-- Diseño de cada placa
---------------------------------------------------------------------------
local function Layout(p)
    local db = DB()
    local f, hb = p.frame, p.health
    hb:ClearAllPoints()
    hb:SetPoint("CENTER", f, "CENTER", 0, 2)
    hb:SetWidth(db.width)
    hb:SetHeight(db.height)
    hb:SetStatusBarTexture(H.BAR_TEX)

    p.hpText:SetFont(H.FONT, max(7, db.height - 1), "OUTLINE")

    p.name:ClearAllPoints()
    p.name:SetPoint("BOTTOMLEFT", hb, "TOPLEFT", 0, 3)
    p.name:SetPoint("BOTTOMRIGHT", hb, "TOPRIGHT", -18, 3)
    p.name:SetJustifyH("LEFT")
    p.name:SetFont(H.FONT, db.nameSize, "OUTLINE")
    p.name:SetShadowOffset(0, 0)

    p.level:ClearAllPoints()
    p.level:SetPoint("BOTTOMRIGHT", hb, "TOPRIGHT", 0, 3)
    p.level:SetFont(H.FONT, db.nameSize, "OUTLINE")
    p.level:SetShadowOffset(0, 0)
    p.level:SetJustifyH("RIGHT")

    if p.boss then
        p.boss:ClearAllPoints()
        p.boss:SetPoint("BOTTOMRIGHT", hb, "TOPRIGHT", 2, 1)
        p.boss:SetWidth(db.nameSize + 5)
        p.boss:SetHeight(db.nameSize + 5)
    end
    if p.raid then
        p.raid:ClearAllPoints()
        p.raid:SetPoint("RIGHT", hb, "LEFT", -5, 0)
        p.raid:SetWidth(18)
        p.raid:SetHeight(18)
    end
    if p.highlight then
        p.highlight:SetTexture(H.FLAT)
        p.highlight:SetVertexColor(1, 1, 1, 0.18)
        p.highlight:ClearAllPoints()
        p.highlight:SetAllPoints(hb)
    end

    -- Combos
    local size = max(5, floor(db.height * 0.7))
    for i, pip in ipairs(p.pips) do
        pip:SetWidth(size)
        pip:SetHeight(size)
        pip:ClearAllPoints()
        pip:SetPoint("LEFT", p.pipBox, "LEFT", (i - 1) * (size + 2), 0)
    end
    p.pipBox:ClearAllPoints()
    p.pipBox:SetPoint("BOTTOM", hb, "TOP", 0, db.nameSize + 7)
    p.pipBox:SetWidth(5 * size + 8)
    p.pipBox:SetHeight(size)

    p.layoutW, p.layoutH = db.width, db.height
end

local function LayoutCast(p)
    local db, cb, hb = DB(), p.cast, p.health
    if not cb then return end
    p.castBusy = true
    cb:ClearAllPoints()
    cb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", db.castHeight + 3, -5)
    cb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -5)
    cb:SetHeight(db.castHeight)
    cb:SetStatusBarTexture(H.BAR_TEX)
    if p.icon then
        p.icon:ClearAllPoints()
        p.icon:SetPoint("TOPRIGHT", cb, "TOPLEFT", -3, 0)
        p.icon:SetWidth(db.castHeight)
        p.icon:SetHeight(db.castHeight)
        p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    p.castText:SetFont(H.FONT, max(7, db.castHeight), "OUTLINE")
    p.castBusy = nil
end

local function UpdateCast(p, isTarget)
    local cb = p.cast
    if not cb or not cb:IsShown() then return end
    if not DB().cast then
        cb:SetAlpha(0)
        if p.icon then p.icon:SetAlpha(0) end
        return
    end
    cb:SetAlpha(1)
    if p.icon then p.icon:SetAlpha(1) end
    local locked = p.shield and p.shield:IsShown()
    if locked then
        cb:SetStatusBarColor(0.55, 0.55, 0.6)
        p.castBg:SetBackdropBorderColor(0.6, 0.6, 0.65, 1)
    else
        cb:SetStatusBarColor(1, 0.7, 0.1)
        local c = H.GOLD
        p.castBg:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
    local name
    if isTarget then
        name = UnitCastingInfo("target") or UnitChannelInfo("target")
    elseif UnitExists("focus") and p.name:GetText() == UnitName("focus") then
        name = UnitCastingInfo("focus") or UnitChannelInfo("focus")
    end
    p.castText:SetText(name and ((locked and "|cffaaaaaa" or "") .. name) or "")
end

local function UpdateCombos(p, isTarget)
    local n = 0
    if isTarget and DB().combos then n = GetComboPoints("player", "target") or 0 end
    if n == 0 then p.pipBox:Hide(); return end
    local rg = H.db.rogue or {}
    local c = (n >= 5 and rg.combo5Color) or rg.comboColor or { 1, 0.8, 0.15 }
    for i, pip in ipairs(p.pips) do
        if i <= n then
            pip.fill:SetVertexColor(c[1], c[2], c[3], 1)
            pip:SetBackdropBorderColor(0, 0, 0, 1)
            pip:Show()
        else
            pip:Hide()
        end
    end
    p.pipBox:Show()
end

local function UpdatePlate(p)
    if not p.frame:IsShown() then return end
    local db = DB()
    if p.layoutW ~= db.width or p.layoutH ~= db.height then Layout(p) end
    local isT = IsTarget(p)
    local r, g, b = BorderColor(p, isT)
    p.bg:SetBackdropBorderColor(r, g, b, 1)
    -- Élite: el dragón se oculta y queda un "+" en el nivel
    local lvl = p.level:GetText()
    if lvl and p.elite and p.elite:IsShown() and not lvl:find("+", 1, true) then p.level:SetText(lvl .. "+") end
    if db.level then p.level:SetAlpha(1) else p.level:SetAlpha(0) end
    UpdateCombos(p, isT)
    UpdateCast(p, isT)
    -- Sirve para una misión tuya (v1.37.0): su color y su número, a la derecha
    local q = H.QuestPlateMark and H.QuestPlateMark(p.name:GetText())
    if q then
        if not p.quest then
            p.quest = CreateFrame("Frame", nil, p.health)
            p.quest:SetWidth(15)
            p.quest:SetHeight(15)
            p.quest:SetPoint("LEFT", p.health, "RIGHT", 6, 0)
            p.quest.tex = p.quest:CreateTexture(nil, "ARTWORK")
            p.quest.tex:SetAllPoints(p.quest)
            p.quest.tex:SetTexture("Interface\\AddOns\\ForeverHUD\\Media\\Dot")
            p.quest.num = p.quest:CreateFontString(nil, "OVERLAY")
            p.quest.num:SetFont(H.FONT, 9)
            p.quest.num:SetTextColor(0.08, 0.05, 0.02)
            p.quest.num:SetPoint("CENTER", p.quest, "CENTER", 0, 0)
        end
        p.quest.tex:SetVertexColor(q.color[1], q.color[2], q.color[3])
        p.quest.num:SetText(q.n or "")
        p.quest:Show()
    elseif p.quest then
        p.quest:Hide()
    end
end

local function OnShow(frame)
    local p = plates[frame]
    if not p then return end
    Layout(p)
    LayoutCast(p)
    HealthText(p)
    Hide(p.border)
    Hide(p.elite)
    UpdatePlate(p)
end

---------------------------------------------------------------------------
-- Aplicar el estilo a una placa nueva
---------------------------------------------------------------------------
local function Skin(frame)
    if plates[frame] then return end
    local health, cast = frame:GetChildren()
    local glow, border, castBorder, shield, icon, highlight, name, level, boss, raid, elite = frame:GetRegions()
    if not health or not name then return end

    local p = {
        frame = frame, health = health, cast = cast, glow = glow, border = border,
        shield = shield, icon = icon, highlight = highlight, name = name, level = level,
        boss = boss, raid = raid, elite = elite,
    }
    plates[frame] = p

    -- Lo de Blizzard que no se usa (el brillo de amenaza se oculta, pero se lee)
    Hide(border)
    Hide(castBorder)
    if glow then glow:SetTexCoord(0, 0, 0, 0) end
    if shield then shield:SetTexCoord(0, 0, 0, 0) end
    Hide(elite)

    -- Panel con borde detrás de la vida (hijo de la barra: se oculta con ella)
    local bg = CreateFrame("Frame", nil, health)
    bg:SetPoint("TOPLEFT", health, "TOPLEFT", -3, 3)
    bg:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT", 3, -3)
    bg:SetFrameLevel(max(0, health:GetFrameLevel() - 1))
    bg:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, tile = false, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    bg:SetBackdropColor(0.04, 0.04, 0.06, 0.85)
    p.bg = bg

    local over = CreateFrame("Frame", nil, health)
    over:SetAllPoints(health)
    over:SetFrameLevel(health:GetFrameLevel() + 2)
    local hpText = over:CreateFontString(nil, "OVERLAY")
    hpText:SetPoint("CENTER", health, "CENTER", 0, 0)
    hpText:SetFont(H.FONT, 9, "OUTLINE")
    p.hpText = hpText

    -- Combos: fila de cuadraditos arriba del nombre
    local pipBox = CreateFrame("Frame", nil, health)
    pipBox:SetFrameLevel(health:GetFrameLevel() + 3)
    pipBox:Hide()
    p.pipBox, p.pips = pipBox, {}
    for i = 1, 5 do
        local pip = CreateFrame("Frame", nil, pipBox)
        pip:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        pip:SetBackdropColor(0, 0, 0, 0)
        local fill = pip:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", 1, -1)
        fill:SetPoint("BOTTOMRIGHT", -1, 1)
        fill:SetTexture(H.FLAT)
        pip.fill = fill
        p.pips[i] = pip
    end

    -- Casteo
    if cast then
        local cbg = CreateFrame("Frame", nil, cast)
        cbg:SetPoint("TOPLEFT", cast, "TOPLEFT", -2, 2)
        cbg:SetPoint("BOTTOMRIGHT", cast, "BOTTOMRIGHT", 2, -2)
        cbg:SetFrameLevel(max(0, cast:GetFrameLevel() - 1))
        cbg:SetBackdrop({
            bgFile = H.FLAT, edgeFile = H.FLAT, tile = false, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        cbg:SetBackdropColor(0.04, 0.04, 0.06, 0.85)
        p.castBg = cbg
        local cover = CreateFrame("Frame", nil, cast)
        cover:SetAllPoints(cast)
        cover:SetFrameLevel(cast:GetFrameLevel() + 2)
        local ct = cover:CreateFontString(nil, "OVERLAY")
        ct:SetPoint("LEFT", cast, "LEFT", 2, 0)
        ct:SetPoint("RIGHT", cast, "RIGHT", -2, 0)
        ct:SetJustifyH("LEFT")
        ct:SetFont(H.FONT, 8, "OUTLINE")
        p.castText = ct
        -- Blizzard vuelve a ubicar la barra de casteo cada vez que aparece
        cast:HookScript("OnShow", function()
            LayoutCast(p)
            UpdateCast(p, IsTarget(p))
        end)
        cast:HookScript("OnSizeChanged", function()
            if not p.castBusy then LayoutCast(p) end
        end)
    end

    health:HookScript("OnValueChanged", function() HealthText(p) end)
    health:HookScript("OnMinMaxChanged", function() HealthText(p) end)
    frame:HookScript("OnShow", OnShow)

    OnShow(frame)
end

-- (v1.69) Los rayos de luz (UI\Beams.lua) reconocen así las placas que ya tienen
-- el estilo (a esas se les saca la textura del borde con la que se reconocen)
H.IsNameplate = function(f) return plates[f] ~= nil end

local function Scan()
    local n = WorldFrame:GetNumChildren()
    if n == lastChildren then return end
    lastChildren = n
    local kids = { WorldFrame:GetChildren() }
    for i = 1, #kids do
        local f = kids[i]
        if not plates[f] and IsPlate(f) then Skin(f) end
    end
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local driver = CreateFrame("Frame")
local acc = 0
local function OnUpdate(_, el)
    acc = acc + el
    if acc < 0.1 then return end
    acc = 0
    Scan()
    for _, p in pairs(plates) do UpdatePlate(p) end
end

local function Start()
    if active then return end
    active = true
    lastChildren = 0
    driver:SetScript("OnUpdate", OnUpdate)
    driver:RegisterEvent("PLAYER_TARGET_CHANGED")
    driver:RegisterEvent("UNIT_COMBO_POINTS")
    driver:RegisterEvent("UNIT_SPELLCAST_START")
    driver:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
end

driver:SetScript("OnEvent", function()
    for _, p in pairs(plates) do UpdatePlate(p) end
end)

function F:Create()
    if DB().enabled then Start() end
    local function Cmd()
        local count, shown = 0, 0
        for f in pairs(plates) do
            count = count + 1
            if f:IsShown() then shown = shown + 1 end
        end
        H:Print(format("nameplates: %s, %d con estilo (%d en pantalla). Se muestran con V (enemigos) y Shift+V (aliados).",
            DB().enabled and "|cff40ff40activadas|r" or "|cffff4040desactivadas|r", count, shown))
    end
    H.commands["placas"] = Cmd
    H.commands["nameplates"] = Cmd
    H.commandHelp[#H.commandHelp + 1] = "  /fhud placas         - estado de las nameplates (se ven con V)"
end

function F:Refresh()
    local db = DB()
    if db.enabled then
        Start()
        for f, p in pairs(plates) do
            Layout(p)
            LayoutCast(p)
            HealthText(p)
            UpdatePlate(p)
        end
    elseif active then
        H:Print("las nameplates vuelven al aspecto de Blizzard con /reload.")
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "nameplates", title = "Nameplates", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Nameplates (las barras encima de cada enemigo)")
        y = y - 24
        C:Check(p, 0, y, "Nameplates con el estilo dorado", function() return db().enabled end, Set("enabled"),
            "Son las mismas de Blizzard: se muestran con V (enemigos) y Shift+V (aliados), y un clic apunta. " ..
            "Apagado, vuelven a las de Blizzard con /reload.")
        y = y - 30
        C:Slider(p, 0, y, "Ancho", 60, 180, 2, function() return db().width end, Set("width"), nil, 160)
        C:Slider(p, 190, y, "Alto", 6, 18, 1, function() return db().height end, Set("height"), nil, 160)
        y = y - 46
        C:Slider(p, 0, y, "Letra del nombre", 7, 14, 1, function() return db().nameSize end, Set("nameSize"), nil, 160)
        C:Slider(p, 190, y, "Alto del casteo", 5, 14, 1, function() return db().castHeight end, Set("castHeight"), nil, 160)
        y = y - 48
        C:Dropdown(p, 20, y, "Vida", 220, {
            { text = "Valor y %  (12.3k  82%)", value = "both" },
            { text = "Solo valor  (12.3k)", value = "value" },
            { text = "Solo %  (82%)", value = "pct" },
            { text = "Nada", value = "none" },
        }, function() return db().text end, Set("text"))
        y = y - 50
        C:Check(p, 0, y, "Mostrar el nivel", function() return db().level end, Set("level"),
            "A la derecha del nombre, con el color de dificultad. \"+\" si es élite; calavera si es jefe.")
        y = y - 26
        C:Check(p, 0, y, "Combos encima de tu objetivo", function() return db().combos end, Set("combos"),
            "Con los colores de combos de Mi personaje > Mi clase (el quinto, del color de 5 combos).")
        y = y - 26
        C:Check(p, 0, y, "Borde según la amenaza", function() return db().threat end, Set("threat"),
            "Rojo: el mob te está pegando a vos. Naranja: estás por sacarle el aggro al tanque. " ..
            "Para los que no son tu objetivo, usa el brillo de amenaza del juego.")
        y = y - 26
        C:Check(p, 20, y, "Modo tanque (al revés)", function() return db().tank end, Set("tank"),
            "Rojo: perdiste el aggro de ese mob. Naranja: te lo están por sacar. Sin color: lo tenés vos.")
        y = y - 26
        C:Check(p, 0, y, "Barra de casteo chica", function() return db().cast end, Set("cast"),
            "Con ícono y nombre del hechizo (del objetivo y del foco). Gris si no se puede interrumpir.")
        y = y - 26
        C:Check(p, 0, y, "Borde más claro en tu objetivo", function() return db().targetGlow end, Set("targetGlow"))
        y = y - 34
        C:Text(p, 0, y, "|cff999999En 3.3.5a el juego muestra la barra de casteo de las nameplates solo para algunos " ..
            "mobs (sobre todo tu objetivo). Para ver más nameplates a la vez: Esc > Interfaz > Nombres.|r")
    end } }
end
