-- ForeverHUD - UI\Tooltips.lua
-- Tooltips mejorados: nivel de objeto (y GearScore) en los objetos,
-- GearScore y nivel de objeto promedio de cada jugador, a quien apunta la
-- unidad, nombre del jugador en el color de su clase y estilo ForeverHUD
-- (fondo oscuro con borde dorado, o del color de la calidad o la clase).
-- Solo agrega lineas y cambia colores: el tooltip de Blizzard sigue igual.

local H = ForeverHUD
local F = {}
H:RegisterFeature("tooltips", F)

local format = string.format

H.defaults.tooltip = {
    enabled = true,
    style = true,          -- fondo oscuro y borde dorado
    borderQuality = true,  -- objetos: borde del color de la calidad
    borderClass = true,    -- jugadores: borde del color de la clase
    classColor = true,     -- nombre del jugador en el color de su clase
    ilvl = true,           -- "Nivel de objeto 245" en los objetos equipables
    itemGS = false,        -- GearScore de cada objeto
    gs = true,             -- GearScore y nivel promedio de los jugadores
    spec = true,           -- spec (arbol de talentos) de los jugadores
    autoInspect = true,    -- consultar solo el equipo de los que estan cerca
    inspectCombat = false, -- tambien en combate
    target = true,         -- a quien apunta
}

local function DB() return H.db.tooltip end
local G -- H.Gear

local TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ShoppingTooltip3" }
local NOT_EQUIP = { [""] = true, INVTYPE_BAG = true, INVTYPE_AMMO = true, INVTYPE_QUIVER = true }

local st = {} -- estado del tooltip de unidad: unit, guid, gsLine, tgtLine, tgtText

local function Hex(r, g, b) return format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end

---------------------------------------------------------------------------
-- Estilo
---------------------------------------------------------------------------
local function ApplyStyle(tt)
    if not DB().enabled or not DB().style then return end
    tt:SetBackdropColor(0.04, 0.04, 0.06, 0.94)
    local b = tt.fhudBorder or H.GOLD
    tt:SetBackdropBorderColor(b[1], b[2], b[3], 1)
end

local function RestoreStyle(tt)
    local bg, bd = TOOLTIP_DEFAULT_BACKGROUND_COLOR, TOOLTIP_DEFAULT_COLOR
    if bg then tt:SetBackdropColor(bg.r, bg.g, bg.b, 1) end
    if bd then tt:SetBackdropBorderColor(bd.r, bd.g, bd.b, 1) end
end

---------------------------------------------------------------------------
-- Unidades
---------------------------------------------------------------------------
local function TargetText(unit)
    local t = unit .. "target"
    if not UnitExists(t) then return nil end
    if UnitIsUnit(t, "player") then return "Objetivo: |cffff3030¡VOS!|r" end
    local name = UnitName(t) or "?"
    if UnitIsPlayer(t) then
        local _, class = UnitClass(t)
        local c = class and RAID_CLASS_COLORS[class]
        if c then name = Hex(c.r, c.g, c.b) .. name .. "|r" end
    else
        local r, g, b = 1, 1, 1
        if UnitIsEnemy("player", t) then r, g, b = 1, 0.3, 0.3
        elseif UnitIsFriend("player", t) then r, g, b = 0.3, 1, 0.3 end
        name = Hex(r, g, b) .. name .. "|r"
    end
    return "Objetivo: " .. name
end

local function GSLine(r)
    local ir, ig, ib = G.ILvlColor(r.ilvl)
    return format("GearScore %s   |cffbbbbbbnivel de objeto|r %s%.1f|r", G.GSText(r.gs), Hex(ir, ig, ib), r.ilvl) ..
        ((r.shared and not r.items) and "  |cff777777(compartido)|r" or "")
end

local function LastLine(tt)
    return _G[tt:GetName() .. "TextLeft" .. tt:NumLines()]
end

local function OnUnit(tt)
    wipe(st)
    tt.fhudBorder = nil
    local db = DB()
    if not db.enabled then return end
    local _, unit = tt:GetUnit()
    if not unit and UnitExists("mouseover") then unit = "mouseover" end
    if not unit then return end
    st.unit, st.guid = unit, UnitGUID(unit)

    local isPlayer = UnitIsPlayer(unit)
    local _, class = UnitClass(unit)
    local cc = isPlayer and class and RAID_CLASS_COLORS[class]
    if cc and db.classColor then
        local l1 = _G[tt:GetName() .. "TextLeft1"]
        if l1 then l1:SetTextColor(cc.r, cc.g, cc.b) end
    end
    if cc and db.borderClass then tt.fhudBorder = { cc.r, cc.g, cc.b } end

    if db.target then
        local txt = TargetText(unit)
        if txt then
            tt:AddLine(txt, 1, 0.82, 0)
            st.tgtLine, st.tgtText = LastLine(tt), txt
        end
    end

    if db.gs and isPlayer then
        local r = G:Get(unit)
        if r then
            tt:AddLine(GSLine(r), 1, 0.82, 0)
            if db.spec and r.spec then tt:AddLine("Spec: " .. G.SpecText(r.spec), 1, 0.82, 0) end
        elseif db.autoInspect and CanInspect(unit) and CheckInteractDistance(unit, 1)
            and (db.inspectCombat or not InCombatLockdown()) then
            G:Request(unit, db.inspectCombat)
            tt:AddLine("GearScore |cff999999consultando...|r", 1, 0.82, 0)
            st.gsLine = LastLine(tt)
        elseif UnitInParty(unit) or UnitInRaid(unit) then
            -- Lejos pero en el grupo: se le pregunta a su ForeverHUD (si lo usa)
            if G:Ask(unit) then
                tt:AddLine("GearScore |cff999999lejos (se le pregunta a su ForeverHUD)|r", 1, 0.82, 0)
                st.gsLine = LastLine(tt)
            end
        end
    end
    ApplyStyle(tt)
    tt:Show()
end

---------------------------------------------------------------------------
-- Objetos
---------------------------------------------------------------------------
local function OnItem(tt)
    tt.fhudBorder = nil
    local db = DB()
    if not db.enabled then return end
    local _, link = tt:GetItem()
    if not link then return end
    local _, _, q, ilvl, _, _, _, _, loc = GetItemInfo(link)
    if not q then return end
    local equip = loc and not NOT_EQUIP[loc]
    if db.ilvl and equip and ilvl and ilvl > 1 and q ~= 7 then
        tt:AddLine(format("Nivel de objeto %d", ilvl), 1, 0.82, 0)
    end
    if db.itemGS and equip then
        local s = G.ItemScore(link)
        if s and s > 0 then tt:AddLine("GearScore del objeto " .. G.GSText(s), 1, 0.82, 0) end
    end
    if db.borderQuality and q >= 2 then
        local c = ITEM_QUALITY_COLORS[q]
        if c then tt.fhudBorder = { c.r, c.g, c.b } end
    end
    ApplyStyle(tt)
    tt:Show()
end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
function F:Create()
    G = H.Gear
    for _, name in ipairs(TIPS) do
        local tt = _G[name]
        if tt then
            tt:HookScript("OnTooltipSetItem", OnItem)
            tt:HookScript("OnShow", ApplyStyle)
            if tt:HasScript("OnTooltipCleared") then
                tt:HookScript("OnTooltipCleared", function(self)
                    self.fhudBorder = nil
                    if self == GameTooltip then wipe(st) end
                end)
            end
        end
    end
    GameTooltip:HookScript("OnTooltipSetUnit", OnUnit)
    GameTooltip:HookScript("OnHide", function() wipe(st) end)

    -- A quien apunta: se actualiza mientras el tooltip esta abierto
    local acc = 0
    GameTooltip:HookScript("OnUpdate", function(self, el)
        acc = acc + el
        if acc < 0.3 then return end
        acc = 0
        if not st.tgtLine or not st.unit then return end
        if not UnitExists(st.unit) or UnitGUID(st.unit) ~= st.guid then return end
        local txt = TargetText(st.unit) or "Objetivo: |cff999999ninguno|r"
        if txt ~= st.tgtText then
            st.tgtText = txt
            st.tgtLine:SetText(txt)
            self:Show()
        end
    end)

    -- Llega el equipo consultado: se completa la linea "consultando..."
    G:OnResult(function(guid, r)
        if st.gsLine and st.guid == guid and GameTooltip:IsShown() then
            st.gsLine:SetText(GSLine(r))
            st.gsLine = nil
            if DB().spec and r.spec then GameTooltip:AddLine("Spec: " .. G.SpecText(r.spec), 1, 0.82, 0) end
            GameTooltip:Show()
        end
    end)
end

function F:Refresh()
    if not DB().enabled or not DB().style then
        for _, name in ipairs(TIPS) do
            local tt = _G[name]
            if tt then RestoreStyle(tt) end
        end
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "tooltips", title = "Tooltips", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Tooltips")
        y = y - 24
        C:Check(p, 0, y, "Mejorar los tooltips", function() return db().enabled end, Set("enabled"),
            "Apagado, los tooltips quedan como los de Blizzard.")
        y = y - 26
        C:Check(p, 20, y, "Estilo ForeverHUD (fondo oscuro, borde dorado)",
            function() return db().style end, Set("style"))
        y = y - 26
        C:Check(p, 40, y, "Objetos: borde del color de la calidad",
            function() return db().borderQuality end, Set("borderQuality"))
        y = y - 26
        C:Check(p, 40, y, "Jugadores: borde del color de la clase",
            function() return db().borderClass end, Set("borderClass"))
        y = y - 32

        C:Header(p, 0, y, "Objetos")
        y = y - 24
        C:Check(p, 0, y, "Nivel de objeto", function() return db().ilvl end, Set("ilvl"),
            "El cliente 3.3.5a no lo muestra: \"Nivel de objeto 245\" en cada objeto equipable.")
        y = y - 26
        C:Check(p, 0, y, "GearScore de cada objeto", function() return db().itemGS end, Set("itemGS"),
            "Cuánto suma ese objeto a tu GearScore.")
        y = y - 32

        C:Header(p, 0, y, "Jugadores y criaturas")
        y = y - 24
        C:Check(p, 0, y, "Nombre del jugador en el color de su clase",
            function() return db().classColor end, Set("classColor"))
        y = y - 26
        C:Check(p, 0, y, "A quién está apuntando", function() return db().target end, Set("target"),
            "\"Objetivo: ¡VOS!\" en rojo si te apunta a vos. Se actualiza mientras mirás el tooltip.")
        y = y - 26
        C:Check(p, 0, y, "GearScore y nivel de objeto de los jugadores",
            function() return db().gs end, Set("gs"))
        y = y - 26
        C:Check(p, 20, y, "Y su spec (árbol de talentos y puntos)",
            function() return db().spec end, Set("spec"),
            "Se lee al inspeccionarlo, o la manda su ForeverHUD si está en tu grupo.")
        y = y - 26
        C:Check(p, 20, y, "Consultarlo solo cuando están cerca",
            function() return db().autoInspect end, Set("autoInspect"),
            "Al pasarle el mouse a un jugador a menos de 28 m, ForeverHUD inspecciona su equipo " ..
            "(de a uno, con una pausa entre consultas) y lo guarda 10 minutos. " ..
            "No toca tu ventana de inspeccionar si la tenés abierta.")
        y = y - 26
        C:Check(p, 40, y, "También en combate", function() return db().inspectCombat end, Set("inspectCombat"))
    end } }
end
