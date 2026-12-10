-- ForeverHUD - UI\WorldMap.lua
-- Mapa del mundo (tecla M) con el estilo de ForeverHUD (etapa 9):
--   - panel dorado en lugar del arte de Blizzard, en el mapa grande y en el chico;
--   - coordenadas tuyas y del cursor;
--   - transparente mientras caminás (opcional);
--   - sistema de marcas (H.Map) para que otros módulos o addons pongan íconos
--     sobre el mapa: está pensado para sumar más adelante una base de misiones
--     al estilo Questie, rutas de profesiones (guía de profesiones), rares, etc.
--   - primer uso del sistema: tus notas en el mapa (/fhud nota texto).
--
-- Uso del sistema de marcas (desde otro archivo o addon):
--   ForeverHUD.Map:Register("clave", "Nombre en la página Mapa del mundo", function(mapFile, level, continent, zone)
--       return { { x = 0.45, y = 0.62, icon = "Interface\\...", size = 16, title = "Texto",
--                  lines = { "línea 1", ... }, color = { r, g, b }, onClick = function(pin, button) end }, ... }
--   end)
--   ForeverHUD.Map:Refresh()   -- volver a pedir las marcas (por ejemplo, al aceptar una misión)
-- x, y van de 0 a 1 sobre el mapa que se está viendo (como GetPlayerMapPosition).

local H = ForeverHUD
local S = H.Skin
local M = {}
H.Map = M
local F = {}
H:RegisterFeature("worldmap", F)

local floor, format, max, min, ipairs, pairs = math.floor, string.format, math.max, math.min, ipairs, pairs

H.defaults.worldmap = {
    enabled = false,    -- estilo dorado (v1.29.0: apagado, mapa de Blizzard)
    coords = true,
    fade = false,       -- transparente al moverte
    fadeAlpha = 0.55,
    bigScale = 1,       -- tamaño del mapa grande (1 = el de Blizzard)
    single = true,      -- v1.34.0: un solo mapa en ventana (sin grande/chico), con la lista de misiones
    winScale = 0.72,    -- tamaño de esa ventana
    winPos = nil,       -- { punto, punto de UIParent, x, y }
    pins = {},          -- proveedores apagados (clave = false)
    notes = {},         -- tus notas: ["mapa:piso"] = { { x, y, texto }, ... }
}

local function DB() return H.db.worldmap end

---------------------------------------------------------------------------
-- Sistema de marcas
---------------------------------------------------------------------------
M.providers = {}
M.order = {}
local pool, used = {}, 0
local layer

function M:Register(key, label, fn)
    if not M.providers[key] then M.order[#M.order + 1] = key end
    M.providers[key] = { label = label, fn = fn }
    if WorldMapFrame and WorldMapFrame:IsShown() then M:Refresh() end
end

function M:Enabled(key) return DB().pins[key] ~= false end

local function Tooltip()
    return WorldMapTooltip or GameTooltip
end

local function NewPin()
    local b = CreateFrame("Button", nil, layer)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints(b)
    b:SetScript("OnEnter", function(self)
        local d = self.data
        if not d or not d.title then return end
        local tt = Tooltip()
        tt:SetOwner(self, "ANCHOR_RIGHT")
        tt:SetText(d.title, 1, 0.82, 0.3)
        if d.lines then for _, l in ipairs(d.lines) do tt:AddLine(l, 1, 1, 1, true) end end
        if d.hint then tt:AddLine(d.hint, 0.6, 0.6, 0.6) end
        tt:Show()
    end)
    b:SetScript("OnLeave", function() Tooltip():Hide() end)
    b:SetScript("OnClick", function(self, button)
        local d = self.data
        if d and d.onClick then d.onClick(self, button) end
    end)
    return b
end

function M:Refresh()
    if not layer or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    for i = 1, used do pool[i]:Hide() end
    used = 0
    local mapFile = GetMapInfo and GetMapInfo() or ""
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local cont, zone = GetCurrentMapContinent(), GetCurrentMapZone()
    local w, h = WorldMapButton:GetWidth(), WorldMapButton:GetHeight()
    local k = 1 / max(0.3, WorldMapDetailFrame:GetScale())
    for _, key in ipairs(M.order) do
        local p = M.providers[key]
        if M:Enabled(key) then
            local ok, pins = pcall(p.fn, mapFile, level, cont, zone)
            if ok and type(pins) == "table" then
                for _, d in ipairs(pins) do
                    if d.x and d.y and d.x >= 0 and d.x <= 1 and d.y >= 0 and d.y <= 1 then
                        used = used + 1
                        local b = pool[used]
                        if not b then b = NewPin(); pool[used] = b end
                        local size = (d.size or 16) * k
                        b:SetWidth(size)
                        b:SetHeight(size)
                        b:ClearAllPoints()
                        b:SetPoint("CENTER", WorldMapButton, "TOPLEFT", d.x * w, -d.y * h)
                        b.tex:SetTexture(d.icon or "Interface\\Minimap\\ObjectIcons")
                        if d.coords then b.tex:SetTexCoord(unpack(d.coords)) else b.tex:SetTexCoord(0, 1, 0, 1) end
                        local c = d.color
                        if c then b.tex:SetVertexColor(c[1], c[2], c[3]) else b.tex:SetVertexColor(1, 1, 1) end
                        b.data = d
                        b:Show()
                    end
                end
            elseif not ok then
                H:Print("|cffff8040marcas \"" .. key .. "\" con error:|r " .. tostring(pins))
            end
        end
    end
end

---------------------------------------------------------------------------
-- Tus notas en el mapa
---------------------------------------------------------------------------
local function NoteKey()
    local f = GetMapInfo and GetMapInfo() or "?"
    local l = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    return f .. ":" .. l
end

local function AddNote(text)
    if WorldMapFrame and not WorldMapFrame:IsShown() and SetMapToCurrentZone then SetMapToCurrentZone() end
    local x, y = GetPlayerMapPosition("player")
    if not x or (x == 0 and y == 0) then H:Print("no se puede saber tu posición acá (en algunas instancias no hay mapa).") return end
    local key = NoteKey()
    local list = DB().notes[key] or {}
    DB().notes[key] = list
    list[#list + 1] = { floor(x * 1000 + 0.5) / 1000, floor(y * 1000 + 0.5) / 1000, text ~= "" and text or "Nota" }
    H:Print(format("nota guardada en %.1f, %.1f: %s  (clic derecho sobre ella en el mapa para borrarla)", x * 100, y * 100,
        list[#list][3]))
    M:Refresh()
end

M:Register("notes", "Tus notas (/fhud nota)", function()
    local key = NoteKey()
    local list = DB().notes[key]
    if not list then return end
    local out = {}
    for i, n in ipairs(list) do
        out[#out + 1] = {
            x = n[1], y = n[2], size = 18, icon = "Interface\\Icons\\INV_Misc_Note_01", title = n[3],
            lines = { format("%.1f, %.1f", n[1] * 100, n[2] * 100) }, hint = "Clic derecho: borrar",
            onClick = function(_, button)
                if button == "RightButton" then
                    table.remove(list, i)
                    if #list == 0 then DB().notes[key] = nil end
                    M:Refresh()
                end
            end,
        }
    end
    return out
end)

---------------------------------------------------------------------------
-- Estilo
---------------------------------------------------------------------------
local panel, coordFrame, playerText, cursorText

local function Bounds(f)
    if not f or not f:IsShown() or not f:GetLeft() then return end
    local s = f:GetEffectiveScale() / WorldMapFrame:GetEffectiveScale()
    return f:GetLeft() * s, f:GetRight() * s, f:GetTop() * s, f:GetBottom() * s
end

-- El panel abarca el mapa y, si están, la lista y el detalle de misiones
local function Reanchor()
    if not panel then return end
    local l, r, t, b = Bounds(WorldMapDetailFrame)
    if not l then return end
    for _, n in ipairs({ "WorldMapQuestScrollFrame", "WorldMapQuestDetailScrollFrame", "WorldMapQuestRewardScrollFrame" }) do
        local fl, fr, ft, fb = Bounds(_G[n])
        -- solo si está al lado o debajo del mapa (en el mapa chico estos marcos quedan arriba y ocultos a medias)
        if fl and ft <= t + 4 and fb >= b - 260 and fr > fl + 20 then
            l, r, t, b = min(l, fl), max(r, fr), max(t, ft), min(b, fb)
        end
    end
    -- mapa chico: título y casilla de objetivos pegados al mapa
    local small = WORLDMAP_SETTINGS and WORLDMAP_WINDOWED_SIZE and WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE
    local top, bottom = small and 30 or 86, small and 28 or 34
    local key = floor(l) .. ":" .. floor(r) .. ":" .. floor(t) .. ":" .. floor(b) .. (small and "s" or "")
    if key == panel.key then return end
    panel.key = key
    -- Bounds da posiciones de pantalla: se pasan a posiciones dentro del mapa
    local ml, mb = WorldMapFrame:GetLeft() or 0, WorldMapFrame:GetBottom() or 0
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", WorldMapFrame, "BOTTOMLEFT", l - ml - 14, t - mb + top)
    panel:SetPoint("BOTTOMRIGHT", WorldMapFrame, "BOTTOMLEFT", r - ml + 14, b - mb - bottom)
    -- el título va dentro de la franja dorada del panel
    if WorldMapFrameTitle then
        WorldMapFrameTitle:ClearAllPoints()
        WorldMapFrameTitle:SetPoint("TOP", panel, "TOP", 0, -12)
    end
end

local function Skin()
    if panel or not WorldMapFrame then return end
    S:Strip(WorldMapFrame)
    for _, n in ipairs({ "WorldMapFrameMiniBorderLeft", "WorldMapFrameMiniBorderRight" }) do S:Kill(n) end
    panel = CreateFrame("Frame", nil, WorldMapFrame)
    if WorldMapFrame:GetFrameLevel() < 1 then WorldMapFrame:SetFrameLevel(1) end
    panel:SetFrameLevel(WorldMapFrame:GetFrameLevel() - 1)
    S.Backdrop(panel, 14, nil, H.db.skins and H.db.skins.border == "ornate")
    local c = H.GOLD
    local band = panel:CreateTexture(nil, "BORDER")
    band:SetTexture(H.FLAT)
    band:SetPoint("TOPLEFT", panel, "TOPLEFT", 7, -7)
    band:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -7, -7)
    band:SetHeight(22)
    band:SetGradientAlpha("VERTICAL", c[1], c[2], c[3], 0.02, c[1], c[2], c[3], 0.22)
    -- borde fino alrededor del mapa
    local edge = S.Thin(WorldMapDetailFrame, 1, 0)
    edge:SetBackdropColor(0, 0, 0, 0)
    S:Auto(WorldMapFrame)
    WorldMapFrame:HookScript("OnShow", function(self) S:Auto(self) end)
end

local function MakeCoords()
    if coordFrame then return end
    coordFrame = CreateFrame("Frame", nil, WorldMapFrame)
    coordFrame:SetFrameLevel(WorldMapButton:GetFrameLevel() + 6)
    coordFrame:SetAllPoints(WorldMapDetailFrame)
    -- franja oscura dentro del mapa, abajo, para que no pise los textos de Blizzard
    local strip = coordFrame:CreateTexture(nil, "BACKGROUND")
    strip:SetTexture(H.FLAT)
    strip:SetPoint("BOTTOMLEFT", WorldMapDetailFrame, "BOTTOMLEFT", 0, 0)
    strip:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", 0, 0)
    strip:SetHeight(18)
    strip:SetGradientAlpha("VERTICAL", 0, 0, 0, 0.75, 0, 0, 0, 0)
    playerText = coordFrame:CreateFontString(nil, "OVERLAY")
    playerText:SetFont(H.FONT, 11, "OUTLINE")
    playerText:SetPoint("BOTTOMLEFT", WorldMapDetailFrame, "BOTTOMLEFT", 6, 4)
    cursorText = coordFrame:CreateFontString(nil, "OVERLAY")
    cursorText:SetFont(H.FONT, 11, "OUTLINE")
    cursorText:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", -6, 4)
end

local function CursorPos()
    local d = WorldMapButton
    local l, t = d:GetLeft(), d:GetTop()
    if not l then return end
    local s = d:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x = (x / s - l) / d:GetWidth()
    y = (t - y / s) / d:GetHeight()
    if x < 0 or x > 1 or y < 0 or y > 1 then return end
    return x, y
end

local acc = 0
local function OnUpdate(_, el)
    acc = acc + el
    if acc < 0.08 then return end
    acc = 0
    local db = DB()
    if db.enabled then Reanchor() end
    if coordFrame then
        if db.coords then
            coordFrame:Show()
            local px, py = GetPlayerMapPosition("player")
            if px and (px > 0 or py > 0) then
                playerText:SetText(format("|cffe6c34cVos:|r %.1f, %.1f", px * 100, py * 100))
            else
                playerText:SetText("")
            end
            local cx, cy = CursorPos()
            cursorText:SetText(cx and format("|cffe6c34cCursor:|r %.1f, %.1f", cx * 100, cy * 100) or "")
        else
            coordFrame:Hide()
        end
    end
    if db.fade and GetUnitSpeed and GetUnitSpeed("player") > 0 and not WorldMapFrame:IsMouseOver() then
        WorldMapFrame:SetAlpha(db.fadeAlpha)
    elseif WorldMapFrame:GetAlpha() < 1 then
        WorldMapFrame:SetAlpha(1)
    end
end

-- Mapa grande un poco más chico y centrado (el chico queda como está)
local function IsSmall()
    return WORLDMAP_SETTINGS and WORLDMAP_WINDOWED_SIZE and WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE
end

---------------------------------------------------------------------------
-- Mapa único en ventana (v1.34.0, etapa 10.1)
-- Se usa la vista grande de Blizzard con la lista de misiones (mapa arriba a
-- la izquierda, misiones a la derecha, objetivos y recompensa abajo a la
-- izquierda, descripción abajo), pero como ventana: sin el fondo negro, se
-- mueve arrastrando la barra de arriba, se agranda o achica con Ctrl + rueda,
-- y deja caminar con el mapa abierto. No hay más mapa chico.
---------------------------------------------------------------------------
local handle
local function SavePos()
    local p, _, rp, x, y = WorldMapFrame:GetPoint(1)
    if p then DB().winPos = { p, rp, x, y } end
end

local function Handle()
    if handle or not WorldMapPositioningGuide then return end
    handle = CreateFrame("Frame", nil, WorldMapFrame)
    handle:SetPoint("TOPLEFT", WorldMapPositioningGuide, "TOPLEFT", 10, 0)
    handle:SetPoint("TOPRIGHT", WorldMapPositioningGuide, "TOPRIGHT", -60, 0)
    handle:SetHeight(28)
    handle:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 30)
    handle:EnableMouse(true)
    handle:EnableMouseWheel(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function() WorldMapFrame:StartMoving() end)
    handle:SetScript("OnDragStop", function()
        WorldMapFrame:StopMovingOrSizing()
        SavePos()
    end)
    handle:SetScript("OnMouseWheel", function(_, d)
        if not IsControlKeyDown() then return end
        local s = DB().winScale or 0.72
        s = max(0.4, min(1.2, s + d * 0.04))
        DB().winScale = s
        WorldMapFrame:SetScale(s)
    end)
    handle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Mapa del mundo", 1, 0.82, 0)
        GameTooltip:AddLine("Arrastrá para moverlo. Ctrl + rueda del mouse: más grande o más chico.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    handle:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local guard, warned
local function ApplyWindowBody()
    local f = WorldMapFrame
    -- siempre la vista con la lista de misiones
    if WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE and WorldMap_ToggleSizeUp then
        SetCVar("miniWorldMap", 0)
        WorldMap_ToggleSizeUp()
    end
    if WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size == WORLDMAP_FULLMAP_SIZE and WorldMapFrame_SetQuestMapView then
        WorldMapFrame_SetQuestMapView()
    end
    -- ventana: no pantalla completa, sin fondo negro, deja caminar
    -- "defined" primero: si no, la primera vez que Blizzard pregunta por el
    -- panel copia UIPanelWindows y vuelve a prender el modo pantalla completa,
    -- que esconde toda la interfaz (UIParent) y con ella el mapa
    f:SetAttribute("UIPanelLayout-defined", true)
    f:SetAttribute("UIPanelLayout-enabled", false)
    f:SetParent(UIParent)
    f:ClearAllPoints()
    f:SetWidth(1024)
    f:SetHeight(768)
    local p = DB().winPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
    f:SetScale(DB().winScale or 0.72)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableKeyboard(false)
    f:EnableMouse(true)
    if BlackoutWorld then BlackoutWorld:Hide() end
    if WorldMapFrameSizeDownButton then WorldMapFrameSizeDownButton:Hide() end
    if WorldMapFrameSizeUpButton then WorldMapFrameSizeUpButton:Hide() end
    Handle()
end

-- Siempre con pcall: si algo falla, que no quede trabado (y que se vea el error)
local function ApplyWindow()
    if not WorldMapFrame or not DB().single or guard then return end
    guard = true
    local ok, err = pcall(ApplyWindowBody)
    guard = false
    if not ok and not warned then
        warned = true
        H:Print("|cffff4040error al armar el mapa:|r " .. tostring(err))
    end
end

local function ApplyScale()
    if not WorldMapFrame then return end
    if DB().single then ApplyWindow(); return end
    if InCombatLockdown() then return end
    -- 1.28.3: vuelve al tamaño de Blizzard (achicarlo rompía las zonas de
    -- misión y la lista de misiones); quien lo quiera más chico usa la barra
    if not DB().scaleReset then DB().scaleReset = true; DB().bigScale = 1 end
    if IsSmall() then
        if WorldMapFrame.fhudBig then WorldMapFrame:SetScale(1); WorldMapFrame.fhudBig = nil end
        return
    end
    -- Más chico y centrado. Blizzard estira el mapa grande a toda la pantalla
    -- con anclas: al cambiarlas hay que darle el tamaño a mano, si no queda
    -- sin tamaño y su código falla (WorldMapFrame.lua, centerX nil).
    local s = DB().bigScale or 1
    WorldMapFrame:SetScale(s)
    WorldMapFrame.fhudBig = true
    if s < 1 then
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        if w and h and w > 0 and h > 0 then
            WorldMapFrame:ClearAllPoints()
            WorldMapFrame:SetWidth(w)
            WorldMapFrame:SetHeight(h)
            WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
    end
    if panel then panel.key = nil end
end

function F:Create()
    if not WorldMapFrame then return end
    layer = CreateFrame("Frame", nil, WorldMapButton)
    layer:SetAllPoints(WorldMapButton)
    layer:SetFrameLevel(WorldMapButton:GetFrameLevel() + 5)
    MakeCoords()
    if DB().enabled and not (H.db.skins and H.db.skins.enabled == false) then Skin() end
    local drv = CreateFrame("Frame", nil, WorldMapFrame)
    drv:SetScript("OnUpdate", OnUpdate)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("WORLD_MAP_UPDATE")
    ev:SetScript("OnEvent", function() M:Refresh() end)
    WorldMapFrame:HookScript("OnShow", function() ApplyScale(); M:Refresh() end)
    -- Si igual quedó la interfaz escondida por el modo pantalla completa, se
    -- vuelve a mostrar al cerrar el mapa
    WorldMapFrame:HookScript("OnHide", function()
        if DB().single and not UIParent:IsShown() and not InCombatLockdown() then UIParent:Show() end
    end)
    for _, fn in ipairs({ "WorldMapFrame_SetFullMapView", "WorldMapFrame_SetQuestMapView", "WorldMap_ToggleSizeDown",
        "WorldMap_ToggleSizeUp" }) do
        if _G[fn] then hooksecurefunc(fn, function() ApplyScale(); if panel then panel.key = nil end; M:Refresh() end) end
    end
    -- Mapa único: se cierra con Esc aunque ya no sea un panel de Blizzard.
    -- Se arma un rato después de entrar, cuando el mapa de Blizzard ya terminó
    -- de cargar su configuración (y otra vez cada vez que se abre).
    if DB().single then
        local found
        for _, n in ipairs(UISpecialFrames) do if n == "WorldMapFrame" then found = true end end
        if not found then table.insert(UISpecialFrames, "WorldMapFrame") end
        H:After(2, ApplyWindow)
    end
    H.commands["nota"] = AddNote
    H.commands["notas"] = function()
        local n = 0
        for _, l in pairs(DB().notes) do n = n + #l end
        H:Print(n .. " notas en el mapa. /fhud nota texto guarda una donde estás parado.")
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud nota [texto]   - nota en el mapa del mundo donde estás parado"
end

function F:Refresh()
    if DB().enabled then Skin() elseif panel then H:Print("el mapa vuelve al aspecto de Blizzard con /reload.") end
    if WorldMapFrame and WorldMapFrame:IsShown() then ApplyScale() end
    M:Refresh()
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "worldmap", title = "Mapa del mundo", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Mapa del mundo (tecla M)")
        y = y - 24
        C:Check(p, 0, y, "Estilo dorado", function() return db().enabled end, Set("enabled"),
            "Panel oscuro con borde dorado en el mapa grande y en el chico. Apagado, vuelve el de Blizzard con /reload.")
        y = y - 26
        C:Check(p, 0, y, "Un solo mapa en ventana, con la lista de misiones", function() return db().single end, function(v)
            db().single = v
            H:Print("el cambio del mapa se ve con /reload.")
        end, "Mapa, misiones de la zona, objetivos, recompensa y descripción en una ventana que se mueve y deja caminar. " ..
            "Arrastrá la barra de arriba para moverlo; Ctrl + rueda sobre esa barra para cambiar el tamaño.")
        y = y - 30
        C:Slider(p, 20, y, "Tamaño de la ventana del mapa", 0.4, 1.2, 0.02, function() return db().winScale end,
            function(v) db().winScale = v; if WorldMapFrame and db().single then WorldMapFrame:SetScale(v) end end,
            function(v) return floor(v * 100 + 0.5) .. "%" end, 180)
        y = y - 48
        C:Check(p, 0, y, "Coordenadas (tuyas y del cursor)", function() return db().coords end, Set("coords"))
        y = y - 26
        C:Check(p, 0, y, "Transparente mientras caminás", function() return db().fade end, Set("fade"),
            "Con el mouse encima del mapa vuelve a verse entero.")
        y = y - 30
        C:Slider(p, 20, y, "Transparencia al caminar", 0.2, 0.9, 0.05, function() return db().fadeAlpha end,
            Set("fadeAlpha"), function(v) return floor(v * 100 + 0.5) .. "%" end, 180)
        y = y - 48
        C:Slider(p, 20, y, "Tamaño del mapa grande", 0.6, 1, 0.05, function() return db().bigScale end,
            Set("bigScale"), function(v) return floor(v * 100 + 0.5) .. "%" end, 180)
        y = y - 52
        C:Header(p, 0, y, "Marcas sobre el mapa")
        y = y - 24
        for _, key in ipairs(M.order) do
            C:Check(p, 0, y, M.providers[key].label, function() return M:Enabled(key) end, function(v)
                db().pins[key] = (not v) and false or nil
                M:Refresh()
            end)
            y = y - 26
        end
        y = y - 6
        C:Text(p, 0, y, "|cff999999/fhud nota texto guarda una nota donde estás parado; clic derecho sobre la nota la borra. " ..
            "Acá van a aparecer las próximas capas de marcas (misiones al estilo Questie, rutas de profesiones, etc.).|r")
    end } }
end
