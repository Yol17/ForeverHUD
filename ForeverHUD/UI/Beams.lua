-- ForeverHUD - UI\Beams.lua
-- (v1.69) Rayos de luz y flecha para encontrar lo que buscás.
--
-- Rayos (estilos A, B y C de la maqueta): una columna de luz sobre la placa de
-- nombre de los enemigos y PNJ que te interesan: objetivos de tus misiones
-- (de la base de Questie, con el color y el número de la misión en el mapa),
-- raros, élites y jefes, los nombres de tu lista y tu objetivo. Cada tipo con
-- su estilo y su color.
--   A: pilar fino.  B: columna ancha con aro en el suelo.  C: pilar con ícono
--   arriba y el motivo al lado (progreso de la misión, "Raro", "Tu lista"...).
--
-- Flecha (estilo D): en 3.3.5a un addon no puede saber dónde están en la
-- pantalla las plantas, las menas, los cofres ni los objetos del suelo (no
-- tienen placa). Para eso, una flecha que apunta al lugar conocido más cercano
-- (base de Recolección y objetivos de misiones de QuestPins) con los metros.
-- Al llegar cerca pasa sola al siguiente; clic en la flecha para saltearlo.
--
-- Las placas en 3.3.5a son hijos sin nombre de WorldFrame (ver Nameplates.lua).
-- El rayo es hijo de la placa: aparece y desaparece con ella y la sigue. Se
-- dibuja en la capa del mundo (abajo de toda la interfaz) y se ve a través de
-- las paredes, porque la placa también.

local H = ForeverHUD
local F = {}
H:RegisterFeature("beams", F)

local floor, format, max, min = math.floor, string.format, math.max, math.min
local sin, cos, atan2, sqrt, pi = math.sin, math.cos, math.atan2, math.sqrt, math.pi

local MEDIA = "Interface\\AddOns\\ForeverHUD\\Media\\"
local BEAM_TEX, RING_TEX = MEDIA .. "Beam", MEDIA .. "BeamRing"
local DOT_TEX, ARROW_TEX = MEDIA .. "Dot", MEDIA .. "Arrow"
local BORDER_TEX = "Interface\\Tooltips\\Nameplate-Border"

-- Orden de prioridad: si un bicho entra en dos, gana el primero
local CATS = { "list", "rare", "quest", "elite", "target" }
local CAT_NAME = {
    list = "Tu lista", rare = "Raros", quest = "Objetivos de misiones",
    elite = "Élites y jefes", target = "Tu objetivo",
}
local CAT_ICON = {
    list = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7",
    rare = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
    elite = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
    target = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6",
}
local STYLES = {
    { value = "A", text = "A: pilar fino" },
    { value = "B", text = "B: columna con aro" },
    { value = "C", text = "C: pilar con ícono" },
}

-- Flecha: tipos de destino (los números 1 a 4 son los de la base de Recolección)
local KINDS = { "quest", "turnin", "ore", "herb", "chest", "fish" }
local KIND_NUM = { ore = 1, herb = 2, chest = 3, fish = 4 }
local KIND_NAME = {
    quest = "Objetivos de misiones", turnin = "Entregas de misiones", ore = "Minerales",
    herb = "Hierbas", chest = "Cofres", fish = "Bancos de peces",
}

H.defaults.beams = {
    enabled = true,
    plates = true,         -- prende las placas de enemigos (V) mientras haya rayos
    friends = false,       -- y las de aliados (Shift+V), para PNJ de misión amistosos
    cats = {
        quest  = { on = true,  style = "C", color = { 1, 0.82, 0.1 } },
        rare   = { on = true,  style = "B", color = { 0.72, 0.5, 1 } },
        elite  = { on = false, style = "A", color = { 0.55, 0.45, 1 } },
        list   = { on = true,  style = "B", color = { 1, 0.25, 0.2 } },
        target = { on = false, style = "A", color = { 1, 1, 1 } },
    },
    questColor = true,     -- misiones con el color de la misión en el mapa
    list = {},             -- [nombre en minúsculas] = nombre como se escribió
    partial = false,       -- "lobo" marca a todos los que tengan "lobo" en el nombre
    rares = {},            -- raros que ya viste (se anotan al apuntarlos o pasar el mouse)
    width = 16,
    height = 240,
    below = 40,            -- cuánto baja el rayo desde la placa (hacia los pies)
    alpha = 0.85,
    pulse = true,
    pulseSpeed = 1,
    ringSize = 56,
    iconSize = 20,
    label = true,          -- texto al lado del ícono (estilo C)
    labelSize = 11,
    max = 15,              -- rayos a la vez como mucho
    hideCombat = false,
    hideInstance = false,
    arrow = {
        enabled = true,
        quest = true, turnin = true, ore = true, herb = true, chest = false, fish = false,
        onlyCan = true,    -- minerales y hierbas solo si te da la profesión
        colors = {
            quest = { 1, 0.82, 0.1 }, turnin = { 1, 0.95, 0.4 }, ore = { 1, 0.55, 0.2 },
            herb = { 0.45, 0.85, 0.3 }, chest = { 0.35, 0.65, 1 }, fish = { 0.3, 0.85, 0.85 },
        },
        size = 46,
        name = true,
        dist = true,
        icon = true,
        textSize = 12,
        reach = 12,        -- metros: al llegar así de cerca pasa al siguiente
        skipMin = 5,       -- minutos que no vuelve a llevarte a un lugar visitado
        maxDist = 0,       -- 0: sin límite
        hideCombat = true,
    },
}
H.defaults.pos.beamArrow = { "CENTER", "CENTER", 0, 190 }
H.defaults.pos.beams = { "CENTER", "CENTER", -260, 60 }

local function DB() return H.db.beams end
local function AD() return H.db.beams.arrow end

local function Err(where, err)
    -- un mismo error se avisa como mucho cada 30 s
    F.errAt = F.errAt or {}
    local k = where .. tostring(err)
    local now = GetTime()
    if (F.errAt[k] or 0) > now then return end
    F.errAt[k] = now + 30
    H:Print("|cffff4040ERROR en rayos (" .. where .. "):|r " .. tostring(err))
end

---------------------------------------------------------------------------
-- Un rayo (se usa en las placas y en la muestra del modo mover)
---------------------------------------------------------------------------
local function Tex(b, layer, path)
    local t = b:CreateTexture(nil, layer)
    t:SetTexture(path)
    t:SetBlendMode("ADD")
    return t
end

local function NewBeam(parent)
    local b = CreateFrame("Frame", nil, parent)
    b:EnableMouse(false)
    b.glow = Tex(b, "BACKGROUND", BEAM_TEX)
    b.ring = Tex(b, "BACKGROUND", RING_TEX)
    b.mid = Tex(b, "BORDER", BEAM_TEX)
    b.core = Tex(b, "ARTWORK", BEAM_TEX)
    -- ícono del estilo C: disco con número (misiones) o marca
    b.badge = CreateFrame("Frame", nil, b)
    b.badge.bg = b.badge:CreateTexture(nil, "ARTWORK")
    b.badge.bg:SetAllPoints(b.badge)
    b.badge.bg:SetTexture(DOT_TEX)
    b.badge.ic = b.badge:CreateTexture(nil, "OVERLAY")
    b.badge.ic:SetAllPoints(b.badge)
    b.badge.num = b.badge:CreateFontString(nil, "OVERLAY")
    b.badge.num:SetPoint("CENTER", b.badge, "CENTER", 0, 0)
    b.badge.num:SetFont(H.FONT, 10, "OUTLINE")
    b.label = b:CreateFontString(nil, "OVERLAY")
    b.label:SetPoint("LEFT", b.badge, "RIGHT", 4, 0)
    b.label:SetFont(H.FONT, 11, "OUTLINE")
    b:Hide()
    return b
end

-- Dibuja el rayo con un estilo; info = { cat, n, label } (n: número de la misión)
local function Draw(b, style, color, info)
    local db = DB()
    local W, Hgt, below = db.width, db.height, db.below
    local r, g, bl = color[1], color[2], color[3]
    local total = Hgt + below
    local function col(t, w, a)
        t:ClearAllPoints()
        t:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
        t:SetWidth(max(1, w))
        t:SetHeight(total)
        t:SetVertexColor(r, g, bl, a)
        t:Show()
    end
    b:SetWidth(max(W * 3.4, db.ringSize, 10))
    b:SetHeight(total + db.iconSize + 6)
    if style == "B" then
        col(b.core, W * 0.5, 1)
        col(b.mid, W * 1.4, 0.55)
        col(b.glow, W * 3.2, 0.32)
        b.ring:ClearAllPoints()
        b.ring:SetPoint("CENTER", b, "BOTTOM", 0, 2)
        b.ring:SetWidth(db.ringSize)
        b.ring:SetHeight(max(6, db.ringSize * 0.32))
        b.ring:SetVertexColor(r, g, bl, 0.9)
        b.ring:Show()
    else
        col(b.core, W * 0.35, 1)
        col(b.mid, W, style == "C" and 0.45 or 0.55)
        b.glow:Hide()
        b.ring:Hide()
    end
    if style == "C" then
        local s = db.iconSize
        local bd = b.badge
        bd:ClearAllPoints()
        bd:SetPoint("CENTER", b, "BOTTOM", 0, total * 0.62)
        bd:SetWidth(s); bd:SetHeight(s)
        local icon = info and CAT_ICON[info.cat]
        if icon then
            bd.bg:Hide()
            bd.ic:SetTexture(icon)
            if info.cat == "elite" then bd.ic:SetTexCoord(0, 1, 0, 1) end
            bd.ic:Show()
            bd.num:SetText("")
        else
            bd.ic:Hide()
            bd.bg:SetVertexColor(r, g, bl, 1)
            bd.bg:Show()
            bd.num:SetFont(H.FONT, max(8, floor(s * 0.55)), "OUTLINE")
            bd.num:SetText(info and info.n or "!")
        end
        bd:Show()
        local txt = db.label and info and info.label
        if txt and txt ~= "" then
            b.label:SetFont(H.FONT, db.labelSize, "OUTLINE")
            b.label:SetTextColor(r * 0.5 + 0.5, g * 0.5 + 0.5, bl * 0.5 + 0.5)
            b.label:SetText(txt)
            b.label:Show()
        else
            b.label:Hide()
        end
    else
        b.badge:Hide()
        b.label:Hide()
    end
    b.style, b.cr, b.cg, b.cb = style, r, g, bl
end

---------------------------------------------------------------------------
-- Placas: reconocerlas y leerlas
---------------------------------------------------------------------------
local plates = {}          -- placa -> { beam = rayo o nil }
local lastChildren = 0

local function IsPlate(f)
    if plates[f] then return true end
    if f:GetName() then return false end
    if H.IsNameplate and H.IsNameplate(f) then return true end -- ya tiene el estilo dorado
    local r = select(2, f:GetRegions())
    return r and r.GetObjectType and r:GetObjectType() == "Texture" and r:GetTexture() == BORDER_TEX
end

local function Scan()
    local n = WorldFrame:GetNumChildren()
    if n == lastChildren then return end
    lastChildren = n
    local kids = { WorldFrame:GetChildren() }
    for i = 1, #kids do
        local f = kids[i]
        if not plates[f] and IsPlate(f) then
            plates[f] = {}
            -- las placas se reciclan: al aparecer para otro bicho se mira de nuevo enseguida
            f:HookScript("OnShow", function() F.platesNow = true end)
        end
    end
end

-- regiones: brillo, borde, borde del casteo, escudo, ícono, resaltado, nombre, nivel, jefe, marca, élite
local function PlateParts(f)
    local _, _, _, _, _, _, name, level, boss, _, elite = f:GetRegions()
    return name, level, boss, elite
end

local function Lower(s) return s and s:lower() end

local function InList(name)
    local db = DB()
    local l = Lower(name)
    if not l then return false end
    if db.list[l] then return true end
    if db.partial then
        for k in pairs(db.list) do
            if k ~= "" and l:find(k, 1, true) then return true end
        end
    end
    return false
end

-- Progreso "3/8" del renglón del registro
local function Progress(b)
    if not b or not b[1] then return nil end
    return b[1]:match("(%d+%s*/%s*%d+)%s*$") or b[1]:match("(%d+%s*/%s*%d+)")
end

-- ¿Qué rayo le toca a esta placa? Devuelve la categoría y la info del estilo C
local function Classify(f)
    local db = DB()
    local nameR, _, boss, elite = PlateParts(f)
    local name = nameR and nameR:GetText()
    if not name or name == "" then return end
    local cats = db.cats
    for _, c in ipairs(CATS) do
        local cd = cats[c]
        if cd and cd.on then
            if c == "list" then
                if InList(name) then return c, { cat = c, label = "Tu lista" } end
            elseif c == "rare" then
                if db.rares[name] then return c, { cat = c, label = "Raro" } end
            elseif c == "quest" then
                local q = H.QuestBeamInfo and H.QuestBeamInfo(name)
                if q then
                    local prog = Progress(q.b)
                    return c, { cat = c, n = q.n, label = prog or "Misión", color = q.color }
                end
            elseif c == "elite" then
                local isBoss = boss and boss:IsShown()
                if isBoss or (elite and elite:IsShown()) then
                    return c, { cat = c, label = isBoss and "Jefe" or "Élite" }
                end
            elseif c == "target" then
                if UnitExists("target") and f:GetAlpha() >= 0.99 and name == UnitName("target") then
                    return c, { cat = c, label = "Tu objetivo" }
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Rayos en las placas
---------------------------------------------------------------------------
local shownBeams = {}      -- rayos que se ven ahora (para el pulso)

local function Blocked()
    local db = DB()
    if not db.enabled then return true end
    if db.hideCombat and (InCombatLockdown() or UnitAffectingCombat("player")) then return true end
    if db.hideInstance then
        local inside = IsInInstance()
        if inside then return true end
    end
    return false
end

local function HideAll()
    for _, p in pairs(plates) do if p.beam then p.beam:Hide() end end
    wipe(shownBeams)
end

local function UpdatePlates()
    Scan()
    wipe(shownBeams)
    if Blocked() then HideAll(); return end
    local db = DB()
    local count = 0
    for f, p in pairs(plates) do
        local cat, info
        if f:IsShown() and count < db.max then cat, info = Classify(f) end
        if cat then
            count = count + 1
            local b = p.beam
            if not b then
                b = NewBeam(f)
                b:SetFrameLevel(max(0, f:GetFrameLevel() - 1))
                p.beam = b
            end
            local cd = db.cats[cat]
            local color = cd.color
            if cat == "quest" and db.questColor and info.color then color = info.color end
            Draw(b, cd.style, color, info)
            b:ClearAllPoints()
            b:SetPoint("BOTTOM", f, "CENTER", 0, -db.below)
            b:Show()
            shownBeams[#shownBeams + 1] = b
        elseif p.beam then
            p.beam:Hide()
        end
    end
end

-- Pulso: la luz respira (1 = sin pulso)
local function Pulse(now)
    local db = DB()
    local k = 1
    if db.pulse then k = 0.72 + 0.28 * sin(now * db.pulseSpeed * 2 * pi * 0.6) end
    local a = db.alpha * k
    for i = 1, #shownBeams do shownBeams[i]:SetAlpha(a) end
    if F.demo and F.demo:IsShown() then F.demo:SetAlpha(a) end
end

---------------------------------------------------------------------------
-- Prender las placas solas (y devolverlas como estaban)
---------------------------------------------------------------------------
local function SetPlateCVar(cvar, on, fnOn, fnOff)
    local cur = GetCVar(cvar)
    if cur == nil then
        -- sin la variable: las funciones de la tecla V
        local fn = on and _G[fnOn] or _G[fnOff]
        if fn then pcall(fn) end
        return
    end
    if (cur == "1") == on then return end
    local ok = pcall(SetCVar, cvar, on and "1" or "0")
    if not ok then
        local fn = on and _G[fnOn] or _G[fnOff]
        if fn then pcall(fn) end
    end
end

local function ApplyPlates()
    local db = DB()
    db.platesPrev = db.platesPrev or {}
    local want = db.enabled and db.plates
    if want then
        if db.platesPrev.e == nil then
            db.platesPrev.e = GetCVar("nameplateShowEnemies") or "0"
        end
        SetPlateCVar("nameplateShowEnemies", true, "ShowNameplates", "HideNameplates")
        if db.friends then
            if db.platesPrev.f == nil then db.platesPrev.f = GetCVar("nameplateShowFriends") or "0" end
            SetPlateCVar("nameplateShowFriends", true, "ShowFriendNameplates", "HideFriendNameplates")
        elseif db.platesPrev.f ~= nil then
            SetPlateCVar("nameplateShowFriends", db.platesPrev.f == "1", "ShowFriendNameplates", "HideFriendNameplates")
            db.platesPrev.f = nil
        end
    else
        -- se apagó: vuelven como estaban antes de prenderlas
        if db.platesPrev.e ~= nil then
            SetPlateCVar("nameplateShowEnemies", db.platesPrev.e == "1", "ShowNameplates", "HideNameplates")
            db.platesPrev.e = nil
        end
        if db.platesPrev.f ~= nil then
            SetPlateCVar("nameplateShowFriends", db.platesPrev.f == "1", "ShowFriendNameplates", "HideFriendNameplates")
            db.platesPrev.f = nil
        end
    end
end

---------------------------------------------------------------------------
-- Raros: se anotan al apuntarlos o pasarles el mouse
---------------------------------------------------------------------------
local function NoteRare(unit)
    if not UnitExists(unit) or UnitIsPlayer(unit) then return end
    local c = UnitClassification(unit)
    if c == "rare" or c == "rareelite" then
        local name = UnitName(unit)
        local db = DB()
        if name and not db.rares[name] then
            db.rares[name] = true
            local n = 0
            for _ in pairs(db.rares) do n = n + 1 end
            if n > 400 then -- tope: se vacía y se empieza de nuevo
                wipe(db.rares)
                db.rares[name] = true
            end
        end
    end
end

---------------------------------------------------------------------------
-- Flecha (estilo D)
---------------------------------------------------------------------------
local arrow                -- marco de la flecha
local dest                 -- destino actual: { x, y, name, sub, kind, color, icon, key }
local cand = { key = nil, at = 0, list = {} }
local visited = {}         -- [clave del lugar] = hasta cuándo no se vuelve
local mapSetAt = 0

-- Gira una textura cuadrada (la imagen apunta hacia arriba) en sentido horario
local function RotateTex(tex, a)
    local c, s = cos(a), sin(a)
    local function P(vx, vy) return 0.5 + vx * c + vy * s, 0.5 - vx * s + vy * c end
    local ulx, uly = P(-0.5, -0.5)
    local llx, lly = P(-0.5, 0.5)
    local urx, ury = P(0.5, -0.5)
    local lrx, lry = P(0.5, 0.5)
    tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

local function MapKey()
    if H.QuestMapKey then return H.QuestMapKey() end
    if not GetCurrentMapAreaID then return nil end
    local id = GetCurrentMapAreaID()
    if not id or id <= 0 then return nil end
    return id * 10 + (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0)
end

local function PlaceKey(key, x, y) return key .. ":" .. floor(x * 1000) .. ":" .. floor(y * 1000) end

-- Junta los lugares posibles del mapa actual (cada 2 s o al cambiar de mapa)
local function BuildCandidates(key)
    local a = AD()
    local list = {}
    if a.quest or a.turnin then
        local pts = H.QuestArrowPoints and H.QuestArrowPoints(key)
        if pts then
            for _, p in ipairs(pts) do
                local kind = p.turnin and "turnin" or "quest"
                if a[kind] then
                    list[#list + 1] = { x = p[1], y = p[2], name = p[3], sub = p.sub, kind = kind,
                        color = (kind == "quest" and p.color) or a.colors[kind], icon = p.icon }
                end
            end
        end
    end
    local want, any = {}, false
    for k, n in pairs(KIND_NUM) do if a[k] then want[n] = true; any = true end end
    if any and H.GatherArrowNodes then
        local nodes = H.GatherArrowNodes(key, want, a.onlyCan)
        if nodes then
            for _, nd in ipairs(nodes) do
                local kind = KINDS[nd[4] + 2]
                list[#list + 1] = { x = nd[1], y = nd[2], name = nd[3], kind = kind, color = a.colors[kind], icon = nd[5] }
            end
        end
    end
    cand.list, cand.key, cand.at = list, key, GetTime()
end

local function ChooseDest()
    local a = AD()
    dest = nil
    if not a.enabled then return end
    if WorldMapFrame and WorldMapFrame:IsShown() then return end -- puede estar mirando otra zona
    local key = MapKey()
    local dims = key and H.QuestMapDims and H.QuestMapDims(key)
    local px, py = GetPlayerMapPosition("player")
    if not dims or not px or (px == 0 and py == 0) then
        local now = GetTime()
        if now - mapSetAt > 3 then mapSetAt = now; SetMapToCurrentZone() end
        return
    end
    local now = GetTime()
    if cand.key ~= key or now - cand.at > 2 or F.candDirty then
        F.candDirty = nil
        BuildCandidates(key)
    end
    local W, Hh = dims[1], dims[2]
    local best, bestD
    local reach = a.reach
    for _, c in ipairs(cand.list) do
        local pk = PlaceKey(key, c.x, c.y)
        if (visited[pk] or 0) < now then
            local dx, dy = (c.x - px) * W, (c.y - py) * Hh
            local d = sqrt(dx * dx + dy * dy)
            if d <= reach then
                visited[pk] = now + a.skipMin * 60  -- llegaste: pasa al siguiente
            elseif not bestD or d < bestD then
                best, bestD = c, d
            end
        end
    end
    if best and (a.maxDist == 0 or bestD <= a.maxDist) then
        dest = best
        dest.key, dest.d = PlaceKey(key, best.x, best.y), bestD
        dest.dims, dest.px, dest.py = dims, px, py
    end
end

local function DrawArrow()
    if not arrow then return end
    local a = AD()
    local inMove = H.moveMode
    if inMove then
        -- muestra para acomodarla
        arrow.tex:SetVertexColor(a.colors.herb[1], a.colors.herb[2], a.colors.herb[3])
        RotateTex(arrow.tex, 0.6)
        arrow.name:SetText(a.name and "Hojaplata" or "")
        arrow.dist:SetText(a.dist and "34 m" or "")
        arrow.icon:SetTexture("Interface\\Icons\\INV_Misc_Herb_10")
        if a.icon then arrow.icon:Show() else arrow.icon:Hide() end
        arrow:Show()
        return
    end
    local hide = not a.enabled or not dest
    if not hide and a.hideCombat and (InCombatLockdown() or UnitAffectingCombat("player")) then hide = true end
    if hide then arrow:Hide(); return end
    local px, py = GetPlayerMapPosition("player")
    if not px or (px == 0 and py == 0) then arrow:Hide(); return end
    local W, Hh = dest.dims[1], dest.dims[2]
    local dx, dy = (dest.x - px) * W, (dest.y - py) * Hh
    local d = sqrt(dx * dx + dy * dy)
    local bearing = atan2(dx, -dy)                         -- desde el norte, horario
    local facing = GetPlayerFacing and GetPlayerFacing() or 0 -- desde el norte, antihorario
    RotateTex(arrow.tex, bearing + facing)
    local c = dest.color or { 1, 0.82, 0 }
    arrow.tex:SetVertexColor(c[1], c[2], c[3])
    arrow.name:SetText(a.name and (dest.name or "") or "")
    arrow.name:SetTextColor(c[1] * 0.4 + 0.6, c[2] * 0.4 + 0.6, c[3] * 0.4 + 0.6)
    local txt = ""
    if a.dist then txt = floor(d + 0.5) .. " m" end
    if a.name and dest.sub and dest.sub ~= "" then txt = (txt ~= "" and (txt .. "  ·  ") or "") .. dest.sub end
    arrow.dist:SetText(txt)
    if a.icon and dest.icon then
        arrow.icon:SetTexture(dest.icon)
        arrow.icon:Show()
    else
        arrow.icon:Hide()
    end
    arrow:Show()
end

local function LayoutArrow()
    if not arrow then return end
    local a = AD()
    local s = a.size
    arrow:SetWidth(s); arrow:SetHeight(s)
    arrow.tex:SetAllPoints(arrow)
    arrow.icon:SetWidth(max(12, floor(s * 0.45))); arrow.icon:SetHeight(max(12, floor(s * 0.45)))
    arrow.icon:ClearAllPoints()
    arrow.icon:SetPoint("RIGHT", arrow, "LEFT", -4, 0)
    arrow.name:SetFont(H.FONT, a.textSize, "OUTLINE")
    arrow.dist:SetFont(H.FONT, max(8, a.textSize - 1), "OUTLINE")
end

local function BuildArrow()
    arrow = CreateFrame("Frame", "ForeverHUDBeamArrow", UIParent)
    arrow:SetFrameStrata("MEDIUM")
    arrow.tex = arrow:CreateTexture(nil, "ARTWORK")
    arrow.tex:SetTexture(ARROW_TEX)
    arrow.icon = arrow:CreateTexture(nil, "ARTWORK")
    arrow.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    arrow.name = arrow:CreateFontString(nil, "OVERLAY")
    arrow.name:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
    arrow.dist = arrow:CreateFontString(nil, "OVERLAY")
    arrow.dist:SetPoint("TOP", arrow.name, "BOTTOM", 0, -2)
    arrow.dist:SetTextColor(0.85, 0.85, 0.85)
    arrow:EnableMouse(true)
    arrow:SetScript("OnMouseUp", function(_, btn)
        if H.moveMode then return end
        if btn == "RightButton" then
            if H.Config and H.Config.Open then H.Config:Open("beamarrow") end
            return
        end
        -- clic izquierdo: saltear este lugar y pasar al siguiente
        if dest then
            visited[dest.key] = GetTime() + AD().skipMin * 60
            local ok, err = pcall(ChooseDest)
            if not ok then Err("flecha", err) end
            DrawArrow()
        end
    end)
    arrow:SetScript("OnEnter", function(self)
        if H.moveMode or not dest then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(dest.name or "?", 1, 0.82, 0)
        GameTooltip:AddLine(KIND_NAME[dest.kind] or "", 0.8, 0.8, 0.8)
        if dest.sub then GameTooltip:AddLine(dest.sub, 1, 1, 1, true) end
        if dest.kind == "ore" or dest.kind == "herb" or dest.kind == "chest" or dest.kind == "fish" then
            GameTooltip:AddLine("Es un lugar donde suele aparecer: puede no estar ahora.", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:AddLine("Clic: saltear y pasar al siguiente", 0.6, 0.9, 0.6)
        GameTooltip:AddLine("Clic derecho: opciones de la flecha", 0.6, 0.9, 0.6)
        GameTooltip:Show()
    end)
    arrow:SetScript("OnLeave", function() GameTooltip:Hide() end)
    arrow:SetPoint("CENTER", UIParent, "CENTER", 0, 190) -- el modo mover la pone en su lugar guardado
    arrow:Hide()
    LayoutArrow()
    local Num, Bool = H.QuickNum, H.QuickBool
    local opts = { page = "beamarrow" }
    if Num and Bool then
        opts.quick = function() return {
            Num(AD, "size", "Tamaño", 24, 96, 2),
            Num(AD, "textSize", "Letra", 8, 18, 1),
            Bool(AD, "name", "Nombre del lugar"),
            Bool(AD, "dist", "Metros"),
            Bool(AD, "icon", "Ícono"),
            Bool(AD, "quest", "Objetivos de misiones"),
            Bool(AD, "ore", "Minerales"),
            Bool(AD, "herb", "Hierbas"),
            Bool(AD, "chest", "Cofres"),
        } end
    end
    H:RegisterMover("beamArrow", "Flecha (rayos)", arrow, function() return AD().enabled end, opts)
end

---------------------------------------------------------------------------
-- Muestra del modo mover: los tres estilos, para configurarlos ahí mismo
---------------------------------------------------------------------------
local DEMO_CAP = { quest = "Misiones", rare = "Raros", list = "Tu lista" }
local function DrawDemo()
    local d = F.demo
    if not d then return end
    local db = DB()
    local cats = { { "quest", { cat = "quest", n = 3, label = "3/8" } }, { "rare", { cat = "rare", label = "Raro" } },
        { "list", { cat = "list", label = "Tu lista" } } }
    local x = -110
    local tallest = 0
    for i, v in ipairs(cats) do
        local b = d.beams[i]
        local cd = db.cats[v[1]]
        Draw(b, cd.style, cd.color, v[2])
        b:ClearAllPoints()
        b:SetPoint("BOTTOM", d, "BOTTOM", x, 36)
        b:Show()
        d.caps[i]:SetText(DEMO_CAP[v[1]] .. " (" .. cd.style .. ")")
        d.caps[i]:ClearAllPoints()
        d.caps[i]:SetPoint("TOP", d, "BOTTOM", x, 16)
        x = x + 110
        tallest = max(tallest, b:GetHeight())
    end
    d:SetWidth(340)
    d:SetHeight(tallest + 40)
end

local function BuildDemo()
    local d = CreateFrame("Frame", "ForeverHUDBeamDemo", UIParent)
    d:SetFrameStrata("BACKGROUND")
    d.beams, d.caps = {}, {}
    for i = 1, 3 do
        d.beams[i] = NewBeam(d)
        local c = d:CreateFontString(nil, "OVERLAY")
        c:SetFont(H.FONT, 10, "OUTLINE")
        c:SetTextColor(1, 0.82, 0)
        d.caps[i] = c
    end
    d:SetWidth(340); d:SetHeight(300)
    d:SetPoint("CENTER", UIParent, "CENTER", -260, 60) -- el modo mover la pone en su lugar guardado
    d:Hide()
    F.demo = d
    local Num, Bool, Cycle = H.QuickNum, H.QuickBool, H.QuickCycle
    local opts = { page = "beams" }
    if Num and Bool and Cycle then
        local function Cat(k) return function() return DB().cats[k] end end
        opts.quick = function() return {
            Num(DB, "width", "Ancho del rayo", 4, 48, 1),
            Num(DB, "height", "Alto del rayo", 60, 520, 10),
            Num(DB, "below", "Largo hacia abajo", 0, 140, 2),
            Num(DB, "alpha", "Brillo", 0.2, 1, 0.05, "dec"),
            Bool(DB, "pulse", "Pulso (la luz respira)"),
            Cycle(Cat("quest"), "style", "Estilo en misiones", STYLES),
            Cycle(Cat("rare"), "style", "Estilo en raros", STYLES),
            Cycle(Cat("list"), "style", "Estilo en tu lista", STYLES),
            Cycle(Cat("elite"), "style", "Estilo en élites", STYLES),
        } end
    end
    H:RegisterMover("beams", "Rayos de luz (muestra)", d, function() return DB().enabled end, opts)
end

---------------------------------------------------------------------------
-- Arranque y bucle
---------------------------------------------------------------------------
local driver = CreateFrame("Frame")
local accPlates, accDest, accDraw = 0, 0, 0

local function OnUpdate(_, el)
    accPlates = accPlates + el
    accDest = accDest + el
    accDraw = accDraw + el
    local ok, err
    if accPlates >= 0.2 or F.platesNow then
        F.platesNow = nil
        accPlates = 0
        ok, err = pcall(UpdatePlates)
        if not ok then Err("placas", err) end
    end
    if accDest >= 0.5 then
        accDest = 0
        ok, err = pcall(ChooseDest)
        if not ok then Err("flecha", err) end
    end
    if accDraw >= 0.04 then
        accDraw = 0
        ok, err = pcall(DrawArrow)
        if not ok then Err("flecha", err) end
        ok, err = pcall(Pulse, GetTime())
        if not ok then Err("pulso", err) end
    end
end

driver:SetScript("OnEvent", function(_, event)
    if event == "UPDATE_MOUSEOVER_UNIT" then
        NoteRare("mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then
        NoteRare("target")
        accPlates = 1
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        if not (WorldMapFrame and WorldMapFrame:IsShown()) then SetMapToCurrentZone() end
        F.candDirty = true
    elseif event == "QUEST_LOG_UPDATE" or event == "SKILL_LINES_CHANGED" then
        F.candDirty = true
    end
end)

function F:Create()
    BuildDemo()
    BuildArrow()
    driver:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    driver:RegisterEvent("PLAYER_TARGET_CHANGED")
    driver:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    driver:RegisterEvent("QUEST_LOG_UPDATE")
    driver:RegisterEvent("SKILL_LINES_CHANGED")
    driver:SetScript("OnUpdate", OnUpdate)
    ApplyPlates()

    H.commands["rayos"] = function(arg)
        local db = DB()
        if arg == "on" then db.enabled = true elseif arg == "off" then db.enabled = false else db.enabled = not db.enabled end
        F:Refresh()
        H:Print("rayos de luz: " .. (db.enabled and "|cff40ff40activados|r" or "|cffff4040desactivados|r"))
    end
    H.commands["rayo"] = function(arg)
        local name = arg and arg:gsub("^%s+", ""):gsub("%s+$", "")
        if not name or name == "" then name = UnitExists("target") and UnitName("target") end
        if not name then
            H:Print("escribí un nombre (/fhud rayo Lobo sarnoso) o apuntá a algo y escribí /fhud rayo.")
            return
        end
        local on = F:ToggleList(name)
        H:Print(on and ("|cffffd100" .. name .. "|r va a tener rayo de luz.") or ("|cffffd100" .. name .. "|r sale de tu lista."))
    end
    H.commands["flecha"] = function()
        local a = AD()
        a.enabled = not a.enabled
        F:Refresh()
        H:Print("flecha: " .. (a.enabled and "|cff40ff40activada|r" or "|cffff4040desactivada|r"))
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud rayos          - prende o apaga los rayos de luz"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud rayo [nombre]  - suma o saca un nombre (o tu objetivo) de tu lista de rayos"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud flecha         - prende o apaga la flecha a materiales y misiones"
end

function F:Refresh()
    ApplyPlates()
    LayoutArrow()
    F.candDirty = true
    accPlates, accDest = 1, 1
    if H.moveMode then DrawDemo() end
end

function F:OnMoveMode(on)
    if on and DB().enabled then
        DrawDemo()
        F.demo:Show()
    elseif F.demo then
        F.demo:Hide()
    end
    if arrow then
        if on and AD().enabled then LayoutArrow(); DrawArrow() else arrow:Hide() end
    end
end

-- Suma o saca un nombre de la lista; devuelve si quedó adentro
function F:ToggleList(name)
    local db = DB()
    local l = Lower(name)
    if db.list[l] then db.list[l] = nil; accPlates = 1; return false end
    db.list[l] = name
    accPlates = 1
    return true
end

function F:ListSorted()
    local out = {}
    for k, v in pairs(DB().list) do out[#out + 1] = { k, v } end
    table.sort(out, function(a, b) return a[1] < b[1] end)
    return out
end

---------------------------------------------------------------------------
-- Páginas de configuración (Mapas y misiones > Rayos de luz y flecha)
---------------------------------------------------------------------------
local function BuildBeams(C, p)
    local function Set(k) return function(v) DB()[k] = v; F:Refresh() end end
    local function Get(k) return function() return DB()[k] end end
    local y = 0
    C:Header(p, 0, y, "Rayos de luz sobre enemigos y PNJ")
    y = y - 24
    C:Check(p, 0, y, "Rayos de luz", Get("enabled"), Set("enabled"),
        "Una columna de luz sobre los bichos y PNJ que te interesan, para verlos de lejos. Sale sobre su placa de nombre, " ..
        "así que se ve a través de las paredes y solo hasta donde el juego muestra las placas. También: /fhud rayos")
    C:Check(p, 250, y, "Prender las placas solas (V)", Get("plates"), Set("plates"),
        "El rayo necesita las placas de nombre. Prendido, las de enemigos se encienden solas; al apagar los rayos vuelven como estaban.")
    y = y - 26
    C:Check(p, 250, y, "También las de aliados (Shift+V)", Get("friends"), Set("friends"),
        "Para los PNJ amistosos de tus misiones (los que tenés que hablar o ayudar). Muestra también las placas de los jugadores aliados.")
    y = y - 32

    C:Header(p, 0, y, "A quién le sale, con qué estilo y color")
    y = y - 22
    C:Text(p, 0, y, "|cff999999A: pilar fino.  B: columna con aro en el suelo.  C: pilar con ícono y el motivo al lado.|r")
    y = y - 18
    local tips = {
        quest = "Los bichos y PNJ que sirven para tus misiones sin terminar (de la base de Questie). El estilo C muestra el número de la misión en el mapa y cuánto te falta.",
        rare = "Los raros que ya viste: se anotan solos cuando los apuntás o les pasás el mouse, y desde ahí tienen rayo cada vez que aparecen.",
        elite = "Los que tienen el dragón de élite o la calavera de jefe en la placa.",
        list = "Los nombres que agregues en la pestaña Mi lista (o con /fhud rayo).",
        target = "Lo que tenés apuntado.",
    }
    local order = { "quest", "rare", "elite", "list", "target" }
    for _, k in ipairs(order) do
        local function CD() return DB().cats[k] end
        C:Check(p, 0, y, CAT_NAME[k], function() return CD().on end, function(v) CD().on = v; F:Refresh() end, tips[k])
        C:Dropdown(p, 210, y + 4, "", 130, STYLES, function() return CD().style end,
            function(v) CD().style = v; F:Refresh() end, "Estilo del rayo para " .. CAT_NAME[k]:lower() .. ".")
        C:Color(p, 400, y, "Color", function() return CD().color end, function(c) CD().color = c; F:Refresh() end)
        y = y - 30
    end
    C:Check(p, 20, y, "Misiones con el color de la misión en el mapa", Get("questColor"), Set("questColor"),
        "Cada misión tiene su color en el mapa del mundo; el rayo usa el mismo. Apagado, todas con el color de arriba.")
    y = y - 32

    C:Header(p, 0, y, "Cómo se ven")
    y = y - 24
    C:Slider(p, 0, y, "Ancho", 4, 48, 1, Get("width"), Set("width"), nil, 150)
    C:Slider(p, 170, y, "Alto", 60, 520, 10, Get("height"), Set("height"), nil, 150,
        "Cuánto sube el rayo desde la placa.")
    C:Slider(p, 340, y, "Largo hacia abajo", 0, 140, 2, Get("below"), Set("below"), nil, 150,
        "La placa está arriba de la cabeza: esto baja el rayo hacia los pies (y el aro del estilo B).")
    y = y - 46
    C:Slider(p, 0, y, "Brillo", 0.2, 1, 0.05, Get("alpha"), Set("alpha"), function(v) return floor(v * 100 + 0.5) .. "%" end, 150,
        "Más bajo, el rayo es más transparente y tapa menos.")
    C:Slider(p, 170, y, "Tamaño del aro (B)", 20, 140, 2, Get("ringSize"), Set("ringSize"), nil, 150)
    C:Slider(p, 340, y, "Tamaño del ícono (C)", 12, 40, 1, Get("iconSize"), Set("iconSize"), nil, 150)
    y = y - 46
    C:Check(p, 0, y, "Pulso (la luz respira)", Get("pulse"), Set("pulse"),
        "El brillo sube y baja despacio, para que el rayo se note más.")
    C:Slider(p, 170, y + 6, "Velocidad del pulso", 0.3, 3, 0.1, Get("pulseSpeed"), Set("pulseSpeed"),
        function(v) return format("%.1f", v) end, 150, "Más alto, respira más rápido.")
    y = y - 30
    C:Check(p, 0, y, "Texto al lado del ícono (estilo C)", Get("label"), Set("label"),
        "El motivo del rayo: cuánto falta de la misión (3/8), Raro, Élite, Tu lista.")
    y = y - 34
    C:Header(p, 0, y, "Cuándo")
    y = y - 24
    C:Check(p, 0, y, "Ocultar en combate", Get("hideCombat"), Set("hideCombat"),
        "Mientras peleás no se ven los rayos (vuelven al terminar).")
    C:Check(p, 170, y, "Ocultar en mazmorras y bandas", Get("hideInstance"), Set("hideInstance"),
        "Adentro de una mazmorra o banda no se ven los rayos.")
    C:Slider(p, 380, y + 6, "Como mucho", 1, 40, 1, Get("max"), Set("max"), nil, 110,
        "Rayos a la vez como máximo, para que no se llene la pantalla.")
end

local LIST_ROWS = 7
local function BuildList(C, p)
    local y = 0
    C:Header(p, 0, y, "Mi lista: nombres que siempre tienen rayo")
    y = y - 22
    C:Text(p, 0, y, "Escribí el nombre como aparece en el juego (sin importar mayúsculas) y apretá Agregar, o apuntá a algo y usá " ..
        "\"Agregar mi objetivo\". También: /fhud rayo Nombre.")
    y = y - 34
    local box = CreateFrame("EditBox", "ForeverHUDBeamInput", p, "InputBoxTemplate")
    box:SetWidth(200)
    box:SetHeight(20)
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 6, y)
    box:SetAutoFocus(false)
    box:SetMaxLetters(60)
    local refresh
    local function DoAdd()
        local txt = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if txt ~= "" then
            if not DB().list[Lower(txt)] then F:ToggleList(txt) end
            box:SetText("")
        end
        box:ClearFocus()
        refresh()
    end
    box:SetScript("OnEnterPressed", DoAdd)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    C:Button(p, 216, y + 1, 80, "Agregar", DoAdd)
    C:Button(p, 302, y + 1, 140, "Agregar mi objetivo", function()
        if UnitExists("target") then
            local n = UnitName("target")
            if n and not DB().list[Lower(n)] then F:ToggleList(n) end
        else
            H:Print("primero apuntá a algo.")
        end
        refresh()
    end, "Suma el nombre de lo que tenés apuntado.")
    y = y - 30
    C:Check(p, 0, y, "Coincidencia parcial", function() return DB().partial end, function(v) DB().partial = v; F:Refresh() end,
        "Prendido, \"lobo\" marca a todos los que tengan \"lobo\" en el nombre (Lobo sarnoso, Lobo de las nieves...).")
    y = y - 32

    local offset = 0
    local rows = {}
    for i = 1, LIST_ROWS do
        local ry = y - (i - 1) * 26
        local r = {}
        r.name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", p, "TOPLEFT", 6, ry - 4)
        r.name:SetWidth(340)
        r.name:SetJustifyH("LEFT")
        r.del = C:Button(p, 362, ry, 80, "Quitar", function()
            if r.key then DB().list[r.key] = nil; F:Refresh(); refresh() end
        end)
        rows[i] = r
    end
    local empty = C:Text(p, 0, y - 4, "|cff999999La lista está vacía.|r")
    y = y - LIST_ROWS * 26
    local pageText = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("TOPLEFT", p, "TOPLEFT", 36, y - 4)
    local prev = C:Button(p, 0, y, 26, "<", function() offset = max(0, offset - LIST_ROWS); refresh() end)
    local nextB = C:Button(p, 150, y, 26, ">", function() offset = offset + LIST_ROWS; refresh() end)
    y = y - 34
    C:Header(p, 0, y, "Raros que ya viste")
    y = y - 22
    local rareText = C:Text(p, 0, y, "", 340)
    C:Button(p, 362, y + 4, 80, "Borrar", function()
        C:Confirm("¿Borrar la lista de raros que ya viste? Se vuelven a anotar solos al apuntarlos.", function()
            wipe(DB().rares)
            F:Refresh()
            refresh()
        end)
    end, "Vacía la lista de raros anotados.")

    refresh = function()
        local list = F:ListSorted()
        local n = #list
        if offset >= n and offset > 0 then offset = max(0, floor((n - 1) / LIST_ROWS) * LIST_ROWS) end
        for i, r in ipairs(rows) do
            local e = list[offset + i]
            r.key = e and e[1]
            if e then
                r.name:SetText(e[2]); r.name:Show(); r.del:Show()
            else
                r.name:Hide(); r.del:Hide()
            end
        end
        if n == 0 then empty:Show() else empty:Hide() end
        local pages = max(1, floor((n - 1) / LIST_ROWS) + 1)
        if pages > 1 then
            pageText:SetText(format("Página %d de %d", floor(offset / LIST_ROWS) + 1, pages))
            pageText:Show(); prev:Show(); nextB:Show()
            if offset == 0 then prev:Disable() else prev:Enable() end
            if offset + LIST_ROWS >= n then nextB:Disable() else nextB:Enable() end
        else
            pageText:Hide(); prev:Hide(); nextB:Hide()
        end
        local rn = 0
        for _ in pairs(DB().rares) do rn = rn + 1 end
        rareText:SetText(rn == 0 and "|cff999999Todavía ninguno: se anotan al apuntarlos o pasarles el mouse.|r"
            or format("%d raro%s anotado%s.", rn, rn == 1 and "" or "s", rn == 1 and "" or "s"))
    end
    p.refresh = refresh
    p.widgets[#p.widgets + 1] = { Refresh = function() refresh() end }
end

local function BuildArrowPage(C, p)
    local function Set(k) return function(v) AD()[k] = v; F:Refresh() end end
    local function Get(k) return function() return AD()[k] end end
    local y = 0
    C:Header(p, 0, y, "Flecha a materiales y objetivos de misiones")
    y = y - 24
    C:Check(p, 0, y, "Flecha", Get("enabled"), Set("enabled"),
        "Las plantas, menas, cofres y objetos del suelo no tienen placa, así que no pueden tener rayo. La flecha apunta al lugar conocido " ..
        "más cercano y dice a cuántos metros está. Clic en la flecha: saltear ese lugar. Se mueve con el modo mover. También: /fhud flecha")
    C:Check(p, 250, y, "Ocultar en combate", Get("hideCombat"), Set("hideCombat"),
        "Mientras peleás la flecha no se ve (vuelve al terminar).")
    y = y - 32
    C:Header(p, 0, y, "Qué busca (y su color)")
    y = y - 24
    local tips = {
        quest = "Dónde están los bichos, PNJ y objetos de tus misiones sin terminar (la flecha usa el color de la misión).",
        turnin = "A quién entregar las misiones que ya terminaste.",
        ore = "Vetas de minerales (lugares de la base de Recolección del mapa).",
        herb = "Hierbas (lugares de la base de Recolección del mapa).",
        chest = "Cofres del mundo.",
        fish = "Bancos de peces.",
    }
    for i, k in ipairs(KINDS) do
        local col = (i - 1) % 2
        local x = col * 250
        C:Check(p, x, y, KIND_NAME[k], Get(k), Set(k), tips[k])
        if k ~= "quest" then
            C:Color(p, x + 200, y, "", function() return AD().colors[k] end, function(c) AD().colors[k] = c; F:Refresh() end)
        end
        if col == 1 then y = y - 28 end
    end
    C:Check(p, 0, y, "Minerales y hierbas solo si te da la profesión", Get("onlyCan"), Set("onlyCan"),
        "Saltea los que necesitan más Minería o Herboristería de la que tenés.")
    y = y - 34
    C:Header(p, 0, y, "Cómo se ve")
    y = y - 24
    C:Slider(p, 0, y, "Tamaño", 24, 96, 2, Get("size"), Set("size"), nil, 150)
    C:Slider(p, 170, y, "Letra", 8, 18, 1, Get("textSize"), Set("textSize"), nil, 150)
    y = y - 46
    C:Check(p, 0, y, "Nombre del lugar", Get("name"), Set("name"),
        "Debajo de la flecha: qué hay ahí (Hojaplata, Veta de cobre, el bicho de la misión) y cuánto falta de la misión.")
    C:Check(p, 170, y, "Metros", Get("dist"), Set("dist"), "A cuántos metros está.")
    C:Check(p, 340, y, "Ícono", Get("icon"), Set("icon"), "El ícono de la hierba, el mineral o la misión, a la izquierda.")
    y = y - 34
    C:Header(p, 0, y, "Cómo elige")
    y = y - 24
    C:Slider(p, 0, y, "Pasa al siguiente a (m)", 4, 40, 1, Get("reach"), Set("reach"), nil, 150,
        "Al llegar así de cerca de un lugar, la flecha pasa sola al siguiente.")
    C:Slider(p, 170, y, "No volver por (min)", 1, 30, 1, Get("skipMin"), Set("skipMin"), nil, 150,
        "Los lugares visitados o salteados no se vuelven a marcar por estos minutos (lo que tarda en reaparecer una veta o una hierba).")
    C:Slider(p, 340, y, "Hasta (m, 0 = sin límite)", 0, 2000, 50, Get("maxDist"), Set("maxDist"), nil, 150,
        "Si lo más cercano está más lejos que esto, la flecha no aparece.")
    y = y - 50
    C:Button(p, 0, y, 200, "Volver a marcar todo", function()
        wipe(visited)
        F:Refresh()
        H:Print("la flecha vuelve a tener en cuenta todos los lugares.")
    end, "Olvida los lugares visitados o salteados.")
end

function F:ConfigPages()
    return {
        { key = "beams", title = "Rayos de luz", section = "maps", short = "Rayos", build = BuildBeams },
        { key = "beamlist", title = "Rayos: mi lista", section = "maps", short = "Mi lista", build = BuildList },
        { key = "beamarrow", title = "Flecha a materiales y misiones", section = "maps", short = "Flecha", build = BuildArrowPage },
    }
end
