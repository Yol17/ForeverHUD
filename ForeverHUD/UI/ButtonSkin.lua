-- ForeverHUD - UI\ButtonSkin.lua
-- Botones de acción con el estilo de ForeverHUD (etapa 9, paso 9.2):
--   - ícono recortado y borde dorado en todas las barras (principal, las 4
--     de abajo y costados, posturas, mascota y bolsas);
--   - ícono en rojo si estás fuera de rango, azul si no te alcanza el recurso,
--     gris si no se puede usar;
--   - atajos cortos (S1 = Mayús+1, C2 = Ctrl+2, A3 = Alt+3, M3 = botón del medio, RU/RD = rueda);
--   - números de cooldown sobre los botones (y en las bolsas y objetos).
-- Son los botones de Blizzard: atajos, macros y cambio de página siguen igual.

local H = ForeverHUD
local F = {}
H:RegisterFeature("buttons", F)

local floor, format, max, ipairs, pairs, GetTime = math.floor, string.format, math.max, ipairs, pairs, GetTime

H.defaults.buttons = {
    enabled = true,    -- los plus (rango, atajos, cooldown)
    style = false,     -- borde dorado e ícono recortado (apagado: aspecto de Blizzard)
    range = true,
    hotkeys = true,
    cdText = true,
    cdSize = 14,
    macroNames = true,
}

local function DB() return H.db.buttons end

local BARS = {
    { "ActionButton%d", 12, "ACTIONBUTTON%d" },
    { "BonusActionButton%d", 12, "ACTIONBUTTON%d" },
    { "MultiBarBottomLeftButton%d", 12, "MULTIACTIONBAR1BUTTON%d" },
    { "MultiBarBottomRightButton%d", 12, "MULTIACTIONBAR2BUTTON%d" },
    { "MultiBarRightButton%d", 12, "MULTIACTIONBAR3BUTTON%d" },
    { "MultiBarLeftButton%d", 12, "MULTIACTIONBAR4BUTTON%d" },
    { "ShapeshiftButton%d", 10, "SHAPESHIFTBUTTON%d" },
    { "PetActionButton%d", 10, "BONUSACTIONBUTTON%d" },
    { "PossessButton%d", 2 },
}
local actionButtons = {}   -- los que tienen .action (para rango y uso)
local all = {}
local bindingOf = {}

---------------------------------------------------------------------------
-- Estilo de un botón
---------------------------------------------------------------------------
local function Kill(t) if t and t.SetAlpha then t:SetAlpha(0) end end

local function Skin(b, n)
    if b.fhudBtn then return end
    b.fhudBtn = true
    local icon = _G[n .. "Icon"] or _G[n .. "IconTexture"]
    if not DB().style then
        -- Aspecto de Blizzard: solo se anota el botón para los plus
        all[#all + 1] = { b = b, n = n, icon = icon }
        return
    end
    if icon then
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
        -- En 3.3.5 CreateTexture no acepta subnivel: el fondo oscuro, creado
        -- después, se dibujaba encima del ícono y lo oscurecía
        if icon.GetDrawLayer and icon:GetDrawLayer() == "BACKGROUND" then icon:SetDrawLayer("BORDER") end
    end
    Kill(_G[n .. "NormalTexture"])
    Kill(_G[n .. "NormalTexture2"])
    Kill(b.GetNormalTexture and b:GetNormalTexture())
    Kill(_G[n .. "FloatingBG"])
    local function Flat(t, r, g, bl, a)
        if not t then return end
        t:SetTexture(H.FLAT)
        t:SetVertexColor(r, g, bl, a)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
        t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    end
    Flat(b.GetPushedTexture and b:GetPushedTexture(), 1, 1, 1, 0.22)
    Flat(b.GetHighlightTexture and b:GetHighlightTexture(), 1, 1, 1, 0.15)
    if b.GetCheckedTexture then Flat(b:GetCheckedTexture(), 1, 0.85, 0.3, 0.3) end
    -- Fondo oscuro (se ve en los huecos vacios) y borde dorado ENCIMA del icono:
    -- un marco por debajo del boton queda tapado por las barras de Blizzard.
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(H.FLAT)
    bg:SetVertexColor(0.04, 0.04, 0.06, 0.85)
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    local p = CreateFrame("Frame", nil, b)
    p:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
    p:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
    p:SetFrameLevel(b:GetFrameLevel() + 1)
    p:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    local c = H.GOLD
    p:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    p:EnableMouse(false)
    b.fhudBorder = p
    -- textos arriba del borde
    local top = CreateFrame("Frame", nil, b)
    top:SetAllPoints(b)
    top:SetFrameLevel(b:GetFrameLevel() + 2)
    for _, part in ipairs({ "HotKey", "Count", "Name" }) do
        local fs = _G[n .. part]
        if fs and fs.SetParent then pcall(fs.SetParent, fs, top) end
    end
    local hk = _G[n .. "HotKey"]
    if hk then
        hk:ClearAllPoints()
        hk:SetPoint("TOPRIGHT", b, "TOPRIGHT", -1, -2)
        hk:SetFont(H.FONT, 10, "OUTLINE")
    end
    local cnt = _G[n .. "Count"]
    if cnt then cnt:SetFont(H.FONT, 11, "OUTLINE") end
    all[#all + 1] = { b = b, n = n, icon = icon }
end

---------------------------------------------------------------------------
-- Atajos cortos
---------------------------------------------------------------------------
local SHORT = {
    { "SHIFT%-", "S" }, { "CTRL%-", "C" }, { "ALT%-", "A" },
    { "MOUSEWHEELUP", "RU" }, { "MOUSEWHEELDOWN", "RD" },
    { "BUTTON(%d+)", "M%1" }, { "NUMPADPLUS", "N+" }, { "NUMPADMINUS", "N-" }, { "NUMPADMULTIPLY", "N*" },
    { "NUMPADDIVIDE", "N/" }, { "NUMPADDECIMAL", "N." }, { "NUMPAD", "N" }, { "SPACE", "Esp" },
    { "PAGEUP", "RPg" }, { "PAGEDOWN", "AvPg" }, { "INSERT", "Ins" }, { "DELETE", "Supr" }, { "HOME", "Ini" },
    { "END", "Fin" }, { "BACKSPACE", "Ret" }, { "CAPSLOCK", "Bloq" }, { "ESCAPE", "Esc" }, { "TAB", "Tab" },
    { "ENTER", "Ent" },
}

local function ShortKey(key)
    for _, s in ipairs(SHORT) do key = key:gsub(s[1], s[2]) end
    return key
end

local function UpdateHotkey(e)
    if not DB().hotkeys then return end
    local cmd = bindingOf[e.n]
    local hk = _G[e.n .. "HotKey"]
    if not cmd or not hk then return end
    local key = GetBindingKey(cmd)
    if key and key ~= "" then hk:SetText(ShortKey(key)) end
end

---------------------------------------------------------------------------
-- Rango y recurso
---------------------------------------------------------------------------
local function UpdateUsable(e)
    local b, icon = e.b, e.icon
    if not icon or not b.action or not DB().range then return end
    local a = b.action
    if not HasAction(a) then return end
    local usable, noMana = IsUsableAction(a)
    if IsActionInRange(a) == 0 then
        icon:SetVertexColor(0.9, 0.25, 0.25)
    elseif usable then
        icon:SetVertexColor(1, 1, 1)
    elseif noMana then
        icon:SetVertexColor(0.35, 0.45, 1)
    else
        icon:SetVertexColor(0.4, 0.4, 0.4)
    end
end

---------------------------------------------------------------------------
-- Números de cooldown
---------------------------------------------------------------------------
local function CdFormat(s)
    if s >= 3600 then return format("%dh", floor(s / 3600 + 0.5)), 0.8, 0.8, 0.8 end
    if s >= 60 then return format("%dm", floor(s / 60 + 0.5)), 1, 1, 1 end
    if s >= 5 then return format("%d", floor(s + 0.5)), 1, 0.82, 0.3 end
    return format("%.1f", s), 1, 0.3, 0.2
end

local function CdOnUpdate(self, el)
    self.acc = (self.acc or 0) + el
    if self.acc < 0.1 then return end
    self.acc = 0
    local left = self.start + self.duration - GetTime()
    if left <= 0 then self:Hide(); return end
    local t, r, g, b = CdFormat(left)
    self.text:SetText(t)
    self.text:SetTextColor(r, g, b)
end

local function OnCooldown(cd, start, duration, enable)
    if not DB().cdText or not cd then return end
    local parent = cd:GetParent()
    local w = (parent and parent:GetWidth()) or cd:GetWidth() or 0
    local holder = cd.fhudText
    if not start or start == 0 or not duration or duration <= 2 or enable == 0 or w < 18 then
        if holder then holder:Hide() end
        return
    end
    if not holder then
        holder = CreateFrame("Frame", nil, cd)
        holder:SetAllPoints(cd)
        holder:SetFrameLevel(cd:GetFrameLevel() + 2)
        holder.text = holder:CreateFontString(nil, "OVERLAY")
        holder.text:SetPoint("CENTER", holder, "CENTER", 1, 0)
        holder:SetScript("OnUpdate", CdOnUpdate)
        cd.fhudText = holder
    end
    holder.text:SetFont(H.FONT, max(8, floor(DB().cdSize * w / 36 + 0.5)), "OUTLINE")
    holder.start, holder.duration, holder.acc = start, duration, 1
    holder:Show()
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local function ApplyNames()
    local show = DB().macroNames
    for _, e in ipairs(all) do
        local nm = _G[e.n .. "Name"]
        if nm then nm:SetAlpha(show and 1 or 0) end
    end
end

local function SkinAll()
    for _, bar in ipairs(BARS) do
        for i = 1, bar[2] do
            local n = bar[1]:format(i)
            local b = _G[n]
            if b then
                Skin(b, n)
                if bar[3] then bindingOf[n] = bar[3]:format(i) end
            end
        end
    end
    -- Bolsas
    for _, n in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
        "CharacterBag3Slot" }) do
        local b = _G[n]
        if b then Skin(b, n) end
    end
    for _, e in ipairs(all) do
        if e.b.action ~= nil or e.n:find("^ActionButton") or e.n:find("^MultiBar") or e.n:find("^BonusActionButton") then
            actionButtons[#actionButtons + 1] = e
        end
        UpdateHotkey(e)
    end
    ApplyNames()
end

local started, styledAtStart
function F:Create()
    if not DB().enabled then return end
    started = true
    styledAtStart = DB().style and true or false
    SkinAll()
    if ActionButton_UpdateHotkeys then
        hooksecurefunc("ActionButton_UpdateHotkeys", function(self)
            local n = self and self:GetName()
            if n and bindingOf[n] then UpdateHotkey({ n = n }) end
        end)
    end
    if ActionButton_UpdateUsable then
        hooksecurefunc("ActionButton_UpdateUsable", function(self)
            if self and self.fhudBtn then UpdateUsable({ b = self, icon = _G[self:GetName() .. "Icon"] }) end
        end)
    end
    if CooldownFrame_SetTimer then hooksecurefunc("CooldownFrame_SetTimer", OnCooldown) end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("UPDATE_BINDINGS")
    ev:SetScript("OnEvent", function() for _, e in ipairs(all) do UpdateHotkey(e) end end)
    local acc = 0
    ev:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.2 then return end
        acc = 0
        if not DB().range then return end
        for _, e in ipairs(actionButtons) do
            if e.b:IsVisible() then UpdateUsable(e) end
        end
    end)
end

function F:Refresh()
    if DB().enabled and not started then
        F:Create()
    elseif not DB().enabled and started then
        H:Print("los plus de los botones se apagan del todo con /reload.")
    end
    if started and (DB().style and true or false) ~= styledAtStart then
        H:Print("el cambio de aspecto de los botones se ve con /reload.")
    end
    if started then
        ApplyNames()
        for _, e in ipairs(all) do UpdateHotkey(e) end
        if not DB().range then
            for _, e in ipairs(actionButtons) do if e.icon then e.icon:SetVertexColor(1, 1, 1) end end
        end
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "buttons", title = "Botones de acción", build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Botones de acción")
        y = y - 24
        C:Check(p, 0, y, "Plus de ForeverHUD en los botones", function() return db().enabled end, Set("enabled"),
            "Activa las opciones de abajo (rango, atajos cortos, números de cooldown). Apagado, los botones quedan como los de Blizzard.")
        y = y - 26
        C:Check(p, 0, y, "Estilo dorado (ícono recortado y borde dorado)", function() return db().style end, Set("style"),
            "Apagado: el borde y el arte de Blizzard de siempre. Se ve con /reload.")
        y = y - 26
        C:Check(p, 0, y, "Ícono en color según rango y recurso", function() return db().range end, Set("range"),
            "Rojo: fuera de rango. Azul: no te alcanza la energía, el maná o la ira. Gris: no se puede usar ahora.")
        y = y - 26
        C:Check(p, 0, y, "Atajos cortos (S1, C2, A3, M3, RU...)", function() return db().hotkeys end, Set("hotkeys"),
            "S = Mayús, C = Ctrl, A = Alt, M3 = botón del medio del mouse, RU / RD = rueda arriba / abajo, N = teclado numérico.")
        y = y - 26
        C:Check(p, 0, y, "Mostrar el nombre de las macros", function() return db().macroNames end, Set("macroNames"))
        y = y - 26
        C:Check(p, 0, y, "Números de cooldown", function() return db().cdText end, Set("cdText"),
            "Segundos que faltan sobre cada botón, objeto y bolsa (no en el cooldown global). " ..
            "Si ya usás OmniCC, apagalo acá para no ver dos números.")
        y = y - 30
        C:Slider(p, 20, y, "Tamaño de los números", 9, 22, 1, function() return db().cdSize end, Set("cdSize"), nil, 180)
        y = y - 50
        C:Text(p, 0, y, "|cff999999Para el orden y el tamaño de las barras: pestaña Barras y minimapa. " ..
            "Algunos cambios se ven del todo con /reload.|r")
    end } }
end
