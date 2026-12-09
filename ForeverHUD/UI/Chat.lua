-- ForeverHUD - UI\Chat.lua
-- Chat con el estilo de ForeverHUD (etapa 9, paso 9.4):
--   - borde dorado fino, pestañas sin arte (la elegida en dorado) y caja de
--     texto con el mismo estilo;
--   - sin los botones de flechas al costado (se sube y baja con la rueda;
--     Mayús+rueda va al principio o al final);
--   - canales abreviados: [2] Comercio, [H] Hermandad, [G] Grupo, [B] Banda...;
--   - nombres del color de la clase;
--   - links de páginas web clickeables para copiarlos;
--   - copiar el chat (botón chico arriba a la derecha o /fhud copiar).

local H = ForeverHUD
local S = H.Skin
local F = {}
H:RegisterFeature("chat", F)

local floor, format, gsub, find, lower, max, ipairs = math.floor, string.format, string.gsub, string.find, string.lower, math.max, ipairs

H.defaults.chat = {
    enabled = true,     -- los plus (canales, colores, links, copiar)
    style = false,      -- borde dorado y pestañas sin arte (apagado: el chat de Blizzard)
    shortChannels = true,
    classColors = true,
    urls = true,
    hideButtons = false,
    sticky = true,
    copy = true,
}

local function DB() return H.db.chat end

local N = NUM_CHAT_WINDOWS or 10
local history = {}      -- [ChatFrame] = { líneas }
local HISTORY_MAX = 300
local applied = false

---------------------------------------------------------------------------
-- Canales abreviados
---------------------------------------------------------------------------
local TOKENS = {
    guild = "H", officer = "O", party = "G", raid = "B", battleground = "CB", raid_warning = "AB",
    party_leader = "LG", raid_leader = "LB", battleground_leader = "LCB",
}

local function ShortChannel(link, name)
    local key = lower(link)
    local num = name:match("^(%d+)")
    if num then return "|Hchannel:" .. link .. "|h[" .. num .. "]|h" end
    local tok = TOKENS[key] or TOKENS[(key:gsub("^channel:", ""))]
    if tok then
        if find(name, "íder", 1, true) or find(lower(name), "leader", 1, true) then
            if tok == "G" then tok = "LG" elseif tok == "B" then tok = "LB" elseif tok == "CB" then tok = "LCB" end
        end
        return "|Hchannel:" .. link .. "|h[" .. tok .. "]|h"
    end
end

local function Shorten(msg)
    if type(msg) ~= "string" or not DB().shortChannels then return msg end
    return (gsub(msg, "|Hchannel:(.-)|h%[(.-)%]|h", function(link, name)
        return ShortChannel(link, name)
    end))
end

---------------------------------------------------------------------------
-- Links web
---------------------------------------------------------------------------
local URL_LINK = "|cff69c8ff|Hurl:%1|h[%1]|h|r"
local URL_PATTERNS = {
    "(https?://[%w_%-%./%%%?=&#:+~]+)",
    "(www%.[%w_%-]+%.[%w_%-%./%%%?=&#:+~]+)",
    "([%w_%-]+%.com/?[%w_%-%./%%%?=&#:+~]*)",
    "([%w_%-]+%.net/?[%w_%-%./%%%?=&#:+~]*)",
    "([%w_%-]+%.org/?[%w_%-%./%%%?=&#:+~]*)",
    "([%w_%-]+%.gg/?[%w_%-%./%%%?=&#:+~]*)",
    "([%w_%-]+%.com%.ar/?[%w_%-%./%%%?=&#:+~]*)",
}

local function LinkURLs(msg)
    if type(msg) ~= "string" or find(msg, "|Hurl:", 1, true) then return msg end
    for _, p in ipairs(URL_PATTERNS) do
        local new, n = gsub(msg, p, URL_LINK)
        if n > 0 then return new end
    end
    return msg
end

local URL_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_GUILD",
    "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_RAID_WARNING", "CHAT_MSG_BATTLEGROUND", "CHAT_MSG_BATTLEGROUND_LEADER", "CHAT_MSG_CHANNEL",
    "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_SYSTEM" }

local function URLFilter(_, _, msg, ...)
    if not DB().urls or type(msg) ~= "string" then return false end
    local new = LinkURLs(msg)
    if new ~= msg then return false, new, ... end
    return false
end

local pendingURL
local function ShowURL(url)
    pendingURL = url
    if not StaticPopupDialogs["FOREVERHUD_URL"] then
        StaticPopupDialogs["FOREVERHUD_URL"] = {
            text = "Copiá el link con Ctrl+C:",
            button1 = CLOSE or "Cerrar",
            hasEditBox = 1,
            hasWideEditBox = 1,
            timeout = 0,
            whileDead = 1,
            hideOnEscape = 1,
            OnShow = function(self)
                local eb = _G[self:GetName() .. "WideEditBox"] or _G[self:GetName() .. "EditBox"]
                if eb then
                    eb:SetText(pendingURL or "")
                    eb:SetFocus()
                    eb:HighlightText()
                end
            end,
            EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
            EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
        }
    end
    StaticPopup_Show("FOREVERHUD_URL")
end

---------------------------------------------------------------------------
-- Copiar el chat
---------------------------------------------------------------------------
local copyWin, copyBox
local function Clean(t)
    t = gsub(t, "|c%x%x%x%x%x%x%x%x", "")
    t = gsub(t, "|r", "")
    t = gsub(t, "|H.-|h(.-)|h", "%1")
    t = gsub(t, "|T.-|t", "")
    return t
end

local function OpenCopy(cf)
    cf = cf or SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME
    local lines = history[cf] or {}
    if not copyWin then
        copyWin = H:Panel(UIParent, 560, 320, 14)
        copyWin:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
        copyWin:SetFrameStrata("DIALOG")
        copyWin:EnableMouse(true)
        copyWin:SetMovable(true)
        copyWin:RegisterForDrag("LeftButton")
        copyWin:SetScript("OnDragStart", copyWin.StartMoving)
        copyWin:SetScript("OnDragStop", copyWin.StopMovingOrSizing)
        local title = copyWin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", copyWin, "TOPLEFT", 12, -10)
        title:SetText("Copiar el chat  |cff999999(Ctrl+A y Ctrl+C)|r")
        local close = CreateFrame("Button", nil, copyWin, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", copyWin, "TOPRIGHT", 2, 2)
        if S then S:Close(close) end
        local sf = CreateFrame("ScrollFrame", "ForeverHUDChatCopyScroll", copyWin, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", copyWin, "TOPLEFT", 12, -30)
        sf:SetPoint("BOTTOMRIGHT", copyWin, "BOTTOMRIGHT", -32, 12)
        copyBox = CreateFrame("EditBox", nil, sf)
        copyBox:SetMultiLine(true)
        copyBox:SetAutoFocus(false)
        copyBox:SetFontObject(ChatFontNormal)
        copyBox:SetWidth(510)
        copyBox:SetScript("OnEscapePressed", function() copyWin:Hide() end)
        sf:SetScrollChild(copyBox)
        if S then S:Auto(copyWin) end
        _G["ForeverHUDChatCopy"] = copyWin
        tinsert(UISpecialFrames, "ForeverHUDChatCopy")
    end
    local out = {}
    for i, l in ipairs(lines) do out[i] = Clean(l) end
    copyBox:SetText(table.concat(out, "\n"))
    copyWin:Show()
    copyBox:SetFocus()
    copyBox:HighlightText()
end

---------------------------------------------------------------------------
-- Estilo de cada ventana de chat
---------------------------------------------------------------------------
local function Kill(n) local t = _G[n]; if t and t.SetAlpha then t:SetAlpha(0) end end

local function HideFrame(f)
    if not f then return end
    f:Hide()
    f:SetScript("OnShow", function(self) if DB().hideButtons then self:Hide() end end)
end

local function TabColors()
    for i = 1, N do
        local tab = _G["ChatFrame" .. i .. "Tab"]
        local cf = _G["ChatFrame" .. i]
        if tab and cf then
            local fs = tab:GetFontString() or _G["ChatFrame" .. i .. "TabText"]
            if fs then
                if cf == SELECTED_CHAT_FRAME or (cf:IsShown() and not cf.isDocked) then fs:SetTextColor(1, 0.82, 0.3)
                else fs:SetTextColor(0.75, 0.75, 0.75) end
            end
        end
    end
end

local function SkinFrame(i)
    local cf = _G["ChatFrame" .. i]
    if not cf or cf.fhudChat then return end
    cf.fhudChat = true
    local n = "ChatFrame" .. i
    local styled = DB().style

    -- Borde fino (el fondo sigue siendo el de Blizzard, con su transparencia)
    if styled then
    local p = CreateFrame("Frame", nil, cf)
    p:SetPoint("TOPLEFT", cf, "TOPLEFT", -5, 5)
    p:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 5, -6)
    p:SetFrameLevel(max(0, cf:GetFrameLevel() - 1))
    p:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 10, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    local c = H.GOLD
    p:SetBackdropBorderColor(c[1], c[2], c[3], 0.7)
    cf.fhudBorder = p

    -- Pestaña
    for _, part in ipairs({ "Left", "Middle", "Right", "SelectedLeft", "SelectedMiddle", "SelectedRight",
        "HighlightLeft", "HighlightMiddle", "HighlightRight" }) do
        Kill(n .. "Tab" .. part)
    end
    local tab = _G[n .. "Tab"]
    if tab then
        local fs = tab:GetFontString() or _G[n .. "TabText"]
        if fs then fs:SetFont(H.FONT, 11, "OUTLINE"); fs:SetShadowOffset(0, 0) end
    end

    -- Caja de texto
    local eb = _G[n .. "EditBox"]
    if eb then
        for _, part in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do Kill(n .. "EditBox" .. part) end
        if not eb.fhudPanel then
            local e = CreateFrame("Frame", nil, eb)
            e:SetPoint("TOPLEFT", eb, "TOPLEFT", 4, -4)
            e:SetPoint("BOTTOMRIGHT", eb, "BOTTOMRIGHT", -4, 4)
            e:SetFrameLevel(max(0, eb:GetFrameLevel() - 1))
            S.Backdrop(e, 10, 0.85)
            eb.fhudPanel = e
        end
    end
    end -- styled

    -- Rueda: subir y bajar (Mayús: al principio / al final)
    cf:EnableMouseWheel(true)
    cf:SetScript("OnMouseWheel", function(self, d)
        if d > 0 then
            if IsShiftKeyDown() then self:ScrollToTop() else self:ScrollUp() end
        else
            if IsShiftKeyDown() then self:ScrollToBottom() else self:ScrollDown() end
        end
    end)

    if DB().hideButtons then
        HideFrame(_G[n .. "ButtonFrame"])
        for _, b in ipairs({ "UpButton", "DownButton", "BottomButton" }) do HideFrame(_G[n .. b]) end
    end

    -- Mensajes: canales cortos y copia (el registro de combate queda como está)
    if i ~= 2 then
        local orig = cf.AddMessage
        cf.AddMessage = function(self, msg, ...)
            if DB().enabled then msg = Shorten(msg) end
            if type(msg) == "string" then
                local h = history[self]
                if not h then h = {}; history[self] = h end
                h[#h + 1] = msg
                if #h > HISTORY_MAX then table.remove(h, 1) end
            end
            return orig(self, msg, ...)
        end
    end
end

local CLASS_GROUPS = { "SAY", "EMOTE", "YELL", "WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
    "BATTLEGROUND", "BATTLEGROUND_LEADER", "GUILD", "OFFICER", "ACHIEVEMENT", "GUILD_ACHIEVEMENT",
    "CHANNEL1", "CHANNEL2", "CHANNEL3", "CHANNEL4", "CHANNEL5", "CHANNEL6", "CHANNEL7", "CHANNEL8", "CHANNEL9", "CHANNEL10" }

local function ApplyClassColors()
    if not DB().classColors or not ToggleChatColorNamesByClassGroup then return end
    for _, g in ipairs(CLASS_GROUPS) do pcall(ToggleChatColorNamesByClassGroup, true, g) end
end

local function ApplySticky()
    if not DB().sticky or not ChatTypeInfo then return end
    for _, t in ipairs({ "CHANNEL", "OFFICER", "WHISPER", "RAID_WARNING" }) do
        if ChatTypeInfo[t] then ChatTypeInfo[t].sticky = 1 end
    end
end

local copyBtn
local function MakeCopyButton()
    if copyBtn or not ChatFrame1 then return end
    copyBtn = CreateFrame("Button", nil, UIParent)
    copyBtn:SetWidth(18)
    copyBtn:SetHeight(18)
    copyBtn:SetPoint("BOTTOMRIGHT", ChatFrame1, "TOPRIGHT", 4, 6)
    copyBtn:SetFrameStrata("MEDIUM")
    S.Backdrop(copyBtn, 8, 0.85)
    local t = copyBtn:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 10, "OUTLINE")
    t:SetPoint("CENTER", 0, 0)
    t:SetText("C")
    t:SetTextColor(1, 0.82, 0.3)
    copyBtn:SetAlpha(0.35)
    copyBtn:SetScript("OnEnter", function(self)
        self:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Copiar el chat", 1, 0.82, 0.3)
        GameTooltip:AddLine("Abre una ventana con los últimos mensajes de la pestaña elegida.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    copyBtn:SetScript("OnLeave", function(self) self:SetAlpha(0.35); GameTooltip:Hide() end)
    copyBtn:SetScript("OnClick", function() OpenCopy() end)
end

local styledAtStart
local function Apply()
    if applied then return end
    applied = true
    styledAtStart = DB().style and true or false
    for i = 1, N do SkinFrame(i) end
    if DB().hideButtons then
        HideFrame(ChatFrameMenuButton)
        HideFrame(FriendsMicroButton)
    end
    ApplyClassColors()
    ApplySticky()
    if DB().copy then MakeCopyButton() end
    for _, e in ipairs(URL_EVENTS) do ChatFrame_AddMessageEventFilter(e, URLFilter) end
    local orig = SetItemRef
    SetItemRef = function(link, text, button, chatFrame)
        if type(link) == "string" and link:sub(1, 4) == "url:" then
            ShowURL(link:sub(5))
            return
        end
        return orig(link, text, button, chatFrame)
    end
    if DB().style then
        for _, fn in ipairs({ "FCF_Tab_OnClick", "FCFDock_SelectWindow", "FCF_SelectDockFrame" }) do
            if _G[fn] then hooksecurefunc(fn, TabColors) end
        end
    end
    -- Ventanas nuevas o temporales (susurros en ventana aparte)
    if FCF_OpenTemporaryWindow then
        hooksecurefunc("FCF_OpenTemporaryWindow", function() for i = 1, (NUM_CHAT_WINDOWS or 10) + 10 do SkinFrame(i) end end)
    end
    if DB().style then TabColors() end
end

function F:Create()
    if DB().enabled then Apply() end
    H.commands["copiar"] = function() OpenCopy() end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud copiar         - copiar el chat de la pestaña elegida"
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function()
        if applied then
            if DB().style then TabColors() end
            ApplyClassColors()
        end
    end)
end

function F:Refresh()
    if DB().enabled then Apply() elseif applied then H:Print("el chat vuelve al de Blizzard con /reload.") end
    if applied and (DB().style and true or false) ~= styledAtStart then
        H:Print("el cambio de aspecto del chat se ve con /reload.")
        styledAtStart = DB().style and true or false
    end
    if applied then
        ApplyClassColors()
        ApplySticky()
        if DB().copy then MakeCopyButton(); if copyBtn then copyBtn:Show() end elseif copyBtn then copyBtn:Hide() end
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "chat", title = "Chat", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Chat")
        y = y - 24
        C:Check(p, 0, y, "Plus de ForeverHUD en el chat", function() return db().enabled end, Set("enabled"),
            "Las opciones de abajo, sin cambiar el aspecto del chat. Apagado, todo vuelve con /reload.")
        y = y - 26
        C:Check(p, 20, y, "Estilo dorado (borde, pestañas y caja de texto)", function() return db().style end, Set("style"),
            "Apagado: el arte de Blizzard de siempre. Se ve con /reload.")
        y = y - 26
        C:Check(p, 20, y, "Canales abreviados ([2], [H], [G], [B]...)", function() return db().shortChannels end,
            Set("shortChannels"), "[2] Comercio, [H] Hermandad, [O] Oficiales, [G] Grupo, [LG] Líder del grupo, " ..
            "[B] Banda, [LB] Líder de banda, [AB] Aviso de banda, [CB] Campo de batalla.")
        y = y - 26
        C:Check(p, 20, y, "Nombres del color de la clase", function() return db().classColors end, Set("classColors"),
            "Prende la opción del juego \"Mostrar colores de clase\" en todos los canales.")
        y = y - 26
        C:Check(p, 20, y, "Links de páginas web para copiar", function() return db().urls end, Set("urls"),
            "Las direcciones (www..., https://...) se ven en celeste: un clic abre una caja para copiarlas.")
        y = y - 26
        C:Check(p, 20, y, "Sin botones de flechas al costado", function() return db().hideButtons end, function(v)
            db().hideButtons = v
            H:Print("los botones del chat cambian con /reload.")
        end, "Se sube y baja con la rueda; Mayús+rueda va al principio o al final. También oculta el botón de " ..
            "emociones y el de amigos de al lado del chat. Se aplica con /reload.")
        y = y - 26
        C:Check(p, 20, y, "Recordar el canal (al escribir de nuevo sigue en el mismo)", function() return db().sticky end,
            Set("sticky"), "Canales numerados, oficiales, susurros y aviso de banda.")
        y = y - 26
        C:Check(p, 20, y, "Botón para copiar el chat (arriba a la derecha)", function() return db().copy end, Set("copy"),
            "También con /fhud copiar.")
    end } }
end
