-- ForeverHUD - UI\CharacterPanel.lua
-- Panel de personaje al estilo retail/DragonUI: el modelo queda grande (se
-- saca el cuadro de estadísticas de abajo) y a la derecha aparece una columna
-- con nivel de objeto, atributos y mejoras (cuerpo a cuerpo, distancia,
-- hechizos y defensa). Cada sección se pliega con un clic en su título.

local H = ForeverHUD
local S = H.Skin
local F = {}
H:RegisterFeature("charpanel", F)

local format, floor, max, ipairs, select = string.format, math.floor, math.max, ipairs, select

H.defaults.charpanel = { enabled = false, closed = {} }  -- v1.29.0: panel de Blizzard
local function DB() return H.db.charpanel end

local SIDE_W, ROW = 196, 14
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
    { key = "ilvl", title = "Nivel de objeto", rows = {
        { "Promedio", function() return format("|cffa335ee%.1f|r", ItemLevel()) end },
        { "GearScore", function()
            local g = H.Gear and H.Gear.Scan and H.Gear:Scan("player")
            return g and g.gs and tostring(floor(g.gs)) or "-"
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
    local y = -14
    for i, sec in ipairs(SECTIONS) do
        local h = heads[i]
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", side, "TOPLEFT", 10, y)
        h:SetPoint("TOPRIGHT", side, "TOPRIGHT", -10, y)
        local closed = IsClosed(sec.key)
        h.arrow:SetText(closed and "+" or "-")
        y = y - 22
        for j, r in ipairs(rows[i]) do
            if closed then r:Hide() else
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", side, "TOPLEFT", 14, y)
                r:SetPoint("TOPRIGHT", side, "TOPRIGHT", -14, y)
                r:Show()
                y = y - ROW
            end
        end
        y = y - 6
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
    S:Panel(side, 0, 0, 0, 0)
    S:NoBand(side)
    local c = H.GOLD
    for i, sec in ipairs(SECTIONS) do
        local h = CreateFrame("Button", nil, side)
        h:SetHeight(18)
        local bg = h:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(H.FLAT)
        bg:SetAllPoints(h)
        bg:SetGradientAlpha("HORIZONTAL", c[1], c[2], c[3], 0.35, c[1], c[2], c[3], 0.02)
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
            local l = r:CreateFontString(nil, "OVERLAY")
            l:SetFont(H.FONT, 11)
            l:SetTextColor(0.85, 0.85, 0.85)
            l:SetPoint("LEFT", r, "LEFT", 0, 0)
            l:SetText(def[1])
            r.value = r:CreateFontString(nil, "OVERLAY")
            r.value:SetFont(H.FONT, 11)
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
    Layout()
end

-- El cuadro de estadísticas de Blizzard se esconde y el modelo usa ese lugar
local function Apply()
    if not PaperDollFrame then return end
    local on = DB().enabled
    if on then Build() end
    if side then if on then side:Show() else side:Hide() end end
    if CharacterAttributesFrame then
        if on then CharacterAttributesFrame:Hide() else CharacterAttributesFrame:Show() end
    end
    if CharacterModelFrame then
        CharacterModelFrame.fhudH = CharacterModelFrame.fhudH or CharacterModelFrame:GetHeight()
        CharacterModelFrame:SetHeight(on and 302 or CharacterModelFrame.fhudH)
    end
    if type(UIPanelWindows) == "table" and type(UIPanelWindows.CharacterFrame) == "table" then
        UIPanelWindows.CharacterFrame.width = on and (384 + SIDE_W - 40) or nil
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

function F:ConfigPages()
    return { { key = "charpanel", title = "Panel de personaje", section = "ui", short = "Personaje", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Panel de personaje (tecla C)")
        y = y - 24
        C:Check(p, 0, y, "Modelo grande y columna de estadísticas a la derecha", function() return DB().enabled end, function(v)
            DB().enabled = v
            Apply()
        end, "Nivel de objeto, atributos y mejoras. Clic en el título de una sección para abrirla o plegarla (de las mejoras se ve una a la vez).")
    end } }
end
