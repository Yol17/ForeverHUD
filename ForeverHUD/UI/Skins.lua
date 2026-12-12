-- ForeverHUD - UI\Skins.lua
-- Motor de skins (etapa 9): pone el estilo de ForeverHUD (panel oscuro con
-- borde dorado) en las ventanas de Blizzard. Todo es reskin: las ventanas
-- siguen siendo las de Blizzard y funcionan igual; solo se oculta su arte y
-- se dibuja un panel propio detrás.
--
-- Las ventanas se describen en UI\SkinsList.lua con S:Add(). Este archivo
-- trae las piezas: ocultar arte, panel, y reconocer solos los controles de
-- Blizzard (botones, cerrar, pestañas, casillas, barras de scroll, cajas de
-- texto, desplegables y barras) por su textura, así no hace falta saber el
-- nombre de cada uno.
--
-- Idea tomada de DragonUI (MIT, NeticSoul) y de los skins clásicos de 3.3.5a:
-- el código es propio.

local H = ForeverHUD
local S = {}
H.Skin = S
local F = {}
H:RegisterFeature("skins", F)

local floor, max, lower, find, type, pairs, ipairs, select = math.floor, math.max, string.lower, string.find, type, pairs, ipairs, select

H.defaults.skins = {
    enabled = false,   -- v1.29.0: apagado; vuelve menú por menú (etapa 9.5a a 9.5j)
    off = {},          -- grupos apagados (clave = true)
    alpha = 0.92,      -- opacidad del fondo de las ventanas
    border = "ornate", -- ornate (dorado labrado) | thin (fino)
    scale = 1.1,       -- tamaño de las ventanas
    lightText = true,  -- texto claro en misiones, diálogos y cartas
}

local function DB() return H.db.skins end

S.entries = {}      -- { key, group, addon, fn }
S.groups = {}       -- orden de los grupos para la página
S.groupLabel = {}
S.errors = {}
local done = {}
local panels = {}   -- paneles de ventana (para recolorear)

---------------------------------------------------------------------------
-- Piezas básicas
---------------------------------------------------------------------------
local function Path(tex)
    if not tex or not tex.GetTexture then return "" end
    local p = tex:GetTexture()
    if type(p) ~= "string" then return "" end
    return lower(p)
end
S.Path = Path

-- Oculta una textura sin romperla: Blizzard puede seguir mostrándola u
-- ocultándola y cambiarle la imagen, pero no se ve.
function S:Kill(r)
    if type(r) == "string" then r = _G[r] end
    if not r then return end
    if r.SetAlpha then r:SetAlpha(0) end
end

local function IsKeeper(r, keep)
    if keep and keep[r] then return true end
    if r.fhudKeep then return true end
    local n = r.GetName and r:GetName()
    local p = Path(r)
    -- el retrato o ícono grande de la esquina de cada ventana se oculta
    if (n and find(n, "Portrait")) or find(p, "portrait", 1, true) or find(p, "spellbook-icon", 1, true) then return false end
    if n then
        if find(n, "Icon") or find(n, "Highlight") then return true end
        if keep and keep.pattern and find(n, keep.pattern) then return true end
    end
    if find(p, "interface\\icons\\", 1, true) then return true end
    return false
end

-- Oculta el arte (texturas) propio de un marco; no toca íconos ni a sus hijos.
-- keep: tabla de texturas a respetar, o keep.pattern (parte del nombre).
function S:Strip(f, keep)
    if type(f) == "string" then f = _G[f] end
    if not f or not f.GetRegions then return end
    if f.GetBackdrop and f:GetBackdrop() then f:SetBackdrop(nil) end
    for i = 1, f:GetNumRegions() do
        local r = select(i, f:GetRegions())
        if r and r:GetObjectType() == "Texture" and not IsKeeper(r, keep) then
            r:SetAlpha(0)
        end
    end
    return f
end

local ORNATE = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border"

local function Backdrop(f, edge, a, ornate)
    edge = edge or 12
    if ornate then
        f:SetBackdrop({
            bgFile = H.FLAT, edgeFile = ORNATE, tile = false, edgeSize = 26,
            insets = { left = 7, right = 7, top = 7, bottom = 7 },
        })
        f:SetBackdropColor(0.04, 0.04, 0.06, a or DB().alpha)
        f:SetBackdropBorderColor(1, 1, 1, 1)
        f.fhudOrnate = true
        return
    end
    local inset = floor(edge / 4 + 0.5)
    f:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, tile = false, edgeSize = edge,
        insets = { left = inset, right = inset, top = inset, bottom = inset },
    })
    local c = H.GOLD
    f:SetBackdropColor(0.04, 0.04, 0.06, a or DB().alpha)
    f:SetBackdropBorderColor(c[1], c[2], c[3], 0.95)
end
S.Backdrop = Backdrop

-- Un marco de fondo va un nivel por debajo del suyo. Si el suyo está en el
-- nivel 0, se lo sube a 1: si no, el fondo quedaría encima (oscureciendo íconos).
local function Below(p, f)
    local lv = f:GetFrameLevel()
    if lv < 1 then f:SetFrameLevel(1); lv = 1 end
    p:SetFrameLevel(lv - 1)
end
S.Below = Below

-- Panel de botón: esquinas redondeadas y relieve (degradé de bronce a oscuro)
local function Lit(p, on, sel)
    if not p or not p.grad then return end
    local c = H.GOLD
    if sel then
        p.grad:SetGradientAlpha("VERTICAL", 0.12, 0.09, 0.03, 0.97, 0.55, 0.42, 0.14, 0.97)
        p:SetBackdropBorderColor(1, 0.92, 0.6, 1)
    elseif on then
        p.grad:SetGradientAlpha("VERTICAL", 0.10, 0.08, 0.04, 0.97, 0.42, 0.32, 0.12, 0.97)
        p:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    else
        p.grad:SetGradientAlpha("VERTICAL", 0.05, 0.045, 0.035, 0.95, 0.24, 0.19, 0.08, 0.95)
        p:SetBackdropBorderColor(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1)
    end
end
S.Lit = Lit

local function ButtonPanel(b, l, t, r, bt)
    if b.fhudPanel then return b.fhudPanel end
    local p = CreateFrame("Frame", nil, b)
    p:SetPoint("TOPLEFT", b, "TOPLEFT", l or 0, -(t or 0))
    p:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -(r or 0), bt or 0)
    Below(p, b)
    p:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    local g = p:CreateTexture(nil, "BACKGROUND")
    g:SetTexture(H.FLAT)
    g:SetPoint("TOPLEFT", p, "TOPLEFT", 3, -3)
    g:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -3, 3)
    p.grad = g
    -- brillo fino arriba
    local sh = p:CreateTexture(nil, "BORDER")
    sh:SetTexture(H.FLAT)
    sh:SetPoint("TOPLEFT", g, "TOPLEFT", 0, 0)
    sh:SetPoint("TOPRIGHT", g, "TOPRIGHT", 0, 0)
    sh:SetHeight(1)
    sh:SetVertexColor(1, 0.9, 0.6, 0.25)
    p:EnableMouse(false)
    b.fhudPanel = p
    Lit(p, false)
    return p
end
S.ButtonPanel = ButtonPanel

-- Panel dorado detrás de un marco. l, t, r, b: cuánto se mete hacia adentro
-- desde cada borde (las ventanas de 3.3.5a tienen márgenes transparentes).
function S:Panel(f, l, t, r, b, edge, a)
    if type(f) == "string" then f = _G[f] end
    if not f then return end
    if f.fhudPanel then return f.fhudPanel end
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", f, "TOPLEFT", l or 0, -(t or 0))
    p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(r or 0), b or 0)
    Below(p, f)
    local orn = DB().border == "ornate" and not edge
    Backdrop(p, edge, a, orn)
    p:EnableMouse(false)
    -- franja de título: degradé dorado arriba y una línea fina debajo
    local c = H.GOLD
    local o = orn and 7 or 4
    local band = p:CreateTexture(nil, "BORDER")
    band:SetTexture(H.FLAT)
    band:SetPoint("TOPLEFT", p, "TOPLEFT", o, -o)
    band:SetPoint("TOPRIGHT", p, "TOPRIGHT", -o, -o)
    band:SetHeight(22)
    band:SetGradientAlpha("VERTICAL", c[1], c[2], c[3], 0.02, c[1], c[2], c[3], 0.22)
    local line = p:CreateTexture(nil, "BORDER")
    line:SetTexture(H.FLAT)
    line:SetVertexColor(c[1], c[2], c[3], 0.45)
    line:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
    line:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
    line:SetHeight(1)
    line:Hide()   -- la línea cruzaba los subtítulos (nivel y clase, etc.)
    p.band, p.line = band, line
    f.fhudPanel = p
    panels[#panels + 1] = p
    return p
end

-- Sin franja de título (para paneles que no son ventanas con título arriba)
function S:NoBand(f)
    local p = f and f.fhudPanel
    if p and p.band then p.band:Hide(); p.line:Hide() end
end

-- Panel chico (1 px) para controles y para íconos
local function Thin(f, pad, a)
    if f.fhudPanel then return f.fhudPanel end
    pad = pad or 0
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", f, "TOPLEFT", -pad, pad)
    p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", pad, -pad)
    Below(p, f)
    p:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    p:SetBackdropColor(0.06, 0.06, 0.08, a or 0.9)
    local c = H.GOLD
    p:SetBackdropBorderColor(c[1] * 0.6, c[2] * 0.6, c[3] * 0.6, 1)
    p:EnableMouse(false)
    f.fhudPanel = p
    return p
end
S.Thin = Thin

local function Hover(f)
    if f.fhudHover then return end
    f.fhudHover = true
    f:HookScript("OnEnter", function(self)
        local p = self.fhudPanel
        if p and p.grad then Lit(p, true, self.fhudSelected)
        elseif p then local c = H.GOLD; p:SetBackdropBorderColor(c[1], c[2], c[3], 1) end
    end)
    f:HookScript("OnLeave", function(self)
        local p = self.fhudPanel
        if p and p.grad then Lit(p, false, self.fhudSelected)
        elseif p and not self.fhudSelected then
            local c = H.GOLD
            p:SetBackdropBorderColor(c[1] * 0.6, c[2] * 0.6, c[3] * 0.6, 1)
        end
    end)
end

local function NoTex(b)
    if b.SetNormalTexture then b:SetNormalTexture("") end
    if b.SetPushedTexture then b:SetPushedTexture("") end
    if b.SetDisabledTexture then b:SetDisabledTexture("") end
    if b.SetHighlightTexture then b:SetHighlightTexture("") end
end

---------------------------------------------------------------------------
-- Controles
---------------------------------------------------------------------------
function S:Button(b)
    if type(b) == "string" then b = _G[b] end
    if not b or b.fhudSkinned then return end
    b.fhudSkinned = true
    local n = b:GetName()
    if n then for _, part in ipairs({ "Left", "Middle", "Right" }) do S:Kill(_G[n .. part]) end end
    NoTex(b)
    ButtonPanel(b, -1, -1, -1, -1)
    b.fhudKind = "button"
    Hover(b)
end

function S:Close(b)
    if type(b) == "string" then b = _G[b] end
    if not b or b.fhudSkinned then return end
    b.fhudSkinned = true
    NoTex(b)
    local p = ButtonPanel(b, 6, 6, 6, 6)
    local t = b:CreateFontString(nil, "OVERLAY")
    t:SetFont(H.FONT, 11, "OUTLINE")
    t:SetPoint("CENTER", b, "CENTER", 1, 0)
    t:SetText("x")
    t:SetTextColor(1, 0.82, 0.3)
    b.fhudX = t
    Hover(b)
    H:After(0.1, function() S:CloseSpot(b) end)
    return p
end

function S:Check(b)
    if type(b) == "string" then b = _G[b] end
    if not b or b.fhudSkinned then return end
    b.fhudSkinned = true
    b:SetNormalTexture("")
    b:SetPushedTexture("")
    local hl = b:GetHighlightTexture()
    if hl then hl:SetTexture(H.FLAT); hl:SetVertexColor(1, 1, 1, 0.12) end
    local p = ButtonPanel(b, 4, 4, 4, 4)
    Lit(p, false)
    if hl then hl:ClearAllPoints(); hl:SetPoint("TOPLEFT", p, "TOPLEFT", 3, -3); hl:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -3, 3) end
end

function S:Tab(b)
    if type(b) == "string" then b = _G[b] end
    if not b or b.fhudSkinned then return end
    b.fhudSkinned = true
    local n = b:GetName()
    if n then
        for _, part in ipairs({ "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
            S:Kill(_G[n .. part])
        end
    end
    local hl = b:GetHighlightTexture()
    if hl then hl:SetTexture(nil) end
    local p = CreateFrame("Frame", nil, b)
    local bottom = b:GetHeight() and b:GetHeight() > 28
    p:SetPoint("TOPLEFT", b, "TOPLEFT", 10, bottom and -3 or -2)
    p:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -10, bottom and 3 or 2)
    p:Hide()
    b.fhudPanel = nil
    p = ButtonPanel(b, 10, bottom and 3 or 2, 10, bottom and 3 or 2)
    Hover(b)
    S:TabState(b)
end

-- Pestaña elegida: borde claro; las demás, apagadas
function S:TabState(b)
    local p = b and b.fhudPanel
    if not p then return end
    local n = b:GetName()
    local sel = n and _G[n .. "LeftDisabled"] and _G[n .. "LeftDisabled"]:IsShown()
    if b.GetChecked and b:GetChecked() then sel = true end
    b.fhudSelected = sel
    Lit(p, false, sel)
end

function S:Scroll(sb)
    if type(sb) == "string" then sb = _G[sb] end
    if not sb or sb.fhudSkinned then return end
    sb.fhudSkinned = true
    local n = sb:GetName()
    S:Strip(sb)
    local thumb = (n and _G[n .. "ThumbTexture"]) or (sb.GetThumbTexture and sb:GetThumbTexture())
    if thumb then
        thumb:SetAlpha(1)
        thumb:SetTexture(H.FLAT)
        local c = H.GOLD
        thumb:SetVertexColor(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 0.85)
        thumb:SetWidth(max(6, (sb:GetWidth() or 16) - 8))
        if thumb:GetHeight() > 24 then thumb:SetHeight(24) end
    end
    local track = CreateFrame("Frame", nil, sb)
    track:SetPoint("TOPLEFT", sb, "TOPLEFT", 3, 0)
    track:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -3, 0)
    Below(track, sb)
    track:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    track:SetBackdropColor(0, 0, 0, 0.5)
    track:SetBackdropBorderColor(0.3, 0.25, 0.12, 1)
end

function S:Edit(e)
    if type(e) == "string" then e = _G[e] end
    if not e or e.fhudSkinned then return end
    e.fhudSkinned = true
    local n = e:GetName()
    if n then for _, part in ipairs({ "Left", "Middle", "Mid", "Right" }) do S:Kill(_G[n .. part]) end end
    local p = CreateFrame("Frame", nil, e)
    p:SetPoint("TOPLEFT", e, "TOPLEFT", -5, -1)
    p:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", 0, 1)
    Below(p, e)
    p:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    p:SetBackdropColor(0, 0, 0, 0.6)
    local c = H.GOLD
    p:SetBackdropBorderColor(c[1] * 0.6, c[2] * 0.6, c[3] * 0.6, 1)
    e.fhudPanel = p
end

function S:Dropdown(d)
    if type(d) == "string" then d = _G[d] end
    if not d or d.fhudSkinned then return end
    local n = d:GetName()
    if not n then return end
    d.fhudSkinned = true
    local L, R = _G[n .. "Left"], _G[n .. "Right"]
    S:Kill(L); S:Kill(_G[n .. "Middle"]); S:Kill(R)
    local p = CreateFrame("Frame", nil, d)
    if L and R then
        p:SetPoint("TOPLEFT", L, "TOPLEFT", 18, -18)
        p:SetPoint("BOTTOMRIGHT", R, "BOTTOMRIGHT", -16, 22)
    else
        p:SetAllPoints(d)
    end
    if d:GetFrameLevel() < 1 then d:SetFrameLevel(1) end
    p:SetFrameLevel(d:GetFrameLevel() - 1)
    p:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    p:SetBackdropColor(0, 0, 0, 0.6)
    local c = H.GOLD
    p:SetBackdropBorderColor(c[1] * 0.6, c[2] * 0.6, c[3] * 0.6, 1)
    d.fhudPanel = p
    local btn = _G[n .. "Button"]
    if btn then btn:SetFrameLevel(p:GetFrameLevel() + 2) end
end

-- Íconos (hechizos, objetos, talentos): ícono recortado y borde fino
function S:Icon(b, icon, keepNormal)
    if type(b) == "string" then b = _G[b] end
    if not b or b.fhudIcon then return end
    b.fhudIcon = true
    local n = b:GetName()
    icon = icon or (n and (_G[n .. "IconTexture"] or _G[n .. "Icon"])) or b.icon
    if type(icon) == "string" then icon = _G[icon] end
    if icon and icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    -- el fondo oscuro va en BACKGROUND: el ícono tiene que quedar arriba
    -- (3.3.5 no tiene subniveles en CreateTexture)
    if icon and icon.GetDrawLayer and icon:GetDrawLayer() == "BACKGROUND" then icon:SetDrawLayer("BORDER") end
    if not keepNormal and b.GetNormalTexture then
        local nt = b:GetNormalTexture()
        if nt then nt:SetAlpha(0) end
        if n then S:Kill(_G[n .. "NormalTexture"]) end
    end
    if b.GetPushedTexture and b:GetPushedTexture() then
        local pt = b:GetPushedTexture()
        pt:SetTexture(H.FLAT); pt:SetVertexColor(1, 1, 1, 0.2)
        if icon then pt:ClearAllPoints(); pt:SetAllPoints(icon) end
    end
    if b.GetHighlightTexture and b:GetHighlightTexture() then
        local hl = b:GetHighlightTexture()
        hl:SetTexture(H.FLAT); hl:SetVertexColor(1, 1, 1, 0.15)
        if icon then hl:ClearAllPoints(); hl:SetAllPoints(icon) end
    end
    -- Fondo oscuro detrás del ícono (se ve en los huecos vacíos) y borde
    -- dorado ENCIMA: así nunca tapa ni oscurece el ícono.
    local anchor = icon or b
    if not b.fhudIconBg and b.CreateTexture then
        local bg = b:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(H.FLAT)
        bg:SetVertexColor(0, 0, 0, 0.7)
        bg:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
        bg:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
        b.fhudIconBg = bg
    end
    local p = CreateFrame("Frame", nil, b)
    p:SetPoint("TOPLEFT", anchor, "TOPLEFT", -3, 3)
    p:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 3, -3)
    p:SetFrameLevel(b:GetFrameLevel() + 1)
    p:SetBackdrop({ edgeFile = H.BORDER, edgeSize = 9, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    local c = H.GOLD
    p:SetBackdropBorderColor(c[1] * 0.85, c[2] * 0.85, c[3] * 0.85, 1)
    p:EnableMouse(false)
    b.fhudIconPanel = p
    return p
end

-- Pestañas laterales con ícono (libro de hechizos, specs de talentos)
function S:SideTab(b)
    if type(b) == "string" then b = _G[b] end
    if not b or b.fhudSkinned then return end
    b.fhudSkinned = true
    for i = 1, b:GetNumRegions() do
        local r = select(i, b:GetRegions())
        if r and r:GetObjectType() == "Texture" and r ~= b:GetNormalTexture() and r ~= b:GetCheckedTexture()
            and r ~= b:GetHighlightTexture() and r ~= b:GetPushedTexture() then
            r:SetAlpha(0)
        end
    end
    local nt = b:GetNormalTexture()
    if nt then
        nt:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        nt:ClearAllPoints()
        nt:SetPoint("TOPLEFT", 2, -2)
        nt:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    local ct = b.GetCheckedTexture and b:GetCheckedTexture()
    if ct then ct:SetTexture(H.FLAT); ct:SetVertexColor(1, 0.85, 0.3, 0.25); ct:SetAllPoints(nt or b) end
    local hl = b:GetHighlightTexture()
    if hl then hl:SetTexture(H.FLAT); hl:SetVertexColor(1, 1, 1, 0.15); hl:SetAllPoints(nt or b) end
    ButtonPanel(b, -2, -2, -2, -2)
    Hover(b)
end

function S:Bar(bar)
    if type(bar) == "string" then bar = _G[bar] end
    if not bar or bar.fhudSkinned then return end
    bar.fhudSkinned = true
    for i = 1, bar:GetNumRegions() do
        local r = select(i, bar:GetRegions())
        if r and r:GetObjectType() == "Texture" and r ~= bar:GetStatusBarTexture() and not IsKeeper(r) then
            local p = Path(r)
            if p ~= "" and not find(p, "statusbar", 1, true) then r:SetAlpha(0) end
        end
    end
    bar:SetStatusBarTexture(H.BAR_TEX)
    Thin(bar, 1, 0.7)
end

---------------------------------------------------------------------------
-- Reconocer controles solos (recorre los hijos)
---------------------------------------------------------------------------
local function Classify(c)
    local t = c:GetObjectType()
    local n = c:GetName()
    if t == "Button" or t == "CheckButton" then
        local p = Path(c.GetNormalTexture and c:GetNormalTexture())
        if find(p, "ui-panel-button", 1, true) or find(p, "ui-dialogbox-button", 1, true) then return "button" end
        if find(p, "minimizebutton", 1, true) then return "close" end
        if find(p, "ui-checkbox", 1, true) then return "check" end
        if n and _G[n .. "LeftDisabled"] and _G[n .. "Middle"] then return "tab" end
        if n and _G[n .. "Left"] and _G[n .. "Middle"] and _G[n .. "Right"] and not _G[n .. "Button"] and
            p == "" then return "button" end
    elseif t == "Slider" then
        if n and (find(n, "ScrollBar$") or _G[n .. "ScrollUpButton"]) then return "scroll" end
    elseif t == "EditBox" then
        if n and (_G[n .. "Left"] or _G[n .. "Mid"] or _G[n .. "Middle"]) then return "edit" end
    elseif t == "Frame" then
        if n and _G[n .. "Button"] and _G[n .. "Left"] and _G[n .. "Middle"] and _G[n .. "Right"] then
            local lp = Path(_G[n .. "Left"])
            if find(lp, "ui-dropdown", 1, true) or find(lp, "common-dropdown", 1, true) then return "dropdown" end
        end
    elseif t == "StatusBar" then
        return "bar"
    elseif t == "ScrollFrame" then
        return "scrollframe"
    end
end

local function StripScrollArt(f)
    for i = 1, f:GetNumRegions() do
        local r = select(i, f:GetRegions())
        if r and r:GetObjectType() == "Texture" then
            local p = Path(r)
            if find(p, "scrollbar", 1, true) then r:SetAlpha(0) end
        end
    end
end

function S:Auto(f, depth)
    if type(f) == "string" then f = _G[f] end
    if not f or not f.GetChildren then return end
    depth = depth or 0
    if depth > 7 then return end
    local kids = { f:GetChildren() }
    for i = 1, #kids do
        local c = kids[i]
        if not c.fhudSkip then
            local k = Classify(c)
            if k == "button" then S:Button(c)
            elseif k == "close" then S:Close(c)
            elseif k == "check" then S:Check(c)
            elseif k == "tab" then S:Tab(c)
            elseif k == "scroll" then S:Scroll(c)
            elseif k == "edit" then S:Edit(c)
            elseif k == "dropdown" then S:Dropdown(c)
            elseif k == "bar" and not c.fhudNoBar then S:Bar(c)
            elseif k == "scrollframe" then StripScrollArt(c) end
            S:Auto(c, depth + 1)
        end
    end
end

-- Ventana completa: ocultar arte, panel, controles y repasar al mostrarse
-- inner: marcos de adentro cuyo arte también se oculta.
-- El panel crece para abarcar los botones de abajo que Blizzard pone fuera
-- del arte (por ejemplo "Encontrar grupo" en el buscador).
function S:Fit(f)
    local p = f and f.fhudPanel
    local ins = f and f.fhudInsets
    if not p or not ins or not f:GetLeft() then return end
    local fl, fr, ft, fb = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
    local es = f:GetEffectiveScale()
    local l, t, r, b = ins[1], ins[2], ins[3], ins[4]
    local function Scan(x, d)
        local kids = { x:GetChildren() }
        for i = 1, #kids do
            local c = kids[i]
            if c:IsShown() then
                if c.fhudKind == "button" and c:GetLeft() then
                    local k = c:GetEffectiveScale() / es
                    local cl, cr, ct, cb = c:GetLeft() * k, c:GetRight() * k, c:GetTop() * k, c:GetBottom() * k
                    l = math.min(l, cl - fl - 6)
                    r = math.min(r, fr - cr - 6)
                    b = math.min(b, cb - fb - 6)
                    t = math.min(t, ft - ct - 6)
                end
                if d < 4 then Scan(c, d + 1) end
            end
        end
    end
    Scan(f, 0)
    local key = floor(l) .. ":" .. floor(t) .. ":" .. floor(r) .. ":" .. floor(b)
    S:Title(f)
    if p.fitKey ~= key then
        p.fitKey = key
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
        p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, b)
    end
    local kids = { f:GetChildren() }
    for i = 1, #kids do
        if kids[i].fhudX then S:CloseSpot(kids[i]) end
    end
end

-- La X de cerrar: Blizzard la pone sobre su arte, que queda por fuera del
-- panel dorado. Se pasa a la esquina de adentro, dentro de la franja.
function S:CloseSpot(b)
    local par = b and b:GetParent()
    local p = par and par.fhudPanel
    if not p or not p.band or b.fhudSpotted then return end
    local bt, br, pt, pr = b:GetTop(), b:GetRight(), p:GetTop(), p:GetRight()
    if not bt or not pt then return end
    -- solo la X de la esquina de arriba a la derecha
    if math.abs(bt - pt) > 45 or br < pr - 60 then b.fhudSpotted = true; return end
    b.fhudSpotted = true
    local o = p.fhudOrnate and 7 or 4
    local w = b:GetWidth() or 32
    local inset = 6 * w / 32
    b:ClearAllPoints()
    b:SetPoint("TOPRIGHT", p, "TOPRIGHT", -(o + 1 - inset), -(o + 1 - inset))
end

-- Título de la ventana: Blizzard lo pone pensando en su arte y queda pegado
-- al borde. Se centra en la franja de título del panel.
function S:Title(f)
    local p = f.fhudPanel
    if not p or f.fhudTitleDone or not p:GetTop() then return end
    local pt, pl, pr = p:GetTop(), p:GetLeft(), p:GetRight()
    local mid = (pl + pr) / 2
    local cands = {}
    for i = 1, f:GetNumRegions() do
        local r = select(i, f:GetRegions())
        if r and r:GetObjectType() == "FontString" then cands[#cands + 1] = r end
    end
    local n = f:GetName()
    if n then
        for _, suf in ipairs({ "TitleText", "Title", "HeaderText", "NameText" }) do
            local r = _G[n .. suf]
            if r and r.GetObjectType and r:GetObjectType() == "FontString" then cands[#cands + 1] = r end
        end
    end
    local o = (p.fhudOrnate and 7 or 4)
    local best, bestTop
    for _, r in ipairs(cands) do
        local top, l, rr = r:GetTop(), r:GetLeft(), r:GetRight()
        if top and l and r:IsShown() and (r:GetText() or "") ~= "" then
            local cx = (l + rr) / 2
            -- arriba de todo (sobre el borde o la franja) y centrado: es el título
            if top > pt - 30 and math.abs(cx - mid) < 70 and (not bestTop or top > bestTop) then
                best, bestTop = r, top
            end
        end
    end
    -- solo si está mal puesto (más arriba de la mitad de la franja)
    if best and bestTop > pt - o - 6 then
        best:ClearAllPoints()
        best:SetPoint("TOP", p, "TOP", 0, -(o + 5))
    end
    if best then f.fhudTitleDone = true end
end

S.scaled = {}
function S:Scale(f)
    if not f or f == WorldMapFrame then return end
    if not f.fhudScaled then f.fhudScaled = true; S.scaled[#S.scaled + 1] = f end
    if f.IsProtected and f:IsProtected() and InCombatLockdown() then return end
    f:SetScale(DB().scale or 1)
end

function S:Window(f, l, t, r, b, inner, keep)
    if type(f) == "string" then f = _G[f] end
    if not f then return end
    S:Strip(f, keep)
    S:Panel(f, l, t, r, b)
    f.fhudInsets = { l or 0, t or 0, r or 0, b or 0 }
    S:Scale(f)
    if inner then for _, x in ipairs(inner) do S:Strip(x, keep) end end
    -- retratos y "ojos" de la esquina (son marcos aparte en algunas ventanas)
    local kids = { f:GetChildren() }
    for i = 1, #kids do
        local n = kids[i]:GetName()
        if n and (find(n, "Portrait") or find(n, "EyeFrame$")) then kids[i]:SetAlpha(0) end
    end
    S:Auto(f)
    if not f.fhudShowHook then
        f.fhudShowHook = true
        f:HookScript("OnShow", function(self)
            S:Auto(self)
            H:After(0.05, function() S:Fit(self) end)
        end)
    end
    return f
end

-- Texto claro (para ventanas que en Blizzard tienen texto negro sobre pergamino)
function S:Light(fs, r, g, b)
    if type(fs) == "string" then fs = _G[fs] end
    if fs and fs.SetTextColor and DB().lightText then fs:SetTextColor(r or 1, g or 1, b or 1) end
end

function S:LightAll(list, r, g, b)
    for _, n in ipairs(list) do S:Light(n, r, g, b) end
end

---------------------------------------------------------------------------
-- Registro de ventanas
---------------------------------------------------------------------------
-- group: clave del grupo (se prende o apaga junto). addon: ventana que carga
-- Blizzard solo al usarla (Blizzard_TalentUI, ...).
function S:Group(key, label)
    if not S.groupLabel[key] then S.groups[#S.groups + 1] = key end
    S.groupLabel[key] = label
end

function S:Add(key, group, addon, fn)
    S.entries[#S.entries + 1] = { key = key, group = group, addon = addon, fn = fn }
end

local function Run(e)
    if done[e.key] then return end
    if not DB().enabled or DB().off[e.group] then return end
    if e.addon and not IsAddOnLoaded(e.addon) then return end
    done[e.key] = true
    local ok, err = pcall(e.fn, S)
    if not ok then
        S.errors[#S.errors + 1] = e.key .. ": " .. tostring(err)
        H:Print("|cffff8040skin de \"" .. e.key .. "\" con error:|r " .. tostring(err) .. "  (/fhud skins para ver todos)")
    end
end

function S:RunAll()
    for _, e in ipairs(S.entries) do Run(e) end
end

function S:Recolor()
    local c = H.GOLD
    for _, p in ipairs(panels) do
        p:SetBackdropColor(0.04, 0.04, 0.06, DB().alpha)
        if p.fhudOrnate then p:SetBackdropBorderColor(1, 1, 1, 1) else p:SetBackdropBorderColor(c[1], c[2], c[3], 0.95) end
    end
    for _, f in ipairs(S.scaled) do S:Scale(f) end
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        for _, e in ipairs(S.entries) do if e.addon == name then Run(e) end end
    end
end)

function F:Create()
    ev:RegisterEvent("ADDON_LOADED")
    -- Pestañas: estado elegido
    if PanelTemplates_SelectTab then
        hooksecurefunc("PanelTemplates_SelectTab", function(tab) S:TabState(tab) end)
        hooksecurefunc("PanelTemplates_DeselectTab", function(tab) S:TabState(tab) end)
    end
    if PanelTemplates_SetTab then
        hooksecurefunc("PanelTemplates_SetTab", function(frame)
            local n = frame and frame.GetName and frame:GetName()
            if not n or not frame.numTabs then return end
            for i = 1, frame.numTabs do S:TabState(_G[n .. "Tab" .. i]) end
        end)
    end
    S:RunAll()
    H.commands["skins"] = function()
        if #S.errors == 0 then H:Print("skins: sin errores (" .. #S.entries .. " ventanas registradas).") return end
        for _, e in ipairs(S.errors) do H:Print("|cffff8040" .. e .. "|r") end
    end
end

function F:Refresh()
    if DB().enabled then S:RunAll() end
    S:Recolor()
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
function F:ConfigPages()
    return { { key = "skins", title = "Ventanas", build = function(C, p)
        local db = DB
        local y = 0
        C:Header(p, 0, y, "Ventanas de Blizzard con el estilo de ForeverHUD")
        y = y - 24
        C:Check(p, 0, y, "Cambiar el aspecto de las ventanas", function() return db().enabled end, function(v)
            db().enabled = v
            F:Refresh()
            if not v then H:Print("las ventanas vuelven al aspecto de Blizzard con /reload.") end
        end, "Son las mismas ventanas de Blizzard: solo cambia el aspecto. Lo que apagues vuelve a Blizzard con /reload.")
        y = y - 30
        C:Slider(p, 0, y, "Opacidad del fondo", 0.5, 1, 0.02, function() return db().alpha end, function(v)
            db().alpha = v; S:Recolor()
        end, function(v) return floor(v * 100 + 0.5) .. "%" end, 180)
        C:Check(p, 230, y - 8, "Texto claro en misiones y diálogos", function() return db().lightText end, function(v)
            db().lightText = v
        end, "Blizzard escribe en negro sobre pergamino; sobre el fondo oscuro se pasa a blanco y dorado.")
        y = y - 50
        C:Slider(p, 0, y, "Tamaño de las ventanas", 0.8, 1.4, 0.05, function() return db().scale end, function(v)
            db().scale = v; S:Recolor()
        end, function(v) return floor(v * 100 + 0.5) .. "%" end, 180)
        C:Dropdown(p, 250, y, "Borde de las ventanas", 180, {
            { text = "Dorado labrado", value = "ornate" },
            { text = "Fino", value = "thin" },
        }, function() return db().border end, function(v)
            db().border = v
            H:Print("el borde de las ventanas cambia con /reload.")
        end)
        y = y - 54
        C:Text(p, 0, y, "|cff999999Grupos (apagá el que se vea mal y avisá):|r")
        y = y - 18
        local col = 0
        for _, g in ipairs(S.groups) do
            C:Check(p, col * 270, y, S.groupLabel[g], function() return not db().off[g] end, function(v)
                db().off[g] = (not v) or nil
                F:Refresh()
                if not v then H:Print("\"" .. S.groupLabel[g] .. "\" vuelve a Blizzard con /reload.") end
            end, "Le cambia el aspecto a estas ventanas del juego. Si alguna se ve mal, apagala y avisá.")
            col = col + 1
            if col == 2 then col = 0; y = y - 24 end
        end
        if col ~= 0 then y = y - 24 end
        y = y - 10
        C:Text(p, 0, y, "|cff999999/fhud skins muestra si alguna ventana tuvo un error al cambiarle el aspecto.|r")
    end } }
end
