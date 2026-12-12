-- ForeverHUD - Combat\RaidCooldowns.lua
-- Cooldowns de la banda (etapa 8b, paso 8b.3): quien tiene listo y quien ya uso
-- Heroismo, Renacer, Supresion de dolor, Espiritu guardian, los muros de los
-- tanques, etc. Se leen del registro de combate (lanzamientos de la gente del
-- grupo o la banda), sin otros addons. Los tiempos son los de base: algun
-- talento o glifo puede bajarlos un poco.

local H = ForeverHUD
local F = {}
H:RegisterFeature("raidcds", F)

local floor, format, max, min = math.floor, string.format, math.max, math.min

H.defaults.pos.raidcds = { "TOPLEFT", "TOPLEFT", 240, -250 }
H.defaults.raidcds = {
    enabled = true,
    party = false,        -- tambien en grupo de 5
    showReady = true,     -- mostrar los que estan listos (si no, solo los que estan en recarga)
    maxRows = 20,
    width = 210,
    scale = 1,
    cats = { raid = true, rez = true, ext = true, tank = true, util = false },
    off = {},             -- [clave] = true: cooldowns apagados uno por uno
    saved = {},           -- recargas en curso, para que sobrevivan a /reload: ["guid:clave"] = fin (time())
}

local function DB() return H.db.raidcds end

local CATS = {
    { key = "raid", name = "Banda" },
    { key = "rez",  name = "Resurrección" },
    { key = "ext",  name = "Externos" },
    { key = "tank", name = "Tanques" },
    { key = "util", name = "Utilidad" },
}

-- Cooldowns: id (para nombre e icono, en el idioma del cliente), recarga en
-- segundos, clase y, si sale de un talento, el arbol que lo tiene (tab).
-- ids: otros rangos o versiones del mismo (se reconocen por nombre igual).
local DEFS = {
    -- Banda
    { key = "hero",   id = 32182, ids = { 2825 }, cd = 600, class = "SHAMAN", cat = "raid" },
    { key = "tide",   id = 16190, cd = 300, class = "SHAMAN", cat = "raid", tab = 3 },
    { key = "dhymn",  id = 64843, cd = 480, class = "PRIEST", cat = "raid" },
    { key = "hope",   id = 64901, cd = 360, class = "PRIEST", cat = "raid" },
    { key = "aura",   id = 31821, cd = 120, class = "PALADIN", cat = "raid", tab = 1 },
    { key = "dsac",   id = 64205, cd = 120, class = "PALADIN", cat = "raid", tab = 2 },
    { key = "tranq",  id = 48447, cd = 480, class = "DRUID", cat = "raid" },
    -- Resurreccion en combate
    { key = "rebirth", id = 48477, ids = { 20484, 20739, 20742, 20747, 20748, 26994 }, cd = 600, class = "DRUID", cat = "rez" },
    { key = "raise",  id = 61999, cd = 600, class = "DEATHKNIGHT", cat = "rez" },
    { key = "sstone", id = 47883, ids = { 20707, 20762, 20763, 20764, 20765, 27239 }, cd = 900, class = "WARLOCK", cat = "rez" },
    -- Externos
    { key = "psup",   id = 33206, cd = 180, class = "PRIEST", cat = "ext", tab = 1 },
    { key = "gspirit", id = 47788, cd = 180, class = "PRIEST", cat = "ext", tab = 2 },
    { key = "hsac",   id = 6940, cd = 120, class = "PALADIN", cat = "ext" },
    { key = "hprot",  id = 10278, ids = { 1022, 5599 }, cd = 300, class = "PALADIN", cat = "ext" },
    { key = "innerv", id = 29166, cd = 180, class = "DRUID", cat = "ext" },
    -- Tanques
    { key = "swall",  id = 871, cd = 300, class = "WARRIOR", cat = "tank" },
    { key = "lstand", id = 12975, cd = 180, class = "WARRIOR", cat = "tank", tab = 3 },
    { key = "ibf",    id = 48792, cd = 120, class = "DEATHKNIGHT", cat = "tank" },
    { key = "vblood", id = 55233, cd = 60, class = "DEATHKNIGHT", cat = "tank", tab = 1 },
    { key = "dprot",  id = 498, cd = 180, class = "PALADIN", cat = "tank" },
    { key = "sinst",  id = 61336, cd = 180, class = "DRUID", cat = "tank", tab = 2 },
    { key = "bskin",  id = 22812, cd = 60, class = "DRUID", cat = "tank" },
    -- Utilidad
    { key = "tricks", id = 57934, cd = 30, class = "ROGUE", cat = "util" },
    { key = "md",     id = 34477, cd = 30, class = "HUNTER", cat = "util" },
}
local BY_KEY = {}
for i, d in ipairs(DEFS) do d.order = i; BY_KEY[d.key] = d end
local CAT_ORDER = {}
for i, c in ipairs(CATS) do CAT_ORDER[c.key] = i end

local byName -- [nombre en el cliente] = def
local function Names()
    if byName then return byName end
    byName = {}
    for _, d in ipairs(DEFS) do
        local n, _, icon = GetSpellInfo(d.id)
        d.name, d.icon = n or ("#" .. d.id), icon
        if n then byName[n] = d end
        for _, id in ipairs(d.ids or {}) do
            local n2 = GetSpellInfo(id)
            if n2 then byName[n2] = d end
        end
    end
    return byName
end

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
local roster = {}   -- [guid] = { name, class, unit, tab }
local ends = {}     -- [guid] = { [clave] = fin (GetTime) }
local seen = {}     -- [guid] = { [clave] = true } (lo uso alguna vez: lo tiene)
local test          -- datos de prueba

local function InGroup()
    if GetNumRaidMembers() > 0 then return "raid" end
    if GetNumPartyMembers() > 0 then return "party" end
end

local function SpecTab(unit)
    if UnitIsUnit(unit, "player") then
        local grp = GetActiveTalentGroup and GetActiveTalentGroup(false) or 1
        local best, bp = nil, 0
        for t = 1, 3 do
            local _, _, p = GetTalentTabInfo(t, false, false, grp)
            if (p or 0) > bp then best, bp = t, p end
        end
        return best
    end
    local g = H.Gear and H.Gear.Get and H.Gear:Get(unit)
    return g and g.spec and g.spec.tab
end

local function UpdateRoster()
    wipe(roster)
    local kind = InGroup()
    local function Add(unit)
        local guid = UnitGUID(unit)
        if not guid then return end
        local _, class = UnitClass(unit)
        roster[guid] = { name = UnitName(unit), class = class, unit = unit, tab = SpecTab(unit) }
    end
    if kind == "raid" then
        for i = 1, GetNumRaidMembers() do Add("raid" .. i) end
    else
        Add("player")
        for i = 1, GetNumPartyMembers() do Add("party" .. i) end
    end
end

-- Pasar lo guardado (time()) a GetTime() despues de un /reload
local function LoadSaved()
    local now, gnow = time(), GetTime()
    for k, fin in pairs(DB().saved) do
        local guid, key = k:match("^(.+):(%w+)$")
        if guid and fin > now and BY_KEY[key] then
            ends[guid] = ends[guid] or {}
            ends[guid][key] = gnow + (fin - now)
            seen[guid] = seen[guid] or {}
            seen[guid][key] = true
        else
            DB().saved[k] = nil
        end
    end
end

local function Start(guid, d)
    ends[guid] = ends[guid] or {}
    ends[guid][d.key] = GetTime() + d.cd
    seen[guid] = seen[guid] or {}
    seen[guid][d.key] = true
    DB().saved[guid .. ":" .. d.key] = time() + d.cd
end

local function Has(r, d, guid)
    if r.class ~= d.class then return false end
    if seen[guid] and seen[guid][d.key] then return true end
    if d.tab then return r.tab == d.tab end
    return true
end

local function Wanted(d)
    local db = DB()
    return db.cats[d.cat] and not db.off[d.key]
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local win, rows = nil, {}
local ROW_H, TOP = 16, 22

local function ClassRGB(class)
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.7, 0.7, 0.7
end

local function TimeText(left)
    if left >= 60 then return format("%d:%02d", floor(left / 60), floor(left % 60)) end
    return tostring(floor(left + 0.99))
end

local function Announce(row)
    local e = row.entry
    if not e then return end
    local ch = (GetNumRaidMembers() > 0 and "RAID") or (GetNumPartyMembers() > 0 and "PARTY") or nil
    local state = e.left > 0 and ("en " .. TimeText(e.left)) or "listo"
    local msg = e.d.name .. " (" .. e.name .. "): " .. state
    if ch then SendChatMessage(msg, ch) else H:Print(msg) end
end

local function NewRow(i)
    local r = CreateFrame("Button", nil, win)
    r:SetHeight(ROW_H - 1)
    r:SetPoint("TOPLEFT", win, "TOPLEFT", 6, -TOP - (i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -TOP - (i - 1) * ROW_H)
    r:RegisterForClicks("AnyUp")
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(ROW_H - 2); r.icon:SetHeight(ROW_H - 2)
    r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.bar = CreateFrame("StatusBar", nil, r)
    r.bar:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 2, 0)
    r.bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
    r.bar:SetStatusBarTexture(H.BAR_TEX)
    r.bar:SetMinMaxValues(0, 1)
    r.bar:EnableMouse(false)
    r.bg = r.bar:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints(r.bar)
    r.bg:SetTexture(H.BAR_TEX)
    r.name = r.bar:CreateFontString(nil, "OVERLAY")
    r.name:SetFont(H.FONT, 10, "OUTLINE")
    r.name:SetPoint("LEFT", r.bar, "LEFT", 4, 0)
    r.name:SetJustifyH("LEFT")
    r.time = r.bar:CreateFontString(nil, "OVERLAY")
    r.time:SetFont(H.FONT, 10, "OUTLINE")
    r.time:SetPoint("RIGHT", r.bar, "RIGHT", -4, 0)
    r.time:SetJustifyH("RIGHT")
    r.name:SetPoint("RIGHT", r.time, "LEFT", -4, 0)
    r:SetScript("OnEnter", function(self)
        local e = self.entry
        if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(e.d.name, 1, 0.82, 0)
        GameTooltip:AddLine(e.name, ClassRGB(e.class))
        GameTooltip:AddLine(e.left > 0 and ("En recarga: " .. TimeText(e.left)) or "|cff40ff40Listo|r", 1, 1, 1)
        GameTooltip:AddLine("Recarga de base: " .. TimeText(e.d.cd), 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Shift+clic: avisar al grupo", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self) if IsShiftKeyDown() then Announce(self) end end)
    rows[i] = r
    return r
end

-- Arma la lista: una fila por persona y cooldown
local list = {}
local function Collect()
    wipe(list)
    local now = GetTime()
    local src = test or roster
    for guid, r in pairs(src) do
        for _, d in ipairs(DEFS) do
            if Wanted(d) and Has(r, d, guid) then
                local fin = ends[guid] and ends[guid][d.key]
                local left = fin and (fin - now) or 0
                if left < 0 then left = 0 end
                if left > 0 or DB().showReady then
                    list[#list + 1] = { d = d, name = r.name or "?", class = r.class, left = left,
                        dead = r.unit and UnitIsDeadOrGhost(r.unit) }
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.d.cat ~= b.d.cat then return CAT_ORDER[a.d.cat] < CAT_ORDER[b.d.cat] end
        if a.d.order ~= b.d.order then return a.d.order < b.d.order end
        if (a.left > 0) ~= (b.left > 0) then return a.left == 0 end -- primero los listos
        if a.left ~= b.left then return a.left < b.left end
        return a.name < b.name
    end)
end

local function Draw()
    if not win or not win:IsShown() then return end
    Names()
    Collect()
    local db = DB()
    local n = min(#list, db.maxRows)
    for i = 1, n do
        local r = rows[i] or NewRow(i)
        local e = list[i]
        r.entry = e
        r.icon:SetTexture(e.d.icon)
        local cr, cg, cb = ClassRGB(e.class)
        r.name:SetText(e.name)
        r.name:SetTextColor(cr, cg, cb)
        if e.left > 0 then
            r.bar:SetMinMaxValues(0, e.d.cd)
            r.bar:SetValue(e.left)
            r.bar:SetStatusBarColor(cr * 0.5, cg * 0.5, cb * 0.5)
            r.bg:SetVertexColor(0.08, 0.08, 0.1, 0.9)
            r.time:SetText(TimeText(e.left))
            r.time:SetTextColor(1, 1, 1)
        else
            r.bar:SetMinMaxValues(0, 1)
            r.bar:SetValue(0)
            r.bg:SetVertexColor(cr * 0.25, cg * 0.25, cb * 0.25, 0.9)
            r.time:SetText(e.dead and "|cff999999muerto|r" or "Listo")
            r.time:SetTextColor(0.3, 1, 0.3)
        end
        r:Show()
    end
    for i = n + 1, #rows do rows[i]:Hide(); rows[i].entry = nil end
    win:SetHeight(TOP + max(1, n) * ROW_H + 6)
    win.empty:SetShown(n == 0)
end

local function WantShown()
    local db = DB()
    if not db.enabled then return false end
    if test then return true end
    local kind = InGroup()
    if kind == "raid" then return true end
    return kind == "party" and db.party
end

local function UpdateShown()
    if not win then return end
    if WantShown() then
        win:Show()
        Draw()
    else
        win:Hide()
    end
end

---------------------------------------------------------------------------
-- Prueba
---------------------------------------------------------------------------
local function TestData()
    local t = {}
    local fake = {
        { "Thrall", "SHAMAN", 3 }, { "Malfurion", "DRUID", 3 }, { "Velen", "PRIEST", 1 }, { "Anduin", "PRIEST", 2 },
        { "Tirion", "PALADIN", 1 }, { "Bolvar", "PALADIN", 2 }, { "Saurfang", "WARRIOR", 3 },
        { "Darion", "DEATHKNIGHT", 1 }, { "Guldan", "WARLOCK", 1 }, { "Valeera", "ROGUE", 2 }, { "Rexxar", "HUNTER", 1 },
    }
    local now = GetTime()
    for i, f in ipairs(fake) do
        local guid = "test" .. i
        t[guid] = { name = f[1], class = f[2], tab = f[3] }
        ends[guid] = {}
    end
    ends.test1.hero = now + 412
    ends.test2.rebirth = now + 95
    ends.test4.gspirit = now + 40
    ends.test6.hsac = now + 75
    ends.test7.swall = now + 200
    ends.test9.sstone = now + 700
    return t
end

function F:Test(on)
    if on == nil then on = not test end
    if on then test = TestData() else
        test = nil
        for k in pairs(ends) do if k:match("^test") then ends[k] = nil end end
    end
    UpdateShown()
end

---------------------------------------------------------------------------
-- Crear
---------------------------------------------------------------------------
function F:Create()
    local db = DB()
    win = H:Panel(UIParent, db.width, 60, 12)
    win:SetFrameStrata("MEDIUM")
    win:SetScale(db.scale)
    win:SetClampedToScreen(true)
    local title = win:CreateFontString(nil, "OVERLAY")
    title:SetFont(H.FONT, 11, "OUTLINE")
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 9, -7)
    title:SetText("|cffe6c34cCooldowns de banda|r")
    win.empty = win:CreateFontString(nil, "OVERLAY")
    win.empty:SetFont(H.FONT, 10, "OUTLINE")
    win.empty:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -TOP - 1)
    win.empty:SetTextColor(0.6, 0.6, 0.6)
    win.empty:SetText("Nadie con estos cooldowns")
    win.empty.SetShown = function(self, v) if v then self:Show() else self:Hide() end end
    H:RegisterMover("raidcds", "Cooldowns de banda", win, function() return DB().enabled end)
    win:Hide()

    LoadSaved()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "COMBAT_LOG_EVENT_UNFILTERED", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE",
        "PLAYER_ENTERING_WORLD", "PLAYER_TALENT_UPDATE" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, ...)
        if event == "COMBAT_LOG_EVENT_UNFILTERED" then
            local _, sub, srcGUID, _, srcFlags, _, _, _, _, spellName = ...
            if sub ~= "SPELL_CAST_SUCCESS" and sub ~= "SPELL_RESURRECT" then return end
            local d = Names()[spellName or ""]
            if not d then return end
            -- Solo de la gente de tu grupo o banda (o vos)
            if not roster[srcGUID] and bit.band(srcFlags or 0, 0x7) == 0 then return end
            -- Renacer manda lanzamiento y resurreccion: se cuenta una vez
            local fin = ends[srcGUID] and ends[srcGUID][d.key]
            if fin and fin - GetTime() > d.cd - 3 then return end
            Start(srcGUID, d)
            Draw()
        else
            UpdateRoster()
            UpdateShown()
        end
    end)
    local acc = 0
    win:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.5 then return end
        acc = 0
        -- La spec de los demas llega despues (inspeccion o canal del addon)
        for guid, r in pairs(roster) do
            if not r.tab and r.unit then r.tab = SpecTab(r.unit) end
        end
        Draw()
    end)
    UpdateRoster()
    UpdateShown()

    H.commands["cds"] = function(arg)
        if arg == "prueba" or arg == "test" then
            F:Test()
            H:Print(test and "cooldowns de banda de prueba. |cff999999/fhud cds prueba|r otra vez los saca." or
                "prueba de cooldowns cerrada.")
        elseif arg == "reset" then
            wipe(ends); wipe(DB().saved)
            Draw()
            H:Print("cooldowns de banda reiniciados.")
        else
            local db = DB()
            db.enabled = not db.enabled
            UpdateShown()
            H:Print("cooldowns de banda " .. (db.enabled and "|cff40ff40activados|r" or "|cffff4040desactivados|r"))
        end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud cds            - cooldowns de banda (prueba: datos de prueba; reset: borrar)"
end

function F:Refresh()
    if not win then return end
    local db = DB()
    win:SetWidth(db.width)
    win:SetScale(db.scale)
    UpdateShown()
end

-- En el modo mover, sin grupo, se ven datos de prueba para ubicar la ventana
function F:OnMoveMode(on)
    if on and not test and not InGroup() and DB().enabled then
        F.moverTest = true
        F:Test(true)
    elseif not on and F.moverTest then
        F.moverTest = nil
        F:Test(false)
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "raidcds", title = "Banda: cooldowns", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Cooldowns de banda")
        y = y - 24
        C:Check(p, 0, y, "Mostrar en banda", function() return db().enabled end, Set("enabled"),
            "Ventana con quién tiene listo y quién ya usó cada cooldown importante, leído del registro de " ..
            "combate. Shift+clic en una fila: avisa al grupo (\"Renacer (Malfurion): en 1:35\").")
        C:Check(p, 260, y, "También en grupo (5)", function() return db().party end, Set("party"))
        y = y - 24
        C:Check(p, 0, y, "Mostrar los que están listos", function() return db().showReady end, Set("showReady"),
            "Apagado: solo los que están en recarga.")
        C:Button(p, 260, y, 120, "Prueba", function() F:Test() end, "Muestra datos de prueba (otro clic los saca). " ..
            "También: /fhud cds prueba.")
        y = y - 34
        C:Slider(p, 0, y, "Filas", 5, 40, 1, function() return db().maxRows end, Set("maxRows"), nil, 140)
        C:Slider(p, 160, y, "Ancho", 150, 320, 5, function() return db().width end, Set("width"), nil, 140)
        C:Slider(p, 320, y, "Escala", 0.6, 1.6, 0.05, function() return db().scale end, Set("scale"),
            function(v) return floor(v * 100 + 0.5) .. "%" end, 130)
        y = y - 44
        C:Header(p, 0, y, "Qué cooldowns")
        y = y - 22
        Names()
        local x0 = 0
        for _, cat in ipairs(CATS) do
            C:Check(p, 0, y, "|cffe6c34c" .. cat.name .. "|r", function() return db().cats[cat.key] end,
                function(v) db().cats[cat.key] = v; F:Refresh() end,
                "Muestra u oculta todas las habilidades de este tipo. Abajo se elige cada una.")
            y = y - 22
            local col = 0
            for _, d in ipairs(DEFS) do
                if d.cat == cat.key then
                    local label = (d.icon and ("|T" .. d.icon .. ":14|t ") or "") .. d.name
                    local cb = C:Check(p, 24 + col * 160, y, label, function() return not db().off[d.key] end,
                        function(v) db().off[d.key] = (not v) or nil; F:Refresh() end,
                        "Recarga de base: " .. TimeText(d.cd) .. (d.tab and " (talento: solo esa spec)" or ""))
                    -- (v1.63) Que los nombres largos de la tercera columna no se salgan de la página
                    cb.label:SetWidth(132)
                    cb.label:SetHeight(14)
                    cb.label:SetJustifyH("LEFT")
                    col = col + 1
                    if col == 3 then col = 0; y = y - 20 end
                end
            end
            if col > 0 then y = y - 20 end
            y = y - 2
        end
        C:Text(p, 0, y - 4, "|cff999999Los de talento aparecen cuando ForeverHUD conoce la spec de ese jugador o lo " ..
            "ve usarlo. Los tiempos son los de base (algún talento o glifo los baja).|r")
    end } }
end
