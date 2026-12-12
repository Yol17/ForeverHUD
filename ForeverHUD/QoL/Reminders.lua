-- ForeverHUD - QoL\Reminders.lua
-- Recordatorios antes de pelear: al entrar a una mazmorra o banda, al
-- unirte a un grupo o en el ready check revisa que tengas veneno (o mejora
-- de arma del chaman), comida, frasco o elixir, tu buff de clase, los buffs
-- de las clases que hay en el grupo y la durabilidad del equipo.
-- Lo que falta aparece en una lista en pantalla que se va tachando sola a
-- medida que lo resolves (y con una alerta en el centro).
-- Los nombres de los buffs se leen del juego por ID: sirve en cualquier idioma.

local H = ForeverHUD
local F = {}
H:RegisterFeature("reminders", F)

local floor, min, max, format = math.floor, math.min, math.max, string.format
local GetTime = GetTime

H.defaults.pos.reminders = { "TOP", "TOP", 0, -150 }
H.defaults.reminders = {
    enabled = true,
    onInstance = true,  -- al entrar a una mazmorra o banda
    onGroup = true,     -- al unirte a un grupo
    onReady = true,     -- en el ready check
    panel = true,       -- lista en pantalla
    alert = true,       -- texto grande en el centro (con el sonido de la pagina Alertas)
    weapon = true,      -- veneno / mejora de arma
    food = "instance",  -- comida: always | instance | raid | off
    flask = "raid",     -- frasco o elixir
    selfBuff = true,    -- buff propio de la clase (armadura, aspecto, sello...)
    groupBuffs = true,  -- buffs de las clases del grupo
    durability = true,
    durPct = 30,
    expireMin = 5,      -- tambien avisa si a algo le quedan menos de X minutos
}

local function DB() return H.db.reminders end
local playerClass

---------------------------------------------------------------------------
-- Datos de hechizos (por ID; los nombres los da el juego)
---------------------------------------------------------------------------
local WELL_FED = 19705 -- "Bien alimentado" (todas las comidas usan el mismo nombre)

local FLASKS = {
    53755, 53758, 53760, 54212, 53752, 62380, 67016, 67017, 67018, -- WotLK
    28518, 28519, 28520, 28521, 28540, 42735, 46837, 46839,        -- TBC
    17626, 17627, 17628, 17629,                                    -- Clasico
}

-- Buffs que dan otras clases (si hay alguien de esa clase en el grupo)
local GROUP_BUFFS = {
    { class = "PRIEST",  ids = { 1243, 21562 } },                       -- Entereza
    { class = "DRUID",   ids = { 1126, 21849, 69381 } },                -- Marca / Don de lo salvaje
    { class = "MAGE",    ids = { 1459, 23028, 61024, 61316, 54424 }, mana = true }, -- Intelecto (o Inteligencia vil)
    { class = "PALADIN", ids = { 20217, 25898, 19740, 25782, 19742, 25894, 20911, 25899, 72586 },
      text = "Sin bendición (hay paladín en el grupo)" },
}

-- Buff propio de la clase (solo si conocés alguno)
local SELF_BUFFS = {
    MAGE    = { ids = { 7302, 168, 6117, 30482, 43023 }, text = "Sin armadura de mago" },
    WARLOCK = { ids = { 687, 706, 28176 },               text = "Sin armadura de brujo" },
    PRIEST  = { ids = { 588 } },                                              -- Fuego interno
    SHAMAN  = { ids = { 52127, 324 },                    text = "Sin escudo (agua o relámpago)" },
    HUNTER  = { ids = { 13165, 61846, 13163, 34074, 5118, 13159, 13161, 20043 }, text = "Sin aspecto" },
    PALADIN = { ids = { 21084, 20375, 20165, 20166, 20164, 31801, 53736, 31892 }, text = "Sin sello" },
}

local MANA = { PALADIN = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true, HUNTER = true }

local NAMES = {}     -- id -> nombre
local ICONS = {}     -- id -> icono
local FLASK_NAMES = {}

local function Info(id)
    if NAMES[id] == nil then
        local name, _, icon = GetSpellInfo(id)
        NAMES[id] = name or false
        ICONS[id] = icon
    end
    return NAMES[id] or nil, ICONS[id]
end

local function BuildNames()
    for _, id in ipairs(FLASKS) do
        local n = Info(id)
        if n then FLASK_NAMES[n] = true end
    end
end

---------------------------------------------------------------------------
-- Revision
---------------------------------------------------------------------------
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function Mins(sec) return max(1, floor(sec / 60 + 0.5)) .. " min" end

-- Tus buffs: nombre -> segundos que le quedan (math.huge = sin tiempo)
local function ScanBuffs()
    local list = { names = {}, food = nil, eating = false, flask = nil, elixir = nil }
    local now = GetTime()
    local wellFed = Info(WELL_FED)
    for i = 1, 40 do
        local name, _, icon, _, _, dur, exp = UnitBuff("player", i)
        if not name then break end
        local left = (exp and exp > 0) and (exp - now) or math.huge
        list.names[name] = max(list.names[name] or 0, left)
        local ic = (icon or ""):lower()
        if name == wellFed or ic:find("spell_misc_food", 1, true) then
            list.food = max(list.food or 0, left)
        elseif ic:find("fork&knife", 1, true) then
            list.eating = true -- comiendo: en un rato llega el "Bien alimentado"
        elseif FLASK_NAMES[name] then
            list.flask = max(list.flask or 0, left)
        elseif (ic:find("potion", 1, true) or ic:find("alchemy", 1, true) or ic:find("elixir", 1, true))
            and dur and dur >= 1200 then
            list.elixir = max(list.elixir or 0, left)
        end
    end
    return list
end

local function Where(w, ctx)
    if w == "always" then return true end
    if w == "instance" then return ctx.instance end
    if w == "raid" then return ctx.raid end
    return false
end

-- Clases que hay en el grupo (vos incluido)
local function GroupClasses()
    local set = {}
    set[playerClass] = true
    local nr, np = GetNumRaidMembers(), GetNumPartyMembers()
    if nr > 0 then
        for i = 1, nr do
            local u = "raid" .. i
            if UnitExists(u) and UnitIsConnected(u) then
                local _, c = UnitClass(u)
                if c then set[c] = true end
            end
        end
    elseif np > 0 then
        for i = 1, np do
            local u = "party" .. i
            if UnitExists(u) and UnitIsConnected(u) then
                local _, c = UnitClass(u)
                if c then set[c] = true end
            end
        end
    end
    return set, (nr > 0 or np > 0)
end

-- Lo que falta: lista de { text, icon }
function F:Collect(reason)
    local db = DB()
    local out = {}
    local limit = db.expireMin * 60
    local function Add(text, icon, warn)
        out[#out + 1] = { text = (warn and "|cffffd040" or "|cffff6040") .. text .. "|r", icon = icon or QUESTION }
    end

    local inInst, itype = IsInInstance()
    local inRaidGroup = GetNumRaidMembers() > 0
    local ctx = {
        instance = (inInst and (itype == "party" or itype == "raid")) or reason == "manual" or reason == "ready",
        raid = (inInst and itype == "raid") or ((reason == "manual" or reason == "ready") and inRaidGroup),
    }
    local buffs = ScanBuffs()

    -- Durabilidad
    if db.durability then
        local low
        for slot = 1, 18 do
            local cur, mx = GetInventoryItemDurability(slot)
            if cur and mx and mx > 0 then low = min(low or 1, cur / mx) end
        end
        if low and low * 100 < db.durPct then
            Add(format("Durabilidad baja: %d%%", floor(low * 100 + 0.5)), "Interface\\Icons\\Trade_BlackSmithing")
        end
    end

    -- Veneno (picaro) o mejora de arma (chaman)
    if db.weapon and (playerClass == "SHAMAN" or (playerClass == "ROGUE" and UnitLevel("player") >= 20)) then
        local rogue = playerClass == "ROGUE"
        local hasMH, mhExp, _, hasOH, ohExp = GetWeaponEnchantInfo()
        local _, icon = Info(rogue and 8679 or 8024)
        icon = icon or (rogue and "Interface\\Icons\\Trade_BrewPoison" or nil)
        local word = rogue and "veneno" or "mejora de arma"
        local function Slot(slot, has, exp, label)
            local link = GetInventoryItemLink("player", slot)
            if not link then return end
            if slot == 17 then
                local _, _, _, _, _, _, _, _, loc = GetItemInfo(link)
                if loc ~= "INVTYPE_WEAPON" and loc ~= "INVTYPE_WEAPONOFFHAND" then return end
            end
            if not has then
                Add("Sin " .. word .. " en " .. label, icon)
            elseif exp and exp / 1000 < limit then
                Add(format("%s%s en %s: %s", word:sub(1, 1):upper(), word:sub(2), label, Mins(exp / 1000)), icon, true)
            end
        end
        Slot(16, hasMH, mhExp, "la mano derecha")
        Slot(17, hasOH, ohExp, "la mano izquierda")
    end

    -- Comida
    if Where(db.food, ctx) and UnitLevel("player") >= 10 then
        local _, icon = Info(WELL_FED)
        if not buffs.food then
            if not buffs.eating then Add("Sin comida (Bien alimentado)", icon or "Interface\\Icons\\Spell_Misc_Food") end
        elseif buffs.food < limit then
            Add("Comida: vence en " .. Mins(buffs.food), icon, true)
        end
    end

    -- Frasco o elixir
    if Where(db.flask, ctx) and UnitLevel("player") >= 10 then
        local left = buffs.flask or buffs.elixir
        if not left then
            Add("Sin frasco ni elixir", "Interface\\Icons\\INV_Alchemy_EndlessFlask_06")
        elseif left < limit then
            Add((buffs.flask and "Frasco" or "Elixir") .. ": vence en " .. Mins(left), "Interface\\Icons\\INV_Alchemy_EndlessFlask_06", true)
        end
    end

    -- Buff propio de la clase
    local sb = SELF_BUFFS[playerClass]
    if db.selfBuff and sb then
        local known, best, icon
        for _, id in ipairs(sb.ids) do
            local n, ic = Info(id)
            if n then
                if GetSpellInfo(n) then known = true; icon = icon or ic end -- por nombre: solo si lo conocés
                local left = buffs.names[n]
                if left then best = max(best or 0, left); icon = ic end
            end
        end
        if known then
            if not best then
                Add(sb.text or ("Sin " .. (Info(sb.ids[1]) or "buff")), icon)
            elseif best < limit then
                local label = sb.text and sb.text:gsub("^Sin ", "") or Info(sb.ids[1]) or "buff"
                Add(label:sub(1, 1):upper() .. label:sub(2) .. ": vence en " .. Mins(best), icon, true)
            end
        end
    end

    -- Buffs de las clases del grupo
    if db.groupBuffs then
        local classes, grouped = GroupClasses()
        for _, gb in ipairs(GROUP_BUFFS) do
            local relevant = classes[gb.class] and (not gb.mana or MANA[playerClass])
            -- Solo: tu propio buff de clase, si lo conocés
            if relevant and gb.class == playerClass then
                local any = false
                for _, id in ipairs(gb.ids) do
                    local n = Info(id)
                    if n and GetSpellInfo(n) then any = true; break end
                end
                relevant = any
            elseif relevant and not grouped then
                relevant = false
            end
            if relevant then
                local best
                for _, id in ipairs(gb.ids) do
                    local n = Info(id)
                    local left = n and buffs.names[n]
                    if left then best = max(best or 0, left) end
                end
                local name, icon = Info(gb.ids[1])
                if not best then
                    Add(gb.text or ("Sin " .. (name or "buff")), icon)
                elseif best < limit then
                    Add((name or "Buff") .. ": vence en " .. Mins(best), icon, true)
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Lista en pantalla
---------------------------------------------------------------------------
local panel, title
local rows = {}
local ROW_H, W = 18, 270
F.active = false

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = {}
    r.icon = panel:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(16)
    r.icon:SetHeight(16)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -26 - (i - 1) * ROW_H)
    r.text = panel:CreateFontString(nil, "OVERLAY")
    r.text:SetFont(H.FONT, 11, "OUTLINE")
    r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.text:SetWidth(W - 40)
    r.text:SetJustifyH("LEFT")
    rows[i] = r
    return r
end

function F:ShowList(list, head)
    for i, e in ipairs(list) do
        local r = Row(i)
        r.icon:SetTexture(e.icon)
        r.text:SetText(e.text)
        r.icon:Show(); r.text:Show()
    end
    for i = #list + 1, #rows do rows[i].icon:Hide(); rows[i].text:Hide() end
    title:SetText(head or "|cffe6c34cAntes de pelear|r")
    panel:SetHeight(34 + max(1, #list) * ROW_H)
    panel:Show()
end

function F:Dismiss()
    self.active = false
    panel.sample = nil
    panel:Hide()
end

local function BuildPanel()
    panel = H:Panel(UIParent, W, 60, 12)
    panel:SetFrameStrata("MEDIUM")
    panel:EnableMouse(true)
    panel:SetScript("OnMouseUp", function()
        if H.moveMode then return end
        F:Dismiss()
    end)
    panel:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Recordatorios", 1, 0.82, 0)
        GameTooltip:AddLine("Se van quitando solos a medida que los resolvés.", 1, 1, 1, true)
        GameTooltip:AddLine("Clic: cerrar.", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    panel:SetScript("OnLeave", function() GameTooltip:Hide() end)
    title = panel:CreateFontString(nil, "OVERLAY")
    title:SetFont(H.FONT, 12, "OUTLINE")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -8)
    H:RegisterMover("reminders", "Recordatorios", panel,
        function() return DB().enabled and DB().panel end)
    panel:Hide()
end

local SAMPLE = {
    { text = "|cffff6040Sin veneno en la mano izquierda|r", icon = "Interface\\Icons\\Trade_BrewPoison" },
    { text = "|cffff6040Sin comida (Bien alimentado)|r", icon = "Interface\\Icons\\Spell_Misc_Food" },
    { text = "|cffffd040Frasco: vence en 4 min|r", icon = "Interface\\Icons\\INV_Alchemy_EndlessFlask_06" },
}

function F:OnMoveMode(on)
    if not panel then return end
    if on and not panel:IsShown() and DB().enabled and DB().panel then
        panel.sample = true
        self:ShowList(SAMPLE, "|cffe6c34cAntes de pelear|r |cff888888(ejemplo)|r")
    elseif not on and panel.sample then
        panel.sample = nil
        panel:Hide()
    end
end

---------------------------------------------------------------------------
-- Disparo
---------------------------------------------------------------------------
local function Alerts() return H.features.alerts end

local REASON_TEXT = {
    instance = "al entrar a la instancia", group = "al unirte al grupo",
    ready = "en el ready check", manual = "",
}

function F:Check(reason)
    local db = DB()
    if not db.enabled then return end
    if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
        if reason == "manual" then H:Print("ahora no: estás en combate, muerto o en vuelo.") end
        return
    end
    local list = self:Collect(reason)
    self.reason = reason
    if #list == 0 then
        if reason == "manual" then H:Print("todo listo: no te falta nada.") end
        if self.active then self:Dismiss() end
        return
    end
    if db.panel then
        panel.sample = nil
        self.active = true
        self:ShowList(list)
    end
    if db.alert then
        local a = Alerts()
        local first = list[1].text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        if a and a.Fire then a:Fire("reminder", first .. (#list > 1 and format("  (+%d)", #list - 1) or "")) end
    end
    if reason == "manual" or not db.panel then
        H:Print("antes de pelear" .. ((REASON_TEXT[reason] or "") ~= "" and (" (" .. REASON_TEXT[reason] .. ")") or "") .. ":")
        for _, e in ipairs(list) do DEFAULT_CHAT_FRAME:AddMessage("   " .. e.text) end
    end
end

-- Mientras la lista esta abierta, se actualiza sola
local pending = false
function F:Recheck()
    if not self.active or pending then return end
    pending = true
    H:After(0.4, function()
        pending = false
        if not F.active then return end
        local list = F:Collect(F.reason)
        if #list == 0 then
            F:ShowList({ { text = "|cff40ff40¡Todo listo!|r", icon = "Interface\\RaidFrame\\ReadyCheck-Ready" } })
            F.active = false
            H:After(2.5, function() if not F.active and not H.moveMode then panel:Hide() end end)
        else
            F:ShowList(list)
        end
    end)
end

function F:Create()
    local _, c = UnitClass("player")
    playerClass = c
    BuildNames()
    BuildPanel()
    local wasGroup = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE",
        "READY_CHECK", "PLAYER_REGEN_DISABLED", "UNIT_AURA", "UNIT_INVENTORY_CHANGED",
        "UPDATE_INVENTORY_DURABILITY", "PLAYER_DEAD" }) do
        ev:RegisterEvent(e)
    end
    ev:SetScript("OnEvent", function(_, event, arg1)
        local db = DB()
        if event == "PLAYER_ENTERING_WORLD" then
            local inInst, t = IsInInstance()
            if inInst and (t == "party" or t == "raid") and db.onInstance then
                -- un momento, para que el juego cargue los buffs y el grupo
                H:After(4, function() F:Check("instance") end)
            elseif F.active and F.reason == "instance" then
                F:Dismiss()
            end
        elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
            local now = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
            if now and not wasGroup and db.onGroup then
                H:After(3, function() F:Check("group") end)
            end
            wasGroup = now
            F:Recheck()
        elseif event == "READY_CHECK" then
            if db.onReady then F:Check("ready") end
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_DEAD" then
            if F.active then F:Dismiss() end
        elseif event == "UNIT_AURA" or event == "UNIT_INVENTORY_CHANGED" then
            if arg1 == "player" then F:Recheck() end
        else
            F:Recheck()
        end
    end)

    H.commands["recordar"] = function() F:Check("manual") end
    H.commands["listo"] = H.commands["recordar"]
    H.commandHelp[#H.commandHelp + 1] = "  /fhud recordar       - revisar ahora qué te falta antes de pelear"
end

function F:Refresh()
    if not panel then return end
    local db = DB()
    H:ApplyMoverPosition("reminders")
    if (not db.enabled or not db.panel) and panel:IsShown() and not H.moveMode then self:Dismiss() end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local WHERE = {
    { text = "Siempre", value = "always" },
    { text = "En mazmorras y bandas", value = "instance" },
    { text = "Solo en bandas", value = "raid" },
    { text = "Nunca", value = "off" },
}

local function SoundButton(C, p, x, y)
    local sounds = H.ALERT_SOUNDS or { { key = "none", text = "Sin sonido" } }
    local function Cur()
        local k = H.AlertSoundFor and H.AlertSoundFor("reminder") or "none"
        for i, s in ipairs(sounds) do if s.key == k then return s, i end end
        return sounds[1], 1
    end
    local b = C:Button(p, x, y, 150, "", function() end,
        "Clic: siguiente sonido (y lo escuchás). Clic derecho: el anterior.")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.Refresh = function(self) self:SetText("Sonido: " .. Cur().text) end
    b:SetScript("OnClick", function(self, button)
        local _, cur = Cur()
        local n = #sounds
        cur = (button == "RightButton") and ((cur - 2) % n + 1) or (cur % n + 1)
        H.db.alerts.sounds["reminder"] = sounds[cur].key
        if H.PlayAlertSound then H.PlayAlertSound(sounds[cur].key) end
        self:Refresh()
    end)
    p.widgets[#p.widgets + 1] = b
    return b
end

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Recordatorios antes de pelear")
    y = y - 24
    C:Check(p, 0, y, "Activar", function() return db().enabled end,
        function(v) db().enabled = v; H:ApplyAll() end)
    C:Button(p, 310, y, 120, "Revisar ahora", function() F:Check("manual") end,
        "Revisa todo ahora mismo (como si estuvieras en una mazmorra). También: /fhud recordar")
    y = y - 28
    C:Text(p, 0, y, "Cuándo revisar:", nil, "GameFontNormalSmall")
    y = y - 14
    C:Check(p, 0, y, "Al entrar a una mazmorra o banda",
        function() return db().onInstance end, function(v) db().onInstance = v end,
        "También al volver a entrar después de morir.")
    C:Check(p, 250, y, "En el ready check",
        function() return db().onReady end, function(v) db().onReady = v end)
    y = y - 24
    C:Check(p, 0, y, "Al unirte a un grupo",
        function() return db().onGroup end, function(v) db().onGroup = v end)
    y = y - 28
    C:Text(p, 0, y, "Cómo avisar:", nil, "GameFontNormalSmall")
    y = y - 14
    C:Check(p, 0, y, "Lista en pantalla",
        function() return db().panel end, function(v) db().panel = v; H:ApplyAll() end,
        "Lo que falta se va quitando solo al resolverlo. Clic para cerrarla; se cierra sola al entrar en combate. Se ubica con el modo mover.")
    C:Check(p, 160, y, "Alerta en el centro",
        function() return db().alert end, function(v) db().alert = v end,
        "Usa las alertas en pantalla (tamaño y destello de Mi personaje > Avisos en pantalla).")
    SoundButton(C, p, 310, y - 1)
    y = y - 34

    C:Header(p, 0, y, "Qué revisar")
    y = y - 24
    if playerClass == "ROGUE" or playerClass == "SHAMAN" then
        C:Check(p, 0, y, playerClass == "ROGUE" and "Venenos en las armas" or "Mejora de arma (Lengua de fuego, Viento furioso...)",
            function() return db().weapon end, function(v) db().weapon = v end,
            "Te recuerda ponerle a tus armas su mejora (sin ella pegás mucho menos).")
        y = y - 24
    end
    if SELF_BUFFS[playerClass] then
        local sb = SELF_BUFFS[playerClass]
        local label = sb.text and sb.text:gsub("^Sin ", "") or (Info(sb.ids[1]) or "buff de clase")
        C:Check(p, 0, y, "Tu buff de clase (" .. label .. ")",
            function() return db().selfBuff end, function(v) db().selfBuff = v end,
            "Te recuerda ponerte el efecto bueno propio de tu clase si te falta.")
        y = y - 24
    end
    C:Check(p, 0, y, "Buffs de las clases del grupo",
        function() return db().groupBuffs end, function(v) db().groupBuffs = v end,
        "Entereza, Marca de lo salvaje, Intelecto arcano (si usás maná) y una bendición, según quién haya en el grupo.")
    y = y - 24
    C:Check(p, 0, y, "Durabilidad del equipo",
        function() return db().durability end, function(v) db().durability = v end)
    C:Slider(p, 250, y + 6, "Avisar por debajo de", 10, 80, 5,
        function() return db().durPct end, function(v) db().durPct = v end,
        function(v) return floor(v + 0.5) .. "%" end, 150)
    y = y - 40
    C:Dropdown(p, 0, y, "Comida", 160, WHERE,
        function() return db().food end, function(v) db().food = v end)
    C:Dropdown(p, 230, y, "Frasco o elixir", 160, WHERE,
        function() return db().flask end, function(v) db().flask = v end)
    y = y - 52
    C:Slider(p, 0, y, "Avisar también si vence en menos de", 0, 15, 1,
        function() return db().expireMin end, function(v) db().expireMin = v end,
        function(v) return floor(v + 0.5) .. " min" end, 220,
        "Venenos, comida, frasco y buffs a los que les queda poco aparecen en amarillo.")
    y = y - 44
    C:Text(p, 0, y, "|cff999999Para un buff que no esté acá (un abalorio, una runa, otro consumible), " ..
        "agregalo en Mi personaje > Auras y efectos con el modo \"Si falta al pelear\".|r")
end

function F:ConfigPages()
    return { { key = "reminders", title = "Recordatorios", build = function(C, p) F:BuildPage(C, p) end } }
end
