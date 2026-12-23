-- ForeverHUD - Combat\MeterUI.lua
-- (v1.70) Ventanas del medidor estilo Details (el motor esta en Combat\Meter.lua).
-- - Hasta 4 ventanas, cada una con su vista y su pelea (maqueta A).
-- - Clic en el titulo: menu de vistas; clic en la pelea: menu de peleas (maqueta B).
-- - Clic en una barra: detalle de ese jugador con pestañas (maqueta C) o el
--   registro de muerte (maqueta D).
-- - Chat: manda lo que se ve al grupo o banda. Reiniciar: borra todas las peleas.

local H = ForeverHUD
local M = H.Meter
local F = {}
H:RegisterFeature("meter", F)

local floor, min, max, format = math.floor, math.min, math.max, string.format
local band = bit.band
local GetTime, pairs, ipairs = GetTime, pairs, ipairs

local function DB() return H.db.meter end

local ROW_H = 16
local MAX_WIN = 4

local function Short(n) return H.Short(floor((n or 0) + 0.5)) end
local function Time(sec)
    sec = floor((sec or 0) + 0.5)
    return format("%d:%02d", floor(sec / 60), sec % 60)
end
local function Pct(a, b) return b > 0 and floor(a / b * 100 + 0.5) or 0 end
local function Hex(r, g, b) return format("|cff%02x%02x%02x", floor(r * 255), floor(g * 255), floor(b * 255)) end

local function ClassRGB(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.6, 0.6, 0.6
end

-- Color de la barra segun la escuela del hechizo
local SCHOOL = {
    [1] = { 0.85, 0.68, 0.32 }, [2] = { 1, 0.9, 0.5 }, [4] = { 1, 0.45, 0.15 }, [8] = { 0.4, 0.85, 0.3 },
    [16] = { 0.45, 0.75, 1 }, [32] = { 0.6, 0.4, 0.85 }, [64] = { 0.95, 0.55, 0.95 },
}
local function SchoolColor(s)
    s = s or 1
    for _, b in ipairs({ 1, 2, 4, 8, 16, 32, 64 }) do
        if band(s, b) ~= 0 then return SCHOOL[b] end
    end
    return SCHOOL[1]
end
local PET_COLOR = { 0.35, 0.65, 0.55 }

local function SpellIcon(id)
    if id == M.SWING_ID then return "Interface\\Icons\\INV_Sword_04" end
    if not id or id == 0 then return "Interface\\Icons\\Spell_Fire_Fire" end
    return select(3, GetSpellInfo(id)) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

---------------------------------------------------------------------------
-- Vistas (maqueta B)
---------------------------------------------------------------------------
-- kind: actor (una fila por jugador), enemy, death, aura, me (tus habilidades)
-- val(a, dur): numero para ordenar; txt(v, a, total, dur): texto de la derecha
-- tabs: pestañas del detalle
local function Rate(v, dur) return v / max(1, dur) end
local V = {}
local VIEWS = {
    { key = "damage", label = "Daño hecho", group = "Daño", kind = "actor", tabs = "dmg",
      val = function(a) return a.dmg end,
      txt = function(v, a, t, d) return format("%s (%s, %d%%)", Short(v), Short(Rate(v, d)), Pct(v, t)) end },
    { key = "dps", label = "DPS", group = "Daño", kind = "actor", tabs = "dmg",
      val = function(a, d) return Rate(a.dmg, d) end,
      txt = function(v, a) return format("%s (%s)", Short(v), Short(a.dmg)) end },
    { key = "taken", label = "Daño recibido", group = "Daño", kind = "actor", tabs = "taken",
      val = function(a) return a.taken end,
      txt = function(v, a, t, d) return format("%s (%s, %d%%)", Short(v), Short(Rate(v, d)), Pct(v, t)) end },
    { key = "ff", label = "Fuego amigo", group = "Daño", kind = "actor", tabs = "ff",
      val = function(a) return a.ff end,
      txt = function(v, a, t) return format("%s (%d%%)", Short(v), Pct(v, t)) end },
    { key = "enemies", label = "Enemigos", group = "Daño", kind = "enemy" },
    { key = "heal", label = "Curación", group = "Curación", kind = "actor", tabs = "heal",
      val = function(a) return a.heal + a.absorb end,
      txt = function(v, a, t, d) return format("%s (%s, %d%%)", Short(v), Short(Rate(v, d)), Pct(v, t)) end },
    { key = "hps", label = "HPS", group = "Curación", kind = "actor", tabs = "heal",
      val = function(a, d) return Rate(a.heal + a.absorb, d) end,
      txt = function(v, a) return format("%s (%s)", Short(v), Short(a.heal + a.absorb)) end },
    { key = "overheal", label = "Sobrecuración", group = "Curación", kind = "actor", tabs = "heal",
      val = function(a) return a.over end,
      txt = function(v, a) return format("%s (%d%% de lo curado)", Short(v), Pct(v, a.heal + v)) end },
    { key = "absorb", label = "Escudos (estimado)", group = "Curación", kind = "actor", tabs = "heal",
      val = function(a) return a.absorb end,
      txt = function(v, a, t) return format("%s (%d%%)", Short(v), Pct(v, t)) end },
    { key = "healtaken", label = "Curación recibida", group = "Curación", kind = "actor", tabs = "healtaken",
      val = function(a) return a.healTaken end,
      txt = function(v, a, t) return format("%s (%d%%)", Short(v), Pct(v, t)) end },
    { key = "int", label = "Interrupciones", group = "Utilidad", kind = "actor", tabs = "util",
      val = function(a) return a.int end, txt = function(v) return tostring(v) end },
    { key = "disp", label = "Disipaciones", group = "Utilidad", kind = "actor", tabs = "util",
      val = function(a) return a.disp end, txt = function(v) return tostring(v) end },
    { key = "cc", label = "CC roto", group = "Utilidad", kind = "actor", tabs = "util",
      val = function(a) return a.cc end, txt = function(v) return tostring(v) end },
    { key = "rez", label = "Resurrecciones", group = "Utilidad", kind = "actor", tabs = "util",
      val = function(a) return a.rez end, txt = function(v) return tostring(v) end },
    { key = "def", label = "Cooldowns defensivos", group = "Utilidad", kind = "actor", tabs = "util",
      val = function(a) return a.def end, txt = function(v) return tostring(v) end },
    { key = "deaths", label = "Muertes", group = "Otros", kind = "death" },
    { key = "auras", label = "Tiempo activo de auras", group = "Otros", kind = "aura" },
    { key = "me", label = "Solo yo", group = "Otros", kind = "me" },
}
for i, v in ipairs(VIEWS) do v.order = i; V[v.key] = v end
local GROUPS = { "Daño", "Curación", "Utilidad", "Otros" }
F.VIEWS = VIEWS

-- Filas de una vista para una pelea: { name, val, txt, r, g, b, me, id (lo que abre el detalle), icon, tip }
local function SpellRows(spells, total, dur, opts)
    local out = {}
    for name, e in pairs(spells or {}) do
        if e.amt > 0 then
            local c = e.pet and PET_COLOR or SchoolColor(e.school)
            out[#out + 1] = { name = name, val = e.amt, r = c[1], g = c[2], b = c[3], icon = SpellIcon(e.id), spell = e,
                txt = format("%s (%s, %d%%)", Short(e.amt), Short(Rate(e.amt, dur)), Pct(e.amt, total)), opts = opts }
        end
    end
    table.sort(out, function(a, b) return a.val > b.val end)
    return out
end

local function Rows(view, seg)
    local out, total = {}, 0
    if not seg then return out, 0 end
    local dur = max(1, M:Dur(seg))
    if view.kind == "actor" then
        for g, a in pairs(seg.actors) do
            local v = view.val(a, dur)
            if v and v > 0 then
                total = total + v
                local r, gg, b = ClassRGB(a.class)
                out[#out + 1] = { name = a.name, val = v, a = a, id = g, r = r, g = gg, b = b, me = a.me }
            end
        end
        table.sort(out, function(x, y) return x.val > y.val end)
        local sum = 0
        for _, r in ipairs(out) do sum = sum + (view.key == "dps" and r.a.dmg or view.key == "hps" and (r.a.heal + r.a.absorb) or r.val) end
        for _, r in ipairs(out) do r.txt = view.txt(r.val, r.a, (view.key == "dps" or view.key == "hps") and total or sum, dur) end
    elseif view.kind == "enemy" then
        for name, e in pairs(seg.enemies) do
            total = total + e.amt
            out[#out + 1] = { name = name, val = e.amt, id = name, r = 0.75, g = 0.25, b = 0.25 }
        end
        table.sort(out, function(x, y) return x.val > y.val end)
        for _, r in ipairs(out) do r.txt = format("%s (%d%%)", Short(r.val), Pct(r.val, total)) end
    elseif view.kind == "death" then
        for i, d in ipairs(seg.deaths) do
            local r, g, b = ClassRGB(d.class)
            out[#out + 1] = { name = d.name, val = 1, id = i, r = r * 0.6, g = g * 0.6, b = b * 0.6, death = d,
                txt = Time(d.t) .. (d.killer and ("  |cffaaaaaa" .. d.killer .. "|r") or "") }
        end
        total = #out
    elseif view.kind == "aura" then
        for g, a in pairs(seg.actors) do
            local n = 0
            for _ in pairs(a.auras or {}) do n = n + 1 end
            if n > 0 then
                local r, gg, b = ClassRGB(a.class)
                out[#out + 1] = { name = a.name, val = n, a = a, id = g, r = r, g = gg, b = b, me = a.me,
                    txt = n .. (n == 1 and " aura" or " auras") }
            end
        end
        table.sort(out, function(x, y) return x.name < y.name end)
        total = #out
    elseif view.kind == "me" then
        for g, a in pairs(seg.actors) do
            if a.me then
                out = SpellRows(a.spells, a.dmg, dur)
                for _, r in ipairs(out) do r.id = g end
                total = a.dmg
            end
        end
    end
    return out, total
end
F.Rows = Rows

---------------------------------------------------------------------------
-- Piezas comunes: botones chicos, filas, menu emergente
---------------------------------------------------------------------------
local function SmallButton(parent, w, text, onClick, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w)
    b:SetHeight(16)
    b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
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
        local ok, err = pcall(onClick, self, button)
        if not ok then H:Print("|cffff4040ERROR en el medidor:|r " .. tostring(err)) end
    end)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
        if tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.text:GetText() or text, 1, 0.82, 0)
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

-- Fila: barra con icono opcional, texto a la izquierda y a la derecha
local function NewRow(parent)
    local r = CreateFrame("StatusBar", nil, parent)
    r:SetStatusBarTexture(H.BAR_TEX)
    r:SetMinMaxValues(0, 1)
    r:SetHeight(ROW_H - 1)
    local bg = r:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(r)
    bg:SetTexture(H.FLAT)
    bg:SetVertexColor(0, 0, 0, 0.45)
    r.icon = r:CreateTexture(nil, "OVERLAY")
    r.icon:SetWidth(ROW_H - 3)
    r.icon:SetHeight(ROW_H - 3)
    r.icon:SetPoint("LEFT", r, "LEFT", 1, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.left = r:CreateFontString(nil, "OVERLAY")
    r.left:SetFont(H.FONT, 10, "OUTLINE")
    r.left:SetJustifyH("LEFT")
    r.right = r:CreateFontString(nil, "OVERLAY")
    r.right:SetFont(H.FONT, 10, "OUTLINE")
    r.right:SetJustifyH("RIGHT")
    r.right:SetPoint("RIGHT", r, "RIGHT", -3, 0)
    r:EnableMouse(true)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.Set = function(self, d, top, width)
        self.data = d
        self:SetStatusBarColor(d.r * 0.8, d.g * 0.8, d.b * 0.8, 0.9)
        self:SetValue(top > 0 and min(1, d.val / top) or 0)
        self.left:ClearAllPoints()
        if d.icon then
            self.icon:SetTexture(d.icon)
            self.icon:Show()
            self.left:SetPoint("LEFT", self.icon, "RIGHT", 3, 0)
        else
            self.icon:Hide()
            self.left:SetPoint("LEFT", self, "LEFT", 4, 0)
        end
        self.left:SetText(d.name or "?")
        self.right:SetText(d.txt or "")
        local rw = self.right:GetStringWidth() or 60
        self.left:SetWidth(max(30, (width or 280) - rw - (d.icon and ROW_H or 0) - 14))
        if d.me then self.left:SetTextColor(1, 0.85, 0.3) else self.left:SetTextColor(1, 1, 1) end
        self:Show()
    end
    return r
end

-- Menu emergente con columnas (estilo ForeverHUD). Se cierra al elegir o al hacer clic afuera.
local pop, catcher
local function ClosePopup()
    if pop then pop:Hide() end
    if catcher then catcher:Hide() end
end

local function Popup(anchor, columns)
    if not pop then
        catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("DIALOG")
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:SetScript("OnClick", ClosePopup)
        catcher:Hide()
        pop = H:Panel(UIParent, 100, 100)
        pop:SetFrameStrata("FULLSCREEN_DIALOG")
        pop:EnableMouse(true)
        pop:SetClampedToScreen(true)
        pop.items, pop.heads = {}, {}
    end
    for _, it in ipairs(pop.items) do it:Hide() end
    for _, h in ipairs(pop.heads) do h:Hide() end
    local ni, nh, x, maxH = 0, 0, 8, 0
    local COL_W = 150
    for _, col in ipairs(columns) do
        local y = -8
        for _, sec in ipairs(col) do
            nh = nh + 1
            local h = pop.heads[nh]
            if not h then
                h = pop:CreateFontString(nil, "OVERLAY")
                h:SetFont(H.FONT, 10, "OUTLINE")
                pop.heads[nh] = h
            end
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", pop, "TOPLEFT", x, y)
            h:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
            h:SetText(sec.title)
            h:Show()
            y = y - 15
            for _, item in ipairs(sec.items) do
                ni = ni + 1
                local b = pop.items[ni]
                if not b then
                    b = CreateFrame("Button", nil, pop)
                    b:SetHeight(14)
                    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
                    b.t = b:CreateFontString(nil, "OVERLAY")
                    b.t:SetFont(H.FONT, 10)
                    b.t:SetPoint("LEFT", b, "LEFT", 4, 0)
                    b.t:SetJustifyH("LEFT")
                    pop.items[ni] = b
                end
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", pop, "TOPLEFT", x, y)
                b:SetWidth(col.width or COL_W)
                b.t:SetWidth((col.width or COL_W) - 6)
                b.t:SetText(item.text)
                if item.checked then b.t:SetTextColor(1, 0.85, 0.3) else b.t:SetTextColor(0.92, 0.92, 0.92) end
                local fn = item.func
                b:SetScript("OnClick", function()
                    ClosePopup()
                    H:Sound("igMainMenuOptionCheckBoxOn")
                    local ok, err = pcall(fn)
                    if not ok then H:Print("|cffff4040ERROR en el medidor:|r " .. tostring(err)) end
                end)
                b:Show()
                y = y - 14
            end
            y = y - 6
        end
        maxH = max(maxH, -y)
        x = x + (col.width or COL_W) + 8
    end
    pop:SetWidth(x + 2)
    pop:SetHeight(maxH + 4)
    pop:ClearAllPoints()
    pop:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    catcher:Show()
    pop:Show()
end

---------------------------------------------------------------------------
-- Detalle (maquetas C y D)
---------------------------------------------------------------------------
local det
local DET_W, DET_ROWS = 440, 14
local TABS = {
    dmg = { { "spells", "Habilidades" }, { "targets", "Objetivos" }, { "graph", "Gráfico" } },
    heal = { { "heals", "Habilidades" }, { "healT", "Curados" }, { "graph", "Gráfico" } },
    taken = { { "takenS", "Golpes" }, { "takenFrom", "Fuentes" }, { "graph", "Gráfico" } },
    healtaken = { { "healFrom", "Quién lo curó" } },
    ff = { { "ffT", "A quién" } },
    util = { { "util", "Detalle" } },
    aura = { { "BUFF", "Buffs" }, { "DEBUFF", "Debuffs" } },
    enemy = { { "by", "Atacantes" } },
    death = { { "death", "Últimos segundos" } },
}
local UTIL_TITLE = { int = "Qué interrumpió", disp = "Qué disipó", cc = "Qué CC rompió", rez = "A quién levantó", def = "Cuáles usó" }

-- Lista simple de { [nombre] = cantidad }
local function NamedRows(tbl, total, fmt)
    local out = {}
    for name, v in pairs(tbl or {}) do
        if v > 0 then
            out[#out + 1] = { name = name, val = v, r = 0.55, g = 0.5, b = 0.35,
                txt = fmt and fmt(v) or format("%s (%d%%)", Short(v), Pct(v, total)) }
        end
    end
    table.sort(out, function(a, b) return a.val > b.val end)
    return out
end

local function SpellTip(row, e)
    GameTooltip:SetOwner(row, "ANCHOR_LEFT")
    local c = e.pet and PET_COLOR or SchoolColor(e.school)
    GameTooltip:SetText(row.data.name, c[1], c[2], c[3])
    local function L(a, b) GameTooltip:AddDoubleLine(a, b, 1, 0.82, 0, 1, 1, 1) end
    L("Total", Short(e.amt))
    local hits = e.tick > 0 and (e.tick == e.n and (e.n .. " tics") or format("%d (%d tics)", e.n, e.tick)) or tostring(e.n)
    L("Golpes", hits)
    L("Críticos", format("%d (%d%%)", e.crit, Pct(e.crit, e.n)))
    local normals = e.n - e.crit
    if normals > 0 and not e.abs then L("Normal", format("promedio %s, máx %s", Short((e.amt - e.critAmt) / normals), Short(e.max))) end
    if e.crit > 0 then L("Crítico", format("promedio %s, máx %s", Short(e.critAmt / e.crit), Short(e.maxCrit))) end
    if e.over and e.over > 0 then L("Sobrecuración", format("%s (%d%%)", Short(e.over), Pct(e.over, e.amt + e.over))) end
    if e.abs then L("Absorbido (estimado)", Short(e.abs)) end
    if e.miss and e.miss > 0 then
        local parts = {}
        for t, n in pairs(e.mt or {}) do parts[#parts + 1] = (M.MISS_NAMES[t] or t) .. " " .. n end
        table.sort(parts)
        GameTooltip:AddDoubleLine("Fallos", format("%d (%d%%)", e.miss, Pct(e.miss, e.n + e.miss)), 1, 0.82, 0, 1, 0.5, 0.5)
        if #parts > 0 then GameTooltip:AddLine(table.concat(parts, ", "), 0.7, 0.7, 0.7, true) end
    end
    if e.src then GameTooltip:AddLine("De: " .. e.src, 0.7, 0.7, 0.7) end
    GameTooltip:Show()
end

local function RowTip(row)
    local d = row.data
    if not d then return end
    if d.spell then return SpellTip(row, d.spell) end
    if d.tip then
        GameTooltip:SetOwner(row, "ANCHOR_LEFT")
        GameTooltip:SetText(d.name, 1, 0.82, 0)
        for _, l in ipairs(d.tip) do GameTooltip:AddLine(l, 1, 1, 1, true) end
        GameTooltip:Show()
    end
end

local function DetailRows(st)
    local seg = M:Seg(st.segId)
    if not seg then return {}, "Esa pelea ya no está guardada." end
    local dur = max(1, M:Dur(seg))
    local tab = st.tab
    if st.kind == "enemy" then
        local e = seg.enemies[st.id]
        if not e then return {} end
        local out = {}
        for g, v in pairs(e.by) do
            local a = seg.actors[g]
            local r, gg, b = ClassRGB(a and a.class)
            out[#out + 1] = { name = a and a.name or "?", val = v, r = r, g = gg, b = b, me = a and a.me,
                txt = format("%s (%d%%)", Short(v), Pct(v, e.amt)) }
        end
        table.sort(out, function(x, y) return x.val > y.val end)
        return out
    elseif st.kind == "death" then
        local d = seg.deaths[st.id]
        if not d then return {} end
        local out = {}
        for _, x in ipairs(d.ev) do
            local dmg = x.k == "d"
            local who = (x.s or "?") .. (x.src and (" (" .. x.src .. ")") or "") .. (x.c and " (crít)" or "")
            out[#out + 1] = { name = format("%.1fs  %s", x.dt, who), val = (x.hp or 0) / 100,
                r = dmg and 0.6 or 0.25, g = dmg and 0.18 or 0.55, b = dmg and 0.18 or 0.25,
                txt = (dmg and "|cffff6b6b-" or "|cff6bdc6b+") .. Short(x.a) .. "|r" .. (x.hp and ("  " .. x.hp .. "%") or "") }
        end
        local foot = (#d.unused > 0) and ("Defensivos de su clase sin usar en la pelea: " .. table.concat(d.unused, ", "))
            or "Usó todos los defensivos de su clase (o no tiene ninguno en la lista)."
        if #out == 0 then foot = "No llegó nada en los últimos segundos (estaba lejos del registro). " .. foot end
        return out, foot
    end
    local a = seg.actors[st.id]
    if not a then return {}, "Ese jugador no tiene datos en esta pelea." end
    if st.kind == "aura" then
        local out = {}
        for name, e in pairs(a.auras or {}) do
            if e.kind == tab then
                local up = e.up + ((e.since and seg == M:Live()) and (GetTime() - e.since) or 0)
                local p = min(100, Pct(up, dur))
                local c = tab == "BUFF" and { 0.3, 0.6, 0.9 } or { 0.8, 0.35, 0.35 }
                out[#out + 1] = { name = name, val = p / 100, icon = SpellIcon(e.id), r = c[1], g = c[2], b = c[3],
                    txt = format("%d%%  |cffaaaaaa%s, %d %s|r", p, Time(up), e.apps, e.apps == 1 and "vez" or "veces") }
            end
        end
        table.sort(out, function(x, y) return x.val > y.val end)
        return out, seg.total and "En el total, el tiempo activo cuenta solo durante las peleas." or nil
    end
    if tab == "spells" then return SpellRows(a.spells, a.dmg, dur)
    elseif tab == "heals" then return SpellRows(a.heals, a.heal + a.absorb, dur)
    elseif tab == "takenS" then return SpellRows(a.takenS, a.taken, dur)
    elseif tab == "targets" then return NamedRows(a.targets, a.dmg)
    elseif tab == "healT" then return NamedRows(a.healT, a.heal + a.absorb)
    elseif tab == "takenFrom" then return NamedRows(a.takenFrom, a.taken)
    elseif tab == "healFrom" then return NamedRows(a.healFrom, a.healTaken)
    elseif tab == "ffT" then return NamedRows(a.ffT, a.ff)
    elseif tab == "util" then
        return NamedRows(a.util and a.util[st.view], 0, function(v) return tostring(v) end)
    end
    return {}
end

local function GraphData(st)
    local seg = M:Seg(st.segId)
    if not seg or seg.total then return nil, "El gráfico está en cada pelea, no en el total." end
    local a = seg.actors[st.id]
    local k = st.tabs == "heal" and "h" or st.tabs == "taken" and "t" or "d"
    local tl = a and a.tl and a.tl[k]
    if not tl then return nil, "Sin datos para el gráfico." end
    return tl, nil, M:Dur(seg)
end

local function DrawGraph(st)
    local g = det.graph
    for _, b in ipairs(g.bars) do b:Hide() end
    local tl, msg, dur = GraphData(st)
    g:Show()
    if not tl then
        g.msg:SetText(msg)
        g.top:SetText("")
        g.l:SetText("")
        g.r:SetText("")
        return
    end
    g.msg:SetText("")
    local n = max(1, floor(dur / M.BUCKET) + 1)
    local cols = min(n, 70)
    local per = n / cols
    local vals, top = {}, 1
    for c = 1, cols do
        local s, cnt = 0, 0
        for i = floor((c - 1) * per) + 1, max(floor((c - 1) * per) + 1, floor(c * per)) do
            s = s + (tl[i] or 0)
            cnt = cnt + 1
        end
        vals[c] = s / (cnt * M.BUCKET)
        if vals[c] > top then top = vals[c] end
    end
    local W, Hh = DET_W - 24, 150
    local bw = W / cols
    for c = 1, cols do
        local b = g.bars[c]
        if not b then
            b = g:CreateTexture(nil, "ARTWORK")
            b:SetTexture(H.FLAT)
            g.bars[c] = b
        end
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", (c - 1) * bw, 14)
        b:SetWidth(max(1, bw - 1))
        b:SetHeight(max(1, vals[c] / top * (Hh - 30)))
        b:SetVertexColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.85)
        b:Show()
    end
    local what = st.tabs == "heal" and "HPS" or st.tabs == "taken" and "Daño recibido por segundo" or "DPS"
    g.top:SetText(format("%s máx: %s", what, Short(top)))
    g.l:SetText("0:00")
    g.r:SetText(Time(dur))
end

function F:DrawDetail()
    if not det or not det:IsShown() then return end
    local st = det.st
    local tabs = TABS[st.tabs] or {}
    for i, b in ipairs(det.tabs) do
        local t = tabs[i]
        if t then
            b.text:SetText(t[2])
            b.key = t[1]
            b:SetActive(t[1] == st.tab)
            b:Show()
        else
            b:Hide()
        end
    end
    if st.tabs == "util" and det.tabs[1]:IsShown() then det.tabs[1].text:SetText(UTIL_TITLE[st.view] or "Detalle") end
    local seg = M:Seg(st.segId)
    local vw = V[st.view]
    det.title:SetText(format("%s · %s", st.name or "?", vw and vw.label or ""))
    det.sub:SetText(format("%s · %s", M:SegName(seg), Time(M:Dur(seg))))
    if st.tab == "graph" then
        for _, r in ipairs(det.rows) do r:Hide() end
        det.foot:SetText("")
        DrawGraph(st)
        return
    end
    det.graph:Hide()
    local rows, foot = DetailRows(st)
    det.list = rows
    local top = 0
    for _, r in ipairs(rows) do if r.val > top then top = r.val end end
    if st.kind == "death" or st.kind == "aura" then top = 1 end
    det.scroll = max(0, min(det.scroll or 0, #rows - DET_ROWS))
    for i = 1, DET_ROWS do
        local r = det.rows[i]
        local d = rows[i + det.scroll]
        if d then r:Set(d, top, DET_W - 16) else r:Hide() end
    end
    local more = #rows > DET_ROWS and format("  (%d-%d de %d, rueda del mouse)", det.scroll + 1, min(#rows, det.scroll + DET_ROWS), #rows) or ""
    det.foot:SetText((foot or (#rows == 0 and "Nada en esta pestaña." or "")) .. more)
end

local function BuildDetail()
    det = H:Panel(UIParent, DET_W, 34 + 22 + DET_ROWS * ROW_H + 40)
    det:SetFrameStrata("HIGH")
    det:EnableMouse(true)
    det:EnableMouseWheel(true)
    det:SetMovable(true)
    det:SetClampedToScreen(true)
    det:RegisterForDrag("LeftButton")
    det:SetScript("OnDragStart", function(self) self:StartMoving() end)
    det:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)
        local p, _, rp, x, y = self:GetPoint()
        H.db.pos.meterDetail = { p, rp or p, x, y }
    end)
    det:SetScript("OnMouseWheel", function(_, delta)
        det.scroll = (det.scroll or 0) - delta
        F:DrawDetail()
    end)
    det.title = det:CreateFontString(nil, "OVERLAY")
    det.title:SetFont(H.FONT, 11, "OUTLINE")
    det.title:SetPoint("TOPLEFT", det, "TOPLEFT", 8, -8)
    det.title:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
    det.sub = det:CreateFontString(nil, "OVERLAY")
    det.sub:SetFont(H.FONT, 9, "OUTLINE")
    det.sub:SetTextColor(0.6, 0.6, 0.6)
    det.sub:SetPoint("TOPLEFT", det, "TOPLEFT", 8, -22)
    local close = SmallButton(det, 16, "x", function() det:Hide() end, "Cerrar el detalle.")
    close:SetPoint("TOPRIGHT", det, "TOPRIGHT", -6, -6)
    local chat = SmallButton(det, 36, "Chat", function() F:ReportDetail() end, "Manda esta pestaña al chat de grupo o banda.")
    chat:SetPoint("RIGHT", close, "LEFT", -2, 0)
    det.tabs = {}
    for i = 1, 3 do
        local b = SmallButton(det, 92, "", function(self)
            det.st.tab = self.key
            det.scroll = 0
            F:DrawDetail()
        end)
        b:SetPoint("TOPLEFT", det, "TOPLEFT", 8 + (i - 1) * 96, -36)
        det.tabs[i] = b
    end
    det.rows = {}
    for i = 1, DET_ROWS do
        local r = NewRow(det)
        r:SetPoint("TOPLEFT", det, "TOPLEFT", 8, -56 - (i - 1) * ROW_H)
        r:SetPoint("TOPRIGHT", det, "TOPRIGHT", -8, -56 - (i - 1) * ROW_H)
        r:SetScript("OnEnter", RowTip)
        r:Hide()
        det.rows[i] = r
    end
    local g = CreateFrame("Frame", nil, det)
    g:SetPoint("TOPLEFT", det, "TOPLEFT", 12, -60)
    g:SetWidth(DET_W - 24)
    g:SetHeight(150)
    g.bars = {}
    g.top = g:CreateFontString(nil, "OVERLAY")
    g.top:SetFont(H.FONT, 9, "OUTLINE")
    g.top:SetPoint("TOPLEFT", g, "TOPLEFT", 0, 0)
    g.l = g:CreateFontString(nil, "OVERLAY")
    g.l:SetFont(H.FONT, 9, "OUTLINE")
    g.l:SetTextColor(0.6, 0.6, 0.6)
    g.l:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", 0, 0)
    g.r = g:CreateFontString(nil, "OVERLAY")
    g.r:SetFont(H.FONT, 9, "OUTLINE")
    g.r:SetTextColor(0.6, 0.6, 0.6)
    g.r:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", 0, 0)
    g.msg = g:CreateFontString(nil, "OVERLAY")
    g.msg:SetFont(H.FONT, 10, "OUTLINE")
    g.msg:SetTextColor(0.6, 0.6, 0.6)
    g.msg:SetPoint("CENTER", g, "CENTER", 0, 0)
    g:Hide()
    det.graph = g
    det.foot = det:CreateFontString(nil, "OVERLAY")
    det.foot:SetFont(H.FONT, 9, "OUTLINE")
    det.foot:SetTextColor(0.7, 0.7, 0.7)
    det.foot:SetPoint("BOTTOMLEFT", det, "BOTTOMLEFT", 8, 7)
    det.foot:SetWidth(DET_W - 16)
    det.foot:SetJustifyH("LEFT")
    det:Hide()
end

function F:OpenDetail(win, d)
    local cfg = win.cfg
    local view = V[cfg.view] or V.damage
    local st = { segId = cfg.segId or (M:Seg() and M:Seg().id), view = view.key, kind = "actor", id = d.id, name = d.name }
    if view.kind == "enemy" then st.kind, st.tabs = "enemy", "enemy"
    elseif view.kind == "death" then st.kind, st.tabs = "death", "death"
    elseif view.kind == "aura" then st.kind, st.tabs = "aura", "aura"
    elseif view.kind == "me" then st.view, st.tabs, st.name = "damage", "dmg", UnitName("player")
    else st.tabs = view.tabs end
    st.tab = TABS[st.tabs][1][1]
    if not det then BuildDetail() end
    det.st = st
    det.scroll = 0
    local p = H.db.pos.meterDetail or H.defaults.pos.meterDetail
    det:ClearAllPoints()
    det:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    det:Show()
    self:DrawDetail()
end

---------------------------------------------------------------------------
-- Ventanas (maqueta A)
---------------------------------------------------------------------------
local wins = {}

local function WinSeg(w)
    return M:Seg(w.cfg.segId) or M:Seg()
end

function F:DrawWindow(w)
    if not w.frame:IsShown() then return end
    local cfg = w.cfg
    local view = V[cfg.view] or V.damage
    local seg = WinSeg(w)
    w.viewBtn.text:SetText(view.label)
    w.viewBtn:SetWidth(max(60, (w.viewBtn.text:GetStringWidth() or 50) + 22))
    local segTxt = seg and (M:SegName(seg) .. " · " .. Time(M:Dur(seg))) or "Sin peleas"
    if seg and seg == M:Live() then segTxt = "|cff40ff40" .. segTxt .. "|r"
    elseif seg and seg.boss and not seg.total then segTxt = segTxt .. (seg.killed and " |cff40ff40(muerto)|r" or " |cffff6060(wipe)|r") end
    w.segBtn.text:SetText(segTxt)
    local room = max(40, cfg.width - w.viewBtn:GetWidth() - 136)
    local sw = min(room, max(60, (w.segBtn.text:GetStringWidth() or 50) + 14))
    w.segBtn:SetWidth(sw)
    w.segBtn.text:SetWidth(sw - 6)
    local rows, total = Rows(view, seg)
    w.list = rows
    local n = cfg.rows
    w.scroll = max(0, min(w.scroll or 0, #rows - n))
    local top = 0
    for _, r in ipairs(rows) do if r.val > top then top = r.val end end
    if view.kind == "death" or view.kind == "aura" then top = 1 end
    for i = 1, n do
        local r = w.rows[i]
        if not r then
            r = NewRow(w.frame)
            r:SetPoint("TOPLEFT", w.frame, "TOPLEFT", 5, -26 - (i - 1) * ROW_H)
            r:SetPoint("TOPRIGHT", w.frame, "TOPRIGHT", -5, -26 - (i - 1) * ROW_H)
            r:SetScript("OnMouseUp", function(self, button)
                if button == "LeftButton" and self.data and self.data.id then
                    local ok, err = pcall(F.OpenDetail, F, w, self.data)
                    if not ok then H:Print("|cffff4040ERROR en el medidor:|r " .. tostring(err)) end
                end
            end)
            r:SetScript("OnEnter", function(self)
                if self.data and self.data.spell then return SpellTip(self, self.data.spell) end
                if self.data then
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                    GameTooltip:SetText(self.data.name, 1, 0.82, 0)
                    GameTooltip:AddLine(self.data.txt or "", 1, 1, 1)
                    GameTooltip:AddLine("Clic: ver el detalle", 0.6, 0.9, 0.6)
                    GameTooltip:Show()
                end
            end)
            w.rows[i] = r
        end
        local d = rows[i + w.scroll]
        if d then
            local plain = d.name
            d.name = (i + w.scroll) .. ". " .. plain
            r:Set(d, top, cfg.width - 10)
            d.name = plain
        else
            r:Hide()
        end
    end
    for i = n + 1, #w.rows do w.rows[i]:Hide() end
    -- Pie: total de la vista
    local foot
    if not seg then
        foot = "Sin datos todavía: las peleas empiezan solas al entrar en combate."
    elseif #rows == 0 then
        foot = "Nada en esta pelea para esta vista."
    elseif view.kind == "actor" and (view.key == "damage" or view.key == "dps") then
        local sum = 0
        for _, r in ipairs(rows) do sum = sum + r.a.dmg end
        foot = format("Total %s · %s DPS", Short(sum), Short(sum / max(1, M:Dur(seg))))
    elseif view.kind == "actor" and (view.key == "heal" or view.key == "hps") then
        local sum = 0
        for _, r in ipairs(rows) do sum = sum + r.a.heal + r.a.absorb end
        foot = format("Total %s · %s HPS", Short(sum), Short(sum / max(1, M:Dur(seg))))
    elseif view.kind == "death" then
        foot = #rows .. (#rows == 1 and " muerte" or " muertes") .. " · clic para ver el registro"
    else
        foot = "Total " .. Short(total)
    end
    if #rows > n then foot = foot .. format("  (%d-%d de %d)", w.scroll + 1, min(#rows, w.scroll + n), #rows) end
    w.foot:SetText(foot)
end

function F:DrawAll()
    for _, w in ipairs(wins) do
        if w.cfg then
            local ok, err = pcall(F.DrawWindow, F, w)
            if not ok and not F.errShown then
                F.errShown = true
                H:Print("|cffff4040ERROR en el medidor:|r " .. tostring(err))
            end
        end
    end
    pcall(F.DrawDetail, F)
    M.dirty = false
end

-- Menu de vistas
local function ViewMenu(w)
    local cols = {}
    for gi, gname in ipairs(GROUPS) do
        local items = {}
        for _, v in ipairs(VIEWS) do
            if v.group == gname then
                items[#items + 1] = { text = v.label, checked = w.cfg.view == v.key, func = function()
                    w.cfg.view = v.key
                    w.scroll = 0
                    F:DrawWindow(w)
                end }
            end
        end
        local c = (gi <= 2) and gi or (gi - 2)
        cols[c] = cols[c] or {}
        cols[c][#cols[c] + 1] = { title = gname, items = items }
    end
    Popup(w.viewBtn, cols)
end

-- Menu de peleas
local function SegMenu(w)
    local items = {}
    local d = M:Data()
    items[#items + 1] = { text = "Seguir la pelea actual", checked = w.cfg.segId == nil, func = function()
        w.cfg.segId = nil
        F:DrawWindow(w)
    end }
    for i, s in ipairs(d and d.segs or {}) do
        if i > 20 then break end
        local name = M:SegName(s)
        local tag = ""
        if s == M:Live() then tag = " |cff40ff40(en curso)|r"
        elseif s.boss then tag = s.killed and " |cff40ff40(jefe)|r" or " |cffff6060(wipe)|r" end
        items[#items + 1] = { text = format("%s%s · %s", name, tag, Time(M:Dur(s))), checked = w.cfg.segId == s.id, func = function()
            w.cfg.segId = s.id
            F:DrawWindow(w)
        end }
    end
    items[#items + 1] = { text = "Total de todas las peleas", checked = w.cfg.segId == 0, func = function()
        w.cfg.segId = 0
        F:DrawWindow(w)
    end }
    Popup(w.segBtn, { { width = 230, { title = "Peleas", items = items } } })
end

local function SaveWinPos(i)
    H:SaveMoverPosition("meter" .. i)
end

local function BuildWindow(i)
    local w = { index = i, rows = {} }
    local f = H:Panel(UIParent, 300, 100)
    w.frame = f
    f:SetFrameStrata("MEDIUM")
    -- (v1.70.1) por encima de las barras del rastreador de auras y lo demas de la misma capa
    f:SetFrameLevel(20)
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if (w.cfg and w.cfg.locked) or H.moveMode then return end
        self:StartMoving()
        self.moving = true
    end)
    f:SetScript("OnDragStop", function(self)
        if not self.moving then return end
        self.moving = nil
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)
        SaveWinPos(i)
    end)
    f:SetScript("OnMouseWheel", function(_, delta)
        w.scroll = (w.scroll or 0) - delta
        F:DrawWindow(w)
    end)
    f:SetScript("OnShow", function() F:DrawWindow(w) end)

    w.viewBtn = SmallButton(f, 90, "Daño hecho", function() ViewMenu(w) end,
        "Elegir qué medir: daño, curación, daño recibido, muertes, interrupciones, auras...")
    w.viewBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -5)
    w.viewBtn.text:SetTextColor(1, 0.85, 0.3)
    w.segBtn = SmallButton(f, 110, "", function() SegMenu(w) end,
        "Elegir la pelea: la actual (o la última), una anterior o el total. Verde: en curso.")
    w.segBtn:SetPoint("LEFT", w.viewBtn, "RIGHT", 3, 0)
    -- (v1.70.1) una sola linea: si no entra, se corta con "..." (antes se partia en dos)
    w.segBtn.text:SetHeight(11)
    w.segBtn.text:SetNonSpaceWrap(false)

    w.close = SmallButton(f, 16, "x", function()
        if i == 1 then
            DB().windows[1].shown = false
            H:Print("medidor oculto (sigue midiendo). Para verlo: /fhud daño o Shift+clic en el botón del minimapa.")
        else
            table.remove(DB().windows, i)
        end
        F:Refresh()
        if H.Config then H.Config:RefreshAll() end
    end, i == 1 and "Ocultar la ventana (sigue midiendo)." or "Cerrar esta ventana.")
    w.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, -5)
    w.add = SmallButton(f, 16, "+", function()
        local ws = DB().windows
        if #ws >= MAX_WIN then H:Print("hasta " .. MAX_WIN .. " ventanas.") return end
        local nv = ({ "heal", "taken", "deaths" })[#ws] or "damage"
        ws[#ws + 1] = { view = nv, shown = true, locked = false, rows = 8, width = 300, scale = 1 }
        F:Refresh()
        if H.Config then H.Config:RefreshAll() end
    end, "Abrir otra ventana (hasta 4), cada una con su vista y su pelea.")
    w.add:SetPoint("RIGHT", w.close, "LEFT", -2, 0)
    w.reset = SmallButton(f, 50, "Reiniciar", function()
        if IsShiftKeyDown() then M:Reset() return end
        H.Config:Confirm("¿Borrar todas las peleas del medidor?", function() M:Reset() end)
    end, "Borra todas las peleas (pide confirmación; con Shift, sin preguntar). También: /fhud reset meter.")
    w.reset:SetPoint("RIGHT", w.add, "LEFT", -2, 0)
    w.chat = SmallButton(f, 32, "Chat", function() F:Report(w) end,
        "Manda lo que se ve al chat de grupo o banda (sin grupo, te lo muestra solo a vos).")
    w.chat:SetPoint("RIGHT", w.reset, "LEFT", -2, 0)

    w.foot = f:CreateFontString(nil, "OVERLAY")
    w.foot:SetFont(H.FONT, 9, "OUTLINE")
    w.foot:SetTextColor(0.6, 0.6, 0.6)
    w.foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 7, 5)
    w.foot:SetJustifyH("LEFT")

    H:RegisterMover("meter" .. i, i == 1 and "Medidor" or ("Medidor " .. i), f,
        function() local c = DB().windows[i]; return DB().enabled and c and c.shown end, {
        page = "meter",
        quick = function()
            local function W() return H.db.meter.windows[i] or {} end
            return {
                H.QuickNum(W, "rows", "Filas", 4, 25, 1),
                H.QuickNum(W, "width", "Ancho", 220, 500, 10),
                H.QuickNum(W, "scale", "Escala", 0.6, 1.6, 0.05, "dec"),
                H.QuickBool(W, "locked", "Bloquear (no se arrastra)"),
            }
        end })
    f:Hide()
    wins[i] = w
    return w
end

function F:Layout()
    local db = DB()
    for i = 1, MAX_WIN do
        local w = wins[i]
        local cfg = db.windows[i]
        w.cfg = cfg
        if cfg and db.enabled and cfg.shown then
            cfg.rows = cfg.rows or 8
            cfg.width = cfg.width or 300
            w.frame:SetScale(cfg.scale or 1)
            w.frame:SetWidth(cfg.width)
            w.frame:SetHeight(26 + cfg.rows * ROW_H + 18)
            w.frame:Show()
            H:ApplyMoverPosition("meter" .. i)
        else
            w.frame:Hide()
        end
    end
    if not db.enabled and det then det:Hide() end
end

---------------------------------------------------------------------------
-- Resumen al chat
---------------------------------------------------------------------------
local function Send(lines)
    local chan
    if GetNumRaidMembers() > 0 then chan = "RAID"
    elseif GetNumPartyMembers() > 0 then chan = "PARTY" end
    for i, l in ipairs(lines) do
        l = l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "")
        lines[i] = l:sub(1, 250)
    end
    if chan then
        for _, l in ipairs(lines) do SendChatMessage(l, chan) end
    else
        H:Print("no estás en grupo; el resumen te lo muestro solo a vos:")
        for _, l in ipairs(lines) do DEFAULT_CHAT_FRAME:AddMessage("   " .. l) end
    end
end

function F:Report(w)
    w = w or wins[1]
    local view = V[w.cfg.view] or V.damage
    local seg = WinSeg(w)
    local rows = Rows(view, seg)
    if not seg or #rows == 0 then
        H:Print("no hay nada para mandar en " .. view.label .. ".")
        return
    end
    local lines = { format("ForeverHUD - %s (%s, %s):", view.label, M:SegName(seg), Time(M:Dur(seg))) }
    for i = 1, min(#rows, DB().reportLines) do
        local r = rows[i]
        lines[#lines + 1] = format("%d. %s: %s", i, r.name, r.txt or "")
    end
    Send(lines)
end

function F:ReportDetail()
    if not det or not det.list then return end
    local st = det.st
    local seg = M:Seg(st.segId)
    local vw = V[st.view]
    local tabName = ""
    for _, t in ipairs(TABS[st.tabs] or {}) do if t[1] == st.tab then tabName = t[2] end end
    local lines = { format("ForeverHUD - %s, %s (%s) en %s:", st.name or "?", vw and vw.label or "", tabName, M:SegName(seg)) }
    for i = 1, min(#det.list, max(DB().reportLines, st.kind == "death" and 10 or 0)) do
        local r = det.list[i]
        lines[#lines + 1] = format("%d. %s: %s", i, r.name, r.txt or "")
    end
    Send(lines)
end

---------------------------------------------------------------------------
-- Construccion, comandos y refresco
---------------------------------------------------------------------------
local function Migrate()
    local db = DB()
    if db.v2 then return end
    db.v2 = true
    -- v1.7 a v1.69: una sola ventana con opciones arriba de todo
    local w1 = db.windows[1]
    if db.rows then w1.rows = db.rows end
    if db.scale then w1.scale = db.scale end
    if db.shown ~= nil then w1.shown = db.shown end
    if db.locked ~= nil then w1.locked = db.locked end
    db.rows, db.width, db.scale, db.shown, db.locked, db.segment = nil, nil, nil, nil, nil, nil
    if H.db.pos.meter and not H.db.pos.meter1 then H.db.pos.meter1 = H.db.pos.meter end
    H.db.pos.meter = nil
end

function F:Toggle()
    local db = DB()
    local w1 = db.windows[1]
    if not db.enabled then
        db.enabled = true
        w1.shown = true
    else
        w1.shown = not w1.shown
    end
    H:ApplyAll()
    if H.Config then H.Config:RefreshAll() end
end

function F:Reset(silent) M:Reset(silent) end

function F:Create()
    Migrate()
    M:Init()
    for i = 1, MAX_WIN do BuildWindow(i) end
    M.onFightStart[#M.onFightStart + 1] = function()
        if not DB().autoCurrent then return end
        for _, c in ipairs(DB().windows) do
            if c.segId ~= nil then c.segId = nil end
        end
    end
    local tick = CreateFrame("Frame")
    local acc = 0
    tick:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.5 then return end
        acc = 0
        if M.dirty or M:Live() then F:DrawAll() end
    end)

    local function Cmd(arg)
        if arg == "reset" or arg == "reiniciar" then M:Reset()
        elseif arg == "chat" then F:Report()
        else F:Toggle() end
    end
    H.commands["daño"] = Cmd
    H.commands["dano"] = Cmd
    H.commands["meter"] = Cmd
    H.commands["details"] = Cmd
    H.commandHelp[#H.commandHelp + 1] = "  /fhud daño           - mostrar u ocultar el medidor (daño chat: resumen al grupo)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud reset meter    - borrar todas las peleas del medidor"
end

function F:Refresh()
    if not wins[1] then return end
    M:Enable(DB().enabled)
    self:Layout()
    M.dirty = true
    self:DrawAll()
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local selWin = 1
local function Apply() H:ApplyAll() end
local function SelCfg() return H.db.meter.windows[selWin] or H.db.meter.windows[1] end

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Medidor de daño y curación (estilo Details)")
    y = y - 24
    C:Check(p, 0, y, "Activar", function() return db().enabled end, function(v) db().enabled = v; Apply() end,
        "Mide a todo el grupo o banda. Apagado no registra nada y oculta las ventanas.")
    C:Check(p, 250, y, "Al pelear, volver a la actual", function() return db().autoCurrent end,
        function(v) db().autoCurrent = v end, "Las ventanas que miraban una pelea vieja o el total pasan solas a la nueva.")
    y = y - 26
    C:Check(p, 0, y, "Contar mascotas, guardianes y tótems", function() return db().pets end,
        function(v) db().pets = v end, "Su daño y su curación se le suman a su dueño (en el detalle aparecen con su nombre).")
    C:Check(p, 250, y, "Estimar escudos", function() return db().absorbs end,
        function(v) db().absorbs = v end,
        "Suman a la curación. El 3.3.5a no dice cuánto absorbe cada escudo: se reparte al escudo más viejo que tenga puesto cada uno. Es una estimación.")
    y = y - 26
    C:Check(p, 0, y, "Tiempo activo de auras", function() return db().auras end,
        function(v) db().auras = v end, "Cuánto tiempo de cada pelea tuvo cada uno sus buffs, y sus debuffs puestos en los enemigos.")
    C:Check(p, 250, y, "Guardar las peleas al salir del juego", function() return db().keep end,
        function(v) db().keep = v end, "Apagado, al salir del juego se borran (con /reload también).")
    y = y - 32
    C:Slider(p, 0, y, "Peleas guardadas", 5, 25, 1, function() return db().maxSegs end,
        function(v) db().maxSegs = v end, nil, 150, "Cuántas peleas se guardan, además del total. Las más viejas se borran solas.")
    C:Slider(p, 175, y, "Segundos antes de morir", 5, 20, 1, function() return db().deathSecs end,
        function(v) db().deathSecs = v end, nil, 150, "Cuántos segundos de golpes y curas muestra el registro de cada muerte.")
    C:Slider(p, 350, y, "Líneas al chat", 3, 10, 1, function() return db().reportLines end,
        function(v) db().reportLines = v end, nil, 140, "Cuántas filas manda el botón Chat.")
    y = y - 54

    C:Header(p, 0, y, "Ventanas")
    y = y - 22
    C:Dropdown(p, 0, y, "Ventana", 110, function()
        local o = {}
        for i = 1, #H.db.meter.windows do o[#o + 1] = { text = "Ventana " .. i, value = i } end
        return o
    end, function() return min(selWin, #H.db.meter.windows) end, function(v) selWin = v; C:RefreshAll() end,
        "Qué ventana estás configurando. Cada una tiene su vista, su pelea, su tamaño y su lugar.")
    C:Button(p, 170, y - 12, 130, "Agregar ventana", function()
        local ws = H.db.meter.windows
        if #ws >= MAX_WIN then H:Print("hasta " .. MAX_WIN .. " ventanas.") return end
        ws[#ws + 1] = { view = ({ "heal", "taken", "deaths" })[#ws] or "damage", shown = true, locked = false, rows = 8, width = 300, scale = 1 }
        selWin = #ws
        Apply()
        C:RefreshAll()
    end, "Abre otra ventana (hasta 4). También con el botón + de la ventana.")
    C:Button(p, 310, y - 12, 130, "Quitar esta ventana", function()
        local ws = H.db.meter.windows
        if selWin == 1 or #ws == 1 then H:Print("la ventana 1 no se quita: se puede ocultar.") return end
        table.remove(ws, selWin)
        selWin = 1
        Apply()
        C:RefreshAll()
    end, "Cierra la ventana elegida (la 1 no se quita, se oculta).")
    y = y - 46
    C:Check(p, 0, y, "Mostrar", function() return SelCfg().shown end, function(v) SelCfg().shown = v; Apply() end,
        "Oculta sigue midiendo.")
    C:Check(p, 120, y, "Bloquear (no se arrastra desde arriba)", function() return SelCfg().locked end,
        function(v) SelCfg().locked = v end, "Igual se puede mover con el Modo mover.")
    y = y - 28
    local vopts = {}
    for _, v in ipairs(VIEWS) do vopts[#vopts + 1] = { text = v.group .. ": " .. v.label, value = v.key } end
    C:Dropdown(p, 0, y, "Vista", 200, vopts, function() return SelCfg().view end,
        function(v) SelCfg().view = v; F:DrawAll() end, "Qué muestra la ventana. También con clic en su título.")
    y = y - 46
    C:Slider(p, 0, y, "Filas", 4, 25, 1, function() return SelCfg().rows end,
        function(v) SelCfg().rows = v; Apply() end, nil, 150, "Cuántas barras se ven. Si hay más, la rueda del mouse baja la lista.")
    C:Slider(p, 175, y, "Ancho", 220, 500, 10, function() return SelCfg().width end,
        function(v) SelCfg().width = v; Apply() end, nil, 150, "Ancho de la ventana.")
    C:Slider(p, 350, y, "Escala", 0.6, 1.6, 0.05, function() return SelCfg().scale end,
        function(v) SelCfg().scale = v; Apply() end, function(v) return floor(v * 100 + 0.5) .. "%" end, 140, "Tamaño de toda la ventana.")
    y = y - 56
    C:Header(p, 0, y, "Datos")
    y = y - 26
    C:Button(p, 0, y, 140, "Mostrar / ocultar", function() F:Toggle() end, "Muestra u oculta la ventana 1. También: /fhud daño.")
    C:Button(p, 150, y, 140, "Mandar al chat", function() F:Report(wins[selWin]) end,
        "Manda lo que se ve en la ventana elegida al chat de grupo o banda.")
    C:Button(p, 300, y, 140, "Borrar las peleas", function()
        C:Confirm("¿Borrar todas las peleas del medidor?", function() M:Reset() end)
    end, "Borra todas las peleas y el total. También: /fhud reset meter.")
    y = y - 30
    C:Text(p, 0, y, "|cff999999Clic en el título de una ventana: elegir la vista. Clic en la pelea: elegir otra o el total. " ..
        "Clic en una barra: el detalle (habilidades, objetivos y gráfico; o el registro de la muerte). " ..
        "El registro de combate del 3.3.5a llega hasta unos 50 metros: lo que pasa más lejos no se cuenta.|r")
end

function F:ConfigPages()
    return { { key = "meter", title = "Medidor de daño", build = function(C, p) F:BuildPage(C, p) end } }
end
