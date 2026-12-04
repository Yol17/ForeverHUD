-- ForeverHUD_Dungeons - WorldMap.lua
-- Las mismas marcas del mapa de instancia sobre el mapa del mundo de Blizzard
-- (tecla M), cuando muestra una instancia de WotLK (paso 7.4): jefes con sus
-- tips en el tooltip, entrada, escaleras, portales y trash. Un botón en la
-- esquina abre la ventana de ForeverHUD con el panel de jefes.

local D = ForeverHUDDungeons
local H = ForeverHUD
local GOLD_HEX = "|cffe6c34c"

local overlay, openBtn
local bossPool, markPool = {}, {}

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

local function Place(f, x, y)
    f:ClearAllPoints()
    f:SetPoint("CENTER", overlay, "TOPLEFT", x / 100 * overlay:GetWidth(), -y / 100 * overlay:GetHeight())
end

local function GetBoss(i)
    if bossPool[i] then return bossPool[i] end
    local f = CreateFrame("Button", nil, overlay)
    f:SetWidth(24)
    f:SetHeight(24)
    f.ring = Circle(f, 24, H.GOLD[1], H.GOLD[2], H.GOLD[3], 1, "BORDER")
    f.inner = Circle(f, 19, 0.08, 0.06, 0.03, 0.95, "ARTWORK")
    f.num = f:CreateFontString(nil, "OVERLAY")
    f.num:SetFont(H.FONT, 12, "OUTLINE")
    f.num:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.cross = f:CreateTexture(nil, "OVERLAY")
    f.cross:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    f.cross:SetWidth(18)
    f.cross:SetHeight(18)
    f.cross:SetPoint("CENTER", f, "CENTER", 0, 0)
    f:SetScript("OnEnter", function(self)
        local b, inst = self.boss, self.inst
        if not b then return end
        WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
        WorldMapTooltip:SetText(b.index .. ". " .. b.name, 1, 0.82, 0)
        if b.label then WorldMapTooltip:AddLine(b.label, 0.8, 0.8, 0.8) end
        if b.heroic then WorldMapTooltip:AddLine("Solo en heroico", 0.75, 0.45, 1) end
        if self.dead then WorldMapTooltip:AddLine("Muerto en esta visita", 0.4, 1, 0.4) end
        if D.TipText then
            for line in D.TipText(inst, b.index):gmatch("[^\n]+") do
                WorldMapTooltip:AddLine(line, 1, 1, 1, true)
            end
        end
        WorldMapTooltip:AddLine("Clic: abrir el panel de jefes de ForeverHUD", 0.6, 0.6, 0.6)
        WorldMapTooltip:Show()
    end)
    f:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)
    f:SetScript("OnClick", function(self)
        if not self.inst then return end
        H.db.dungeons.showPanel = true
        local index = self.boss.index
        WorldMapTooltip:Hide()
        if HideUIPanel then HideUIPanel(WorldMapFrame) else WorldMapFrame:Hide() end
        D:Open(self.inst, self.boss.floor)
        D.expanded = index
        D:RefreshPanel()
    end)
    bossPool[i] = f
    return f
end

local function GetMark(i)
    if markPool[i] then return markPool[i] end
    local f = CreateFrame("Button", nil, overlay)
    f:SetWidth(18)
    f:SetHeight(18)
    f.bg = Circle(f, 20, 0, 0, 0, 0.7, "BORDER")
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetWidth(16)
    f.icon:SetHeight(16)
    f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(H.FONT, 11, "OUTLINE")
    f.text:SetPoint("LEFT", f, "RIGHT", -2, 0)
    f:SetScript("OnEnter", function(self)
        local m = self.mark
        if not m then return end
        WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if m.kind == "stairs" then
            WorldMapTooltip:SetText("Escalera al piso " .. m.to, 1, 0.82, 0)
        else
            WorldMapTooltip:SetText(m.name or KIND_NAME[m.kind] or m.kind, 1, 0.82, 0)
            if m.tip then WorldMapTooltip:AddLine(m.tip, 1, 1, 1, true) end
            if m.to then WorldMapTooltip:AddLine("Lleva al piso " .. m.to, 1, 1, 1) end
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

function D:DrawWorldMap()
    if not overlay then return end
    local nb, nm = 0, 0
    local inst = ShownInstance()
    local db = DB()
    if inst and db.enabled and db.worldMapMarks ~= false and WorldMapFrame:IsShown() then
        local fl = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 1
        if fl == 0 and (GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0) == 0 then fl = 1 end
        for _, m in ipairs(self:Marks(inst)) do
            if m.floor == fl and m.x then
                nm = nm + 1
                local f = GetMark(nm)
                f.mark = m
                if m.kind == "stairs" then
                    f.icon:SetTexture(m.to > fl and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
                    f.icon:SetTexCoord(0, 1, 0, 1)
                    f.text:SetText(GOLD_HEX .. m.to .. "|r")
                else
                    f.icon:SetTexture(ICONS[m.kind] or ICONS.note)
                    if m.kind == "trash" then f.icon:SetTexCoord(0, 1, 0, 1) else f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
                    f.text:SetText("")
                end
                Place(f, m.x, m.y)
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
                if b.heroic then f.num:SetTextColor(0.8, 0.55, 1) else f.num:SetTextColor(1, 0.85, 0.3) end
                if dead then f:SetAlpha(0.5); f.cross:Show() else f:SetAlpha(1); f.cross:Hide() end
                if b.approx then f.ring:SetVertexColor(0.6, 0.6, 0.6, 1) else f.ring:SetVertexColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1) end
                Place(f, b.x, b.y)
                f:SetFrameLevel(overlay:GetFrameLevel() + 3)
                f:Show()
            end
        end
        openBtn.inst = inst
        openBtn:Show()
    else
        openBtn:Hide()
    end
    for i = nb + 1, #bossPool do bossPool[i]:Hide() end
    for i = nm + 1, #markPool do markPool[i]:Hide() end
end

function D:BuildWorldMap()
    if overlay or not WorldMapButton then return end
    overlay = CreateFrame("Frame", nil, WorldMapButton)
    overlay:SetAllPoints(WorldMapButton)
    overlay:SetFrameLevel(WorldMapButton:GetFrameLevel() + 5)

    openBtn = CreateFrame("Button", nil, overlay)
    openBtn:SetWidth(130)
    openBtn:SetHeight(20)
    openBtn:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", -6, -6)
    openBtn:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    openBtn:SetBackdropColor(0.10, 0.08, 0.04, 0.9)
    openBtn:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    local t = openBtn:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 11, "OUTLINE")
    t:SetPoint("CENTER", openBtn, "CENTER", 0, 0)
    t:SetText(GOLD_HEX .. "ForeverHUD|r: jefes")
    openBtn:SetScript("OnClick", function(self)
        if self.inst then
            H.db.dungeons.showPanel = true
            local lvl = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or nil
            if HideUIPanel then HideUIPanel(WorldMapFrame) else WorldMapFrame:Hide() end
            D:Open(self.inst, (lvl and lvl > 0) and lvl or nil)
        end
    end)
    openBtn:SetScript("OnEnter", function(self)
        WorldMapTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        WorldMapTooltip:SetText("Abrir el mapa de ForeverHUD", 1, 0.82, 0)
        WorldMapTooltip:AddLine("Con el panel de jefes, sus tips y el botín para tu clase.", 1, 1, 1, true)
        WorldMapTooltip:Show()
    end)
    openBtn:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)
    openBtn:Hide()

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("WORLD_MAP_UPDATE")
    ev:SetScript("OnEvent", function() if WorldMapFrame:IsShown() then D:DrawWorldMap() end end)
    WorldMapFrame:HookScript("OnShow", function() D:DrawWorldMap() end)
    WorldMapFrame:HookScript("OnHide", function() openBtn:Hide() end)
end
