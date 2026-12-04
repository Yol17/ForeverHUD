-- ForeverHUD_BiS - BiS.lua
-- BiS en el tooltip y ventana de lista BiS (paso 8.2). Se carga solo la
-- primera vez que hace falta (al mirar un objeto o abrir /fhud bis).
-- Datos: listas de Bistooltip (MIT, Hellixoid), ver Data\Lists.lua.

ForeverHUDBiS = ForeverHUDBiS or {}
local B = ForeverHUDBiS
local H -- ForeverHUD (llega en Init)

local floor, format, max, min = math.floor, string.format, math.max, math.min
local GOLD_HEX = "|cffe6c34c"

B.PHASE_NAMES = {
    PR = "Pre-banda", T7 = "Naxxramas (T7)", T8 = "Ulduar (T8)",
    T9 = "Prueba del Cruzado (T9)", T10 = "Ciudadela (T10)", RS = "Sagrario Rubí",
}
local PHASE_ORDER = {}
for i, p in ipairs({ "PR", "T7", "T8", "T9", "T10", "RS" }) do PHASE_ORDER[p] = i end

-- Spec por arbol de talentos con mas puntos (Sutileza no tiene lista: Combate)
local TAB_SPEC = {
    DEATHKNIGHT = { "bloodtank", "frost", "unholy" }, DRUID = { "balance", "feraldps", "restoration" },
    HUNTER = { "beastmastery", "marksmanship", "survival" }, MAGE = { "arcane", "fire", "frost" },
    PALADIN = { "holy", "protection", "retribution" }, PRIEST = { "discipline", "holy", "shadow" },
    ROGUE = { "assassination", "combat", "combat" }, SHAMAN = { "elemental", "enhancement", "restoration" },
    WARLOCK = { "affliction", "demonology", "destruction" }, WARRIOR = { "arms", "fury", "protection" },
}

local function DB() return H.db.bis end

---------------------------------------------------------------------------
-- Indice: objeto -> { clase, spec, fase, puesto, ranura }
---------------------------------------------------------------------------
local index = {}
B.spec = {}   -- [clase][key] = { key, name, icon }
B.classOf = {} -- [clase] = entrada de B.classes

local function BuildIndex()
    for _, c in ipairs(B.classes) do
        B.classOf[c.class] = c
        B.spec[c.class] = {}
        for _, s in ipairs(c.specs) do B.spec[c.class][s.key] = s end
    end
    for class, specs in pairs(B.lists) do
        for key, phases in pairs(specs) do
            for phase, rows in pairs(phases) do
                for _, row in ipairs(rows) do
                    for rank, id in ipairs(row[2]) do
                        local t = index[id]
                        if not t then t = {}; index[id] = t end
                        t[#t + 1] = { class = class, spec = key, phase = phase, rank = rank, slot = row[1] }
                    end
                end
            end
        end
    end
end

-- Entradas del objeto (y de su equivalente de la otra faccion)
function B:Lookup(id)
    local a = index[id]
    local other = B.faction[id]
    local b = other and index[other]
    if not b then return a end
    if not a then return b end
    local t = {}
    for _, e in ipairs(a) do t[#t + 1] = e end
    for _, e in ipairs(b) do t[#t + 1] = e end
    return t
end

function B:Source(id)
    return B.src[id] or (B.faction[id] and B.src[B.faction[id]])
end

function B:ClassName(class)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
end

function B:MyClass()
    local _, class = UnitClass("player")
    return class
end

-- Tu spec: la elegida en la configuracion o la de tus talentos
function B:MySpec()
    local class = self:MyClass()
    local pick = DB().spec
    if pick and pick ~= "auto" and B.spec[class] and B.spec[class][pick] then return pick end
    local tabs = TAB_SPEC[class]
    if not tabs then return nil end
    local grp = GetActiveTalentGroup and GetActiveTalentGroup() or 1
    local best, pts = 2, -1
    for i = 1, 3 do
        local _, _, p = GetTalentTabInfo(i, false, false, grp)
        if p and p > pts then best, pts = i, p end
    end
    local key = tabs[best]
    if B.lists[class] and B.lists[class][key] then return key end
    for k in pairs(B.lists[class] or {}) do return k end
end

local function RankText(rank)
    if rank == 1 then return "|cff40ff40BiS|r" end
    return "|cffffd200#" .. rank .. "|r"
end

local function SortPhases(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return (PHASE_ORDER[a.phase] or 0) < (PHASE_ORDER[b.phase] or 0)
end

-- "BiS T9, T10 · #3 PR"
local function PhasesText(list)
    table.sort(list, SortPhases)
    local parts, cur, phases = {}, nil, nil
    for _, e in ipairs(list) do
        if e.rank ~= cur then
            if phases then parts[#parts + 1] = RankText(cur) .. " " .. table.concat(phases, ", ") end
            cur, phases = e.rank, {}
        end
        local seen = false
        for _, p in ipairs(phases) do if p == e.phase then seen = true end end
        if not seen then phases[#phases + 1] = e.phase end
    end
    if phases then parts[#parts + 1] = RankText(cur) .. " " .. table.concat(phases, ", ") end
    return table.concat(parts, "  ·  ")
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------
function B:Tooltip(tt, link)
    local id = tonumber(tostring(link):match("item:(%d+)"))
    if not id then return end
    local db = DB()
    local hits = self:Lookup(id)
    local src = db.source and self:Source(id)
    if not hits and not src then return end

    local mode = IsAltKeyDown() and "all" or db.mode
    local myClass, mySpec = self:MyClass(), self:MySpec()
    local groups, order = {}, {}
    for _, e in ipairs(hits or {}) do
        local ok = mode == "all" or (e.class == myClass and (mode == "class" or e.spec == mySpec))
        if ok then
            local k = e.class .. ":" .. e.spec
            if not groups[k] then
                groups[k] = { class = e.class, spec = e.spec, list = {}, best = 99 }
                order[#order + 1] = k
            end
            local g = groups[k]
            g.list[#g.list + 1] = e
            g.best = min(g.best, e.rank)
            g.slot = g.slot or e.slot
        end
    end
    table.sort(order, function(a, b)
        local ga, gb = groups[a], groups[b]
        local ma, mb = ga.class == myClass and ga.spec == mySpec, gb.class == myClass and gb.spec == mySpec
        if ma ~= mb then return ma end
        if ga.best ~= gb.best then return ga.best < gb.best end
        return a < b
    end)

    local maxLines = mode == "all" and 12 or 6
    if #order > 0 then
        tt:AddLine(" ")
        tt:AddLine(GOLD_HEX .. "BiS|r |cff999999(Alt: todas las clases)|r")
        for i, k in ipairs(order) do
            if i > maxLines then
                tt:AddLine(format("|cff999999... y %d más|r", #order - maxLines))
                break
            end
            local g = groups[k]
            local s = B.spec[g.class] and B.spec[g.class][g.spec]
            local left = "|T" .. (s and s.icon or "Interface\\Icons\\INV_Misc_QuestionMark") .. ":14|t " .. (s and s.name or g.spec)
            if g.class ~= myClass then
                local cc = RAID_CLASS_COLORS[g.class]
                local hex = cc and format("|cff%02x%02x%02x", cc.r * 255, cc.g * 255, cc.b * 255) or "|cffffffff"
                left = left .. " " .. hex .. self:ClassName(g.class) .. "|r"
            elseif g.spec == mySpec then
                left = left .. " |cff999999(tu spec)|r"
            end
            tt:AddDoubleLine(left, PhasesText(g.list), 1, 1, 1, 1, 1, 1)
        end
    end
    if src and (#order > 0 or db.sourceAll) then
        tt:AddLine("Cae de: " .. src, 0.55, 0.8, 1, true)
    end
    local rs = (#order > 0 or db.sourceAll) and self:RepStatus(id)
    if rs then tt:AddLine("Reputación: " .. rs, 1, 1, 1, true) end
    tt:Show()
end

-- Marca corta para el botin del panel de jefes: "BiS T10" o "#3 T9" (tu spec)
function B:Tag(id)
    local hits = self:Lookup(id)
    if not hits then return nil end
    local class, spec = self:MyClass(), self:MySpec()
    local phase = DB().phase
    local best
    for _, e in ipairs(hits) do
        if e.class == class and e.spec == spec then
            local better = not best or e.rank < best.rank
                or (e.rank == best.rank and e.phase == phase and best.phase ~= phase)
            if better then best = e end
        end
    end
    if not best then return nil end
    return RankText(best.rank) .. " " .. best.phase
end

---------------------------------------------------------------------------
-- Reputacion: que pide cada objeto y en que nivel estas
---------------------------------------------------------------------------
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u" }
local function Norm(n)
    n = (n or ""):gsub("[\195][\128-\191]", function(c) return ACCENTS[c] or c end):lower()
    n = n:gsub("^the ", ""):gsub("^el ", ""):gsub("^los ", ""):gsub("^la ", ""):gsub("^las ", "")
    return n
end

local STAND_ES = { [1] = "Odiado", [2] = "Hostil", [3] = "Adverso", [4] = "Neutral", [5] = "Amistoso",
    [6] = "Honorable", [7] = "Reverenciado", [8] = "Exaltado" }
function B:StandName(n)
    return _G["FACTION_STANDING_LABEL" .. n] or STAND_ES[n] or tostring(n)
end

-- Tus reputaciones: [nombre normalizado] = { standing, cur, max }. Abre un momento los
-- encabezados cerrados para leerlas y los vuelve a cerrar.
local standCache, standTime
function B:Standings()
    if standCache and GetTime() - standTime < 3 then return standCache end
    local out, closed = {}, {}
    local i = 1
    while i <= GetNumFactions() do
        local name, _, _, _, _, _, _, _, isHeader, isCollapsed = GetFactionInfo(i)
        if isHeader and isCollapsed then
            closed[name or ""] = true
            ExpandFactionHeader(i)
        end
        i = i + 1
    end
    for j = 1, GetNumFactions() do
        local name, _, standing, bmin, bmax, val, _, _, isHeader, _, hasRep = GetFactionInfo(j)
        if name and (not isHeader or hasRep) then
            out[Norm(name)] = { standing = standing, cur = (val or 0) - (bmin or 0), max = (bmax or 0) - (bmin or 0) }
        end
    end
    for j = GetNumFactions(), 1, -1 do
        local name, _, _, _, _, _, _, _, isHeader = GetFactionInfo(j)
        if isHeader and closed[name or ""] then CollapseFactionHeader(j) end
    end
    standCache, standTime = out, GetTime()
    return out
end

-- Clave de faccion, nivel que pide y tu estado (nil si no la descubriste)
function B:RepInfo(id)
    local r = B.rep[id] or (B.faction[id] and B.rep[B.faction[id]])
    if not r then return nil end
    local key, lv = r:match("^(%w+):(%d)$")
    local f = B.factions[key]
    if not f then return nil end
    local st = self:Standings()
    return key, tonumber(lv), st[Norm(f[1])] or st[Norm(f[2])]
end

function B:FactionName(key)
    local f = B.factions[key]
    return f and f[1] or key
end

-- "Kirin Tor, Reverenciado: te falta (estás en Honorable)" con color
function B:RepStatus(id)
    local key, lv, st = self:RepInfo(id)
    if not key then return nil end
    local need = self:StandName(lv)
    if st and st.standing >= lv then
        return format("|cff40ff40%s, %s: ya la tenés|r", self:FactionName(key), need), true
    end
    local now = st and ("estás en " .. self:StandName(st.standing)) or "todavía no la descubriste"
    return format("|cffff5050%s, %s: te falta (%s)|r", self:FactionName(key), need, now), false
end

---------------------------------------------------------------------------
-- Tenencia: "equipped", "bags" (bolsas o banco) o nil
---------------------------------------------------------------------------
local function HaveOne(id)
    if IsEquippedItem(id) then return "equipped" end
    if (GetItemCount(id, true) or 0) > 0 then return "bags" end
end
local function Have(id)
    if not id then return nil end
    return HaveOne(id) or (B.faction[id] and HaveOne(B.faction[id]))
end
B.Have = Have

local scan = CreateFrame("GameTooltip", "ForeverHUDBiSScan", nil, "GameTooltipTemplate")
local function Query(id)
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    pcall(scan.SetHyperlink, scan, "item:" .. id .. ":0:0:0:0:0:0:0")
end

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"
local NO_SRC = "|cff888888Sin datos de origen (profesión, misión u otro)|r"

---------------------------------------------------------------------------
-- Ventana de lista BiS: ranuras a la izquierda, detalle a la derecha
---------------------------------------------------------------------------
local WIN_W, WIN_H = 930, 610
local LIST_W = 330
local SLOTS = 15
local win
local view = { slot = 1 } -- class, spec, phase, slot
local slotRows, optRows, specBtns, phaseBtns, enhRows, repRows = {}, {}, {}, {}, {}, {}
local REP_ROWS = 19

local function ItemData(id)
    local name, link, q, ilvl, _, _, _, _, _, tex = GetItemInfo(id)
    if not name then Query(id) end
    tex = tex or (GetItemIcon and GetItemIcon(id)) or "Interface\\Icons\\INV_Misc_QuestionMark"
    return name, link, q, ilvl, tex
end

local function QColor(q)
    local c = ITEM_QUALITY_COLORS[q or 4] or ITEM_QUALITY_COLORS[4]
    return c.hex, c
end

local function ItemTooltip(owner, id, extra)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. id .. ":0:0:0:0:0:0:0")
    if extra then extra() end
    GameTooltip:Show()
end

local function ItemClick(id)
    local _, link = GetItemInfo(id)
    if not link then return end
    if IsShiftKeyDown() and ChatEdit_InsertLink then
        ChatEdit_InsertLink(link)
    elseif IsControlKeyDown() and DressUpItemLink then
        DressUpItemLink(link)
    end
end

local function HaveText(h)
    if h == "equipped" then return CHECK .. " |cff40ff40Puesto|r" end
    if h == "bags" then return CHECK .. " |cff40ff40En tus bolsas o banco|r" end
    return ""
end

local function FixView()
    if not B.lists[view.class] then view.class = B:MyClass() end
    if not (B.lists[view.class] and B.lists[view.class][view.spec]) then
        view.spec = (view.class == B:MyClass()) and B:MySpec() or B.classOf[view.class].specs[1].key
    end
    local phases = B.lists[view.class][view.spec]
    if not phases[view.phase] then
        local last
        for _, p in ipairs(B.phases) do if phases[p] then last = p end end
        view.phase = last
    end
end

local function List() return B.lists[view.class][view.spec][view.phase] or {} end

-- Mejor puesto que tenes en una fila: 1 = el BiS, 2..6 = alternativa, nil = nada
local function BestOwned(ids)
    for r, id in ipairs(ids) do if Have(id) then return r end end
end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
local function Font(parent, tmpl, size)
    local fs = parent:CreateFontString(nil, "OVERLAY", tmpl or "GameFontHighlight")
    if size then fs:SetFont(H.FONT, size) end
    fs:SetJustifyH("LEFT")
    return fs
end

local function Box(x, y, w, h)
    local f = CreateFrame("Frame", nil, win)
    f:SetPoint("TOPLEFT", win, "TOPLEFT", x, y)
    f:SetWidth(w)
    f:SetHeight(h)
    f:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f:SetBackdropColor(0, 0, 0, 0.35)
    f:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.45)
    return f
end

local function Tab(parent, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w)
    b:SetHeight(h)
    b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.SetOn = function(self, on, disabled)
        if disabled then
            self:SetBackdropColor(0.05, 0.05, 0.05, 0.6)
            self:SetBackdropBorderColor(0.4, 0.4, 0.4, 0.4)
            self.text:SetTextColor(0.4, 0.4, 0.4)
        elseif on then
            self:SetBackdropColor(0.32, 0.22, 0.05, 0.95)
            self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
            self.text:SetTextColor(1, 0.85, 0.3)
        else
            self:SetBackdropColor(0.1, 0.1, 0.12, 0.9)
            self:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.35)
            self.text:SetTextColor(0.85, 0.85, 0.85)
        end
    end
    return b
end

local function BuildSlotRow(i, parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetWidth(LIST_W - 12)
    r:SetHeight(29)
    r:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, -6 - (i - 1) * 29)
    r.sel = r:CreateTexture(nil, "BACKGROUND")
    r.sel:SetAllPoints(r)
    r.sel:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.18)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(r)
    hl:SetTexture(1, 1, 1, 0.06)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(25)
    r.icon:SetHeight(25)
    r.icon:SetPoint("LEFT", r, "LEFT", 2, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.slot = Font(r, "GameFontNormalSmall")
    r.slot:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 6, 1)
    r.name = Font(r, "GameFontHighlightSmall")
    r.name:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 6, -1)
    r.name:SetWidth(LIST_W - 110)
    r.status = Font(r, "GameFontHighlightSmall")
    r.status:SetPoint("RIGHT", r, "RIGHT", -4, 0)
    r.status:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self) view.slot = self.index; B:Refresh() end)
    return r
end

local function BuildOptRow(i, parent, w)
    local r = CreateFrame("Button", nil, parent)
    r:SetWidth(w - 12)
    r:SetHeight(52)
    r:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, -34 - (i - 1) * 54)
    if i % 2 == 0 then
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(r)
        bg:SetTexture(1, 1, 1, 0.035)
    end
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(r)
    hl:SetTexture(1, 0.85, 0.3, 0.07)
    r.rank = Font(r, "GameFontNormal")
    r.rank:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.rank:SetWidth(36)
    r.rank:SetJustifyH("CENTER")
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(36)
    r.icon:SetHeight(36)
    r.icon:SetPoint("LEFT", r, "LEFT", 44, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = Font(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 1)
    r.name:SetWidth(w - 250)
    r.ilvl = Font(r, "GameFontHighlightSmall")
    r.ilvl:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, -5)
    r.ilvl:SetJustifyH("RIGHT")
    r.have = Font(r, "GameFontHighlightSmall")
    r.have:SetPoint("TOPRIGHT", r.ilvl, "BOTTOMRIGHT", 0, -4)
    r.have:SetJustifyH("RIGHT")
    r.src = Font(r, "GameFontHighlightSmall")
    r.src:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
    r.src:SetWidth(w - 240)
    r.src:SetHeight(32)
    r.src:SetJustifyV("TOP")
    r.src:SetTextColor(0.55, 0.8, 1)
    r:SetScript("OnEnter", function(self)
        if self.id then ItemTooltip(self, self.id) end
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self) if self.id then ItemClick(self.id) end end)
    return r
end

local function BuildEnhRow(i, parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetWidth(220)
    r:SetHeight(20)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(18)
    r.icon:SetHeight(18)
    r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.text = Font(r, "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
    r.text:SetWidth(195)
    r:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.kind == "s" then
            GameTooltip:SetHyperlink("spell:" .. self.n)
        else
            GameTooltip:SetHyperlink("item:" .. self.n .. ":0:0:0:0:0:0:0")
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if self.kind ~= "s" then ItemClick(self.n)
        elseif IsShiftKeyDown() and ChatEdit_InsertLink and GetSpellLink then
            local l = GetSpellLink(self.n)
            if l then ChatEdit_InsertLink(l) end
        end
    end)
    return r
end

local function BuildWindow()
    win = CreateFrame("Frame", "ForeverHUDBiSWindow", UIParent)
    win:SetWidth(WIN_W)
    win:SetHeight(WIN_H)
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    win:SetBackdropColor(0.04, 0.04, 0.06, 0.97)
    win:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    tinsert(UISpecialFrames, "ForeverHUDBiSWindow")
    win:Hide()

    -- Barra de titulo
    local bar = win:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", win, "TOPLEFT", 5, -5)
    bar:SetPoint("TOPRIGHT", win, "TOPRIGHT", -5, -5)
    bar:SetHeight(30)
    bar:SetTexture(H.FLAT)
    bar:SetGradientAlpha("VERTICAL", 0.1, 0.07, 0.02, 0.9, 0.3, 0.21, 0.06, 0.9)
    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.7)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
    line:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", bar, "LEFT", 10, 0)
    title:SetText(GOLD_HEX .. "Forever|rHUD  |cffffffffLista BiS|r")
    win.summary = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    win.summary:SetPoint("LEFT", title, "RIGHT", 24, 0)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -2, -2)

    -- Clase
    local ct = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ct:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -46)
    ct:SetText("Clase")
    local dd = CreateFrame("Frame", "ForeverHUDBiSClass", win, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", win, "TOPLEFT", -2, -58)
    UIDropDownMenu_SetWidth(dd, 120)
    UIDropDownMenu_Initialize(dd, function()
        for _, c in ipairs(B.classes) do
            local info = UIDropDownMenu_CreateInfo()
            local cc = RAID_CLASS_COLORS[c.class]
            info.text = B:ClassName(c.class)
            if cc then info.colorCode = format("|cff%02x%02x%02x", cc.r * 255, cc.g * 255, cc.b * 255) end
            info.value, info.arg1 = c.class, c.class
            info.checked = (c.class == view.class) and true or nil
            info.func = function(_, v) view.class, view.spec = v, nil; B:Refresh() end
            UIDropDownMenu_AddButton(info, 1)
        end
    end)
    win.dd = dd

    -- Specs (botones con icono)
    local st = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    st:SetPoint("TOPLEFT", win, "TOPLEFT", 168, -46)
    st:SetText("Spec")
    for i = 1, 4 do
        local b = Tab(win, 122, 26)
        b:SetPoint("TOPLEFT", win, "TOPLEFT", 166 + (i - 1) * 125, -60)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetWidth(18)
        b.icon:SetHeight(18)
        b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.text:ClearAllPoints()
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
        b:SetScript("OnClick", function(self) view.spec = self.key; B:Refresh() end)
        specBtns[i] = b
    end
    local mine = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    mine:SetWidth(100)
    mine:SetHeight(24)
    mine:SetPoint("TOPRIGHT", win, "TOPRIGHT", -16, -61)
    mine:SetText("Mi spec")
    mine:SetScript("OnClick", function()
        view.class, view.spec, view.slot = B:MyClass(), B:MySpec(), nil
        B:Refresh()
    end)
    local repBtn = Tab(win, 130, 26)
    repBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -122, -60)
    repBtn.text:SetText("Reputaciones")
    repBtn:SetScript("OnClick", function()
        view.rep = not view.rep
        view.repOffset = 0
        B:Refresh()
    end)
    repBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Reputaciones", 1, 0.82, 0)
        GameTooltip:AddLine("Qué reputaciones tenés que subir para los objetos BiS de esta spec (todas las fases) " ..
            "y para los arcanos de cabeza e inscripciones de hombros recomendados, con tu nivel actual.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    repBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    win.repBtn = repBtn

    -- Fases (pestañas)
    local ft = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ft:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -96)
    ft:SetText("Fase")
    for i, p in ipairs(B.phases) do
        local b = Tab(win, 140, 24)
        b:SetPoint("TOPLEFT", win, "TOPLEFT", 52 + (i - 1) * 142, -91)
        b.phase = p
        b.text:SetText(B.PHASE_NAMES[p])
        b:SetScript("OnClick", function(self)
            if B.lists[view.class][view.spec][self.phase] then view.phase = self.phase; B:Refresh() end
        end)
        phaseBtns[i] = b
    end

    -- Izquierda: ranuras
    local left = Box(12, -124, LIST_W, SLOTS * 29 + 12)
    for i = 1, SLOTS do slotRows[i] = BuildSlotRow(i, left) end

    -- Derecha: detalle de la ranura
    local rw = WIN_W - LIST_W - 36
    local right = Box(LIST_W + 22, -124, rw, SLOTS * 29 + 12)
    win.detailTitle = right:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    win.detailTitle:SetPoint("TOPLEFT", right, "TOPLEFT", 10, -9)
    win.detailHint = right:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.detailHint:SetPoint("TOPRIGHT", right, "TOPRIGHT", -10, -12)
    win.detailHint:SetText("BiS y alternativas #2 a #6, en orden")
    for i = 1, 6 do optRows[i] = BuildOptRow(i, right, rw) end
    local rec = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rec:SetPoint("TOPLEFT", right, "TOPLEFT", 10, -36 - 6 * 54 - 2)
    rec:SetText("Recomendado:")
    win.recLabel = rec
    for i = 1, 4 do
        local r = BuildEnhRow(i, right)
        local col, row = (i - 1) % 2, floor((i - 1) / 2)
        r:SetPoint("TOPLEFT", right, "TOPLEFT", 110 + col * 222, -36 - 6 * 54 - row * 22)
        enhRows[i] = r
    end

    for i = 1, REP_ROWS do
        local r = CreateFrame("Button", nil, right)
        r:SetWidth(rw - 16)
        r:SetHeight(21)
        r:SetPoint("TOPLEFT", right, "TOPLEFT", 8, -34 - (i - 1) * 21)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(r)
        hl:SetTexture(1, 0.85, 0.3, 0.07)
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetAllPoints(r)
        r.bg:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.12)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetWidth(18)
        r.icon:SetHeight(18)
        r.icon:SetPoint("LEFT", r, "LEFT", 18, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.text = Font(r, "GameFontHighlightSmall")
        r.text:SetWidth(rw - 200)
        r.right = Font(r, "GameFontHighlightSmall")
        r.right:SetPoint("RIGHT", r, "RIGHT", -6, 0)
        r.right:SetJustifyH("RIGHT")
        r:SetScript("OnEnter", function(self) if self.id then ItemTooltip(self, self.id) end end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", function(self) if self.id then ItemClick(self.id) end end)
        r:Hide()
        repRows[i] = r
    end
    right:EnableMouseWheel(true)
    right:SetScript("OnMouseWheel", function(_, d)
        if not view.rep then return end
        view.repOffset = math.max(0, (view.repOffset or 0) - d * 3)
        B:Refresh()
    end)
    win.right = right

    local foot = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 16, 12)
    foot:SetText("Clic en una ranura: sus opciones a la derecha.  Shift+clic en un objeto: al chat.  " ..
        "Ctrl+clic: probador.  Listas: Bistooltip (MIT).")

    win:SetScript("OnShow", function() B:Refresh() end)
    local ev = CreateFrame("Frame", nil, win)
    ev:RegisterEvent("BAG_UPDATE")
    ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    local pend = false
    ev:SetScript("OnEvent", function()
        if pend or not win:IsShown() then return end
        pend = true
        H:After(0.5, function() pend = false; B:Refresh() end)
    end)
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
local retries = 0
function B:Refresh()
    if not win or not win:IsShown() then return end
    FixView()
    DB().phase = view.phase
    local missing = false
    local cc = RAID_CLASS_COLORS[view.class]
    local chex = cc and format("|cff%02x%02x%02x", cc.r * 255, cc.g * 255, cc.b * 255) or ""
    UIDropDownMenu_SetText(win.dd, chex .. self:ClassName(view.class) .. "|r")

    -- Specs
    local specs = B.classOf[view.class].specs
    for i, b in ipairs(specBtns) do
        local s = specs[i]
        if s then
            b.key = s.key
            b.icon:SetTexture(s.icon)
            b.text:SetText(s.name)
            b:SetOn(s.key == view.spec)
            b:Show()
        else
            b:Hide()
        end
    end
    -- Fases
    local phases = B.lists[view.class][view.spec]
    for _, b in ipairs(phaseBtns) do
        b:SetOn(b.phase == view.phase, not phases[b.phase])
    end

    -- Ranuras
    local list = List()
    if not view.slot or not list[view.slot] then
        view.slot = 1
        for i, row in ipairs(list) do
            if BestOwned(row[2]) ~= 1 then view.slot = i; break end
        end
    end
    local have, total = 0, 0
    for i = 1, SLOTS do
        local r, row = slotRows[i], list[i]
        if not row then
            r:Hide()
        else
            r:Show()
            r.index = i
            local id = row[2][1]
            local name, _, q, _, tex = ItemData(id)
            if not name then missing = true end
            r.icon:SetTexture(tex)
            r.slot:SetText(row[1])
            r.name:SetText(QColor(q) .. (name or ("Objeto " .. id)) .. "|r")
            local best = BestOwned(row[2])
            total = total + 1
            if best == 1 then
                have = have + 1
                r.status:SetText(CHECK)
            elseif best then
                r.status:SetText("|cffffd200#" .. best .. "|r")
            else
                r.status:SetText("")
            end
            if i == view.slot then r.sel:Show() else r.sel:Hide() end
        end
    end
    local s = B.spec[view.class][view.spec]
    win.summary:SetText(format("|T%s:16|t %s %s%s|r · %s · tenés %s%d|r de %d", s.icon, s.name, chex,
        self:ClassName(view.class), B.PHASE_NAMES[view.phase] or view.phase,
        have == total and "|cff40ff40" or GOLD_HEX, have, total))

    win.repBtn:SetOn(view.rep)
    if view.rep then
        for i = 1, 6 do optRows[i]:Hide() end
        for i = 1, 4 do enhRows[i]:Hide() end
        win.recLabel:Hide()
        if self:DrawReps() then missing = true end
        win.detailHint:SetText("Rueda del mouse: bajar.  Clic en Reputaciones: volver")
        if missing and retries < 5 then
            retries = retries + 1
            H:After(1, function() B:Refresh() end)
        end
        return
    end
    for i = 1, REP_ROWS do repRows[i]:Hide() end
    win.detailHint:SetText("BiS y alternativas #2 a #6, en orden")

    -- Detalle de la ranura elegida
    local row = list[view.slot]
    win.detailTitle:SetText(row and (row[1] .. "  |cff999999" .. (B.PHASE_NAMES[view.phase] or "") .. "|r") or "")
    for i = 1, 6 do
        local r = optRows[i]
        local id = row and row[2][i]
        if not id then
            r:Hide()
        else
            r:Show()
            r.id = id
            local name, _, q, ilvl, tex = ItemData(id)
            if not name then missing = true end
            r.icon:SetTexture(tex)
            r.rank:SetText(i == 1 and "|cff40ff40BiS|r" or ("|cffffd200#" .. i .. "|r"))
            r.name:SetText(QColor(q) .. (name or ("Objeto " .. id)) .. "|r")
            r.ilvl:SetText(ilvl and ("|cff999999nivel|r " .. ilvl) or "")
            r.have:SetText(HaveText(Have(id)))
            local rs = self:RepStatus(id)
            r.src:SetText((self:Source(id) or NO_SRC) .. (rs and ("\n" .. rs) or ""))
        end
    end
    -- Encantamiento y gemas
    local n = 0
    local enh = row and row[3] or {}
    for i, e in ipairs(enh) do
        if e ~= 0 and n < 4 then
            n = n + 1
            local r = enhRows[n]
            local kind, num = e:sub(1, 1), tonumber(e:sub(2))
            local name, icon
            if kind == "s" then
                local sn, _, si = GetSpellInfo(num)
                name, icon = sn, si
            else
                local iname, _, iq, _, _, _, _, _, _, itex = GetItemInfo(num)
                if not iname then Query(num); missing = true end
                name = iname and (QColor(iq) .. iname .. "|r")
                icon = itex
            end
            r.kind, r.n = kind, num
            r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.text:SetText((i == 1 and "|cffffd200Encantamiento:|r " or "|cffffd200Gema:|r ") .. (name or "..."))
            r:Show()
        end
    end
    for i = n + 1, 4 do enhRows[i]:Hide() end
    if n == 0 then win.recLabel:Hide() else win.recLabel:Show() end

    if missing and retries < 5 then
        retries = retries + 1
        H:After(1, function() B:Refresh() end)
    elseif not missing then
        retries = 0
    end
end

-- Reputaciones de la spec elegida (todas las fases): una linea por faccion y debajo sus objetos
function B:DrawReps()
    local missing = false
    local byFac, order = {}, {}
    local function Add(id, label, rank, phase)
        local key, lv, st = self:RepInfo(id)
        if not key then return end
        local f = byFac[key]
        if not f then
            f = { key = key, need = 0, st = st, items = {}, seen = {} }
            byFac[key] = f
            order[#order + 1] = f
        end
        f.need = max(f.need, lv)
        local it = f.seen[id]
        if not it then
            it = { id = id, lv = lv, label = label, ranks = {} }
            f.seen[id] = it
            f.items[#f.items + 1] = it
        end
        if rank then it.ranks[#it.ranks + 1] = { rank = rank, phase = phase } end
    end
    for _, phase in ipairs(B.phases) do
        local rows = B.lists[view.class][view.spec][phase]
        for _, row in ipairs(rows or {}) do
            for rank, id in ipairs(row[2]) do Add(id, row[1], rank, phase) end
            for i, e in ipairs(row[3] or {}) do
                if e ~= 0 and e:sub(1, 1) == "i" then
                    Add(tonumber(e:sub(2)), (i == 1 and "Encantamiento de " or "Gema de ") .. row[1]:lower())
                end
            end
        end
    end
    -- Primero las que te faltan, despues por nivel pedido
    for _, f in ipairs(order) do
        f.ok = f.st and f.st.standing >= f.need
        table.sort(f.items, function(a, b)
            if a.lv ~= b.lv then return a.lv < b.lv end
            return a.id < b.id
        end)
    end
    table.sort(order, function(a, b)
        if (a.ok or false) ~= (b.ok or false) then return not a.ok end
        if a.need ~= b.need then return a.need > b.need end
        return self:FactionName(a.key) < self:FactionName(b.key)
    end)

    -- Lineas a dibujar
    local lines = {}
    for _, f in ipairs(order) do
        lines[#lines + 1] = { fac = f }
        for _, it in ipairs(f.items) do lines[#lines + 1] = { item = it, fac = f } end
    end
    local nf, nok = #order, 0
    for _, f in ipairs(order) do if f.ok then nok = nok + 1 end end
    win.detailTitle:SetText(#order == 0 and "Reputaciones: esta spec no necesita ninguna"
        or format("Reputaciones  |cff999999%d de %d listas|r", nok, nf))

    local off = min(view.repOffset or 0, max(0, #lines - REP_ROWS))
    view.repOffset = off
    for i = 1, REP_ROWS do
        local r, ln = repRows[i], lines[off + i]
        if not ln then
            r:Hide()
        else
            r:Show()
            r.text:ClearAllPoints()
            if ln.item then
                local it = ln.item
                r.id = it.id
                r.bg:Hide()
                local name, _, q, _, tex = ItemData(it.id)
                if not name then missing = true end
                r.icon:SetTexture(tex)
                r.icon:Show()
                r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
                local ranks = ""
                if #it.ranks > 0 then
                    table.sort(it.ranks, SortPhases)
                    local best = it.ranks[1]
                    ranks = "  " .. RankText(best.rank) .. " " .. best.phase
                end
                local have = Have(it.id) and (" " .. CHECK) or ""
                r.text:SetText(QColor(q) .. (name or ("Objeto " .. it.id)) .. "|r |cff999999" ..
                    (it.label or "") .. "|r" .. ranks .. have)
                local ok = ln.fac.st and ln.fac.st.standing >= it.lv
                r.right:SetText((ok and "|cff40ff40" or "|cffff5050") .. self:StandName(it.lv) .. "|r")
            else
                local f = ln.fac
                r.id = nil
                r.bg:Show()
                r.icon:Hide()
                r.text:SetPoint("LEFT", r, "LEFT", 6, 0)
                r.text:SetText(GOLD_HEX .. self:FactionName(f.key) .. "|r")
                local st = f.st
                local now
                if not st then
                    now = "|cff999999sin descubrir|r"
                else
                    now = self:StandName(st.standing)
                    if st.standing < 8 and st.max > 0 then now = now .. format(" %d/%d", st.cur, st.max) end
                end
                r.right:SetText("estás en " .. now .. "  ·  hasta " ..
                    (f.ok and "|cff40ff40" or "|cffff5050") .. self:StandName(f.need) .. "|r")
            end
        end
    end
    return missing
end

function B:Toggle()
    if not win then BuildWindow() end
    if win:IsShown() then win:Hide() return end
    view.class, view.spec, view.phase, view.slot = B:MyClass(), B:MySpec(), DB().phase, nil
    retries = 0
    win:Show()
end

function B:Init(hud)
    H = hud
    BuildIndex()
end
