-- ForeverHUD_Dungeons - WorldMap.lua
-- Las mismas marcas del mapa de instancia sobre el mapa del mundo de Blizzard
-- (tecla M), cuando muestra una instancia de WotLK (paso 7.4, rediseño v1.14.0):
--   - jefes, entrada, escaleras, portales y trash, siempre del mismo tamaño en
--     pantalla aunque el mapa del mundo esté achicado;
--   - botón "Jefes" en la esquina que abre una lista plegable de los jefes de
--     la instancia, con sus tips al pasar el mouse;
--   - desde la lista se abre la ventana de ForeverHUD con el panel completo.

local D = ForeverHUDDungeons
local H = ForeverHUD
local GOLD_HEX = "|cffe6c34c"
local format = string.format

local overlay, holder, toggleBtn, list, floorBar
local floorBtns = {}
local bossPool, markPool, rowPool = {}, {}, {}
local listOpen = true
local k = 1 -- escala para que todo se vea igual de grande que en el resto de la pantalla
local LIST_W = 220

local function DB() return H.db.dungeons end

local ICONS = {
    entrance = "Interface\\Icons\\Ability_Hunter_Pathfinding",
    portal   = "Interface\\Icons\\Spell_Arcane_PortalDalaran",
    trash    = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
    note     = "Interface\\Icons\\INV_Misc_Note_01",
}
local KIND_NAME = { entrance = "Entrada / salida", portal = "Portal", trash = "Trash peligroso", note = "Nota" }

local function Circle(parent, size, r, g, b, a, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    t:SetWidth(size)
    t:SetHeight(size)
    t:SetPoint("CENTER", parent, "CENTER", 0, 0)
    t:SetVertexColor(r, g, b, a or 1)
    return t
end

-- La instancia que muestra el mapa del mundo (puede no ser donde estás)
local function ShownInstance()
    local file = GetMapInfo()
    if not file or not D.byFile then return nil end
    local inst = D.byFile[file]
    if file == "TheArgentColiseum" then
        local _, kind = IsInInstance()
        inst = D.byKey[kind == "raid" and "trialofthecrusader" or "trialofthechampion"]
    end
    return inst
end

local function ShownFloor()
    local fl = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 1
    if fl == 0 and (GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0) == 0 then fl = 1 end
    return D:Alias(ShownInstance(), fl)
end

-- Posición en % del mapa; el offset va en la escala propia de la marca
local function Place(f, x, y, s)
    s = s or k
    f:SetScale(s)
    f:ClearAllPoints()
    f:SetPoint("CENTER", overlay, "TOPLEFT", x / 100 * overlay:GetWidth() / s, -y / 100 * overlay:GetHeight() / s)
end

local function OpenInForeverHUD(inst, floor, index)
    WorldMapTooltip:Hide()
    if HideUIPanel then HideUIPanel(WorldMapFrame) else WorldMapFrame:Hide() end
    H.db.dungeons.showPanel = true
    D:Open(inst, floor)
    if index then
        D.expanded = index
        D:RefreshPanel()
        if D.FlashBoss then D:FlashBoss(index) end
    end
end

local function BossTooltip(owner, inst, b, dead)
    WorldMapTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    WorldMapTooltip:SetText(b.index .. ". " .. b.name, 1, 0.82, 0)
    if b.label then WorldMapTooltip:AddLine(b.label, 0.8, 0.8, 0.8) end
    if b.heroic then WorldMapTooltip:AddLine("Solo en heroico", 0.75, 0.45, 1) end
    if dead then WorldMapTooltip:AddLine("Muerto en esta visita", 0.4, 1, 0.4) end
    if b.floor then WorldMapTooltip:AddLine("Piso " .. b.floor .. ": " .. D:FloorName(inst, b.floor), 0.8, 0.8, 0.8) end
    if D.TipText then
        WorldMapTooltip:AddLine(" ")
        for line in D.TipText(inst, b.index):gmatch("[^\n]+") do
            WorldMapTooltip:AddLine(line, 1, 1, 1, true)
        end
    end
    WorldMapTooltip:AddLine(" ")
    WorldMapTooltip:AddLine("Clic: abrir en ForeverHUD (tips completos y botín)", 0.6, 0.6, 0.6)
    WorldMapTooltip:Show()
end

---------------------------------------------------------------------------
-- Marcas
---------------------------------------------------------------------------
local function GetBoss(i)
    if bossPool[i] then return bossPool[i] end
    local f = CreateFrame("Button", nil, overlay)
    f:SetWidth(30)
    f:SetHeight(30)
    f.glow = Circle(f, 34, 0, 0, 0, 0.55, "BACKGROUND")
    f.ring = Circle(f, 28, H.GOLD[1], H.GOLD[2], H.GOLD[3], 1, "BORDER")
    f.inner = Circle(f, 22, 0.10, 0.07, 0.03, 1, "ARTWORK")
    f.num = f:CreateFontString(nil, "OVERLAY")
    f.num:SetFont(H.FONT, 14, "THICKOUTLINE")
    f.num:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.cross = f:CreateTexture(nil, "OVERLAY")
    f.cross:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    f.cross:SetWidth(22)
    f.cross:SetHeight(22)
    f.cross:SetPoint("CENTER", f, "CENTER", 0, 0)
    f:SetScript("OnEnter", function(self)
        if self.boss then
            self.ring:SetVertexColor(1, 1, 1, 1)
            BossTooltip(self, self.inst, self.boss, self.dead)
        end
    end)
    f:SetScript("OnLeave", function() WorldMapTooltip:Hide(); D:DrawWorldMap() end)
    f:SetScript("OnClick", function(self)
        if self.inst then OpenInForeverHUD(self.inst, self.boss.data.floor or self.boss.floor, self.boss.index) end
    end)
    bossPool[i] = f
    return f
end

local function GetMark(i)
    if markPool[i] then return markPool[i] end
    local f = CreateFrame("Button", nil, overlay)
    f:SetWidth(18)
    f:SetHeight(18)
    f.bg = Circle(f, 20, 0, 0, 0, 0.75, "BORDER")
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetWidth(15)
    f.icon:SetHeight(15)
    f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(H.FONT, 12, "THICKOUTLINE")
    f.text:SetPoint("LEFT", f, "RIGHT", -1, 0)
    f:SetScript("OnEnter", function(self)
        local m = self.mark
        if not m then return end
        WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if m.kind == "stairs" then
            WorldMapTooltip:SetText("Escalera al piso " .. m.to, 1, 0.82, 0)
            WorldMapTooltip:AddLine(D:FloorName(self.inst, m.to), 1, 1, 1)
        else
            WorldMapTooltip:SetText(m.name or KIND_NAME[m.kind] or m.kind, 1, 0.82, 0)
            if m.name and KIND_NAME[m.kind] then WorldMapTooltip:AddLine(KIND_NAME[m.kind], 0.7, 0.7, 0.7) end
            if m.tip then WorldMapTooltip:AddLine(m.tip, 1, 1, 1, true) end
            if m.to then WorldMapTooltip:AddLine("Lleva al piso " .. m.to .. ": " .. D:FloorName(self.inst, m.to), 1, 1, 1) end
        end
        if m.to then WorldMapTooltip:AddLine("Clic: ver ese piso", 0.6, 0.6, 0.6) end
        WorldMapTooltip:Show()
    end)
    f:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)
    f:SetScript("OnClick", function(self)
        if self.mark and self.mark.to and SetDungeonMapLevel then SetDungeonMapLevel(self.mark.to) end
    end)
    markPool[i] = f
    return f
end

---------------------------------------------------------------------------
-- Lista de jefes (plegable, arriba a la derecha)
---------------------------------------------------------------------------
local function GetRow(i)
    if rowPool[i] then return rowPool[i] end
    local b = CreateFrame("Button", nil, list)
    b:SetWidth(LIST_W - 16)
    b:SetHeight(18)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(b)
    hl:SetTexture(1, 0.85, 0.3, 0.12)
    b.stripe = b:CreateTexture(nil, "BACKGROUND")
    b.stripe:SetAllPoints(b)
    b.stripe:SetTexture(1, 1, 1, 0.04)
    b.num = b:CreateFontString(nil, "OVERLAY")
    b.num:SetFont(H.FONT, 11, "OUTLINE")
    b.num:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.num:SetWidth(22)
    b.num:SetJustifyH("RIGHT")
    b.name = b:CreateFontString(nil, "OVERLAY")
    b.name:SetFont(H.FONT, 11, "OUTLINE")
    b.name:SetPoint("LEFT", b.num, "RIGHT", 6, 0)
    b.name:SetPoint("RIGHT", b, "RIGHT", -24, 0)
    b.name:SetJustifyH("LEFT")
    b.fl = b:CreateFontString(nil, "OVERLAY")
    b.fl:SetFont(H.FONT, 10, "OUTLINE")
    b.fl:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    b:SetScript("OnEnter", function(self) if self.boss then BossTooltip(self, self.inst, self.boss, self.dead) end end)
    b:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        local bd = self.boss
        if not bd then return end
        -- Si el jefe está en otro piso, primero lleva a ese piso; si no, abre ForeverHUD
        if bd.floor and bd.floor ~= ShownFloor() and SetDungeonMapLevel then
            SetDungeonMapLevel(bd.floor)
        else
            OpenInForeverHUD(self.inst, bd.floor, bd.index)
        end
    end)
    rowPool[i] = b
    return b
end

local function DrawList(inst, fl)
    if not listOpen then list:Hide(); return end
    local y, n, dead, total = -28, 0, 0, 0
    for _, b in ipairs(D:Bosses(inst)) do
        if not b.extra then
            total = total + 1
            n = n + 1
            local r = GetRow(n)
            local isDead = D.BossDead and D.BossDead(inst, b.data)
            if isDead then dead = dead + 1 end
            r.boss, r.inst, r.dead = b, inst, isDead
            r.num:SetText(b.index .. ".")
            local here = b.floor == fl
            local color = isDead and "|cff707070" or (b.heroic and "|cffcc8cff" or (here and "|cffffffff" or "|cffa8a8a8"))
            r.name:SetText(color .. b.name .. "|r")
            if isDead then r.num:SetTextColor(0.45, 0.45, 0.45) else r.num:SetTextColor(1, 0.85, 0.3) end
            r.fl:SetText(b.floor and ((here and GOLD_HEX or "|cff808080") .. "P" .. b.floor .. "|r") or "|cff606060-|r")
            if n % 2 == 0 then r.stripe:Show() else r.stripe:Hide() end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", list, "TOPLEFT", 8, y)
            r:Show()
            y = y - 18
        end
    end
    for i = n + 1, #rowPool do rowPool[i]:Hide() end
    list.count:SetText(D.here == inst and format("%d/%d muertos", dead, total) or format("%d jefes", total))
    list.open:ClearAllPoints()
    list.open:SetPoint("TOPLEFT", list, "TOPLEFT", 8, y - 6)
    list.open.inst, list.open.floor = inst, fl
    list:SetHeight(-y + 36)
    list:Show()
end

---------------------------------------------------------------------------
-- Barra de pisos (reemplaza al desplegable de Blizzard en las instancias de WotLK)
---------------------------------------------------------------------------
local function BlizzardFloorMenu(show)
    local dd = WorldMapLevelDropDown
    if not dd then return end
    if show then
        if dd.fhudHidden then dd.fhudHidden = nil; dd:SetAlpha(1); dd:EnableMouse(true) end
    else
        dd.fhudHidden = true
        dd:SetAlpha(0)
        dd:EnableMouse(false)
        if WorldMapLevelDropDownButton then WorldMapLevelDropDownButton:EnableMouse(false) end
    end
    if show and WorldMapLevelDropDownButton then WorldMapLevelDropDownButton:EnableMouse(true) end
end

local function GetFloorBtn(i)
    if floorBtns[i] then return floorBtns[i] end
    local b = CreateFrame("Button", nil, floorBar)
    b:SetWidth(24)
    b:SetHeight(22)
    b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(H.FONT, 12, "OUTLINE")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetText(i)
    b:SetScript("OnClick", function() if SetDungeonMapLevel then SetDungeonMapLevel(i) end end)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 1, 1, 1)
        if not floorBar.inst then return end
        WorldMapTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        WorldMapTooltip:SetText("Piso " .. i .. ": " .. D:FloorName(floorBar.inst, i), 1, 0.82, 0)
        if D.here == floorBar.inst and D.hereFloor == i then WorldMapTooltip:AddLine("Estás en este piso", 0.4, 1, 0.4) end
        WorldMapTooltip:Show()
    end)
    b:SetScript("OnLeave", function() WorldMapTooltip:Hide(); D:DrawWorldMap() end)
    floorBtns[i] = b
    return b
end

local function DrawFloorBar(inst, fl)
    local n = GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0
    if inst.floorAlias then n = D:Floors(inst) end
    if n < 2 then floorBar:Hide(); BlizzardFloorMenu(n == 0); return end
    BlizzardFloorMenu(false)
    floorBar.inst = inst
    floorBar:SetScale(k)
    local x = floorBar.label:GetStringWidth() + 14
    for i = 1, n do
        local b = GetFloorBtn(i)
        b:ClearAllPoints()
        b:SetPoint("LEFT", floorBar, "LEFT", x, 0)
        x = x + 27
        local here = D.here == inst and D.hereFloor == i
        if i == fl then
            b:SetBackdropColor(0.30, 0.22, 0.06, 0.95)
            b.text:SetTextColor(1, 0.88, 0.35)
        else
            b:SetBackdropColor(0.06, 0.05, 0.04, 0.92)
            b.text:SetTextColor(0.85, 0.85, 0.85)
        end
        if here then
            b:SetBackdropBorderColor(1, 0.25, 0.2, 1)
        else
            b:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], i == fl and 1 or 0.45)
        end
        b:Show()
    end
    for i = n + 1, #floorBtns do floorBtns[i]:Hide() end
    floorBar.name:ClearAllPoints()
    floorBar.name:SetPoint("LEFT", floorBar, "LEFT", x + 6, 0)
    floorBar.name:SetText(D:FloorName(inst, fl))
    floorBar:SetWidth(x + 12 + floorBar.name:GetStringWidth() + 6)
    floorBar:Show()
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
---------------------------------------------------------------------------
function D:DrawWorldMap()
    if not overlay then return end
    local nb, nm = 0, 0
    local inst = ShownInstance()
    local db = DB()
    if inst and db.enabled and db.worldMapMarks ~= false and WorldMapFrame:IsShown() then
        k = (UIParent:GetEffectiveScale() / overlay:GetEffectiveScale()) * (db.worldMapScale or 1)
        local fl = ShownFloor()
        for _, m in ipairs(self:Marks(inst)) do
            if m.floor == fl and m.x then
                nm = nm + 1
                local f = GetMark(nm)
                f.mark, f.inst = m, inst
                if m.kind == "stairs" then
                    f.icon:SetTexture(m.to > fl and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
                    f.icon:SetTexCoord(0, 1, 0, 1)
                    f.text:SetText(GOLD_HEX .. m.to .. "|r")
                else
                    f.icon:SetTexture(ICONS[m.kind] or ICONS.note)
                    if m.kind == "trash" then f.icon:SetTexCoord(0, 1, 0, 1) else f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
                    f.text:SetText("")
                end
                -- El trash más chico y tenue, para que no tape el mapa
                if m.kind == "trash" then
                    f:SetAlpha(0.8)
                    Place(f, m.x, m.y, k * 0.8)
                else
                    f:SetAlpha(1)
                    Place(f, m.x, m.y)
                end
                f:Show()
            end
        end
        for _, b in ipairs(self:Bosses(inst)) do
            if b.floor == fl and b.x then
                nb = nb + 1
                local f = GetBoss(nb)
                f.boss, f.inst = b, inst
                local dead = self.BossDead and self.BossDead(inst, b.data)
                f.dead = dead
                f.num:SetText(b.index)
                if b.heroic then f.num:SetTextColor(0.85, 0.6, 1) else f.num:SetTextColor(1, 0.88, 0.35) end
                if dead then f:SetAlpha(0.55); f.cross:Show() else f:SetAlpha(1); f.cross:Hide() end
                if b.heroic then
                    f.ring:SetVertexColor(0.65, 0.45, 0.95, 1)
                elseif b.approx then
                    f.ring:SetVertexColor(0.6, 0.6, 0.6, 1)
                else
                    f.ring:SetVertexColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
                end
                Place(f, b.x, b.y)
                f:SetFrameLevel(overlay:GetFrameLevel() + 4)
                f:Show()
            end
        end
        holder:SetScale(k)
        holder:Show()
        DrawList(inst, fl)
        DrawFloorBar(inst, fl)
    else
        holder:Hide()
        floorBar:Hide()
        BlizzardFloorMenu(true)
    end
    for i = nb + 1, #bossPool do bossPool[i]:Hide() end
    for i = nm + 1, #markPool do markPool[i]:Hide() end
end

local function StyledButton(parent, w, h, text)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w)
    b:SetHeight(h)
    b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b:SetBackdropColor(0.16, 0.11, 0.04, 0.95)
    b:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(H.FONT, 12, "OUTLINE")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetText(text)
    b:SetScript("OnMouseDown", function(self) self.text:SetPoint("CENTER", self, "CENTER", 1, -1) end)
    b:SetScript("OnMouseUp", function(self) self.text:SetPoint("CENTER", self, "CENTER", 0, 0) end)
    return b
end

function D:BuildWorldMap()
    if overlay or not WorldMapButton then return end
    overlay = CreateFrame("Frame", nil, WorldMapButton)
    overlay:SetAllPoints(WorldMapButton)
    overlay:SetFrameLevel(WorldMapButton:GetFrameLevel() + 5)

    -- Botón y lista, con escala propia (no se achican con el mapa)
    holder = CreateFrame("Frame", nil, overlay)
    holder:SetWidth(LIST_W)
    holder:SetHeight(30)
    holder:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", -8, -8)
    holder:SetFrameLevel(overlay:GetFrameLevel() + 10)

    toggleBtn = StyledButton(holder, 118, 24, GOLD_HEX .. "ForeverHUD|r  Jefes")
    toggleBtn:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
    toggleBtn:SetScript("OnClick", function()
        listOpen = not listOpen
        DB().worldMapList = listOpen
        D:DrawWorldMap()
    end)
    toggleBtn:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(1, 1, 1, 1)
        WorldMapTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        WorldMapTooltip:SetText("Jefes de esta instancia", 1, 0.82, 0)
        WorldMapTooltip:AddLine("Mostrar u ocultar la lista. Mouse sobre un jefe: sus tips. Clic: ir a su piso o abrir ForeverHUD.", 1, 1, 1, true)
        WorldMapTooltip:Show()
    end)
    toggleBtn:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
        WorldMapTooltip:Hide()
    end)

    list = H:Panel(holder, LIST_W, 100, 12, true)
    list:SetPoint("TOPRIGHT", toggleBtn, "BOTTOMRIGHT", 0, -3)
    list:SetBackdropColor(0.03, 0.03, 0.05, 0.9)
    list:EnableMouse(true)
    list.title = list:CreateFontString(nil, "OVERLAY")
    list.title:SetFont(H.FONT, 12, "OUTLINE")
    list.title:SetPoint("TOPLEFT", list, "TOPLEFT", 10, -9)
    list.title:SetText(GOLD_HEX .. "Jefes|r")
    list.count = list:CreateFontString(nil, "OVERLAY")
    list.count:SetFont(H.FONT, 10, "OUTLINE")
    list.count:SetPoint("TOPRIGHT", list, "TOPRIGHT", -10, -10)
    list.count:SetTextColor(0.7, 0.7, 0.7)
    local line = list:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.5)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", list, "TOPLEFT", 8, -24)
    line:SetPoint("TOPRIGHT", list, "TOPRIGHT", -8, -24)
    list.open = StyledButton(list, LIST_W - 16, 20, "Abrir en ForeverHUD")
    list.open.text:SetFont(H.FONT, 11, "OUTLINE")
    list.open:SetScript("OnClick", function(self)
        if self.inst then OpenInForeverHUD(self.inst, self.floor) end
    end)

    listOpen = DB().worldMapList ~= false

    -- Barra de pisos, abajo a la izquierda adentro del mapa (arriba tapaba el
    -- cartel con el nombre de la instancia)
    floorBar = H:Panel(overlay, 200, 30, 10, true)
    floorBar:SetBackdropColor(0.03, 0.03, 0.05, 0.88)
    floorBar:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 8, 8)
    floorBar:SetFrameLevel(overlay:GetFrameLevel() + 10)
    floorBar:EnableMouse(true)
    floorBar.label = floorBar:CreateFontString(nil, "OVERLAY")
    floorBar.label:SetFont(H.FONT, 12, "OUTLINE")
    floorBar.label:SetPoint("LEFT", floorBar, "LEFT", 9, 0)
    floorBar.label:SetText(GOLD_HEX .. "Piso|r")
    floorBar.name = floorBar:CreateFontString(nil, "OVERLAY")
    floorBar.name:SetFont(H.FONT, 11, "OUTLINE")
    floorBar.name:SetTextColor(0.85, 0.85, 0.85)
    floorBar:Hide()
    -- Blizzard vuelve a mostrar su desplegable al actualizar el mapa: se oculta de nuevo
    if WorldMapLevelDropDown_Update then
        hooksecurefunc("WorldMapLevelDropDown_Update", function()
            if floorBar:IsShown() then BlizzardFloorMenu(false) end
        end)
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("WORLD_MAP_UPDATE")
    ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
    ev:SetScript("OnEvent", function() if WorldMapFrame:IsShown() then D:DrawWorldMap() end end)
    WorldMapFrame:HookScript("OnShow", function() D:DrawWorldMap() end)
    WorldMapFrame:HookScript("OnHide", function() holder:Hide(); floorBar:Hide(); BlizzardFloorMenu(true) end)
    -- El mapa del mundo cambia de tamaño (pantalla completa / ventana): redibujar
    WorldMapButton:HookScript("OnSizeChanged", function() if WorldMapFrame:IsShown() then D:DrawWorldMap() end end)
    for _, fn in ipairs({ "WorldMap_ToggleSizeUp", "WorldMap_ToggleSizeDown", "WorldMapFrame_SetFullMapView", "WorldMapFrame_SetQuestMapView" }) do
        if _G[fn] then hooksecurefunc(fn, function() if WorldMapFrame:IsShown() then D:DrawWorldMap() end end) end
    end
    holder:Hide()
end
