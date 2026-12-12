-- ForeverHUD - UI\RaidLeader.lua
-- Etapa 8c: panel de grupo y banda (estilo panel de lider). Una ventanita
-- dorada, plegable, que aparece en grupo o banda:
--   * Encabezado "Banda 18/25" con el resumen de clases y roles.
--   * Marcas de banda (8 y quitar): clic marca a tu objetivo; clic derecho, a
--     lo que tenes abajo del mouse.
--   * Chequeo de roles propio (el 3.3.5a no lo trae): pregunta por el canal
--     del addon a los que usan ForeverHUD y a los demas se les pone a mano.
--   * Convertir a banda, pull timer con cuenta regresiva en el chat,
--     dificultad, metodo de botin, tanque y asistente principal, y mostrar u
--     ocultar los marcos de banda.
-- Sin ready check (pedido del usuario). Los botones que no podes usar (no sos
-- lider ni asistente) quedan grises.

local H = ForeverHUD
local F = {}
H:RegisterFeature("raidleader", F)

local floor, format, max, min = math.floor, string.format, math.max, math.min

H.defaults.pos.raidleader = { "TOPLEFT", "TOPLEFT", 24, -200 }
H.defaults.raidleader = {
    enabled = true,
    party = true,       -- tambien en grupo de 5
    onlyLead = false,   -- solo si sos lider o asistente
    collapsed = false,
    pull = 10,          -- segundos del pull timer
    scale = 1,
}
local function DB() return H.db.raidleader end

local COMM = "FHUD1"
H.RaidRoles = H.RaidRoles or {} -- [nombre] = "TANK" | "HEALER" | "DAMAGER" (chequeo de roles o a mano)

local ROLE_TEX = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local ROLE_COORD = {
    TANK    = { 0, 19 / 64, 22 / 64, 41 / 64 },
    HEALER  = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 },
    DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 },
}
local ROLE_NAME = { TANK = "Tanque", HEALER = "Sanador", DAMAGER = "DPS" }
local ROLES = { "TANK", "HEALER", "DAMAGER" }

local function InGroup()
    if GetNumRaidMembers() > 0 then return "raid" end
    if GetNumPartyMembers() > 0 then return "party" end
end

local function Units()
    local t = {}
    if GetNumRaidMembers() > 0 then
        for i = 1, GetNumRaidMembers() do t[#t + 1] = "raid" .. i end
    else
        t[1] = "player"
        for i = 1, GetNumPartyMembers() do t[#t + 1] = "party" .. i end
    end
    return t
end

-- Lider o asistente (en grupo de 5, solo el lider)
local function CanLead()
    if GetNumRaidMembers() > 0 then return IsRaidLeader() or IsRaidOfficer() end
    return IsPartyLeader() and true or false
end
local function IsLeader()
    if GetNumRaidMembers() > 0 then return IsRaidLeader() and true or false end
    return IsPartyLeader() and true or false
end

local function ClassRGB(class)
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.7, 0.7, 0.7
end

local function RoleOf(unit)
    local rf = H.RaidFrames
    return rf and rf.Role and rf.Role(unit)
end

local function MyRole()
    local rf = H.RaidFrames
    return rf and rf.MyRole and rf.MyRole()
end

local function Channel()
    if GetNumRaidMembers() > 0 then return "RAID" end
    if GetNumPartyMembers() > 0 then return "PARTY" end
end

---------------------------------------------------------------------------
-- Pull timer
---------------------------------------------------------------------------
local pullEnd, pullSaid
local pullFrame = CreateFrame("Frame")
pullFrame:Hide()

local function Say(msg)
    local ch = Channel()
    if not ch then H:Print(msg); return end
    if ch == "RAID" and (IsRaidLeader() or IsRaidOfficer()) then ch = "RAID_WARNING" end
    SendChatMessage(msg, ch)
end

local function LocalAlert(text)
    local a = H.features and H.features.alerts
    if a and a.Show then pcall(a.Show, a, text, { 1, 0.85, 0.3 }) end
end

function F:Pull(sec)
    sec = sec or DB().pull
    if pullEnd then
        pullEnd = nil
        pullFrame:Hide()
        Say("Pull cancelado")
        return
    end
    pullEnd = GetTime() + sec
    pullSaid = sec
    Say(format("Pull en %d s", sec))
    LocalAlert(format("Pull en %d", sec))
    pullFrame:Show()
end

pullFrame:SetScript("OnUpdate", function()
    if not pullEnd then pullFrame:Hide(); return end
    local left = pullEnd - GetTime()
    local s = math.ceil(left)
    if left <= 0 then
        pullEnd = nil
        pullFrame:Hide()
        Say("¡Pull!")
        LocalAlert("¡PULL!")
        return
    end
    if s < pullSaid and s <= 5 then
        pullSaid = s
        Say(tostring(s))
        LocalAlert(tostring(s))
    end
end)

---------------------------------------------------------------------------
-- Chequeo de roles (por el canal del addon)
---------------------------------------------------------------------------
local roleAsked = {}   -- [nombre] = true: se le pregunto y no respondio
local rolePopup

local function AnswerRole(role)
    if not role then return end
    local ch = Channel()
    if ch then SendAddonMessage(COMM, "R:" .. role, ch) end
    H.RaidRoles[UnitName("player")] = role
    if rolePopup then rolePopup:Hide() end
    if H.RaidFrames and H.RaidFrames.Refresh then H.RaidFrames:Refresh() end
end

local function ShowRolePopup(from)
    if not rolePopup then
        local f = H:Panel(UIParent, 220, 92, 12)
        f:SetPoint("TOP", UIParent, "TOP", 0, -180)
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        local t = f:CreateFontString(nil, "OVERLAY")
        t:SetFont(H.FONT, 11, "OUTLINE")
        t:SetPoint("TOP", f, "TOP", 0, -9)
        f.title = t
        f.btns = {}
        for i, r in ipairs(ROLES) do
            local b = CreateFrame("Button", nil, f)
            b:SetWidth(40); b:SetHeight(40)
            b:SetPoint("TOP", f, "TOP", (i - 2) * 56, -28)
            local tex = b:CreateTexture(nil, "ARTWORK")
            tex:SetAllPoints(b)
            tex:SetTexture(ROLE_TEX)
            local c = ROLE_COORD[r]
            tex:SetTexCoord(c[1], c[2], c[3], c[4])
            b.hl = b:CreateTexture(nil, "HIGHLIGHT")
            b.hl:SetAllPoints(b)
            b.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
            b.hl:SetBlendMode("ADD")
            b.sel = b:CreateTexture(nil, "OVERLAY")
            b.sel:SetPoint("TOPLEFT", b, "TOPLEFT", -4, 4)
            b.sel:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 4, -4)
            b.sel:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
            b.sel:SetBlendMode("ADD")
            b:SetScript("OnClick", function() AnswerRole(r) end)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                GameTooltip:SetText(ROLE_NAME[r])
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b.role = r
            f.btns[i] = b
        end
        local sub = f:CreateFontString(nil, "OVERLAY")
        sub:SetFont(H.FONT, 9, "OUTLINE")
        sub:SetPoint("BOTTOM", f, "BOTTOM", 0, 6)
        sub:SetTextColor(0.6, 0.6, 0.6)
        f.sub = sub
        f:SetScript("OnUpdate", function(self)
            local left = (self.deadline or 0) - GetTime()
            if left <= 0 then AnswerRole(self.default or "DAMAGER"); return end
            self.sub:SetText(format("Se responde solo en %d s (%s)", math.ceil(left), ROLE_NAME[self.default or "DAMAGER"]))
        end)
        rolePopup = f
    end
    local def = H.RaidRoles[UnitName("player")] or MyRole() or "DAMAGER"
    rolePopup.default = def
    rolePopup.deadline = GetTime() + 20
    rolePopup.title:SetText("|cffe6c34c" .. (from or "El líder") .. " pregunta tu rol|r")
    for _, b in ipairs(rolePopup.btns) do
        if b.role == def then b.sel:Show() else b.sel:Hide() end
    end
    rolePopup:Show()
end

function F:RoleCheck()
    local ch = Channel()
    if not ch then H:Print("no estás en grupo."); return end
    wipe(roleAsked)
    for _, u in ipairs(Units()) do
        local n = UnitName(u)
        if n and not UnitIsUnit(u, "player") then roleAsked[n] = true end
    end
    SendAddonMessage(COMM, "R?", ch)
    H:Print("chequeo de roles enviado. Los que usan ForeverHUD responden solos; a los demás ponéselo con el " ..
        "botón Roles del panel.")
    ShowRolePopup(UnitName("player"))
end

---------------------------------------------------------------------------
-- Ventana de roles (para ver y poner a mano)
---------------------------------------------------------------------------
local roleWin, roleRows = nil, {}

local function DrawRoles()
    if not roleWin or not roleWin:IsShown() then return end
    local units = Units()
    local n = 0
    for _, u in ipairs(units) do
        local name = UnitName(u)
        if name then
            n = n + 1
            local r = roleRows[n]
            if not r then
                r = CreateFrame("Frame", nil, roleWin)
                r:SetHeight(16)
                r.name = r:CreateFontString(nil, "OVERLAY")
                r.name:SetFont(H.FONT, 10, "OUTLINE")
                r.name:SetPoint("LEFT", r, "LEFT", 2, 0)
                r.name:SetWidth(100)
                r.name:SetJustifyH("LEFT")
                r.state = r:CreateFontString(nil, "OVERLAY")
                r.state:SetFont(H.FONT, 9, "OUTLINE")
                r.state:SetPoint("RIGHT", r, "RIGHT", -2, 0)
                r.btns = {}
                for k, role in ipairs(ROLES) do
                    local b = CreateFrame("Button", nil, r)
                    b:SetWidth(15); b:SetHeight(15)
                    b:SetPoint("LEFT", r, "LEFT", 104 + (k - 1) * 18, 0)
                    b.tex = b:CreateTexture(nil, "ARTWORK")
                    b.tex:SetAllPoints(b)
                    b.tex:SetTexture(ROLE_TEX)
                    local c = ROLE_COORD[role]
                    b.tex:SetTexCoord(c[1], c[2], c[3], c[4])
                    b.role = role
                    b:SetScript("OnClick", function(self)
                        local nm = self:GetParent().who
                        if not nm then return end
                        if H.RaidRoles[nm] == self.role then H.RaidRoles[nm] = nil else H.RaidRoles[nm] = self.role end
                        roleAsked[nm] = nil
                        if H.RaidFrames and H.RaidFrames.Refresh then H.RaidFrames:Refresh() end
                        DrawRoles()
                    end)
                    r.btns[k] = b
                end
                roleRows[n] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", roleWin, "TOPLEFT", 8, -28 - (n - 1) * 17)
            r:SetPoint("TOPRIGHT", roleWin, "TOPRIGHT", -8, -28 - (n - 1) * 17)
            r.who = name
            local _, class = UnitClass(u)
            r.name:SetText(name)
            r.name:SetTextColor(ClassRGB(class))
            local cur = RoleOf(u)
            for _, b in ipairs(r.btns) do b.tex:SetDesaturated(b.role ~= cur); b:SetAlpha(b.role == cur and 1 or 0.35) end
            local manual = H.RaidRoles[name]
            r.state:SetText((roleAsked[name] and not manual) and "|cffffd040sin responder|r" or
                (manual and "|cff999999elegido|r" or (cur and "|cff999999por spec|r" or "|cffff6060?|r")))
            r:Show()
        end
    end
    for i = n + 1, #roleRows do roleRows[i]:Hide() end
    roleWin:SetHeight(36 + max(1, n) * 17)
end

local function ToggleRoles()
    if not roleWin then
        roleWin = H:Panel(UIParent, 240, 100, 12)
        roleWin:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
        roleWin:SetFrameStrata("DIALOG")
        roleWin:EnableMouse(true)
        roleWin:SetMovable(true)
        roleWin:RegisterForDrag("LeftButton")
        roleWin:SetScript("OnDragStart", roleWin.StartMoving)
        roleWin:SetScript("OnDragStop", roleWin.StopMovingOrSizing)
        local t = roleWin:CreateFontString(nil, "OVERLAY")
        t:SetFont(H.FONT, 11, "OUTLINE")
        t:SetPoint("TOPLEFT", roleWin, "TOPLEFT", 10, -9)
        t:SetText("|cffe6c34cRoles|r  |cff999999(clic en un ícono para ponerlo)|r")
        local close = CreateFrame("Button", nil, roleWin, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", roleWin, "TOPRIGHT", 2, 2)
        local acc = 0
        roleWin:SetScript("OnUpdate", function(_, el)
            acc = acc + el
            if acc > 1 then acc = 0; DrawRoles() end
        end)
        roleWin:Hide()
    end
    if roleWin:IsShown() then roleWin:Hide() else roleWin:Show(); DrawRoles() end
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
local panel, header, body
local W = 214
local buttons = {}   -- botones que necesitan ser lider o asistente: { btn, needLeader }

local function SmallButton(parent, w, text, onClick, tip, perm)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetWidth(w); b:SetHeight(19)
    b:SetText(text)
    local fs = b:GetFontString()
    if fs then fs:SetFont(H.FONT, 9, "") end
    b:RegisterForClicks("AnyUp")
    b:SetScript("OnClick", onClick)
    if tip then
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(type(tip) == "function" and tip() or tip, 1, 1, 1, true)
            if perm and not (perm == "leader" and IsLeader() or perm == "lead" and CanLead()) then
                GameTooltip:AddLine(perm == "leader" and "Solo el líder." or "Solo el líder o un asistente.", 1, 0.3, 0.3)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    if perm then buttons[#buttons + 1] = { b = b, perm = perm } end
    return b
end

local DIFF = {
    { 1, "10 normal" }, { 2, "25 normal" }, { 3, "10 heroico" }, { 4, "25 heroico" },
}
local DDIFF = { { 1, "Normal" }, { 2, "Heroico" } }
local LOOT = {
    { "group", "Botín de grupo" }, { "needbeforegreed", "Necesidad antes que codicia" },
    { "master", "Maestro despojador (vos)" }, { "roundrobin", "Por turnos" }, { "freeforall", "Libre" },
}
local THRESH = { { 2, "|cff1eff00Poco común|r" }, { 3, "|cff0070ddRaro|r" }, { 4, "|cffa335eeÉpico|r" } }

local menuFrame
local function ShowMenu(list)
    menuFrame = menuFrame or CreateFrame("Frame", "ForeverHUDLeaderMenu", UIParent, "UIDropDownMenuTemplate")
    EasyMenu(list, menuFrame, "cursor", 0, 0, "MENU")
end

local function DiffMenu()
    local list = {}
    if GetNumRaidMembers() > 0 then
        list[#list + 1] = { text = "Dificultad de banda", isTitle = true, notCheckable = true }
        local cur = GetRaidDifficulty and GetRaidDifficulty()
        for _, d in ipairs(DIFF) do
            list[#list + 1] = { text = d[2], checked = cur == d[1], func = function() SetRaidDifficulty(d[1]) end }
        end
    else
        list[#list + 1] = { text = "Dificultad de mazmorra", isTitle = true, notCheckable = true }
        local cur = GetDungeonDifficulty and GetDungeonDifficulty()
        for _, d in ipairs(DDIFF) do
            list[#list + 1] = { text = d[2], checked = cur == d[1], func = function() SetDungeonDifficulty(d[1]) end }
        end
    end
    ShowMenu(list)
end

local function LootMenu()
    local list = { { text = "Método de botín", isTitle = true, notCheckable = true } }
    local cur = GetLootMethod and GetLootMethod()
    for _, l in ipairs(LOOT) do
        list[#list + 1] = { text = l[2], checked = cur == l[1], func = function()
            if l[1] == "master" then SetLootMethod("master", UnitName("player")) else SetLootMethod(l[1]) end
        end }
    end
    list[#list + 1] = { text = "Calidad mínima", isTitle = true, notCheckable = true }
    local th = GetLootThreshold and GetLootThreshold()
    for _, t in ipairs(THRESH) do
        list[#list + 1] = { text = t[2], checked = th == t[1], func = function() SetLootThreshold(t[1]) end }
    end
    ShowMenu(list)
end

local function DiffText()
    if GetNumRaidMembers() > 0 then
        local d = GetRaidDifficulty and GetRaidDifficulty()
        for _, x in ipairs(DIFF) do if x[1] == d then return x[2] end end
    else
        local d = GetDungeonDifficulty and GetDungeonDifficulty()
        for _, x in ipairs(DDIFF) do if x[1] == d then return x[2] end end
    end
    return "?"
end

local function LootText()
    local m = GetLootMethod and GetLootMethod()
    for _, l in ipairs(LOOT) do if l[1] == m then return l[2] end end
    return m or "?"
end

-- Resumen para el tooltip del encabezado: clases y roles
local function Summary()
    local classes, roles = {}, { TANK = 0, HEALER = 0, DAMAGER = 0 }
    local none = 0
    for _, u in ipairs(Units()) do
        if UnitExists(u) then
            local cname, class = UnitClass(u)
            if class then
                classes[class] = classes[class] or { n = 0, name = cname }
                classes[class].n = classes[class].n + 1
            end
            local r = RoleOf(u)
            if r then roles[r] = roles[r] + 1 else none = none + 1 end
        end
    end
    return classes, roles, none
end

local function HeaderTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Resumen", 1, 0.82, 0)
    local classes, roles, none = Summary()
    GameTooltip:AddDoubleLine("Tanques", roles.TANK, 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine("Sanadores", roles.HEALER, 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine("DPS", roles.DAMAGER, 1, 1, 1, 1, 1, 1)
    if none > 0 then GameTooltip:AddDoubleLine("Sin rol", none, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6) end
    GameTooltip:AddLine(" ")
    for class, c in pairs(classes) do
        local r, g, b = ClassRGB(class)
        GameTooltip:AddDoubleLine(c.name, c.n, r, g, b, 1, 1, 1)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine("Dificultad", DiffText(), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddDoubleLine("Botín", LootText(), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddLine("Clic: plegar o desplegar", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

local function UpdatePerms()
    for _, x in ipairs(buttons) do
        local ok = (x.perm == "leader" and IsLeader()) or (x.perm == "lead" and CanLead())
        if ok then x.b:Enable() else x.b:Disable() end
    end
    if panel and panel.marks then
        -- Marcar: en banda hace falta ser lider o asistente; en grupo puede cualquiera
        local ok = GetNumRaidMembers() == 0 or CanLead()
        for _, m in ipairs(panel.marks) do m:SetAlpha(ok and 1 or 0.35); m.ok = ok end
    end
end

local function UpdateHeader()
    if not panel then return end
    local kind = InGroup()
    local n, maxN
    if kind == "raid" then
        n = GetNumRaidMembers()
        local _, itype, _, _, mx = GetInstanceInfo()
        maxN = (itype == "raid" and mx and mx > 0) and mx or (n <= 10 and 10 or (n <= 25 and 25 or 40))
        header.text:SetText(format("|cffe6c34cBanda|r %d/%d", n, maxN))
    else
        n = GetNumPartyMembers() + 1
        header.text:SetText(format("|cffe6c34cGrupo|r %d/5", n))
    end
    header.arrow:SetText(DB().collapsed and "+" or "-")
    if panel.convert then
        if kind == "raid" then panel.convert:Hide() else panel.convert:Show() end
    end
    if panel.diff then panel.diff:SetText("Dificultad: " .. DiffText()) end
    if panel.loot then panel.loot:SetText("Botín: " .. LootText()) end
    if panel.hideRF then
        local on = H.db.raidframes and H.db.raidframes.enabled
        panel.hideRF:SetText(on and "Ocultar marcos" or "Mostrar marcos")
    end
    UpdatePerms()
end

local function Layout()
    if not panel then return end
    if DB().collapsed then
        body:Hide()
        panel:SetHeight(26)
    else
        body:Show()
        panel:SetHeight(26 + (body.h or 150))
    end
    UpdateHeader()
end

local function Build()
    panel = H:Panel(UIParent, W, 160, 12)
    panel:SetFrameStrata("MEDIUM")
    panel:EnableMouse(true)

    header = CreateFrame("Button", nil, panel)
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -4)
    header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -4, -4)
    header:SetHeight(18)
    header.text = header:CreateFontString(nil, "OVERLAY")
    header.text:SetFont(H.FONT, 11, "OUTLINE")
    header.text:SetPoint("LEFT", header, "LEFT", 6, 0)
    header.arrow = header:CreateFontString(nil, "OVERLAY")
    header.arrow:SetFont(H.FONT, 13, "OUTLINE")
    header.arrow:SetPoint("RIGHT", header, "RIGHT", -6, 0)
    header.arrow:SetTextColor(H.GOLD[1], H.GOLD[2], H.GOLD[3])
    header:SetScript("OnClick", function()
        DB().collapsed = not DB().collapsed
        Layout()
    end)
    header:SetScript("OnEnter", HeaderTooltip)
    header:SetScript("OnLeave", function() GameTooltip:Hide() end)

    body = CreateFrame("Frame", nil, panel)
    body:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -24)
    body:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -24)
    body:SetHeight(130)

    -- Marcas de banda
    panel.marks = {}
    local size = 20
    for i = 0, 8 do
        local b = CreateFrame("Button", nil, body)
        b:SetWidth(size); b:SetHeight(size)
        b:SetPoint("TOPLEFT", body, "TOPLEFT", 1 + i * (size + 2), 0)
        b:RegisterForClicks("AnyUp")
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetAllPoints(b)
        if i == 0 then
            t:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
        else
            t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
            SetRaidTargetIconTexture(t, i)
        end
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(b)
        hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        hl:SetBlendMode("ADD")
        b:SetScript("OnClick", function(self, btn)
            if not self.ok then H:Print("en banda, marcar es solo para el líder o un asistente.") return end
            local unit = btn == "RightButton" and "mouseover" or "target"
            if not UnitExists(unit) then
                if btn ~= "RightButton" then H:Print("no tenés objetivo para marcar.") end
                return
            end
            SetRaidTarget(unit, i)
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(i == 0 and "Quitar la marca" or (_G["RAID_TARGET_" .. i] or ("Marca " .. i)), 1, 0.82, 0)
            GameTooltip:AddLine("Clic: a tu objetivo", 1, 1, 1)
            GameTooltip:AddLine("Clic derecho: a lo que tenés abajo del mouse", 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        panel.marks[#panel.marks + 1] = b
    end

    local y = -size - 6
    local bw = floor((W - 12 - 4) / 2)
    local function Row(a, b2)
        a:SetPoint("TOPLEFT", body, "TOPLEFT", 0, y)
        if b2 then b2:SetPoint("TOPLEFT", body, "TOPLEFT", bw + 4, y) end
        y = y - 22
    end

    local roles = SmallButton(body, bw, "Chequeo de roles", function(_, btn)
        if btn == "RightButton" then ToggleRoles() else F:RoleCheck() end
    end, "Clic: pregunta el rol a los que usan ForeverHUD (les aparece una ventanita con tanque, sanador y " ..
        "DPS). Clic derecho: ver los roles y ponerlos a mano a los demás.", "lead")
    local rolesWin = SmallButton(body, bw, "Roles", function() ToggleRoles() end,
        "Lista de la gente con su rol: clic en un ícono para ponérselo (sirve para los que no usan ForeverHUD). " ..
        "Los marcos de banda y la ventana de pelea usan estos roles.")
    Row(roles, rolesWin)

    local pull = SmallButton(body, bw, "Pull " .. DB().pull, function(self, btn)
        if btn == "RightButton" and pullEnd then F:Pull() return end
        F:Pull()
        self:SetText("Pull " .. DB().pull)
    end, function()
        return "Cuenta regresiva en el chat (aviso de banda si sos líder o asistente): \"Pull en " .. DB().pull ..
            " s\", 5, 4, 3, 2, 1, ¡Pull! Otro clic la cancela. Los segundos se cambian en Grupo y banda > Panel de líder."
    end, "lead")
    panel.pullBtn = pull
    panel.convert = SmallButton(body, bw, "Convertir a banda", function() ConvertToRaid() end,
        "Pasa el grupo a banda (el 3.3.5a no deja volver a grupo: hay que sacar gente).", "leader")
    Row(pull, panel.convert)

    panel.diff = SmallButton(body, W - 12, "Dificultad", function() DiffMenu() end,
        "Dificultad de la banda (10 o 25, normal o heroico) o de la mazmorra.", "leader")
    Row(panel.diff)
    panel.loot = SmallButton(body, W - 12, "Botín", function() LootMenu() end,
        "Método de botín y calidad mínima.", "leader")
    Row(panel.loot)

    local mt = SmallButton(body, bw, "Tanque principal", function()
        if not UnitExists("target") or not UnitInRaid("target") then H:Print("apuntá a alguien de la banda.") return end
        if GetPartyAssignment("MAINTANK", "target") then ClearPartyAssignment("MAINTANK", "target")
        else SetPartyAssignment("MAINTANK", "target") end
    end, "Tu objetivo pasa a ser tanque principal de la banda (otro clic lo saca). Los marcos de banda lo " ..
        "muestran como tanque.", "lead")
    local ma = SmallButton(body, bw, "Asistente", function()
        if not UnitExists("target") or not UnitInRaid("target") then H:Print("apuntá a alguien de la banda.") return end
        local name = UnitName("target")
        local rank
        for i = 1, GetNumRaidMembers() do
            local n, r = GetRaidRosterInfo(i)
            if n == name then rank = r end
        end
        if rank == 1 then DemoteAssistant("target") else PromoteToAssistant("target") end
    end, "Le da (u otro clic le saca) asistente de banda a tu objetivo.", "leader")
    Row(mt, ma)

    panel.hideRF = SmallButton(body, W - 12, "Ocultar marcos", function()
        if H.commands and H.commands.banda then
            local on = H.db.raidframes.enabled
            H.commands.banda(on and "off" or "on")
        end
        UpdateHeader()
    end, "Muestra u oculta los marcos de grupo y banda de ForeverHUD. Para moverlos: modo mover.")
    Row(panel.hideRF)

    body.h = -y + 2
    body:SetHeight(body.h)
    H:RegisterMover("raidleader", "Panel de líder", panel, function() return DB().enabled end)
    panel:Hide()
end

local function WantShown()
    local db = DB()
    if not db.enabled then return false end
    if F.preview then return true end
    local kind = InGroup()
    if not kind or (kind == "party" and not db.party) then return false end
    if db.onlyLead and not CanLead() then return false end
    return true
end

local function UpdateShown()
    if not panel then return end
    if WantShown() then
        panel:Show()
        Layout()
    else
        panel:Hide()
    end
end

---------------------------------------------------------------------------
-- Crear y eventos
---------------------------------------------------------------------------
function F:Create()
    Build()
    panel:SetScale(DB().scale)
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "PLAYER_ENTERING_WORLD",
        "CHAT_MSG_ADDON", "PARTY_LOOT_METHOD_CHANGED", "PLAYER_DIFFICULTY_CHANGED", "UPDATE_INSTANCE_INFO" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
        if event == "CHAT_MSG_ADDON" then
            if prefix ~= COMM or sender == UnitName("player") then return end
            if msg == "R?" then
                ShowRolePopup(sender)
            else
                local role = msg:match("^R:(%u+)$")
                if role and ROLE_COORD[role] then
                    H.RaidRoles[sender] = role
                    roleAsked[sender] = nil
                    if H.RaidFrames and H.RaidFrames.Refresh then H.RaidFrames:Refresh() end
                    DrawRoles()
                end
            end
            return
        end
        if (event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE") and not InGroup() then
            wipe(H.RaidRoles) -- se fue del grupo: los roles eran de ese grupo
        end
        UpdateShown()
        DrawRoles()
    end)
    UpdateShown()

    H.commands["pull"] = function(arg)
        local n = tonumber(arg)
        F:Pull(n)
    end
    H.commands["roles"] = function(arg)
        if arg == "ver" then ToggleRoles() else F:RoleCheck() end
    end
    H.commands["lider"] = function(arg)
        if arg == "prueba" then
            F.preview = not F.preview
            UpdateShown()
        else
            local db = DB()
            db.enabled = not db.enabled
            UpdateShown()
            H:Print("panel de líder " .. (db.enabled and "|cff40ff40activado|r" or "|cffff4040desactivado|r"))
        end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud lider          - panel de grupo y banda (prueba: verlo sin grupo)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud pull [s]       - pull timer en el chat (otra vez lo cancela)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud roles [ver]    - chequeo de roles (ver: lista para ponerlos a mano)"
end

function F:Refresh()
    if not panel then return end
    panel:SetScale(DB().scale)
    if panel.pullBtn then panel.pullBtn:SetText("Pull " .. DB().pull) end
    UpdateShown()
end

function F:OnMoveMode(on)
    if on and not WantShown() and DB().enabled then
        F.moverPreview = true
        F.preview = true
        UpdateShown()
    elseif not on and F.moverPreview then
        F.moverPreview = nil
        F.preview = nil
        UpdateShown()
    end
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "raidleader", title = "Panel de líder", section = "raid", short = "Panel de líder",
        build = function(C, p)
        local db = DB
        local function Set(k) return function(v) db()[k] = v; F:Refresh() end end
        local y = 0
        C:Header(p, 0, y, "Panel de grupo y banda")
        y = y - 24
        C:Check(p, 0, y, "Mostrar el panel", function() return db().enabled end, Set("enabled"),
            "Ventanita plegable con las marcas de banda, chequeo de roles, pull timer, convertir a banda, " ..
            "dificultad, botín, tanque y asistente principal. Clic en el título la pliega.")
        C:Check(p, 280, y, "También en grupo (5)", function() return db().party end, Set("party"))
        y = y - 24
        C:Check(p, 0, y, "Solo si sos líder o asistente", function() return db().onlyLead end, Set("onlyLead"))
        C:Button(p, 280, y, 120, "Ver sin grupo", function() F.preview = not F.preview; UpdateShown() end,
            "Muestra el panel aunque no estés en grupo (otro clic lo saca). También: /fhud lider prueba.")
        y = y - 34
        C:Slider(p, 0, y, "Segundos del pull", 3, 30, 1, function() return db().pull end, Set("pull"), nil, 160,
            "Del botón Pull y de /fhud pull (también /fhud pull 15).")
        C:Slider(p, 200, y, "Escala", 0.6, 1.6, 0.05, function() return db().scale end, Set("scale"),
            function(v) return floor(v * 100 + 0.5) .. "%" end, 160)
        y = y - 46
        C:Text(p, 0, y, "|cff999999Chequeo de roles: el 3.3.5a no lo trae, así que pregunta por el canal de " ..
            "ForeverHUD (a los que lo usan les aparece una ventanita con tanque, sanador y DPS, que se responde " ..
            "sola a los 20 s con su spec). A los demás se les pone el rol a mano con el botón Roles. Los marcos de " ..
            "banda, los cooldowns y la ventana de pelea usan esos roles. Las marcas en el piso no existen en el " ..
            "3.3.5a.|r")
    end } }
end
