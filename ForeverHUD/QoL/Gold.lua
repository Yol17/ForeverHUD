-- ForeverHUD - QoL\Gold.lua
-- Contador de oro y farmeo por sesion: oro ganado y gastado (por fuente:
-- botin, vendedor, subasta, correo...), neto, oro por hora y objetos
-- looteados con su valor en el vendedor. Ventanita movible; al pasar el
-- mouse, el detalle y el oro de todos tus personajes.
-- La sesion sigue si volves a entrar en poco tiempo (/reload, desconexion).

local H = ForeverHUD
local F = {}
H:RegisterFeature("gold", F)

local floor, min, max, format = math.floor, math.min, math.max, string.format
local GetTime, time = GetTime, time

H.defaults.pos.gold = { "TOPRIGHT", "TOPRIGHT", -20, -230 }
H.defaults.gold = {
    enabled = true,     -- registra el oro y el botin
    shown = false,      -- ventana visible
    locked = false,
    scale = 1,
    resumeMin = 15,     -- si volves antes de X minutos, sigue la misma sesion
    minQuality = 0,     -- objetos que cuenta: 0 = todos, 1 = blancos o mejores...
}

local function DB() return H.db.gold end
local Money = H.Money

-- De donde vino (o a donde fue) el oro, segun la ventana abierta
local SOURCES = {
    loot     = { gain = "Botín y misiones", spend = "Otros gastos" },
    merchant = { gain = "Vendedor",         spend = "Vendedor y reparaciones" },
    auction  = { gain = "Subasta",          spend = "Subasta" },
    mail     = { gain = "Correo",           spend = "Correo" },
    trade    = { gain = "Comercio",         spend = "Comercio" },
    gbank    = { gain = "Banco de la hermandad", spend = "Banco de la hermandad" },
    taxi     = { gain = "Vuelos",           spend = "Vuelos" },
    trainer  = { gain = "Entrenador",       spend = "Entrenador" },
}
local ORDER = { "loot", "merchant", "auction", "mail", "trade", "gbank", "taxi", "trainer" }
local OPEN = {
    MERCHANT_SHOW = "merchant", AUCTION_HOUSE_SHOW = "auction", MAIL_SHOW = "mail",
    TRADE_SHOW = "trade", GUILDBANKFRAME_OPENED = "gbank", TAXIMAP_OPENED = "taxi",
    TRAINER_SHOW = "trainer",
}
local CLOSE = {
    MERCHANT_CLOSED = "merchant", AUCTION_HOUSE_CLOSED = "auction", MAIL_CLOSED = "mail",
    TRADE_CLOSED = "trade", GUILDBANKFRAME_CLOSED = "gbank", TAXIMAP_CLOSED = "taxi",
    TRAINER_CLOSED = "trainer",
}
local GRACE = 1.5 -- el oro de un comercio o un vuelo llega justo despues de cerrar

local QUALITY = {
    { text = "Todos", value = 0 },
    { text = "Blancos o mejores", value = 1 },
    { text = "Verdes o mejores", value = 2 },
    { text = "Azules o mejores", value = 3 },
}

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
-- S = { start, dur, last, gained, spent, gain = { [fuente] = c }, spend = {...},
--       items = { [id] = { n, q, v, link } }, itemCount, itemValue }
local data, S
local onlineStart, lastMoney
local ctx, ctxUntil = nil, 0
local dirty = true

local function NewSession()
    return { start = time(), dur = 0, last = time(), gained = 0, spent = 0,
        gain = {}, spend = {}, items = {}, itemCount = 0, itemValue = 0 }
end

local function Dur()
    return (S.dur or 0) + max(0, time() - onlineStart)
end

local function Save()
    S.dur = Dur()
    onlineStart = time()
    S.last = time()
end

local function LoadData()
    ForeverHUDGoldDB = ForeverHUDGoldDB or {}
    data = ForeverHUDGoldDB
    local s = data.session
    if type(s) ~= "table" or not s.last or time() - s.last > DB().resumeMin * 60 then
        data.session = NewSession()
    end
    S = data.session
    S.gain, S.spend, S.items = S.gain or {}, S.spend or {}, S.items or {}
    onlineStart = time()
end

function F:Reset(silent)
    data.session = NewSession()
    S = data.session
    onlineStart = time()
    dirty = true
    self:Draw()
    if not silent then H:Print("contador de oro reiniciado: empieza una sesión nueva.") end
end

-- Oro de cada personaje (en la cuenta), para el total
local function Chars()
    ForeverHUDGlobal = ForeverHUDGlobal or {}
    ForeverHUDGlobal.gold = ForeverHUDGlobal.gold or {}
    return ForeverHUDGlobal.gold
end

local function StoreChar(m)
    local _, class = UnitClass("player")
    Chars()[H:CharKey()] = { money = m, class = class, realm = GetRealmName() }
end

local function OnMoney()
    local m = GetMoney()
    local d = m - (lastMoney or m)
    lastMoney = m
    StoreChar(m)
    if d == 0 or not DB().enabled then return end
    local src = (ctx and GetTime() < ctxUntil) and ctx or "loot"
    if d > 0 then
        S.gained = S.gained + d
        S.gain[src] = (S.gain[src] or 0) + d
    else
        S.spent = S.spent - d
        S.spend[src] = (S.spend[src] or 0) - d
    end
    dirty = true
end

-- "Recibes botin: %s." -> patron de Lua (sirve en cualquier idioma del cliente)
local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    fmt = fmt:gsub("%%%d%$", "%%")
    fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    fmt = fmt:gsub("%%s", "(.+)")
    fmt = fmt:gsub("%%d", "(%%d+)")
    return "^" .. fmt .. "$"
end
local PAT_MULTI = Pattern(LOOT_ITEM_SELF_MULTIPLE)
local PAT_ONE = Pattern(LOOT_ITEM_SELF)

local function OnLoot(msg)
    if not DB().enabled or type(msg) ~= "string" then return end
    local link, n
    if PAT_MULTI then link, n = msg:match(PAT_MULTI) end
    if not link and PAT_ONE then link = msg:match(PAT_ONE); n = 1 end
    if not link then return end
    n = tonumber(n) or 1
    local id = tonumber(link:match("item:(%d+)"))
    if not id then return end
    local _, ilink, q, _, _, _, _, _, _, _, price = GetItemInfo(link)
    q = q or 1
    if q < DB().minQuality then return end
    local v = (price or 0) * n
    local e = S.items[id]
    if not e then
        e = { n = 0, q = q, v = 0, link = ilink or link }
        S.items[id] = e
    end
    e.n = e.n + n
    e.v = e.v + v
    S.itemCount = S.itemCount + n
    S.itemValue = S.itemValue + v
    dirty = true
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local win, values
local LINES = { "Tiempo", "Ganado", "Gastado", "Neto", "Por hora", "Objetos" }
local W, LINE_H, TOP = 210, 15, 24

local function Clock(sec)
    sec = floor(sec or 0)
    return format("%d:%02d:%02d", floor(sec / 3600), floor(sec / 60) % 60, sec % 60)
end

local function Signed(c)
    if c > 0 then return "|cff40ff40+|r" .. Money(c) end
    if c < 0 then return "|cffff4040-|r" .. Money(-c) end
    return Money(0)
end

function F:PerHour()
    local d = Dur()
    if d < 60 then return nil end
    return (S.gained - S.spent) / d * 3600
end

function F:Draw()
    if not win or not win:IsShown() then return end
    dirty = false
    local net = S.gained - S.spent
    local ph = self:PerHour()
    values[1]:SetText(Clock(Dur()))
    values[2]:SetText(Money(S.gained))
    values[3]:SetText(Money(S.spent))
    values[4]:SetText(Signed(net))
    values[5]:SetText(ph and Signed(ph) or "|cff888888(en un minuto)|r")
    values[6]:SetText(S.itemCount .. "  |cff999999(" .. Money(S.itemValue) .. ")|r")
end

local function ClassHex(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not c then return "|cffffffff" end
    return format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

function F:Tooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText("|cffe6c34cOro de la sesión|r")
    local any = false
    for _, k in ipairs(ORDER) do
        local g, s = S.gain[k], S.spend[k]
        if g and g > 0 then
            if not any then GameTooltip:AddLine(" "); any = true end
            GameTooltip:AddDoubleLine(SOURCES[k].gain, "|cff40ff40+|r" .. Money(g), 0.85, 0.85, 0.85, 1, 1, 1)
        end
        if s and s > 0 then
            if not any then GameTooltip:AddLine(" "); any = true end
            GameTooltip:AddDoubleLine(SOURCES[k].spend, "|cffff4040-|r" .. Money(s), 0.85, 0.85, 0.85, 1, 1, 1)
        end
    end

    -- Lo mas valioso que looteaste
    local list = {}
    for _, e in pairs(S.items) do list[#list + 1] = e end
    if #list > 0 then
        table.sort(list, function(a, b)
            if a.v ~= b.v then return a.v > b.v end
            return a.n > b.n
        end)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Objetos looteados", 1, 0.82, 0)
        for i = 1, min(8, #list) do
            local e = list[i]
            GameTooltip:AddDoubleLine(e.link .. (e.n > 1 and (" x" .. e.n) or ""),
                e.v > 0 and Money(e.v) or "|cff888888-|r", 1, 1, 1, 1, 1, 1)
        end
        if #list > 8 then GameTooltip:AddLine(format("y %d más", #list - 8), 0.6, 0.6, 0.6) end
    end

    -- Oro de tus personajes de este reino
    local realm, chars, total = GetRealmName(), {}, 0
    for key, c in pairs(Chars()) do
        if type(c) == "table" and c.money and (c.realm == realm or not c.realm) then
            chars[#chars + 1] = { key = key, money = c.money, class = c.class }
            total = total + c.money
        end
    end
    if #chars > 1 then
        table.sort(chars, function(a, b) return a.money > b.money end)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Tus personajes en " .. realm, 1, 0.82, 0)
        for _, c in ipairs(chars) do
            local name = c.key:match("^(.-) %- ") or c.key
            GameTooltip:AddDoubleLine(ClassHex(c.class) .. name .. "|r", Money(c.money), 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddDoubleLine("Total", Money(total), 1, 0.82, 0, 1, 1, 1)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Arrastrar: mover. Clic derecho: empezar una sesión nueva.", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

local function BuildWindow()
    win = H:Panel(UIParent, W, TOP + #LINES * LINE_H + 10, 12)
    win:SetFrameStrata("MEDIUM")
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self)
        if DB().locked or H.moveMode then return end
        self:StartMoving()
        self.moving = true
        GameTooltip:Hide()
    end)
    win:SetScript("OnDragStop", function(self)
        if not self.moving then return end
        self.moving = nil
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)
        H:SaveMoverPosition("gold")
    end)
    win:SetScript("OnMouseUp", function(_, btn)
        if btn == "RightButton" and not H.moveMode and H.Config then
            H.Config:Confirm("¿Empezar una sesión nueva del contador de oro?", function() F:Reset() end)
        end
    end)
    win:SetScript("OnEnter", function(self) F:Tooltip(self) end)
    win:SetScript("OnLeave", function() GameTooltip:Hide() end)
    win:SetScript("OnShow", function() F:Draw() end)

    local title = win:CreateFontString(nil, "OVERLAY")
    title:SetFont(H.FONT, 11, "OUTLINE")
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 9, -8)
    title:SetText("|cffe6c34cOro de la sesión|r")

    values = {}
    for i, label in ipairs(LINES) do
        local y = -TOP - (i - 1) * LINE_H
        local l = win:CreateFontString(nil, "OVERLAY")
        l:SetFont(H.FONT, 10, "OUTLINE")
        l:SetTextColor(0.7, 0.7, 0.7)
        l:SetPoint("TOPLEFT", win, "TOPLEFT", 10, y)
        l:SetText(label)
        local v = win:CreateFontString(nil, "OVERLAY")
        v:SetFont(H.FONT, 10, "OUTLINE")
        v:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, y)
        v:SetJustifyH("RIGHT")
        values[i] = v
    end

    H:RegisterMover("gold", "Contador de oro", win,
        function() return DB().enabled and DB().shown end)
    win:Hide()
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

function F:PrintSummary()
    local ph = self:PerHour()
    H:Print(format("sesión de %s: ganado %s, gastado %s, neto %s, por hora %s, %d objetos (%s en el vendedor).",
        Clock(Dur()), Money(S.gained), Money(S.spent), Signed(S.gained - S.spent),
        ph and Signed(ph) or "-", S.itemCount, Money(S.itemValue)))
end

---------------------------------------------------------------------------
-- Construccion y eventos
---------------------------------------------------------------------------
function F:Create()
    LoadData()
    lastMoney = GetMoney()
    StoreChar(lastMoney)
    BuildWindow()

    local ev = CreateFrame("Frame")
    for e in pairs(OPEN) do ev:RegisterEvent(e) end
    for e in pairs(CLOSE) do ev:RegisterEvent(e) end
    ev:RegisterEvent("PLAYER_MONEY")
    ev:RegisterEvent("CHAT_MSG_LOOT")
    ev:RegisterEvent("PLAYER_LOGOUT")
    ev:SetScript("OnEvent", function(_, event, arg1)
        if event == "PLAYER_MONEY" then
            OnMoney()
        elseif event == "CHAT_MSG_LOOT" then
            OnLoot(arg1)
        elseif OPEN[event] then
            ctx, ctxUntil = OPEN[event], math.huge
        elseif CLOSE[event] then
            if ctx == CLOSE[event] then ctxUntil = GetTime() + GRACE end
        elseif event == "PLAYER_LOGOUT" then
            Save()
        end
    end)

    local acc, accSave = 0, 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        accSave = accSave + elapsed
        if accSave >= 30 then
            accSave = 0
            S.last = time() -- si el juego se cierra de golpe, la sesion igual se puede seguir
        end
        if acc >= 1 then
            acc = 0
            if win:IsShown() then F:Draw() end
        end
    end)

    local function Cmd(arg)
        if arg == "reset" or arg == "reiniciar" then F:Reset()
        elseif arg == "info" or arg == "chat" then F:PrintSummary()
        else F:Toggle() end
    end
    H.commands["oro"] = Cmd
    H.commands["gold"] = Cmd
    H.commandHelp[#H.commandHelp + 1] = "  /fhud oro            - mostrar u ocultar el contador de oro (oro info: resumen, oro reset: sesión nueva)"
end

function F:Refresh()
    if not win then return end
    local db = DB()
    win:SetScale(db.scale)
    H:ApplyMoverPosition("gold")
    if db.enabled and db.shown then win:Show() else win:Hide() end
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
    C:Header(p, 0, y, "Contador de oro y farmeo")
    y = y - 24
    C:Check(p, 0, y, "Activar", function() return db().enabled end,
        function(v) db().enabled = v; Apply() end, "Apagado no registra nada y oculta la ventana.")
    C:Check(p, 110, y, "Mostrar la ventana", function() return db().shown end,
        function(v) db().shown = v; Apply() end,
        "Oculta sigue contando. También: /fhud oro o Ctrl+clic en el botón del minimapa.")
    y = y - 26
    C:Check(p, 0, y, "Bloquear la ventana (no se arrastra)",
        function() return db().locked end, function(v) db().locked = v end,
        "Igual se puede mover con el modo mover.")
    y = y - 32
    C:Slider(p, 0, y, "Escala", 0.6, 1.6, 0.05,
        function() return db().scale end, function(v) db().scale = v; Apply() end,
        function(v) return floor(v * 100 + 0.5) .. "%" end, 130)
    C:Slider(p, 155, y, "Seguir la sesión si volvés antes de", 0, 60, 5,
        function() return db().resumeMin end, function(v) db().resumeMin = v end,
        function(v) return floor(v + 0.5) .. " min" end, 200,
        "Con /reload o si se corta el juego, la sesión sigue si volvés a entrar antes de estos minutos. En 0, cada entrada es una sesión nueva.")
    y = y - 54
    C:Dropdown(p, 0, y, "Objetos que cuenta", 160, QUALITY,
        function() return db().minQuality end, function(v) db().minQuality = v end)
    y = y - 52

    C:Header(p, 0, y, "Sesión")
    y = y - 28
    C:Button(p, 0, y, 130, "Mostrar / ocultar", function() F:Toggle() end)
    C:Button(p, 140, y, 130, "Resumen", function() F:PrintSummary() end,
        "Muestra en el chat (solo a vos) lo ganado, gastado, por hora y los objetos.")
    C:Button(p, 280, y, 130, "Sesión nueva", function()
        C:Confirm("¿Empezar una sesión nueva del contador de oro?", function() F:Reset() end)
    end, "Pone todo en cero, por ejemplo antes de salir a farmear. También: /fhud oro reset.")
    y = y - 36
    C:Text(p, 0, y,
        "|cff999999El oro se separa según la ventana que tenías abierta: vendedor (ventas y reparaciones), " ..
        "subasta, correo, comercio, banco de la hermandad, vuelos y entrenador; lo demás cuenta como botín y misiones. " ..
        "Los objetos son los que te llegan como botín, con su precio en el vendedor. " ..
        "Pasá el mouse por la ventana para ver el detalle, lo más valioso que looteaste y el oro de todos tus personajes.|r")
end

function F:ConfigPages()
    return { { key = "gold", title = "Oro", build = function(C, p) F:BuildPage(C, p) end } }
end
