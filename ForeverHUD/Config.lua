-- ForeverHUD - Config.lua
-- Ventana de configuracion (/fhud) y acceso desde Interfaz > AddOns.
-- Las paginas de cada clase las agrega su modulo con M:ConfigPages().

local H = ForeverHUD
local C = {}
H.Config = C

local floor, format = math.floor, string.format
local WIN_W, WIN_H = 640, 540
local NAV_W = 140
local CONTENT_W = WIN_W - NAV_W - 44
local GOLD_HEX = "|cffe6c34c"

local nameCount = 0
local function NewName()
    nameCount = nameCount + 1
    return "ForeverHUDCfgW" .. nameCount
end

local function Pct(v) return floor(v * 100 + 0.5) .. "%" end
local function Dec(v) return format("%.2f", v) end
local function Int(v) return tostring(floor(v + 0.5)) end

local function Tooltip(frame, title, text)
    if not text then return end
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 0.82, 0)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Add(page, w)
    page.widgets[#page.widgets + 1] = w
    return w
end

---------------------------------------------------------------------------
-- Controles (x, y relativos a la esquina superior izquierda de la pagina)
---------------------------------------------------------------------------
function C:Header(page, x, y, text, width)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    fs:SetText(text)
    local line = page:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.35)
    line:SetHeight(1)
    line:SetWidth(width or (CONTENT_W - x))
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
    return fs
end

function C:Text(page, x, y, text, width, font)
    local fs = page:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    fs:SetWidth(width or (CONTENT_W - x))
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

function C:Check(page, x, y, label, get, set, tip)
    local name = NewName()
    local cb = CreateFrame("CheckButton", name, page, "UICheckButtonTemplate")
    cb:SetWidth(24)
    cb:SetHeight(24)
    cb:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    local t = _G[name .. "Text"]
    t:SetFontObject(GameFontHighlight)
    t:SetText(label)
    cb.label = t
    cb:SetScript("OnClick", function(self)
        local v = self:GetChecked() and true or false
        H:Sound(v and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        set(v)
    end)
    Tooltip(cb, label, tip)
    cb.Refresh = function(self) self:SetChecked(get() and true or false) end
    return Add(page, cb)
end

function C:Slider(page, x, y, label, minV, maxV, step, get, set, fmt, width, tip)
    local name = NewName()
    local s = CreateFrame("Slider", name, page, "OptionsSliderTemplate")
    s:SetWidth(width or 180)
    s:SetHeight(16)
    s:SetPoint("TOPLEFT", page, "TOPLEFT", x + 4, y - 16)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    fmt = fmt or Int
    _G[name .. "Low"]:SetText(fmt(minV))
    _G[name .. "High"]:SetText(fmt(maxV))
    local title = _G[name .. "Text"]
    local function Round(v) return tonumber(format("%.2f", floor(v / step + 0.5) * step)) end
    local function SetTitle(v) title:SetText(label .. ": " .. GOLD_HEX .. fmt(v) .. "|r") end
    s:SetScript("OnValueChanged", function(self, v)
        v = Round(v)
        SetTitle(v)
        if self.refreshing then return end
        if v ~= self.last then
            self.last = v
            set(v)
        end
    end)
    s.Refresh = function(self)
        self.refreshing = true
        local v = get()
        self.last = v
        self:SetValue(v)
        SetTitle(v)
        self.refreshing = false
    end
    Tooltip(s, label, tip)
    return Add(page, s)
end

function C:Color(page, x, y, label, get, set, tip)
    local b = CreateFrame("Button", nil, page)
    b:SetWidth(18)
    b:SetHeight(18)
    b:SetPoint("TOPLEFT", page, "TOPLEFT", x + 3, y - 3)
    local border = b:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints(b)
    border:SetTexture(0.85, 0.85, 0.85, 1)
    local sw = b:CreateTexture(nil, "ARTWORK")
    sw:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    sw:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    sw:SetTexture(H.FLAT)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", b, "RIGHT", 6, 0)
    t:SetText(label)
    b.label = t
    b.Refresh = function()
        local c = get()
        sw:SetVertexColor(c[1], c[2], c[3])
    end
    b:SetScript("OnClick", function()
        local c = get()
        local r, g, bl = c[1], c[2], c[3]
        -- Primero sin funciones: SetColorRGB dispara func
        ColorPickerFrame.func, ColorPickerFrame.cancelFunc, ColorPickerFrame.opacityFunc = nil, nil, nil
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = { r, g, bl }
        ColorPickerFrame:SetColorRGB(r, g, bl)
        ColorPickerFrame.func = function()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            set({ nr, ng, nb })
            b.Refresh()
        end
        ColorPickerFrame.cancelFunc = function(prev)
            if prev then set({ prev[1], prev[2], prev[3] }) end
            b.Refresh()
        end
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end)
    Tooltip(b, label, tip or "Clic para elegir el color.")
    return Add(page, b)
end

function C:Dropdown(page, x, y, label, width, options, get, set)
    local name = NewName()
    local t = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    t:SetText(label)
    local dd = CreateFrame("Frame", name, page, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", page, "TOPLEFT", x - 16, y - 12)
    UIDropDownMenu_SetWidth(dd, width)
    local function Opts()
        if type(options) == "function" then return options() end
        return options
    end
    UIDropDownMenu_Initialize(dd, function()
        local cur = get()
        for _, o in ipairs(Opts()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = o.text
            info.value = o.value
            info.arg1 = o.value
            info.checked = (o.value ~= nil and o.value == cur) and true or nil
            info.disabled = (o.value == nil) and true or nil
            info.func = function(_, v)
                set(v)
                dd.Refresh()
            end
            UIDropDownMenu_AddButton(info, 1)
        end
    end)
    dd.Refresh = function()
        local cur, txt = get(), dd.emptyText or ""
        for _, o in ipairs(Opts()) do
            if o.value ~= nil and o.value == cur then txt = o.text end
        end
        UIDropDownMenu_SetText(dd, txt)
    end
    return Add(page, dd)
end

function C:Button(page, x, y, w, text, onClick, tip)
    local b = CreateFrame("Button", NewName(), page, "UIPanelButtonTemplate")
    b:SetWidth(w)
    b:SetHeight(22)
    b:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        onClick()
    end)
    Tooltip(b, text, tip)
    return b
end

function C:Confirm(text, fn)
    StaticPopupDialogs["FOREVERHUD_CONFIRM"] = StaticPopupDialogs["FOREVERHUD_CONFIRM"] or {
        text = "%s", button1 = YES or "Sí", button2 = NO or "No",
        OnAccept = function(_, data) if data then data() end end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    StaticPopup_Show("FOREVERHUD_CONFIRM", text, nil, fn)
end

---------------------------------------------------------------------------
-- Paginas generales
---------------------------------------------------------------------------
local function Apply() H:ApplyAll() end

local function BuildGeneral(_, p)
    local db = function() return H.db end
    local y = 0
    C:Header(p, 0, y, "Apariencia")
    y = y - 24
    C:Slider(p, 0, y, "Escala", 0.5, 2, 0.05,
        function() return db().scale end, function(v) H:SetScale(v) end, Dec)
    C:Slider(p, 230, y, "Transparencia", 0.2, 1, 0.05,
        function() return db().alpha end, function(v) db().alpha = v end, Pct, nil,
        "Opacidad de todo el HUD cuando está visible.")
    y = y - 54
    C:Slider(p, 0, y, "Opacidad del fondo", 0, 1, 0.05,
        function() return db().bgAlpha end, function(v) db().bgAlpha = v; H:ApplyStyle() end, Pct)
    C:Color(p, 230, y - 14, "Color del borde",
        function() return db().borderColor end, function(c) db().borderColor = c; Apply() end)
    y = y - 62

    C:Header(p, 0, y, "Atenuado fuera de combate")
    y = y - 24
    C:Check(p, 0, y, "Atenuar el HUD fuera de combate",
        function() return db().fade end, function(v) db().fade = v end,
        "Vuelve a verse entero al entrar en combate, al seleccionar un enemigo o si te falta vida o energía.")
    y = y - 30
    C:Slider(p, 0, y, "Opacidad atenuado", 0, 1, 0.05,
        function() return db().fadeAlpha end, function(v) db().fadeAlpha = v end, Pct)
    y = y - 60

    C:Header(p, 0, y, "Sonido")
    y = y - 24
    C:Check(p, 0, y, "Sonidos de ForeverHUD",
        function() return db().sound end, function(v) db().sound = v end,
        "Usa los sonidos del juego: la ventana de configuración y las alertas. Apagado, no suena nada de ForeverHUD. El sonido de cada alerta se elige en la página Alertas.")
    y = y - 40

    C:Header(p, 0, y, "Posición")
    y = y - 28
    C:Button(p, 0, y, 140, "Modo mover", function() H:SetMoveMode(true) end,
        "Desbloquea todo a la vez (ForeverHUD y los marcos de Blizzard), con una grilla de guía. También: /fhud mover")
    C:Button(p, 150, y, 180, "Restablecer todo", function()
        C:Confirm("¿Devolver TODO a su lugar original? (ForeverHUD y los marcos de Blizzard que moviste)",
            function() H:ResetPositions() end)
    end, "Las posiciones, escalas y lo oculto de cada elemento. El resto de la configuración no cambia.")
    y = y - 40
    C:Button(p, 0, y, 260, "Restablecer toda la configuración", function()
        C:Confirm("¿Volver toda la configuración de ForeverHUD de este personaje a los valores por defecto?",
            function() H:ResetAll() end)
    end)
end

local HP_TEXT = {
    { text = "Valor y porcentaje", value = "both" },
    { text = "Solo valor", value = "value" },
    { text = "Solo porcentaje", value = "pct" },
    { text = "Sin texto", value = "none" },
}

local function BuildBars(_, p)
    local db = function() return H.db end
    local y = 0
    C:Header(p, 0, y, "Vida")
    y = y - 24
    C:Slider(p, 0, y, "Alto de la barra", 8, 26, 1,
        function() return db().hpHeight end, function(v) db().hpHeight = v; Apply() end)
    C:Dropdown(p, 230, y, "Texto", 150, HP_TEXT,
        function() return db().hpText end, function(v) db().hpText = v; Apply() end)
    y = y - 54
    C:Check(p, 0, y, "Vida con el color de tu clase",
        function() return db().hpClassColor end, function(v) db().hpClassColor = v; Apply() end,
        "Si está apagado, la barra va de verde a rojo según la vida que te queda.")
    y = y - 40

    C:Header(p, 0, y, "Recurso (energía, maná, ira...)")
    y = y - 24
    C:Slider(p, 0, y, "Alto de la barra", 6, 30, 1,
        function() return db().powerHeight end, function(v) db().powerHeight = v; Apply() end)
    C:Slider(p, 230, y, "Tamaño del número", 8, 26, 1,
        function() return db().powerFont end, function(v) db().powerFont = v; Apply() end)
    y = y - 58
    local pt = UnitPowerType("player") or 0
    local pname = H.POWER_NAMES[pt] or "recurso"
    C:Color(p, 0, y, "Color de la barra de " .. pname,
        function() return H:PowerColor(pt) end,
        function(c) db().powerColors[pt] = c; Apply() end)
    C:Button(p, 230, y, 150, "Color por defecto", function()
        db().powerColors[pt] = nil
        Apply()
        C:RefreshAll()
    end)
    y = y - 40

    C:Header(p, 0, y, "Swing timer")
    y = y - 24
    C:Check(p, 0, y, "Mostrar el temporizador de golpe blanco",
        function() return db().swing end, function(v) db().swing = v; Apply() end,
        "Barras finas debajo del recurso: mano principal y secundaria.")
end

local CLASS_HEX = function(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not c then return "|cffffffff" end
    return format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

local function BuildProfiles(_, p)
    local y = 0
    C:Header(p, 0, y, "Perfiles")
    y = y - 24
    C:Text(p, 0, y, "Cada personaje guarda su propia configuración. Desde acá podés copiar la de otro personaje tuyo. " ..
        "La lista se actualiza cada vez que un personaje entra o sale del juego.")
    y = y - 40
    local me = C:Text(p, 0, y, "", nil, "GameFontHighlight")
    p.onShow = function()
        H:SnapshotProfile()
        me:SetText("Este personaje: " .. GOLD_HEX .. H:CharKey() .. "|r")
    end
    y = y - 30
    local dd = C:Dropdown(p, 0, y, "Copiar desde", 220,
        function()
            local opts = {}
            for _, prof in ipairs(H:StoredProfiles()) do
                opts[#opts + 1] = { text = CLASS_HEX(prof.class) .. prof.key .. "|r", value = prof.key }
            end
            if #opts == 0 then opts[1] = { text = "(no hay otros personajes todavía)" } end
            return opts
        end,
        function() return C.profileSel end,
        function(v) C.profileSel = v end)
    dd.emptyText = "Elegí un personaje"
    y = y - 44
    C:Button(p, 0, y, 180, "Copiar a este personaje", function()
        local key = C.profileSel
        if not key then H:Print("primero elegí un personaje de la lista."); return end
        C:Confirm("¿Reemplazar la configuración de este personaje por la de " .. key .. "?",
            function() H:CopyProfileFrom(key) end)
    end)
    C:Button(p, 190, y, 150, "Borrar de la lista", function()
        local key = C.profileSel
        if not key then return end
        C:Confirm("¿Borrar a " .. key .. " de la lista de perfiles? (no cambia nada en ese personaje)", function()
            H:DeleteStoredProfile(key)
            C.profileSel = nil
            C:RefreshAll()
        end)
    end)
    y = y - 44
    C:Header(p, 0, y, "Este personaje")
    y = y - 28
    C:Button(p, 0, y, 260, "Restablecer toda la configuración", function()
        C:Confirm("¿Volver toda la configuración de ForeverHUD de este personaje a los valores por defecto?",
            function() H:ResetAll() end)
    end)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local win

function C:AddPage(key, title, build)
    local i = #self.pages + 1
    local btn = CreateFrame("Button", nil, win)
    btn:SetWidth(NAV_W - 16)
    btn:SetHeight(24)
    btn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -46 - (i - 1) * 28)
    btn:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    local t = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", btn, "LEFT", 10, 0)
    t:SetText(title)
    btn.text = t
    btn:SetScript("OnClick", function() H:Sound("igMainMenuOptionCheckBoxOn"); C:Select(key) end)

    local page = CreateFrame("Frame", nil, win)
    page:SetPoint("TOPLEFT", win, "TOPLEFT", NAV_W + 24, -48)
    page:SetWidth(CONTENT_W)
    page:SetHeight(WIN_H - 70)
    page:Hide()
    page.widgets = {}

    local entry = { key = key, title = title, build = build, btn = btn, page = page }
    self.pages[i] = entry
    self.byKey[key] = entry
end

local function RefreshPage(entry)
    if not entry.built then return end
    if entry.page.onShow then entry.page.onShow() end
    for _, w in ipairs(entry.page.widgets) do
        if w.Refresh then w:Refresh() end
    end
end

function C:Select(key)
    local entry = self.byKey[key] or self.pages[1]
    for _, e in ipairs(self.pages) do
        e.page:Hide()
        e.btn:SetBackdropColor(0.10, 0.10, 0.12, 0.9)
        e.btn:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.35)
        e.btn.text:SetTextColor(0.85, 0.85, 0.85)
    end
    entry.btn:SetBackdropColor(0.30, 0.22, 0.06, 0.9)
    entry.btn:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    entry.btn.text:SetTextColor(1, 0.85, 0.3)
    if not entry.built then
        local ok, err = pcall(entry.build, C, entry.page)
        if not ok then H:Print("|cffff4040ERROR en la página " .. entry.title .. ":|r " .. tostring(err)) end
        entry.built = true
    end
    entry.page:Show()
    RefreshPage(entry)
    self.current = entry.key
end

function C:RefreshAll()
    if not win then return end
    for _, e in ipairs(self.pages) do RefreshPage(e) end
end

function C:Build()
    if win then return end
    win = CreateFrame("Frame", "ForeverHUDConfig", UIParent)
    win:SetWidth(WIN_W)
    win:SetHeight(WIN_H)
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    win:SetBackdropColor(0.04, 0.04, 0.06, 0.96)
    win:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    win:SetScript("OnShow", function() H:Sound("igCharacterInfoOpen") end)
    win:SetScript("OnHide", function() H:Sound("igCharacterInfoClose") end)
    tinsert(UISpecialFrames, "ForeverHUDConfig") -- se cierra con Escape
    win:Hide()

    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -14)
    title:SetText(GOLD_HEX .. "Forever|rHUD  |cff999999v" .. H.version .. "|r")

    local close = CreateFrame("Button", "ForeverHUDConfigClose", win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)

    local sep = win:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.3)
    sep:SetWidth(1)
    sep:SetPoint("TOPLEFT", win, "TOPLEFT", NAV_W + 10, -44)
    sep:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", NAV_W + 10, 14)

    self.pages, self.byKey = {}, {}
    self:AddPage("general", "General", BuildGeneral)
    self:AddPage("bars", "Barras", BuildBars)
    if H.module and H.module.ConfigPages then
        for _, pg in ipairs(H.module:ConfigPages()) do self:AddPage(pg.key, pg.title, pg.build) end
    end
    H:EachFeature(function(f)
        if f.ConfigPages then
            for _, pg in ipairs(f:ConfigPages()) do self:AddPage(pg.key, pg.title, pg.build) end
        end
    end)
    self:AddPage("profiles", "Perfiles", BuildProfiles)

    -- Si hay muchas paginas, los botones se juntan para que entren todos
    local n = #self.pages
    local step = math.min(28, floor((WIN_H - 46 - 52) / n))
    for i, e in ipairs(self.pages) do
        e.btn:ClearAllPoints()
        e.btn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -46 - (i - 1) * step)
        e.btn:SetHeight(math.min(24, step - 3))
    end

    local move = CreateFrame("Button", "ForeverHUDConfigMove", win, "UIPanelButtonTemplate")
    move:SetWidth(NAV_W - 16)
    move:SetHeight(24)
    move:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 16)
    move:SetText("Modo mover")
    move:SetScript("OnClick", function()
        H:SetMoveMode(not H.moveMode)
    end)

    self:Select("general")
end

function C:Open(key)
    if not H.built then return end
    self:Build()
    win:Show()
    if key then self:Select(key) else self:RefreshAll() end
end

function C:Toggle()
    if win and win:IsShown() then win:Hide() else self:Open() end
end

---------------------------------------------------------------------------
-- Interfaz > AddOns > ForeverHUD
---------------------------------------------------------------------------
local panel = CreateFrame("Frame", "ForeverHUDOptionsPanel", UIParent)
panel.name = "ForeverHUD"
panel:Hide()
do
    local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    t:SetText(GOLD_HEX .. "Forever|rHUD")
    local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -10)
    d:SetWidth(380)
    d:SetJustifyH("LEFT")
    d:SetText("Toda la configuración está en su propia ventana. También se abre escribiendo /fhud.")
    local b = CreateFrame("Button", "ForeverHUDOptionsOpen", panel, "UIPanelButtonTemplate")
    b:SetWidth(200)
    b:SetHeight(24)
    b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -14)
    b:SetText("Abrir configuración")
    b:SetScript("OnClick", function()
        if InterfaceOptionsFrame then HideUIPanel(InterfaceOptionsFrame) end
        if GameMenuFrame then HideUIPanel(GameMenuFrame) end
        C:Open()
    end)
end
if InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
