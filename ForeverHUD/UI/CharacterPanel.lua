-- ForeverHUD - UI\CharacterPanel.lua
-- Panel de personaje (tecla C).
-- Etapa 9.5a (v1.30.0): el panel de Blizzard queda igual y a la derecha se
-- suma una columna con el marco de Blizzard: nivel de objeto y GearScore,
-- atributos y mejoras (cuerpo a cuerpo, distancia, hechizos y defensa), y un
-- botón BiS arriba del modelo. Cada sección se pliega con un clic en su título.
-- El rediseño anterior (modelo grande, sin el cuadro de abajo, estilo dorado)
-- sigue como opción: charpanel.enabled.

local H = ForeverHUD
local S = H.Skin
local F = {}
H:RegisterFeature("charpanel", F)

local format, floor, max, ipairs, select = string.format, math.floor, math.max, ipairs, select

H.defaults.charpanel = {
    enabled = false,   -- rediseño anterior (modelo grande y estilo dorado); v1.29.0: apagado
    side = true,       -- columna de estadísticas con el marco de Blizzard
    hideBlizzStats = true, -- con la columna, sin el cuadro de estadísticas de abajo (no repetir datos)
    bisButton = true,  -- botón Lista BiS
    collapsed = false, -- columna plegada (botón de flecha arriba a la derecha del panel)
    closed = {},
}
local function DB() return H.db.charpanel end

local SIDE_W, ROW, HEAD_STEP, GAP = 204, 13, 20, 4
local side, rows, heads = nil, {}, {}
local _, CLASS = UnitClass("player")

-- De las mejoras (cuerpo a cuerpo, distancia, hechizos, defensa) se ve una
-- sola a la vez, para que la columna no pase el alto de la ventana. La de
-- entrada sale de la clase y de la rama con más puntos.
local ENH = { melee = true, ranged = true, spell = true, defense = true }
local BY_TAB = {
    PALADIN = { "spell", "defense", "melee" }, DRUID = { "spell", "melee", "spell" },
    SHAMAN = { "spell", "melee", "spell" }, WARRIOR = { "melee", "melee", "defense" },
}
local BY_CLASS = { HUNTER = "ranged", MAGE = "spell", WARLOCK = "spell", PRIEST = "spell" }
local function DefaultEnh()
    if BY_CLASS[CLASS] then return BY_CLASS[CLASS] end
    local t = BY_TAB[CLASS]
    if t and GetTalentTabInfo then
        local best, bi = -1, 1
        for i = 1, 3 do
            local _, _, spent = GetTalentTabInfo(i)
            if (spent or 0) > best then best, bi = spent or 0, i end
        end
        return t[bi]
    end
    return "melee"
end

local function Pct(v) return format("%.2f%%", v or 0) end
local function Rating(cr) return (GetCombatRatingBonus and cr and GetCombatRatingBonus(cr)) or 0 end

local function ItemLevel()
    local sum, n = 0, 0
    local twoHand
    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink("player", slot)
            if link then
                local _, _, _, ilvl, _, _, _, _, equip = GetItemInfo(link)
                if ilvl then
                    sum, n = sum + ilvl, n + 1
                    if slot == 16 and equip == "INVTYPE_2HWEAPON" then twoHand = ilvl end
                end
            end
        end
    end
    -- un arma a dos manos sin mano izquierda cuenta doble, como en retail
    if twoHand and not GetInventoryItemLink("player", 17) then sum, n = sum + twoHand, n + 1 end
    if n == 0 then return 0 end
    return sum / max(n, 16)
end

local function SpellMax(fn)
    local best = 0
    for school = 2, 7 do best = max(best, fn(school) or 0) end
    return best
end

-- Cada sección: título y filas { etiqueta, función que devuelve el texto }
local SECTIONS = {
    { key = "ilvl", title = "Nivel y GearScore", rows = {
        { "Nivel de objeto", function()
            local G = H.Gear
            local g = G and G.Mine and G:Mine()
            local il = (g and g.ilvl and g.ilvl > 0) and g.ilvl or ItemLevel()
            if G and G.ILvlColor then
                local r, gg, b = G.ILvlColor(il)
                return format("|cff%02x%02x%02x%.1f|r", r * 255, gg * 255, b * 255, il)
            end
            return format("%.1f", il)
        end },
        { "GearScore", function()
            local G = H.Gear
            local g = G and G.Mine and G:Mine()
            if not g or not g.gs then return "-" end
            return G.GSText and G.GSText(floor(g.gs)) or tostring(floor(g.gs))
        end },
    } },
    { key = "attr", title = "Atributos", rows = {
        { SPELL_STAT1_NAME or "Fuerza", function() return tostring(select(2, UnitStat("player", 1))) end },
        { SPELL_STAT2_NAME or "Agilidad", function() return tostring(select(2, UnitStat("player", 2))) end },
        { SPELL_STAT3_NAME or "Aguante", function() return tostring(select(2, UnitStat("player", 3))) end },
        { SPELL_STAT4_NAME or "Intelecto", function() return tostring(select(2, UnitStat("player", 4))) end },
        { SPELL_STAT5_NAME or "Espíritu", function() return tostring(select(2, UnitStat("player", 5))) end },
        { ARMOR or "Armadura", function() return tostring(select(2, UnitArmor("player"))) end },
    } },
    { key = "melee", title = "Cuerpo a cuerpo", rows = {
        { "Poder de ataque", function()
            local b, p, n = UnitAttackPower("player"); return tostring(b + p + n)
        end },
        { "Daño", function()
            local lo, hi = UnitDamage("player"); return format("%d - %d", lo or 0, hi or 0)
        end },
        { "Velocidad", function()
            local mh, oh = UnitAttackSpeed("player")
            return oh and format("%.2f / %.2f", mh, oh) or format("%.2f", mh or 0)
        end },
        { "Golpe", function() return Pct(Rating(CR_HIT_MELEE)) end },
        { "Crítico", function() return Pct(GetCritChance()) end },
        { "Celeridad", function() return Pct(Rating(CR_HASTE_MELEE)) end },
        { "Pericia", function() return tostring((GetExpertise and GetExpertise()) or 0) end },
        { "Penetración arm.", function() return Pct(GetArmorPenetration and GetArmorPenetration() or 0) end },
    } },
    { key = "ranged", title = "A distancia", rows = {
        { "Poder de ataque", function()
            local b, p, n = UnitRangedAttackPower("player"); return tostring((b or 0) + (p or 0) + (n or 0))
        end },
        { "Daño", function()
            local _, lo, hi = UnitRangedDamage("player"); return format("%d - %d", lo or 0, hi or 0)
        end },
        { "Velocidad", function() return format("%.2f", (UnitRangedDamage("player")) or 0) end },
        { "Golpe", function() return Pct(Rating(CR_HIT_RANGED)) end },
        { "Crítico", function() return Pct(GetRangedCritChance()) end },
        { "Celeridad", function() return Pct(Rating(CR_HASTE_RANGED)) end },
    } },
    { key = "spell", title = "Hechizos", rows = {
        { "Poder con hechizos", function() return tostring(SpellMax(GetSpellBonusDamage)) end },
        { "Sanación", function() return tostring(GetSpellBonusHealing and GetSpellBonusHealing() or 0) end },
        { "Golpe", function() return Pct(Rating(CR_HIT_SPELL)) end },
        { "Crítico", function() return Pct(SpellMax(GetSpellCritChance)) end },
        { "Celeridad", function() return Pct(Rating(CR_HASTE_SPELL)) end },
        { "Maná cada 5 s", function()
            local base, cast = GetManaRegen()
            return format("%d / %d", floor((base or 0) * 5), floor((cast or 0) * 5))
        end },
    } },
    { key = "defense", title = "Defensa", rows = {
        { "Defensa", function() local b, m = UnitDefense("player"); return tostring((b or 0) + (m or 0)) end },
        { "Esquivar", function() return Pct(GetDodgeChance()) end },
        { "Parar", function() return Pct(GetParryChance()) end },
        { "Bloquear", function() return Pct(GetBlockChance()) end },
        { "Temple", function() return tostring(GetCombatRating and GetCombatRating(CR_CRIT_TAKEN_MELEE or 15) or 0) end },
    } },
}

-- Tooltip de cada fila: se usa la misma función de Blizzard que llena el
-- cuadro de estadísticas (PaperDollFrame_Set...), sobre un marco invisible
-- del tamaño de la fila, así el tooltip dice lo mismo que el del juego.
local function B(fn, ...)
    local args = { ... }
    return function(f)
        local g = _G[fn]
        if not g then return false end
        g(f, unpack(args))
        return true
    end
end
local BLIZZ = {
    attr = { B("PaperDollFrame_SetStat", 1), B("PaperDollFrame_SetStat", 2), B("PaperDollFrame_SetStat", 3),
        B("PaperDollFrame_SetStat", 4), B("PaperDollFrame_SetStat", 5), B("PaperDollFrame_SetArmor", "player") },
    melee = { B("PaperDollFrame_SetAttackPower", "player"), B("PaperDollFrame_SetDamage", "player"),
        B("PaperDollFrame_SetAttackSpeed", "player"), B("PaperDollFrame_SetRating", CR_HIT_MELEE),
        B("PaperDollFrame_SetMeleeCritChance"), B("PaperDollFrame_SetRating", CR_HASTE_MELEE),
        B("PaperDollFrame_SetExpertise", "player"),
        function(f)
            if PaperDollFrame_SetArmorPenetration then PaperDollFrame_SetArmorPenetration(f); return true end
            if PaperDollFrame_SetRating and CR_ARMOR_PENETRATION then PaperDollFrame_SetRating(f, CR_ARMOR_PENETRATION); return true end
            return false
        end },
    ranged = { B("PaperDollFrame_SetRangedAttackPower", "player"), B("PaperDollFrame_SetRangedDamage", "player"),
        B("PaperDollFrame_SetRangedAttackSpeed", "player"), B("PaperDollFrame_SetRating", CR_HIT_RANGED),
        B("PaperDollFrame_SetRangedCritChance"), B("PaperDollFrame_SetRating", CR_HASTE_RANGED) },
    spell = { B("PaperDollFrame_SetSpellBonusDamage"), B("PaperDollFrame_SetSpellBonusHealing"),
        B("PaperDollFrame_SetRating", CR_HIT_SPELL), B("PaperDollFrame_SetSpellCritChance"),
        B("PaperDollFrame_SetRating", CR_HASTE_SPELL), B("PaperDollFrame_SetManaRegen") },
    defense = { B("PaperDollFrame_SetDefense", "player"), B("PaperDollFrame_SetDodge"), B("PaperDollFrame_SetParry"),
        B("PaperDollFrame_SetBlock"), B("PaperDollFrame_SetResilience") },
}
local EXTRA_TIP = {
    ilvl = {
        "Promedio de las 17 ranuras (la camisa y el tabardo no cuentan; una vacía cuenta 0 y un arma de dos manos sin " ..
            "mano izquierda cuenta doble).",
        "GearScore con la fórmula clásica de 3.3.5a: cada objeto suma según su nivel, su calidad y su ranura. " ..
            "El número de arriba de cada objeto es lo que suma ese objeto.",
    },
}

local proxyN = 0
local function RowEnter(r)
    local set = r.blizz
    if set then
        if not r.proxy then
            proxyN = proxyN + 1
            local ok, f = pcall(CreateFrame, "Frame", "ForeverHUDStatTip" .. proxyN, r, "StatFrameTemplate")
            if ok and f then
                f:SetAllPoints(r)
                f:EnableMouse(false)
                local n = f:GetName()
                for _, part in ipairs({ "Label", "StatText" }) do
                    local fs = _G[n .. part]
                    if fs then fs:SetAlpha(0) end
                end
                r.proxy = f
            else
                r.blizz = nil
            end
        end
        local f = r.proxy
        if f then
            f.tooltip, f.tooltip2 = nil, nil
            local ok, done = pcall(set, f)
            local onEnter = f:GetScript("OnEnter")
            if ok and done and onEnter then
                local shown = pcall(onEnter, f)
                if shown and GameTooltip:IsShown() and GameTooltip:IsOwned(f) then return end
            end
        end
    end
    -- Sin tooltip de Blizzard: el propio
    GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
    GameTooltip:SetText(r.label:GetText() or "", 1, 0.82, 0)
    if r.value:GetText() then GameTooltip:AddLine(r.value:GetText(), 1, 1, 1) end
    if r.extra then GameTooltip:AddLine(r.extra, 1, 1, 1, true) end
    GameTooltip:Show()
end

local function IsClosed(key)
    if ENH[key] then
        local open = DB().enh
        if open == nil then open = DefaultEnh() end
        return open ~= key
    end
    return DB().closed[key] and true or false
end

local function Layout()
    if not side then return end
    local blizz = not DB().enabled
    local pad = blizz and 14 or 10
    local y = blizz and -16 or -14
    for i, sec in ipairs(SECTIONS) do
        local h = heads[i]
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", side, "TOPLEFT", pad, y)
        h:SetPoint("TOPRIGHT", side, "TOPRIGHT", -pad, y)
        local closed = IsClosed(sec.key)
        h.arrow:SetText(closed and "+" or "-")
        y = y - HEAD_STEP
        for j, r in ipairs(rows[i]) do
            if closed then r:Hide() else
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", side, "TOPLEFT", pad + 4, y)
                r:SetPoint("TOPRIGHT", side, "TOPRIGHT", -(pad + 4), y)
                r:Show()
                y = y - ROW
            end
        end
        y = y - GAP
    end
end

local function Update()
    if not side or not side:IsVisible() then return end
    for i, sec in ipairs(SECTIONS) do
        if not IsClosed(sec.key) then
            for j, def in ipairs(sec.rows) do
                local ok, v = pcall(def[2])
                rows[i][j].value:SetText(ok and v or "-")
            end
        end
    end
end

local pending
local function Queue()
    if pending then return end
    pending = true
    H:After(0.2, function() pending = false; Update() end)
end

local function Build()
    if side or not PaperDollFrame or not CharacterFrame then return end
    side = CreateFrame("Frame", "ForeverHUDCharacterStats", PaperDollFrame)
    side:SetWidth(SIDE_W)
    side:SetPoint("TOPLEFT", CharacterFrame, "TOPRIGHT", -36, -14)
    side:SetPoint("BOTTOMLEFT", CharacterFrame, "BOTTOMRIGHT", -36, 78)
    side:EnableMouse(true)
    if DB().enabled then
        S:Panel(side, 0, 0, 0, 0)
        S:NoBand(side)
    else
        -- marco de Blizzard (el de los cuadros de diálogo)
        side:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
    end
    local blizz = not DB().enabled
    local c = H.GOLD
    for i, sec in ipairs(SECTIONS) do
        local h = CreateFrame("Button", nil, side)
        h:SetHeight(18)
        local bg = h:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(H.FLAT)
        bg:SetAllPoints(h)
        if blizz then
            bg:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 0.22, 1, 0.82, 0, 0)
        else
            bg:SetGradientAlpha("HORIZONTAL", c[1], c[2], c[3], 0.35, c[1], c[2], c[3], 0.02)
        end
        local t = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("LEFT", h, "LEFT", 6, 0)
        t:SetText(sec.title)
        h.arrow = h:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        h.arrow:SetPoint("RIGHT", h, "RIGHT", -6, 0)
        local hl = h:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture(H.FLAT)
        hl:SetVertexColor(1, 1, 1, 0.08)
        hl:SetAllPoints(h)
        h:SetScript("OnClick", function()
            if ENH[sec.key] then
                DB().enh = IsClosed(sec.key) and sec.key or false
            else
                DB().closed[sec.key] = not IsClosed(sec.key)
            end
            Layout()
            Update()
        end)
        heads[i] = h
        rows[i] = {}
        for j, def in ipairs(sec.rows) do
            local r = CreateFrame("Frame", nil, side)
            r:SetHeight(ROW)
            r:EnableMouse(true)
            r.blizz = BLIZZ[sec.key] and BLIZZ[sec.key][j]
            r.extra = EXTRA_TIP[sec.key] and EXTRA_TIP[sec.key][j]
            r:SetScript("OnEnter", RowEnter)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
            local l = r:CreateFontString(nil, "OVERLAY")
            l:SetFont(H.FONT, 11)
            if blizz then l:SetTextColor(1, 0.82, 0) else l:SetTextColor(0.85, 0.85, 0.85) end
            l:SetPoint("LEFT", r, "LEFT", 0, 0)
            l:SetText(def[1])
            r.label = l
            r.value = r:CreateFontString(nil, "OVERLAY")
            r.value:SetFont(H.FONT, 11)
            r.value:SetTextColor(1, 1, 1)
            r.value:SetPoint("RIGHT", r, "RIGHT", 0, 0)
            if j % 2 == 0 then
                local z = r:CreateTexture(nil, "BACKGROUND")
                z:SetTexture(H.FLAT)
                z:SetVertexColor(1, 1, 1, 0.04)
                z:SetPoint("TOPLEFT", -4, 0)
                z:SetPoint("BOTTOMRIGHT", 4, 0)
            end
            rows[i][j] = r
        end
    end
    side:SetScript("OnShow", function() Layout(); Update() end)
    -- Que no la tapen los marcos de grupo ni otras cosas de la pantalla
    side:SetFrameStrata("HIGH")
    side:SetFrameLevel(40)
    side:HookScript("OnShow", function(self) self:SetFrameStrata("HIGH") end)
    Layout()
end

-- Botón de flecha para plegar y desplegar la columna
local toggle
local Apply
local function ToggleButton()
    if toggle or not CharacterFrame then return toggle end
    -- Botón de Blizzard al lado de la X (el de achicar/agrandar del mapa)
    toggle = CreateFrame("Button", "ForeverHUDCharacterStatsToggle", PaperDollFrame)
    toggle:SetWidth(32)
    toggle:SetHeight(32)
    toggle:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    local close = CharacterFrameCloseButton
    if close then
        toggle:SetPoint("RIGHT", close, "LEFT", 8, 0)
    else
        toggle:SetPoint("TOPRIGHT", CharacterFrame, "TOPRIGHT", -56, -8)
    end
    toggle:SetFrameStrata(CharacterFrame:GetFrameStrata())
    toggle:SetFrameLevel((close and close:GetFrameLevel() or CharacterFrame:GetFrameLevel()) + 1)
    toggle:SetScript("OnClick", function()
        DB().collapsed = not DB().collapsed
        PlaySound("igMainMenuOptionCheckBoxOn")
        Apply()
    end)
    toggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(DB().collapsed and "Mostrar estadísticas" or "Plegar estadísticas", 1, 0.82, 0)
        GameTooltip:AddLine("Muestra u oculta la columna de la derecha. Plegada, vuelve el cuadro de estadísticas de Blizzard.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return toggle
end

local function PaintToggle()
    if not toggle then return end
    -- abierta: botón de achicar; plegada: botón de agrandar. Esas texturas no
    -- están en todos los clientes 3.3.5: se prueban con una textura oculta
    -- (SetTexture devuelve nil si el archivo no existe) y, si faltan, se usan
    -- las flechas del libro de hechizos.
    local base = DB().collapsed and "Interface\Buttons\UI-Panel-BiggerButton-" or "Interface\Buttons\UI-Panel-SmallerButton-"
    toggle.probe = toggle.probe or toggle:CreateTexture(nil, "BACKGROUND")
    toggle.probe:Hide()
    if not toggle.probe:SetTexture(base .. "Up") then
        base = DB().collapsed and "Interface\Buttons\UI-SpellbookIcon-PrevPage-" or "Interface\Buttons\UI-SpellbookIcon-NextPage-"
    end
    toggle:SetNormalTexture(base .. "Up")
    toggle:SetPushedTexture(base .. "Down")
    toggle:SetDisabledTexture(base .. "Disabled")
end

-- Botón BiS abajo de la columna (con la columna apagada, arriba del modelo)
local bisBtn
local function BiSButton()
    if bisBtn then return bisBtn end
    if not side and not CharacterModelFrame then return nil end
    bisBtn = CreateFrame("Button", "ForeverHUDCharacterBiS", PaperDollFrame, "UIPanelButtonTemplate")
    bisBtn:SetHeight(22)
    bisBtn:SetText("Lista BiS")
    bisBtn:SetScript("OnClick", function()
        local Bi = H.features.bis
        if Bi and Bi.Toggle then Bi:Toggle() end
    end)
    bisBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Lista BiS", 1, 0.82, 0)
        GameTooltip:AddLine("Los mejores objetos de tu spec para cada ranura, con lo que ya tenés y dónde cae lo que te falta. " ..
            "También: /fhud bis", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    bisBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return bisBtn
end

local function PlaceBiS()
    if not bisBtn then return end
    bisBtn:ClearAllPoints()
    if side and side:IsShown() then
        bisBtn:SetParent(side)
        bisBtn:SetWidth(SIDE_W - 60)
        bisBtn:SetPoint("BOTTOM", side, "BOTTOM", 0, 16)
        bisBtn:SetFrameLevel(side:GetFrameLevel() + 5)
    elseif toggle and toggle:IsShown() then
        -- plegada: sin botón (queda en la columna)
        bisBtn:Hide()
        return
    else
        bisBtn:SetParent(PaperDollFrame)
        bisBtn:SetWidth(80)
        bisBtn:SetPoint("TOPLEFT", CharacterModelFrame, "TOPLEFT", 60, -4)
        bisBtn:SetFrameLevel(CharacterModelFrame:GetFrameLevel() + 6)
    end
    bisBtn:SetText("Lista BiS")
end

-- Rediseño (enabled): el cuadro de estadísticas de Blizzard se esconde y el
-- modelo usa ese lugar. Columna sola (side): el panel de Blizzard no se toca.
Apply = function()
    if not PaperDollFrame then return end
    local redesign = DB().enabled
    local hasSide = redesign or DB().side
    local wantSide = hasSide and not DB().collapsed
    if hasSide then
        ToggleButton()
        if toggle then toggle:Show() end
    elseif toggle then
        toggle:Hide()
    end
    if wantSide then Build() end
    if side then if wantSide then side:Show(); Layout(); Update() else side:Hide() end end
    if toggle and hasSide then PaintToggle() end
    if DB().bisButton then
        local b = BiSButton()
        if b then b:Show(); PlaceBiS() end
    elseif bisBtn then
        bisBtn:Hide()
    end
    -- Con la columna, el cuadro de estadísticas de abajo repetiría los mismos
    -- datos: se esconde y el modelo usa ese lugar
    local on = redesign or (wantSide and DB().hideBlizzStats)
    if CharacterAttributesFrame then
        if on then CharacterAttributesFrame:Hide() else CharacterAttributesFrame:Show() end
    end
    if CharacterModelFrame then
        CharacterModelFrame.fhudH = CharacterModelFrame.fhudH or CharacterModelFrame:GetHeight()
        CharacterModelFrame:SetHeight(on and 302 or CharacterModelFrame.fhudH)
    end
    if type(UIPanelWindows) == "table" and type(UIPanelWindows.CharacterFrame) == "table" then
        UIPanelWindows.CharacterFrame.width = wantSide and (384 + SIDE_W - 40) or nil
    end
end

function F:Create()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_STATS", "UNIT_AURA", "UNIT_ATTACK_POWER", "UNIT_RANGED_ATTACK_POWER",
        "UNIT_ATTACK_SPEED", "UNIT_DAMAGE", "UNIT_RESISTANCES", "COMBAT_RATING_UPDATE",
        "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED", "PLAYER_DAMAGE_DONE_MODS", "SKILL_LINES_CHANGED" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, e, unit)
        if unit and type(unit) == "string" and unit ~= "player" and e:sub(1, 5) == "UNIT_" then return end
        Queue()
    end)
    if PaperDollFrame then
        PaperDollFrame:HookScript("OnShow", function() Apply(); Queue() end)
    end
    Apply()
end

function F:Refresh() Apply() end

-- /fhud columna: pliega o despliega la columna del personaje y la de talentos
H.commands["columna"] = function()
    DB().collapsed = not DB().collapsed
    local t = H.db.talentside
    if t then t.collapsed = DB().collapsed end
    Apply()
    local T = H.features.talentside
    if T and T.Refresh then T:Refresh() end
    H:Print(DB().collapsed and "columnas plegadas." or "columnas abiertas.")
end
H.commandHelp[#H.commandHelp + 1] = "  /fhud columna        - pliega o abre la columna del personaje y la de talentos"

function F:ConfigPages()
    return { { key = "charpanel", title = "Panel de personaje", section = "ui", short = "Personaje", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Panel de personaje (tecla C)")
        y = y - 24
        C:Check(p, 0, y, "Columna de estadísticas a la derecha", function() return DB().side end, function(v)
            DB().side = v
            Apply()
        end, "Nivel de objeto, GearScore, atributos y mejoras, con el marco de Blizzard. Clic en el título de una sección " ..
            "para abrirla o plegarla (de las mejoras se ve una a la vez).")
        y = y - 26
        C:Check(p, 20, y, "Sin el cuadro de estadísticas de abajo (no repetir datos)", function() return DB().hideBlizzStats end, function(v)
            DB().hideBlizzStats = v
            Apply()
        end, "El modelo usa ese lugar. Pasá el mouse por cada fila de la columna para ver el detalle, como en el cuadro de Blizzard.")
        y = y - 26
        C:Check(p, 0, y, "Botón Lista BiS", function() return DB().bisButton end, function(v)
            DB().bisButton = v
            Apply()
        end, "Abre la lista BiS de tu spec (lo mismo que /fhud bis).")
        y = y - 26
        C:Check(p, 0, y, "Rediseño anterior (modelo grande y estilo dorado)", function() return DB().enabled end, function(v)
            DB().enabled = v
            Apply()
            H:Print("el aspecto de la columna cambia del todo con /reload.")
        end, "El de la v1.28: sin el cuadro de estadísticas de abajo y con el modelo más alto.")
        y = y - 34
        C:Text(p, 0, y, "|cff999999El nivel de objeto y el GearScore sobre cada objeto se configuran en la página Equipo.|r")
    end } }
end
