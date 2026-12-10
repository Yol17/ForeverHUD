-- ForeverHUD - UI\TradeSkill.lua
-- Etapa 9.5c (v1.33.0), opción A de las maquetas: la ventana de profesiones
-- de Blizzard queda igual y cada receta de la lista suma, a la derecha:
--   * el tiempo que le falta a su cooldown (transmutaciones, telas, etc.), o
--   * el costo de sus materiales, si los vende un vendedor.
-- Blizzard ya muestra entre corchetes cuántas podés hacer con lo que tenés.
-- WoW no da el precio de compra de un vendedor si no está abierto: el addon
-- lo anota cada vez que abrís un vendedor (por objeto, para toda la cuenta).
-- Si a una receta le falta el precio de algún material, no se muestra costo.

local H = ForeverHUD
local F = {}
H:RegisterFeature("tradeskill", F)

local floor, format, tonumber = math.floor, string.format, tonumber

H.defaults.tradeskill = {
    cost = true,       -- costo de los materiales comprados a un vendedor
    cooldown = true,   -- tiempo que falta del cooldown
    prices = {},       -- [itemID] = precio de compra por unidad (cobre)
}
local function DB() return H.db.tradeskill end

local function ItemID(link)
    return link and tonumber(link:match("item:(%d+)"))
end

-- 48g / 6g 50s / 75s / 30c
local function Money(c)
    c = floor(c + 0.5)
    local g, s = floor(c / 10000), floor((c % 10000) / 100)
    if g >= 10 then return g .. "|cffffd100g|r" end
    if g > 0 then return s > 0 and (g .. "|cffffd100g|r " .. s .. "|cffc7c7cfs|r") or (g .. "|cffffd100g|r") end
    if s > 0 then return s .. "|cffc7c7cfs|r" end
    return (c % 100) .. "|cffeda55fc|r"
end

local function ShortTime(sec)
    if sec >= 86400 then return format("%d d %d h", floor(sec / 86400), floor((sec % 86400) / 3600)) end
    if sec >= 3600 then return format("%d h", floor(sec / 3600 + 0.5)) end
    if sec >= 60 then return format("%d min", floor(sec / 60 + 0.5)) end
    return format("%d s", sec)
end

-- Costo de los materiales de una receta (nil si falta algún precio)
local function RecipeCost(index)
    local n = GetTradeSkillNumReagents(index) or 0
    if n == 0 then return nil end
    local prices, total = DB().prices, 0
    for r = 1, n do
        local _, _, need = GetTradeSkillReagentInfo(index, r)
        local id = ItemID(GetTradeSkillReagentItemLink(index, r))
        local p = id and prices[id]
        if not p or not need then return nil end
        total = total + p * need
    end
    return total
end

---------------------------------------------------------------------------
-- Precios de los vendedores
---------------------------------------------------------------------------
local function ScanMerchant()
    local prices = DB().prices
    for i = 1, (GetMerchantNumItems() or 0) do
        local _, _, price, quantity, _, _, extendedCost = GetMerchantItemInfo(i)
        local id = ItemID(GetMerchantItemLink(i))
        -- solo lo que se paga con oro (no con emblemas ni honor)
        if id and price and price > 0 and not extendedCost then
            prices[id] = price / math.max(quantity or 1, 1)
        end
    end
end

---------------------------------------------------------------------------
-- Filas de la lista
---------------------------------------------------------------------------
local extra = {}
local function Extra(i)
    if extra[i] then return extra[i] end
    local b = _G["TradeSkillSkill" .. i]
    if not b then return nil end
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    t:SetJustifyH("RIGHT")
    extra[i] = t
    return t
end

local function UpdateRows()
    if not TradeSkillFrame or not TradeSkillFrame:IsShown() then return end
    local db = DB()
    local textW = TRADE_SKILL_TEXT_WIDTH or 275
    for i = 1, (TRADE_SKILLS_DISPLAYED or 8) do
        local b = _G["TradeSkillSkill" .. i]
        local t = Extra(i)
        if b and t then
            local index = b:GetID()
            local name, kind, avail = GetTradeSkillInfo(index)
            local txt
            if b:IsShown() and name and kind ~= "header" then
                local cd = db.cooldown and GetTradeSkillCooldown(index)
                if cd and cd > 0 then
                    txt = "|cffff5050" .. ShortTime(cd) .. "|r"
                elseif db.cost then
                    local c = RecipeCost(index)
                    if c and c > 0 then txt = "|cffb0a690" .. Money(c) .. "|r" end
                end
            end
            t:SetText(txt or "")
            -- que el nombre no se pise con el texto de la derecha
            local label = _G["TradeSkillSkill" .. i .. "Text"]
            if txt and label then
                local count = _G["TradeSkillSkill" .. i .. "Count"]
                local countW = (avail and avail > 0 and count and count:GetWidth()) or 0
                local room = textW - t:GetStringWidth() - 10 - (countW > 0 and countW + 2 or 0)
                label:SetWidth(0)
                if label:GetStringWidth() > room then label:SetWidth(room) end
            end
        end
    end
end

local hooked
local function Hook()
    if hooked or not TradeSkillFrame or not TradeSkillFrame_Update then return end
    hooked = true
    hooksecurefunc("TradeSkillFrame_Update", UpdateRows)
end

function F:Create()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "ADDON_LOADED", "MERCHANT_SHOW", "MERCHANT_UPDATE" }) do ev:RegisterEvent(e) end
    ev:SetScript("OnEvent", function(_, e, arg1)
        if e == "ADDON_LOADED" then
            if arg1 == "Blizzard_TradeSkillUI" then Hook() end
        else
            ScanMerchant()
        end
    end)
    if IsAddOnLoaded("Blizzard_TradeSkillUI") then Hook() end

    -- el cooldown corre: se refresca cada 30 s con la ventana abierta
    local acc = 0
    ev:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 30 then return end
        acc = 0
        if TradeSkillFrame and TradeSkillFrame:IsShown() then UpdateRows() end
    end)
end

function F:Refresh()
    if TradeSkillFrame and TradeSkillFrame:IsShown() and TradeSkillFrame_Update then TradeSkillFrame_Update() end
end

function F:ConfigPages()
    return { { key = "tradeskill", title = "Profesiones", section = "ui", short = "Profesiones", build = function(C, p)
        local y = 0
        C:Header(p, 0, y, "Ventana de profesiones")
        y = y - 24
        C:Check(p, 0, y, "Costo de los materiales al lado de cada receta", function() return DB().cost end, function(v)
            DB().cost = v
            F:Refresh()
        end, "Lo que cuestan comprados a un vendedor. Los precios se anotan cuando abrís un vendedor; " ..
            "si falta el de algún material, esa receta no muestra costo.")
        y = y - 26
        C:Check(p, 0, y, "Tiempo que falta de los cooldowns (transmutaciones, telas...)", function() return DB().cooldown end,
            function(v)
                DB().cooldown = v
                F:Refresh()
            end)
        y = y - 34
        local n = 0
        for _ in pairs(DB().prices) do n = n + 1 end
        C:Text(p, 0, y, format("|cff999999Precios de vendedor anotados: %d objetos.|r", n))
    end } }
end
