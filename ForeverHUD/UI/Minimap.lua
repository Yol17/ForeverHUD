-- ForeverHUD - UI\Minimap.lua
-- Boton en el minimapa: clic izquierdo abre la configuracion, clic derecho
-- activa o desactiva el modo mover. Shift+clic: medidor de daño.
-- Ctrl+clic: contador de oro. Alt+clic: mapa de instancia.
-- Se arrastra alrededor del minimapa.

local H = ForeverHUD
local F = {}
H:RegisterFeature("minimap", F)

local cos, sin, rad, deg, atan2 = math.cos, math.sin, math.rad, math.deg, math.atan2
local RADIUS = 80

local function DB() return H.db.minimap end

function F:Place()
    local a = rad(DB().angle or 200)
    self.btn:ClearAllPoints()
    local ms = H.features.minimapskin
    if ms and ms.IsSquare and ms:IsSquare() then
        -- minimapa cuadrado: el boton va por el borde del cuadrado
        local dx, dy = cos(a), sin(a)
        local m = math.max(math.abs(dx), math.abs(dy))
        local hw, hh = Minimap:GetWidth() / 2 + 4, Minimap:GetHeight() / 2 + 4
        self.btn:SetPoint("CENTER", Minimap, "CENTER", dx / m * hw, dy / m * hh)
        return
    end
    self.btn:SetPoint("CENTER", Minimap, "CENTER", cos(a) * RADIUS, sin(a) * RADIUS)
end

function F:Create()
    local b = CreateFrame("Button", "ForeverHUDMinimapButton", Minimap)
    b:SetWidth(31)
    b:SetHeight(31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetWidth(20)
    bg:SetHeight(20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetTexture("Interface\\AddOns\\ForeverHUD\\Media\\Icon")
    icon:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5)
    b.icon = icon

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetWidth(53)
    border:SetHeight(53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)

    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            H:SetMoveMode(not H.moveMode)
        elseif IsShiftKeyDown() and H.features.meter then
            H.features.meter:Toggle()
        elseif IsControlKeyDown() and H.features.gold then
            H.features.gold:Toggle()
        elseif IsAltKeyDown() and H.features.dungeons then
            H.features.dungeons:Toggle()
        else
            if H.Config then H.Config:Toggle() end
        end
    end)

    -- Arrastrar alrededor del minimapa
    local function Follow()
        local mx, my = Minimap:GetCenter()
        local px, py = GetCursorPosition()
        local s = Minimap:GetEffectiveScale()
        DB().angle = deg(atan2(py / s - my, px / s - mx))
        F:Place()
    end
    b:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self:SetScript("OnUpdate", Follow)
        GameTooltip:Hide()
    end)
    b:SetScript("OnDragStop", function(self)
        self:UnlockHighlight()
        self:SetScript("OnUpdate", nil)
    end)

    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("|cffe6c34cForever|rHUD  |cff999999v" .. H.version .. "|r")
        GameTooltip:AddLine("Clic izquierdo: configuración", 1, 1, 1)
        GameTooltip:AddLine("Clic derecho: modo mover", 1, 1, 1)
        GameTooltip:AddLine("Shift+clic: medidor de daño", 1, 1, 1)
        GameTooltip:AddLine("Ctrl+clic: contador de oro", 1, 1, 1)
        GameTooltip:AddLine("Alt+clic: mapa de instancia", 1, 1, 1)
        GameTooltip:AddLine("Arrastrar: mover este botón", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    self.btn = b
end

function F:Refresh()
    if not self.btn then return end
    self:Place()
    if DB().show then self.btn:Show() else self.btn:Hide() end
end

function F:ConfigPages()
    -- Su casilla va en la pagina "Interfaz" (UI\ActionBars.lua)
    return {}
end
