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
    mapScale = 0.95,    -- v1.36.0: tamaño de esa ventana
    mapPos = nil,       -- { punto, punto de UIParent, x, y }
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

-- Cuánto hay que agrandar algo puesto en el mapa para que se vea del mismo
-- tamaño en pantalla, con cualquier escala o zoom (v1.39.1)
function M.K()
    local a = WorldMapButton:GetEffectiveScale()
    return a > 0 and WorldMapFrame:GetEffectiveScale() / a or 1
end

-- Líneas (rutas): textura de las rutas de vuelo de Blizzard, con DrawRouteLine
-- de TaxiFrame.lua
local lines, lineUsed = {}, 0
local LINE_TEX = "Interface\\AddOns\\ForeverHUD\\Media\\Line" -- franja blanca (v1.39.2: la de los vuelos se veía punteada)

local function NewPin()
    local b = CreateFrame("Button", nil, layer)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints(b)
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(H.FONT, 16)
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetTextColor(0.08, 0.05, 0.02)
    b:SetScript("OnEnter", function(self)
        local d = self.data
        M.hover = self
        if d and d.tip then
            local tt = Tooltip()
            tt:SetOwner(self, "ANCHOR_RIGHT")
            local ok, err = pcall(d.tip, tt)
            if not ok then tt:SetText("|cffff4040error:|r " .. tostring(err)) end
            tt:Show()
            return
        end
        if not d or not d.title then return end
        local tt = Tooltip()
        tt:SetOwner(self, "ANCHOR_RIGHT")
        tt:SetText(d.title, 1, 0.82, 0.3)
        if d.lines then for _, l in ipairs(d.lines) do tt:AddLine(l, 1, 1, 1, true) end end
        if d.hint then tt:AddLine(d.hint, 0.6, 0.6, 0.6) end
        tt:Show()
    end)
    b:SetScript("OnLeave", function() M.hover = nil; Tooltip():Hide() end)
    b:SetScript("OnClick", function(self, button)
        local d = self.data
        if d and d.onClick and d.onClick(self, button) ~= false then return end
        -- un punto no tiene que trabar los clics del mapa (acercar, alejar)
        if not (d and d.onClick) or button == "RightButton" then
            if WorldMapButton_OnClick then WorldMapButton_OnClick(WorldMapButton, button) end
        end
    end)
    return b
end

function M:Refresh()
    if not layer or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    for i = 1, used do pool[i]:Hide() end
    used = 0
    for i = 1, lineUsed do lines[i]:Hide() end
    lineUsed = 0
    local mapFile = GetMapInfo and GetMapInfo() or ""
    local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local cont, zone = GetCurrentMapContinent(), GetCurrentMapZone()
    local w, h = WorldMapButton:GetWidth(), WorldMapButton:GetHeight()
    local k = M.K()
    for _, key in ipairs(M.order) do
        local p = M.providers[key]
        if M:Enabled(key) then
            local ok, pins = pcall(p.fn, mapFile, level, cont, zone)
            if ok and type(pins) == "table" then
                for _, d in ipairs(pins) do
                    if d.line and DrawRouteLine then
                        lineUsed = lineUsed + 1
                        local t = lines[lineUsed]
                        if not t then t = layer:CreateTexture(nil, "ARTWORK"); t:SetTexture(LINE_TEX); lines[lineUsed] = t end
                        local c = d.color or { 1, 1, 1 }
                        t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
                        local l = d.line
                        DrawRouteLine(t, WorldMapButton, l[1] * w, -l[2] * h, l[3] * w, -l[4] * h, (d.width or 3) * k, "TOPLEFT")
                        t:Show()
                    elseif d.x and d.y and d.x >= 0 and d.x <= 1 and d.y >= 0 and d.y <= 1 then
                        used = used + 1
                        local b = pool[used]
                        if not b then b = NewPin(); pool[used] = b end
                        local size = (d.size or 16) * k
                        b:SetWidth(size)
                        b:SetHeight(size)
                        b:ClearAllPoints()
                        b:SetPoint("CENTER", WorldMapButton, "TOPLEFT", d.x * w, -d.y * h)
                        b.tex:SetTexture(d.icon or "Interface\\Minimap\\ObjectIcons")
                        if d.coords then b.tex:SetTexCoord(unpack(d.coords))
                        elseif d.rot then -- girada (radianes, a favor del reloj; la imagen mira para arriba)
                            local c, n = math.cos(d.rot), math.sin(d.rot)
                            local function at(x, y) return 0.5 + x * c + y * n, 0.5 - x * n + y * c end
                            local ax, ay = at(-0.5, -0.5)
                            local bx, by = at(-0.5, 0.5)
                            local cx, cy = at(0.5, -0.5)
                            local dx, dy = at(0.5, 0.5)
                            b.tex:SetTexCoord(ax, ay, bx, by, cx, cy, dx, dy)
                        else b.tex:SetTexCoord(0, 1, 0, 1) end
                        local c = d.color
                        b.tex:SetDesaturated(d.gray and 1 or nil)
                        if c then b.tex:SetVertexColor(c[1], c[2], c[3]) else b.tex:SetVertexColor(1, 1, 1) end
                        b:SetFrameLevel(layer:GetFrameLevel() + (d.level or 2))
                        if d.text then
                            b.text:SetFont(H.FONT, floor(size * 0.6))
                            b.text:SetText(d.text)
                            b.text:Show()
                        else
                            b.text:Hide()
                        end
                        b.data = d
                        b:EnableMouse(not d.noMouse)
                        b:Show()
                    end
                end
            elseif not ok then
                if not p.told then
                    p.told = true
                    H:Print("|cffff8040marcas \"" .. key .. "\" con error:|r " .. tostring(pins))
                end
            end
        end
    end
    if M.hover and not M.hover:IsShown() then M.hover = nil; Tooltip():Hide() end
    if M.onRefresh then
        local ok, err = pcall(M.onRefresh)
        if not ok and not M.told then
            M.told = true
            H:Print("|cffff4040error en la lista de misiones del mapa:|r " .. tostring(err))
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
    strip:SetPoint("BOTTOMLEFT", coordFrame, "BOTTOMLEFT", 0, 0)
    strip:SetPoint("BOTTOMRIGHT", coordFrame, "BOTTOMRIGHT", 0, 0)
    strip:SetHeight(18)
    strip:SetGradientAlpha("VERTICAL", 0, 0, 0, 0.75, 0, 0, 0, 0)
    playerText = coordFrame:CreateFontString(nil, "OVERLAY")
    playerText:SetFont(H.FONT, 11, "OUTLINE")
    playerText:SetPoint("BOTTOMLEFT", coordFrame, "BOTTOMLEFT", 6, 4)
    cursorText = coordFrame:CreateFontString(nil, "OVERLAY")
    cursorText:SetFont(H.FONT, 11, "OUTLINE")
    cursorText:SetPoint("BOTTOMRIGHT", coordFrame, "BOTTOMRIGHT", -6, 4)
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
    local c = M.clip
    if c and c:GetLeft() then -- con zoom: solo la parte que se ve
        local cs = c:GetEffectiveScale()
        local sx, sy = GetCursorPosition()
        sx, sy = sx / cs, sy / cs
        if sx < c:GetLeft() or sx > c:GetRight() or sy < c:GetBottom() or sy > c:GetTop() then return end
    end
    return x, y
end

local acc = 0
local function OnUpdate(_, el)
    if M.DragUpdate then M.DragUpdate() end
    acc = acc + el
    if acc < 0.08 then return end
    acc = 0
    local db = DB()
    if db.enabled and not db.single then Reanchor() end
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
-- Mapa único en ventana propia (v1.36.0, reemplaza al de la v1.34.0)
-- Se parte de la vista chica de Blizzard, que ya es una ventana: no tapa la
-- pantalla, deja caminar y no fuerza la lista del servidor. Encima va nuestro
-- marco: mapa arriba a la izquierda, misiones a la derecha, objetivos y
-- recompensa abajo a la izquierda, descripción abajo al centro. Lo que va en
-- los paneles lo llena QuestPins.lua.
-- El mapa queda en la escala de Blizzard para esa vista (0,573): la flecha
-- del jugador y los íconos del grupo se calculan con esa escala. El tamaño se
-- cambia con la escala de toda la ventana.
---------------------------------------------------------------------------
local WIN_W, WIN_H = 902, 640
local MAP_X, MAP_Y = 14, 64
local win, handle

local function SavePos()
    local p, _, rp, x, y = WorldMapFrame:GetPoint(1)
    if p then DB().mapPos = { p, rp, x, y } end
end

local PARCH = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal"
local function Parchment(parent, x, y, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    f:SetWidth(w)
    f:SetHeight(h)
    f:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.89, 0.80, 0.60, 1)
    f:SetBackdropBorderColor(0.75, 0.58, 0.28, 1)
    -- pergamino de Blizzard por encima del color (si el cliente no lo tiene, queda el color)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetTexture(PARCH)
    t:SetAlpha(0.35)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
    t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
    return f
end

local function BuildWindow()
    if win then return end
    win = CreateFrame("Frame", nil, WorldMapFrame)
    M.win = win
    win:SetAllPoints(WorldMapFrame)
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
    -- borde fino del mapa
    local edge = win:CreateTexture(nil, "ARTWORK")
    edge:SetTexture(0.65, 0.49, 0.20, 1)
    edge:SetPoint("TOPLEFT", win, "TOPLEFT", MAP_X - 2, -(MAP_Y - 2))
    edge:SetWidth(578)
    edge:SetHeight(387)
    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    win.title:SetPoint("TOP", win, "TOP", 0, -12)
    win.title:SetText(WORLD_MAP or "Mapa del mundo")

    win.list = Parchment(win, 598, MAP_Y + 21, 290, 522) -- arriba van las pestañas
    win.items = Parchment(win, 11, 453, 236, 154)
    win.desc = Parchment(win, 250, 453, 343, 154)

    handle = CreateFrame("Frame", nil, win)
    handle:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -6)
    handle:SetPoint("TOPRIGHT", win, "TOPRIGHT", -34, -6)
    handle:SetHeight(24)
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
        local s = max(0.6, min(1.3, (DB().mapScale or 0.95) + d * 0.05))
        DB().mapScale = s
        WorldMapFrame:SetScale(s)
        M:Refresh()
    end)
    handle:SetScript("OnEnter", function(self)
        local tt = Tooltip()
        tt:SetOwner(self, "ANCHOR_BOTTOM")
        tt:SetText(WORLD_MAP or "Mapa del mundo", 1, 0.82, 0)
        tt:AddLine("Arrastrá para moverlo. Ctrl + rueda del mouse: más grande o más chico.", 1, 1, 1, true)
        tt:Show()
    end)
    handle:SetScript("OnLeave", function() Tooltip():Hide() end)
    if M.onWindow then M.onWindow(win) end
end

-- Las zonas que sombrea Blizzard salen del servidor y acá las reemplazan las
-- nuestras. Además ese marco está protegido y, colgado del mapa, hace que en
-- combate no se pueda abrir ni mover el mapa: se lo saca una sola vez (como
-- hace Mapster).
local blobOut
local function DetachBlob()
    local b = WorldMapBlobFrame
    if blobOut or not b or InCombatLockdown() then return end
    b:SetParent(UIParent)
    b:ClearAllPoints()
    b:SetPoint("TOP", UIParent, "BOTTOM", 0, -2000)
    b:Hide()
    local nop = function() end
    b.Show, b.Hide, b.SetScale, b.SetFrameLevel, b.DrawQuestBlob = nop, nop, nop, nop, nop
    blobOut = true
end

local function HideHeader(dd)
    if not dd or dd.fhudHeader then return end
    dd.fhudHeader = true
    for i = 1, dd:GetNumRegions() do
        local r = select(i, dd:GetRegions())
        local t = r and r:GetObjectType() == "FontString" and r:GetText()
        if t and (t == CONTINENT or t == ZONE or t == FLOOR) then r:SetAlpha(0) end
    end
end

-- Lo que Blizzard vuelve a mostrar solo en cada actualización
local function HideBlizzard()
    if not DB().single or not win then return end
    for _, n in ipairs({ "WorldMapFrameMiniBorderLeft", "WorldMapFrameMiniBorderRight", "WorldMapTitleButton",
        "WorldMapFrameSizeUpButton", "WorldMapFrameSizeDownButton", "WorldMapFrameTitle", "WorldMapPOIFrame",
        "WorldMapTrackQuest", "WorldMapQuestShowObjectives", "WorldMapZoneMinimapDropDown", "WorldMapQuestScrollFrame",
        "WorldMapQuestDetailScrollFrame", "WorldMapQuestRewardScrollFrame", "BlackoutWorld" }) do
        local f = _G[n]
        if f then f:Hide() end
    end
end

---------------------------------------------------------------------------
-- Menús de continente, zona y piso (v1.36.1). Se deja el aspecto de los de
-- Blizzard, pero la lista es propia: la de ellos es una sola para todo el juego
-- y se cierra cada vez que el mapa se actualiza.
---------------------------------------------------------------------------
local menu
local function CloseMenu() if menu then menu:Hide(); menu.catch:Hide() end end

local function MenuRow(i)
    local r = menu.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, menu)
    r:SetWidth(170)
    r:SetHeight(17)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(1, 0.82, 0, 0.22)
    hl:SetAllPoints(r)
    r.text = r:CreateFontString(nil, "OVERLAY")
    r.text:SetFont(H.FONT, 11)
    r.text:SetPoint("LEFT", r, "LEFT", 6, 0)
    r.text:SetWidth(160)
    r.text:SetHeight(13)
    r.text:SetJustifyH("LEFT")
    r:SetScript("OnClick", function(self)
        CloseMenu()
        H:Sound("igMainMenuOptionCheckBoxOn")
        if self.pick then self.pick() end
    end)
    menu.rows[i] = r
    return r
end

local function OpenMenu(owner, items)
    if menu and menu:IsShown() and menu.owner == owner then CloseMenu(); return end
    if not menu then
        local catch = CreateFrame("Button", nil, win) -- clic afuera: cierra
        catch:SetFrameStrata("FULLSCREEN")
        catch:SetAllPoints(UIParent)
        catch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catch:SetScript("OnClick", function() CloseMenu() end)
        catch:Hide()
        menu = CreateFrame("Frame", nil, win)
        menu.catch = catch
        menu.rows = {}
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:EnableMouse(true)
        menu:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 14,
            insets = { left = 4, right = 4, top = 4, bottom = 4 } })
        menu:SetBackdropColor(0.06, 0.05, 0.04, 0.97)
        menu:SetBackdropBorderColor(0.75, 0.58, 0.28, 1)
        win:HookScript("OnHide", CloseMenu)
    end
    if #items == 0 then return end
    menu.owner = owner
    menu.catch:SetFrameStrata("FULLSCREEN") -- la ventana los arrastra a su capa al abrirse
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    local per = #items > 24 and math.ceil(#items / 2) or #items
    for i, it in ipairs(items) do
        local r = MenuRow(i)
        local col, row = floor((i - 1) / per), (i - 1) % per
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", menu, "TOPLEFT", 7 + col * 172, -7 - row * 17)
        r.text:SetText(it[1])
        if it[3] then r.text:SetTextColor(1, 0.82, 0) else r.text:SetTextColor(1, 1, 1) end
        r.pick = it[2]
        r:Show()
    end
    for i = #items + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetWidth(14 + 172 * math.ceil(#items / per))
    menu:SetHeight(14 + per * 17)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 16, 4)
    menu.catch:Show()
    menu:Show()
end

local function ContinentItems()
    local t, cur = {}, GetCurrentMapContinent()
    for i, name in ipairs({ GetMapContinents() }) do t[i] = { name, function() SetMapZoom(i) end, i == cur } end
    return t
end
local function ZoneItems()
    local t, cont, cur = {}, GetCurrentMapContinent(), GetCurrentMapZone()
    if not cont or cont < 1 then return t end
    for i, name in ipairs({ GetMapZones(cont) }) do t[i] = { name, function() SetMapZoom(cont, i) end, i == cur } end
    return t
end
local function LevelItems()
    local t, cur = {}, GetCurrentMapDungeonLevel()
    local map = strupper(GetMapInfo() or "")
    local terrain = DungeonUsesTerrainMap and DungeonUsesTerrainMap()
    for i = 1, GetNumDungeonMapLevels() or 0 do
        local name = _G["DUNGEON_FLOOR_" .. map .. (terrain and i - 1 or i)] or format(FLOOR_NUMBER or "Piso %d", i)
        t[i] = { name, function() SetDungeonMapLevel(i) end, i == cur }
    end
    return t
end

-- Un botón invisible encima de cada menú de Blizzard: se abre con un clic en
-- cualquier parte, no solo en la flecha
local function TakeMenu(dd, items)
    if dd.fhudMenu then dd.fhudMenu:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 20); return end
    local b = CreateFrame("Button", nil, dd)
    b:SetPoint("TOPLEFT", dd, "TOPLEFT", 16, -1)
    b:SetPoint("BOTTOMRIGHT", dd, "BOTTOMRIGHT", -14, 5)
    b:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 20)
    b:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        local ok, err = pcall(function() OpenMenu(dd, items()) end)
        if not ok then H:Print("|cffff4040error al abrir el menú del mapa:|r " .. tostring(err)) end
    end)
    dd.fhudMenu = b
end


---------------------------------------------------------------------------
-- Zoom del mapa (v1.39.1): rueda del mouse para acercar o alejar (hacia donde
-- está el cursor), arrastrar para moverse y botones + y -. El mapa de Blizzard
-- (dibujo y botón) se pasa a un marco que se agranda, dentro de un recorte.
---------------------------------------------------------------------------
local Z = { z = 1, ox = 0, oy = 0 }
M.zoom = Z
local zc, zoomBox, areaBox
local MAXZ = 4

local function ApplyZoom()
    local clip = M.clip
    if not clip then return end
    zc:SetScale(Z.z)
    clip:UpdateScrollChildRect()
    local m = 1 - 1 / Z.z
    Z.ox = max(0, min(m, Z.ox))
    Z.oy = max(0, min(m, Z.oy))
    -- (v1.39.2) el desplazamiento va en unidades del marco de adentro (sin el
    -- zoom); el rango que da el juego viene con el zoom: no se usa
    clip:SetHorizontalScroll(Z.ox * zc:GetWidth())
    clip:SetVerticalScroll(Z.oy * zc:GetHeight())
    if zoomBox then
        if Z.z > 1 then zoomBox.out:Enable() else zoomBox.out:Disable() end
        if Z.z < MAXZ then zoomBox.into:Enable() else zoomBox.into:Disable() end
        zoomBox.label:SetText(Z.z > 1 and format("x%.1f", Z.z) or "")
    end
end

local pendingRefresh
local function SoonRefresh()
    if pendingRefresh then return end
    pendingRefresh = true
    H:After(0.05, function() pendingRefresh = false; ApplyZoom(); M:Refresh() end)
end

local function ZoomTo(z, atCursor)
    local clip = M.clip
    if not clip then return end
    z = max(1, min(MAXZ, z))
    if z < 1.04 then z = 1 end
    local fx, fy = CursorPos()
    local cx, cy = 0.5, 0.5
    if atCursor and fx then
        local s = clip:GetEffectiveScale()
        local x, y = GetCursorPosition()
        cx = (x / s - clip:GetLeft()) / clip:GetWidth()
        cy = (clip:GetTop() - y / s) / clip:GetHeight()
    else
        fx, fy = Z.ox + 0.5 / Z.z, Z.oy + 0.5 / Z.z
    end
    Z.z = z
    Z.ox, Z.oy = fx - cx / z, fy - cy / z
    ApplyZoom()
    SoonRefresh()
end
M.ZoomTo = ZoomTo

function M.ResetZoom()
    Z.z, Z.ox, Z.oy, Z.drag, Z.moved = 1, 0, 0, nil, false
    ApplyZoom()
end

-- arrastrar con el botón izquierdo (si se movió, no cuenta como clic)
function M.DragUpdate()
    local d = Z.drag
    if not d or not M.clip then return end
    if not IsMouseButtonDown("LeftButton") then Z.drag = nil; return end
    local s = M.clip:GetEffectiveScale()
    local x, y = GetCursorPosition()
    local dx, dy = (x - d[1]) / s / M.clip:GetWidth(), (y - d[2]) / s / M.clip:GetHeight()
    if not Z.moved and math.abs(dx) + math.abs(dy) > 0.012 then Z.moved = true end
    if Z.moved then
        Z.ox, Z.oy = d[3] - dx / Z.z, d[4] + dy / Z.z
        ApplyZoom()
    end
end

local function ZoomButtons(f)
    zoomBox = CreateFrame("Frame", nil, f)
    zoomBox:SetWidth(76); zoomBox:SetHeight(24)
    zoomBox:SetPoint("TOPRIGHT", M.clip, "TOPRIGHT", -4, -4)
    zoomBox:SetFrameLevel(WorldMapButton:GetFrameLevel() + 12)
    local function B(text, dz, x)
        local b = CreateFrame("Button", nil, zoomBox, "UIPanelButtonTemplate")
        b:SetWidth(24); b:SetHeight(22)
        b:SetPoint("RIGHT", zoomBox, "RIGHT", x, 0)
        b:SetText(text)
        b:SetScript("OnClick", function() ZoomTo(Z.z * dz, false) end)
        b:SetScript("OnEnter", function(self)
            local tt = Tooltip()
            tt:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            tt:SetText(dz > 1 and "Acercar" or "Alejar", 1, 0.82, 0)
            tt:AddLine("También con la rueda del mouse sobre el mapa. Con el mapa acercado, arrastralo para moverte.", 1, 1, 1, true)
            tt:Show()
        end)
        b:SetScript("OnLeave", function() Tooltip():Hide() end)
        return b
    end
    zoomBox.into = B("+", 1.5, 0)
    zoomBox.out = B("-", 1 / 1.5, -26)
    zoomBox.label = zoomBox:CreateFontString(nil, "OVERLAY")
    zoomBox.label:SetFont(H.FONT, 11, "OUTLINE")
    zoomBox.label:SetPoint("RIGHT", zoomBox, "RIGHT", -54, 0)
end

function M.SetupZoom(f, s)
    local W, Ht = WorldMapDetailFrame:GetWidth() * s, WorldMapDetailFrame:GetHeight() * s
    local L0 = WorldMapDetailFrame:GetFrameLevel()
    if not M.clip then
        local clip = CreateFrame("ScrollFrame", "ForeverHUDMapClip", f)
        zc = CreateFrame("Frame", nil, clip)
        zc:SetWidth(W); zc:SetHeight(Ht)
        clip:SetScrollChild(zc)
        M.clip = clip
        WorldMapButton:EnableMouseWheel(true)
        WorldMapButton:SetScript("OnMouseWheel", function(_, d) ZoomTo(Z.z * (d > 0 and 1.25 or 0.8), true) end)
        WorldMapButton:HookScript("OnMouseDown", function(_, button)
            if button == "LeftButton" and Z.z > 1 then
                local x, y = GetCursorPosition()
                Z.drag, Z.moved = { x, y, Z.ox, Z.oy }, false
            end
        end)
        local up = WorldMapButton:GetScript("OnMouseUp")
        WorldMapButton:SetScript("OnMouseUp", function(self, button, ...)
            local moved = Z.moved
            Z.drag, Z.moved = nil, false
            if moved then return end
            if up then return up(self, button, ...) end
        end)
        -- la flecha del jugador la ubica el juego sin saber del zoom: se corrige
        WorldMapButton:HookScript("OnUpdate", function()
            if Z.z == 1 or not PositionWorldMapArrowFrame then return end
            local px, py = GetPlayerMapPosition("player")
            if not px or (px == 0 and py == 0) then return end
            if px < Z.ox or px > Z.ox + 1 / Z.z or py < Z.oy or py > Z.oy + 1 / Z.z then
                ShowWorldMapArrowFrame(nil)
                return
            end
            local k = (WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size or s) * Z.z
            PositionWorldMapArrowFrame("CENTER", "WorldMapDetailFrame", "TOPLEFT",
                px * WorldMapDetailFrame:GetWidth() * k, -py * WorldMapDetailFrame:GetHeight() * k)
            ShowWorldMapArrowFrame(1)
        end)
        ZoomButtons(f)
    end
    local clip = M.clip
    clip:ClearAllPoints()
    clip:SetPoint("TOPLEFT", f, "TOPLEFT", MAP_X, -MAP_Y)
    clip:SetWidth(W); clip:SetHeight(Ht)
    zc:SetWidth(W); zc:SetHeight(Ht)
    if WorldMapDetailFrame:GetParent() ~= zc then WorldMapDetailFrame:SetParent(zc) end
    if WorldMapButton:GetParent() ~= zc then WorldMapButton:SetParent(zc) end
    WorldMapDetailFrame:ClearAllPoints()
    WorldMapDetailFrame:SetPoint("TOPLEFT", zc, "TOPLEFT", 0, 0)
    clip:SetFrameLevel(max(1, L0 - 2))
    zc:SetFrameLevel(max(1, L0 - 1))
    WorldMapDetailFrame:SetFrameLevel(L0)
    WorldMapButton:SetFrameLevel(L0 + 2)
    if layer then layer:SetFrameLevel(WorldMapButton:GetFrameLevel() + 5) end
    if coordFrame then
        coordFrame:ClearAllPoints()
        coordFrame:SetAllPoints(clip)
        coordFrame:SetFrameLevel(WorldMapButton:GetFrameLevel() + 10)
    end
    if zoomBox then zoomBox:SetFrameLevel(WorldMapButton:GetFrameLevel() + 12) end
    -- el nombre de la zona bajo el cursor (continentes): arriba de lo que se ve
    if WorldMapFrameAreaFrame and not areaBox then
        areaBox = CreateFrame("Frame", nil, f)
        areaBox:SetAllPoints(clip)
        WorldMapFrameAreaFrame:SetParent(areaBox)
        WorldMapFrameAreaFrame:SetScale(s)
        WorldMapFrameAreaFrame:ClearAllPoints()
        WorldMapFrameAreaFrame:SetPoint("TOP", areaBox, "TOP", 0, -10 / s)
    end
    if areaBox then areaBox:SetFrameLevel(WorldMapButton:GetFrameLevel() + 11) end
    ApplyZoom()
end

local guard, warned
local function ApplyWindowBody()
    local f = WorldMapFrame
    DetachBlob()
    if not blobOut then return end -- en combate, recién entrado: se arma al salir
    if WORLDMAP_SETTINGS.size ~= WORLDMAP_WINDOWED_SIZE then
        SetCVar("miniWorldMap", 1)
        WorldMap_ToggleSizeDown()
    end
    BuildWindow()
    -- "defined" primero: si no, la primera vez que Blizzard pregunta por el
    -- panel copia UIPanelWindows y vuelve a prender el modo de panel
    f:SetAttribute("UIPanelLayout-defined", true)
    f:SetAttribute("UIPanelLayout-enabled", false)
    f:SetParent(UIParent)
    if f:GetFrameStrata() ~= "HIGH" then f:SetFrameStrata("HIGH") end
    f:ClearAllPoints()
    f:SetWidth(WIN_W)
    f:SetHeight(WIN_H)
    f:SetScale(DB().mapScale or 0.95)
    local p = DB().mapPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 0, 20) end
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:SetClampRectInsets(0, 0, 0, 0)
    f:EnableKeyboard(false)
    f:EnableMouse(false) -- los clics los toman el mapa y los paneles
    if WorldMapFrame_SetOpacity then WorldMapFrame_SetOpacity(0) end
    win:SetFrameLevel(max(1, f:GetFrameLevel() - 7))
    local base = win:GetFrameLevel()
    win.list:SetFrameLevel(base + 1)
    win.items:SetFrameLevel(base + 1)
    win.desc:SetFrameLevel(base + 1)
    handle:SetFrameLevel(f:GetFrameLevel() + 2)
    -- el mapa: los puntos se miden en la escala del propio marco
    local s = WorldMapDetailFrame:GetScale()
    local ok, err = pcall(M.SetupZoom, f, s)
    if not ok then
        if not M.zoomTold then M.zoomTold = true; H:Print("|cffff4040error en el zoom del mapa:|r " .. tostring(err)) end
        if not M.clip then
            WorldMapDetailFrame:ClearAllPoints()
            WorldMapDetailFrame:SetPoint("TOPLEFT", f, "TOPLEFT", MAP_X / s, -MAP_Y / s)
        end
    end
    -- barra de arriba: continente, zona, alejar y piso
    WorldMapContinentDropDown:ClearAllPoints()
    WorldMapContinentDropDown:SetPoint("TOPLEFT", f, "TOPLEFT", -4, -32)
    WorldMapZoneDropDown:ClearAllPoints()
    WorldMapZoneDropDown:SetPoint("LEFT", WorldMapContinentDropDown, "RIGHT", -18, 0)
    WorldMapZoomOutButton:ClearAllPoints()
    WorldMapZoomOutButton:SetPoint("LEFT", WorldMapZoneDropDown, "RIGHT", -8, 2)
    WorldMapLevelDropDown:ClearAllPoints()
    WorldMapLevelDropDown:SetPoint("LEFT", WorldMapZoomOutButton, "RIGHT", -8, -2)
    for _, d in ipairs({ WorldMapContinentDropDown, WorldMapZoneDropDown, WorldMapLevelDropDown }) do HideHeader(d) end
    TakeMenu(WorldMapContinentDropDown, ContinentItems)
    TakeMenu(WorldMapZoneDropDown, ZoneItems)
    TakeMenu(WorldMapLevelDropDown, LevelItems)
    -- el cambio de capa de la ventana arrastra a su tooltip: se lo vuelve arriba
    -- de todo (si no, el mapa le tapa el fondo)
    for _, n in ipairs({ "WorldMapTooltip", "WorldMapCompareTooltip1", "WorldMapCompareTooltip2", "WorldMapCompareTooltip3" }) do
        if _G[n] then _G[n]:SetFrameStrata("TOOLTIP") end
    end
    WorldMapContinentDropDown:Show()
    WorldMapZoneDropDown:Show()
    WorldMapZoomOutButton:Show()
    WorldMapFrameCloseButton:ClearAllPoints()
    WorldMapFrameCloseButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    WorldMapFrameCloseButton:SetAlpha(1)
    HideBlizzard()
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
M.ApplyWindow = ApplyWindow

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
    if DB().enabled and not DB().single and not (H.db.skins and H.db.skins.enabled == false) then Skin() end
    local drv = CreateFrame("Frame", nil, WorldMapFrame)
    drv:SetScript("OnUpdate", OnUpdate)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("WORLD_MAP_UPDATE")
    ev:RegisterEvent("MODIFIER_STATE_CHANGED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, e)
        if e == "MODIFIER_STATE_CHANGED" then
            -- Mayús sobre una marca: más detalles
            if M.hover and M.hover.data and M.hover.data.tip then M.hover:GetScript("OnEnter")(M.hover) end
        elseif e == "PLAYER_REGEN_ENABLED" then
            if DB().single and not blobOut then ApplyWindow() end
        else
            local key = (GetCurrentMapAreaID and GetCurrentMapAreaID() or 0) .. ":" .. (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0)
            if key ~= M.zoomKey then M.zoomKey = key; if M.ResetZoom then M.ResetZoom() end end
            M:Refresh()
        end
    end)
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
    for _, fn in ipairs({ "WorldMapFrame_DisplayQuests", "WorldMapFrame_UpdateMap" }) do
        if _G[fn] then hooksecurefunc(fn, HideBlizzard) end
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
    -- Para encontrar qué cierra los menús del juego: anota en el chat quién los
    -- abre y quién los cierra (hasta el próximo /reload)
    H.commands["menus"] = function()
        if M.spying then return end
        M.spying = true
        local left = 6
        for _, e in ipairs({ "OnShow", "OnHide" }) do
            DropDownList1:HookScript(e, function()
                if left <= 0 then return end
                left = left - 1
                local st = (debugstack(2, 8, 0) or ""):gsub("Interface\\", ""):gsub("FrameXML\\", ""):gsub("%s*\n%s*", " < ")
                H:Print((e == "OnShow" and "se abrió un menú: " or "se cerró: ") .. st:sub(1, 400))
            end)
        end
        H:Print("listo: tocá ahora el botón que no abre y mandame una foto del chat.")
    end
    H.commands["notas"] = function()
        local n = 0
        for _, l in pairs(DB().notes) do n = n + #l end
        H:Print(n .. " notas en el mapa. /fhud nota texto guarda una donde estás parado.")
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud nota [texto]   - nota en el mapa del mundo donde estás parado"
end

function F:Refresh()
    if DB().enabled and not DB().single then Skin() elseif panel then H:Print("el mapa vuelve al aspecto de Blizzard con /reload.") end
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
        end, "Mapa, tus misiones, las que podés tomar, objetivos, recompensa y descripción en una ventana que se mueve y deja caminar. " ..
            "Arrastrá la barra de arriba para moverlo; Ctrl + rueda sobre esa barra para cambiar el tamaño.")
        y = y - 30
        C:Slider(p, 20, y, "Tamaño de la ventana del mapa", 0.6, 1.3, 0.05, function() return db().mapScale end,
            function(v) db().mapScale = v; if WorldMapFrame and db().single then WorldMapFrame:SetScale(v); M:Refresh() end end,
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
            end, "Muestra u oculta estos puntos en el mapa grande.")
            y = y - 26
        end
        y = y - 6
        C:Text(p, 0, y, "|cff999999/fhud nota texto guarda una nota donde estás parado; clic derecho sobre la nota la borra. " ..
            "Acá van a aparecer las próximas capas de marcas (misiones al estilo Questie, rutas de profesiones, etc.).|r")
    end } }
end
