-- ForeverHUD - UI\MinimapSkin.lua
-- Minimapa con el estilo de ForeverHUD (etapa 9, paso 9.3):
--   - cuadrado (opcional) con borde dorado;
--   - zona arriba, reloj y coordenadas abajo;
--   - zoom con la rueda del mouse (y sin los botones + y -);
--   - íconos de Blizzard (rastreo, correo, calendario, JcJ, buscador,
--     dificultad) acomodados en las esquinas, sin sus aros.
-- El minimapa se sigue moviendo con el modo mover (Minimapa).

local H = ForeverHUD
local S = H.Skin
local F = {}
H:RegisterFeature("minimapskin", F)

local floor, format, max = math.floor, string.format, math.max

H.defaults.minimapskin = {
    enabled = true,    -- los plus (rueda y coordenadas)
    style = false,     -- borde dorado, cuadrado, zona y reloj en paneles (apagado: el de Blizzard)
    square = true,
    wheel = true,
    zoomButtons = true,
    zone = true,
    clock = true,
    coords = true,
}

local function DB() return H.db.minimapskin end

local frame, zoneBox, info, coordText
local applied = false
local Plus

local function Kill(n)
    local f = type(n) == "string" and _G[n] or n
    if not f then return end
    if f.SetAlpha then f:SetAlpha(0) end
    if f.Hide and f:GetObjectType() == "Texture" then f:Hide() end
end

local function KillFrame(n)
    local f = _G[n]
    if not f then return end
    f:Hide()
    f:SetScript("OnShow", function(self) self:Hide() end)
end

local function Place(f, p, x, y, scale)
    if not f then return end
    f:ClearAllPoints()
    f:SetPoint(p, Minimap, p, x, y)
    if scale then f:SetScale(scale) end
end

local function SkinClock()
    local c = TimeManagerClockButton
    if not c or c.fhudSkinned then return end
    c.fhudSkinned = true
    for i = 1, c:GetNumRegions() do
        local r = select(i, c:GetRegions())
        if r and r:GetObjectType() == "Texture" then r:SetAlpha(0) end
    end
    if TimeManagerClockTicker then
        TimeManagerClockTicker:SetFont(H.FONT, 11, "OUTLINE")
        TimeManagerClockTicker:ClearAllPoints()
        TimeManagerClockTicker:SetPoint("CENTER", c, "CENTER", 0, 0)
    end
    c:ClearAllPoints()
    c:SetPoint("TOP", Minimap, "BOTTOM", 0, -3)
    c:SetHeight(16)
end

local function UpdateLayout()
    local db = DB()
    local w = Minimap:GetWidth()
    if zoneBox then
        if db.zone then zoneBox:Show() else zoneBox:Hide() end
        zoneBox:SetWidth(w + 8)
    end
    if TimeManagerClockButton then
        if db.clock then TimeManagerClockButton:Show() else TimeManagerClockButton:Hide() end
    end
    if info then
        info:SetWidth(w + 8)
        if db.clock or db.coords then info:Show() else info:Hide() end
    end
    if coordText then if db.coords then coordText:Show() else coordText:Hide() end end
    if MinimapZoomIn and MinimapZoomOut then
        if db.zoomButtons then
            -- abajo a la derecha, uno arriba del otro (el calendario va arriba a la derecha)
            MinimapZoomOut:ClearAllPoints()
            MinimapZoomOut:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 3, -3)
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetPoint("BOTTOM", MinimapZoomOut, "TOP", 0, -4)
            MinimapZoomIn:SetScale(0.8)
            MinimapZoomOut:SetScale(0.8)
            MinimapZoomIn:Show(); MinimapZoomOut:Show()
        else
            MinimapZoomIn:Hide(); MinimapZoomOut:Hide()
        end
    end
    if H.features.minimap and H.features.minimap.Place and H.features.minimap.btn then H.features.minimap:Place() end
end

function F:IsSquare()
    return applied and DB().square
end

local function Wanted() return DB().enabled and DB().style end

local function Apply()
    if applied or not Minimap then return end
    applied = true
    local db = DB()
    if db.square then
        Minimap:SetMaskTexture("Interface\\ChatFrame\\ChatFrameBackground")
        GetMinimapShape = function() return "SQUARE" end
    end
    for _, n in ipairs({ "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MiniMapTrackingButtonBorder",
        "MiniMapTrackingBackground", "MiniMapMailBorder", "MiniMapBattlefieldBorder", "MiniMapLFGFrameBorder",
        "MiniMapVoiceChatFrameBorder", "MiniMapWorldMapButton" }) do
        Kill(n)
    end
    KillFrame("MiniMapWorldMapButton")
    KillFrame("MinimapToggleButton")

    -- Panel dorado
    frame = CreateFrame("Frame", nil, Minimap)
    frame:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -4, 4)
    frame:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 4, -4)
    frame:SetFrameLevel(max(0, Minimap:GetFrameLevel() - 1))
    S.Backdrop(frame, 12, 0.9)
    if not db.square then
        -- redondo: un aro dorado propio encima del borde
        frame:SetBackdrop(nil)
        local ring = Minimap:CreateTexture(nil, "OVERLAY")
        ring:SetTexture("Interface\\AddOns\\ForeverHUD\\Media\\Ring")
        ring:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -6, 6)
        ring:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 6, -6)
        local c = H.GOLD
        ring:SetVertexColor(c[1], c[2], c[3])
    end

    -- Zona arriba
    zoneBox = CreateFrame("Frame", nil, Minimap)
    zoneBox:SetHeight(20)
    zoneBox:SetPoint("BOTTOM", Minimap, "TOP", 0, 5)
    S.Backdrop(zoneBox, 10, 0.9)
    if MinimapZoneTextButton then
        MinimapZoneTextButton:SetParent(zoneBox)
        MinimapZoneTextButton:ClearAllPoints()
        MinimapZoneTextButton:SetPoint("TOPLEFT", zoneBox, "TOPLEFT", 4, -3)
        MinimapZoneTextButton:SetPoint("BOTTOMRIGHT", zoneBox, "BOTTOMRIGHT", -4, 3)
        MinimapZoneTextButton:SetFrameLevel(zoneBox:GetFrameLevel() + 2)
    end
    if MinimapZoneText then
        MinimapZoneText:SetFont(H.FONT, 11, "OUTLINE")
        MinimapZoneText:ClearAllPoints()
        MinimapZoneText:SetAllPoints(MinimapZoneTextButton or zoneBox)
        MinimapZoneText:SetJustifyH("CENTER")
    end

    -- Reloj y coordenadas abajo
    info = CreateFrame("Frame", nil, Minimap)
    info:SetHeight(18)
    info:SetPoint("TOP", Minimap, "BOTTOM", 0, -5)
    S.Backdrop(info, 10, 0.9)
    coordText = info:CreateFontString(nil, "OVERLAY")
    coordText:SetFont(H.FONT, 10, "OUTLINE")
    coordText:SetPoint("LEFT", info, "LEFT", 6, 0)
    coordText:SetTextColor(1, 0.82, 0.3)
    SkinClock()
    if TimeManagerClockButton then
        TimeManagerClockButton:SetParent(info)
        TimeManagerClockButton:ClearAllPoints()
        TimeManagerClockButton:SetPoint("RIGHT", info, "RIGHT", -2, 0)
        TimeManagerClockButton:SetFrameLevel(info:GetFrameLevel() + 2)
    end

    -- Íconos en las esquinas
    -- arriba izquierda: rastreo y correo; arriba derecha: calendario y dificultad;
    -- abajo izquierda: JcJ y buscador; abajo derecha: acercar y alejar
    Place(MiniMapTracking, "TOPLEFT", -2, 2, 0.85)
    Place(MiniMapMailFrame, "TOPLEFT", -2, -24, 0.85)
    Place(GameTimeFrame, "TOPRIGHT", 2, 2, 0.75)
    Place(MiniMapBattlefieldFrame, "BOTTOMLEFT", -2, -2, 0.85)
    Place(MiniMapLFGFrame, "BOTTOMLEFT", -2, 22, 0.85)
    if MiniMapInstanceDifficulty then
        MiniMapInstanceDifficulty:ClearAllPoints()
        MiniMapInstanceDifficulty:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", 4, -26)
        MiniMapInstanceDifficulty:SetScale(0.8)
    end

    Plus(info)
    UpdateLayout()
end

-- Plus que funcionan con cualquier aspecto: rueda del mouse y coordenadas
Plus = function(holder)
    -- Rueda del mouse
    Minimap:EnableMouseWheel(true)
    Minimap:SetScript("OnMouseWheel", function(_, d)
        if not DB().wheel then return end
        if d > 0 then
            if Minimap_ZoomIn then Minimap_ZoomIn() else Minimap:SetZoom(math.min(Minimap:GetZoomLevels() - 1, Minimap:GetZoom() + 1)) end
        else
            if Minimap_ZoomOut then Minimap_ZoomOut() else Minimap:SetZoom(math.max(0, Minimap:GetZoom() - 1)) end
        end
    end)

    -- Coordenadas
    local acc, lastSet = 0, 0
    holder:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.25 then return end
        acc = 0
        if not DB().coords then return end
        local x, y = GetPlayerMapPosition("player")
        if (not x or (x == 0 and y == 0)) and not (WorldMapFrame and WorldMapFrame:IsShown()) then
            local now = GetTime()
            if now - lastSet > 3 and SetMapToCurrentZone then lastSet = now; SetMapToCurrentZone() end
            x, y = GetPlayerMapPosition("player")
        end
        if x and (x > 0 or y > 0) then coordText:SetText(format("%.1f, %.1f", x * 100, y * 100)) else coordText:SetText("") end
    end)
end

-- Aspecto de Blizzard: solo las coordenadas, como texto debajo del minimapa
local plusOnly = false
local function ApplyPlusOnly()
    if plusOnly or applied or not Minimap then return end
    plusOnly = true
    local holder = CreateFrame("Frame", nil, Minimap)
    holder:SetWidth(80)
    holder:SetHeight(14)
    holder:SetPoint("TOP", Minimap, "BOTTOM", 0, -12)
    holder:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    coordText = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    coordText:SetPoint("CENTER", holder, "CENTER", 0, 0)
    Plus(holder)
    info = nil
end

local function UpdatePlusOnly()
    if plusOnly and coordText then
        if DB().coords then coordText:Show() else coordText:Hide() end
    end
end

function F:Create()
    if Wanted() then Apply() elseif DB().enabled then ApplyPlusOnly(); UpdatePlusOnly() end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")
    ev:SetScript("OnEvent", function(_, _, name)
        if name == "Blizzard_TimeManager" and applied then
            SkinClock()
            if TimeManagerClockButton and info then
                TimeManagerClockButton:SetParent(info)
                TimeManagerClockButton:ClearAllPoints()
                TimeManagerClockButton:SetPoint("RIGHT", info, "RIGHT", -2, 0)
                TimeManagerClockButton:SetFrameLevel(info:GetFrameLevel() + 2)
            end
            UpdateLayout()
        end
    end)
end

function F:Refresh()
    if Wanted() then
        if plusOnly then H:Print("el estilo dorado del minimapa se ve con /reload.") else Apply() end
    elseif applied then
        H:Print("el minimapa vuelve al de Blizzard con /reload.")
    elseif DB().enabled then
        ApplyPlusOnly()
    end
    if applied then UpdateLayout() end
    UpdatePlusOnly()
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "minimapskin", title = "Minimapa", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Minimapa")
        y = y - 24
        C:Check(p, 0, y, "Plus de ForeverHUD en el minimapa", function() return db().enabled end, Set("enabled"),
            "Zoom con la rueda y coordenadas debajo del minimapa, sin cambiar su aspecto.")
        y = y - 26
        C:Check(p, 20, y, "Acercar y alejar con la rueda del mouse", function() return db().wheel end, Set("wheel"))
        y = y - 26
        C:Check(p, 20, y, "Coordenadas", function() return db().coords end, Set("coords"))
        y = y - 34
        C:Check(p, 0, y, "Estilo dorado", function() return db().style end, Set("style"),
            "Borde dorado, zona arriba y reloj abajo en paneles, íconos en las esquinas. Apagado: el minimapa de Blizzard. Se ve con /reload.")
        y = y - 26
        C:Check(p, 20, y, "Cuadrado", function() return db().square end, function(v)
            db().square = v
            H:Print("la forma del minimapa cambia con /reload.")
        end, "Los botones de otros addons se acomodan alrededor del cuadrado. Se aplica con /reload.")
        y = y - 26
        C:Check(p, 20, y, "Botones + y - (abajo a la derecha)", function() return db().zoomButtons end, Set("zoomButtons"))
        y = y - 26
        C:Check(p, 20, y, "Nombre de la zona arriba", function() return db().zone end, Set("zone"))
        y = y - 26
        C:Check(p, 20, y, "Reloj abajo", function() return db().clock end, Set("clock"))
        y = y - 34
        C:Text(p, 0, y, "|cff999999El botón de ForeverHUD del minimapa y el modo mover se configuran en Barras y minimapa y " ..
            "en Pantalla y modo mover.|r")
    end } }
end
