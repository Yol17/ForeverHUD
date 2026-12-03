-- ForeverHUD - UI\ActionBars.lua
-- Barras de accion apiladas al medio: la principal y las dos inferiores
-- (izquierda y derecha) en 3 filas de 12, centradas abajo.
--
-- Usa los botones de Blizzard y solo los cambia de lugar: los atajos, las
-- macros, el cambio de pagina y la barra de sigilo siguen funcionando igual.
-- El juego no deja mover botones de accion en combate: todo se acomoda al
-- entrar y al salir de combate.
--
-- Pagina "Interfaz" de la configuracion (tambien tiene el boton del minimapa).

local H = ForeverHUD
local F = {}
H:RegisterFeature("bars", F)

local floor = math.floor

local function DB() return H.db.bars end

local ROWS = {
    main = { label = "Principal", prefix = "ActionButton" },
    bl   = { label = "Inferior izquierda", prefix = "MultiBarBottomLeftButton", frame = "MultiBarBottomLeft" },
    br   = { label = "Inferior derecha", prefix = "MultiBarBottomRightButton", frame = "MultiBarBottomRight" },
}

local ORDERS = {}
for _, o in ipairs({ "br,bl,main", "bl,br,main", "main,bl,br", "main,br,bl", "bl,main,br", "br,main,bl" }) do
    local names = {}
    for key in o:gmatch("[^,]+") do names[#names + 1] = ROWS[key].label end
    ORDERS[#ORDERS + 1] = { value = o, text = table.concat(names, " / ") }
end

-- Arte de la barra original que se oculta (con transparencia, asi se puede volver)
local ART = {
    "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3",
    "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap", "MainMenuBarMaxLevelBar",
    "BonusActionBarTexture0", "BonusActionBarTexture1",
    "ShapeshiftBarLeft", "ShapeshiftBarMiddle", "ShapeshiftBarRight",
    "SlidingActionBarTexture0", "SlidingActionBarTexture1",
    "PossessBackground1", "PossessBackground2",
}

local MICRO_FIRST = "CharacterMicroButton"
local BAGS_FIRST = "MainMenuBarBackpackButton"

---------------------------------------------------------------------------
-- Cola: lo que toca botones protegidos espera a salir de combate
---------------------------------------------------------------------------
local pending = false
function F:Queue()
    if not self.created then return end
    if InCombatLockdown() then
        pending = true
    else
        self:Apply()
    end
end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
local function Holder(name, w, h)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetWidth(w)
    f:SetHeight(h)
    f:EnableMouse(false)
    return f
end

function F:Create()
    self.anchor = Holder("ForeverHUDBarsAnchor", 468, 116)
    self.micro = Holder("ForeverHUDMicroAnchor", 256, 38)
    self.bags = Holder("ForeverHUDBagsAnchor", 190, 40)

    H:RegisterMover("bars", "Barras de acción", self.anchor,
        function() return DB().enabled end, { protected = true })
    H:RegisterMover("micro", "Menú", self.micro,
        function() return DB().enabled and DB().moveMicro end)
    H:RegisterMover("bags", "Bolsas", self.bags,
        function() return DB().enabled and DB().moveBags end)

    -- Blizzard reacomoda estas cosas en distintos momentos; despues de cada
    -- una volvemos a poner lo nuestro (fuera de combate).
    local function Hook(name)
        if type(_G[name]) == "function" then
            hooksecurefunc(name, function() F:Queue() end)
        end
    end
    Hook("UIParent_ManageFramePositions")
    Hook("MultiActionBar_Update")
    Hook("ShapeshiftBar_Update")
    Hook("PossessBar_Update")
    Hook("PetActionBar_Update")
    if type(MoveMicroButtons) == "function" then
        -- Al bajar de un vehiculo, Blizzard devuelve el menu a su barra
        hooksecurefunc("MoveMicroButtons", function(_, anchorTo)
            if anchorTo == MainMenuBarArtFrame then F:Queue() end
        end)
    end

    -- En sigilo aparece la barra de sigilo arriba de la principal: se
    -- esconde la principal (solo visualmente) para que no se vean las dos.
    if BonusActionBarFrame then
        BonusActionBarFrame:HookScript("OnShow", function() F:UpdateBonusAlpha() end)
        BonusActionBarFrame:HookScript("OnHide", function() F:UpdateBonusAlpha() end)
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if pending then
                pending = false
                F:Apply()
            end
        elseif event == "UPDATE_BONUS_ACTIONBAR" then
            F:UpdateBonusAlpha()
        else
            F:Queue()
        end
    end)

    self.created = true
end

function F:Refresh()
    if not self.created then return end
    self:Queue()
end

---------------------------------------------------------------------------
-- Aplicar
---------------------------------------------------------------------------
local function Place(btn, anchor, x, y, scale)
    if not btn then return end
    btn:SetScale(scale)
    btn:ClearAllPoints()
    btn:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", x / scale, y / scale)
end

function F:ApplyArt()
    local hide = DB().enabled and DB().hideArt
    for _, name in ipairs(ART) do
        local t = _G[name]
        if t then t:SetAlpha(hide and 0 or 1) end
    end
end

function F:UpdateBonusAlpha()
    if not self.created or not DB().enabled then return end
    local bonus = BonusActionBarFrame and BonusActionBarFrame:IsShown()
    for i = 1, 12 do
        local b = _G["ActionButton" .. i]
        if b then b:SetAlpha(bonus and 0 or 1) end
    end
end

function F:Apply()
    local db = DB()
    self:ApplyArt()
    if not db.enabled then return end

    local size, gap = db.size, db.gap
    local scale = size / 36
    local anchor = self.anchor

    -- Filas visibles (las inferiores se activan en las opciones de Blizzard)
    local rows = {}
    for key in db.order:gmatch("[^,]+") do
        local r = ROWS[key]
        if r then
            local frame = r.frame and _G[r.frame]
            if not r.frame or (frame and frame:IsShown()) then rows[#rows + 1] = key end
        end
    end
    local n = #rows
    local width = 12 * size + 11 * gap
    anchor:SetWidth(width)
    anchor:SetHeight(n * size + (n - 1) * gap)
    H:ApplyMoverPosition("bars")

    local mainY = 0
    for r, key in ipairs(rows) do
        local y = (n - r) * (size + gap) -- desde abajo
        local prefix = ROWS[key].prefix
        for i = 1, 12 do
            local x = (i - 1) * (size + gap)
            Place(_G[prefix .. i], anchor, x, y, scale)
            if key == "main" then Place(_G["BonusActionButton" .. i], anchor, x, y, scale) end
        end
        if key == "main" then mainY = y end
    end

    -- Flechas de pagina y numero, a la derecha de la fila principal
    if ActionBarUpButton and ActionBarDownButton then
        ActionBarUpButton:ClearAllPoints()
        ActionBarUpButton:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", -2, mainY + size / 2 - 10)
        ActionBarDownButton:ClearAllPoints()
        ActionBarDownButton:SetPoint("TOPLEFT", anchor, "BOTTOMRIGHT", -2, mainY + size / 2 + 10)
        if MainMenuBarPageNumber then
            MainMenuBarPageNumber:ClearAllPoints()
            MainMenuBarPageNumber:SetPoint("LEFT", ActionBarUpButton, "RIGHT", -4, -10)
        end
    end

    -- Mascota, posturas/formas, tótems y control mental: arriba de las filas
    -- (salvo lo que hayas movido a mano en el modo mover)
    if db.moveExtras then
        local top = anchor
        local function Mine(key) return not (H.Screen and H.Screen:IsCustom(key)) end
        if ShapeshiftButton1 and Mine("stance") then
            ShapeshiftButton1:ClearAllPoints()
            ShapeshiftButton1:SetPoint("BOTTOMLEFT", top, "TOPLEFT", 0, 6)
        end
        if PossessButton1 then
            PossessButton1:ClearAllPoints()
            PossessButton1:SetPoint("BOTTOMLEFT", top, "TOPLEFT", 0, 6)
        end
        if MultiCastActionBarFrame and Mine("totem") then
            MultiCastActionBarFrame:ClearAllPoints()
            MultiCastActionBarFrame:SetPoint("BOTTOMLEFT", top, "TOPLEFT", -4, 2)
        end
        if PetActionButton1 and Mine("pet") then
            -- 10 botones de 30 con 8 de separacion = 372
            PetActionButton1:ClearAllPoints()
            PetActionButton1:SetPoint("BOTTOMLEFT", top, "TOPRIGHT", -372, 6)
        end
        if CastingBarFrame and Mine("castbar") then
            CastingBarFrame:ClearAllPoints()
            CastingBarFrame:SetPoint("BOTTOM", top, "TOP", 0, 58)
        end
    end

    -- Menu y bolsas, al costado
    if db.moveMicro and _G[MICRO_FIRST] and not (UnitHasVehicleUI and UnitHasVehicleUI("player")) then
        H:ApplyMoverPosition("micro")
        local m = _G[MICRO_FIRST]
        m:ClearAllPoints()
        m:SetPoint("BOTTOMLEFT", self.micro, "BOTTOMLEFT", 0, 0)
    end
    if db.moveBags and _G[BAGS_FIRST] then
        H:ApplyMoverPosition("bags")
        local b = _G[BAGS_FIRST]
        b:ClearAllPoints()
        b:SetPoint("BOTTOMRIGHT", self.bags, "BOTTOMRIGHT", 0, 0)
    end

    -- La barra original queda invisible: que no bloquee clics al mundo
    if db.hideArt then
        if MainMenuBar then MainMenuBar:EnableMouse(false) end
        if MainMenuBarArtFrame then MainMenuBarArtFrame:EnableMouse(false) end
    end

    self:UpdateBonusAlpha()
end

---------------------------------------------------------------------------
-- Configuracion (pagina "Interfaz")
---------------------------------------------------------------------------
local function AskReload(what)
    H.Config:Confirm(what .. " se termina de aplicar al recargar la interfaz. ¿Recargar ahora?",
        function() ReloadUI() end)
end

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Minimapa")
    y = y - 24
    C:Check(p, 0, y, "Mostrar el botón de ForeverHUD en el minimapa",
        function() return H.db.minimap.show end,
        function(v) H.db.minimap.show = v; H:ApplyAll() end,
        "Clic izquierdo: configuración. Clic derecho: modo mover. Se arrastra alrededor del minimapa.")
    y = y - 36

    C:Header(p, 0, y, "Barras de acción")
    y = y - 24
    C:Check(p, 0, y, "Apilar las barras al medio (principal e inferiores)",
        function() return db().enabled end,
        function(v)
            db().enabled = v
            H:ApplyAll()
            if not v then AskReload("Volver a las barras de Blizzard") end
        end,
        "Las tres barras quedan una arriba de la otra, centradas abajo. Las inferiores se activan en Interfaz > Barras de acción (opciones del juego).")
    y = y - 26
    C:Check(p, 0, y, "Ocultar los grifos y el fondo de la barra original",
        function() return db().hideArt end, function(v) db().hideArt = v; H:ApplyAll() end)
    y = y - 32
    C:Dropdown(p, 0, y, "Orden de las filas (de arriba hacia abajo)", 260, ORDERS,
        function() return db().order end, function(v) db().order = v; H:ApplyAll() end)
    y = y - 50
    C:Slider(p, 0, y, "Tamaño de los botones", 24, 48, 1,
        function() return db().size end, function(v) db().size = v; F:Queue() end)
    C:Slider(p, 230, y, "Separación", 0, 12, 1,
        function() return db().gap end, function(v) db().gap = v; F:Queue() end)
    y = y - 58
    C:Check(p, 0, y, "Mover el menú al costado",
        function() return db().moveMicro end,
        function(v) db().moveMicro = v; H:ApplyAll(); if not v then AskReload("Devolver el menú a su lugar") end end)
    C:Check(p, 230, y, "Mover las bolsas al costado",
        function() return db().moveBags end,
        function(v) db().moveBags = v; H:ApplyAll(); if not v then AskReload("Devolver las bolsas a su lugar") end end)
    y = y - 26
    C:Check(p, 0, y, "Mascota, posturas, tótems y casteo arriba de las filas",
        function() return db().moveExtras end,
        function(v) db().moveExtras = v; H:ApplyAll(); if not v then AskReload("Devolver esas barras a su lugar") end end,
        "Si está apagado, Blizzard las deja en su lugar de siempre y pueden quedar encima de las filas.")
    y = y - 34
    C:Text(p, 0, y, "En combate el juego no deja mover botones de acción: los cambios se aplican al salir de combate. " ..
        "Para ubicar las barras, el menú y las bolsas usá el modo mover. Lo que muevas a mano (mascota, posturas, tótems, casteo) deja de acomodarse solo.", nil)
end

function F:ConfigPages()
    return { { key = "interface", title = "Interfaz", build = function(C, p) F:BuildPage(C, p) end } }
end
