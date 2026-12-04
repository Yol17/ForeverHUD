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
-- Tenencia
---------------------------------------------------------------------------
local function Have(id)
    if not id then return false end
    if IsEquippedItem(id) or (GetItemCount(id, true) or 0) > 0 then return true end
    local o = B.faction[id]
    return o and (IsEquippedItem(o) or (GetItemCount(o, true) or 0) > 0) or false
end
B.Have = Have

local scan = CreateFrame("GameTooltip", "ForeverHUDBiSScan", nil, "GameTooltipTemplate")
local function Query(id)
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    pcall(scan.SetHyperlink, scan, "item:" .. id .. ":0:0:0:0:0:0:0")
end

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"

---------------------------------------------------------------------------
-- Ventana de lista BiS
---------------------------------------------------------------------------
local WIN_W, WIN_H = 760, 486
local ROWS = 15
local win, rows = nil, {}
local view = {} -- class, spec, phase

local function EnhText(enh)
    if not enh then return nil end
    local ench, gems = nil, {}
    for i, e in ipairs(enh) do
        if e ~= 0 then
            local kind, n = e:sub(1, 1), tonumber(e:sub(2))
            local name
            if kind == "s" then
                name = GetSpellInfo(n) or ("hechizo " .. n)
            else
                name = GetItemInfo(n)
                if not name then Query(n); name = "objeto " .. n end
            end
            if i == 1 then ench = name else gems[#gems + 1] = name end
        end
    end
    return ench, gems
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

local function SpecsOf(class)
    local out = {}
    local c = B.classOf[class]
    for _, s in ipairs(c and c.specs or {}) do out[#out + 1] = { text = s.name, value = s.key } end
    return out
end

local function PhasesOf(class, spec)
    local out = {}
    local phases = B.lists[class] and B.lists[class][spec] or {}
    for _, p in ipairs(B.phases) do
        if phases[p] then out[#out + 1] = { text = B.PHASE_NAMES[p], value = p } end
    end
    return out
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

local function Dropdown(name, x, w, label)
    local t = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("TOPLEFT", win, "TOPLEFT", x + 18, -40)
    t:SetText(label)
    local dd = CreateFrame("Frame", name, win, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", win, "TOPLEFT", x, -52)
    UIDropDownMenu_SetWidth(dd, w)
    return dd
end

local function InitDropdown(dd, opts, get, set)
    UIDropDownMenu_Initialize(dd, function()
        local cur = get()
        for _, o in ipairs(opts()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.value, info.arg1 = o.text, o.value, o.value
            info.checked = (o.value == cur) and true or nil
            info.func = function(_, v) set(v); B:Refresh() end
            UIDropDownMenu_AddButton(info, 1)
        end
    end)
    dd.Update = function()
        local cur, txt = get(), ""
        for _, o in ipairs(opts()) do if o.value == cur then txt = o.text end end
        UIDropDownMenu_SetText(dd, txt)
    end
end

local function MakeRow(i)
    local r = CreateFrame("Button", nil, win)
    r:SetWidth(WIN_W - 28)
    r:SetHeight(22)
    r:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -112 - (i - 1) * 22)
    if i % 2 == 0 then
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(r)
        bg:SetTexture(1, 1, 1, 0.035)
    end
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(r)
    hl:SetTexture(1, 0.85, 0.3, 0.08)
    r.slot = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.slot:SetPoint("LEFT", r, "LEFT", 2, 0)
    r.slot:SetWidth(96)
    r.slot:SetJustifyH("LEFT")
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(20)
    r.icon:SetHeight(20)
    r.icon:SetPoint("LEFT", r, "LEFT", 100, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWidth(220)
    r.name:SetJustifyH("LEFT")
    r.status = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.status:SetPoint("LEFT", r, "LEFT", 352, 0)
    r.status:SetWidth(70)
    r.status:SetJustifyH("LEFT")
    r.alts = {}
    for a = 1, 5 do
        local b = CreateFrame("Button", nil, r)
        b:SetWidth(18)
        b:SetHeight(18)
        b:SetPoint("LEFT", r, "LEFT", 424 + (a - 1) * 20, 0)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints(b)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.have = b:CreateTexture(nil, "OVERLAY")
        b.have:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        b.have:SetWidth(12)
        b.have:SetHeight(12)
        b.have:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
        b:SetScript("OnEnter", function(self)
            ItemTooltip(self, self.id, function()
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Alternativa #" .. self.rank, 1, 0.82, 0)
            end)
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self) ItemClick(self.id) end)
        r.alts[a] = b
    end
    r.src = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.src:SetPoint("LEFT", r, "LEFT", 530, 0)
    r.src:SetWidth(WIN_W - 28 - 532)
    r.src:SetJustifyH("LEFT")
    r.src:SetTextColor(0.55, 0.8, 1)
    r:SetScript("OnEnter", function(self)
        if not self.id then return end
        ItemTooltip(self, self.id, function()
            local ench, gems = EnhText(self.enh)
            if ench or (gems and #gems > 0) then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Recomendado:", 1, 0.82, 0)
                if ench then GameTooltip:AddLine("Encantamiento: " .. ench, 1, 1, 1, true) end
                if gems and #gems > 0 then GameTooltip:AddLine("Gemas: " .. table.concat(gems, ", "), 1, 1, 1, true) end
            end
        end)
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self) if self.id then ItemClick(self.id) end end)
    return r
end

local retries = 0
function B:Refresh()
    if not win or not win:IsShown() then return end
    FixView()
    DB().phase = view.phase
    win.ddClass.Update(); win.ddSpec.Update(); win.ddPhase.Update()
    local list = B.lists[view.class][view.spec][view.phase] or {}
    local missing, have, total = false, 0, 0
    for i = 1, ROWS do
        local r = rows[i]
        local row = list[i]
        if not row then
            r:Hide()
        else
            r:Show()
            local ids = row[2]
            local id = ids[1]
            r.id, r.enh = id, row[3]
            r.slot:SetText(row[1])
            local name, _, q, _, _, _, _, _, _, tex = GetItemInfo(id)
            if not name then missing = true; Query(id) end
            local c = ITEM_QUALITY_COLORS[q or 4] or ITEM_QUALITY_COLORS[4]
            r.icon:SetTexture(tex or (GetItemIcon and GetItemIcon(id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.name:SetText(c.hex .. (name or ("Objeto " .. id)) .. "|r")
            -- Que tenes
            total = total + 1
            local status = ""
            if Have(id) then
                status = CHECK .. " |cff40ff40Lo tenés|r"
                have = have + 1
            else
                for rank = 2, #ids do
                    if Have(ids[rank]) then status = "|cffffd200tenés #" .. rank .. "|r"; break end
                end
            end
            r.status:SetText(status)
            for a = 1, 5 do
                local b = r.alts[a]
                local aid = ids[a + 1]
                if aid then
                    b.id, b.rank = aid, a + 1
                    local t = select(10, GetItemInfo(aid)) or (GetItemIcon and GetItemIcon(aid))
                    if not t then Query(aid) end
                    b.icon:SetTexture(t or "Interface\\Icons\\INV_Misc_QuestionMark")
                    if Have(aid) then b.have:Show() else b.have:Hide() end
                    b:Show()
                else
                    b:Hide()
                end
            end
            r.src:SetText(self:Source(id) or "|cff777777(otro origen: emblemas, profesión o fichas)|r")
        end
    end
    local s = B.spec[view.class][view.spec]
    win.summary:SetText(format("%s %s %s, %s:  tenés %s%d|r de %d objetos BiS", "|T" .. s.icon .. ":16|t",
        s.name, self:ClassName(view.class), B.PHASE_NAMES[view.phase] or view.phase,
        have == total and "|cff40ff40" or GOLD_HEX, have, total))
    if missing and retries < 4 then
        retries = retries + 1
        H:After(1, function() B:Refresh() end)
    elseif not missing then
        retries = 0
    end
end

local function BuildWindow()
    win = CreateFrame("Frame", "ForeverHUDBiSWindow", UIParent)
    win:SetWidth(WIN_W)
    win:SetHeight(WIN_H)
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    win:SetBackdropColor(0.04, 0.04, 0.06, 0.96)
    win:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    tinsert(UISpecialFrames, "ForeverHUDBiSWindow")
    win:Hide()

    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -14)
    title:SetText(GOLD_HEX .. "Forever|rHUD  |cffffffffLista BiS|r")
    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.35)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -36)
    line:SetPoint("TOPRIGHT", win, "TOPRIGHT", -12, -36)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)

    win.ddClass = Dropdown("ForeverHUDBiSClass", 0, 130, "Clase")
    InitDropdown(win.ddClass, function()
        local o = {}
        for _, c in ipairs(B.classes) do o[#o + 1] = { text = B:ClassName(c.class), value = c.class } end
        return o
    end, function() return view.class end, function(v) view.class = v; view.spec = nil end)
    win.ddSpec = Dropdown("ForeverHUDBiSSpec", 170, 170, "Spec")
    InitDropdown(win.ddSpec, function() return SpecsOf(view.class) end,
        function() return view.spec end, function(v) view.spec = v end)
    win.ddPhase = Dropdown("ForeverHUDBiSPhase", 380, 170, "Fase")
    InitDropdown(win.ddPhase, function() return PhasesOf(view.class, view.spec) end,
        function() return view.phase end, function(v) view.phase = v end)
    local mine = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    mine:SetWidth(120)
    mine:SetHeight(22)
    mine:SetPoint("TOPLEFT", win, "TOPLEFT", 610, -54)
    mine:SetText("Mi spec")
    mine:SetScript("OnClick", function()
        view.class, view.spec = B:MyClass(), B:MySpec()
        B:Refresh()
    end)

    win.summary = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    win.summary:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -90)

    for i = 1, ROWS do rows[i] = MakeRow(i) end

    local foot = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 16, 14)
    foot:SetText("Mouse: detalle y lo recomendado (encantamiento y gemas).  Shift+clic: al chat.  Ctrl+clic: probador.  " ..
        "Íconos chicos: alternativas #2 a #6.  Listas: Bistooltip (MIT).")

    win:SetScript("OnShow", function() retries = 0; B:Refresh() end)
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

function B:Toggle()
    if not win then BuildWindow() end
    if win:IsShown() then win:Hide() return end
    view.class, view.spec, view.phase = B:MyClass(), B:MySpec(), DB().phase
    win:Show()
end

function B:Init(hud)
    H = hud
    BuildIndex()
end
