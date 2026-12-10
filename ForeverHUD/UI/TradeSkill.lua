-- ForeverHUD - UI\TradeSkill.lua
-- Etapa 9.5c (v1.33.1): la ventana de profesiones de Blizzard, más alta y
-- menos apretada. Mismo arte y mismos botones; solo se estira:
--   * la lista muestra 13 recetas en vez de 8 (5 filas más),
--   * el detalle de la receta tiene más alto (descripción y componentes sin
--     tener que scrollear tanto).
-- El arte de Blizzard son 4 esquinas fijas (arriba y abajo); el hueco del
-- medio se rellena con una franja de las texturas de arriba.
-- (La v1.33.0 sumaba costo y cooldown en la lista; el usuario pidió sacarlo:
-- el juego ya muestra casi todo eso y lo que buscaba era ver todo más claro.)

local H = ForeverHUD
local F = {}
H:RegisterFeature("tradeskill", F)

H.defaults.tradeskill = { tall = true }
local function DB() return H.db.tradeskill end

local EXTRA_ROWS = 5            -- recetas de más en la lista
local ROW_H = 16                -- alto de cada fila (TRADE_SKILL_HEIGHT)
local LIST_EXTRA = EXTRA_ROWS * ROW_H
local DETAIL_EXTRA = 64         -- alto de más del detalle
local EXTRA = LIST_EXTRA + DETAIL_EXTRA

local applied = false

local function Apply()
    if applied or not TradeSkillFrame or not TradeSkillListScrollFrame then return end
    applied = true
    local f = TradeSkillFrame

    -- 1) Ventana más alta y relleno del medio
    f:SetHeight(512 + EXTRA)
    local function Fill(file, w, point, x)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetTexture(file)
        t:SetWidth(w)
        t:SetHeight(EXTRA)
        t:SetPoint("TOP" .. point, f, "TOP" .. point, x, -256)
        -- franja de abajo de la textura de arriba (fondo del detalle con sus bordes)
        t:SetTexCoord(0, 1, 236 / 256, 250 / 256)
        return t
    end
    Fill("Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopLeft", 256, "LEFT", 0)
    Fill("Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopRight", 128, "RIGHT", 0)

    -- 2) Lista: más filas
    local prev = _G["TradeSkillSkill" .. (TRADE_SKILLS_DISPLAYED or 8)]
    local base = TRADE_SKILLS_DISPLAYED or 8
    for i = base + 1, base + EXTRA_ROWS do
        local b = _G["TradeSkillSkill" .. i]
        if not b then
            b = CreateFrame("Button", "TradeSkillSkill" .. i, f, "TradeSkillSkillButtonTemplate")
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, 0)
        b:Hide()
        prev = b
    end
    TRADE_SKILLS_DISPLAYED = base + EXTRA_ROWS
    TradeSkillListScrollFrame:SetHeight(TradeSkillListScrollFrame:GetHeight() + LIST_EXTRA)

    -- 3) La barra horizontal y el detalle bajan; el detalle crece
    if TradeSkillHorizontalBarLeft then
        TradeSkillHorizontalBarLeft:ClearAllPoints()
        TradeSkillHorizontalBarLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 15, -221 - LIST_EXTRA)
    end
    if TradeSkillDetailScrollFrame then
        TradeSkillDetailScrollFrame:ClearAllPoints()
        TradeSkillDetailScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -234 - LIST_EXTRA)
        TradeSkillDetailScrollFrame:SetHeight(TradeSkillDetailScrollFrame:GetHeight() + DETAIL_EXTRA)
    end

    -- 4) Botones de abajo (Crear, Salir; el resto cuelga de Crear)
    if TradeSkillCreateButton then
        TradeSkillCreateButton:ClearAllPoints()
        TradeSkillCreateButton:SetPoint("CENTER", f, "TOPLEFT", 224, -422 - EXTRA)
    end
    if TradeSkillCancelButton then
        TradeSkillCancelButton:ClearAllPoints()
        TradeSkillCancelButton:SetPoint("CENTER", f, "TOPLEFT", 305, -422 - EXTRA)
    end

    if f:IsShown() and TradeSkillFrame_Update then TradeSkillFrame_Update() end
end

local function TryApply()
    if DB().tall then Apply() end
end

function F:Create()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")
    ev:SetScript("OnEvent", function(_, _, arg1)
        if arg1 == "Blizzard_TradeSkillUI" then TryApply() end
    end)
    if IsAddOnLoaded("Blizzard_TradeSkillUI") then TryApply() end
end

function F:Refresh()
    if DB().tall then
        TryApply()
    elseif applied then
        H:Print("la ventana de profesiones vuelve a su tamaño original con /reload.")
    end
end

function F:ConfigPages()
    return { { key = "tradeskill", title = "Profesiones", section = "ui", short = "Profesiones", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Ventana de profesiones")
        y = y - 24
        C:Check(p, 0, y, "Ventana más alta (13 recetas a la vista y más lugar para el detalle)",
            function() return DB().tall end, function(v)
                DB().tall = v
                F:Refresh()
            end, "Mismo aspecto de Blizzard, estirado hacia abajo. Apagado, vuelve con /reload.")
    end } }
end
