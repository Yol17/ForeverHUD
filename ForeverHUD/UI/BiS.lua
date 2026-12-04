-- ForeverHUD - UI\BiS.lua
-- Cargador del BiS (paso 8.2). Las listas viven en un addon aparte,
-- ForeverHUD_BiS (LoadOnDemand), que se carga la primera vez que mirás un
-- objeto o abrís la lista (/fhud bis). Asi no ocupa memoria si no se usa.

local H = ForeverHUD
local F = {}
H:RegisterFeature("bis", F)

H.defaults.bis = {
    tooltip = true,     -- BiS en el tooltip de los objetos
    mode = "class",     -- class: tu clase | spec: solo tu spec | all: todas las clases
    source = true,      -- "Cae de: jefe, instancia (dificultad)"
    sourceAll = false,  -- el origen tambien en objetos que no son BiS de nadie que se muestre
    spec = "auto",      -- tu spec: auto (por talentos) o una fija
    phase = "T10",      -- fase de la ventana y de las marcas del panel de jefes
    dungeonPanel = true, -- marcar el BiS en el botin del panel de jefes
}

local ADDON = "ForeverHUD_BiS"
local function DB() return H.db.bis end
local failed

function F:Load(quiet)
    if ForeverHUDBiS and ForeverHUDBiS.ready then return ForeverHUDBiS end
    if failed and quiet then return nil end
    local loaded, reason = LoadAddOn(ADDON)
    if not loaded then
        failed = true
        if not quiet then
            if reason == "MISSING" then
                H:Print("falta la carpeta |cffe6c34cForeverHUD_BiS|r en Interface\\AddOns (viene en el mismo zip que ForeverHUD).")
            elseif reason == "DISABLED" then
                H:Print("ForeverHUD_BiS está desactivado: activalo en la pantalla de personajes > AddOns.")
            else
                H:Print("no se pudo cargar ForeverHUD_BiS (" .. tostring(reason) .. ").")
            end
        end
        return nil
    end
    local B = ForeverHUDBiS
    if B and B.Init and not B.ready then
        local ok, err = pcall(B.Init, B, H)
        if not ok then
            failed = true
            H:Print("|cffff4040ERROR en el BiS:|r " .. tostring(err))
            return nil
        end
        B.ready = true
    end
    return B
end

-- Marca corta para el botin del panel de jefes (o nil)
function H:BiSTag(id)
    if not DB().dungeonPanel then return nil end
    local B = F:Load(true)
    return B and B:Tag(id)
end

local function OnItem(tt)
    if not DB().tooltip then return end
    local _, link = tt:GetItem()
    if not link then return end
    local B = F:Load(true)
    if B then
        local ok, err = pcall(B.Tooltip, B, tt, link)
        if not ok and not F.warned then
            F.warned = true
            H:Print("|cffff4040ERROR en el BiS del tooltip:|r " .. tostring(err))
        end
    end
end

function F:Toggle()
    local B = self:Load()
    if B then B:Toggle() end
end

function F:Create()
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ShoppingTooltip3" }) do
        local tt = _G[name]
        if tt then tt:HookScript("OnTooltipSetItem", OnItem) end
    end
    H.commands["bis"] = function() F:Toggle() end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud bis            - lista BiS de tu clase y spec (lo que tenés y lo que falta)"
end

function F:Refresh()
    if ForeverHUDBiS and ForeverHUDBiS.ready then ForeverHUDBiS:Refresh() end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local PHASES = {
    { text = "Pre-banda", value = "PR" }, { text = "Naxxramas (T7)", value = "T7" },
    { text = "Ulduar (T8)", value = "T8" }, { text = "Prueba del Cruzado (T9)", value = "T9" },
    { text = "Ciudadela (T10)", value = "T10" }, { text = "Sagrario Rubí", value = "RS" },
}

function F:ConfigPages()
    return { { key = "bis", title = "BiS", build = function(C, p)
        local db = DB
        local y = 0
        C:Header(p, 0, y, "BiS en el tooltip")
        y = y - 24
        C:Check(p, 0, y, "Mostrar para qué spec es BiS cada objeto",
            function() return db().tooltip end, function(v) db().tooltip = v end,
            "\"BiS T10\" o \"#3 T9\" (alternativa número 3) con el ícono de la spec. Con Alt apretado se ven todas las clases.")
        y = y - 30
        C:Dropdown(p, 20, y, "Qué specs mostrar", 200, {
            { text = "Las de tu clase", value = "class" },
            { text = "Solo tu spec", value = "spec" },
            { text = "Todas las clases", value = "all" },
        }, function() return db().mode end, function(v) db().mode = v end)
        y = y - 50
        C:Check(p, 0, y, "Dónde cae (jefe, instancia y dificultad)",
            function() return db().source end, function(v) db().source = v end,
            "De las 25 instancias de WotLK, más JcJ y fichas de T7. Lo de emblemas, profesiones y conjuntos de fichas todavía no tiene origen.")
        y = y - 26
        C:Check(p, 20, y, "También en objetos que no son BiS",
            function() return db().sourceAll end, function(v) db().sourceAll = v end)
        y = y - 32

        C:Header(p, 0, y, "Tu spec y fase")
        y = y - 26
        C:Dropdown(p, 20, y, "Tu spec", 200, function()
            local o = { { text = "Automática (por tus talentos)", value = "auto" } }
            local B = ForeverHUDBiS and ForeverHUDBiS.ready and ForeverHUDBiS
            if B then
                local c = B.classOf[B:MyClass()]
                for _, s in ipairs(c and c.specs or {}) do o[#o + 1] = { text = s.name, value = s.key } end
            end
            return o
        end, function() return db().spec end, function(v) db().spec = v; F:Refresh() end)
        y = y - 46
        C:Dropdown(p, 20, y, "Fase (para la ventana y el panel de jefes)", 200, PHASES,
            function() return db().phase end, function(v) db().phase = v; F:Refresh() end)
        y = y - 50
        C:Check(p, 0, y, "Marcar el BiS de tu spec en el botín del panel de jefes",
            function() return db().dungeonPanel end, function(v) db().dungeonPanel = v end)
        y = y - 34
        C:Button(p, 0, y, 160, "Abrir lista BiS", function() F:Toggle() end, "También: /fhud bis")
        p.onShow = function() F:Load(true) end
    end } }
end
