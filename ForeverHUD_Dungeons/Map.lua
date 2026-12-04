-- ForeverHUD_Dungeons - Map.lua
-- Ventana de mapa de instancia (etapa 7.1): usa los mapas que trae el propio
-- cliente 3.3.5a para las instancias de WotLK, con sus pisos, tu posicion
-- y la del grupo. Se puede ver cualquier instancia desde cualquier lugar.
--
-- Los mapas de instancia del cliente son 4x3 texturas de 256 px por piso:
--   Interface\WorldMap\<archivo>\<archivo><piso>_<1..12>
-- y la parte visible mide 1002 x 668 (igual que el mapa del mundo).

ForeverHUDDungeons = ForeverHUDDungeons or {}
local D = ForeverHUDDungeons
local H -- ForeverHUD (llega en Init)

local floor, ceil, min, max, sin, cos, format = math.floor, math.ceil, math.min, math.max, math.sin, math.cos, string.format
local GOLD_HEX = "|cffe6c34c"

local MAP_W, MAP_H = 1002, 668  -- parte visible de un mapa
local SCALE = 0.7               -- tamaño del mapa dentro de la ventana
local MW, MH = floor(MAP_W * SCALE), floor(MAP_H * SCALE)
local MAX_FLOORS = 12
local PAD = 10
local TOP = 72                  -- barra de titulo + fila de controles
local BOTTOM = 28               -- barra de abajo

local win, header, scroll, child, tiles, arrow, dots
local floorBtns, allBtn, guideBtn, dropdown, selector, titleText, subText, floorText, statusText, coordText
local allView, thumbs
local guidePopup

D.cur = nil          -- instancia que se muestra
D.floor = 1          -- piso que se muestra (0 = todos)
D.here = nil         -- instancia donde estas
D.hereFloor = nil    -- piso donde estas
local lastEntered    -- para abrir solo una vez por entrada
local lastPlayerFloor

local function DB() return H.db.dungeons end

---------------------------------------------------------------------------
-- Datos: indices, pisos y texturas
---------------------------------------------------------------------------
local function TilePath(file, lvl, i, suffix)
    if suffix == false then
        return "Interface\\WorldMap\\" .. file .. "\\" .. file .. i
    end
    return "Interface\\WorldMap\\" .. file .. "\\" .. file .. lvl .. "_" .. i
end

-- Prueba si una textura existe en el cliente. Antes se confirma que el
-- juego avise cuando falta (si no, no se puede probar y se usan los datos).
local probeTex, probeWorks
local function Exists(path)
    if not probeTex then
        probeTex = UIParent:CreateTexture(nil, "BACKGROUND")
        probeTex:Hide()
        probeWorks = not probeTex:SetTexture("Interface\\WorldMap\\FHUDNoExiste\\FHUDNoExiste1_1")
    end
    if not probeWorks then return nil end
    local ok = probeTex:SetTexture(path) and true or false
    probeTex:SetTexture(nil)
    return ok
end

function D:File(inst)
    local l = self.db.learned[inst.key]
    return (l and l.file) or inst.file
end

-- Revisa las texturas de una instancia: si el mapa existe, si usa el numero
-- de piso en el nombre y cuantos pisos tiene.
function D:Probe(inst)
    if inst.probed then return inst.probe end
    inst.probed = true
    local file = self:File(inst)
    local r = { found = nil, suffix = true, floors = nil }
    local first = Exists(TilePath(file, 1, 1))
    if first == nil then
        r.found = nil -- no se puede saber desde aca
    elseif first then
        r.found = true
        local n = 1
        while n < MAX_FLOORS and Exists(TilePath(file, n + 1, 1)) do n = n + 1 end
        r.floors = n
    elseif Exists(TilePath(file, nil, 1, false)) then
        r.found, r.suffix, r.floors = true, false, 1
    else
        r.found = false
    end
    inst.probe = r
    return r
end

-- Pisos del juego que se muestran como otro (mismo dibujo): devuelve el piso a mostrar
function D:Alias(inst, f)
    if inst and inst.floorAlias and f then return inst.floorAlias[f] or f end
    return f
end

function D:Floors(inst)
    local n
    local l = self.db.learned[inst.key]
    if l and l.floors and l.floors > 0 then
        n = l.floors
    else
        local p = self:Probe(inst)
        n = p.floors or inst.floors or 1
    end
    if inst.floorAlias then
        for _ in pairs(inst.floorAlias) do n = n - 1 end
        if n < 1 then n = 1 end
    end
    return n
end

function D:FloorName(inst, lvl)
    local g = _G["DUNGEON_FLOOR_" .. string.upper(self:File(inst)) .. lvl]
    if g and g ~= "" then return g end
    return "Piso " .. lvl
end

-- Sin mayusculas ni tildes, para buscar por nombre
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ñ"] = "n" }
local function Norm(s)
    s = string.lower(s)
    for a, b in pairs(ACCENTS) do s = s:gsub(a, b) end
    return s
end

function D:Find(key)
    if not key then return nil end
    key = Norm(key)
    if self.byKey[key] then return self.byKey[key] end
    for _, inst in ipairs(self.instances) do
        if string.find(Norm(inst.name), key, 1, true) then return inst end
    end
end

---------------------------------------------------------------------------
-- Donde estas
---------------------------------------------------------------------------
local function MapOpen() return WorldMapFrame and WorldMapFrame:IsShown() end

-- El mapa del juego tiene que estar en tu zona para leer tu posicion. Si el
-- mapa del mundo esta abierto, no se toca (lo estas usando vos).
local lastSet = 0
local function SetToCurrent(force)
    if MapOpen() then return end
    local now = GetTime()
    if force or now - lastSet > 1 then
        lastSet = now
        SetMapToCurrentZone()
    end
end

-- Se reconoce primero por el nombre del mapa y despues por el ID de area
local function CurrentInstance()
    local area = GetCurrentMapAreaID and GetCurrentMapAreaID()
    local file = GetMapInfo()
    local inst = (file and D.byFile[file]) or (area and D.byArea[area])
    -- Prueba del Campeon y Prueba del Cruzado comparten mapa: decide el tipo de instancia
    if file == "TheArgentColiseum" then
        local _, kind = IsInInstance()
        inst = D.byKey[kind == "raid" and "trialofthecrusader" or "trialofthechampion"]
    end
    return inst, area, file
end
D.CurrentInstance = CurrentInstance
D.SetToCurrent = SetToCurrent

function D:OnZone()
    local inInstance, kind = IsInInstance()
    if not inInstance or (kind ~= "party" and kind ~= "raid") then
        self.here, self.hereFloor, lastEntered, lastPlayerFloor = nil, nil, nil, nil
        self:UpdateStatus()
        return
    end
    SetToCurrent(true)
    local inst, area, file = CurrentInstance()
    self.here = inst
    if not inst then
        self:UpdateStatus()
        return
    end
    -- Se guarda lo que dice el juego, por si los datos no coinciden
    local n = GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0
    local l = self.db.learned[inst.key] or {}
    l.file = (file and file ~= "") and file or l.file
    l.area = area or l.area
    if n and n > 0 then l.floors = n end
    self.db.learned[inst.key] = l
    inst.probed = nil
    self.hereFloor = self:Alias(inst, GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 1)
    if DB().autoOpen and lastEntered ~= inst.key then
        lastEntered = inst.key
        self:Open(inst, self.hereFloor)
    elseif win and win:IsShown() and self.cur == inst then
        self:ShowFloor(self.hereFloor)
    end
    self:UpdateStatus()
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local function SetTiles(list, inst, lvl)
    local p = D:Probe(inst)
    local file = D:File(inst)
    for i = 1, 12 do list[i]:SetTexture(TilePath(file, lvl, i, p.suffix)) end
end

local function MakeTiles(parent, s)
    local list = {}
    local size = 256 * s
    for i = 1, 12 do
        local t = parent:CreateTexture(nil, "BACKGROUND")
        t:SetWidth(size)
        t:SetHeight(size)
        local col, row = (i - 1) % 4, floor((i - 1) / 4)
        t:SetPoint("TOPLEFT", parent, "TOPLEFT", col * size, -row * size)
        list[i] = t
    end
    return list
end

-- Marco que recorta lo que se sale (el 3.3.5a no tiene otra forma de recortar)
local function Clip(parent, w, h, s)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    sf:SetWidth(w)
    sf:SetHeight(h)
    local c = CreateFrame("Frame", nil, sf)
    c:SetWidth(1024 * s)
    c:SetHeight(768 * s)
    sf:SetScrollChild(c)
    return sf, c
end

-- Flecha del jugador girada con SetTexCoord (sin SetRotation en 3.3.5a)
local function RotateArrow(tex, facing)
    local c, s = cos(facing), sin(facing)
    local function P(x, y) return 0.5 + c * x - s * y, 0.5 + s * x + c * y end
    local ulx, uly = P(-0.5, -0.5)
    local llx, lly = P(-0.5, 0.5)
    local urx, ury = P(0.5, -0.5)
    local lrx, lry = P(0.5, 0.5)
    tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

local function ClassColor(unit)
    local _, class = UnitClass(unit)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.8, 0.8, 0.8
end

local function GetDot(i)
    if dots[i] then return dots[i] end
    local b = CreateFrame("Button", nil, child)
    b:SetWidth(14)
    b:SetHeight(14)
    b:SetFrameLevel(child:GetFrameLevel() + 3)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints(b)
    t:SetTexture("Interface\\WorldMap\\WorldMapPartyIcon")
    b.tex = t
    b:SetScript("OnEnter", function(self)
        if not self.unit then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local r, g, bl = ClassColor(self.unit)
        GameTooltip:SetText(UnitName(self.unit) or "?", r, g, bl)
        if UnitIsDeadOrGhost(self.unit) then GameTooltip:AddLine("Muerto", 1, 0.3, 0.3) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    dots[i] = b
    return b
end

local function ShowGuide()
    local inst = D.cur
    if not inst then return end
    if not guidePopup then
        local p = H:Panel(win, 400, 86, 12)
        p:SetFrameStrata("DIALOG")
        p:SetPoint("TOP", win, "TOP", 0, -60)
        p:EnableMouse(true)
        local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("TOP", p, "TOP", 0, -10)
        p.title = t
        local eb = CreateFrame("EditBox", "ForeverHUDDungeonGuideBox", p, "InputBoxTemplate")
        eb:SetWidth(360)
        eb:SetHeight(20)
        eb:SetPoint("TOP", t, "BOTTOM", 0, -8)
        eb:SetAutoFocus(true)
        eb:SetScript("OnEscapePressed", function() p:Hide() end)
        eb:SetScript("OnEnterPressed", function() p:Hide() end)
        eb:SetScript("OnTextChanged", function(self) if self.url and self:GetText() ~= self.url then self:SetText(self.url); self:HighlightText() end end)
        p.eb = eb
        local n = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        n:SetPoint("TOP", eb, "BOTTOM", 0, -6)
        n:SetText("Ctrl+C para copiar y pegalo en el navegador. Escape cierra.")
        guidePopup = p
    end
    local url = "https://www.wowhead.com/wotlk/es/zone=" .. inst.wowhead
    guidePopup.title:SetText("Guía de " .. GOLD_HEX .. inst.name .. "|r en Wowhead")
    guidePopup.eb.url = url
    guidePopup:Show()
    guidePopup.eb:SetText(url)
    guidePopup.eb:SetFocus()
    guidePopup.eb:HighlightText()
end

local function InitDropdown()
    UIDropDownMenu_Initialize(dropdown, function(_, level)
        if level and level > 1 then return end
        for _, group in ipairs({ { "dungeon", "Mazmorras" }, { "raid", "Bandas" } }) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = group[2]
            info.isTitle = 1
            info.notCheckable = 1
            UIDropDownMenu_AddButton(info, 1)
            for _, inst in ipairs(D.instances) do
                if inst.kind == group[1] then
                    info = UIDropDownMenu_CreateInfo()
                    local here = (D.here == inst) and "  |cff60ff60(estás acá)|r" or ""
                    info.text = inst.name .. " |cff999999" .. inst.level .. "|r" .. here
                    info.checked = (D.cur == inst) and 1 or nil
                    info.func = function() D:Open(inst) end
                    UIDropDownMenu_AddButton(info, 1)
                end
            end
        end
    end, "MENU")
end

local function Build()
    local W, Hh = MW + PAD * 2, MH + TOP + BOTTOM
    win = H:Panel(UIParent, W, Hh, 14)
    -- Nombre global solo para cerrarla con Escape
    _G["ForeverHUDDungeonMap"] = win
    tinsert(UISpecialFrames, "ForeverHUDDungeonMap")
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:EnableMouse(true)
    win:SetBackdropColor(0.04, 0.04, 0.06, 0.95)
    win.borderA = 1

    header = CreateFrame("Frame", nil, win)
    header:SetPoint("TOPLEFT", win, "TOPLEFT", 4, -4)
    header:SetPoint("TOPRIGHT", win, "TOPRIGHT", -30, -4)
    header:SetHeight(24)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() win:StartMoving() end)
    header:SetScript("OnDragStop", function()
        win:StopMovingOrSizing()
        win:SetUserPlaced(false)
        H:SaveMoverPosition("dungeonMap")
    end)

    -- Barra de título
    local bar = win:CreateTexture(nil, "BORDER")
    bar:SetTexture(H.FLAT)
    bar:SetPoint("TOPLEFT", win, "TOPLEFT", 4, -4)
    bar:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)
    bar:SetHeight(28)
    bar:SetGradientAlpha("VERTICAL", 0.06, 0.05, 0.03, 0.95, 0.20, 0.15, 0.06, 0.95)
    local barLine = win:CreateTexture(nil, "ARTWORK")
    barLine:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.7)
    barLine:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
    barLine:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    barLine:SetHeight(1)

    titleText = win:CreateFontString(nil, "OVERLAY")
    titleText:SetFont(H.FONT, 15, "OUTLINE")
    titleText:SetTextColor(1, 0.85, 0.35)
    titleText:SetPoint("LEFT", bar, "LEFT", PAD, 0)
    subText = win:CreateFontString(nil, "OVERLAY")
    subText:SetFont(H.FONT, 11, "OUTLINE")
    subText:SetTextColor(0.65, 0.65, 0.65)
    subText:SetPoint("LEFT", titleText, "RIGHT", 10, -1)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("RIGHT", bar, "RIGHT", 2, 0)
    close:SetScale(0.9)

    -- Selector de instancia (el menú es el desplegable de Blizzard en modo menú)
    dropdown = CreateFrame("Frame", "ForeverHUDDungeonDropDown", UIParent, "UIDropDownMenuTemplate")
    dropdown.displayMode = "MENU"
    InitDropdown()
    selector = CreateFrame("Button", nil, win)
    selector:SetWidth(232)
    selector:SetHeight(24)
    selector:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -40)
    selector:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    selector:SetBackdropColor(0.08, 0.07, 0.05, 0.95)
    selector:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.9)
    selector.text = selector:CreateFontString(nil, "OVERLAY")
    selector.text:SetFont(H.FONT, 12, "OUTLINE")
    selector.text:SetPoint("LEFT", selector, "LEFT", 9, 0)
    selector.text:SetPoint("RIGHT", selector, "RIGHT", -24, 0)
    selector.text:SetJustifyH("LEFT")
    selector.arrow = selector:CreateTexture(nil, "OVERLAY")
    selector.arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    selector.arrow:SetWidth(20)
    selector.arrow:SetHeight(20)
    selector.arrow:SetPoint("RIGHT", selector, "RIGHT", -2, 0)
    selector:SetScript("OnClick", function(self)
        ToggleDropDownMenu(1, nil, dropdown, self, 0, 0)
    end)
    selector:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Elegir instancia", 1, 0.82, 0)
        GameTooltip:AddLine("Cualquier mazmorra o banda de WotLK, desde cualquier lugar.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    selector:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.9)
        GameTooltip:Hide()
    end)

    local function SmallBtn(text, w)
        local b = CreateFrame("Button", nil, win)
        b:SetWidth(w)
        b:SetHeight(24)
        b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        local t = b:CreateFontString(nil, "OVERLAY")
        t:SetFont(H.FONT, 12, "OUTLINE")
        t:SetPoint("CENTER", b, "CENTER", 0, 0)
        t:SetText(text)
        b.text = t
        b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 1, 1, 1) end)
        b:SetScript("OnLeave", function(self) D:PaintFloorButtons() end)
        return b
    end
    D.SmallBtn = SmallBtn

    local floorLabel = win:CreateFontString(nil, "OVERLAY")
    floorLabel:SetFont(H.FONT, 11, "OUTLINE")
    floorLabel:SetTextColor(0.7, 0.7, 0.7)
    floorLabel:SetPoint("LEFT", selector, "RIGHT", 14, 0)
    floorLabel:SetText("Piso")
    win.floorLabel = floorLabel

    allBtn = SmallBtn("Todos", 50)
    allBtn:SetPoint("LEFT", floorLabel, "RIGHT", 6, 0)
    allBtn:SetScript("OnClick", function() D:ShowFloor(0, true) end)
    floorBtns = {}
    for i = 1, MAX_FLOORS do
        local b = SmallBtn(tostring(i), 24)
        b:SetPoint("LEFT", i == 1 and allBtn or floorBtns[i - 1], "RIGHT", 3, 0)
        b:SetScript("OnClick", function() D:ShowFloor(i, true) end)
        b:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(1, 1, 1, 1)
            if D.cur then
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                GameTooltip:SetText(D:FloorName(D.cur, i), 1, 0.82, 0)
                if D.here == D.cur and D.hereFloor == i then GameTooltip:AddLine("Estás en este piso", 0.4, 1, 0.4) end
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide(); D:PaintFloorButtons() end)
        floorBtns[i] = b
    end

    guideBtn = SmallBtn("Guía", 50)
    guideBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -40)
    guideBtn:SetBackdropColor(0.30, 0.22, 0.06, 0.9)
    guideBtn:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    guideBtn:SetScript("OnClick", ShowGuide)
    guideBtn:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1); GameTooltip:Hide() end)
    guideBtn:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Guía en Wowhead", 1, 0.82, 0)
        GameTooltip:AddLine("Muestra el enlace para copiarlo (el juego no puede abrir el navegador).", 1, 1, 1, true)
        GameTooltip:Show()
    end)

    -- Marco dorado alrededor del mapa
    local mapBorder = CreateFrame("Frame", nil, win)
    mapBorder:SetPoint("TOPLEFT", win, "TOPLEFT", PAD - 4, -TOP + 4)
    mapBorder:SetWidth(MW + 8)
    mapBorder:SetHeight(MH + 8)
    mapBorder:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    mapBorder:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.8)

    -- Barra de abajo
    local foot = win:CreateTexture(nil, "BORDER")
    foot:SetTexture(H.FLAT)
    foot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 4, 4)
    foot:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -4, 4)
    foot:SetHeight(20)
    foot:SetGradientAlpha("VERTICAL", 0.14, 0.11, 0.05, 0.9, 0.05, 0.04, 0.03, 0.9)

    -- Mapa de un piso
    local frameBg = win:CreateTexture(nil, "BACKGROUND")
    frameBg:SetTexture(0, 0, 0, 0.6)
    frameBg:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -TOP)
    frameBg:SetWidth(MW)
    frameBg:SetHeight(MH)

    scroll, child = Clip(win, MW, MH, SCALE)
    scroll:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -TOP)
    tiles = MakeTiles(child, SCALE)

    local missing = scroll:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    missing:SetPoint("CENTER", scroll, "CENTER", 0, 0)
    missing:SetWidth(MW - 80)
    missing:Hide()
    scroll.missing = missing

    local over = CreateFrame("Frame", nil, child)
    over:SetAllPoints(child)
    over:SetFrameLevel(child:GetFrameLevel() + 5)
    arrow = over:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
    arrow:SetWidth(36)
    arrow:SetHeight(36)
    arrow:Hide()
    dots = {}

    -- Todos los pisos (miniaturas)
    allView = CreateFrame("Frame", nil, win)
    allView:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -TOP)
    allView:SetWidth(MW)
    allView:SetHeight(MH)
    allView:Hide()
    thumbs = {}

    floorText = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    floorText:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD + 2, 8)
    statusText = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PAD - 2, 8)
    coordText = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    coordText:SetPoint("BOTTOM", win, "BOTTOM", 0, 8)

    D.ui = { win = win, scroll = scroll, child = child, pw = MAP_W * SCALE, ph = MAP_H * SCALE,
        over = over, status = statusText, title = subText, guide = guideBtn, border = mapBorder }
    if D.BuildMarks then D:BuildMarks() end
    if D.BuildPanel then D:BuildPanel() end

    H:RegisterMover("dungeonMap", "Mapa de instancia", win, function() return win:IsShown() end)
    win:Hide()
    win:SetScript("OnShow", function() H:Sound("igCharacterInfoOpen") end)
    win:SetScript("OnHide", function()
        H:Sound("igCharacterInfoClose")
        if guidePopup then guidePopup:Hide() end
    end)

    local acc = 0
    win:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.05 then return end
        acc = 0
        D:UpdatePositions()
        D:UpdateCoords()
    end)
end

local function GetThumb(i)
    if thumbs[i] then return thumbs[i] end
    local b = CreateFrame("Button", nil, allView)
    b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b:SetBackdropColor(0, 0, 0, 0.6)
    local label = b:CreateFontString(nil, "OVERLAY")
    label:SetFont(H.FONT, 10, "OUTLINE")
    label:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 2, 2)
    label:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", -2, 2)
    label:SetJustifyH("LEFT")
    b.label = label
    b:SetScript("OnClick", function(self) D:ShowFloor(self.lvl, true) end)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 1, 1, 1) end)
    b:SetScript("OnLeave", function() D:PaintThumbs() end)
    thumbs[i] = b
    return b
end

function D:PaintThumbs()
    for i, b in ipairs(thumbs) do
        if b:IsShown() then
            if self.here == self.cur and self.hereFloor == b.lvl then
                b:SetBackdropBorderColor(1, 0.25, 0.2, 1)
            else
                b:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.8)
            end
        end
    end
end

-- Miniaturas de todos los pisos, en grilla
local function LayoutAll(inst, n)
    local cols = (n <= 1 and 1) or (n <= 4 and 2) or (n <= 9 and 3) or 4
    local rows = ceil(n / cols)
    local gap, labelH = 6, 14
    local cw = (MW - (cols - 1) * gap) / cols
    local ch = (MH - (rows - 1) * gap) / rows - labelH
    local ts = min(cw / MAP_W, ch / MAP_H)
    local tw, th = MAP_W * ts, MAP_H * ts
    for i = 1, n do
        local b = GetThumb(i)
        if b.ts ~= ts then
            if b.clip then b.clip:Hide() end
            b.clip, b.child = Clip(b, tw - 4, th - 4, ts)
            b.clip:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
            b.tiles = MakeTiles(b.child, ts)
            b.ts = ts
        end
        b:SetWidth(tw)
        b:SetHeight(th)
        local col, row = (i - 1) % cols, floor((i - 1) / cols)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", allView, "TOPLEFT",
            col * (cw + gap) + (cw - tw) / 2, -(row * (ch + labelH + gap) + labelH))
        b.lvl = i
        b.label:SetText(i .. ". " .. D:FloorName(inst, i))
        SetTiles(b.tiles, inst, i)
        b:Show()
    end
    for i = n + 1, #thumbs do thumbs[i]:Hide() end
    D:PaintThumbs()
end

function D:PaintFloorButtons()
    if not floorBtns then return end
    local function Paint(b, selected, here)
        if selected then
            b:SetBackdropColor(0.30, 0.22, 0.06, 0.95)
            b.text:SetTextColor(1, 0.85, 0.3)
        else
            b:SetBackdropColor(0.10, 0.10, 0.12, 0.9)
            b.text:SetTextColor(0.85, 0.85, 0.85)
        end
        if here then
            b:SetBackdropBorderColor(1, 0.25, 0.2, 1)     -- el piso donde estas, en rojo
        elseif selected then
            b:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
        else
            b:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.35)
        end
    end
    local inside = self.here and self.here == self.cur
    Paint(allBtn, self.floor == 0, false)
    for i, b in ipairs(floorBtns) do
        Paint(b, self.floor == i, inside and self.hereFloor == i)
    end
end

function D:ShowFloor(lvl, manual)
    local inst = self.cur
    if not inst or not win then return end
    local n = self:Floors(inst)
    if lvl > n then lvl = n end
    if lvl < 0 then lvl = 0 end
    self.floor = lvl
    if manual then self.manualFloor = true end
    if lvl == 0 then
        scroll:Hide()
        allView:Show()
        LayoutAll(inst, n)
        floorText:SetText(GOLD_HEX .. "Todos los pisos|r  |cff999999(clic en uno para verlo)|r")
    else
        allView:Hide()
        scroll:Show()
        local p = self:Probe(inst)
        if p.found == false then
            for i = 1, 12 do tiles[i]:SetTexture(nil) end
            scroll.missing:SetText("|cffff6060El juego no tiene un mapa para esta instancia|r\n\n" ..
                "|cff999999(archivo " .. self:File(inst) .. "). Se va a ver solo con el panel de jefes.\n" ..
                "Si estás adentro, /fhud mapinfo dice qué mapa usa el juego.|r")
            scroll.missing:Show()
        else
            scroll.missing:Hide()
            SetTiles(tiles, inst, lvl)
        end
        if n > 1 then
            local fname = self:FloorName(inst, lvl)
            if fname == "Piso " .. lvl then
                floorText:SetText(format("%sPiso %d|r", GOLD_HEX, lvl))
            else
                floorText:SetText(format("%sPiso %d:|r %s", GOLD_HEX, lvl, fname))
            end
        else
            floorText:SetText("")
        end
    end
    -- Botones de piso: solo los que existen; "Todos" solo con varios pisos
    if n > 1 then allBtn:Show(); win.floorLabel:Show() else allBtn:Hide(); win.floorLabel:Hide() end
    for i, b in ipairs(floorBtns) do
        if i <= n and n > 1 then b:Show() else b:Hide() end
    end
    self:PaintFloorButtons()
    if self.DrawMarks then self:DrawMarks() end
    self:UpdatePositions()
end

function D:UpdateStatus()
    if not win then return end
    local inst = self.cur
    if not inst then statusText:SetText(""); return end
    if self.here == inst then
        local n = self:Floors(inst)
        if n > 1 and self.hereFloor then
            statusText:SetText(format("|cff60ff60Estás acá|r, piso %d", self.hereFloor))
        else
            statusText:SetText("|cff60ff60Estás acá|r")
        end
    else
        statusText:SetText("|cff999999Vista previa (no estás en esta instancia)|r")
    end
    self:PaintFloorButtons()
    if self.floor == 0 then self:PaintThumbs() end
end

-- Tu flecha y los puntos del grupo
function D:UpdatePositions()
    if not win or not win:IsShown() then return end
    local db = DB()
    local inst = self.cur
    local show = inst and self.here == inst and self.floor > 0
    if show then
        SetToCurrent()
        local cur = CurrentInstance()
        if cur ~= inst then show = false end
    end
    if show then
        local lvl = self:Alias(inst, GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 1)
        if lvl ~= self.hereFloor then
            self.hereFloor = lvl
            self:UpdateStatus()
        end
        if lvl ~= lastPlayerFloor then
            lastPlayerFloor = lvl
            -- Cambiaste de piso: el mapa te sigue (aunque antes eligieras otro)
            if db.followFloor and self.floor ~= 0 and self.floor ~= lvl and not MapOpen() then
                self.manualFloor = nil
                self:ShowFloor(lvl)
                return
            end
        end
        if lvl ~= self.floor then show = false end
    end

    local pw, ph = MAP_W * SCALE, MAP_H * SCALE
    local x, y = 0, 0
    if show then x, y = GetPlayerMapPosition("player") end
    if show and db.showPlayer and (x > 0 or y > 0) then
        arrow:ClearAllPoints()
        arrow:SetPoint("CENTER", child, "TOPLEFT", x * pw, -y * ph)
        RotateArrow(arrow, GetPlayerFacing() or 0)
        arrow:Show()
    else
        arrow:Hide()
    end

    local used = 0
    if show and db.showGroup then
        local raid = GetNumRaidMembers()
        local total, prefix = raid, "raid"
        if raid == 0 then total, prefix = GetNumPartyMembers(), "party" end
        for i = 1, total do
            local unit = prefix .. i
            if UnitExists(unit) and not UnitIsUnit(unit, "player") then
                local ux, uy = GetPlayerMapPosition(unit)
                if ux and (ux > 0 or uy > 0) then
                    used = used + 1
                    local d = GetDot(used)
                    d.unit = unit
                    if UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit) then
                        d.tex:SetVertexColor(0.5, 0.5, 0.5)
                    else
                        d.tex:SetVertexColor(ClassColor(unit))
                    end
                    d:ClearAllPoints()
                    d:SetPoint("CENTER", child, "TOPLEFT", ux * pw, -uy * ph)
                    d:Show()
                end
            end
        end
    end
    for i = used + 1, #dots do dots[i]:Hide(); dots[i].unit = nil end
end

-- Coordenadas debajo del cursor (sirven para ubicar marcas: paso 7.2)
function D:UpdateCoords()
    if self.floor == 0 or not scroll:IsShown() or not MouseIsOver(scroll) then
        coordText:SetText("")
        return
    end
    local cx, cy = GetCursorPosition()
    local s = scroll:GetEffectiveScale()
    local left, top = scroll:GetLeft(), scroll:GetTop()
    if not left then return end
    local x = (cx / s - left) / (MAP_W * SCALE)
    local y = (top - cy / s) / (MAP_H * SCALE)
    if x < 0 or x > 1 or y < 0 or y > 1 then coordText:SetText(""); return end
    coordText:SetText(format("%.1f, %.1f", x * 100, y * 100))
end

---------------------------------------------------------------------------
-- Abrir / cerrar
---------------------------------------------------------------------------
function D:Open(inst, lvl)
    if not win then Build(); self:Refresh() end
    inst = inst or self.here or self.cur or self.instances[1]
    local changed = self.cur ~= inst
    self.cur = inst
    if changed then self.expanded = nil end
    titleText:SetText(inst.name)
    subText:SetText((inst.kind == "raid" and "Banda" or "Mazmorra") .. ", nivel " .. inst.level)
    selector.text:SetText(inst.name)
    if not lvl then
        if self.here == inst and self.hereFloor then
            lvl = self.hereFloor
        elseif changed or self.floor == nil then
            lvl = 1
        else
            lvl = self.floor
        end
    end
    lastPlayerFloor = (self.here == inst) and self.hereFloor or nil
    self.manualFloor = nil
    win:Show()
    self:ShowFloor(lvl)
    self:UpdateStatus()
end

function D:Toggle(arg)
    if arg then
        local inst = self:Find(arg)
        if not inst then
            H:Print("no encontré la instancia \"" .. arg .. "\". Probá con parte del nombre, por ejemplo: /fhud mapa ciudadela")
            return
        end
        return self:Open(inst)
    end
    if win and win:IsShown() then
        win:Hide()
    else
        if IsInInstance() then self:OnZone() end
        self:Open()
    end
end

function D:Refresh()
    if not win then return end
    local db = DB()
    win:SetScale(db.scale or 1)
    win:SetAlpha(db.alpha or 1)
    H:ApplyMoverPosition("dungeonMap")
    if not db.enabled then win:Hide() end
    if win:IsShown() then self:UpdatePositions() end
    if self.RefreshPanel then self:RefreshPanel() end
end

---------------------------------------------------------------------------
-- /fhud mapinfo: que mapas encontro en el cliente
---------------------------------------------------------------------------
function D:PrintMapInfo()
    H:Print("mapas de instancia de WotLK en tu cliente:")
    for _, inst in ipairs(self.instances) do
        inst.probed = nil
        local p = self:Probe(inst)
        local l = self.db.learned[inst.key]
        local state
        if p.found == true then
            state = format("|cff60ff60sí|r, %d piso%s", p.floors, p.floors == 1 and "" or "s")
        elseif p.found == false then
            state = "|cffff6060no encontrado|r"
        else
            state = "|cffffff00sin verificar|r"
        end
        local extra = ""
        if l and l.floors then extra = format("  |cff999999(adentro: %d piso%s)|r", l.floors, l.floors == 1 and "" or "s") end
        H:Print(format("  %s: %s  |cff999999%s|r%s", inst.name, state, self:File(inst), extra))
    end
    local inInstance = IsInInstance()
    if inInstance then
        SetToCurrent(true)
        local inst, area, file = CurrentInstance()
        H:Print(format("Acá: archivo |cffe6c34c%s|r, área %s, %d piso(s), estás en el %d. %s",
            tostring(file), tostring(area), GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0,
            GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0,
            inst and ("Es " .. inst.name .. ".") or "|cffff6060No está en la lista.|r"))
    end
    if probeWorks == false then
        H:Print("|cffffff00Tu cliente no avisa cuando falta una textura, así que no se pueden revisar desde afuera: entrá a cada instancia y repetí /fhud mapinfo.|r")
    end
end

---------------------------------------------------------------------------
-- Inicio (lo llama ForeverHUD al cargar este addon)
---------------------------------------------------------------------------
function D:Init(hud)
    H = hud
    ForeverHUDDungeonsDB = ForeverHUDDungeonsDB or {}
    self.db = ForeverHUDDungeonsDB
    self.db.learned = self.db.learned or {}
    self.byKey, self.byArea, self.byFile = {}, {}, {}
    for _, inst in ipairs(self.instances) do
        self.byKey[inst.key] = inst
        if inst.area then self.byArea[inst.area] = inst end
        if not self.byFile[inst.file] then self.byFile[inst.file] = inst end
    end
    if self.BuildWorldMap then self:BuildWorldMap() end
    -- Lo que se aprendio adentro tambien sirve para reconocerla
    for key, l in pairs(self.db.learned) do
        local inst = self.byKey[key]
        if inst and l.area and not self.byArea[l.area] then self.byArea[l.area] = inst end
        if inst and l.file and not self.byFile[l.file] then self.byFile[l.file] = inst end
    end
end
