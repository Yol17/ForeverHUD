-- ForeverHUD - UI\Screen.lua
-- Mover todo lo de la pantalla (no solo lo de ForeverHUD): con el modo
-- mover, cada marco de Blizzard muestra un recuadro azul con su nombre.
-- Arrastrar: mover. Clic: elegir (flechas = 1 px). Clic derecho: original.
-- Por cada elemento: escala, transparencia, ocultar y volver a su lugar.
--
-- No reemplaza nada: son los marcos de Blizzard, solo cambiados de lugar.
-- Ocultar = ponerle un padre oculto (asi Blizzard no lo vuelve a mostrar).
-- Cuando Blizzard los reacomoda (vehiculo, experiencia, reputacion...),
-- se vuelven a poner donde los dejaste.
-- Limitacion del 3.3.5a: lo protegido (barras de accion, marcos de unidad y
-- de grupo) no se puede tocar en combate; queda para cuando salgas.
--
-- Posiciones: H.db.blizz[clave] = { pos = { punto, x, y }, scale, alpha, hide }
-- (x, y en unidades de UIParent, medidas desde abajo a la izquierda).

local H = ForeverHUD
local S = {}
H.Screen = S
H:RegisterFeature("screen", S)

local floor, min, max = math.floor, math.min, math.max

H.defaults.screen = { enabled = true, showBlizz = true }
H.defaults.blizz = {}

local function DB() return H.db.screen end
local function Bars() return H.db.bars or {} end
local function Stacked() return Bars().enabled end
local function PlayerClass() local _, c = UnitClass("player"); return c end
local function InVehicle() return UnitHasVehicleUI and UnitHasVehicleUI("player") end

local function Seq(prefix, n, first)
    local t = {}
    for i = first or 1, n do t[#t + 1] = prefix .. i end
    return t
end

local MICRO = {
    "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
    "QuestLogMicroButton", "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton",
    "MainMenuMicroButton", "HelpMicroButton",
}
local BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }

---------------------------------------------------------------------------
-- Elementos
-- frame: el marco que se mueve. list: botones encadenados (el primero se
-- ancla a un soporte propio). point: punto que queda fijo (para que crezca
-- hacia el lado correcto). protected: no se toca en combate. chain: marcos
-- que siguen al principal (solo escala, transparencia y ocultar). delta:
-- marcos que se mueven con el principal manteniendo la distancia.
-- w/h: tamaño minimo del recuadro. inactive: lo maneja otro modulo.
---------------------------------------------------------------------------
local ENTRIES = {
    -- Barras de accion
    { key = "mainbar", group = "Barras", label = "Barra principal", frame = "MainMenuBar", point = "BOTTOM",
      protected = true, inactive = Stacked,
      note = "Se lleva el menú, las bolsas y la experiencia, salvo que los muevas aparte." },
    { key = "bottomleft", group = "Barras", label = "Barra inferior izquierda", frame = "MultiBarBottomLeft",
      point = "BOTTOMLEFT", protected = true, inactive = Stacked,
      note = "Se activa en Interfaz > Barras de acción (opciones del juego)." },
    { key = "bottomright", group = "Barras", label = "Barra inferior derecha", frame = "MultiBarBottomRight",
      point = "BOTTOMLEFT", protected = true, inactive = Stacked,
      note = "Se activa en Interfaz > Barras de acción (opciones del juego)." },
    { key = "right", group = "Barras", label = "Barra derecha", frame = "MultiBarRight", point = "TOPRIGHT",
      protected = true, note = "Se activa en Interfaz > Barras de acción (opciones del juego)." },
    { key = "left", group = "Barras", label = "Barra derecha 2", frame = "MultiBarLeft", point = "TOPRIGHT",
      protected = true, note = "Se activa en Interfaz > Barras de acción (opciones del juego)." },
    { key = "pet", group = "Barras", label = "Barra de mascota", list = Seq("PetActionButton", 10),
      point = "BOTTOMLEFT", protected = true, hideFrame = "PetActionBarFrame" },
    { key = "stance", group = "Barras", label = "Posturas, formas y sigilo", list = Seq("ShapeshiftButton", 10),
      point = "BOTTOMLEFT", protected = true, hideFrame = "ShapeshiftBarFrame" },
    { key = "totem", group = "Barras", label = "Barra de tótems", frame = "MultiCastActionBarFrame",
      point = "BOTTOMLEFT", protected = true, cond = function() return PlayerClass() == "SHAMAN" end },
    { key = "micro", group = "Barras", label = "Menú", list = MICRO, point = "BOTTOMLEFT",
      inactive = function() return Stacked() and Bars().moveMicro end, skip = InVehicle },
    { key = "bags", group = "Barras", label = "Bolsas", list = BAGS, point = "BOTTOMRIGHT",
      inactive = function() return Stacked() and Bars().moveBags end },
    { key = "xp", group = "Barras", label = "Experiencia", frame = "MainMenuExpBar", point = "BOTTOM" },
    { key = "rep", group = "Barras", label = "Reputación", frame = "ReputationWatchBar", point = "BOTTOM",
      note = "Aparece al seguir una facción desde el panel de reputación." },

    -- Marcos de unidad
    { key = "player", group = "Marcos", label = "Jugador", frame = "PlayerFrame", point = "TOPLEFT", protected = true },
    { key = "petframe", group = "Marcos", label = "Mascota", frame = "PetFrame", point = "TOPLEFT", protected = true },
    { key = "target", group = "Marcos", label = "Objetivo", frame = "TargetFrame", point = "TOPLEFT", protected = true },
    { key = "focus", group = "Marcos", label = "Foco", frame = "FocusFrame", point = "TOPLEFT", protected = true },
    { key = "party", group = "Marcos", label = "Grupo", frame = "PartyMemberFrame1", point = "TOPLEFT",
      protected = true, chain = Seq("PartyMemberFrame", 4, 2) },
    { key = "boss", group = "Marcos", label = "Jefes", frame = "Boss1TargetFrame", point = "TOPLEFT",
      protected = true, chain = { "Boss2TargetFrame", "Boss3TargetFrame", "Boss4TargetFrame" } },
    { key = "runes", group = "Marcos", label = "Runas", frame = "RuneFrame", point = "TOPLEFT",
      cond = function() return PlayerClass() == "DEATHKNIGHT" end },

    -- Combate
    { key = "castbar", group = "Combate", label = "Barra de casteo", frame = "CastingBarFrame", point = "BOTTOM" },
    { key = "buffs", group = "Combate", label = "Buffs y debuffs", frame = "BuffFrame", point = "TOPRIGHT",
      w = 300, h = 100, delta = { "TemporaryEnchantFrame" } },

    -- Interfaz
    { key = "minimap", group = "Interfaz", label = "Minimapa", frame = "MinimapCluster", point = "TOPRIGHT" },
    { key = "watch", group = "Interfaz", label = "Seguimiento de misiones", frame = "WatchFrame", point = "TOPRIGHT",
      w = 200, h = 60, maxH = 260 },
    { key = "chat", group = "Interfaz", label = "Chat", frame = "ChatFrame1", point = "BOTTOMLEFT",
      hook = false, chat = true, noHide = true },
    { key = "durability", group = "Interfaz", label = "Durabilidad", frame = "DurabilityFrame", point = "TOPRIGHT" },
    { key = "vehicle", group = "Interfaz", label = "Asiento de vehículo", frame = "VehicleSeatIndicator",
      point = "TOPRIGHT" },

    -- Avisos
    { key = "loot", group = "Avisos", label = "Tiradas de botín", frame = "GroupLootFrame1", point = "BOTTOM",
      chain = Seq("GroupLootFrame", 4, 2) },
    { key = "pvp", group = "Avisos", label = "Marcador JcJ", frame = "WorldStateAlwaysUpFrame", point = "TOP",
      w = 200, h = 40 },
    { key = "errors", group = "Avisos", label = "Mensajes de error", frame = "UIErrorsFrame", point = "TOP" },
    { key = "raidwarn", group = "Avisos", label = "Avisos de banda", frame = "RaidWarningFrame", point = "TOP" },
    { key = "bossemote", group = "Avisos", label = "Emotes de jefe", frame = "RaidBossEmoteFrame", point = "TOP" },
}
local byKey, order = {}, {}
for _, e in ipairs(ENTRIES) do
    byKey[e.key] = e
    order[#order + 1] = e
end
S.entries = order

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
local orig = {}       -- [clave] = { [frame] = { parent, scale, alpha, points }, delta = {...} }
local touched = {}    -- elementos que ya cambiamos en esta sesion
local applying = false
local pending = false -- algo protegido quedo para despues del combate
local overlays, handles, holders = {}, {}, {}

local function Data(e) return H.db.blizz[e.key] end
local function Ensure(e)
    local d = H.db.blizz[e.key]
    if not d then
        d = {}
        H.db.blizz[e.key] = d
    end
    return d
end
local function Has(e)
    local d = Data(e)
    return d and next(d) ~= nil
end

local function Target(e)
    if e.list then return _G[e.list[1]] end
    return _G[e.frame]
end

local function Exists(e)
    if not Target(e) then return false end
    if e.cond and not e.cond() then return false end
    return true
end

local function Active(e)
    return DB().enabled and Exists(e) and not (e.inactive and e.inactive())
end

local function Locked(e) return e.protected and InCombatLockdown() end

-- Lo usan las barras apiladas: si lo moviste vos, no lo acomodan ellas
function S:IsCustom(key)
    local e = byKey[key]
    if not e or not self.created or not Active(e) then return false end
    local d = Data(e)
    return d and d.pos and true or false
end

local function Names(list)
    local t = {}
    for _, n in ipairs(list or {}) do
        local f = _G[n]
        if f then t[#t + 1] = f end
    end
    return t
end

-- Lo que cambia de escala
local function ScaleFrames(e)
    if e.list then return Names(e.list) end
    local t = { Target(e) }
    for _, f in ipairs(Names(e.chain)) do t[#t + 1] = f end
    for _, f in ipairs(Names(e.delta)) do t[#t + 1] = f end
    return t
end

-- Lo que se oculta o cambia de transparencia
local function VisFrames(e)
    local hf = e.hideFrame and _G[e.hideFrame]
    if hf then return { hf } end
    return ScaleFrames(e)
end

local function Holder(e)
    local h = holders[e.key]
    if not h then
        h = CreateFrame("Frame", "ForeverHUDScreen_" .. e.key, UIParent)
        h:SetWidth(1)
        h:SetHeight(1)
        h:EnableMouse(false)
        holders[e.key] = h
    end
    return h
end

---------------------------------------------------------------------------
-- Coordenadas (en unidades de UIParent)
---------------------------------------------------------------------------
local function FrameRect(f)
    if not f then return end
    local l, r, b, t = f:GetLeft(), f:GetRight(), f:GetBottom(), f:GetTop()
    if not (l and r and b and t) then return end
    local s = H:Rel(f)
    return l * s, r * s, b * s, t * s
end

local function PointOf(point, l, r, b, t)
    local x = point:find("LEFT") and l or (point:find("RIGHT") and r or (l + r) / 2)
    local y = point:find("TOP") and t or (point:find("BOTTOM") and b or (b + t) / 2)
    return x, y
end

local function TargetXY(e)
    local l, r, b, t = FrameRect(Target(e))
    if l then return PointOf(e.point, l, r, b, t) end
end

-- Recuadro que muestra el elemento en el modo mover
local function Rect(e)
    local L, R, B, T
    local function U(l, r, b, t)
        if not l or (r - l < 2 and t - b < 2) then return end
        L = L and min(L, l) or l
        R = R and max(R, r) or r
        B = B and min(B, b) or b
        T = T and max(T, t) or t
    end
    if e.list then
        for _, f in ipairs(Names(e.list)) do
            if f:IsShown() then U(FrameRect(f)) end
        end
        if not L then U(FrameRect(Target(e))) end
    else
        U(FrameRect(Target(e)))
        for _, f in ipairs(Names(e.chain)) do U(FrameRect(f)) end
        for _, f in ipairs(Names(e.delta)) do U(FrameRect(f)) end
    end
    local tx, ty = TargetXY(e)
    if e.w and tx then
        local d = Data(e)
        local sc = d and d.scale or 1
        local w, h = e.w * sc, e.h * sc
        local l = e.point:find("RIGHT") and tx - w or (e.point:find("LEFT") and tx or tx - w / 2)
        local b = e.point:find("TOP") and ty - h or (e.point:find("BOTTOM") and ty or ty - h / 2)
        U(l, l + w, b, b + h)
    end
    if not L then
        local W, Hh = UIParent:GetWidth(), UIParent:GetHeight()
        L, R, B, T = W / 2 - 70, W / 2 + 70, Hh / 2 - 18, Hh / 2 + 18
    end
    if e.maxH and T - B > e.maxH then
        if e.point:find("BOTTOM") then T = B + e.maxH else B = T - e.maxH end
    end
    if R - L < 36 then local c = (L + R) / 2; L, R = c - 18, c + 18 end
    if T - B < 16 then local c = (B + T) / 2; B, T = c - 8, c + 8 end
    return L, R, B, T
end

---------------------------------------------------------------------------
-- Guardar lo original y aplicar
---------------------------------------------------------------------------
local function SaveOrig(o, f)
    if not f or o[f] then return end
    local pts = {}
    for i = 1, f:GetNumPoints() do pts[i] = { f:GetPoint(i) } end
    o[f] = { parent = f:GetParent(), scale = f:GetScale(), alpha = f:GetAlpha(), points = pts }
end

local function Capture(e)
    if orig[e.key] then return orig[e.key] end
    local o = {}
    SaveOrig(o, Target(e))
    for _, f in ipairs(ScaleFrames(e)) do SaveOrig(o, f) end
    for _, f in ipairs(VisFrames(e)) do SaveOrig(o, f) end
    o.delta = {}
    local tx, ty = TargetXY(e)
    for _, f in ipairs(Names(e.delta)) do
        local l, r, b, t = FrameRect(f)
        if l and tx then
            local x, y = PointOf(e.point, l, r, b, t)
            o.delta[f] = { x - tx, y - ty }
        end
    end
    orig[e.key] = o
    return o
end

local function RestorePoints(f, of)
    if not of or #of.points == 0 then return end
    f:ClearAllPoints()
    for _, p in ipairs(of.points) do
        f:SetPoint(p[1], p[2] or UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
    end
end

local function RestorePositions(e, o)
    local first = Target(e)
    RestorePoints(first, o[first])
    for df in pairs(o.delta) do RestorePoints(df, o[df]) end
    o.posSet = nil
end

local function SaveChat(e)
    if e.chat and FCF_SavePositionAndDimensions then pcall(FCF_SavePositionAndDimensions, Target(e)) end
end

local function ApplyEntry(e)
    if Locked(e) then pending = true; return end
    if e.skip and e.skip() then return end
    local d = Data(e) or {}
    local o = Capture(e)
    applying = true
    local sc = d.scale or 1

    -- Ocultar / transparencia
    local restoreAlpha = not d.alpha and o.alphaSet
    for _, f in ipairs(VisFrames(e)) do
        local of = o[f]
        if d.hide and not e.noHide then
            if f:GetParent() ~= S.hidden then f:SetParent(S.hidden) end
        elseif of and f:GetParent() == S.hidden then
            f:SetParent(of.parent)
        end
        if d.alpha then
            f:SetAlpha(d.alpha)
        elseif restoreAlpha and of then
            f:SetAlpha(of.alpha)
        end
    end
    o.alphaSet = d.alpha and true or nil

    -- Escala
    if d.scale or o.scaleSet then
        for _, f in ipairs(ScaleFrames(e)) do
            local of = o[f]
            if of then f:SetScale(of.scale * sc) end
        end
    end
    o.scaleSet = d.scale and true or nil

    -- Posicion
    if d.pos then
        local x, y = d.pos[2], d.pos[3]
        if e.list then
            local h = Holder(e)
            h:ClearAllPoints()
            h:SetPoint(e.point, UIParent, "BOTTOMLEFT", x, y)
            local first = Target(e)
            first:ClearAllPoints()
            first:SetPoint(e.point, h, e.point, 0, 0)
        else
            local f = Target(e)
            local s = H:Rel(f)
            f:ClearAllPoints()
            f:SetPoint(e.point, UIParent, "BOTTOMLEFT", x / s, y / s)
            for df, dd in pairs(o.delta) do
                local ds = H:Rel(df)
                df:ClearAllPoints()
                df:SetPoint(e.point, UIParent, "BOTTOMLEFT", (x + dd[1] * sc) / ds, (y + dd[2] * sc) / ds)
            end
        end
        o.posSet = true
        SaveChat(e)
    elseif o.posSet then
        RestorePositions(e, o)
        SaveChat(e)
    end
    applying = false
    touched[e.key] = true
end

-- Vuelve todo lo de un elemento a como lo dejo Blizzard
local function Restore(e)
    local o = orig[e.key]
    if not o or not touched[e.key] then
        touched[e.key] = nil
        return false
    end
    if Locked(e) then pending = true; return false end
    applying = true
    for f, of in pairs(o) do
        if type(f) == "table" and type(of) == "table" and of.points then
            if f:GetParent() == S.hidden then f:SetParent(of.parent) end
            if o.scaleSet then f:SetScale(of.scale) end
            if o.alphaSet then f:SetAlpha(of.alpha) end
        end
    end
    if o.posSet then RestorePositions(e, o) end
    o.scaleSet, o.alphaSet = nil, nil
    applying = false
    touched[e.key] = nil
    SaveChat(e)
    return true
end

function S:ApplyAll()
    if not self.created then return end
    local restored = false
    for _, e in ipairs(order) do
        if Active(e) and Has(e) then
            ApplyEntry(e)
        elseif touched[e.key] then
            if Restore(e) then restored = true end
        end
    end
    if restored then
        -- Vuelven a sus anclajes originales; Blizzard los sigue acomodando
        -- solo la proxima vez que reordene (no se lo llama desde aca para no
        -- contaminar su codigo). Las barras apiladas recuperan lo suyo ya.
        local bars = H.features.bars
        if bars and bars.Queue then bars:Queue() end
    end
    if H.moveMode then self:SyncOverlays() end
end

-- Blizzard movio algo: se reaplica en el cuadro siguiente
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    self:Hide()
    S:ApplyAll()
end)

function S:Schedule()
    if self.created and not applying and next(touched) then driver:Show() end
end

function S:ResetMoves()
    if not H.db then return end
    wipe(H.db.blizz)
    self:ApplyAll()
end

---------------------------------------------------------------------------
-- Recuadros del modo mover
---------------------------------------------------------------------------
local function OverlayLook(e)
    local o = overlays[e.key]
    if not o then return end
    local d = Data(e)
    if Locked(e) then
        o:SetBackdropColor(0.8, 0.1, 0.1, 0.30)
        o:SetBackdropBorderColor(1, 0.3, 0.3, 0.9)
    elseif H.selected == handles[e.key] then
        o:SetBackdropColor(0.15, 0.4, 1, 0.42)
        o:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    else
        o:SetBackdropColor(0.15, 0.4, 1, 0.25)
        o:SetBackdropBorderColor(0.4, 0.65, 1, 0.9)
    end
    local extra = ""
    if d and d.hide then extra = " |cff999999(oculto)|r" end
    o.text:SetText("|cff8cc0ff" .. e.label .. "|r" .. extra)
end

local function SyncOverlay(e)
    local o = overlays[e.key]
    if not o or o.moving or not o:IsShown() then return end
    local l, r, b, t = Rect(e)
    o:ClearAllPoints()
    o:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    o:SetWidth(r - l)
    o:SetHeight(t - b)
    -- Lo grande va abajo, asi lo chico de adentro se puede agarrar
    o:SetFrameLevel(max(2, 16 - floor((r - l) * (t - b) / 20000)))
    OverlayLook(e)
end

function S:SyncOverlays()
    for _, e in ipairs(order) do SyncOverlay(e) end
end

-- Mientras se arrastra, el marco sigue al recuadro
local function Live(o)
    local e = o.entry
    local l, b = o:GetLeft(), o:GetBottom()
    if not l then return end
    local d = Ensure(e)
    d.pos = { e.point, l + o.offX, b + o.offY }
    ApplyEntry(e)
end

local function BuildOverlay(e)
    local o = CreateFrame("Frame", nil, UIParent)
    o.entry = e
    o:SetFrameStrata("DIALOG")
    o:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    o:EnableMouse(true)
    o:SetMovable(true)
    o.text = o:CreateFontString(nil, "OVERLAY")
    o.text:SetFont(H.FONT, 10, "OUTLINE")
    o.text:SetPoint("CENTER", o, "CENTER", 0, 0)
    o:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" then return end
        H:Select(handles[e.key])
        if Locked(e) then
            H:Print(e.label .. ": bloqueado en combate (el juego no deja moverlo hasta salir).")
            return
        end
        local l, r, b, t = self:GetLeft(), self:GetRight(), self:GetBottom(), self:GetTop()
        if not l then return end
        local tx, ty = TargetXY(e)
        if not tx then tx, ty = PointOf(e.point, l, r, b, t) end
        self.offX, self.offY = tx - l, ty - b
        self:StartMoving()
        self.moving = true
        self:SetScript("OnUpdate", Live)
    end)
    o:SetScript("OnMouseUp", function(self, btn)
        if self.moving then
            self:StopMovingOrSizing()
            self.moving = false
            self:SetScript("OnUpdate", nil)
            Live(self)
            local d = Data(e)
            local dx, dy = H:SnapDelta(self:GetLeft(), self:GetRight(), self:GetBottom(), self:GetTop())
            if d and d.pos and (dx ~= 0 or dy ~= 0) then
                d.pos[2] = d.pos[2] + dx
                d.pos[3] = d.pos[3] + dy
                ApplyEntry(e)
            end
            SyncOverlay(e)
        elseif btn == "RightButton" then
            handles[e.key]:Reset()
        end
        H:RefreshSelection()
    end)
    o:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(e.label, 0.55, 0.75, 1)
        GameTooltip:AddLine("Arrastrar: mover (con imán a la grilla)", 1, 1, 1)
        GameTooltip:AddLine("Clic: elegir (flechas, escala, transparencia, ocultar)", 1, 1, 1)
        GameTooltip:AddLine("Clic derecho: volver a su lugar original", 1, 1, 1)
        if e.note then GameTooltip:AddLine(e.note, 0.7, 0.7, 0.7, true) end
        if e.protected then GameTooltip:AddLine("En combate queda bloqueado.", 1, 0.5, 0.5) end
        GameTooltip:Show()
    end)
    o:SetScript("OnLeave", function() GameTooltip:Hide() end)
    o:Hide()
    overlays[e.key] = o
    return o
end

function S:OnMoveMode(on)
    local show = on and DB().enabled and DB().showBlizz
    for _, e in ipairs(order) do
        local o = overlays[e.key]
        if show and Active(e) then
            o = o or BuildOverlay(e)
            o:Show()
            SyncOverlay(e)
        elseif o then
            if o.moving then
                o:StopMovingOrSizing()
                o.moving = false
                o:SetScript("OnUpdate", nil)
            end
            o:Hide()
        end
    end
end

function S:OnMoveLook()
    for _, e in ipairs(order) do
        local o = overlays[e.key]
        if o and o:IsShown() then OverlayLook(e) end
    end
end

---------------------------------------------------------------------------
-- Manejo de cada elemento (lo usan el modo mover y la configuracion)
---------------------------------------------------------------------------
local function KeepPlace(e, d)
    -- Al cambiar escala u ocultar, que quede donde esta
    if not d.pos then
        local x, y = TargetXY(e)
        if x then d.pos = { e.point, x, y } end
    end
end

local function MakeHandle(e)
    local h = { label = e.label, noHide = e.noHide, entry = e }
    function h:Locked() return Locked(e) end
    function h:IsAvailable() return Active(e) and DB().showBlizz end
    function h:SetSelected() OverlayLook(e) end
    function h:Nudge(dx, dy)
        if Locked(e) then return end
        local d = Ensure(e)
        KeepPlace(e, d)
        if not d.pos then return end
        d.pos[2] = d.pos[2] + dx
        d.pos[3] = d.pos[3] + dy
        ApplyEntry(e)
        SyncOverlay(e)
    end
    function h:GetScale() local d = Data(e); return d and d.scale or 1 end
    function h:SetScale(v)
        if Locked(e) then return end
        local d = Ensure(e)
        KeepPlace(e, d)
        d.scale = (math.abs(v - 1) > 0.001) and v or nil
        ApplyEntry(e)
        SyncOverlay(e)
    end
    function h:GetAlpha() local d = Data(e); return d and d.alpha or 1 end
    function h:SetAlpha(v)
        if Locked(e) then return end
        local d = Ensure(e)
        d.alpha = (v < 0.999) and v or nil
        ApplyEntry(e)
    end
    function h:GetHidden() local d = Data(e); return d and d.hide end
    function h:SetHidden(v)
        if Locked(e) or e.noHide then return end
        local d = Ensure(e)
        d.hide = v and true or nil
        ApplyEntry(e)
        OverlayLook(e)
    end
    function h:Reset()
        if Locked(e) then
            H:Print(e.label .. ": se puede restablecer al salir de combate.")
            return
        end
        H.db.blizz[e.key] = nil
        S:ApplyAll()
        SyncOverlay(e)
    end
    return h
end

function S:Handle(key)
    return handles[key]
end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
function S:Create()
    self.hidden = CreateFrame("Frame", "ForeverHUDHiddenParent", UIParent)
    self.hidden:Hide()

    for _, e in ipairs(order) do handles[e.key] = MakeHandle(e) end

    local function OnMoved()
        if not applying then S:Schedule() end
    end
    for _, e in ipairs(order) do
        if e.hook ~= false then
            local frames = { Target(e) }
            for _, f in ipairs(Names(e.delta)) do frames[#frames + 1] = f end
            for _, f in ipairs(frames) do
                if f then hooksecurefunc(f, "SetPoint", OnMoved) end
            end
        end
    end
    for _, fn in ipairs({
        "UIParent_ManageFramePositions", "ShapeshiftBar_Update", "PetActionBar_Update",
        "MultiActionBar_Update", "ReputationWatchBar_Update", "MoveMicroButtons",
    }) do
        if type(_G[fn]) == "function" then hooksecurefunc(fn, OnMoved) end
    end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("UNIT_EXITED_VEHICLE")
    ev:RegisterEvent("UPDATE_CHAT_WINDOWS")
    ev:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_REGEN_ENABLED" then
            if pending then
                pending = false
                S:ApplyAll()
            end
        elseif event == "UNIT_EXITED_VEHICLE" then
            if unit == "player" then driver:Show() end
        else
            driver:Show()
        end
    end)

    self.created = true
end

function S:Refresh()
    self:ApplyAll()
end

---------------------------------------------------------------------------
-- Configuracion (pagina "Pantalla")
---------------------------------------------------------------------------
local GROUPS = { Barras = "Barras", Marcos = "Marcos", Combate = "Combate", Interfaz = "Interfaz", Avisos = "Avisos" }

local function EntryOptions()
    local opts = {}
    for _, e in ipairs(order) do
        if Exists(e) then
            local text = "|cff999999" .. (GROUPS[e.group] or e.group) .. ":|r " .. e.label
            if Has(e) then text = text .. " |cffe6c34c*|r" end
            if e.inactive and e.inactive() then
                opts[#opts + 1] = { text = text .. " |cff777777(lo acomodan las barras apiladas)|r" }
            else
                opts[#opts + 1] = { text = text, value = e.key }
            end
        end
    end
    return opts
end

function S:BuildPage(C, p)
    local function Sel() return C.screenSel and handles[C.screenSel] end
    local y = 0
    C:Header(p, 0, y, "Mover todo lo de la pantalla")
    y = y - 24
    C:Check(p, 0, y, "Mover también los marcos de Blizzard",
        function() return DB().enabled end,
        function(v) DB().enabled = v; H:ApplyAll() end,
        "Barras de acción, minimapa, marcos de unidad, buffs, misiones, chat, menú, bolsas, experiencia, avisos... Apagado, todo vuelve a su lugar.")
    C:Check(p, 270, y, "Grilla con imán",
        function() return H.db.moveSnap end,
        function(v) H.db.moveSnap = v end,
        "Al soltar un elemento cerca de una línea de la grilla o del borde de la pantalla, se pega.")
    y = y - 26
    C:Check(p, 0, y, "Mostrar sus recuadros en el modo mover",
        function() return DB().showBlizz end,
        function(v) DB().showBlizz = v; if H.moveMode then H:SetMoveMode(true) end end)
    y = y - 36

    C:Header(p, 0, y, "Elemento")
    y = y - 24
    local dd = C:Dropdown(p, 0, y, "Elegí qué ajustar (* = cambiado)", 240, EntryOptions,
        function() return C.screenSel end,
        function(v) C.screenSel = v; C:RefreshAll() end)
    dd.emptyText = "Elegí un elemento"
    local status = C:Text(p, 290, y - 18, "", 180)
    p.widgets[#p.widgets + 1] = {
        Refresh = function()
            local h = Sel()
            if not h then status:SetText(""); return end
            local e = h.entry
            local d = Data(e)
            local txt = Has(e) and ((d.pos and "Movido" or "Cambiado") .. (d.hide and ", oculto" or "")) or "En su lugar original"
            if e.protected then txt = txt .. "\n|cffff9090No se toca en combate.|r" end
            if e.note then txt = txt .. "\n|cff999999" .. e.note .. "|r" end
            status:SetText(txt)
        end,
    }
    y = y - 58
    C:Slider(p, 0, y, "Escala", 0.5, 2, 0.05,
        function() local h = Sel(); return h and h:GetScale() or 1 end,
        function(v) local h = Sel(); if h then h:SetScale(v); C:RefreshAll() end end,
        function(v) return string.format("%.2f", v) end)
    C:Slider(p, 230, y, "Transparencia", 0.1, 1, 0.05,
        function() local h = Sel(); return h and h:GetAlpha() or 1 end,
        function(v) local h = Sel(); if h then h:SetAlpha(v); C:RefreshAll() end end,
        function(v) return floor(v * 100 + 0.5) .. "%" end)
    y = y - 54
    C:Check(p, 0, y, "Ocultar",
        function() local h = Sel(); return h and h:GetHidden() end,
        function(v) local h = Sel(); if h then h:SetHidden(v); C:RefreshAll() end end,
        "Lo saca de la pantalla hasta que lo vuelvas a mostrar (el chat no se puede ocultar).")
    C:Button(p, 230, y, 200, "Volver a su lugar original", function()
        local h = Sel()
        if h then h:Reset(); C:RefreshAll() end
    end)
    y = y - 38

    C:Header(p, 0, y, "Todo")
    y = y - 28
    C:Button(p, 0, y, 140, "Modo mover", function() H:SetMoveMode(true) end,
        "También: /fhud mover o clic derecho en el botón del minimapa.")
    C:Button(p, 150, y, 170, "Restablecer todo", function()
        C:Confirm("¿Devolver TODO a su lugar original? (ForeverHUD y los marcos de Blizzard que moviste)",
            function() H:ResetPositions(); C:RefreshAll() end)
    end)
    y = y - 40

    C:Header(p, 0, y, "Copiar las posiciones de otro personaje")
    y = y - 24
    local pd = C:Dropdown(p, 0, y, "Copiar desde", 220,
        function()
            local opts = {}
            for _, prof in ipairs(H:StoredProfiles()) do opts[#opts + 1] = { text = prof.key, value = prof.key } end
            if #opts == 0 then opts[1] = { text = "(no hay otros personajes todavía)" } end
            return opts
        end,
        function() return C.screenProfile end,
        function(v) C.screenProfile = v end)
    pd.emptyText = "Elegí un personaje"
    C:Button(p, 270, y - 14, 170, "Copiar posiciones", function()
        local key = C.screenProfile
        if not key then H:Print("primero elegí un personaje de la lista."); return end
        C:Confirm("¿Copiar dónde está cada cosa desde " .. key .. "? (el resto de la configuración no cambia)",
            function() H:CopyPositionsFrom(key) end)
    end)
    y = y - 50
    C:Text(p, 0, y, "En combate, las barras de acción, los marcos de unidad y el grupo no se pueden tocar: " ..
        "los cambios se aplican al salir de combate.")
end

function S:ConfigPages()
    return { { key = "screen", title = "Pantalla", build = function(C, p) S:BuildPage(C, p) end } }
end
