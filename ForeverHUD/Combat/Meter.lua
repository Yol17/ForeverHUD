-- ForeverHUD - Combat\Meter.lua
-- Medidor de daño: solo el tuyo, por habilidad. Ventana movible con daño
-- total, %, golpes, criticos, % de critico y DPS de cada habilidad, y tu
-- mascota (y guardianes, totems, vehiculo) sumada aparte.
-- Segmentos: pelea actual (o la ultima), pelea anterior y total.
-- Lee el registro de combate (COMBAT_LOG_EVENT_UNFILTERED) y guarda los
-- datos por personaje (ForeverHUDMeterDB), asi no se pierden con /reload.

local H = ForeverHUD
local F = {}
H:RegisterFeature("meter", F)

local floor, min, max, format = math.floor, math.min, math.max, string.format
local band = bit.band
local GetTime = GetTime

H.defaults.pos.meter = { "RIGHT", "RIGHT", -40, -80 }
H.defaults.meter = {
    enabled = true,       -- registra el daño
    shown = true,         -- ventana visible
    locked = false,       -- no se arrastra desde el titulo
    rows = 8,
    width = 400,
    scale = 1,
    segment = "cur",      -- cur | prev | total
    autoCurrent = true,   -- al empezar una pelea muestra "Actual"
    pets = true,          -- mascota, guardianes y totems (sumados aparte)
    reportLines = 5,
}

local function DB() return H.db.meter end

local MINE     = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x1
local PETMASK  = (COMBATLOG_OBJECT_TYPE_PET or 0x1000) + (COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x2000)
local FRIENDLY = COMBATLOG_OBJECT_REACTION_FRIENDLY or 0x10

local SWING_NAME, SWING_ID = "Cuerpo a cuerpo", 6603

local DAMAGE = {
    SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, RANGE_DAMAGE = true,
    DAMAGE_SHIELD = true, SPELL_BUILDING_DAMAGE = true,
}
local MISSED = {
    SPELL_MISSED = true, SPELL_PERIODIC_MISSED = true, RANGE_MISSED = true,
    DAMAGE_SHIELD_MISSED = true,
}
local MISS_NAMES = {
    MISS = "Fallado", DODGE = "Esquivado", PARRY = "Parado", BLOCK = "Bloqueado",
    RESIST = "Resistido", ABSORB = "Absorbido", IMMUNE = "Inmune", EVADE = "Evadido",
    DEFLECT = "Desviado", REFLECT = "Reflejado",
}

local SEG_LABEL = { cur = "Actual", prev = "Anterior", total = "Total" }

-- Color de la barra segun la escuela del hechizo
local SCHOOL = {
    [1]  = { 0.85, 0.68, 0.32 },  -- fisico
    [2]  = { 1.00, 0.90, 0.50 },  -- sagrado
    [4]  = { 1.00, 0.45, 0.15 },  -- fuego
    [8]  = { 0.40, 0.85, 0.30 },  -- naturaleza
    [16] = { 0.45, 0.75, 1.00 },  -- escarcha
    [32] = { 0.60, 0.40, 0.85 },  -- sombras
    [64] = { 0.95, 0.55, 0.95 },  -- arcano
}
local PET_COLOR = { 0.35, 0.65, 0.55 }
local BITS = { 1, 2, 4, 8, 16, 32, 64 }

local function SchoolColor(s)
    s = s or 1
    for _, b in ipairs(BITS) do
        if band(s, b) ~= 0 then return SCHOOL[b] end
    end
    return SCHOOL[1]
end

local function Short(n)
    n = floor((n or 0) + 0.5)
    return H.Short(n)
end

local function Time(sec)
    sec = floor((sec or 0) + 0.5)
    return format("%d:%02d", floor(sec / 60), sec % 60)
end

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
-- data = { cur = seg, prev = seg, total = seg }
-- seg  = { dmg, petDmg, dur, start, mob, mobs, spells = { [nombre] = e }, pets = { [nombre] = { dmg, spells } } }
-- e    = { id, school, dmg, hits, crits, ticks, miss, max, maxCrit, critDmg, mt = { [tipo] = n } }
local data
local liveSeg        -- la pelea en curso (es data.cur mientras dura)
local stash          -- cur/prev de antes de la pelea, por si termina sin daño
local playerGUID
local dirty = true
local scroll = 0

local function NewSeg()
    return { dmg = 0, petDmg = 0, dur = 0, spells = {}, pets = {} }
end

local function InCombat()
    return UnitAffectingCombat("player") or (UnitExists("pet") and UnitAffectingCombat("pet"))
end

local function SegDur(seg, now)
    if not seg then return 0 end
    now = now or GetTime()
    if seg == data.total then
        local d = seg.dur or 0
        if liveSeg then d = d + (now - liveSeg.start) end
        return d
    end
    if seg == liveSeg then return now - seg.start end
    return seg.dur or 0
end

-- El mob al que mas le pegaste en la pelea
local function TopMob(seg)
    if seg.mob then return seg.mob end
    local best, bv = nil, 0
    for name, v in pairs(seg.mobs or {}) do
        if v > bv then best, bv = name, v end
    end
    return best
end

local function Entry(tbl, key, id, school)
    local e = tbl[key]
    if not e then
        e = { id = id, school = school or 1, dmg = 0, hits = 0, crits = 0, ticks = 0, miss = 0,
              max = 0, maxCrit = 0, critDmg = 0 }
        tbl[key] = e
    end
    return e
end

local function SpellsOf(seg, petName, amount)
    if not petName then
        seg.dmg = seg.dmg + amount
        return seg.spells
    end
    local p = seg.pets[petName]
    if not p then
        p = { dmg = 0, spells = {} }
        seg.pets[petName] = p
    end
    p.dmg = p.dmg + amount
    seg.petDmg = seg.petDmg + amount
    return p.spells
end

local function AddHit(seg, petName, key, id, school, amount, crit, periodic, mob)
    local e = Entry(SpellsOf(seg, petName, amount), key, id, school)
    e.dmg = e.dmg + amount
    e.hits = e.hits + 1
    if periodic then e.ticks = e.ticks + 1 end
    if crit then
        e.crits = e.crits + 1
        e.critDmg = e.critDmg + amount
        if amount > e.maxCrit then e.maxCrit = amount end
    elseif amount > e.max then
        e.max = amount
    end
    if mob and seg.mobs then seg.mobs[mob] = (seg.mobs[mob] or 0) + amount end
end

local function AddMiss(seg, petName, key, id, school, missType)
    local e = Entry(SpellsOf(seg, petName, 0), key, id, school)
    e.miss = e.miss + 1
    if missType then
        e.mt = e.mt or {}
        e.mt[missType] = (e.mt[missType] or 0) + 1
    end
end

local function StartFight(now)
    stash = { cur = data.cur, prev = data.prev }
    data.prev = data.cur
    data.cur = NewSeg()
    data.cur.start = now
    data.cur.mobs = {}
    liveSeg = data.cur
    if DB().autoCurrent and DB().segment ~= "cur" then
        DB().segment = "cur"
        scroll = 0
    end
    dirty = true
end

local function EndFight(now)
    local s = liveSeg
    if not s then return end
    liveSeg = nil
    s.dur = max(0, now - s.start)
    if s.dmg + s.petDmg <= 0 and stash then
        -- Pelea sin daño tuyo (te pegaron y no hiciste nada): no pisa la anterior
        data.cur, data.prev = stash.cur, stash.prev
    else
        data.total.dur = (data.total.dur or 0) + s.dur
        s.mob = TopMob(s)
        s.mobs = nil
    end
    s.start = nil
    stash = nil
    dirty = true
end

function F:Reset(silent)
    liveSeg, stash = nil, nil
    data.cur, data.prev = nil, nil
    data.total = NewSeg()
    scroll = 0
    dirty = true
    self:Draw()
    if not silent then H:Print("medidor de daño reiniciado.") end
end

---------------------------------------------------------------------------
-- Registro de combate
---------------------------------------------------------------------------
local function OnCombatLog(event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...)
    local petName
    if srcGUID == playerGUID then
        petName = nil
    elseif srcFlags and band(srcFlags, MINE) ~= 0 and band(srcFlags, PETMASK) ~= 0 then
        if not DB().pets then return end
        petName = srcName or "Mascota"
    else
        return
    end
    -- No cuenta el daño a vos mismo ni a amigos (control mental, etc.)
    if dstGUID == playerGUID or (dstFlags and band(dstFlags, FRIENDLY) ~= 0) then return end

    local key, id, school, amount, crit, periodic, missType, _
    if event == "SWING_DAMAGE" then
        amount, _, school, _, _, _, crit = ...
        key, id = SWING_NAME, SWING_ID
    elseif DAMAGE[event] then
        id, key, school, amount, _, _, _, _, _, crit = ...
        periodic = event == "SPELL_PERIODIC_DAMAGE"
    elseif event == "SWING_MISSED" then
        missType = ...
        key, id, school = SWING_NAME, SWING_ID, 1
    elseif MISSED[event] then
        id, key, school, missType = ...
    else
        return
    end
    if not key then return end

    if not liveSeg and InCombat() then StartFight(GetTime()) end
    -- Fuera de combate (un tic suelto) va a la ultima pelea y al total
    if not data.cur then data.cur = NewSeg() end
    if amount then
        if amount <= 0 then return end
        AddHit(data.cur, petName, key, id, school, amount, crit, periodic, dstName)
        AddHit(data.total, petName, key, id, school, amount, crit, periodic, nil)
    else
        AddMiss(data.cur, petName, key, id, school, missType)
        AddMiss(data.total, petName, key, id, school, missType)
    end
    dirty = true
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local win
local rows = {}
local ROW_H, TOP_H = 16, 56
local COLS = {
    { key = "dmg",     label = "Daño",   w = 46 },
    { key = "pct",     label = "%",      w = 32 },
    { key = "hits",    label = "Golpes", w = 40 },
    { key = "crits",   label = "Crít",   w = 30 },
    { key = "critPct", label = "%Crít",  w = 38 },
    { key = "dps",     label = "DPS",    w = 44 },
}
local COLS_W = 0
for _, c in ipairs(COLS) do COLS_W = COLS_W + c.w end

local function Selected()
    local k = DB().segment
    return data[k], k
end

local function SmallButton(parent, w, text, onClick, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w)
    b:SetHeight(16)
    b:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    local t = b:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 9, "OUTLINE")
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    t:SetText(text)
    b.text = t
    b.SetActive = function(self, on)
        self.active = on
        if on then
            self:SetBackdropColor(0.30, 0.22, 0.06, 0.95)
            self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
            t:SetTextColor(1, 0.85, 0.3)
        else
            self:SetBackdropColor(0.10, 0.10, 0.12, 0.9)
            self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.45)
            t:SetTextColor(0.85, 0.85, 0.85)
        end
    end
    b:SetActive(false)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, button)
        H:Sound("igMainMenuOptionCheckBoxOn")
        onClick(self, button)
    end)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
        if tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(text, 1, 0.82, 0)
            GameTooltip:AddLine(tip, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetActive(self.active)
        GameTooltip:Hide()
    end)
    return b
end

-- Filas a mostrar: tus habilidades por daño y despues cada mascota
local list = {}
local function Collect(seg)
    wipe(list)
    if not seg then return list end
    local total = seg.dmg + seg.petDmg
    local dur = max(1, SegDur(seg))
    for name, e in pairs(seg.spells) do
        if e.dmg > 0 then
            list[#list + 1] = { name = name, e = e, dmg = e.dmg, hits = e.hits, crits = e.crits,
                pct = total > 0 and e.dmg / total * 100 or 0, dps = e.dmg / dur, color = SchoolColor(e.school) }
        end
    end
    table.sort(list, function(a, b) return a.dmg > b.dmg end)
    if DB().pets then
        local pets = {}
        for name, p in pairs(seg.pets) do
            if p.dmg > 0 then
                local hits, crits = 0, 0
                for _, e in pairs(p.spells) do hits, crits = hits + e.hits, crits + e.crits end
                pets[#pets + 1] = { name = name, pet = p, dmg = p.dmg, hits = hits, crits = crits,
                    pct = total > 0 and p.dmg / total * 100 or 0, dps = p.dmg / dur, color = PET_COLOR }
            end
        end
        table.sort(pets, function(a, b) return a.dmg > b.dmg end)
        for _, r in ipairs(pets) do list[#list + 1] = r end
    end
    return list
end

local function RowTooltip(row)
    local r = row.data
    if not r then return end
    local seg = Selected()
    if not seg then return end
    local total = seg.dmg + seg.petDmg
    GameTooltip:SetOwner(row, "ANCHOR_LEFT")
    if r.pet then
        GameTooltip:SetText(r.name .. " (mascota)", PET_COLOR[1] + 0.3, PET_COLOR[2] + 0.3, PET_COLOR[3] + 0.3)
        GameTooltip:AddDoubleLine("Daño", format("%s (%d%%)", Short(r.dmg), floor(r.pct + 0.5)), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine("DPS", Short(r.dps), 1, 0.82, 0, 1, 1, 1)
        local sp = {}
        for name, e in pairs(r.pet.spells) do
            if e.dmg > 0 then sp[#sp + 1] = { name = name, e = e } end
        end
        table.sort(sp, function(a, b) return a.e.dmg > b.e.dmg end)
        if #sp > 0 then GameTooltip:AddLine(" ") end
        for _, s in ipairs(sp) do
            local c = SchoolColor(s.e.school)
            GameTooltip:AddDoubleLine(s.name,
                format("%s  %d%%  |cffaaaaaa%d golpes, %d%% crít|r", Short(s.e.dmg),
                    total > 0 and floor(s.e.dmg / total * 100 + 0.5) or 0, s.e.hits,
                    s.e.hits > 0 and floor(s.e.crits / s.e.hits * 100 + 0.5) or 0),
                c[1], c[2], c[3], 1, 1, 1)
        end
    else
        local e = r.e
        local c = r.color
        GameTooltip:SetText(r.name, c[1], c[2], c[3])
        GameTooltip:AddDoubleLine("Daño", format("%s (%d%%)", Short(e.dmg), floor(r.pct + 0.5)), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine("DPS", Short(r.dps), 1, 0.82, 0, 1, 1, 1)
        local hitsTxt = tostring(e.hits)
        if e.ticks > 0 then
            hitsTxt = e.ticks == e.hits and (e.hits .. " tics") or format("%d (%d directos, %d tics)", e.hits, e.hits - e.ticks, e.ticks)
        end
        GameTooltip:AddDoubleLine("Golpes", hitsTxt, 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine("Críticos", format("%d (%d%%)", e.crits,
            e.hits > 0 and floor(e.crits / e.hits * 100 + 0.5) or 0), 1, 0.82, 0, 1, 1, 1)
        local normals = e.hits - e.crits
        if normals > 0 then
            GameTooltip:AddDoubleLine("Golpe normal", format("promedio %s, máx %s",
                Short((e.dmg - e.critDmg) / normals), Short(e.max)), 1, 0.82, 0, 1, 1, 1)
        end
        if e.crits > 0 then
            GameTooltip:AddDoubleLine("Crítico", format("promedio %s, máx %s",
                Short(e.critDmg / e.crits), Short(e.maxCrit)), 1, 0.82, 0, 1, 1, 1)
        end
        if e.miss > 0 then
            local parts = {}
            for t, n in pairs(e.mt or {}) do parts[#parts + 1] = (MISS_NAMES[t] or t) .. " " .. n end
            table.sort(parts)
            local att = e.hits + e.miss
            GameTooltip:AddDoubleLine("Fallos", format("%d (%d%%)", e.miss, floor(e.miss / att * 100 + 0.5)),
                1, 0.82, 0, 1, 0.5, 0.5)
            if #parts > 0 then GameTooltip:AddLine(table.concat(parts, ", "), 0.7, 0.7, 0.7, true) end
        end
    end
    GameTooltip:Show()
end

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("StatusBar", nil, win)
    r:SetStatusBarTexture(H.BAR_TEX)
    r:SetMinMaxValues(0, 1)
    r:SetHeight(ROW_H - 1)
    r:SetPoint("TOPLEFT", win, "TOPLEFT", 6, -TOP_H - (i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -TOP_H - (i - 1) * ROW_H)
    local bg = r:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(r)
    bg:SetTexture(H.FLAT)
    bg:SetVertexColor(0, 0, 0, 0.35)
    r.icon = r:CreateTexture(nil, "OVERLAY")
    r.icon:SetWidth(ROW_H - 3)
    r.icon:SetHeight(ROW_H - 3)
    r.icon:SetPoint("LEFT", r, "LEFT", 1, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = r:CreateFontString(nil, "OVERLAY")
    r.name:SetFont(H.FONT, 10, "OUTLINE")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 3, 0)
    r.name:SetJustifyH("LEFT")
    r.cols = {}
    local x = -2
    for j = #COLS, 1, -1 do
        local fs = r:CreateFontString(nil, "OVERLAY")
        fs:SetFont(H.FONT, 10, "OUTLINE")
        fs:SetJustifyH("RIGHT")
        fs:SetWidth(COLS[j].w)
        fs:SetPoint("RIGHT", r, "RIGHT", x, 0)
        x = x - COLS[j].w
        r.cols[j] = fs
    end
    r:EnableMouse(true)
    r:SetScript("OnEnter", RowTooltip)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

local function ColText(j, r)
    local k = COLS[j].key
    if k == "dmg" then return Short(r.dmg)
    elseif k == "pct" then return floor(r.pct + 0.5) .. "%"
    elseif k == "hits" then return tostring(r.hits)
    elseif k == "crits" then return tostring(r.crits)
    elseif k == "critPct" then return r.hits > 0 and (floor(r.crits / r.hits * 100 + 0.5) .. "%") or "-"
    elseif k == "dps" then return Short(r.dps) end
end

local function DrawInfo(seg, key)
    if not seg then
        win.info:SetText("|cff999999Sin datos todavía.|r")
        return
    end
    local now = GetTime()
    local dur = SegDur(seg, now)
    local where
    if key == "total" then
        where = "Total"
    else
        where = TopMob(seg) or SEG_LABEL[key]
        if seg == liveSeg then where = "|cff40ff40" .. where .. "|r" end
    end
    local txt = format("%s  |cff999999%s|r   %s  |cffe6c34c%s DPS|r", where, Time(dur), Short(seg.dmg),
        Short(seg.dmg / max(1, dur)))
    if seg.petDmg > 0 and DB().pets then
        txt = txt .. format("   |cff88ccaa+ mascota %s|r", Short(seg.petDmg))
    end
    win.info:SetText(txt)
end

function F:Draw()
    if not win or not win:IsShown() then return end
    local db = DB()
    local seg, key = Selected()
    for k, b in pairs(win.tabs) do b:SetActive(k == key) end
    DrawInfo(seg, key)
    local entries = Collect(seg)
    local n = db.rows
    scroll = max(0, min(scroll, #entries - n))
    local top = 1
    for _, e in ipairs(entries) do if e.dmg > top then top = e.dmg end end
    local nameW = db.width - 12 - COLS_W - (ROW_H - 3) - 8
    for i = 1, n do
        local r = Row(i)
        local e = entries[i + scroll]
        if e then
            r.data = e
            local c = e.color
            r:SetStatusBarColor(c[1] * 0.75, c[2] * 0.75, c[3] * 0.75, 0.85)
            r:SetValue(e.dmg / top)
            local icon
            if e.pet then
                icon = "Interface\\Icons\\Ability_Hunter_Pet_Wolf"
                r.name:SetText(e.name .. " |cffaaaaaa(mascota)|r")
            else
                icon = e.e.id == SWING_ID and "Interface\\Icons\\INV_Sword_04" or select(3, GetSpellInfo(e.e.id))
                r.name:SetText(e.name)
            end
            r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.name:SetWidth(nameW)
            for j = 1, #COLS do r.cols[j]:SetText(ColText(j, e)) end
            r:Show()
        else
            r.data = nil
            r:Hide()
        end
    end
    for i = n + 1, #rows do rows[i]:Hide() end
    if #entries == 0 then
        win.empty:SetText(seg and "Nada en este segmento." or "Sin datos todavía: pegale a algo.")
        win.empty:Show()
    else
        win.empty:Hide()
    end
    win.more:SetText(#entries > n and format("%d-%d de %d  (rueda del mouse)", scroll + 1, min(#entries, scroll + n), #entries) or "")
    dirty = false
end

function F:Layout()
    if not win then return end
    local db = DB()
    win:SetScale(db.scale)
    win:SetWidth(db.width)
    win:SetHeight(TOP_H + db.rows * ROW_H + 18)
    if db.enabled and db.shown then win:Show() else win:Hide() end
end

local function BuildWindow()
    win = H:Panel(UIParent, DB().width, 200)
    win:SetFrameStrata("MEDIUM")
    win:EnableMouse(true)
    win:EnableMouseWheel(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self)
        if DB().locked or H.moveMode then return end
        self:StartMoving()
        self.moving = true
    end)
    win:SetScript("OnDragStop", function(self)
        if not self.moving then return end
        self.moving = nil
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)
        H:SaveMoverPosition("meter")
    end)
    win:SetScript("OnMouseWheel", function(_, delta)
        scroll = scroll - delta
        F:Draw()
    end)
    win:SetScript("OnShow", function() F:Draw() end)

    local title = win:CreateFontString(nil, "OVERLAY")
    title:SetFont(H.FONT, 11, "OUTLINE")
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -8)
    title:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
    title:SetText("Daño")
    win.title = title

    win.tabs = {}
    local prev = title
    for _, k in ipairs({ "cur", "prev", "total" }) do
        local b = SmallButton(win, 54, SEG_LABEL[k], function()
            DB().segment = k
            scroll = 0
            F:Draw()
        end)
        b:SetPoint("LEFT", prev, "RIGHT", prev == title and 8 or 2, 0)
        win.tabs[k] = b
        prev = b
    end

    local close = SmallButton(win, 16, "x", function()
        DB().shown = false
        F:Layout()
        H:Print("medidor de daño oculto. Para verlo: /fhud daño, Shift+clic en el botón del minimapa o Combate > Medidor de daño.")
        if H.Config then H.Config:RefreshAll() end
    end, "Ocultar la ventana (sigue midiendo).")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -6)
    local reset = SmallButton(win, 56, "Reiniciar", function(_, button)
        if IsShiftKeyDown() then F:Reset(); return end
        if H.Config and H.Config.Confirm then
            H.Config:Confirm("¿Borrar todos los datos del medidor de daño?", function() F:Reset() end)
        else
            F:Reset()
        end
    end, "Borra todos los segmentos (pide confirmación; con Shift, sin preguntar). También: /fhud reset meter.")
    reset:SetPoint("RIGHT", close, "LEFT", -2, 0)
    local chat = SmallButton(win, 36, "Chat", function() F:Report() end,
        "Manda el resumen del segmento que estás viendo al chat de grupo o banda (sin grupo, te lo muestra solo a vos).")
    chat:SetPoint("RIGHT", reset, "LEFT", -2, 0)

    local info = win:CreateFontString(nil, "OVERLAY")
    info:SetFont(H.FONT, 10, "OUTLINE")
    info:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -28)
    info:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -28)
    info:SetJustifyH("LEFT")
    win.info = info

    -- Encabezado de columnas
    local hn = win:CreateFontString(nil, "OVERLAY")
    hn:SetFont(H.FONT, 9, "OUTLINE")
    hn:SetTextColor(0.6, 0.6, 0.6)
    hn:SetPoint("TOPLEFT", win, "TOPLEFT", 8 + ROW_H, -43)
    hn:SetText("Habilidad")
    local x = -8
    for j = #COLS, 1, -1 do
        local fs = win:CreateFontString(nil, "OVERLAY")
        fs:SetFont(H.FONT, 9, "OUTLINE")
        fs:SetTextColor(0.6, 0.6, 0.6)
        fs:SetJustifyH("RIGHT")
        fs:SetWidth(COLS[j].w)
        fs:SetPoint("TOPRIGHT", win, "TOPRIGHT", x, -43)
        fs:SetText(COLS[j].label)
        x = x - COLS[j].w
    end

    win.empty = win:CreateFontString(nil, "OVERLAY")
    win.empty:SetFont(H.FONT, 10, "OUTLINE")
    win.empty:SetTextColor(0.6, 0.6, 0.6)
    win.empty:SetPoint("TOP", win, "TOP", 0, -TOP_H - 6)

    win.more = win:CreateFontString(nil, "OVERLAY")
    win.more:SetFont(H.FONT, 9, "OUTLINE")
    win.more:SetTextColor(0.55, 0.55, 0.55)
    win.more:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -8, 5)

    H:RegisterMover("meter", "Medidor de daño", win,
        function() return DB().enabled and DB().shown end)
    win:Hide()
end

---------------------------------------------------------------------------
-- Resumen al chat
---------------------------------------------------------------------------
function F:Report()
    local seg, key = Selected()
    local entries = Collect(seg)
    if not seg or #entries == 0 then
        H:Print("no hay daño en el segmento " .. SEG_LABEL[key] .. ".")
        return
    end
    local dur = max(1, SegDur(seg))
    local where = key == "total" and "total" or (TopMob(seg) or SEG_LABEL[key])
    local lines = {}
    local head = format("ForeverHUD - daño de %s (%s, %s): %s, %s DPS", UnitName("player"), where, Time(dur),
        Short(seg.dmg), Short(seg.dmg / dur))
    if seg.petDmg > 0 and DB().pets then head = head .. format(" + mascota %s", Short(seg.petDmg)) end
    lines[1] = head
    for i = 1, min(#entries, DB().reportLines) do
        local r = entries[i]
        local crit = r.hits > 0 and floor(r.crits / r.hits * 100 + 0.5) or 0
        lines[#lines + 1] = format("%d. %s%s: %s (%d%%), %d golpes, %d%% crít, %s DPS", i, r.name,
            r.pet and " (mascota)" or "", Short(r.dmg), floor(r.pct + 0.5), r.hits, crit, Short(r.dps))
    end
    local chan
    if GetNumRaidMembers() > 0 then chan = "RAID"
    elseif GetNumPartyMembers() > 0 then chan = "PARTY" end
    if chan then
        for _, l in ipairs(lines) do SendChatMessage(l, chan) end
    else
        H:Print("no estás en grupo; el resumen te lo muestro solo a vos:")
        for _, l in ipairs(lines) do DEFAULT_CHAT_FRAME:AddMessage("   " .. l) end
    end
end

---------------------------------------------------------------------------
-- Construccion y eventos
---------------------------------------------------------------------------
local ev

local function LoadData()
    ForeverHUDMeterDB = ForeverHUDMeterDB or {}
    data = ForeverHUDMeterDB
    if type(data.total) ~= "table" then data.total = NewSeg() end
    for _, k in ipairs({ "cur", "prev" }) do
        local s = data[k]
        if type(s) == "table" then
            -- Una pelea que quedo abierta (se corto el juego): se cierra
            s.start, s.mobs = nil, nil
            s.dur = s.dur or 0
        else
            data[k] = nil
        end
    end
end

function F:Toggle()
    local db = DB()
    if not db.enabled then
        db.enabled = true
        db.shown = true
    else
        db.shown = not db.shown
    end
    self:Refresh()
    if H.Config then H.Config:RefreshAll() end
end

function F:Create()
    playerGUID = UnitGUID("player")
    LoadData()
    BuildWindow()

    ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_LOGOUT")
    ev:SetScript("OnEvent", function(_, event, ...)
        if event == "COMBAT_LOG_EVENT_UNFILTERED" then
            local _, sub = ...
            OnCombatLog(sub, select(3, ...))
        elseif event == "PLAYER_REGEN_DISABLED" then
            if DB().enabled and not liveSeg then StartFight(GetTime()) end
        elseif event == "PLAYER_LOGOUT" then
            if liveSeg then EndFight(GetTime()) end
        end
    end)

    local acc, accDraw = 0, 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        accDraw = accDraw + elapsed
        if acc >= 0.25 then
            acc = 0
            if liveSeg and not InCombat() then EndFight(GetTime()) end
        end
        if accDraw >= 0.5 then
            accDraw = 0
            if dirty or liveSeg then F:Draw() end
        end
    end)

    local function Cmd(arg)
        if arg == "reset" or arg == "reiniciar" then F:Reset()
        elseif arg == "chat" then F:Report()
        else F:Toggle() end
    end
    H.commands["daño"] = Cmd
    H.commands["dano"] = Cmd
    H.commands["meter"] = Cmd
    H.commandHelp[#H.commandHelp + 1] = "  /fhud daño           - mostrar u ocultar el medidor de daño (daño chat: resumen al grupo)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud reset meter    - reiniciar el medidor de daño"
end

function F:Refresh()
    if not win then return end
    local db = DB()
    if db.enabled then
        ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    else
        ev:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        if liveSeg then EndFight(GetTime()) end
    end
    self:Layout()
    H:ApplyMoverPosition("meter")
    dirty = true
    self:Draw()
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local function Apply() H:ApplyAll() end

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Medidor de daño (solo el tuyo)")
    y = y - 24
    C:Check(p, 0, y, "Activar", function() return db().enabled end, function(v) db().enabled = v; Apply() end,
        "Apagado no registra nada y oculta la ventana.")
    C:Check(p, 110, y, "Mostrar la ventana", function() return db().shown end,
        function(v) db().shown = v; Apply() end,
        "Oculta sigue midiendo. También: /fhud daño o Shift+clic en el botón del minimapa.")
    y = y - 26
    C:Check(p, 0, y, "Bloquear la ventana (no se arrastra desde el título)",
        function() return db().locked end, function(v) db().locked = v end,
        "Igual se puede mover con el modo mover.")
    y = y - 26
    C:Check(p, 0, y, "Al empezar una pelea, mostrar \"Actual\"",
        function() return db().autoCurrent end, function(v) db().autoCurrent = v end,
        "Si estabas mirando Anterior o Total, vuelve solo a la pelea nueva.")
    y = y - 26
    C:Check(p, 0, y, "Contar mascota, guardianes y tótems (sumados aparte)",
        function() return db().pets end, function(v) db().pets = v; Apply() end,
        "Aparecen al final de la lista con (mascota); el detalle de sus habilidades, al pasar el mouse.")
    y = y - 32
    C:Slider(p, 0, y, "Filas", 4, 20, 1,
        function() return db().rows end, function(v) db().rows = v; Apply() end, nil, 130)
    C:Slider(p, 155, y, "Ancho", 340, 560, 10,
        function() return db().width end, function(v) db().width = v; Apply() end, nil, 130)
    C:Slider(p, 310, y, "Escala", 0.6, 1.6, 0.05,
        function() return db().scale end, function(v) db().scale = v; Apply() end,
        function(v) return floor(v * 100 + 0.5) .. "%" end, 120)
    y = y - 52

    C:Header(p, 0, y, "Resumen y datos")
    y = y - 30
    C:Slider(p, 0, y, "Habilidades en el resumen al chat", 3, 10, 1,
        function() return db().reportLines end, function(v) db().reportLines = v end, nil, 200)
    y = y - 46
    C:Button(p, 0, y, 130, "Mostrar / ocultar", function() F:Toggle() end)
    C:Button(p, 140, y, 130, "Mandar al chat", function() F:Report() end,
        "El segmento que estás viendo, al chat de grupo o banda.")
    C:Button(p, 280, y, 130, "Reiniciar", function()
        C:Confirm("¿Borrar todos los datos del medidor de daño?", function() F:Reset() end)
    end, "Borra la pelea actual, la anterior y el total. También: /fhud reset meter.")
    y = y - 34
    C:Text(p, 0, y,
        "|cff999999Segmentos: Actual (la pelea en curso, o la última), Anterior y Total (todo desde el último reinicio). " ..
        "La pelea empieza al entrar en combate y termina al salir; si no le pegaste a nada, no pisa la anterior. " ..
        "Pasá el mouse por una habilidad para ver golpe promedio, máximo, críticos y fallos. " ..
        "Los datos se guardan por personaje (no se pierden con /reload).|r")
end

function F:ConfigPages()
    return { { key = "meter", title = "Daño", build = function(C, p) F:BuildPage(C, p) end } }
end
