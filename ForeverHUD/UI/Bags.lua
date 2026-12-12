-- ForeverHUD - UI\Bags.lua
-- Etapa 14 (v1.44.0): bolsas y banco unificados.
-- El usuario eligió la maqueta B (11/12/2026): una sola ventana; al hablar con
-- el banquero se agranda con el banco a la izquierda y las bolsas a la
-- derecha, un solo buscador, pestañas de filtro abajo (como las del panel de
-- personaje). Y como opción, la vista de la maqueta C: los objetos agrupados
-- por secciones (Equipo, Consumibles, Materiales, Misión, Otros, Basura).
--
-- Lo que suma (nada de esto lo trae el 3.3.5a):
--   * buscador, filtros, botón Ordenar (sin SortBags: mueve de a un objeto),
--     guardar los materiales en el banco de un clic,
--   * borde por calidad, nivel de objeto o GearScore, marca BiS, brillo en
--     lo nuevo, moneda en la basura, rojo en lo que tu clase no puede usar,
--   * casillas libres por tipo de bolsa, oro, llavero,
--   * bolsas y banco de tus otros personajes (copia guardada en la cuenta) y
--     en el tooltip cuántos tenés de cada objeto y en qué personaje.
--
-- Los botones de los objetos son los de Blizzard (ContainerFrameItemButtonTemplate):
-- clic derecho para usar, arrastrar, Shift+clic, todo sigue igual.
--
-- Las tablas de armaduras y armas por clase (para teñir de rojo) están
-- adaptadas de DragonUI, bags_usability.lua:
--   Copyright (c) 2026 NeticSoul and DragonUI contributors. MIT License
--   (texto completo en ForeverHUD\LICENSE-DragonUI.txt).

local H = ForeverHUD
local F = {}
H:RegisterFeature("bags", F)
H.Bags = F

H.defaults.bags = {
    enabled = true,      -- reemplaza las bolsas y el banco de Blizzard (se aplica con /reload)
    view = "slots",      -- slots: cada objeto en su casilla | sections: por secciones
    bagCols = 12,        -- columnas de las bolsas
    bankCols = 14,       -- columnas del banco
    scale = 1,
    quality = true,      -- borde del color de la calidad
    ilvl = "ilvl",       -- ilvl | gs | none: número sobre el equipo
    bis = true,          -- estrella en tu BiS
    newItems = true,     -- brillo en lo nuevo
    junk = true,         -- moneda y atenuado en la basura
    unusable = true,     -- rojo en lo que no podés usar
    tooltipCount = true, -- cuántos tenés en el tooltip
    folded = { free = true }, -- secciones plegadas (vista por secciones)
}
local function DB() return H.db.bags end

local floor, ceil, max, min, format = math.floor, math.ceil, math.max, math.min, string.format
local band = bit.band

local SLOT, STEP = 37, 41   -- tamaño de cada casilla y paso de la grilla
local PAD = 16
local BAGS = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }
local MAX_ROWS = 14         -- más filas que esto: se suman columnas solas

local CATS = {
    { k = "eq", n = "Equipo" }, { k = "co", n = "Consumibles" }, { k = "ma", n = "Materiales" },
    { k = "qu", n = "Misión" }, { k = "ot", n = "Otros" }, { k = "ju", n = "Basura" },
}
local CAT_ORDER = { eq = 1, co = 2, ma = 3, qu = 4, ot = 5, ju = 6 }
local FAMILY = { [1] = "Flechas", [2] = "Balas", [4] = "Almas", [8] = "Peletería", [16] = "Inscripción",
    [32] = "Hierbas", [64] = "Encantamiento", [128] = "Ingeniería", [512] = "Gemas", [1024] = "Minería" }

local S = {           -- estado
    view = nil,       -- personaje que se mira (nil = este)
    filter = "all",
    query = nil,
    bankOpen = false,
    showBank = false, -- ver el banco guardado lejos del banquero
    stamp = 0,
    dirty = {},
    idx = {},
    errs = {},
}
local U = { halves = {}, tabs = {} } -- interfaz
local live = {}       -- [bolsa][casilla] = botón de Blizzard
local holders = {}    -- [bolsa] = marco padre con el ID de la bolsa
local fakes = {}      -- botones de solo lectura (otro personaje o banco guardado)
local nLive = 0

local function Err(where, e)
    local msg = tostring(e)
    -- (v1.44.2) el mismo error se vuelve a avisar cada 30 segundos (antes, una sola vez)
    local now = GetTime()
    if S.errs[msg] and now - S.errs[msg] < 30 then return end
    S.errs[msg] = now
    H:Print("|cffff4040ERROR en bolsas (" .. where .. "):|r " .. msg)
end

local function Safe(where, fn, ...)
    local ok, e = pcall(fn, ...)
    if not ok then Err(where, e) end
    return ok
end

local ACC = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n" }
local function Norm(t)
    t = tostring(t or ""):gsub("[\195][\128-\191]", function(ch) return ACC[ch] or ch end)
    return (t:lower())
end

local function Shown(f, on) if on then f:Show() else f:Hide() end end
local function ItemID(link) return link and tonumber(tostring(link):match("item:(%d+)")) end
local function MyKey() return H:CharKey() end
local function IsBank(bag) return bag == -1 or bag >= 5 end

---------------------------------------------------------------------------
-- Datos de los objetos
---------------------------------------------------------------------------
local CLS
local function Classes()
    if CLS then return CLS end
    CLS = {}
    local t = { GetAuctionItemClasses() }
    local keys = { "weapon", "armor", "container", "consumable", "glyph", "trade",
        "projectile", "quiver", "recipe", "gem", "misc", "quest" }
    for i, k in ipairs(keys) do if t[i] then CLS[t[i]] = k end end
    return CLS
end

local infoCache = {}
local function Info(link)
    if not link then return nil end
    local i = infoCache[link]
    if i then return i end
    local name, _, q, ilvl, req, typ, sub, stack, loc, tex, price = GetItemInfo(link)
    if not name then S.pending = true; return nil end
    i = { id = ItemID(link), name = name, q = q or 1, ilvl = ilvl or 0, req = req or 0,
        cls = Classes()[typ] or "misc", typ = typ, sub = sub, stack = stack or 1, loc = loc or "",
        tex = tex, price = price or 0 }
    i.norm = Norm(name .. " " .. (typ or "") .. " " .. (sub or ""))
    infoCache[link] = i
    return i
end

local function Kept(id)
    local v = H.db.vendor
    return v and v.keep and id and v.keep[id]
end

local function CatOf(i, quest)
    if not i then return "ot" end
    if quest or i.cls == "quest" then return "qu" end
    if i.q == 0 and not Kept(i.id) then return "ju" end
    local c = i.cls
    if c == "weapon" or c == "armor" then return "eq" end
    if c == "consumable" or c == "glyph" or c == "projectile" then return "co" end
    if c == "trade" or c == "gem" then return "ma" end
    return "ot"
end

local function IsEquip(i)
    return i and (i.cls == "weapon" or i.cls == "armor") and i.loc ~= "" and i.loc ~= "INVTYPE_BAG"
end

-- BiS (addon aparte, se carga solo la primera vez)
local bisCache = {}
local function BiS(id)
    if not id or not DB().bis then return nil end
    local v = bisCache[id]
    if v ~= nil then return v or nil end
    local B = H.features.bis and H.features.bis.Load and H.features.bis:Load(true)
    v = B and B.Tag and B:Tag(id) or false
    bisCache[id] = v
    return v or nil
end

---------------------------------------------------------------------------
-- Objetos que tu clase no puede usar (adaptado de DragonUI, MIT)
---------------------------------------------------------------------------
local Usable = {}
do
    -- true = siempre; número = desde ese nivel (instructor)
    local ARMOR = {
        MAGE = { cloth = true }, PRIEST = { cloth = true }, WARLOCK = { cloth = true },
        ROGUE = { cloth = true, leather = true }, DRUID = { cloth = true, leather = true },
        HUNTER = { cloth = true, leather = true, mail = 40 }, SHAMAN = { cloth = true, leather = true, mail = 40 },
        WARRIOR = { cloth = true, leather = true, mail = 40, plate = 40 },
        PALADIN = { cloth = true, leather = true, mail = true, plate = 40 },
        DEATHKNIGHT = { cloth = true, leather = true, mail = true, plate = true },
    }
    local SHIELD = { WARRIOR = true, PALADIN = true, SHAMAN = true }
    local WEAPONS = {
        MAGE = { dagger = true, staff = true, sword1h = true, wand = true },
        PRIEST = { dagger = true, mace1h = true, staff = true, wand = true },
        WARLOCK = { dagger = true, staff = true, sword1h = true, wand = true },
        ROGUE = { bow = true, crossbow = true, dagger = true, fist = true, gun = true, mace1h = true,
            sword1h = true, thrown = true },
        DRUID = { dagger = true, fist = true, mace1h = true, mace2h = true, staff = true, polearm = true },
        HUNTER = { bow = true, crossbow = true, gun = true, dagger = true, fist = true, axe1h = true,
            axe2h = true, sword1h = true, sword2h = true, polearm = true, staff = true, thrown = true },
        SHAMAN = { axe1h = true, axe2h = true, mace1h = true, mace2h = true, staff = true, dagger = true, fist = true },
        WARRIOR = { axe1h = true, axe2h = true, bow = true, gun = true, mace1h = true, mace2h = true,
            polearm = true, sword1h = true, sword2h = true, staff = true, fist = true, dagger = true,
            thrown = true, crossbow = true },
        PALADIN = { axe1h = true, axe2h = true, mace1h = true, mace2h = true, sword1h = true, sword2h = true, polearm = true },
        DEATHKNIGHT = { axe1h = true, axe2h = true, mace1h = true, mace2h = true, sword1h = true,
            sword2h = true, polearm = true },
    }
    local ARMOR_SLOTS = { INVTYPE_HEAD = 1, INVTYPE_SHOULDER = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1,
        INVTYPE_WAIST = 1, INVTYPE_LEGS = 1, INVTYPE_FEET = 1, INVTYPE_WRIST = 1, INVTYPE_HAND = 1 }
    local armorKey, weaponKey
    local function Keys()
        if armorKey then return end
        armorKey, weaponKey = {}, {}
        local _, cloth, leather, mail, plate = GetAuctionItemSubClasses(2)
        if cloth then armorKey[cloth] = "cloth" end
        if leather then armorKey[leather] = "leather" end
        if mail then armorKey[mail] = "mail" end
        if plate then armorKey[plate] = "plate" end
        local names = { "axe1h", "axe2h", "bow", "gun", "mace1h", "mace2h", "polearm", "sword1h", "sword2h",
            "staff", "fist", "misc", "dagger", "thrown", "crossbow", "wand", "fishing" }
        local subs = { GetAuctionItemSubClasses(1) }
        for n, k in ipairs(names) do if subs[n] then weaponKey[subs[n]] = k end end
    end
    local scan, scanName
    local function RedLine(link)
        if not scan then
            scan = CreateFrame("GameTooltip", "ForeverHUDBagScanTip", nil, "GameTooltipTemplate")
            scanName = scan:GetName()
        end
        scan:SetOwner(WorldFrame, "ANCHOR_NONE")
        scan:ClearLines()
        if not pcall(scan.SetHyperlink, scan, link) then return nil end
        local n = scan:NumLines() or 0
        if n < 2 then return nil end
        for l = 2, n do
            for _, side in ipairs({ "TextLeft", "TextRight" }) do
                local fs = _G[scanName .. side .. l]
                if fs and fs:IsShown() and (fs:GetText() or "") ~= "" then
                    local r, g, b = fs:GetTextColor()
                    if r and r > 0.9 and g < 0.2 and b < 0.2 then return true end
                end
            end
        end
        return false
    end
    local cache = {}
    function Usable.Wipe() wipe(cache) end
    -- true si no lo podés usar
    function Usable.No(link, i)
        if not i or not DB().unusable then return false end
        if i.cls ~= "weapon" and i.cls ~= "armor" and i.cls ~= "recipe" then return false end
        local v = cache[link]
        if v ~= nil then return v end
        Keys()
        local _, class = UnitClass("player")
        local lvl = UnitLevel("player")
        if i.req > lvl then v = true
        elseif i.loc == "INVTYPE_SHIELD" then v = not SHIELD[class]
        elseif i.cls == "armor" and ARMOR_SLOTS[i.loc] and armorKey[i.sub] then
            local r = ARMOR[class] and ARMOR[class][armorKey[i.sub]]
            v = (not r) or (type(r) == "number" and lvl < r)
        elseif i.cls == "weapon" and weaponKey[i.sub] and weaponKey[i.sub] ~= "misc" and weaponKey[i.sub] ~= "fishing" then
            v = not (WEAPONS[class] and WEAPONS[class][weaponKey[i.sub]])
        end
        if not v then
            local red = RedLine(link)
            if red == nil then return false end -- todavía no está en la caché: se vuelve a mirar
            v = red
        end
        cache[link] = v and true or false
        return cache[link]
    end
end

---------------------------------------------------------------------------
-- Copia guardada (en la cuenta) de las bolsas y el banco de cada personaje
---------------------------------------------------------------------------
local function Store()
    ForeverHUDGlobal = ForeverHUDGlobal or {}
    ForeverHUDGlobal.inv = ForeverHUDGlobal.inv or {}
    return ForeverHUDGlobal.inv
end

local function MyData()
    local s, k = Store(), MyKey()
    local d = s[k]
    if not d then d = {}; s[k] = d end
    if not d.class then
        local _, class = UnitClass("player")
        d.class, d.name, d.realm = class, UnitName("player"), GetRealmName()
    end
    return d
end

local function SaveBag(bag)
    local d = MyData()
    local box = IsBank(bag) and "bank" or "bags"
    d[box] = d[box] or {}
    local n = GetContainerNumSlots(bag) or 0
    local t = { size = n }
    if bag > 0 then t.link = GetInventoryItemLink("player", ContainerIDToInventoryID(bag)) end
    if bag ~= 0 and bag ~= -1 then local _, fam = GetContainerNumFreeSlots(bag); t.fam = fam or 0 end
    for s = 1, n do
        local link = GetContainerItemLink(bag, s)
        if link then
            local _, c = GetContainerItemInfo(bag, s)
            t[s] = (c or 1) .. ";" .. link
        end
    end
    d[box][bag] = t
    if IsBank(bag) then d.bankTime = time(); d.bankSlots = GetNumBankSlots() end
    S.idx[MyKey()] = nil
end

local function SaveMoney() MyData().money = GetMoney() end

local function Parse(v)
    if not v then return nil end
    local c, link = v:match("^(%d+);(.*)$")
    return link, tonumber(c) or 1
end

-- Cantidades por objeto de otro personaje: { [id] = { bolsas, banco } }
local function Index(key)
    local x = S.idx[key]
    if x then return x end
    x = {}
    local d = Store()[key]
    if d then
        for b, box in ipairs({ "bags", "bank" }) do
            for _, t in pairs(d[box] or {}) do
                for s = 1, t.size or 0 do
                    local link, c = Parse(t[s])
                    local id = ItemID(link)
                    if id then
                        local e = x[id]
                        if not e then e = { 0, 0 }; x[id] = e end
                        e[b] = e[b] + c
                    end
                end
            end
        end
    end
    S.idx[key] = x
    return x
end

local function Chars()
    local list, realm = {}, GetRealmName()
    for k, d in pairs(Store()) do
        if d.realm == realm and d.bags then list[#list + 1] = k end
    end
    table.sort(list, function(a, b)
        if a == MyKey() then return true elseif b == MyKey() then return false end
        return a < b
    end)
    return list
end

local function ClassHex(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not c then return "|cffffffff" end
    return format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

---------------------------------------------------------------------------
-- Objetos nuevos: lo que aumentó desde la última vez que cerraste la ventana
---------------------------------------------------------------------------
local seen
local function BagCounts()
    local t = {}
    for _, bag in ipairs(BAGS) do
        for s = 1, GetContainerNumSlots(bag) or 0 do
            local id = ItemID(GetContainerItemLink(bag, s))
            if id then
                local _, c = GetContainerItemInfo(bag, s)
                t[id] = (t[id] or 0) + (c or 1)
            end
        end
    end
    return t
end
local function Snap() seen = BagCounts() end
local function IsNew(id, nowCount)
    if not DB().newItems or not seen or not id then return false end
    return (nowCount or 0) > (seen[id] or 0)
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
local EMPTY = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"

-- Lo que se dibuja encima del objeto (borde, nivel, BiS, basura, rojo, nuevo)
local function Deco(b)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetTexture(EMPTY)
    b.bg:SetAllPoints()
    local ov = CreateFrame("Frame", nil, b)
    ov:SetAllPoints()
    ov:SetFrameLevel(b:GetFrameLevel() + 4)
    b.ov = ov
    b.red = ov:CreateTexture(nil, "BACKGROUND")
    b.red:SetTexture(1, 0.1, 0.05, 0.42)
    b.red:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
    b.red:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.red:Hide()
    b.qb = ov:CreateTexture(nil, "ARTWORK")
    b.qb:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    b.qb:SetBlendMode("ADD")
    b.qb:SetWidth(66); b.qb:SetHeight(66)
    b.qb:SetPoint("CENTER", b, "CENTER", 0, 1)
    b.qb:Hide()
    b.glow = ov:CreateTexture(nil, "ARTWORK")
    b.glow:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    b.glow:SetBlendMode("ADD")
    b.glow:SetVertexColor(1, 0.85, 0.3)
    b.glow:SetAllPoints()
    b.glow:Hide()
    local ag = b.glow:CreateAnimationGroup()
    local a = ag:CreateAnimation("Alpha")
    a:SetChange(-0.7)
    a:SetDuration(0.8)
    ag:SetLooping("BOUNCE")
    b.glowAnim = ag
    b.lv = ov:CreateFontString(nil, "OVERLAY")
    b.lv:SetFont(H.FONT, 11, "OUTLINE")
    b.lv:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
    b.star = ov:CreateTexture(nil, "OVERLAY")
    b.star:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    b.star:SetWidth(13); b.star:SetHeight(13)
    b.star:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
    b.star:Hide()
    b.coin = ov:CreateTexture(nil, "OVERLAY")
    b.coin:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    b.coin:SetWidth(11); b.coin:SetHeight(11)
    b.coin:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, -2)
    b.coin:Hide()
    b.free = ov:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    b.free:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.free:Hide()
end

local function Paint(b, e)
    local i, db = e.info, DB()
    b.lv:SetText("")
    b.qb:Hide(); b.star:Hide(); b.coin:Hide(); b.red:Hide(); b.free:Hide()
    if b.glow:IsShown() then b.glowAnim:Stop(); b.glow:Hide() end
    if not i then return end
    if db.quality and i.q >= 2 then
        local r, g, bl = GetItemQualityColor(i.q)
        b.qb:SetVertexColor(r, g, bl, 0.75)
        b.qb:Show()
    end
    if db.ilvl ~= "none" and IsEquip(i) and i.q >= 2 and i.ilvl > 1 then
        local n = i.ilvl
        if db.ilvl == "gs" and H.Gear and H.Gear.ItemScore then n = H.Gear.ItemScore(e.link) or n end
        local r, g, bl = GetItemQualityColor(i.q)
        b.lv:SetTextColor(r, g, bl)
        b.lv:SetText(n)
    end
    if BiS(i.id) then b.star:Show() end
    if e.cat == "ju" and db.junk then b.coin:Show() end
    if e.no then b.red:Show() end
    if e.new then b.glow:Show(); b.glowAnim:Play() end
end

local function OnHoverNew(b)
    if b.entry and b.entry.new and seen then
        local id = b.entry.info and b.entry.info.id
        if id then seen[id] = BagCounts()[id] or 0 end
        b.entry.new = false
        b.glowAnim:Stop(); b.glow:Hide()
    end
end

local function BankOnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if not GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(self:GetID())) then
        GameTooltip:Hide()
    end
    CursorUpdate(self)
    OnHoverNew(self)
end

local function Holder(bag)
    local h = holders[bag]
    if h then return h end
    h = CreateFrame("Frame", nil, U.win)
    h:SetID(bag)
    h:SetAllPoints(U.win)
    holders[bag] = h
    return h
end

local function LiveButton(bag, slot)
    live[bag] = live[bag] or {}
    local b = live[bag][slot]
    if b then return b end
    nLive = nLive + 1
    b = CreateFrame("Button", "ForeverHUDBagItem" .. nLive, Holder(bag), "ContainerFrameItemButtonTemplate")
    b:SetID(slot)
    b:SetWidth(SLOT); b:SetHeight(SLOT)
    local name = b:GetName()
    b.icon = _G[name .. "IconTexture"]
    b.quest = _G[name .. "IconQuestTexture"]
    b.cd = _G[name .. "Cooldown"]
    Deco(b)
    if bag == -1 then
        b:SetScript("OnEnter", BankOnEnter)
        b.UpdateTooltip = BankOnEnter
    else
        b:HookScript("OnEnter", OnHoverNew)
    end
    live[bag][slot] = b
    return b
end

local function FakeButton(n)
    local b = fakes[n]
    if b then return b end
    b = CreateFrame("Button", nil, U.win)
    b:SetWidth(SLOT); b:SetHeight(SLOT)
    b.icon = b:CreateTexture(nil, "BORDER")
    b.icon:SetAllPoints()
    local nt = b:CreateTexture(nil, "ARTWORK")
    nt:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    nt:SetWidth(64); nt:SetHeight(64)
    nt:SetPoint("CENTER", b, "CENTER", 0, -1)
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -5, 2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    Deco(b)
    b:SetScript("OnEnter", function(self)
        local e = self.entry
        if not (e and e.link) then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        local e = self.entry
        if e and e.link and IsModifiedClick() then HandleModifiedItemClick(e.link) end
    end)
    fakes[n] = b
    return b
end

---------------------------------------------------------------------------
-- Lo que hay en cada mitad (bolsas o banco)
---------------------------------------------------------------------------
local function Entry(e)
    e.info = Info(e.link)
    if e.link then
        e.cat = CatOf(e.info, e.quest)
        e.no = Usable.No(e.link, e.info)
    end
    return e
end

local function LiveEntries(list)
    local out, counts = {}, (not IsBank(list[1])) and BagCounts() or nil
    for _, bag in ipairs(list) do
        for s = 1, GetContainerNumSlots(bag) or 0 do
            local tex, count, locked = GetContainerItemInfo(bag, s)
            local link = tex and GetContainerItemLink(bag, s)
            local isQ, qid, active = GetContainerItemQuestInfo(bag, s)
            local e = Entry({ bag = bag, slot = s, link = link, tex = tex, count = count or 0, locked = locked,
                quest = isQ or qid, qid = qid, qActive = active, live = true })
            if counts and e.info then e.new = IsNew(e.info.id, counts[e.info.id]) end
            out[#out + 1] = e
        end
    end
    return out
end

local function CachedEntries(box, list)
    local out = {}
    if not box then return out end
    for _, bag in ipairs(list) do
        local t = box[bag]
        for s = 1, (t and t.size) or 0 do
            local link, c = Parse(t[s])
            local tex = link and (select(10, GetItemInfo(link)) or "Interface\\Icons\\INV_Misc_QuestionMark")
            out[#out + 1] = Entry({ bag = bag, slot = s, link = link, tex = tex, count = c or 0 })
        end
    end
    return out
end

local function Matches(e)
    if S.filter ~= "all" then
        if not e.link or e.cat ~= S.filter then return false end
    end
    if S.query then
        if not (e.info and e.info.norm:find(S.query, 1, true)) then return false end
    end
    return true
end

local function Less(a, b)
    local ia, ib = a.info, b.info
    if (a.new and 1 or 0) ~= (b.new and 1 or 0) then return a.new and true or false end
    if ia and ib then
        if ia.q ~= ib.q then return ia.q > ib.q end
        if ia.ilvl ~= ib.ilvl then return ia.ilvl > ib.ilvl end
        if ia.name ~= ib.name then return ia.name < ib.name end
    elseif ia or ib then
        return ia and true or false
    end
    if (a.count or 0) ~= (b.count or 0) then return (a.count or 0) > (b.count or 0) end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.slot < b.slot
end

---------------------------------------------------------------------------
-- Dibujar
---------------------------------------------------------------------------
local function Place(half, e, x, y, extra)
    local b
    if e.live then
        b = LiveButton(e.bag, e.slot)
        SetItemButtonTexture(b, e.tex)
        SetItemButtonCount(b, e.count)
        SetItemButtonDesaturated(b, e.locked, 0.5, 0.5, 0.5)
        if e.qid and not e.qActive then
            b.quest:SetTexture(TEXTURE_ITEM_QUEST_BANG); b.quest:Show()
        elseif e.quest then
            b.quest:SetTexture(TEXTURE_ITEM_QUEST_BORDER); b.quest:Show()
        else
            b.quest:Hide()
        end
        if e.tex then
            ContainerFrame_UpdateCooldown(e.bag, b)
            b.hasItem = 1
        else
            b.cd:Hide()
            b.hasItem = nil
        end
        b.readable = nil
    else
        S.nFake = S.nFake + 1
        b = FakeButton(S.nFake)
        b.icon:SetTexture(e.tex)
        b.icon:SetVertexColor(1, 1, 1)
        if e.tex then b.icon:Show() else b.icon:Hide() end
        b.count:SetText((e.count or 0) > 1 and e.count or "")
    end
    b.entry = e
    Paint(b, e)
    if e.cat == "ju" and DB().junk and e.tex then b.icon:SetVertexColor(0.55, 0.55, 0.55) end
    if extra then b.free:SetText(extra); b.free:Show() end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", half.content, "TOPLEFT", x, y)
    b:SetAlpha((S.filter == "all" and not S.query) and 1 or (e.link and Matches(e) and 1 or 0.22))
    if S.hiBag == e.bag then b:LockHighlight() else b:UnlockHighlight() end
    b.stamp = S.stamp
    b:Show()
    if GameTooltip:IsOwned(b) and b.UpdateTooltip then pcall(b.UpdateTooltip, b) end
    return b
end

local function Cols(n, want)
    return max(want, ceil(n / MAX_ROWS))
end

local function Head(half, n)
    half.heads = half.heads or {}
    local h = half.heads[n]
    if not h then
        h = CreateFrame("Button", nil, half.content)
        h:SetHeight(20)
        h.arrow = h:CreateTexture(nil, "ARTWORK")
        h.arrow:SetWidth(14); h.arrow:SetHeight(14)
        h.arrow:SetPoint("LEFT", h, "LEFT", 0, 0)
        h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        h.text:SetPoint("LEFT", h.arrow, "RIGHT", 4, 0)
        h.right = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        h.right:SetPoint("RIGHT", h, "RIGHT", 0, 0)
        h.line = h:CreateTexture(nil, "ARTWORK")
        h.line:SetTexture(1, 0.82, 0, 0.25)
        h.line:SetHeight(1)
        h.line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
        h.line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
        h:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        h:SetScript("OnClick", function(self)
            local f = DB().folded
            f[self.key] = not f[self.key] or nil
            H:Sound("igMainMenuOptionCheckBoxOn")
            F:Render()
        end)
        half.heads[n] = h
    end
    h.stamp = S.stamp
    return h
end

-- Vista "cada objeto en su casilla": devuelve ancho y alto del contenido
local function LayoutSlots(half, entries, cols)
    cols = Cols(#entries, cols)
    for n, e in ipairs(entries) do
        local c, r = (n - 1) % cols, floor((n - 1) / cols)
        Place(half, e, c * STEP, -r * STEP)
    end
    local rows = max(1, ceil(#entries / cols))
    return cols * STEP - 4, rows * STEP - 4
end

-- Vista por secciones
local function LayoutSections(half, entries, cols)
    local groups, free = {}, {}
    for _, e in ipairs(entries) do
        if e.link then
            local g = groups[e.cat]
            if not g then g = {}; groups[e.cat] = g end
            g[#g + 1] = e
        else
            free[#free + 1] = e
        end
    end
    local filled = #entries - #free
    cols = Cols(filled + 1, cols)
    local w = cols * STEP - 4
    local y, nh = 0, 0
    local folded = DB().folded
    local function Section(key, title, list, right)
        nh = nh + 1
        local h = Head(half, nh)
        h.key = key
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", half.content, "TOPLEFT", 0, y)
        h:SetWidth(w)
        local open = not folded[key]
        h.arrow:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
        h.text:SetText(title .. " |cffa89e84(" .. #list .. ")|r")
        h.right:SetText(right or "")
        h:Show()
        y = y - 24
        return open
    end
    for _, c in ipairs(CATS) do
        local list = groups[c.k]
        if list and (S.filter == "all" or S.filter == c.k) then
            table.sort(list, Less)
            local right
            if c.k == "ju" then
                local v = 0
                for _, e in ipairs(list) do v = v + (e.info and e.info.price or 0) * max(1, e.count or 1) end
                if v > 0 then right = "Se vende por " .. H.Money(v) end
            end
            if Section(c.k, c.n, list, right) then
                for n, e in ipairs(list) do
                    local col, r = (n - 1) % cols, floor((n - 1) / cols)
                    Place(half, e, col * STEP, y - r * STEP)
                end
                y = y - ceil(#list / cols) * STEP - 4
            end
        end
    end
    if #free > 0 and S.filter == "all" then
        if Section("free", "Casillas libres", free) then
            for n, e in ipairs(free) do
                local col, r = (n - 1) % cols, floor((n - 1) / cols)
                Place(half, e, col * STEP, y - r * STEP)
            end
            y = y - ceil(#free / cols) * STEP - 4
        else
            -- plegado: una sola casilla libre (para soltar objetos) con el total
            Place(half, free[1], 0, y, #free)
            y = y - STEP - 4
        end
    end
    return w, max(STEP, -y - 4)
end

local function FreeText(entries)
    local free, total, fams = 0, 0, {}
    for _, e in ipairs(entries) do
        local fam = e.fam or 0
        if fam == 0 then
            total = total + 1
            if not e.link then free = free + 1 end
        else
            local t = fams[fam]
            if not t then t = { 0, 0 }; fams[fam] = t end
            t[2] = t[2] + 1
            if not e.link then t[1] = t[1] + 1 end
        end
    end
    -- (v1.44.2) ocupadas sobre el total, como pidió el usuario ("21/80", no "59 libres de 80")
    local txt = "Ocupadas: |cffffffff" .. (total - free) .. " / " .. total .. "|r"
    for fam, t in pairs(fams) do
        local name = FAMILY[fam]
        if not name then for bit_, n in pairs(FAMILY) do if band(fam, bit_) ~= 0 then name = n end end end
        txt = txt .. "  |cff7fc46a" .. (name or "Especial") .. " " .. (t[2] - t[1]) .. " / " .. t[2] .. "|r"
    end
    return txt
end

local function SetFamilies(entries, box)
    local fams = {}
    for _, e in ipairs(entries) do
        local fam = fams[e.bag]
        if fam == nil then
            if e.bag == 0 or e.bag == -1 then fam = 0
            elseif e.live then fam = select(2, GetContainerNumFreeSlots(e.bag)) or 0
            else fam = box and box[e.bag] and box[e.bag].fam or 0 end
            fams[e.bag] = fam
        end
        e.fam = fam
    end
end

-- Barra de bolsas de cada mitad
local function UpdateBagBar(half, list, isLive, box)
    for n, bag in ipairs(list) do
        local b = half.bagbtn[n]
        b.live = isLive
        local tex, size, red = nil, 0, false
        if bag == 0 then
            tex = "Interface\\Buttons\\Button-Backpack-Up"
            size = isLive and GetContainerNumSlots(0) or (box and box[0] and box[0].size) or 16
        elseif bag == -1 then
            b:Hide()
        elseif isLive then
            local inv = ContainerIDToInventoryID(bag)
            tex = GetInventoryItemTexture("player", inv)
            size = GetContainerNumSlots(bag) or 0
            if IsBank(bag) and (bag - 4) > (GetNumBankSlots() or 0) then red = true end
            b.link = nil
        else
            local t = box and box[bag]
            b.link = t and t.link
            tex = b.link and select(10, GetItemInfo(b.link))
            size = t and t.size or 0
            if IsBank(bag) then
                local d = Store()[S.view or MyKey()]
                if d and (bag - 4) > (d.bankSlots or 7) then red = true end
            end
        end
        if bag ~= -1 then
            b.icon:SetTexture(tex or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
            if red then b.icon:SetVertexColor(1, 0.15, 0.15) else b.icon:SetVertexColor(1, 1, 1) end
            b.cnt:SetText(size > 0 and size or "")
            b.red = red
            b:Show()
        end
    end
end

local function DrawHalf(half, entries, cols, isLive, box)
    SetFamilies(entries, box)
    local w, h
    if DB().view == "sections" then w, h = LayoutSections(half, entries, cols)
    else w, h = LayoutSlots(half, entries, cols) end
    half.content:SetWidth(w)
    half.content:SetHeight(h)
    half.free:SetText(FreeText(entries))
    UpdateBagBar(half, half.list, isLive, box)
    local headW = (#half.list) * 30
    half.w = max(w, headW, 300)
    half.h = 34 + h + 30 + (half.buy and 16 or 0)
    half:SetWidth(half.w)
    half:SetHeight(half.h)
end

function F:Render()
    if not (U.win and U.win:IsShown()) then return end
    Safe("dibujar", function()
        S.stamp = S.stamp + 1
        S.nFake = 0
        S.pending = nil
        local me = MyKey()
        local view = S.view or me
        local isMe = view == me
        local d = Store()[view]
        local bags, bank = U.halves.bags, U.halves.bank

        -- bolsas
        local be = isMe and LiveEntries(BAGS) or CachedEntries(d and d.bags, BAGS)
        DrawHalf(bags, be, DB().bagCols, isMe, d and d.bags)
        local money = isMe and GetMoney() or (d and d.money) or 0
        bags.money:SetText(H.Money(money))
        if isMe then bags.key:Show() else bags.key:Hide() end

        -- banco
        local liveBank = isMe and S.bankOpen
        local showBank = liveBank or S.showBank
        if showBank then
            local ke
            if liveBank then ke = LiveEntries(BANK)
            else ke = CachedEntries(d and d.bank, BANK) end
            if #ke == 0 then
                bank.empty:Show()
                bank.content:SetWidth(300); bank.content:SetHeight(60)
                bank.free:SetText("")
                UpdateBagBar(bank, bank.list, false, nil)
                bank.w, bank.h = 330, 130
                bank:SetWidth(bank.w); bank:SetHeight(bank.h)
            else
                bank.empty:Hide()
                DrawHalf(bank, ke, DB().bankCols, liveBank, d and d.bank)
            end
            if liveBank then
                local n, full = GetNumBankSlots()
                if full then bank.buy:SetText("")
                else bank.buy:SetText("Casilla de bolsa nueva: " .. H.Money(GetBankSlotCost(n)) .. " |cffa89e84(clic en una roja)|r") end
            else
                local when = d and d.bankTime and date("%d/%m %H:%M", d.bankTime)
                bank.buy:SetText(when and ("|cffa89e84Copia guardada el " .. when .. "|r") or "")
            end
            bank:Show()
        else
            bank:Hide()
        end

        -- esconder lo que no se usó
        for _, t in pairs(live) do
            for _, b in pairs(t) do if b.stamp ~= S.stamp then b:Hide(); b.entry = nil end end
        end
        for _, b in ipairs(fakes) do if b.stamp ~= S.stamp then b:Hide(); b.entry = nil end end
        for _, half in pairs(U.halves) do
            for _, h in ipairs(half.heads or {}) do if h.stamp ~= S.stamp then h:Hide() end end
        end

        -- tamaño de la ventana
        local w, h = bags.w, bags.h
        bags:ClearAllPoints()
        if showBank then
            bank:ClearAllPoints()
            bank:SetPoint("TOPLEFT", U.win, "TOPLEFT", PAD, -70)
            bags:SetPoint("TOPLEFT", bank, "TOPRIGHT", 22, 0)
            U.sep:Show()
            w = bank.w + 22 + bags.w
            h = max(bank.h, bags.h)
        else
            bags:SetPoint("TOPLEFT", U.win, "TOPLEFT", PAD, -70)
            U.sep:Hide()
        end
        U.win:SetWidth(w + PAD * 2)
        U.win:SetHeight(h + 70 + 10)

        -- barra de arriba
        local name = d and d.name or UnitName("player")
        if isMe then
            U.title:SetText(liveBank and "Bolsas y banco" or "Bolsas")
        else
            U.title:SetText("Bolsas de " .. ClassHex(d and d.class) .. tostring(name) .. "|r")
        end
        UIDropDownMenu_SetText(U.char, isMe and (name .. " (este personaje)") or tostring(name))
        Shown(U.deposit, liveBank)
        U.sortBtn:SetText(liveBank and "Ordenar todo" or "Ordenar")
        if isMe then U.sortBtn:Enable() else U.sortBtn:Disable() end
        Shown(U.bankBtn, not liveBank)
        U.bankBtn:SetText(S.showBank and "Ocultar banco" or "Ver banco")
        U.viewBtn:SetText(DB().view == "sections" and "Ver casillas" or "Ver por secciones")
        local right = liveBank and U.deposit or U.bankBtn
        local searchW = (w + PAD * 2) - PAD * 2 - U.sortBtn:GetWidth() - 8 - right:GetWidth() - 8 - 16
        U.search:SetWidth(max(120, searchW))
        for _, t in ipairs(U.tabs) do t:SetOn(t.key == S.filter) end

        -- si faltaba información de algún objeto, se vuelve a dibujar en un rato
        if S.pending and (S.retries or 0) < 5 then
            S.retries = (S.retries or 0) + 1
            H:After(1, function() F:Render() end)
        elseif not S.pending then
            S.retries = 0
        end
    end)
end

---------------------------------------------------------------------------
-- Ordenar y guardar materiales (de a un objeto, esperando al servidor)
---------------------------------------------------------------------------
local Sort = { queue = {} }
local sortFrame = CreateFrame("Frame")
sortFrame:Hide()

local function Family(bag)
    if bag == 0 or bag == -1 then return 0 end
    local _, fam = GetContainerNumFreeSlots(bag)
    return fam or 0
end

local function Snapshot(list)
    local all, gen = {}, {}
    for _, bag in ipairs(list) do
        local fam = Family(bag)
        for s = 1, GetContainerNumSlots(bag) or 0 do
            local tex, count = GetContainerItemInfo(bag, s)
            local link = tex and GetContainerItemLink(bag, s)
            local e = { bag = bag, slot = s, link = link, count = count or 0, fam = fam, id = ItemID(link) }
            if link then
                e.info = Info(link)
                local isQ, qid = GetContainerItemQuestInfo(bag, s)
                e.cat = CatOf(e.info, isQ or qid)
            end
            all[#all + 1] = e
            if fam == 0 then gen[#gen + 1] = e end
        end
    end
    return all, gen
end

local function AnyLocked(list)
    for _, bag in ipairs(list) do
        for s = 1, GetContainerNumSlots(bag) or 0 do
            local _, _, locked = GetContainerItemInfo(bag, s)
            if locked then return true end
        end
    end
    return false
end

local function Move(job, a, b)
    job.lastId = a.id
    PickupContainerItem(a.bag, a.slot)
    PickupContainerItem(b.bag, b.slot)
    job.moves = job.moves + 1
end

local function SortLess(a, b)
    local ca, cb = CAT_ORDER[a.cat] or 7, CAT_ORDER[b.cat] or 7
    if ca ~= cb then return ca < cb end
    local ia, ib = a.info, b.info
    if ia and ib then
        if ia.q ~= ib.q then return ia.q > ib.q end
        if ia.ilvl ~= ib.ilvl then return ia.ilvl > ib.ilvl end
        if ia.cls ~= ib.cls then return ia.cls < ib.cls end
        if ia.name ~= ib.name then return ia.name < ib.name end
    elseif ia or ib then
        return ia and true or false
    end
    if (a.id or 0) ~= (b.id or 0) then return (a.id or 0) < (b.id or 0) end
    return a.count > b.count
end

-- 1) lo que va en una bolsa especial (hierbas, minerales...) se manda ahí
local function StepSpecial(job)
    local all = Snapshot(job.bags)
    local specials = {}
    for _, bag in ipairs(job.bags) do
        local fam = Family(bag)
        if fam ~= 0 then specials[#specials + 1] = { bag = bag, fam = fam } end
    end
    if #specials == 0 then return false end
    for _, e in ipairs(all) do
        if e.link and e.fam == 0 and not job.skip[e.id] and e.info
            and e.info.cls ~= "container" and e.info.cls ~= "quiver" then
            local ifam = GetItemFamily(e.link) or 0
            if ifam ~= 0 then
                for _, sp in ipairs(specials) do
                    if band(ifam, sp.fam) ~= 0 then
                        for s = 1, GetContainerNumSlots(sp.bag) or 0 do
                            if not GetContainerItemInfo(sp.bag, s) then
                                Move(job, e, { bag = sp.bag, slot = s })
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

-- 2) juntar las pilas incompletas del mismo objeto
local function StepStack(job)
    local all = Snapshot(job.bags)
    local partial = {}
    for _, e in ipairs(all) do
        if e.link and e.info and e.info.stack > 1 and e.count < e.info.stack and not job.skip[e.id] then
            local p = partial[e.id]
            if p then Move(job, e, p); return true end
            partial[e.id] = e
        end
    end
    return false
end

-- 3) ordenar las bolsas comunes: tipo, calidad, nivel, nombre
local function StepOrder(job)
    local _, gen = Snapshot(job.bags)
    local items = {}
    for _, e in ipairs(gen) do if e.link then items[#items + 1] = e end end
    table.sort(items, SortLess)
    for p = 1, #gen do
        local want = items[p]
        if not want then return false end
        if gen[p].id ~= want.id then
            for q = p + 1, #gen do
                if gen[q].id == want.id then Move(job, gen[q], gen[p]); return true end
            end
            return false
        end
    end
    return false
end

local function BankRoom(link)
    local ifam = GetItemFamily(link) or 0
    for _, bag in ipairs(BANK) do
        local free, fam = GetContainerNumFreeSlots(bag)
        if (free or 0) > 0 and ((fam or 0) == 0 or band(ifam, fam) ~= 0) then return true end
    end
    return false
end

local function StepDeposit(job)
    for _, bag in ipairs(BAGS) do
        for s = 1, GetContainerNumSlots(bag) or 0 do
            local link = GetContainerItemLink(bag, s)
            local key = bag .. ":" .. s .. ":" .. tostring(link)
            if link and not job.skip[key] then
                local i = Info(link)
                local isQ, qid = GetContainerItemQuestInfo(bag, s)
                if i and (i.cls == "trade" or i.cls == "gem") and not (isQ or qid) then
                    if not BankRoom(link) then job.full = true; return false end
                    job.skip[key] = true
                    UseContainerItem(bag, s)
                    job.moves = job.moves + 1
                    return true
                end
            end
        end
    end
    return false
end

local function SortDone(msg)
    sortFrame:Hide()
    wipe(Sort.queue)
    Sort.cur = nil
    if msg then H:Print(msg) end
    if U.sortBtn then U.sortBtn:Enable(); U.deposit:Enable() end
    F:Render()
end

local acc = 0
sortFrame:SetScript("OnUpdate", function(_, el)
    acc = acc + el
    if acc < 0.06 then return end
    acc = 0
    local ok, err = pcall(function()
        if InCombatLockdown() then SortDone("se cortó el orden: entraste en combate."); return end
        local job = Sort.cur
        if not job then
            job = table.remove(Sort.queue, 1)
            if not job then SortDone(Sort.final); return end
            job.phase, job.moves, job.wait, job.skip = 1, 0, 0, {}
            Sort.cur = job
        end
        if job.bank and not S.bankOpen then SortDone("se cortó: cerraste el banco."); return end
        if CursorHasItem() or AnyLocked(job.bags) then
            job.wait = job.wait + 1
            if job.wait > 80 then SortDone("se cortó: un objeto quedó trabado. Probá de nuevo.") end
            return
        end
        job.wait = 0
        if job.moves > 900 then SortDone("se cortó: demasiados movimientos."); return end
        local moved
        if job.kind == "deposit" then
            moved = StepDeposit(job)
            if not moved then
                Sort.final = job.full and "el banco se llenó; lo que no entró quedó en las bolsas."
                    or ("listo: materiales guardados en el banco (" .. job.moves .. ").")
                Sort.cur = nil
            end
            return
        end
        if job.phase == 1 then moved = StepSpecial(job)
        elseif job.phase == 2 then moved = StepStack(job)
        else moved = StepOrder(job) end
        if moved then
            if CursorHasItem() then ClearCursor(); if job.lastId then job.skip[job.lastId] = true end end
        else
            job.phase = job.phase + 1
            if job.phase > 3 then Sort.cur = nil end
        end
    end)
    if not ok then SortDone(); Err("ordenar", err) end
end)

function F:Sort()
    if Sort.cur or #Sort.queue > 0 then return end
    if InCombatLockdown() then H:Print("no se puede ordenar en combate."); return end
    if S.bankOpen then Sort.queue[#Sort.queue + 1] = { kind = "sort", bags = BANK, bank = true } end
    Sort.queue[#Sort.queue + 1] = { kind = "sort", bags = BAGS }
    Sort.final = S.bankOpen and "listo: bolsas y banco ordenados." or "listo: bolsas ordenadas."
    H:Print("ordenando... no muevas objetos hasta que termine.")
    U.sortBtn:Disable(); U.deposit:Disable()
    sortFrame:Show()
end

function F:Deposit()
    if not S.bankOpen or Sort.cur or #Sort.queue > 0 then return end
    if InCombatLockdown() then return end
    Sort.queue[1] = { kind = "deposit", bags = BAGS, bank = true }
    Sort.final = nil
    U.sortBtn:Disable(); U.deposit:Disable()
    sortFrame:Show()
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local function SavePos()
    local s = U.win:GetEffectiveScale() / UIParent:GetEffectiveScale()
    DB().pos = { U.win:GetRight() * s, U.win:GetBottom() * s }
end

local function ApplyPos()
    local p = DB().pos
    local s = U.win:GetEffectiveScale() / UIParent:GetEffectiveScale()
    U.win:ClearAllPoints()
    if p then
        U.win:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", p[1] / s, p[2] / s)
    else
        U.win:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -60, 110)
    end
end

local function BagButton(half, bag)
    local b = CreateFrame("Button", nil, half)
    b:SetWidth(26); b:SetHeight(26)
    b.bag = bag
    b.icon = b:CreateTexture(nil, "BORDER")
    b.icon:SetAllPoints()
    local nt = b:CreateTexture(nil, "ARTWORK")
    nt:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    nt:SetWidth(46); nt:SetHeight(46)
    nt:SetPoint("CENTER", b, "CENTER", 0, -1)
    b.cnt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.cnt:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:RegisterForDrag("LeftButton")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", function(self)
        S.hiBag = self.bag
        F:Render()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.bag == 0 then
            GameTooltip:SetText(BACKPACK_TOOLTIP or "Mochila")
        elseif self.live then
            if not GameTooltip:SetInventoryItem("player", ContainerIDToInventoryID(self.bag)) then
                if IsBank(self.bag) then
                    GameTooltip:SetText(self.red and (BANK_BAG_PURCHASE or "Comprar casilla") or (BANK_BAG or "Bolsa del banco"))
                else
                    GameTooltip:SetText(EQUIP_CONTAINER or "Equipar bolsa")
                end
            end
        elseif self.link then
            pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
        else
            GameTooltip:SetText("Bolsa vacía")
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        S.hiBag = nil
        GameTooltip:Hide()
        F:Render()
    end)
    local function Drop(self)
        if not self.live then return end
        if self.bag == 0 then PutItemInBackpack(); return end
        if self.red then
            if not CursorHasItem() then
                BankFrame.nextSlotCost = GetBankSlotCost(GetNumBankSlots())
                StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
            end
            return
        end
        PutItemInBag(ContainerIDToInventoryID(self.bag))
    end
    b:SetScript("OnClick", Drop)
    b:SetScript("OnReceiveDrag", Drop)
    b:SetScript("OnDragStart", function(self)
        if self.live and self.bag > 0 and not self.red then PickupBagFromSlot(ContainerIDToInventoryID(self.bag)) end
    end)
    return b
end

local function Half(key, title, list)
    local half = CreateFrame("Frame", nil, U.win)
    half.list = list
    -- (v1.44.1) sin el título amarillo al lado de las bolsas: el usuario lo pidió
    half.bagbtn = {}
    local prev
    for n, bag in ipairs(list) do
        local b = BagButton(half, bag)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        else b:SetPoint("TOPLEFT", half, "TOPLEFT", 0, -2) end
        if bag ~= -1 then prev = b end
        half.bagbtn[n] = b
    end
    half.content = CreateFrame("Frame", nil, half)
    half.content:SetPoint("TOPLEFT", half, "TOPLEFT", 0, -34)
    half.content:SetWidth(10); half.content:SetHeight(10)
    half.free = half:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    half.free:SetPoint("TOPLEFT", half.content, "BOTTOMLEFT", key == "bags" and 26 or 0, -9)
    U.halves[key] = half
    return half
end

-- Pestañas como las del panel de personaje
local function Tab(n, key, text)
    local t = CreateFrame("Button", nil, U.win)
    t.key = key
    t:SetHeight(32)
    local function Part(file, l, r, w, active)
        local x = t:CreateTexture(nil, "BACKGROUND")
        x:SetTexture(file)
        x:SetTexCoord(l, r, 0, 1)
        x:SetWidth(w); x:SetHeight(32)
        if active then x:Hide() end
        return x
    end
    local A, I = "Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab", "Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab"
    t.il, t.im, t.ir = Part(I, 0, 0.15625, 20), Part(I, 0.15625, 0.84375, 10), Part(I, 0.84375, 1, 20)
    t.al, t.am, t.ar = Part(A, 0, 0.15625, 20, true), Part(A, 0.15625, 0.84375, 10, true), Part(A, 0.84375, 1, 20, true)
    t.il:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 0); t.im:SetPoint("LEFT", t.il, "RIGHT"); t.ir:SetPoint("LEFT", t.im, "RIGHT")
    t.al:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 5); t.am:SetPoint("LEFT", t.al, "RIGHT"); t.ar:SetPoint("LEFT", t.am, "RIGHT")
    t.text = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t.text:SetPoint("CENTER", t, "CENTER", 0, 2)
    t.text:SetText(text)
    local w = max(24, t.text:GetStringWidth() + 6)
    t.im:SetWidth(w); t.am:SetWidth(w)
    t:SetWidth(w + 40)
    local hl = t:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight")
    hl:SetBlendMode("ADD")
    hl:SetPoint("TOPLEFT", t, "TOPLEFT", 10, -4)
    hl:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -10, 0)
    t.SetOn = function(self, on)
        for _, x in ipairs({ self.il, self.im, self.ir }) do Shown(x, not on) end
        for _, x in ipairs({ self.al, self.am, self.ar }) do Shown(x, on) end
        if on then self.text:SetTextColor(1, 1, 1) else self.text:SetTextColor(1, 0.82, 0) end
        self.text:SetPoint("CENTER", self, "CENTER", 0, on and 5 or 2)
    end
    t:SetScript("OnClick", function(self)
        S.filter = self.key
        PlaySound("igCharacterInfoTab")
        F:Render()
    end)
    if n == 1 then t:SetPoint("TOPLEFT", U.win, "BOTTOMLEFT", 12, 6)
    else t:SetPoint("LEFT", U.tabs[n - 1], "RIGHT", -16, 0) end
    U.tabs[n] = t
    return t
end

local function Button(text, w, onClick, tip)
    local b = CreateFrame("Button", nil, U.win, "UIPanelButtonTemplate")
    b:SetWidth(w); b:SetHeight(22)
    b:SetText(text)
    b:SetScript("OnClick", function() Safe("botón", onClick) end)
    if tip then
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(text)
            GameTooltip:AddLine(tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return b
end

local function Build()
    if U.win then return end
    local win = CreateFrame("Frame", "ForeverHUDBags", UIParent)
    U.win = win
    win:SetWidth(560); win:SetHeight(460)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    local bg = win:CreateTexture(nil, "BORDER")
    bg:SetTexture(0.12, 0.10, 0.08, 0.85)
    bg:SetPoint("TOPLEFT", win, "TOPLEFT", 7, -7)
    bg:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -7, 7)
    win:SetScale(DB().scale or 1)
    ApplyPos()
    tinsert(UISpecialFrames, "ForeverHUDBags")
    win:Hide()

    U.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    U.title:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + 2, -15)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)
    local drag = CreateFrame("Frame", nil, win)
    drag:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -6)
    drag:SetPoint("TOPRIGHT", win, "TOPRIGHT", -34, -6)
    drag:SetHeight(30)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() win:StartMoving() end)
    drag:SetScript("OnDragStop", function() win:StopMovingOrSizing(); SavePos(); ApplyPos() end)

    -- personaje que se mira
    local dd = CreateFrame("Frame", "ForeverHUDBagsChar", win, "UIDropDownMenuTemplate")
    dd:SetPoint("LEFT", U.title, "RIGHT", -4, -3)
    UIDropDownMenu_SetWidth(dd, 170)
    UIDropDownMenu_Initialize(dd, function()
        local cur = S.view or MyKey()
        for _, k in ipairs(Chars()) do
            local d = Store()[k]
            local info = UIDropDownMenu_CreateInfo()
            info.text = ClassHex(d.class) .. tostring(d.name) .. "|r" .. (k == MyKey() and " (este personaje)" or "")
                .. "   " .. H.Money(d.money or 0)
            info.value = k
            info.checked = (k == cur) and true or nil
            info.func = function(_, v)
                S.view = (v ~= MyKey()) and v or nil
                F:Render()
            end
            info.arg1 = k
            UIDropDownMenu_AddButton(info, 1)
        end
    end)
    U.char = dd
    U.viewBtn = Button("Ver por secciones", 130, function()
        DB().view = (DB().view == "sections") and "slots" or "sections"
        F:Render()
        if H.Config then H.Config:RefreshAll() end
    end, "Cambia entre ver cada objeto en su casilla (como Blizzard) o agrupados por secciones.")
    U.viewBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -36, -14)
    -- (v1.44.1) la franja para arrastrar la ventana tapaba el botón y no le llegaban los clics
    drag:SetFrameLevel(win:GetFrameLevel() + 1)
    U.viewBtn:SetFrameLevel(drag:GetFrameLevel() + 3)
    dd:SetFrameLevel(drag:GetFrameLevel() + 3)

    -- buscador y botones
    local find = CreateFrame("EditBox", "ForeverHUDBagsFind", win, "InputBoxTemplate")
    find:SetAutoFocus(false)
    find:SetWidth(240); find:SetHeight(20)
    find:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + 6, -44)
    find:SetMaxLetters(40)
    local hint = find:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", find, "LEFT", 2, 0)
    hint:SetText("Buscar por nombre o tipo")
    local turn = 0
    find:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        if txt == "" then hint:Show() else hint:Hide() end
        turn = turn + 1
        local my = turn
        H:After(0.2, function()
            if my ~= turn then return end
            local q = Norm((txt:gsub("^%s+", ""):gsub("%s+$", "")))
            S.query = (#q >= 2) and q or nil
            F:Render()
        end)
    end)
    find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    U.search = find
    U.sortBtn = Button("Ordenar", 110, function() F:Sort() end,
        "Junta las pilas, manda hierbas, minerales, etc. a sus bolsas especiales y ordena por tipo, calidad, nivel y nombre. Con el banco abierto, también el banco. No funciona en combate.")
    U.sortBtn:SetPoint("LEFT", find, "RIGHT", 8, 0)
    U.deposit = Button("Guardar materiales en el banco", 200, function() F:Deposit() end,
        "Pasa al banco los materiales (objetos comerciables y gemas) que tenés en las bolsas.")
    U.deposit:SetPoint("LEFT", U.sortBtn, "RIGHT", 8, 0)
    U.bankBtn = Button("Ver banco", 110, function()
        S.showBank = not S.showBank
        F:Render()
    end, "Muestra la copia guardada del banco (se guarda cada vez que hablás con el banquero).")
    U.bankBtn:SetPoint("LEFT", U.sortBtn, "RIGHT", 8, 0)

    -- mitades
    local bank = Half("bank", "Banco", BANK)
    bank.empty = bank:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bank.empty:SetPoint("TOPLEFT", bank.content, "TOPLEFT", 0, -4)
    bank.empty:SetWidth(300)
    bank.empty:SetJustifyH("LEFT")
    bank.empty:SetText("Todavía no hay copia del banco de este personaje: hablá una vez con el banquero y queda guardada.")
    bank.buy = bank:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bank.buy:SetPoint("TOPLEFT", bank.free, "BOTTOMLEFT", 0, -4)
    local bags = Half("bags", "Bolsas", BAGS)
    bags.money = bags:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bags.money:SetPoint("TOPRIGHT", bags.content, "BOTTOMRIGHT", 0, -9)
    local key = CreateFrame("Button", nil, bags)
    key:SetWidth(18); key:SetHeight(26)
    key:SetPoint("TOPLEFT", bags.content, "BOTTOMLEFT", 0, -3)
    key:SetNormalTexture("Interface\\Buttons\\UI-Button-KeyRing")
    key:SetPushedTexture("Interface\\Buttons\\UI-Button-KeyRing-Down")
    key:SetHighlightTexture("Interface\\Buttons\\UI-Button-KeyRing-Highlight", "ADD")
    for _, t in ipairs({ key:GetNormalTexture(), key:GetPushedTexture(), key:GetHighlightTexture() }) do
        t:SetTexCoord(0, 0.5625, 0, 0.609375)
    end
    key:SetScript("OnClick", function() ToggleKeyRing() end)
    key:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(KEYRING or "Llavero")
        GameTooltip:Show()
    end)
    key:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bags.key = key
    U.sep = win:CreateTexture(nil, "ARTWORK")
    U.sep:SetTexture(1, 0.82, 0, 0.25)
    U.sep:SetWidth(1)
    U.sep:SetPoint("TOPLEFT", bags, "TOPLEFT", -11, -2)
    U.sep:SetPoint("BOTTOMLEFT", bags, "BOTTOMLEFT", -11, 2)

    -- pestañas de filtro
    Tab(1, "all", "Todo")
    for n, c in ipairs(CATS) do Tab(n + 1, c.k, c.n) end

    win:SetScript("OnShow", function()
        PlaySound("igBackPackOpen")
        if not seen then Snap() end
        Usable.Wipe(); wipe(bisCache)
        F:Render()
    end)
    win:SetScript("OnHide", function()
        PlaySound("igBackPackClose")
        S.auto, S.byBank, S.hiBag = nil, nil, nil
        Snap()
        if S.bankOpen then
            StaticPopup_Hide("CONFIRM_BUY_BANK_SLOT")
            CloseBankFrame()
        end
        if not Sort.cur then S.showBank = false end
    end)
end

function F:Open(auto)
    if not DB().enabled then return end
    Build()
    if U.win:IsShown() then return end
    S.auto = auto
    U.win:Show()
end

function F:Close()
    if U.win and U.win:IsShown() then U.win:Hide() end
end

function F:Toggle()
    if not DB().enabled then return end
    Build()
    if U.win:IsShown() then
        U.win:Hide()
    else
        S.view = nil
        U.win:Show()
    end
end

---------------------------------------------------------------------------
-- Reemplazo de las bolsas de Blizzard
---------------------------------------------------------------------------
local orig = {}
local function Hook()
    for _, n in ipairs({ "ToggleBackpack", "ToggleBag", "OpenBackpack", "CloseBackpack", "OpenAllBags",
        "CloseAllBags", "OpenBag" }) do
        orig[n] = _G[n]
    end
    ToggleBackpack = function()
        if IsOptionFrameOpen and IsOptionFrameOpen() then return end
        F:Toggle()
    end
    ToggleBag = function(id)
        if id == KEYRING_CONTAINER then return orig.ToggleBag(id) end
        if IsOptionFrameOpen and IsOptionFrameOpen() then return end
        if id and id >= 5 then F:Open(); return end
        F:Toggle()
    end
    OpenBag = function(id)
        if id == KEYRING_CONTAINER then return orig.OpenBag(id) end
        F:Open(true)
    end
    OpenBackpack = function()
        local was = U.win and U.win:IsShown()
        if not was then F:Open(true) end
        return was and 1 or nil
    end
    CloseBackpack = function()
        if S.auto then F:Close() end
    end
    OpenAllBags = function(force)
        if force then F:Open() else F:Toggle() end
    end
    CloseAllBags = function()
        F:Close()
        orig.CloseAllBags()
    end
    -- el banco de Blizzard ya no se abre: lo maneja esta ventana
    BankFrame:UnregisterEvent("BANKFRAME_OPENED")
    BankFrame:UnregisterEvent("BANKFRAME_CLOSED")
    for i = 1, NUM_CONTAINER_FRAMES or 13 do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsShown() and f:GetID() ~= KEYRING_CONTAINER then f:Hide() end
    end
end

---------------------------------------------------------------------------
-- Tooltip: cuántos tenés y en qué personaje
---------------------------------------------------------------------------
local function AddCounts(tt)
    if not DB().tooltipCount or tt.fhudCounted then return end
    local _, link = tt:GetItem()
    local id = ItemID(link)
    if not id then return end
    tt.fhudCounted = true
    local rows, total = {}, 0
    local inBags = GetItemCount(id) or 0
    local inBank = max(0, (GetItemCount(id, true) or 0) - inBags)
    local function Row(name, class, a, b)
        if a + b <= 0 then return end
        total = total + a + b
        local parts = {}
        if a > 0 then parts[#parts + 1] = "bolsas " .. a end
        if b > 0 then parts[#parts + 1] = "banco " .. b end
        rows[#rows + 1] = { ClassHex(class) .. name .. "|r", table.concat(parts, " · ") }
    end
    local _, myClass = UnitClass("player")
    Row(UnitName("player"), myClass, inBags, inBank)
    for _, k in ipairs(Chars()) do
        if k ~= MyKey() then
            local e = Index(k)[id]
            if e then local d = Store()[k]; Row(tostring(d.name), d.class, e[1], e[2]) end
        end
    end
    if #rows == 0 then return end
    for _, r in ipairs(rows) do tt:AddDoubleLine(r[1], r[2], 1, 1, 1, 0.62, 0.82, 1) end
    if #rows > 1 then tt:AddDoubleLine("Total", tostring(total), 1, 0.82, 0, 1, 0.82, 0) end
    tt:Show()
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local flushAt

local function Flush()
    flushAt = nil
    for bag in pairs(S.dirty) do
        if not IsBank(bag) or S.bankOpen then Safe("guardar", SaveBag, bag) end
    end
    wipe(S.dirty)
    F:Render()
end

local function Dirty(bag)
    if bag then S.dirty[bag] = true end
    if not flushAt then
        flushAt = true
        H:After(0.1, Flush)
        -- (v1.44.2) una segunda pasada un rato después: a veces el juego avisa el
        -- cambio antes de tener la casilla actualizada y el número quedaba viejo
        H:After(0.6, function() if not flushAt then F:Render() end end)
    end
end

local function OnEvent(_, event, a1)
    if event == "BAG_UPDATE" then
        Dirty(a1)
    elseif event == "ITEM_LOCK_CHANGED" or event == "BAG_UPDATE_COOLDOWN" or event == "QUEST_ACCEPTED"
        or event == "UNIT_QUEST_LOG_CHANGED" then
        Dirty(nil)
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        Dirty(-1)
    elseif event == "PLAYERBANKBAGSLOTS_CHANGED" then
        for _, b in ipairs(BANK) do S.dirty[b] = true end
        Dirty(nil)
    elseif event == "BANKFRAME_OPENED" then
        S.bankOpen = true
        S.view = nil
        for _, b in ipairs(BANK) do Safe("guardar", SaveBag, b) end
        if U.win and U.win:IsShown() then F:Render() else F:Open(); S.byBank = true end
    elseif event == "BANKFRAME_CLOSED" then
        S.bankOpen = false
        StaticPopup_Hide("CONFIRM_BUY_BANK_SLOT")
        if S.byBank then F:Close() else F:Render() end
        S.byBank = nil
    elseif event == "PLAYER_MONEY" then
        SaveMoney()
        if U.win and U.win:IsShown() then F:Render() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if Sort.cur or #Sort.queue > 0 then SortDone("se cortó el orden: entraste en combate.") end
    elseif event == "PLAYER_ENTERING_WORLD" then
        H:After(3, function()
            if not seen then Snap() end
            for _, b in ipairs(BAGS) do Safe("guardar", SaveBag, b) end
            SaveMoney()
        end)
    elseif event == "PLAYER_LOGOUT" then
        for _, b in ipairs(BAGS) do pcall(SaveBag, b) end
        pcall(SaveMoney)
    end
end

function F:Create()
    local db = DB()
    if db.enabled then
        Hook()
        for _, e in ipairs({ "BAG_UPDATE", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "PLAYERBANKSLOTS_CHANGED",
            "PLAYERBANKBAGSLOTS_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "QUEST_ACCEPTED",
            "UNIT_QUEST_LOG_CHANGED", "PLAYER_REGEN_DISABLED" }) do
            ev:RegisterEvent(e)
        end
    else
        -- sin la ventana: igual se guarda la copia (para el tooltip y para verla después)
        ev:RegisterEvent("BAG_UPDATE")
        ev:RegisterEvent("BANKFRAME_OPENED")
        ev:RegisterEvent("BANKFRAME_CLOSED")
        ev:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
    end
    for _, e in ipairs({ "PLAYER_MONEY", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT" }) do ev:RegisterEvent(e) end
    ev:SetScript("OnEvent", function(self, event, ...)
        if not db.enabled and (event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED") then
            S.bankOpen = (event == "BANKFRAME_OPENED")
            if S.bankOpen then for _, b in ipairs(BANK) do Safe("guardar", SaveBag, b) end end
            return
        end
        local ok, err = pcall(OnEvent, self, event, ...)
        if not ok then Err(event, err) end
    end)
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tt then
            tt:HookScript("OnTooltipSetItem", function(self) Safe("tooltip", AddCounts, self) end)
            tt:HookScript("OnTooltipCleared", function(self) self.fhudCounted = nil end)
        end
    end
    H.commands["bolsas"] = function() F:Toggle() end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud bolsas         - abrir o cerrar las bolsas"
end

function F:Refresh()
    if not U.win then return end
    U.win:SetScale(DB().scale or 1)
    ApplyPos()
    F:Render()
end

---------------------------------------------------------------------------
-- Opciones
---------------------------------------------------------------------------
function F:BuildPage(C, p)
    local db = DB
    local function Apply() H:ApplyAll() end
    local y = 0
    C:Header(p, 0, y, "Ventana de bolsas y banco")
    y = y - 24
    C:Check(p, 0, y, "Usar la ventana nueva (bolsas y banco juntos)",
        function() return db().enabled end,
        function(v) db().enabled = v; H:Print("se aplica al recargar: escribí /reload.") end,
        "Reemplaza las bolsas y el banco de Blizzard. Al cambiarlo hay que escribir /reload.")
    y = y - 34
    C:Dropdown(p, 0, y, "Cómo se acomodan los objetos", 260, {
        { text = "Cada objeto en su casilla (como Blizzard)", value = "slots" },
        { text = "Por secciones (Equipo, Consumibles...)", value = "sections" },
    }, function() return db().view end, function(v) db().view = v; Apply() end)
    C:Button(p, 320, y - 14, 130, "Abrir bolsas", function() F:Open() end, "También: /fhud bolsas")
    y = y - 52
    C:Slider(p, 0, y, "Columnas de las bolsas", 8, 20, 1, function() return db().bagCols end,
        function(v) db().bagCols = v; Apply() end, nil, 180)
    C:Slider(p, 230, y, "Columnas del banco", 8, 24, 1, function() return db().bankCols end,
        function(v) db().bankCols = v; Apply() end, nil, 180)
    y = y - 46
    C:Slider(p, 0, y, "Tamaño de la ventana", 0.6, 1.4, 0.05, function() return db().scale end,
        function(v) db().scale = v; Apply() end, function(v) return format("%d%%", v * 100 + 0.5) end, 180)
    y = y - 50
    C:Header(p, 0, y, "Marcas en los objetos")
    y = y - 24
    C:Check(p, 0, y, "Borde del color de la calidad", function() return db().quality end,
        function(v) db().quality = v; Apply() end)
    y = y - 26
    C:Dropdown(p, 0, y, "Número sobre el equipo", 180, {
        { text = "Nivel de objeto", value = "ilvl" }, { text = "GearScore", value = "gs" }, { text = "Nada", value = "none" },
    }, function() return db().ilvl end, function(v) db().ilvl = v; Apply() end)
    y = y - 48
    C:Check(p, 0, y, "Estrella en tu BiS", function() return db().bis end,
        function(v) db().bis = v; wipe(bisCache); Apply() end, "Según tu spec y la fase elegida en Equipo > Mejor equipo (BiS).")
    y = y - 26
    C:Check(p, 0, y, "Brillo en los objetos nuevos", function() return db().newItems end,
        function(v) db().newItems = v; Apply() end, "Lo que entró desde la última vez que cerraste las bolsas. Se apaga al pasar el mouse.")
    y = y - 26
    C:Check(p, 0, y, "Moneda y atenuado en la basura", function() return db().junk end,
        function(v) db().junk = v; Apply() end, "Respeta los grises que no se venden (Utilidades > Vendedor y reparación).")
    y = y - 26
    C:Check(p, 0, y, "En rojo lo que tu clase no puede usar", function() return db().unusable end,
        function(v) db().unusable = v; Usable.Wipe(); Apply() end, "Por nivel, tipo de armadura o arma, o requisito en rojo.")
    y = y - 26
    C:Check(p, 0, y, "En el tooltip: cuántos tenés y en qué personaje", function() return db().tooltipCount end,
        function(v) db().tooltipCount = v end)
end

function F:ConfigPages()
    return { { key = "bags", title = "Bolsas y banco", build = function(C, p) F:BuildPage(C, p) end } }
end
