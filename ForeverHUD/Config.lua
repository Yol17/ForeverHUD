-- ForeverHUD - Config.lua
-- Ventana de configuracion (/fhud) y acceso desde Interfaz > AddOns.
-- Las paginas de cada clase las agrega su modulo con M:ConfigPages().

local H = ForeverHUD
local C = {}
H.Config = C

local floor, format = math.floor, string.format
local WIN_W, WIN_H = 750, 630
local NAV_W = 200
local TOP_Y = -44 -- donde empieza el contenido de la pagina (abajo del titulo)
local NAV_TOP = -74 -- (v1.63) donde empieza el arbol de secciones (abajo del buscador)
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

-- Los textos de cada control quedan guardados en la pagina para el buscador
do
    local function Rec(page, ...)
        if not page or not page.kw then return end
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) == "string" and v ~= "" then page.kw[#page.kw + 1] = v end
        end
    end
    local pos = { Header = { 4 }, Text = { 4 }, Check = { 4, 7 }, Slider = { 4, 12 }, Color = { 4, 7 },
        Dropdown = { 4 }, Button = { 5, 7 } }
    for name, idx in pairs(pos) do
        local orig = C[name]
        C[name] = function(self, page, ...)
            local args = { ... }
            for _, k in ipairs(idx) do Rec(page, args[k - 1]) end
            if name == "Dropdown" and type(args[5]) == "table" then
                for _, o in ipairs(args[5]) do Rec(page, o.text) end
            end
            return orig(self, page, ...)
        end
    end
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
        "Usa los sonidos del juego: la ventana de configuración y las alertas. Apagado, no suena nada de ForeverHUD. El sonido de cada alerta se elige en Mi personaje > Avisos en pantalla.")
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

---------------------------------------------------------------------------
-- (v1.63) Inicio: bienvenida con 3 pasos y un glosario corto
---------------------------------------------------------------------------
-- Lo que prende cada rol (solo prende: no apaga ni borra nada)
local ROLES = {
    dps = { name = "Daño", on = { "threat", "castbar", "meter" }, tank = false,
        says = "el medidor de amenaza, la barra de casteo del enemigo y el medidor de daño" },
    tank = { name = "Tanque", on = { "threat", "castbar", "nameplates" }, tank = true,
        says = "el medidor de amenaza, la barra de casteo del enemigo y las placas de nombre en modo tanque" },
    heal = { name = "Sanador", on = { "raidframes", "raidcds", "castbar" }, tank = false,
        says = "los marcos de grupo y banda, los cooldowns de la banda y la barra de casteo del enemigo" },
}

local function ApplyRole(key)
    local r = ROLES[key]
    if not r or not H.db then return end
    for _, k in ipairs(r.on) do
        if type(H.db[k]) == "table" then H.db[k].enabled = true end
    end
    if type(H.db.nameplates) == "table" then H.db.nameplates.tank = r.tank end
    H.db.role = key
    H:ApplyAll()
    C:RefreshAll()
    H:Print("rol elegido: " .. r.name .. ". Se prendió " .. r.says .. ".")
end

local GLOSSARY = {
    { "Aura", "un efecto que tenés encima, bueno o malo." },
    { "Proc", "un efecto que se activa solo, de vez en cuando." },
    { "Buff / debuff", "efecto bueno / efecto malo (veneno, lentitud)." },
    { "Cooldown (recarga)", "la espera para volver a usar algo." },
    { "Amenaza (aggro)", "a quién quiere pegarle el enemigo." },
    { "Abalorio", "un objeto equipado que da un efecto extra." },
    { "DoT", "daño que sigue haciendo efecto unos segundos." },
    { "HUD", "lo que ForeverHUD dibuja en el medio de la pantalla." },
}

local function Step(p, y, h, num, title, desc)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
    f:SetWidth(CONTENT_W)
    f:SetHeight(h)
    f:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.16, 0.11, 0.03, 0.9)
    f:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.8)
    local n = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    n:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)
    n:SetText(num)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 40, -10)
    t:SetText(title)
    local d = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d:SetPoint("TOPLEFT", f, "TOPLEFT", 40, -30)
    d:SetWidth(CONTENT_W - 190)
    d:SetJustifyH("LEFT")
    d:SetText(desc)
    p.kw[#p.kw + 1] = title
    p.kw[#p.kw + 1] = desc
    return f
end

local function BuildHome(_, p)
    local y = 0
    C:Text(p, 0, y, "¡Bienvenido a ForeverHUD!", nil, "GameFontNormalLarge")
    y = y - 24
    C:Text(p, 0, y, "ForeverHUD cambia lo que ves en la pantalla mientras jugás. Si es la primera vez, " ..
        "seguí estos tres pasos en orden; todo lo demás se puede tocar después.", nil, "GameFontHighlight")
    y = y - 40

    Step(p, y, 76, "1", "Acomodar la pantalla",
        "Arrastrá cada parte (tu vida, la del enemigo, los avisos) a donde te quede cómoda y cambiale el tamaño.")
    C:Button(p, CONTENT_W - 140, y - 20, 126, "Modo mover", function() H:SetMoveMode(true) end,
        "Desbloquea todo para moverlo con el mouse. También: /fhud mover")
    y = y - 84

    Step(p, y, 104, "2", "Elegir qué ves",
        "Según lo que hacés en el grupo, se prende lo que te sirve. Solo prende: no apaga ni borra nada, y podés cambiar de rol cuando quieras.")
    local bx = CONTENT_W - 140
    for i, key in ipairs({ "dps", "tank", "heal" }) do
        local r = ROLES[key]
        C:Button(p, bx, y - 6 - (i - 1) * 25, 126, r.name, function()
            C:Confirm("¿Elegir el rol " .. r.name .. "? Se prende " .. r.says .. ".", function()
                local ok, err = pcall(ApplyRole, key)
                if not ok then H:Print("|cffff4040ERROR al elegir el rol:|r " .. tostring(err)) end
            end)
        end, "Prende " .. r.says .. ".")
    end
    local cur = C:Text(p, 40, y - 84, "", CONTENT_W - 190)
    p.onShow = function()
        local r = H.db and ROLES[H.db.role]
        cur:SetText(r and ("Rol elegido: " .. GOLD_HEX .. r.name .. "|r") or "|cff999999Todavía no elegiste un rol.|r")
    end
    y = y - 112

    Step(p, y, 64, "3", "Perfiles",
        "Si ya armaste otro personaje tuyo, copiá su configuración y listo.")
    C:Button(p, CONTENT_W - 140, y - 20, 126, "Ir a Perfiles", function() C:Select("profiles") end)
    y = y - 80

    C:Header(p, 0, y, "Palabras del juego que vas a ver")
    y = y - 22
    local colW = floor((CONTENT_W - 20) / 2)
    for i, g in ipairs(GLOSSARY) do
        local col = (i - 1) % 2
        local row = floor((i - 1) / 2)
        C:Text(p, col * (colW + 20), y - row * 30, GOLD_HEX .. g[1] .. "|r: " .. g[2], colW)
    end
end

-- (v1.63) Mi clase: las clases sin pagina propia (todas menos el Picaro)
local function ClassName()
    return (UnitClass("player")) or "tu clase"
end

local function BuildMyClass(_, p)
    local y = 0
    C:Header(p, 0, y, "Mi clase: " .. ClassName())
    y = y - 24
    C:Text(p, 0, y, "Lo propio de tu clase. Para " .. ClassName() .. " ya viene armada una lista de efectos y recargas " ..
        "por cada rama de talentos (las tres formas de jugar la clase).", nil, "GameFontHighlight")
    y = y - 50
    C:Text(p, 0, y, "Los efectos de tu clase (por ejemplo, tus escudos, tus procs o lo que le ponés al enemigo) " ..
        "se eligen en Auras y efectos. Tus habilidades con espera se ven en Cooldowns y abalorios.")
    y = y - 40
    C:Button(p, 0, y, 200, "Ver los efectos de mi clase", function() C:Select("auras") end)
    C:Button(p, 210, y, 160, "Ver mis cooldowns", function() C:Select("cooldowns") end)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
-- (v1.63) Secciones del arbol de la izquierda y en cual va cada pagina, con su
-- nombre corto y su orden. Solo cambian los nombres y el lugar: las claves de
-- las paginas y de H.db son las mismas de antes.
local SECTIONS = {
    { key = "home",    name = "Inicio" },
    { key = "me",      name = "Mi personaje" },
    { key = "combat",  name = "Combate" },
    { key = "raid",    name = "Grupo y banda" },
    { key = "screen",  name = "Pantalla" },
    { key = "windows", name = "Ventanas del juego" },
    { key = "maps",    name = "Mapas y misiones" },
    { key = "gear",    name = "Equipo" },
    { key = "qol",     name = "Utilidades" },
    { key = "general", name = "General" },
}
local PAGE_MAP = {
    home = { "home", "Bienvenida", 1 },
    bars = { "me", "Vida y recurso", 1 },             rogue = { "me", "Mi clase", 2 },
    myclass = { "me", "Mi clase", 2 },                aurafx = { "me", "Auras y efectos", 3 },
    cdtrinkets = { "me", "Cooldowns y abalorios", 4 }, alerts = { "me", "Avisos en pantalla", 5 },
    casting = { "combat", "Casteo e interrupción", 1 },
    threat = { "combat", "Amenaza (aggro)", 3 },      meter = { "combat", "Medidor de daño", 4 },
    raidframesall = { "raid", "Marcos de grupo", 1 },
    clicks = { "raid", "Curar con clics", 3 },        raidcds = { "raid", "Cooldowns de la banda", 4 },
    raidfight = { "raid", "Ventana de pelea", 5 },    raidleader = { "raid", "Panel de líder", 6 },
    raiddebuffs = { "raid", "Debuffs en el jefe", 7 },
    unitframes = { "screen", "Jugador y objetivo", 1 }, actionbars = { "screen", "Barras y botones", 2 },
    nameplates = { "screen", "Placas de nombre", 4 },
    tooltips = { "screen", "Cuadros de información", 5 }, minimapskin = { "screen", "Minimapa", 6 },
    chat = { "screen", "Chat", 7 },
    skins = { "windows", "Aspecto de ventanas", 1 }, charpanel = { "windows", "Panel de personaje", 2 },
    talentsall = { "windows", "Talentos", 3 },
    tradeskill = { "windows", "Profesiones", 5 },     bags = { "windows", "Bolsas y banco", 6 },
    worldmap = { "maps", "Mapa del mundo", 1 },       quests = { "maps", "Misiones en el mapa", 2 },
    questhelp = { "maps", "Ayudas para misiones", 3 }, questguide = { "maps", "Registro de misiones", 4 },
    dungeons = { "maps", "Mapas de mazmorras", 5 },
    gear = { "gear", "Nivel y GearScore", 1 },        bis = { "gear", "Mejor equipo (BiS)", 2 },
    vendor = { "qol", "Vendedor y reparación", 1 },   reminders = { "qol", "Recordatorios", 2 },
    gold = { "qol", "Oro", 3 },
    general = { "general", "Opciones generales", 1 }, screen = { "general", "Pantalla y modo mover", 2 },
    profiles = { "general", "Perfiles", 3 },          auraspec = { "general", "Armado por talentos", 4 },
    auraexport = { "general", "Exportar e importar", 5 },
}
local SECTION_NAME = {}
for _, sc in ipairs(SECTIONS) do SECTION_NAME[sc.key] = sc.name end

-- (v1.64) Paginas que se juntan en una sola, con pestañas adentro. Cada pestaña
-- es la pagina de antes (misma clave y mismo armado), asi C:Select("auragroups")
-- sigue andando: abre "Auras y efectos" en la pestaña "Cómo se ven".
local MERGE = {
    aurafx = { title = "Auras y efectos", subs = {
        { "auras", "Qué vigilar" }, { "auragroups", "Cómo se ven" }, { "auracond", "Cuándo aparecen" } } },
    cdtrinkets = { title = "Cooldowns y abalorios", subs = {
        { "cooldowns", "Mis habilidades" }, { "trinkets", "Abalorios e ingeniería" } } },
    casting = { title = "Casteo del enemigo e interrupción", subs = {
        { "castbar", "Barra de casteo" }, { "castlist", "Qué interrumpir" } } },
    raidframesall = { title = "Marcos de grupo y banda", subs = {
        { "raidframes", "Marcos" }, { "raidstyle", "Estilo" } } },
    actionbars = { title = "Barras de acción y botones", subs = {
        { "interface", "Barras y minimapa" }, { "buttons", "Aspecto de los botones" } } },
    talentsall = { title = "Talentos", subs = {
        { "talents", "Ventana de talentos" }, { "talentside", "Columna lateral" } } },
}
local SUB_OF = {}
for pk, m in pairs(MERGE) do
    for i, sb in ipairs(m.subs) do SUB_OF[sb[1]] = { parent = pk, label = sb[2], order = i } end
end
-- Paginas que ya no van: (v1.64) Procs, que desde la v1.49 solo mandaba al rastreador
local GONE = { procs = "auras" }
local TAB_H = 32 -- alto de la fila de pestañas de una pagina fusionada

-- Para buscar: minusculas, sin tildes, sin colores
local ACC = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n" }
local function Norm(t)
    t = tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    t = t:gsub("[\195][\128-\191]", function(ch) return ACC[ch] or ch end)
    return (t:lower())
end

local HILITE = "Interface\\QuestFrame\\UI-QuestTitleHighlight"

-- (v1.64) Una pestaña de una pagina fusionada
function C:AddSub(key, title, build)
    local info = SUB_OF[key]
    local parent = self.byKey[info.parent]
    if not parent or parent.key ~= info.parent then
        local m = MERGE[info.parent]
        self:AddPage(info.parent, m.title, nil)
        parent = self.byKey[info.parent]
        parent.merged, parent.subs = true, {}
    end
    parent.subs[#parent.subs + 1] = { key = key, title = title, label = info.label, order = info.order, build = build }
    table.sort(parent.subs, function(a, b) return a.order < b.order end)
    self.byKey[key] = parent
end

function C:AddPage(key, title, build, section, short)
    if GONE[key] then return end
    if SUB_OF[key] then return self:AddSub(key, title, build) end
    local i = #self.pages + 1
    local map = PAGE_MAP[key]
    -- (v1.63) Manda el mapa de arriba; lo que diga la pagina queda para paginas nuevas
    section = (map and map[1]) or section or "general"
    if not SECTION_NAME[section] then section = "general" end
    short = (map and map[2]) or short or title
    if key == "rogue" or key == "myclass" then
        short = "Mi clase: " .. ClassName()
        title = short
    end
    local btn = CreateFrame("Button", nil, win)
    btn:SetWidth(NAV_W - 16)
    btn:SetHeight(18)
    btn:SetHighlightTexture(HILITE, "ADD")
    local sel = btn:CreateTexture(nil, "BACKGROUND")
    sel:SetAllPoints(btn)
    sel:SetTexture(HILITE)
    sel:SetBlendMode("ADD")
    sel:SetVertexColor(1, 0.82, 0, 0.9)
    sel:Hide()
    btn.sel = sel
    local t = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("LEFT", btn, "LEFT", 30, 0)
    t:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    t:SetHeight(12)
    t:SetJustifyH("LEFT")
    t:SetText(short)
    btn.text = t
    btn:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        local e = C.byKey[key]
        C:Select((C.searching and e and e.matchSub) or key)
    end)
    btn:SetScript("OnEnter", function(self)
        if not C.searching then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(SECTION_NAME[section] .. " > " .. short, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    btn:Hide()

    local page = CreateFrame("Frame", nil, win)
    page:SetPoint("TOPLEFT", win, "TOPLEFT", NAV_W + 24, TOP_Y - 2)
    page:SetWidth(CONTENT_W)
    page:SetHeight(WIN_H + TOP_Y - 24)
    page:Hide()
    page.widgets = {}
    page.kw = { title, short, SECTION_NAME[section] or "" }

    local entry = { key = key, title = title, short = short, section = section,
        order = (map and map[3]) or (100 + i), build = build, btn = btn, page = page }
    self.pages[i] = entry
    self.byKey[key] = entry
end

local function RefreshOne(page)
    if page.onShow then page.onShow() end
    for _, w in ipairs(page.widgets) do
        if w.Refresh then w:Refresh() end
    end
end

local function RefreshPage(entry)
    if not entry.built then return end
    RefreshOne(entry.page)
    for _, sb in ipairs(entry.subs or {}) do
        if sb.built then RefreshOne(sb.page) end
    end
end

-- (v1.64) Pagina fusionada: titulo y pestañas arriba; cada pestaña es la pagina de antes
local function TabLook(tb, on)
    tb:SetBackdropColor(on and 0.30 or 0.10, on and 0.22 or 0.10, on and 0.06 or 0.12, 0.95)
    tb:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], on and 1 or 0.35)
    tb.text:SetTextColor(on and 1 or 0.85, on and 0.85 or 0.85, on and 0.3 or 0.85)
end

local function BuildMerged(entry)
    local p = entry.page
    local x = 0
    entry.tabs = {}
    for _, sb in ipairs(entry.subs) do
        local tb = CreateFrame("Button", nil, p)
        tb:SetHeight(22)
        tb:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        local t = tb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        t:SetPoint("CENTER", tb, "CENTER", 0, 0)
        t:SetText(sb.label)
        tb.text = t
        tb:SetWidth(floor(t:GetStringWidth() + 24))
        tb:SetPoint("TOPLEFT", p, "TOPLEFT", x, 0)
        x = x + tb:GetWidth() + 4
        tb:SetScript("OnClick", function() H:Sound("igMainMenuOptionCheckBoxOn"); C:Select(sb.key) end)
        tb.key = sb.key
        entry.tabs[#entry.tabs + 1] = tb
        p.kw[#p.kw + 1] = sb.label
    end
    local line = p:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.6)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -23)
    line:SetWidth(CONTENT_W)
end

local function BuildSub(entry, sb)
    if sb.built then return end
    local sp = CreateFrame("Frame", nil, entry.page)
    sp:SetPoint("TOPLEFT", entry.page, "TOPLEFT", 0, -TAB_H)
    sp:SetWidth(CONTENT_W)
    sp:SetHeight(entry.page:GetHeight() - TAB_H)
    sp:Hide()
    sp.widgets = {}
    sp.kw = { sb.title, sb.label }
    sb.page = sp
    local ok, err = pcall(sb.build, C, sp)
    if not ok then H:Print("|cffff4040ERROR en la página " .. entry.title .. " > " .. sb.label .. ":|r " .. tostring(err)) end
    sb.built = true
end

local function ShowSub(entry, key)
    local cur
    for _, sb in ipairs(entry.subs) do if sb.key == key then cur = sb end end
    cur = cur or entry.subs[1]
    if not cur then return end
    BuildSub(entry, cur)
    for _, sb in ipairs(entry.subs) do
        if sb.page then if sb == cur then sb.page:Show() else sb.page:Hide() end end
    end
    for _, tb in ipairs(entry.tabs or {}) do TabLook(tb, tb.key == cur.key) end
    entry.curSub = cur.key
    C.currentSub = cur.key
    RefreshOne(cur.page)
end

-- Arma la pagina (y, si es fusionada, su fila de pestañas)
local function BuildEntry(entry)
    if entry.built then return end
    local ok, err
    if entry.merged then ok, err = pcall(BuildMerged, entry) else ok, err = pcall(entry.build, C, entry.page) end
    if not ok then H:Print("|cffff4040ERROR en la página " .. entry.title .. ":|r " .. tostring(err)) end
    entry.built = true
end

-- Paginas de una seccion, en orden
function C:PagesIn(sec)
    local list = {}
    for _, e in ipairs(self.pages) do if e.section == sec then list[#list + 1] = e end end
    table.sort(list, function(a, b) return a.order < b.order end)
    return list
end

-- (v1.63) Arbol como el de Opciones de interfaz de Blizzard: las secciones en
-- dorado con + y -, y abajo de la abierta sus paginas. Buscando, solo las
-- paginas que coinciden, una abajo de la otra.
function C:LayoutNav()
    for _, e in ipairs(self.pages) do e.btn:Hide() end
    local y = NAV_TOP
    local list = {}
    if self.searching then
        for _, tb in ipairs(self.tabs or {}) do tb:Hide() end
        for _, e in ipairs(self.pages) do if e.match then list[#list + 1] = e end end
        for _, e in ipairs(list) do
            e.btn:ClearAllPoints()
            e.btn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
            e.btn.text:SetPoint("LEFT", e.btn, "LEFT", 8, 0)
            e.btn:Show()
            y = y - 18
        end
    else
        for _, tb in ipairs(self.tabs or {}) do
            local pages = self:PagesIn(tb.key)
            local open = tb.key == self.section and not self.collapsed
            tb:ClearAllPoints()
            tb:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
            tb:Show()
            y = y - 20
            local single = #pages <= 1
            if single then tb.pm:Hide() else
                tb.pm:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
                tb.pm:Show()
            end
            if single then
                local on = pages[1] and pages[1].key == self.current
                if on then tb.sel:Show() else tb.sel:Hide() end
            else
                tb.sel:Hide()
            end
            if open and not single then
                for _, e in ipairs(pages) do
                    e.btn:ClearAllPoints()
                    e.btn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
                    e.btn.text:SetPoint("LEFT", e.btn, "LEFT", 30, 0)
                    e.btn:Show()
                    y = y - 18
                    list[#list + 1] = e
                end
                y = y - 4
            end
        end
    end
    if self.noResults then
        if self.searching and #list == 0 then self.noResults:Show() else self.noResults:Hide() end
    end
    return list
end

function C:SelectSection(sec)
    if self.search and self.searching then
        self.search:SetText("")
        self.search:ClearFocus()
    end
    local pages = self:PagesIn(sec)
    -- Otro clic en la seccion abierta la pliega (si tiene varias paginas)
    if sec == self.section and #pages > 1 and not self.collapsed then
        self.collapsed = true
        self:LayoutNav()
        return
    end
    self.section = sec
    self.collapsed = false
    -- La ultima pagina abierta de esa seccion, o la primera
    local last = self.lastIn and self.lastIn[sec]
    self:Select((last and self.byKey[last] and last) or (pages[1] and pages[1].key))
end

-- Buscar en los titulos y en los textos de todas las paginas
function C:Search(text)
    local q = Norm(text):gsub("^%s+", ""):gsub("%s+$", "")
    if q == "" then
        self.searching = false
        self:LayoutNav()
        return
    end
    self.searching = true
    -- Las paginas se arman la primera vez que se busca, para conocer sus textos
    local function Hay(page)
        if not page.hay or page.hayN ~= #page.kw then
            local t = {}
            for _, k in ipairs(page.kw) do t[#t + 1] = Norm(k) end
            page.hay, page.hayN = table.concat(t, " | "), #page.kw
        end
        return page.hay
    end
    for _, e in ipairs(self.pages) do
        if not e.built then
            BuildEntry(e)
            if e.key ~= self.current then e.page:Hide() end
        end
        e.match = Hay(e.page):find(q, 1, true) and true or false
        e.matchSub = nil
        for _, sb in ipairs(e.subs or {}) do
            if not sb.built then
                BuildSub(e, sb)
                if not (e.key == self.current and e.curSub == sb.key) then sb.page:Hide() end
            end
            if Hay(sb.page):find(q, 1, true) then
                e.match = true
                e.matchSub = e.matchSub or sb.key
            end
        end
    end
    self:LayoutNav()
end

function C:Select(key)
    key = GONE[key] or key
    local entry = self.byKey[key] or self.pages[1]
    if not self.searching and (entry.section ~= self.section or self.collapsed) then
        self.section = entry.section
        self.collapsed = false
    end
    self.lastIn = self.lastIn or {}
    self.lastIn[entry.section] = entry.key
    for _, e in ipairs(self.pages) do
        e.page:Hide()
        e.btn.sel:Hide()
        e.btn.text:SetTextColor(1, 1, 1)
    end
    entry.btn.sel:Show()
    entry.btn.text:SetTextColor(1, 0.82, 0)
    BuildEntry(entry)
    entry.page:Show()
    self.currentSub = nil
    if entry.merged then
        RefreshOne(entry.page)
        ShowSub(entry, (key ~= entry.key and key) or entry.curSub)
    else
        RefreshPage(entry)
    end
    self.current = entry.key
    if not self.searching then self:LayoutNav() end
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

    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.3)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", win, "TOPLEFT", 10, TOP_Y + 6)
    line:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, TOP_Y + 6)

    local sep = win:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.3)
    sep:SetWidth(1)
    sep:SetPoint("TOPLEFT", win, "TOPLEFT", NAV_W + 10, TOP_Y + 2)
    sep:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", NAV_W + 10, 14)

    -- (v1.63) Buscador arriba del arbol
    local sb = CreateFrame("EditBox", "ForeverHUDConfigSearch", win, "InputBoxTemplate")
    sb:SetWidth(NAV_W - 22)
    sb:SetHeight(20)
    sb:SetPoint("TOPLEFT", win, "TOPLEFT", 20, TOP_Y - 2)
    sb:SetAutoFocus(false)
    sb:SetMaxLetters(40)
    local hint = sb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", sb, "LEFT", 2, 0)
    hint:SetText("Buscar...")
    sb:SetScript("OnTextChanged", function(self)
        local t = self:GetText()
        if t == "" then hint:Show() else hint:Hide() end
        C:Search(t)
    end)
    sb:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    sb:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local list = C:LayoutNav()
        if list[1] then C:Select(list[1].matchSub or list[1].key) end
    end)
    self.search = sb
    self.noResults = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    self.noResults:SetPoint("TOPLEFT", win, "TOPLEFT", 18, NAV_TOP - 4)
    self.noResults:SetWidth(NAV_W - 20)
    self.noResults:SetJustifyH("LEFT")
    self.noResults:SetText("Nada con ese texto")
    self.noResults:Hide()

    -- (v1.63) Secciones del arbol
    self.tabs = {}
    for _, sc in ipairs(SECTIONS) do
        local tb = CreateFrame("Button", nil, win)
        tb:SetWidth(NAV_W - 16)
        tb:SetHeight(20)
        tb:SetHighlightTexture(HILITE, "ADD")
        local sel = tb:CreateTexture(nil, "BACKGROUND")
        sel:SetAllPoints(tb)
        sel:SetTexture(HILITE)
        sel:SetBlendMode("ADD")
        sel:SetVertexColor(1, 0.82, 0, 0.9)
        sel:Hide()
        tb.sel = sel
        local pm = tb:CreateTexture(nil, "ARTWORK")
        pm:SetWidth(14)
        pm:SetHeight(14)
        pm:SetPoint("LEFT", tb, "LEFT", 3, 0)
        tb.pm = pm
        local t = tb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("LEFT", tb, "LEFT", 20, 0)
        t:SetText(sc.name)
        tb.text = t
        tb.key = sc.key
        tb:SetScript("OnClick", function() H:Sound("igMainMenuOptionCheckBoxOn"); C:SelectSection(sc.key) end)
        tb:Hide()
        self.tabs[#self.tabs + 1] = tb
    end

    self.pages, self.byKey = {}, {}
    self:AddPage("home", "Inicio", BuildHome)
    self:AddPage("general", "General", BuildGeneral)
    self:AddPage("bars", "Barras", BuildBars)
    local hasClass = false
    if H.module and H.module.ConfigPages then
        for _, pg in ipairs(H.module:ConfigPages()) do
            self:AddPage(pg.key, pg.title, pg.build, pg.section, pg.short)
            hasClass = true
        end
    end
    if not hasClass then self:AddPage("myclass", "Mi clase", BuildMyClass) end
    H:EachFeature(function(f)
        if f.ConfigPages then
            for _, pg in ipairs(f:ConfigPages()) do self:AddPage(pg.key, pg.title, pg.build, pg.section, pg.short) end
        end
    end)
    self:AddPage("profiles", "Perfiles", BuildProfiles)


    local move = CreateFrame("Button", "ForeverHUDConfigMove", win, "UIPanelButtonTemplate")
    move:SetWidth(NAV_W - 16)
    move:SetHeight(24)
    move:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 16)
    move:SetText("Modo mover")
    move:SetScript("OnClick", function()
        H:SetMoveMode(not H.moveMode)
    end)

    self.section = "home"
    self:Select("home")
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
