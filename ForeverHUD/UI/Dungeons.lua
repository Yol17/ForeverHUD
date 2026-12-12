-- ForeverHUD - UI\Dungeons.lua
-- Cargador de los mapas de instancia (etapa 7). Los mapas viven en un addon
-- aparte, ForeverHUD_Dungeons (LoadOnDemand), que se carga solo al entrar a
-- una instancia o al abrir el mapa. Asi no ocupa memoria afuera.
-- Comandos: /fhud mapa, /fhud mapinfo. Alt+clic en el boton del minimapa.

local H = ForeverHUD
local F = {}
H:RegisterFeature("dungeons", F)

H.defaults.pos.dungeonMap = { "CENTER", "CENTER", -130, 40 }
H.defaults.pos.dungeonTips = { "TOP", "TOP", 0, -150 }
H.defaults.dungeons = {
    enabled = true,
    autoOpen = true,     -- abrir el mapa al entrar a una instancia de WotLK
    showPlayer = true,   -- tu flecha
    showGroup = true,    -- puntos del grupo o la banda
    followFloor = true,  -- cambiar solo al piso donde estas
    showMarks = true,    -- jefes, entrada, escaleras, portales y trash
    showPanel = true,    -- panel de jefes al costado del mapa
    targetTips = true,   -- tips en pantalla al apuntar a un jefe
    worldMapMarks = true, -- marcas sobre el mapa del mundo (tecla M)
    lootClassOnly = true, -- botín: solo lo que sirve para tu clase
    dangerCasts = true,  -- casteos peligrosos de la instancia en la barra de casteo
    scale = 1,
    alpha = 1,
}

local ADDON = "ForeverHUD_Dungeons"
local function DB() return H.db.dungeons end

-- Bindings.xml
BINDING_HEADER_FOREVERHUD = "ForeverHUD"
BINDING_NAME_FOREVERHUD_MAPA = "Mapa de instancia"
function ForeverHUD_ToggleMap() F:Toggle() end

-- Carga el addon de mapas. Devuelve el modulo o nil (y avisa por que).
function F:Load(quiet)
    if ForeverHUDDungeons and ForeverHUDDungeons.ready then return ForeverHUDDungeons end
    local loaded, reason = LoadAddOn(ADDON)
    if not loaded then
        if not quiet then
            if reason == "MISSING" then
                H:Print("falta la carpeta |cffe6c34cForeverHUD_Dungeons|r en Interface\\AddOns (viene en el mismo zip que ForeverHUD).")
            elseif reason == "DISABLED" then
                H:Print("ForeverHUD_Dungeons está desactivado: activalo en la pantalla de personajes > AddOns.")
            else
                H:Print("no se pudo cargar ForeverHUD_Dungeons (" .. tostring(reason) .. ").")
            end
        end
        return nil
    end
    local D = ForeverHUDDungeons
    if D and D.Init and not D.ready then
        local ok, err = pcall(D.Init, D, H)
        if not ok then
            H:Print("|cffff4040ERROR en los mapas:|r " .. tostring(err))
            return nil
        end
        D.ready = true
    end
    return D
end

function F:Toggle(id)
    local D = self:Load()
    if D then D:Toggle(id) end
end

-- Al entrar a una instancia se carga el addon de mapas y el decide si es de WotLK
local function OnZone()
    if not DB().enabled then return end
    local inInstance, kind = IsInInstance()
    if inInstance and (kind == "party" or kind == "raid") then
        local D = F:Load(true)
        if D then D:OnZone() end
    elseif ForeverHUDDungeons and ForeverHUDDungeons.ready then
        ForeverHUDDungeons:OnZone()
    end
end

function F:Create()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:SetScript("OnEvent", function()
        -- Un instante despues: al entrar, el mapa todavia no sabe donde estas
        H:After(1, OnZone)
    end)

    local function Cmd(arg)
        if not DB().enabled then
            H:Print("los mapas están desactivados (Mapas y misiones > Mapas de mazmorras).")
            return
        end
        F:Toggle(arg ~= "" and arg or nil)
    end
    H.commands["mapa"] = Cmd
    H.commands["map"] = Cmd
    H.commands["mapinfo"] = function()
        local D = F:Load()
        if D then D:PrintMapInfo() end
    end
    H.commands["marcar"] = function(arg)
        local D = F:Load()
        if D then D:MarkCommand(arg) end
    end
    H.commands["editor"] = function()
        local D = F:Load()
        if D then D:ToggleEditor() end
    end
    H.commands["exportar"] = function()
        local D = F:Load()
        if D then D:Export() end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud mapa           - mapa de instancia (también Alt+clic en el botón del minimapa)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud marcar         - corregir marcas del mapa parado en el lugar (/fhud marcar ayuda)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud editor         - arrastrar y borrar marcas del mapa"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud exportar       - ver las marcas corregidas y aprendidas"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud mapinfo        - revisar los mapas del juego (pisos y nombres de archivo)"
end

function F:Refresh()
    if ForeverHUDDungeons and ForeverHUDDungeons.ready then ForeverHUDDungeons:Refresh() end
end

function F:BuildPage(C, p)
    local db = DB
    local function Apply() F:Refresh() end
    local y = 0
    C:Header(p, 0, y, "Mapas de instancia (WotLK)")
    y = y - 24
    C:Check(p, 0, y, "Activar los mapas de instancia",
        function() return db().enabled end, function(v) db().enabled = v; Apply() end,
        "Mapas de las 16 mazmorras y 9 bandas de WotLK, con sus pisos, tu posición y la del grupo.")
    y = y - 25
    C:Check(p, 0, y, "Abrir el mapa al entrar a una instancia",
        function() return db().autoOpen end, function(v) db().autoOpen = v end,
        "Se abre una vez por entrada. Se cierra con Escape o con la X.")
    y = y - 25
    C:Check(p, 0, y, "Cambiar solo al piso donde estás",
        function() return db().followFloor end, function(v) db().followFloor = v end,
        "Si elegís otro piso a mano, queda ese hasta que cambies de piso.")
    y = y - 25
    C:Check(p, 0, y, "Mostrar tu posición (flecha)",
        function() return db().showPlayer end, function(v) db().showPlayer = v; Apply() end)
    y = y - 25
    C:Check(p, 0, y, "Mostrar el grupo o la banda (puntos con el color de clase)",
        function() return db().showGroup end, function(v) db().showGroup = v; Apply() end)
    y = y - 25
    C:Check(p, 0, y, "Mostrar marcas (jefes, entrada, escaleras, portales y trash)",
        function() return db().showMarks end, function(v) db().showMarks = v; Apply() end,
        "Las marcas se corrigen solas: al matar a un jefe se guarda dónde estaba, y al subir o bajar de piso se guarda la escalera. También a mano con /fhud marcar y /fhud editor.")
    y = y - 25
    C:Check(p, 0, y, "Panel de jefes al costado del mapa (tips y trash)",
        function() return db().showPanel end, function(v) db().showPanel = v; Apply() end,
        "Lista de jefes que se tachan al matarlos, con qué hace cada uno, qué interrumpir, de qué alejarse y qué hace cada rol. También con el botón Jefes del mapa.")
    y = y - 25
    C:Check(p, 0, y, "Tips en pantalla al apuntar a un jefe",
        function() return db().targetTips end, function(v) db().targetTips = v end,
        "Al poner de objetivo a un jefe vivo de la instancia aparece un cuadro con sus tips por unos segundos. Se ubica con el modo mover.")
    y = y - 25
    C:Check(p, 0, y, "Casteos peligrosos de jefes y trash en la barra de casteo",
        function() return db().dangerCasts end, function(v)
            db().dangerCasts = v
            local D = ForeverHUDDungeons
            if D and D.ApplyDanger then D:ApplyDanger(D.here) end
        end,
        "Al entrar a una instancia de WotLK, lo que hay que interrumpir ahí (jefes y trash) se ve en rojo en la barra de casteo del objetivo y del foco y avisa con la alerta de Patada. No cambia tu lista de Combate > Casteos peligrosos.")
    y = y - 25
    C:Check(p, 0, y, "Marcas también en el mapa del mundo (tecla M)",
        function() return db().worldMapMarks end, function(v) db().worldMapMarks = v; if ForeverHUDDungeons and ForeverHUDDungeons.DrawWorldMap then ForeverHUDDungeons:DrawWorldMap() end end,
        "Jefes con sus tips, entrada, escaleras, portales y trash sobre el mapa de Blizzard cuando muestra una instancia de WotLK, y un botón para abrir el panel de jefes.")
    y = y - 32
    C:Slider(p, 0, y, "Tamaño de la ventana", 0.6, 1.5, 0.05,
        function() return db().scale end, function(v) db().scale = v; Apply() end,
        function(v) return string.format("%.2f", v) end)
    C:Slider(p, 230, y, "Transparencia", 0.3, 1, 0.05,
        function() return db().alpha end, function(v) db().alpha = v; Apply() end,
        function(v) return math.floor(v * 100 + 0.5) .. "%" end)
    y = y - 56
    C:Button(p, 0, y, 140, "Abrir el mapa", function() F:Toggle() end,
        "También: /fhud mapa, Alt+clic en el botón del minimapa o la tecla que asignes en Esc > Asignar teclas > ForeverHUD.")
    C:Button(p, 150, y, 170, "Revisar mapas del juego", function()
        local D = F:Load()
        if D then D:PrintMapInfo() end
    end, "Lista en el chat qué mapas encontró el addon en tu cliente y cuántos pisos tiene cada uno. También: /fhud mapinfo")
    y = y - 28
    C:Button(p, 0, y, 140, "Editor de marcas", function()
        local D = F:Load()
        if D then D:ToggleEditor() end
    end, "Arrastrá jefes y marcas en el mapa. Clic derecho en una marca la borra; en un jefe lo vuelve a su lugar original. También: /fhud editor")
    C:Button(p, 150, y, 170, "Exportar correcciones", function()
        local D = F:Load()
        if D then D:Export() end
    end, "Muestra todo lo que corregiste o el addon aprendió, para copiarlo y pasarlo a los datos fijos. También: /fhud exportar")
    y = y - 36
    C:Text(p, 0, y,
        "|cff999999Los mapas son los del juego. Van en el addon aparte |cffe6c34cForeverHUD_Dungeons|cff999999 (en Interface\\AddOns, junto a ForeverHUD), que solo se carga en una instancia o al abrir el mapa.|r")
end

function F:ConfigPages()
    return { { key = "dungeons", title = "Mapas", build = function(C, p) F:BuildPage(C, p) end } }
end
