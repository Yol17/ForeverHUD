-- ForeverHUD - UI\Fold.lua
-- Plegado de las columnas laterales (personaje y talentos), v1.32.0.
-- Abierta: un "«" dorado arriba a la derecha de la columna la pliega.
-- Plegada: queda una barrita fina con el marco de Blizzard pegada a la
-- ventana, con "»" y el nombre en letras apiladas; clic en cualquier parte
-- de la barrita la abre. Solo usa el marco de los cuadros de diálogo y texto
-- (texturas que están en todos los clientes 3.3.5).

local H = ForeverHUD

local BAR_W = 30
H.FOLD_BAR_W = BAR_W

local BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

-- "«" arriba a la derecha de una columna abierta
function H:FoldButton(side, tip, onClick)
    local b = CreateFrame("Button", nil, side)
    b:SetWidth(20)
    b:SetHeight(18)
    b:SetPoint("TOPRIGHT", side, "TOPRIGHT", -12, -8)
    b:SetFrameLevel(side:GetFrameLevel() + 10)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("CENTER", b, "CENTER", 0, 1)
    t:SetText("«")
    b.text = t
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.text:SetTextColor(1, 0.82, 0)
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function()
        PlaySound("igMainMenuOptionCheckBoxOn")
        onClick()
    end)
    return b
end

-- Barrita de la columna plegada
function H:FoldBar(parent, window, label, tip, onClick)
    local bar = CreateFrame("Button", nil, parent)
    bar:SetWidth(BAR_W)
    bar:SetPoint("TOPLEFT", window, "TOPRIGHT", -36, -14)
    bar:SetPoint("BOTTOMLEFT", window, "BOTTOMRIGHT", -36, 78)
    bar:SetBackdrop(BACKDROP)
    bar:SetBackdropColor(1, 1, 1, 1)
    bar:SetFrameStrata("HIGH")
    bar:SetFrameLevel(40)

    local arrow = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    arrow:SetPoint("TOP", bar, "TOP", 0, -10)
    arrow:SetText("»")
    bar.arrow = arrow

    -- nombre en letras apiladas (en 3.3.5 el texto no se puede girar)
    local up = string.upper and label:upper() or label
    up = up:gsub("á", "Á"):gsub("é", "É"):gsub("í", "Í"):gsub("ó", "Ó"):gsub("ú", "Ú")
    local letters = {}
    for ch in up:gmatch("[%z\1-\127\194-\244][\128-\191]*") do letters[#letters + 1] = ch end
    local txt = bar:CreateFontString(nil, "OVERLAY")
    txt:SetFont(H.FONT, 10)
    txt:SetTextColor(1, 0.82, 0)
    txt:SetPoint("TOP", arrow, "BOTTOM", 0, -8)
    txt:SetJustifyH("CENTER")
    txt:SetSpacing(1)
    txt:SetText(table.concat(letters, "\n"))
    bar.label = txt

    local hl = bar:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(H.FLAT)
    hl:SetVertexColor(1, 0.82, 0, 0.08)
    hl:SetPoint("TOPLEFT", 4, -4)
    hl:SetPoint("BOTTOMRIGHT", -4, 4)

    bar:SetScript("OnEnter", function(self)
        self.arrow:SetTextColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function(self)
        self.arrow:SetTextColor(1, 0.82, 0)
        GameTooltip:Hide()
    end)
    bar:SetScript("OnClick", function()
        PlaySound("igMainMenuOptionCheckBoxOn")
        onClick()
    end)
    bar:Hide()
    return bar
end
