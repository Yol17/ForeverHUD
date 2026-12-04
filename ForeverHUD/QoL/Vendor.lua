-- ForeverHUD - QoL\Vendor.lua
-- Al hablar con un vendedor: vende los objetos grises (menos los de tu
-- lista de excepciones) y despues repara todo, primero con el banco de la
-- hermandad si se puede y, si no alcanza, con tu oro. Avisa en el chat
-- cuanto ganaste y cuanto pagaste.

local H = ForeverHUD
local F = {}
H:RegisterFeature("vendor", F)

local floor, max, format = math.floor, math.max, string.format

H.defaults.vendor = {
    repair = true,    -- reparar todo al abrir un vendedor que repara
    guild = true,     -- primero con el banco de la hermandad
    sell = true,      -- vender los grises
    report = true,    -- mensaje en el chat
    keep = {},        -- [itemID] = true: grises que no se venden
}

local function DB() return H.db.vendor end
local Money = H.Money

local merchantOpen = false
local queue, qi = {}, 0
local sold = { n = 0, value = 0 }
local repairAfter = false
local ticker

local function ItemID(link)
    return link and tonumber(tostring(link):match("item:(%d+)"))
end

---------------------------------------------------------------------------
-- Vender basura
---------------------------------------------------------------------------
-- Grises vendibles de las bolsas: lista { bag, slot, link, value } y total
function F:FindJunk()
    local list, total = {}, 0
    local keep = DB().keep
    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) or 0 do
            local link = GetContainerItemLink(bag, slot)
            if link then
                local id = ItemID(link)
                local _, _, q, _, _, _, _, _, _, _, price = GetItemInfo(link)
                if q == 0 and price and price > 0 and not (id and keep[id]) then
                    local _, count = GetContainerItemInfo(bag, slot)
                    local v = price * (count or 1)
                    list[#list + 1] = { bag = bag, slot = slot, link = link, value = v }
                    total = total + v
                end
            end
        end
    end
    return list, total
end

local function Finish(partial)
    ticker:Hide()
    if sold.n > 0 and DB().report then
        H:Print(format("vendiste %d objeto%s gris%s por %s.%s", sold.n,
            sold.n == 1 and "" or "s", sold.n == 1 and "" or "es", Money(sold.value),
            partial and " |cffff8040(cerraste el vendedor antes de terminar)|r" or ""))
    end
    queue, qi = {}, 0
    if repairAfter then
        repairAfter = false
        -- el oro de la venta tarda un momento en llegar
        H:After(0.6, function() if merchantOpen then F:Repair() end end)
    end
end

function F:SellJunk(manual)
    if not merchantOpen then
        if manual then H:Print("primero abrí la ventana de un vendedor.") end
        return false
    end
    if #queue > 0 then return true end -- ya esta vendiendo
    local list = self:FindJunk()
    if #list == 0 then
        if manual then H:Print("no tenés objetos grises para vender.") end
        return false
    end
    queue, qi = list, 0
    sold.n, sold.value = 0, 0
    ticker:Show()
    return true
end

-- De a pocos por vez, para que el servidor no rechace ventas
local function Tick()
    if not merchantOpen then Finish(true); return end
    local done = 0
    while qi < #queue and done < 5 do
        local e = queue[qi + 1]
        if GetContainerItemLink(e.bag, e.slot) ~= e.link then
            qi = qi + 1 -- ya no esta (lo movieron o se vendio)
        else
            local _, _, locked = GetContainerItemInfo(e.bag, e.slot)
            if locked then
                e.tries = (e.tries or 0) + 1
                if e.tries > 15 then qi = qi + 1 end
                break -- espera al proximo ciclo
            end
            UseContainerItem(e.bag, e.slot)
            sold.n, sold.value = sold.n + 1, sold.value + e.value
            qi = qi + 1
            done = done + 1
        end
    end
    if qi >= #queue then Finish() end
end

---------------------------------------------------------------------------
-- Reparar
---------------------------------------------------------------------------
local function PersonalRepair(cost, note)
    if GetMoney() < cost then
        H:Print("no te alcanza el oro para reparar todo (cuesta " .. Money(cost) .. ").")
        return
    end
    RepairAllItems()
    if DB().report then H:Print("reparado por " .. Money(cost) .. (note or "") .. ".") end
end

function F:Repair(manual)
    if not merchantOpen then
        if manual then H:Print("primero abrí la ventana de un vendedor que repare.") end
        return
    end
    if not CanMerchantRepair() then
        if manual then H:Print("este vendedor no repara.") end
        return
    end
    local cost, can = GetRepairAllCost()
    if not can or not cost or cost <= 0 then
        if manual then H:Print("no hay nada para reparar.") end
        return
    end
    if DB().guild and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair() then
        RepairAllItems(1)
        -- Si al banco no le alcanza (o tu limite diario), el servidor lo
        -- rechaza: se revisa al ratito y se paga lo que falte con tu oro.
        H:After(0.8, function()
            if not merchantOpen then return end
            local left = GetRepairAllCost()
            if left and left > 0 then
                PersonalRepair(left, " con tu oro (el banco de la hermandad no alcanzó)")
            elseif DB().report then
                H:Print("reparado por " .. Money(cost) .. " con el banco de la hermandad.")
            end
        end)
        return
    end
    PersonalRepair(cost)
end

---------------------------------------------------------------------------
-- Excepciones: grises que no se venden
---------------------------------------------------------------------------
function F:KeepList()
    local list = {}
    for id in pairs(DB().keep) do list[#list + 1] = id end
    table.sort(list)
    return list
end

local function ItemText(id)
    local name, link, q = GetItemInfo(id)
    if link then return link end
    return "objeto " .. id
end

-- Agrega o quita un objeto (ID o enlace). Devuelve true si lo encontro.
function F:ToggleKeep(arg, forceAdd)
    local id = tonumber(arg) or ItemID(arg)
    if not id then return false end
    if DB().keep[id] and not forceAdd then
        DB().keep[id] = nil
        H:Print(ItemText(id) .. " se vuelve a vender.")
    else
        DB().keep[id] = true
        H:Print(ItemText(id) .. " ya no se vende solo.")
    end
    if self.page and self.page.refresh then self.page.refresh() end
    return true
end

---------------------------------------------------------------------------
-- Construccion
---------------------------------------------------------------------------
function F:Create()
    ticker = CreateFrame("Frame")
    ticker:Hide()
    local acc = 0
    ticker:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.2 then return end
        acc = 0
        Tick()
    end)

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("MERCHANT_SHOW")
    ev:RegisterEvent("MERCHANT_CLOSED")
    ev:SetScript("OnEvent", function(_, event)
        if event == "MERCHANT_SHOW" then
            merchantOpen = true
            -- Primero se vende (asi el oro de la basura ayuda a pagar la reparacion)
            if DB().sell and F:SellJunk() then
                repairAfter = DB().repair
            elseif DB().repair then
                F:Repair()
            end
        else
            merchantOpen = false
        end
    end)

    H.commands["vender"] = function() F:SellJunk(true) end
    H.commands["reparar"] = function() F:Repair(true) end
    H.commands["guardar"] = function(arg)
        if arg == "" then
            local list = F:KeepList()
            if #list == 0 then
                H:Print("no hay grises guardados. Uso: /fhud guardar y Shift+clic en el objeto.")
            else
                H:Print("grises que no se venden:")
                for _, id in ipairs(list) do DEFAULT_CHAT_FRAME:AddMessage("   " .. ItemText(id) .. "  |cff888888" .. id .. "|r") end
            end
        elseif not F:ToggleKeep(arg) then
            H:Print("uso: /fhud guardar y Shift+clic en el objeto (o su ID). Otra vez lo quita.")
        end
    end
    H.commandHelp[#H.commandHelp + 1] = "  /fhud vender         - vender los grises (con un vendedor abierto)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud reparar        - reparar todo (con un vendedor abierto)"
    H.commandHelp[#H.commandHelp + 1] = "  /fhud guardar [obj]  - un gris que no se vende solo (otra vez: se quita)"
end

---------------------------------------------------------------------------
-- Pagina de configuracion
---------------------------------------------------------------------------
local ROWS = 7

function F:BuildPage(C, p)
    local db = DB
    local y = 0
    C:Header(p, 0, y, "Al hablar con un vendedor")
    y = y - 24
    C:Check(p, 0, y, "Reparar todo automáticamente",
        function() return db().repair end, function(v) db().repair = v end,
        "Solo con vendedores que reparan (herreros, armeros...). Si no te alcanza el oro, avisa.")
    y = y - 26
    C:Check(p, 20, y, "Usar primero el banco de la hermandad",
        function() return db().guild end, function(v) db().guild = v end,
        "Si tu rango tiene permiso. Si el banco o tu límite del día no alcanzan, se paga con tu oro.")
    y = y - 26
    C:Check(p, 0, y, "Vender los objetos grises",
        function() return db().sell end, function(v) db().sell = v end,
        "Se venden de a pocos para que el servidor no rechace ninguno. Si cerrás el vendedor, se corta.")
    y = y - 26
    C:Check(p, 0, y, "Avisar en el chat cuánto ganaste y pagaste",
        function() return db().report end, function(v) db().report = v end)
    y = y - 32
    local now = C:Text(p, 0, y, "", 300, "GameFontHighlight")
    C:Button(p, 310, y + 4, 120, "Vender ahora", function() F:SellJunk(true) end,
        "Con la ventana de un vendedor abierta. También: /fhud vender")
    y = y - 30

    C:Header(p, 0, y, "Grises que no se venden")
    y = y - 22
    C:Text(p, 0, y, "Escribí el ID del objeto, o usá /fhud guardar y Shift+clic en el objeto. " ..
        "Para sacarlo de la lista, \"Quitar\" (o el mismo comando otra vez).")
    y = y - 32
    local box = CreateFrame("EditBox", "ForeverHUDVendorInput", p, "InputBoxTemplate")
    box:SetWidth(120)
    box:SetHeight(20)
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 6, y)
    box:SetAutoFocus(false)
    box:SetMaxLetters(12)
    box:SetNumeric(true)
    local refresh
    local function DoAdd()
        local txt = box:GetText()
        if txt ~= "" and F:ToggleKeep(txt, true) then box:SetText("") end
        box:ClearFocus()
        refresh()
    end
    box:SetScript("OnEnterPressed", DoAdd)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    C:Button(p, 136, y + 1, 90, "Agregar", DoAdd)
    y = y - 30

    local offset = 0
    local rows = {}
    for i = 1, ROWS do
        local ry = y - (i - 1) * 24
        local r = {}
        r.icon = p:CreateTexture(nil, "ARTWORK")
        r.icon:SetWidth(18)
        r.icon:SetHeight(18)
        r.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 2, ry - 2)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetWidth(320)
        r.name:SetJustifyH("LEFT")
        r.del = C:Button(p, 362, ry, 70, "Quitar", function()
            local id = r.id
            if id then DB().keep[id] = nil; refresh() end
        end)
        rows[i] = r
    end
    local empty = C:Text(p, 0, y - 4, "|cff999999La lista está vacía: se venden todos los grises.|r")
    y = y - ROWS * 24
    local pageText = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("TOPLEFT", p, "TOPLEFT", 36, y - 4)
    local prev = C:Button(p, 0, y, 26, "<", function() offset = max(0, offset - ROWS); refresh() end)
    local nextB = C:Button(p, 140, y, 26, ">", function() offset = offset + ROWS; refresh() end)

    refresh = function()
        local list = F:KeepList()
        local n = #list
        if offset >= n and offset > 0 then offset = max(0, floor((n - 1) / ROWS) * ROWS) end
        for i, r in ipairs(rows) do
            local id = list[offset + i]
            r.id = id
            if id then
                local _, _, _, _, _, _, _, _, _, tex = GetItemInfo(id)
                r.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
                r.icon:Show()
                r.name:SetText(ItemText(id) .. "  |cff888888" .. id .. "|r")
                r.name:Show()
                r.del:Show()
            else
                r.icon:Hide(); r.name:Hide(); r.del:Hide()
            end
        end
        if n == 0 then empty:Show() else empty:Hide() end
        local pages = max(1, floor((n - 1) / ROWS) + 1)
        if pages > 1 then
            pageText:SetText(format("Página %d de %d", floor(offset / ROWS) + 1, pages))
            pageText:Show(); prev:Show(); nextB:Show()
            if offset == 0 then prev:Disable() else prev:Enable() end
            if offset + ROWS >= n then nextB:Disable() else nextB:Enable() end
        else
            pageText:Hide(); prev:Hide(); nextB:Hide()
        end
        local junk, total = F:FindJunk()
        if #junk == 0 then
            now:SetText("|cff999999Ahora no tenés grises para vender.|r")
        else
            now:SetText(format("Ahora tenés %d gris%s para vender: %s", #junk, #junk == 1 and "" or "es", Money(total)))
        end
    end
    p.refresh = refresh
    p.widgets[#p.widgets + 1] = { Refresh = function() refresh() end }
    self.page = p
end

function F:ConfigPages()
    return { { key = "vendor", title = "Vendedor", build = function(C, p) F:BuildPage(C, p) end } }
end
