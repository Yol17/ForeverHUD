-- ForeverHUD_Dungeons - Marks.lua
-- Marcas sobre el mapa (paso 7.2): jefes numerados, entrada, escaleras entre
-- pisos, portales, trash peligroso y notas. Modo editor para corregirlas.
--
-- De donde sale cada marca (gana la primera que exista):
--   1. lo que corregiste vos (/fhud marcar o arrastrando en el editor)
--   2. lo que el addon aprendio solo: al matar a un jefe guarda donde estabas,
--      y al cambiar de piso caminando guarda la escalera en los dos pisos
--   3. los datos fijos (Data\Dungeons.lua)

local D = ForeverHUDDungeons
local H = ForeverHUD
local floor, format, sqrt, abs = math.floor, string.format, math.sqrt, math.abs
local GOLD_HEX = "|cffe6c34c"

-- Instancias donde se cambia de piso volando o con portales (no se aprenden escaleras)
local NO_AUTO_STAIRS = { oculus = true, eyeofeternity = true }
-- Instancias donde se cambia de piso con teletransportadores: se aprenden como portales
local TELEPORTS = { icecrowncitadel = true, ulduar = true }

local pool = { boss = {}, mark = {} }
local layer, editLabel
D.killed = {}   -- [clave de instancia][npc] = true, durante la visita

---------------------------------------------------------------------------
-- Datos guardados
---------------------------------------------------------------------------
local function Store(kind, key)
    local db = D.db
    db[kind] = db[kind] or {}
    db[kind][key] = db[kind][key] or {}
    local t = db[kind][key]
    t.bosses = t.bosses or {}
    t.marks = t.marks or {}
    t.hidden = t.hidden or {}
    return t
end
local function Edits(key) return Store("edits", key) end
local function Auto(key) return Store("auto", key) end

local function Data(inst) return D.data and D.data[inst.key] or { bosses = {}, marks = {} } end

-- Jefes con su ubicacion efectiva
function D:Bosses(inst)
    local list = {}
    local e, a = Edits(inst.key), Auto(inst.key)
    for i, b in ipairs(Data(inst).bosses) do
        local pos = e.bosses[i] or a.bosses[i]
        local src = e.bosses[i] and "edit" or (a.bosses[i] and "auto" or "data")
        list[i] = {
            index = i, data = b, name = b.name, heroic = b.heroic,
            approx = (src == "data") and b.approx or nil, src = src,
            floor = D:Alias(inst, pos and pos.floor or b.floor),
            x = pos and pos.x or b.x, y = pos and pos.y or b.y,
        }
    end
    -- Marcas extra del mismo jefe en otros pisos (vista general, otra fase)
    for i, b in ipairs(Data(inst).bosses) do
        if b.alt then
            for _, a2 in ipairs(b.alt) do
                list[#list + 1] = { index = i, data = b, name = b.name, heroic = b.heroic, src = "data", extra = true,
                    label = a2.label, floor = a2.floor, x = a2.x, y = a2.y }
            end
        end
    end
    return list
end

-- Marcas (entrada, escaleras, portales, trash, notas) con su origen
function D:Marks(inst)
    local list = {}
    local e, a = Edits(inst.key), Auto(inst.key)
    for i, m in ipairs(Data(inst).marks) do
        local id = "d" .. i
        if not e.hidden[id] then
            local pos = e.bosses[id] -- marcas fijas movidas en el editor
            list[#list + 1] = { id = id, src = "data", kind = m.kind, name = m.name, tip = m.tip, to = m.to,
                floor = pos and pos.floor or m.floor, x = pos and pos.x or m.x, y = pos and pos.y or m.y }
        end
    end
    for i, m in ipairs(a.marks) do
        local id = "a" .. i
        if not e.hidden[id] then
            local pos = e.bosses[id]
            list[#list + 1] = { id = id, src = "auto", kind = m.kind, name = m.name, to = m.to,
                floor = pos and pos.floor or m.floor, x = pos and pos.x or m.x, y = pos and pos.y or m.y }
        end
    end
    for i, m in ipairs(e.marks) do
        if not m.deleted then
            list[#list + 1] = { id = "e" .. i, src = "edit", kind = m.kind, name = m.name, tip = m.tip, to = m.to,
                floor = m.floor, x = m.x, y = m.y }
        end
    end
    -- Pisos con el mismo dibujo: se muestran juntos, y las escaleras entre ellos sobran
    if inst.floorAlias then
        local out = {}
        for _, m in ipairs(list) do
            m.floor = D:Alias(inst, m.floor)
            if m.to then m.to = D:Alias(inst, m.to) end
            if not (m.to and m.to == m.floor) then out[#out + 1] = m end
        end
        list = out
    end
    return list
end

---------------------------------------------------------------------------
-- Jefes muertos (por el registro de combate)
---------------------------------------------------------------------------
local function NpcID(guid)
    if not guid or #guid < 12 then return nil end
    return tonumber(guid:sub(9, 12), 16)
end

local function BossDead(inst, b)
    local k = D.killed[inst.key]
    if not k then return false end
    if b.npcs then
        if b.all then
            for _, id in ipairs(b.npcs) do if not k[id] then return false end end
            return true
        end
        for _, id in ipairs(b.npcs) do if k[id] then return true end end
        return false
    end
    return b.npc and k[b.npc] or false
end
D.BossDead = BossDead

local function Dist(ax, ay, bx, by)
    local dx, dy = ax - bx, (ay - by) * 668 / 1002
    return sqrt(dx * dx + dy * dy)
end

-- Tu posicion en % (piso, x, y) si estas en la instancia
function D:PlayerPos(lazy)
    if not self.here then return nil end
    self.SetToCurrent(not lazy)
    if self.CurrentInstance() ~= self.here then return nil end
    local lvl = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 1
    -- Piso 0: zona de la instancia sin mapa propio (por ejemplo, la entrada de Ulduar)
    if lvl == 0 and (GetNumDungeonMapLevels and GetNumDungeonMapLevels() or 0) > 0 then return nil end
    if lvl == 0 then lvl = 1 end
    lvl = self:Alias(self.here, lvl)
    local x, y = GetPlayerMapPosition("player")
    if not x or (x == 0 and y == 0) then return nil end
    return lvl, floor(x * 1000 + 0.5) / 10, floor(y * 1000 + 0.5) / 10
end

local function OnUnitDied(guid)
    local inst = D.here
    if not inst then return end
    local id = NpcID(guid)
    if not id then return end
    local list = Data(inst).bosses
    for i, b in ipairs(list) do
        local match = b.npc == id
        if b.npcs then for _, n in ipairs(b.npcs) do if n == id then match = true end end end
        if match then
            D.killed[inst.key] = D.killed[inst.key] or {}
            D.killed[inst.key][id] = true
            -- Se aprende donde murio (donde estabas vos), si no lo corregiste a mano
            -- y la marca estaba en otro piso o lejos
            if BossDead(inst, b) and not Edits(inst.key).bosses[i] then
                local lvl, x, y = D:PlayerPos()
                if lvl then
                    local cur = D:Bosses(inst)[i]
                    if not cur.x or cur.floor ~= lvl or Dist(cur.x, cur.y, x, y) > 6 then
                        Auto(inst.key).bosses[i] = { floor = lvl, x = x, y = y }
                        H:Print(format("%s: guardé dónde está en el mapa (piso %d, %.1f, %.1f).", b.name, lvl, x, y))
                    end
                end
            end
            if D.cur == inst then D:DrawMarks() end
            if D.OnBossKilled then D:OnBossKilled(inst, i) end
        end
    end
end

---------------------------------------------------------------------------
-- Escaleras aprendidas: al cambiar de piso caminando
---------------------------------------------------------------------------
local last -- { inst, floor, x, y, t }
local function AddStair(inst, fl, x, y, to)
    local a = Auto(inst.key)
    local kind = TELEPORTS[inst.key] and "portal" or "stairs"
    for _, m in ipairs(a.marks) do
        if m.kind == kind and m.floor == fl and m.to == to and Dist(m.x, m.y, x, y) < 5 then return end
    end
    for _, m in ipairs(Data(inst).marks) do
        if (m.kind == kind or m.kind == "portal") and m.floor == fl and (m.to == to or (m.kind == "portal" and not m.to)) and Dist(m.x, m.y, x, y) < 5 then return end
    end
    a.marks[#a.marks + 1] = { kind = kind, floor = fl, x = x, y = y, to = to }
    return true
end

local function Track()
    local inst = D.here
    if not inst then last = nil; return end
    if WorldMapFrame and WorldMapFrame:IsShown() then return end
    local lvl, x, y = D:PlayerPos(true)
    if not lvl then return end
    local now = GetTime()
    if last and last.inst == inst and last.floor ~= lvl and now - last.t < 2.5 and not NO_AUTO_STAIRS[inst.key] then
        local a1 = AddStair(inst, last.floor, last.x, last.y, lvl)
        local a2 = AddStair(inst, lvl, x, y, last.floor)
        if (a1 or a2) and D.cur == inst then D:DrawMarks() end
    end
    last = { inst = inst, floor = lvl, x = x, y = y, t = now }
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
local ICONS = {
    entrance = "Interface\\Icons\\Ability_Hunter_Pathfinding",
    portal   = "Interface\\Icons\\Spell_Arcane_PortalDalaran",
    trash    = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
    note     = "Interface\\Icons\\INV_Misc_Note_01",
}
local KIND_NAME = { entrance = "Entrada / salida", portal = "Portal", trash = "Trash peligroso",
    note = "Nota", stairs = "Escalera" }
local SRC_NAME = { data = nil, auto = "aprendida en el juego", edit = "corregida por vos" }

local function ToPct(f)
    local ui = D.ui
    local cx, cy = f:GetCenter()
    local left, top = ui.child:GetLeft(), ui.child:GetTop()
    if not cx or not left then return nil end
    local x = (cx - left) / ui.pw * 100
    local y = (top - cy) / ui.ph * 100
    if x < 0 then x = 0 elseif x > 100 then x = 100 end
    if y < 0 then y = 0 elseif y > 100 then y = 100 end
    return floor(x * 10 + 0.5) / 10, floor(y * 10 + 0.5) / 10
end

local function Place(f, x, y)
    f:ClearAllPoints()
    f:SetPoint("CENTER", D.ui.child, "TOPLEFT", x / 100 * D.ui.pw, -y / 100 * D.ui.ph)
end

-- Arrastrar en el editor
local function EnableDrag(f, onDrop)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if not D.editMode then return end
        self:StartMoving()
        self.dragging = true
    end)
    f:SetScript("OnDragStop", function(self)
        if not self.dragging then return end
        self:StopMovingOrSizing()
        self.dragging = false
        local x, y = ToPct(self)
        if x then onDrop(self, x, y) end
        D:DrawMarks()
    end)
end

local function Circle(parent, size, r, g, b, a, layerName)
    local t = parent:CreateTexture(nil, layerName or "ARTWORK")
    t:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    t:SetWidth(size)
    t:SetHeight(size)
    t:SetPoint("CENTER", parent, "CENTER", 0, 0)
    t:SetVertexColor(r, g, b, a or 1)
    return t
end

local function GetBossBtn(i)
    if pool.boss[i] then return pool.boss[i] end
    local f = CreateFrame("Button", nil, layer)
    f:SetWidth(24)
    f:SetHeight(24)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f.ring = Circle(f, 24, H.GOLD[1], H.GOLD[2], H.GOLD[3], 1, "BORDER")
    f.inner = Circle(f, 19, 0.08, 0.06, 0.03, 0.95, "ARTWORK")
    f.num = f:CreateFontString(nil, "OVERLAY")
    f.num:SetFont(H.FONT, 12, "OUTLINE")
    f.num:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.cross = f:CreateTexture(nil, "OVERLAY")
    f.cross:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    f.cross:SetWidth(18)
    f.cross:SetHeight(18)
    f.cross:SetPoint("CENTER", f, "CENTER", 0, 0)
    f:SetScript("OnEnter", function(self)
        local b = self.boss
        if not b then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(b.index .. ". " .. b.name, 1, 0.82, 0)
        if b.label then GameTooltip:AddLine(b.label, 0.8, 0.8, 0.8) end
        if b.extra and b.data.floor and b.data.floor ~= D.floor then
            GameTooltip:AddLine("Su sala está en el piso " .. b.data.floor .. " (clic para verlo)", 0.7, 0.7, 0.7)
        end
        if b.heroic then GameTooltip:AddLine("Solo en heroico", 0.75, 0.45, 1) end
        if self.dead then GameTooltip:AddLine("Muerto en esta visita", 0.4, 1, 0.4) end
        if b.approx then GameTooltip:AddLine("Ubicación aproximada: se corrige sola al matarlo", 0.7, 0.7, 0.7, true) end
        if SRC_NAME[b.src] then GameTooltip:AddLine("Ubicación " .. SRC_NAME[b.src], 0.6, 0.8, 1) end
        if D.editMode then
            GameTooltip:AddLine("Editor: arrastrá para moverlo. Clic derecho: volver a la original.", 1, 0.5, 0.5, true)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:SetScript("OnClick", function(self, btn)
        if self.boss and self.boss.extra then
            local f = self.boss.data.floor
            if f and f ~= D.floor then D:ShowFloor(f, true) end
            return
        end
        if D.editMode and btn == "RightButton" and self.boss then
            local key = D.cur.key
            Edits(key).bosses[self.boss.index] = nil
            Auto(key).bosses[self.boss.index] = nil
            H:Print(self.boss.name .. ": volvió a la ubicación original.")
            D:DrawMarks()
        end
    end)
    EnableDrag(f, function(self, x, y)
        if self.boss.extra then return end
        Edits(D.cur.key).bosses[self.boss.index] = { floor = D.floor, x = x, y = y }
    end)
    pool.boss[i] = f
    return f
end

local function GetMarkBtn(i)
    if pool.mark[i] then return pool.mark[i] end
    local f = CreateFrame("Button", nil, layer)
    f:SetWidth(18)
    f:SetHeight(18)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f.bg = Circle(f, 20, 0, 0, 0, 0.7, "BORDER")
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetWidth(16)
    f.icon:SetHeight(16)
    f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(H.FONT, 11, "OUTLINE")
    f.text:SetPoint("LEFT", f, "RIGHT", -2, 0)
    f:SetScript("OnEnter", function(self)
        local m = self.mark
        if not m then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if m.kind == "stairs" then
            GameTooltip:SetText("Escalera al piso " .. m.to, 1, 0.82, 0)
            GameTooltip:AddLine(D:FloorName(D.cur, m.to), 1, 1, 1)
            GameTooltip:AddLine("Clic: ver ese piso", 0.7, 0.7, 0.7)
        else
            GameTooltip:SetText(m.name or KIND_NAME[m.kind] or m.kind, 1, 0.82, 0)
            if m.name and KIND_NAME[m.kind] then GameTooltip:AddLine(KIND_NAME[m.kind], 0.7, 0.7, 0.7) end
            if m.tip then GameTooltip:AddLine(m.tip, 1, 1, 1, true) end
            if m.to then
                GameTooltip:AddLine("Lleva al piso " .. m.to .. ": " .. D:FloorName(D.cur, m.to), 1, 1, 1)
                GameTooltip:AddLine("Clic: ver ese piso", 0.7, 0.7, 0.7)
            end
        end
        if SRC_NAME[m.src] then GameTooltip:AddLine("Marca " .. SRC_NAME[m.src], 0.6, 0.8, 1) end
        if D.editMode then GameTooltip:AddLine("Editor: arrastrá para moverla. Clic derecho: borrarla.", 1, 0.5, 0.5, true) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:SetScript("OnClick", function(self, btn)
        local m = self.mark
        if not m then return end
        if D.editMode and btn == "RightButton" then
            D:DeleteMark(D.cur, m)
            GameTooltip:Hide()
        elseif m.to then
            D:ShowFloor(m.to, true)
        end
    end)
    EnableDrag(f, function(self, x, y)
        local m = self.mark
        local e = Edits(D.cur.key)
        if m.src == "edit" then
            local em = e.marks[tonumber(m.id:sub(2))]
            if em then em.x, em.y, em.floor = x, y, D.floor end
        else
            e.bosses[m.id] = { floor = D.floor, x = x, y = y }
        end
    end)
    pool.mark[i] = f
    return f
end

function D:DeleteMark(inst, m)
    local e = Edits(inst.key)
    if m.src == "edit" then
        local em = e.marks[tonumber(m.id:sub(2))]
        if em then em.deleted = true end
    else
        e.hidden[m.id] = true
    end
    H:Print("marca borrada.")
    self:DrawMarks()
end

local function ShowMarks() return not H.db.dungeons or H.db.dungeons.showMarks ~= false end

function D:DrawMarks()
    if not layer then return end
    local inst, fl = self.cur, self.floor
    local nb, nm = 0, 0
    -- Sin mapa en el cliente (por ejemplo, Onyxia) no se dibujan marcas sobre el fondo negro
    if inst and fl and fl > 0 and ShowMarks() and D:Probe(inst).found ~= false then
        for _, m in ipairs(self:Marks(inst)) do
            if m.floor == fl and m.x then
                nm = nm + 1
                local f = GetMarkBtn(nm)
                f.mark = m
                if m.kind == "stairs" then
                    f.icon:SetTexture(m.to > fl and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
                    f.icon:SetPoint("CENTER", f, "CENTER", 0, m.to > fl and -3 or 3)
                    f.text:SetText(GOLD_HEX .. m.to .. "|r")
                else
                    f.icon:SetTexture(ICONS[m.kind] or ICONS.note)
                    f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
                    f.text:SetText("")
                end
                if m.kind == "trash" then f.icon:SetTexCoord(0, 1, 0, 1) else f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
                if m.kind == "stairs" then f.icon:SetTexCoord(0, 1, 0, 1) end
                Place(f, m.x, m.y)
                f:SetFrameLevel(layer:GetFrameLevel() + 1)
                f:Show()
            end
        end
        for _, b in ipairs(self:Bosses(inst)) do
            if b.floor == fl and b.x then
                nb = nb + 1
                local f = GetBossBtn(nb)
                f.boss = b
                local dead = BossDead(inst, b.data)
                f.dead = dead
                f.num:SetText(b.index)
                if b.heroic then f.num:SetTextColor(0.8, 0.55, 1) else f.num:SetTextColor(1, 0.85, 0.3) end
                f.ring:SetVertexColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
                if dead then f:SetAlpha(0.5); f.cross:Show() else f:SetAlpha(1); f.cross:Hide() end
                if b.approx then f.ring:SetVertexColor(0.6, 0.6, 0.6, 1) end
                Place(f, b.x, b.y)
                f:SetFrameLevel(layer:GetFrameLevel() + 3)
                f:Show()
            end
        end
    end
    for i = nb + 1, #pool.boss do pool.boss[i]:Hide(); pool.boss[i].boss = nil end
    for i = nm + 1, #pool.mark do pool.mark[i]:Hide(); pool.mark[i].mark = nil end
    if editLabel then
        if self.editMode then editLabel:Show() else editLabel:Hide() end
    end
    if self.RefreshPanel then self:RefreshPanel() end
    if self.DrawWorldMap and WorldMapFrame and WorldMapFrame:IsShown() then self:DrawWorldMap() end
end

-- Hace titilar la marca de un jefe (desde el panel)
function D:FlashBoss(index)
    for _, f in ipairs(pool.boss) do
        if f:IsShown() and f.boss and f.boss.index == index and not f.boss.extra then
            if UIFrameFlash then UIFrameFlash(f, 0.2, 0.2, 1.6, true, 0, 0) end
            return
        end
    end
end

function D:BuildMarks()
    local ui = self.ui
    layer = CreateFrame("Frame", nil, ui.child)
    layer:SetAllPoints(ui.child)
    layer:SetFrameLevel(ui.child:GetFrameLevel() + 2)
    -- La flecha y el grupo quedan arriba de las marcas
    ui.over:SetFrameLevel(layer:GetFrameLevel() + 6)
    editLabel = ui.win:CreateFontString(nil, "OVERLAY")
    editLabel:SetFont(H.FONT, 12, "OUTLINE")
    editLabel:SetPoint("LEFT", ui.title, "RIGHT", 12, 0)
    editLabel:SetText("|cffff5050EDITOR|r |cff999999(arrastrá las marcas; /fhud editor para salir)|r")
    editLabel:Hide()
end

---------------------------------------------------------------------------
-- Comandos del editor
---------------------------------------------------------------------------
local KINDS = { entrada = "entrance", salida = "entrance", escalera = "stairs", portal = "portal",
    trash = "trash", nota = "note" }

function D:MarkCommand(arg)
    arg = arg or ""
    local inst = self.here
    if arg == "" or arg == "ayuda" or arg == "help" then
        H:Print("marcar (parado en el lugar, adentro de la instancia):")
        H:Print("  /fhud marcar 3            - el jefe 3 está acá")
        H:Print("  /fhud marcar entrada      - entrada o salida")
        H:Print("  /fhud marcar escalera 2   - escalera que lleva al piso 2")
        H:Print("  /fhud marcar portal Texto - portal (con su nombre)")
        H:Print("  /fhud marcar trash Texto  - trash peligroso (con qué hacer)")
        H:Print("  /fhud marcar nota Texto   - nota libre")
        H:Print("  /fhud marcar borrar       - borra la marca más cercana a vos")
        H:Print("  /fhud editor              - arrastrar marcas en el mapa (clic derecho borra)")
        H:Print("  /fhud exportar            - ver todo lo corregido para pasármelo")
        return
    end
    if not inst then
        H:Print("tenés que estar adentro de una instancia de WotLK para marcar.")
        return
    end
    local lvl, x, y = self:PlayerPos()
    if not lvl then
        H:Print("no pude leer tu posición (cerrá el mapa del mundo y probá de nuevo).")
        return
    end
    local cmd, rest = arg:match("^(%S+)%s*(.-)$")
    local n = tonumber(cmd)
    if n then
        local b = Data(inst).bosses[n]
        if not b then
            H:Print(format("%s tiene %d jefes.", inst.name, #Data(inst).bosses))
            return
        end
        Edits(inst.key).bosses[n] = { floor = lvl, x = x, y = y }
        H:Print(format("%d. %s: piso %d, %.1f, %.1f.", n, b.name, lvl, x, y))
    elseif cmd == "borrar" then
        local best, bd
        for _, m in ipairs(self:Marks(inst)) do
            if m.floor == lvl and m.x then
                local d = Dist(m.x, m.y, x, y)
                if not bd or d < bd then best, bd = m, d end
            end
        end
        if best and bd < 8 then
            self:DeleteMark(inst, best)
        else
            H:Print("no hay ninguna marca cerca tuyo en este piso.")
        end
        return
    elseif KINDS[cmd] then
        local kind = KINDS[cmd]
        local m = { kind = kind, floor = lvl, x = x, y = y }
        if kind == "stairs" then
            m.to = tonumber(rest)
            if not m.to then H:Print("uso: /fhud marcar escalera <piso al que lleva>"); return end
        elseif rest ~= "" then
            if kind == "trash" then m.name = "Trash peligroso"; m.tip = rest else m.name = rest end
        end
        local e = Edits(inst.key)
        e.marks[#e.marks + 1] = m
        H:Print(format("%s marcada: piso %d, %.1f, %.1f.", KIND_NAME[kind], lvl, x, y))
    else
        H:Print("no entendí. /fhud marcar ayuda")
        return
    end
    if self.cur == inst then self:DrawMarks() end
end

function D:ToggleEditor()
    self.editMode = not self.editMode
    if self.editMode then
        if not (self.ui and self.ui.win:IsShown()) then self:Open() end
        H:Print("editor de marcas |cff40ff40activado|r: arrastrá jefes y marcas; clic derecho en una marca la borra y en un jefe lo vuelve a su lugar original. /fhud editor para salir.")
    else
        H:Print("editor de marcas |cffff4040desactivado|r.")
    end
    self:DrawMarks()
end

---------------------------------------------------------------------------
-- Exportar: todo lo corregido y aprendido, para pasarlo a los datos fijos
---------------------------------------------------------------------------
local exportFrame
local function ShowText(title, text)
    if not exportFrame then
        local p = H:Panel(UIParent, 520, 340, 14)
        p:SetFrameStrata("DIALOG")
        p:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        p:EnableMouse(true)
        _G["ForeverHUDDungeonExport"] = p
        tinsert(UISpecialFrames, "ForeverHUDDungeonExport")
        p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        p.title:SetPoint("TOP", p, "TOP", 0, -10)
        local sf = CreateFrame("ScrollFrame", "ForeverHUDDungeonExportScroll", p, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -30)
        sf:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -32, 34)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(470)
        eb:SetScript("OnEscapePressed", function() p:Hide() end)
        eb:SetScript("OnTextChanged", function(self) if self.fixed and self:GetText() ~= self.fixed then self:SetText(self.fixed); self:HighlightText() end end)
        sf:SetScrollChild(eb)
        p.eb = eb
        local n = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        n:SetPoint("BOTTOM", p, "BOTTOM", 0, 12)
        n:SetText("Ctrl+A y Ctrl+C para copiar. Pegámelo en el chat. Escape cierra.")
        local close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -2, -2)
        exportFrame = p
    end
    exportFrame.title:SetText(title)
    exportFrame.eb.fixed = text
    exportFrame:Show()
    exportFrame.eb:SetText(text)
    exportFrame.eb:SetFocus()
    exportFrame.eb:HighlightText()
end

function D:Export()
    local lines = { "-- ForeverHUD marcas v" .. (H.version or "?") }
    local count = 0
    for _, inst in ipairs(self.instances) do
        local e = self.db.edits and self.db.edits[inst.key]
        local a = self.db.auto and self.db.auto[inst.key]
        local out = {}
        local data = Data(inst)
        local bosses = {}
        for i in pairs(data.bosses) do bosses[#bosses + 1] = i end
        table.sort(bosses)
        for _, i in ipairs(bosses) do
            local p = (e and e.bosses[i]) or (a and a.bosses[i])
            if p then
                out[#out + 1] = format("boss %d %s: %d %.1f %.1f (%s)", i, data.bosses[i].name, p.floor, p.x, p.y,
                    (e and e.bosses[i]) and "a mano" or "aprendida")
            end
        end
        if a then
            for _, m in ipairs(a.marks) do
                out[#out + 1] = format("auto %s %d %.1f %.1f%s", m.kind, m.floor, m.x, m.y, m.to and (" -> " .. m.to) or "")
            end
        end
        if e then
            for id, p in pairs(e.bosses) do
                if type(id) == "string" then
                    out[#out + 1] = format("mover %s: %d %.1f %.1f", id, p.floor, p.x, p.y)
                end
            end
            for id in pairs(e.hidden) do out[#out + 1] = "borrar " .. id end
            for _, m in ipairs(e.marks) do
                if not m.deleted then
                    out[#out + 1] = format("nueva %s %d %.1f %.1f%s%s", m.kind, m.floor, m.x, m.y,
                        m.to and (" -> " .. m.to) or "", m.name and (" \"" .. (m.tip or m.name) .. "\"") or "")
                end
            end
        end
        local l = self.db.learned[inst.key]
        if #out > 0 or l then
            lines[#lines + 1] = format("[%s] archivo %s, pisos %s", inst.key, l and l.file or "?", l and l.floors or "?")
            for _, s in ipairs(out) do lines[#lines + 1] = "  " .. s; count = count + 1 end
        end
    end
    if count == 0 then lines[#lines + 1] = "(todavía no hay marcas corregidas ni aprendidas)" end
    ShowText(GOLD_HEX .. "Marcas corregidas y aprendidas|r", table.concat(lines, "\n"))
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
ev:SetScript("OnEvent", function(_, event, _, sub, _, _, _, destGUID)
    if sub == "UNIT_DIED" and D.here then OnUnitDied(destGUID) end
end)

-- Casteos peligrosos de la instancia en la barra de casteo (F.extraDanger)
local added = {}
function D:ApplyDanger(inst)
    local cb = H.features and H.features.castbar
    if not cb then return end
    cb.extraDanger = cb.extraDanger or {}
    for name in pairs(added) do cb.extraDanger[name] = nil end
    wipe(added)
    if not inst or H.db.dungeons.dangerCasts == false then return end
    for _, id in ipairs(self.danger and self.danger[inst.key] or {}) do
        local name = GetSpellInfo(id)
        if name and not cb.extraDanger[name] then
            cb.extraDanger[name] = true
            added[name] = true
        end
    end
end

local acc, lastHere = 0, nil
ev:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed
    if acc < 0.25 then return end
    acc = 0
    if D.here ~= lastHere then
        -- Saliste o cambiaste de instancia: los muertos son de esa visita
        if lastHere then D.killed[lastHere.key] = nil end
        lastHere = D.here
        last = nil
        D:ApplyDanger(D.here)
        if D.cur then D:DrawMarks() end
    end
    if D.here then Track() end
end)
