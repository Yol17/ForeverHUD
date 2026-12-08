-- ForeverHUD - UI\SkinsList.lua
-- Las ventanas de Blizzard que cambian de aspecto (etapa 9), agrupadas para
-- poder apagarlas por grupo en Interfaz > Ventanas. Cada ventana se arma con
-- las piezas de UI\Skins.lua; si una falla, las demás siguen (y /fhud skins
-- muestra el error).
--
-- Márgenes: las ventanas de 3.3.5a son de 384x512 con el arte metido hacia
-- adentro; STD es el recorte de la parte visible.

local H = ForeverHUD
local S = H.Skin
local _G, ipairs, select, type, gsub = _G, ipairs, select, type, string.gsub

local STD = { 11, 12, 32, 76 }
local NPC = { 15, 19, 30, 67 }   -- ventanas de PNJ con retrato (misión, charla)

local function W(name, m, inner, keep)
    m = m or STD
    return S:Window(name, m[1], m[2], m[3], m[4], inner, keep)
end

local function Each(fmt, n, fn)
    for i = 1, n do
        local f = _G[fmt:format(i)]
        if f then fn(f, fmt:format(i), i) end
    end
end

local function Dialog(name)
    local f = _G[name]
    if not f then return end
    S:Strip(f)
    S:Panel(f, 0, 0, 0, 0)
    S:Auto(f)
    return f
end

-- Marco interno con fondo propio (cajas de opciones, texto de macro...)
local function Inset(name)
    local f = type(name) == "string" and _G[name] or name
    if not f then return end
    S:Strip(f)
    S.Thin(f, 0, 0.5)
    return f
end

-- Botón con texto, sin arte: panel alrededor del texto
local function TextTab(b)
    if not b or b.fhudSkinned then return end
    b.fhudSkinned = true
    local function Clean()
        for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture(), b:GetDisabledTexture() }) do
            if t then t:SetAlpha(0) end
        end
    end
    Clean()
    local hl = b:GetHighlightTexture()
    if hl then hl:SetAlpha(0) end
    local fs = b:GetFontString()
    local p = S.ButtonPanel(b)
    if fs then
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", fs, "TOPLEFT", -12, 7)
        p:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 12, -7)
    end
    b.fhudClean = Clean
end

local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs",
    "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged", "Ammo" }

local function Slots(prefix)
    for _, s in ipairs(SLOTS) do
        local n = prefix .. s .. "Slot"
        local b = _G[n]
        if b then S:Icon(b, _G[n .. "IconTexture"]) end
    end
end

---------------------------------------------------------------------------
-- Grupos
---------------------------------------------------------------------------
S:Group("character", "Personaje (equipo, reputación, monedas)")
S:Group("spells", "Hechizos, talentos y glifos")
S:Group("professions", "Profesiones e instructores")
S:Group("quests", "Misiones, diálogos y cartas")
S:Group("social", "Social (amigos, hermandad, banda)")
S:Group("lfg", "Buscador de grupo y JcJ")
S:Group("trade", "Vendedor, correo, subasta y comercio")
S:Group("achievements", "Logros e inspeccionar")
S:Group("system", "Menú, opciones, atajos, macros y avisos")
S:Group("misc", "Probador, vuelos, estable y otras")

---------------------------------------------------------------------------
-- Personaje
---------------------------------------------------------------------------
S:Add("character", "character", nil, function()
    W("CharacterFrame", STD, { "PaperDollFrame", "PetPaperDollFrame", "ReputationFrame", "SkillFrame", "TokenFrame",
        "PetPaperDollFrameCompanionFrame", "PetPaperDollFramePetFrame" })
    Slots("Character")
    for _, n in ipairs({ "ReputationDetailFrame", "TokenFramePopup" }) do Dialog(n) end
    Each("CompanionButton%d", 12, function(b, n) S:Icon(b, _G[n .. "IconTexture"] or b:GetNormalTexture(), true) end)
    -- Monturas y mascotas: fondo para el modelo y nombre más grande
    if CompanionModelFrame then
        local m = S.Thin(CompanionModelFrame, 2, 0.45)
        S.Below(m, CompanionModelFrame)
    end
    if CompanionSelectedName then CompanionSelectedName:SetFont(H.FONT, 15, "OUTLINE") end
    if PetModelFrame then local m = S.Thin(PetModelFrame, 0, 0.35); S.Below(m, PetModelFrame) end
    -- Texto de las estadísticas en blanco (algunas vienen en negro)
    S:Light("ReputationDetailFactionDescription")
    S:Light("TokenFramePopupText")
    if CharacterModelFrame then
        local m = S.Thin(CharacterModelFrame, 0, 0.35)
        S.Below(m, CharacterModelFrame)
    end
end)

---------------------------------------------------------------------------
-- Hechizos, talentos y glifos
---------------------------------------------------------------------------
S:Add("spellbook", "spells", nil, function()
    W("SpellBookFrame")
    Each("SpellButton%d", 12, function(b, n)
        S:Strip(b, { pattern = "AutoCast" })
        S:Icon(b, _G[n .. "IconTexture"])
    end)
    Each("SpellBookSkillLineTab%d", 8, function(b) S:SideTab(b) end)
    Each("SpellBookFrameTabButton%d", 3, function(b) TextTab(b) end)
    local function Fix()
        Each("SpellBookFrameTabButton%d", 3, function(b)
            if b.fhudClean then b:fhudClean() end
            local sel = (b.GetButtonState and b:GetButtonState() == "DISABLED") or (not b:IsEnabled() or b:IsEnabled() == 0)
            if b.fhudPanel then S.Lit(b.fhudPanel, false, sel) end
        end)
        Each("SpellButton%d", 12, function(b, n)
            local sub = _G[n .. "SubSpellName"]
            if sub then S:Light(sub, 0.75, 0.75, 0.75) end
        end)
        S:Light("SpellBookPageText", 1, 0.82, 0.3)
    end
    if SpellBookFrame_Update then hooksecurefunc("SpellBookFrame_Update", Fix) end
    if SpellButton_UpdateButton then hooksecurefunc("SpellButton_UpdateButton", Fix) end
    Fix()
end)

S:Add("talents", "spells", "Blizzard_TalentUI", function()
    local keep = { pattern = "Background" }
    W("PlayerTalentFrame", STD, { "PlayerTalentFramePointsBar", "PlayerTalentFrameStatusFrame",
        "PlayerTalentFrameScrollChildFrame", "PlayerTalentFramePreviewBar" }, keep)
    for i = 1, (MAX_NUM_TALENTS or 40) do
        local n = "PlayerTalentFrameTalent" .. i
        local b = _G[n]
        if b then S:Icon(b, _G[n .. "IconTexture"], true) end
    end
    Each("PlayerSpecTab%d", 3, function(b) S:SideTab(b) end)
    if PlayerTalentFrameScrollFrame then S:Strip(PlayerTalentFrameScrollFrame, keep) end
end)

S:Add("glyphs", "spells", "Blizzard_GlyphUI", function()
    -- El fondo de glifos es el que dibuja los huecos: se deja
    if GlyphFrame then S:Auto(GlyphFrame) end
end)

---------------------------------------------------------------------------
-- Profesiones e instructores
---------------------------------------------------------------------------
local function CropNormal(b)
    if not b then return end
    local nt = b:GetNormalTexture()
    if nt then nt:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    if not b.fhudPanel then S.Thin(b, 1, 0.8) end
end

-- Profesiones anchas (como retail/DragonUI): la lista de recetas a la
-- izquierda, más larga, y el detalle de la receta a la derecha con el ícono
-- de la profesión de fondo. Se usan los mismos botones de Blizzard, así que
-- filtros, búsqueda y "Crear todo" siguen funcionando igual.
local TS_ROWS, TS_W = 18, 714
local function WideTradeSkill()
    local f = TradeSkillFrame
    local first = TradeSkillSkill1
    if not f or not first or f.fhudWide then return end
    f.fhudWide = true
    local rowH = tonumber(TRADE_SKILL_HEIGHT) or 16
    f:SetWidth(TS_W)
    if type(UIPanelWindows) == "table" and type(UIPanelWindows.TradeSkillFrame) == "table" then UIPanelWindows.TradeSkillFrame.width = TS_W - 24 end
    -- filas extra de la lista
    local prev = first
    for i = 2, TS_ROWS do
        local b = _G["TradeSkillSkill" .. i]
        if not b then b = CreateFrame("Button", "TradeSkillSkill" .. i, f, "TradeSkillSkillButtonTemplate") end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, 0)
        prev = b
    end
    TRADE_SKILLS_DISPLAYED = TS_ROWS
    -- parte de arriba ordenada en dos filas, debajo de la franja del título:
    -- barra de habilidad; casilla "Tengo materiales", búsqueda y filtros
    local function Move(fr, ...)
        if fr then fr:ClearAllPoints(); fr:SetPoint(...) end
    end
    local function Down(fr, dy)
        if not fr or not fr:GetPoint() then return end
        local pt, rel, rp, x, y = fr:GetPoint()
        if rel ~= f then return end   -- si cuelga de otro marco ya se mueve con él
        fr:ClearAllPoints()
        fr:SetPoint(pt, rel, rp, x, (y or 0) - dy)
    end
    Move(TradeSkillRankFrame, "TOPLEFT", f, "TOPLEFT", 30, -46)
    if TradeSkillRankFrame then TradeSkillRankFrame:SetWidth(290) end
    Move(TradeSkillRankFrameSkillRank, "CENTER", TradeSkillRankFrame, "CENTER", 0, 0)
    Move(TradeSkillFrameAvailableFilterCheckButton, "TOPLEFT", f, "TOPLEFT", 22, -58)
    Move(TradeSkillFrameEditBox, "TOPLEFT", f, "TOPLEFT", 190, -63)
    if TradeSkillFrameEditBox then TradeSkillFrameEditBox:SetWidth(134) end
    Move(TradeSkillInvSlotDropDown, "TOPRIGHT", f, "TOPRIGHT", -24, -58)
    Move(TradeSkillSubClassDropDown, "RIGHT", TradeSkillInvSlotDropDown, "LEFT", 10, 0)
    -- "Todo" (plegar todo) en su propia fila y la lista debajo
    Move(TradeSkillExpandButtonFrame, "TOPLEFT", f, "TOPLEFT", 14, -86)
    Move(TradeSkillCollapseAllButton, "TOPLEFT", f, "TOPLEFT", 18, -90)
    Move(first, "TOPLEFT", f, "TOPLEFT", 24, -116)
    local listH = TS_ROWS * rowH
    local function Box(x, w)
        local box = CreateFrame("Frame", nil, f)
        box:SetFrameLevel(f:GetFrameLevel())
        box:SetPoint("TOPLEFT", first, "TOPLEFT", x - 4, 4)
        box:SetWidth(w)
        box:SetHeight(listH + 8)
        box:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        box:SetBackdropColor(0, 0, 0, 0.35)
        local c = H.GOLD
        box:SetBackdropBorderColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 1)
        return box
    end
    Box(0, 326)
    local detail = Box(330, 336)
    if TradeSkillListScrollFrame then
        TradeSkillListScrollFrame:ClearAllPoints()
        TradeSkillListScrollFrame:SetPoint("TOPLEFT", first, "TOPLEFT", 0, 0)
        TradeSkillListScrollFrame:SetWidth(296)
        TradeSkillListScrollFrame:SetHeight(listH)
    end
    if TradeSkillDetailScrollFrame then
        TradeSkillDetailScrollFrame:ClearAllPoints()
        TradeSkillDetailScrollFrame:SetPoint("TOPLEFT", first, "TOPLEFT", 334, -2)
        TradeSkillDetailScrollFrame:SetWidth(297)
        TradeSkillDetailScrollFrame:SetHeight(listH - 4)
    end
    -- marca de agua: el ícono de la profesión
    local wm = detail:CreateTexture(nil, "BORDER")
    wm:SetWidth(200)
    wm:SetHeight(200)
    wm:SetPoint("CENTER", detail, "CENTER", 0, -10)
    wm:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    wm:SetAlpha(0.07)
    local function Mark()
        local name = GetTradeSkillLine and GetTradeSkillLine()
        local icon = name and select(3, GetSpellInfo(name))
        wm:SetTexture(icon)
        if wm.SetDesaturated then wm:SetDesaturated(true) end
    end
    f:HookScript("OnShow", Mark)
    if TradeSkillFrame_Update then hooksecurefunc("TradeSkillFrame_Update", Mark) end
    Mark()
    -- botones de abajo, alineados bajo cada columna
    local bottom = 82
    if TradeSkillCancelButton then
        TradeSkillCancelButton:ClearAllPoints()
        TradeSkillCancelButton:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -40, bottom)
    end
    if TradeSkillCreateButton and TradeSkillCancelButton then
        TradeSkillCreateButton:ClearAllPoints()
        TradeSkillCreateButton:SetPoint("RIGHT", TradeSkillCancelButton, "LEFT", -4, 0)
    end
    if TradeSkillCreateAllButton then
        TradeSkillCreateAllButton:ClearAllPoints()
        TradeSkillCreateAllButton:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 352, bottom)
    end
    if TradeSkillFrame_Update and f:IsShown() then TradeSkillFrame_Update() end
end

S:Add("tradeskill", "professions", "Blizzard_TradeSkillUI", function()
    W("TradeSkillFrame", STD, { "TradeSkillDetailScrollChildFrame" })
    Each("TradeSkillReagent%d", 8, function(b, n)
        S:Kill(_G[n .. "NameFrame"])
        S:Icon(b, _G[n .. "IconTexture"])
    end)
    CropNormal(TradeSkillSkillIcon)
    if TradeSkillFrame_SetSelection then
        hooksecurefunc("TradeSkillFrame_SetSelection", function() CropNormal(TradeSkillSkillIcon) end)
    end
    WideTradeSkill()
end)

S:Add("trainer", "professions", "Blizzard_TrainerUI", function()
    W("ClassTrainerFrame", STD, { "ClassTrainerDetailScrollChildFrame" })
    CropNormal(ClassTrainerSkillIcon)
    if ClassTrainer_SetSelection then
        hooksecurefunc("ClassTrainer_SetSelection", function() CropNormal(ClassTrainerSkillIcon) end)
    end
end)

---------------------------------------------------------------------------
-- Misiones, diálogos y cartas
---------------------------------------------------------------------------
local QUEST_GOLD = { "QuestInfoTitleHeader", "QuestInfoDescriptionHeader", "QuestInfoObjectivesHeader",
    "QuestInfoRewardsHeader", "QuestProgressTitleText", "QuestProgressRequiredItemsText", "CurrentQuestsText",
    "AvailableQuestsText", "QuestTitleText", "QuestDescriptionHeader", "QuestObjectiveHeader" }
local QUEST_WHITE = { "QuestInfoDescriptionText", "QuestInfoObjectivesText", "QuestInfoGroupSize",
    "QuestInfoRewardText", "QuestInfoItemChooseText", "QuestInfoItemReceiveText", "QuestInfoSpellLearnText",
    "QuestInfoXPFrameReceiveText", "QuestInfoTalentFrameReceiveText", "QuestProgressText",
    "QuestProgressRequiredMoneyText", "GreetingText", "QuestDescription", "QuestObjectiveText",
    "GossipGreetingText", "QuestInfoTimerText", "QuestInfoRequiredMoneyText" }

local function LightQuest()
    S:LightAll(QUEST_GOLD, 1, 0.82, 0.3)
    S:LightAll(QUEST_WHITE, 1, 1, 1)
    for i = 1, 10 do
        local o = _G["QuestInfoObjective" .. i]
        if o and o:IsShown() then
            local r = o:GetTextColor()
            if r and r > 0.1 then S:Light(o, 0.6, 0.6, 0.6) else S:Light(o, 1, 1, 1) end
        end
    end
end

-- Los títulos de misión en las listas de los PNJ vienen en negro con código de color
local function FixQuestStrings()
    if not H.db.skins.lightText then return end
    for _, k in ipairs({ "NORMAL_QUEST_DISPLAY", "TRIVIAL_QUEST_DISPLAY" }) do
        local v = _G[k]
        if type(v) == "string" then
            _G[k] = gsub(v, "|cff000000", k == "TRIVIAL_QUEST_DISPLAY" and "|cff9a9a9a" or "|cffffffff")
        end
    end
end

local function RewardIcons()
    for _, fmt in ipairs({ "QuestInfoItem%d", "QuestProgressItem%d", "QuestLogItem%d", "QuestRewardItem%d",
        "QuestDetailItem%d" }) do
        Each(fmt, 10, function(b, n)
            S:Kill(_G[n .. "NameFrame"])
            S:Icon(b, _G[n .. "IconTexture"])
        end)
    end
end

S:Add("questlog", "quests", nil, function()
    W("QuestLogFrame", { 10, 12, 1, 8 }, { "QuestLogCount", "QuestLogDetailScrollChildFrame" })
    if QuestLogCount then S.Thin(QuestLogCount, 0, 0.8) end
    W("QuestLogDetailFrame", { 10, 12, 1, 4 })
    RewardIcons()
    if QuestInfo_Display then hooksecurefunc("QuestInfo_Display", function() LightQuest(); RewardIcons() end) end
    if QuestLog_UpdateQuestDetails then hooksecurefunc("QuestLog_UpdateQuestDetails", LightQuest) end
    FixQuestStrings()
end)

S:Add("questnpc", "quests", nil, function()
    W("QuestFrame", NPC, { "QuestFrameGreetingPanel", "QuestFrameDetailPanel", "QuestFrameProgressPanel",
        "QuestFrameRewardPanel", "QuestGreetingScrollChildFrame", "QuestDetailScrollChildFrame",
        "QuestRewardScrollChildFrame", "QuestProgressScrollChildFrame" })
    for _, n in ipairs({ "QuestFrameGreetingPanel", "QuestFrameDetailPanel", "QuestFrameProgressPanel",
        "QuestFrameRewardPanel" }) do
        local f = _G[n]
        if f then f:HookScript("OnShow", function() LightQuest(); RewardIcons() end) end
    end
    FixQuestStrings()
end)

S:Add("gossip", "quests", nil, function()
    W("GossipFrame", NPC, { "GossipFrameGreetingPanel", "GossipGreetingScrollChildFrame" })
    local function Fix()
        LightQuest()
        if not H.db.skins.lightText then return end
        for i = 1, (NUMGOSSIPBUTTONS or 32) do
            local b = _G["GossipTitleButton" .. i]
            if b and b:IsShown() then
                local t = b:GetText()
                if t and t:find("|cff000000", 1, true) then b:SetText((gsub(t, "|cff000000", "|cffffffff"))) end
                local fs = b:GetFontString()
                if fs then fs:SetTextColor(1, 1, 1) end
            end
        end
    end
    if GossipFrameUpdate then hooksecurefunc("GossipFrameUpdate", Fix) end
    if GossipFrame then GossipFrame:HookScript("OnShow", Fix) end
    FixQuestStrings()
end)

S:Add("itemtext", "quests", nil, function()
    W("ItemTextFrame", NPC)
    if ItemTextFrame then
        ItemTextFrame:HookScript("OnEvent", function()
            if H.db.skins.lightText and ItemTextPageText then pcall(ItemTextPageText.SetTextColor, ItemTextPageText, 1, 1, 1) end
        end)
    end
end)

---------------------------------------------------------------------------
-- Social
---------------------------------------------------------------------------
S:Add("friends", "social", nil, function()
    W("FriendsFrame", STD, { "FriendsListFrame", "IgnoreListFrame", "PendingListFrame", "WhoFrame", "GuildFrame",
        "ChannelFrame", "RaidFrame", "FriendsTabHeader", "WhoListScrollFrame", "ChannelListScrollFrame" })
    for _, n in ipairs({ "AddFriendFrame", "FriendsFriendsFrame", "GuildInfoFrame", "GuildMemberDetailFrame",
        "GuildControlPopupFrame", "GuildEventLogFrame", "ChannelFrameDaughterFrame", "RaidInfoFrame",
        "GuildInfoTextBackground", "GuildMOTDEditButton" }) do
        if _G[n] and n ~= "GuildMOTDEditButton" then Dialog(n) end
    end
    S:Light("GuildMOTD")
end)

---------------------------------------------------------------------------
-- Buscador de grupo y JcJ
---------------------------------------------------------------------------
S:Add("lfg", "lfg", nil, function()
    W("LFDParentFrame", STD, { "LFDQueueFrame", "LFDQueueFrameRandom", "LFDQueueFrameSpecific",
        "LFDQueueFrameRandomScrollFrame", "LFDQueueFrameRandomScrollChildFrame", "LFDQueueFrameSpecificListScrollFrame",
        "LFDQueueFrameCooldownFrame", "LFDQueueFrameBackground" })
    W("LFRParentFrame", STD, { "LFRQueueFrame", "LFRBrowseFrame", "LFRQueueFrameSpecificListScrollFrame",
        "LFRQueueFrameCommentScrollFrame", "LFRBrowseFrameListScrollFrame" })
    S:Kill("LFDQueueFrameBackground")
    Each("LFDQueueFrameRandomScrollFrameChildFrameItem%d", 6, function(b, n)
        S:Kill(_G[n .. "NameFrame"])
        S:Icon(b, _G[n .. "IconTexture"])
    end)
    for _, n in ipairs({ "LFDRoleCheckPopup", "LFDDungeonReadyDialog", "LFDDungeonReadyStatus", "LFGDungeonReadyDialog" }) do
        Dialog(n)
    end
end)

S:Add("pvp", "lfg", nil, function()
    W("PVPParentFrame", STD, { "PVPFrame", "PVPBattlegroundFrame", "PVPBattlegroundFrameZoneDescription" })
    -- recuadros de los equipos de arena
    local function Deep(f, d)
        S:Strip(f)
        if d < 3 then for _, c in ipairs({ f:GetChildren() }) do Deep(c, d + 1) end end
    end
    Each("PVPTeam%d", 3, function(f)
        Deep(f, 0)
        local p = S.Thin(f, -4, 0.55)
        S.Below(p, f)
    end)
    W("BattlefieldFrame", STD)
    Dialog("PVPTeamDetails")
end)

---------------------------------------------------------------------------
-- Vendedor, correo, subasta y comercio
---------------------------------------------------------------------------
S:Add("merchant", "trade", nil, function()
    W("MerchantFrame", { 10, 11, 34, 58 })
    local function Item(n)
        S:Kill(_G[n .. "SlotTexture"])
        S:Kill(_G[n .. "NameFrame"])
        local b = _G[n .. "ItemButton"]
        if b then S:Icon(b, _G[n .. "ItemButtonIconTexture"]) end
    end
    for i = 1, 12 do if _G["MerchantItem" .. i] then Item("MerchantItem" .. i) end end
    if MerchantBuyBackItem then Item("MerchantBuyBackItem") end
end)

S:Add("mail", "trade", nil, function()
    W("MailFrame", STD, { "InboxFrame", "SendMailFrame", "SendMailScrollFrame" })
    Each("MailItem%d", 7, function(f, n)
        S:Strip(f)
        local b = _G[n .. "Button"]
        if b then S:Kill(_G[n .. "ButtonSlot"]); S:Icon(b, _G[n .. "ButtonIcon"]) end
    end)
    W("OpenMailFrame", STD, { "OpenMailScrollFrame", "OpenMailScrollChildFrame" })
    S:Light("OpenMailBodyText")
    S:Light("SendMailBodyEditBox")
    S:Light("OpenMailInvoiceItemLabel")
end)

S:Add("auction", "trade", "Blizzard_AuctionUI", function()
    W("AuctionFrame", { 11, 10, 0, 10 }, { "AuctionFrameBrowse", "AuctionFrameBid", "AuctionFrameAuction" })
    for _, fmt in ipairs({ "BrowseButton%d", "BidButton%d", "AuctionsButton%d" }) do
        Each(fmt, 9, function(b, n)
            S:Kill(_G[n .. "Left"]); S:Kill(_G[n .. "Right"])
            local it = _G[n .. "Item"]
            if it then S:Icon(it, _G[n .. "ItemIconTexture"]) end
        end)
    end
    if AuctionsItemButton then S:Strip(AuctionsItemButton); S.Thin(AuctionsItemButton, 1, 0.8) end
end)

-- Comercio en dos columnas (vos | el otro jugador): cada una con su recuadro,
-- el nombre y el oro arriba, los 6 objetos y aparte "No se comerciará".
-- Antes el nombre del jugador quedaba como título y el del otro, fuera del borde.
local function TradeWindowLayout()
    local f = TradeFrame
    if not f or not TradePlayerItem1 or not TradeRecipientItem1 or f.fhudTrade then return end
    f.fhudTrade = true
    f.fhudTitleDone = true
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", f.fhudPanel or f, "TOP", 0, -12)
    title:SetText(TRADE or "Comercio")
    local c = H.GOLD
    local function Box(first, last, top)
        local b = CreateFrame("Frame", nil, f)
        b:SetFrameLevel(f:GetFrameLevel())
        b:SetPoint("TOPLEFT", first, "TOPLEFT", -6, top)
        b:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 6, -6)
        b:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        b:SetBackdropColor(0, 0, 0, 0.35)
        b:SetBackdropBorderColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 1)
        return b
    end
    local function Head(box, nameText, money, right)
        local band = box:CreateTexture(nil, "BORDER")
        band:SetTexture(H.FLAT)
        band:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
        band:SetPoint("TOPRIGHT", box, "TOPRIGHT", -1, -1)
        band:SetHeight(20)
        band:SetGradientAlpha("VERTICAL", c[1], c[2], c[3], 0.05, c[1], c[2], c[3], 0.3)
        if nameText then
            nameText:ClearAllPoints()
            nameText:SetPoint("TOP", box, "TOP", 0, -4)
            nameText:SetJustifyH("CENTER")
        end
        if money then
            money:ClearAllPoints()
            if right then money:SetPoint("TOPRIGHT", box, "TOPRIGHT", 6, -26)
            else money:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -26) end
        end
    end
    for _, who in ipairs({ "Player", "Recipient" }) do
        local first, last = _G["Trade" .. who .. "Item1"], _G["Trade" .. who .. "Item6"]
        local box = Box(first, last, 58)
        local nameText = (who == "Player") and TradeFramePlayerNameText or TradeFrameRecipientNameText
        local money = (who == "Player") and TradePlayerInputMoneyFrame or TradeRecipientMoneyFrame
        Head(box, nameText, money, who == "Recipient")
        local seven = _G["Trade" .. who .. "Item7"]
        if seven then Box(seven, seven, 22) end
        for i = 1, 7 do S:Light("Trade" .. who .. "Item" .. i .. "Name") end
    end
    S:Kill(TradeRecipientMoneyBg)
    for _, n in ipairs({ "TradeFramePlayerPortrait", "TradeFrameRecipientPortrait" }) do
        if _G[n] then _G[n]:SetAlpha(0) end
    end
end

S:Add("tradeframe", "trade", nil, function()
    W("TradeFrame", { 10, 12, 30, 50 })
    for _, who in ipairs({ "Player", "Recipient" }) do
        Each("Trade" .. who .. "Item%d", 7, function(f, n)
            S:Kill(_G[n .. "SlotTexture"])
            S:Kill(_G[n .. "NameFrame"])
            local b = _G[n .. "ItemButton"]
            if b then S:Icon(b, _G[n .. "ItemButtonIconTexture"]) end
        end)
    end
    TradeWindowLayout()
end)

---------------------------------------------------------------------------
-- Logros e inspeccionar
---------------------------------------------------------------------------
-- Filas de logros: se saca el pergamino y queda un recuadro oscuro
local ROW_ART = { "Background", "Tsunami", "Glow", "TitleBar", "Plaque", "Border", "Overlay", "Bar" }
local function StripRow(b)
    if not b or b.fhudRow then return end
    b.fhudRow = true
    local n = b:GetName()
    for i = 1, b:GetNumRegions() do
        local r = select(i, b:GetRegions())
        if r and r:GetObjectType() == "Texture" then
            local rn = r:GetName() or ""
            local path = S.Path(r)
            local art = path:find("achievement", 1, true) and not path:find("shield", 1, true)
                and not path:find("icon", 1, true) and not rn:find("Shield") and not rn:find("Icon")
            for _, k in ipairs(ROW_ART) do if rn:find(k) then art = true end end
            if rn:find("Shield") or rn:find("Icon") or rn:find("Highlight") or rn:find("Check") then art = false end
            if art then r:SetAlpha(0) end
        end
    end
    S.Thin(b, -2, 0.75)
end

local function AchievementRows()
    for _, fmt in ipairs({ "AchievementFrameAchievementsContainerButton%d", "AchievementFrameSummaryAchievement%d",
        "AchievementFrameComparisonContainerButton%dPlayer", "AchievementFrameComparisonContainerButton%dFriend" }) do
        Each(fmt, 20, StripRow)
    end
    Each("AchievementFrameCategoriesContainerButton%d", 40, function(b)
        if b.fhudCat then return end
        b.fhudCat = true
        for i = 1, b:GetNumRegions() do
            local r = select(i, b:GetRegions())
            if r and r:GetObjectType() == "Texture" and r ~= b:GetHighlightTexture() then r:SetAlpha(0) end
        end
        local hl = b:GetHighlightTexture()
        if hl then hl:SetTexture(H.FLAT); hl:SetVertexColor(1, 0.82, 0.3, 0.15) end
        S.Thin(b, -1, 0.6)
    end)
end

S:Add("achievements", "achievements", "Blizzard_AchievementUI", function()
    local f = AchievementFrame
    if not f then return end
    S:Strip(f)
    -- el encabezado (Puntos por logros) queda adentro del panel
    S:Strip("AchievementFrameHeader")
    S:Panel(f, 0, -56, 0, 0)
    for _, n in ipairs({ "AchievementFrameCategories", "AchievementFrameAchievements", "AchievementFrameStats",
        "AchievementFrameSummary", "AchievementFrameComparison", "AchievementFrameSummaryAchievements",
        "AchievementFrameSummaryCategories", "AchievementFrameSummaryAchievementsHeader",
        "AchievementFrameSummaryCategoriesHeader", "AchievementFrameStatsBG", "AchievementFrameAchievementsBackground",
        "AchievementFrameCategoriesBG" }) do
        local x = _G[n]
        if x then
            if x.GetObjectType and x:GetObjectType() == "Texture" then x:SetAlpha(0)
            else
                S:Strip(x)
                if n == "AchievementFrameCategories" or n == "AchievementFrameAchievements" or n == "AchievementFrameStats"
                    or n == "AchievementFrameSummary" then S.Thin(x, 0, 0.35) end
            end
        end
    end
    AchievementRows()
    S:Auto(f)
    f:HookScript("OnShow", function(self) S:Auto(self); AchievementRows() end)
    for _, fn in ipairs({ "AchievementFrameAchievements_Update", "AchievementFrameCategories_Update",
        "AchievementFrameSummary_Update", "AchievementFrameStats_Update" }) do
        if _G[fn] then hooksecurefunc(fn, AchievementRows) end
    end
end)

S:Add("inspect", "achievements", "Blizzard_InspectUI", function()
    W("InspectFrame", STD, { "InspectPaperDollFrame", "InspectPVPFrame", "InspectTalentFrame" }, { pattern = "Background" })
    Slots("Inspect")
    for i = 1, (MAX_NUM_TALENTS or 40) do
        local n = "InspectTalentFrameTalent" .. i
        if _G[n] then S:Icon(_G[n], _G[n .. "IconTexture"], true) end
    end
end)

---------------------------------------------------------------------------
-- Menú, opciones, atajos, macros y avisos
---------------------------------------------------------------------------
S:Add("gamemenu", "system", nil, function()
    Dialog("GameMenuFrame")
    for i = 1, 4 do Dialog("StaticPopup" .. i) end
    -- Menús desplegables (clic derecho, listas de opciones)
    for i = 1, 3 do
        for _, part in ipairs({ "Backdrop", "MenuBackdrop" }) do
            local b = _G["DropDownList" .. i .. part]
            if b then S.Backdrop(b, 12, 0.95) end
        end
    end
end)

S:Add("options", "system", nil, function()
    for _, w in ipairs({
        { "InterfaceOptionsFrame", { "InterfaceOptionsFrameCategories", "InterfaceOptionsFrameAddOns",
            "InterfaceOptionsFramePanelContainer" } },
        { "VideoOptionsFrame", { "VideoOptionsFrameCategoryFrame", "VideoOptionsFramePanelContainer" } },
        { "AudioOptionsFrame", { "AudioOptionsFrameCategoryFrame", "AudioOptionsFramePanelContainer" } },
    }) do
        local f = Dialog(w[1])
        if f then
            for _, n in ipairs(w[2]) do Inset(n) end
            f:HookScript("OnShow", function(self) S:Auto(self) end)
        end
    end
    local function Panel(p) if p and type(p) == "table" and p.GetChildren then S:Auto(p) end end
    if InterfaceOptionsList_DisplayPanel then hooksecurefunc("InterfaceOptionsList_DisplayPanel", Panel) end
    if OptionsList_DisplayPanel then hooksecurefunc("OptionsList_DisplayPanel", Panel) end
end)

S:Add("keybinding", "system", "Blizzard_BindingUI", function()
    Dialog("KeyBindingFrame")
    if KeyBindingFrame then KeyBindingFrame:HookScript("OnShow", function(self) S:Auto(self) end) end
end)

S:Add("macro", "system", "Blizzard_MacroUI", function()
    W("MacroFrame")
    Inset("MacroFrameTextBackground")
    Each("MacroButton%d", 36, function(b, n) S:Icon(b, _G[n .. "Icon"]) end)
    if MacroFrameSelectedMacroButton then S:Icon(MacroFrameSelectedMacroButton, MacroFrameSelectedMacroButtonIcon) end
    Dialog("MacroPopupFrame")
    Each("MacroPopupButton%d", 20, function(b, n) S:Icon(b, _G[n .. "Icon"]) end)
end)

---------------------------------------------------------------------------
-- Otras
---------------------------------------------------------------------------
S:Add("dressup", "misc", nil, function() W("DressUpFrame") end)
S:Add("taxi", "misc", nil, function() W("TaxiFrame", STD, nil, { pattern = "TaxiMap" }) end)
S:Add("tabard", "misc", nil, function() W("TabardFrame") end)
S:Add("petition", "misc", nil, function()
    W("PetitionFrame", NPC)
    W("GuildRegistrarFrame", NPC, { "GuildRegistrarGreetingFrame" })
    S:LightAll({ "PetitionFrameCharterTitle", "PetitionFrameCharterName", "PetitionFrameMasterTitle",
        "PetitionFrameMasterName", "PetitionFrameMemberTitle", "PetitionFrameInstructions",
        "GuildRegistrarText", "GuildRegistrarPurchaseText", "AvailableServicesText" })
end)
S:Add("stable", "misc", nil, function() W("PetStableFrame") end)
