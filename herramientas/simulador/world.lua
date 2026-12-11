WORLDMAP_WINDOWED_SIZE, WORLDMAP_QUESTLIST_SIZE, WORLDMAP_FULLMAP_SIZE = 0.573, 0.691, 1
WORLDMAP_SETTINGS = { size = 0.691 }
WORLD_MAP, CONTINENT, ZONE, FLOOR, TRACK_QUEST, SHOW_QUEST_OBJECTIVES_ON_MAP_TEXT = "Mapa del mundo", "Continente", "Zona", "Piso", "Seguir misión", "Mostrar objetivos de misión"
Make("Frame", "WorldMapFrame", nil); WorldMapFrame.shown = false; WorldMapFrame.level = 87; WorldMapFrame.w=1024;WorldMapFrame.h=768
WorldMapFrame.scripts.OnShow = function() SetMapToCurrentZone() end
local function F(n, w, h, p) local f = Make("Frame", n, p or WorldMapFrame); f.w, f.h = w, h; return f end
F("WorldMapPositioningGuide", 1024, 768)
F("WorldMapDetailFrame", 1002, 668); WorldMapDetailFrame.level = 88
F("WorldMapButton", 1002, 668); WorldMapButton.level = 90; WorldMapButton:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPLEFT", 0, 0)
F("WorldMapBlobFrame", 1002, 668); F("WorldMapPOIFrame", 1002, 668)
for _, n in ipairs({ "WorldMapContinentDropDown", "WorldMapZoneDropDown", "WorldMapLevelDropDown", "WorldMapZoneMinimapDropDown" }) do F(n, 150, 32) end
WorldMapContinentDropDown:CreateFontString():SetText("Continente")
WorldMapContinentDropDown.w = 180; WorldMapZoneDropDown.w = 180; WorldMapLevelDropDown.shown = false
for _, n in ipairs({ "WorldMapZoomOutButton", "WorldMapFrameCloseButton", "WorldMapTitleButton", "WorldMapFrameSizeUpButton", "WorldMapFrameSizeDownButton", "WorldMapTrackQuest", "WorldMapQuestShowObjectives", "WorldMapQuestScrollFrame", "WorldMapQuestDetailScrollFrame", "WorldMapQuestRewardScrollFrame" }) do F(n, 32, 32) end
WorldMapZoomOutButton.w = 110; WorldMapZoomOutButton.h = 22
WorldMapQuestShowObjectives.kind = "CheckButton"; WorldMapQuestShowObjectives.checked = true
for _, n in ipairs({ "BlackoutWorld", "WorldMapFrameMiniBorderLeft", "WorldMapFrameMiniBorderRight" }) do local t = WorldMapFrame:CreateTexture(n); end
WorldMapFrame:CreateFontString("WorldMapFrameTitle")
for _, n in ipairs({ "WorldMapTooltip", "GameTooltip", "ItemRefTooltip" }) do local t = Make("GameTooltip", n, UIParent); t.isTip = true; t.shown = false end
Make("Frame", "Minimap", UIParent); Minimap.w = 140; Minimap.h = 140; Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -20)
Make("Frame", "UIErrorsFrame", UIParent); Make("Frame", "QuestLogFrame", UIParent)
WatchFrame = { }
function WorldMap_ToggleSizeDown() WORLDMAP_SETTINGS.size = .573; WorldMapFrame:SetParent(UIParent); WorldMapDetailFrame:SetScale(.573); WorldMapButton:SetScale(.573); WorldMapDetailFrame:SetPoint("TOPLEFT", 37, -66); WorldMapContinentDropDown:Hide(); WorldMapZoneDropDown:Hide(); WorldMapZoomOutButton:Hide(); WorldMapBlobFrame:SetScale(.573) end
function WorldMap_ToggleSizeUp() WORLDMAP_SETTINGS.size = .691; WorldMapFrame:SetParent(nil); WorldMapDetailFrame:SetScale(.691); WorldMapButton:SetScale(.691) end
function WorldMapFrame_SetFullMapView() end
function WorldMapFrame_SetQuestMapView() end
function WorldMapFrame_DisplayQuests() WorldMapTrackQuest:Show(); WorldMapPOIFrame:Show(); WorldMapBlobFrame:Show() end
function WorldMapFrame_UpdateMap() WorldMapFrame_DisplayQuests() end
function WorldMapButton_OnClick() CLICKED = true end
function WorldMap_OpenToQuest() end
function WorldMapFrame_SetOpacity() end
InCombatLockdown = function() return COMBAT end
MAP = 493
GetCurrentMapAreaID = function() return MAP end
GetCurrentMapDungeonLevel = function() return 0 end
GetCurrentMapContinent = function() return 4 end
GetCurrentMapZone = function() return 1 end
GetMapInfo = function() return "IcecrownGlacier" end
SetMapToCurrentZone = function() MAP = 493; Event("WORLD_MAP_UPDATE") end
SetMapByID = function(i) MAP = i + 1; WENT = MAP; Event("WORLD_MAP_UPDATE") end
GetPlayerMapPosition = function() if MAP ~= 493 then return 0, 0 end return .478, .29 end
GetPlayerFacing = function() return 0 end
SetCVar = function() end
GetCVar = function(k) return ({ minimapZoom = "0", minimapInsideZoom = "1", rotateMinimap = "0" })[k] end
UnitRace = function() return "Orco", RACE or "Orc" end
UnitClass = function() return "Pícaro", "ROGUE" end
UnitLevel = function() return LEVEL or 80 end
UnitIsPlayer = function() return nil end
UnitGUID = function() return GUID end
UnitName = function() return "Yoel" end
GetRealmName = function() return "X" end
GetQuestGreenRange = function() return 8 end
GetMoney = function() return 5000000 end
GetSpellInfo = function(i) return "s" .. i end
IsSpellKnown = function() return nil end
IsIndoors = function() return nil end
IsShiftKeyDown = function() return SHIFT end
IsControlKeyDown = function() return nil end
PlaySound = function() end
GetItemIcon = function(i) return "Interface\\Icons\\item" .. i end
GetCursorPosition = function() if CURSOR then return CURSOR[1], CURSOR[2] end return 0, 0 end
QueryQuestsCompleted = function() ASKED = (ASKED or 0) + 1; if SERVER_OK then Event("QUEST_QUERY_COMPLETE") end end
GetQuestsCompleted = function(t) for k in pairs(DONE) do t[k] = true end return t end
GetQuestReward = function() end
GetTitleText = function() return TITLE end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("CHAT " .. m:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end }
LoadAddOn = function(n) LOADQ(); return 1 end
-- registro
LOG = {} -- { title, level, header, collapsed, complete, id, boards, money }
function vis_() local r, hide = {}, false; for _, q in ipairs(LOG) do if q.header then hide = q.collapsed; r[#r + 1] = q elseif not hide then r[#r + 1] = q end end return r end
GetNumQuestLogEntries = function() local n = 0; for _, q in ipairs(LOG) do if not q.header then n = n + 1 end end return #vis_(), n end
GetQuestLogTitle = function(i) local q = vis_()[i]; if not q then return end; return q.title, q.level or 0, nil, nil, q.header and 1 or nil, q.collapsed and 1 or nil, q.complete, nil, q.id or 0 end
GetNumQuestLeaderBoards = function(i) local q = vis_()[i]; return q and q.boards and #q.boards or 0 end
GetQuestLogLeaderBoard = function(j, i) local b = vis_()[i].boards[j]; return b[1], b[2], b[3] end
GetQuestLogRequiredMoney = function() return 0 end
ExpandQuestHeader = function(i) for _, q in ipairs(LOG) do if q.header then q.collapsed = false end end; EXPANDED = (EXPANDED or 0) + 1; Event("QUEST_LOG_UPDATE") end
CollapseQuestHeader = function(i) vis_()[i].collapsed = true; Event("QUEST_LOG_UPDATE") end
local SEL = 1
GetQuestLogSelection = function() return SEL end
SelectQuestLogEntry = function(i) SEL = i end
GetQuestLogQuestText = function() local q = vis_()[SEL]; return q.desc or "Descripción larga que manda el servidor para esta misión, con varios renglones de texto para ver cómo entra en el panel y si la barra aparece cuando hace falta.", q.goal or "Objetivo corto de la misión." end
GetNumQuestLogChoices = function() return 2 end
GetQuestLogChoiceInfo = function(i) return "Objeto " .. i, "Interface\\Icons\\a" .. i, 1, 3, 1 end
GetNumQuestLogRewards = function() return 1 end
GetQuestLogRewardInfo = function(i) return "Poción", "Interface\\Icons\\p", 5, 1, 1 end
GetQuestLogRewardSpell = function() end
GetQuestLogRewardMoney = function() return 74000 end
GetCoinTextureString = function(m) return math.floor(m / 10000) .. " oro " .. math.floor(m / 100) % 100 .. " plata" end
GetQuestLogRewardXP = function() return 0 end
GetQuestLogRewardHonor = function() return 0 end
IsQuestWatched = function() return 1 end
GetNumQuestWatches = function() return 3 end
AddQuestWatch = function() end; RemoveQuestWatch = function() end; WatchFrame_Update = function() end
FACT = { { "Clásico", header = true, collapsed = true }, { "Orgrimmar", v = 42000 }, { "Wrath", header = true }, { "Caballeros de la Espada de Ébano", v = 30000 }, { "Kirin Tor", v = 21000 } }
local function fvis() local r, h = {}, false; for _, f in ipairs(FACT) do if f.header then h = f.collapsed; r[#r + 1] = f elseif not h then r[#r + 1] = f end end return r end
GetNumFactions = function() return #fvis() end
GetFactionInfo = function(i) local f = fvis()[i]; return f[1], "", 5, 0, 0, f.v or 0, nil, nil, f.header, f.collapsed, nil end
ExpandFactionHeader = function() for _, f in ipairs(FACT) do f.collapsed = false end; Event("UPDATE_FACTION") end
CollapseFactionHeader = function(i) fvis()[i].collapsed = true; Event("UPDATE_FACTION") end
GetNumSkillLines = function() return 2 end
GetSkillLineInfo = function(i) return i == 1 and "Profesiones" or "s2550", i == 1, nil, 450 end
UISpecialFrames = {}
ReputationFrame = Make("Frame", "ReputationFrame", UIParent); ReputationFrame.shown = false
GetMapContinents = function() return "Kalimdor", "Reinos del Este", "Terrallende", "Rasganorte" end
GetMapZones = function(c) local t={} for i=1,(c==1 and 27 or 11) do t[i]="Zona "..i end return unpack(t) end
SetMapZoom = function(c,z) ZOOMED = c..":"..tostring(z); Event("WORLD_MAP_UPDATE") end
GetNumDungeonMapLevels = function() return 2 end
DungeonUsesTerrainMap = function() end
strupper = string.upper
Make("Frame","DropDownList1",UIParent).shown=false
debugstack = function() return "Interface\\FrameXML\\UIDropDownMenu.lua:744: in function\n  Interface\\x.lua:3" end
IsInInstance = function() return nil, "none" end
GetNumRaidMembers = function() return 0 end
PARTY = 0
GetNumPartyMembers = function() return PARTY end
SendChatMessage = function(t, c) print("DICE " .. c .. ": " .. t) end
SendAddonMessage = function(p, m, c) print("ADDON " .. p .. " " .. m) end
PlaySoundFile = function(f) print("SONIDO " .. f) end
GetQuestLink = function(i) return "[" .. vis_()[i].title .. "]" end
AbandonQuest = function() end
GetNumFriends = function() return 0 end
StaticPopup_Hide = function() end
Make("Frame","GossipFrame",UIParent).shown=false; Make("Frame","QuestFrame",UIParent).shown=false
UnitName = function(u) return u == "party1" and "Nemii" or "Yoel" end
local ui = UnitIsPlayer
UnitIsPlayer = function(u) return u == "questnpc" and SHARED or nil end
GetQuestMoneyToGet = function() return 0 end
AcceptQuest = function() print("ACEPTA " .. TITLE) end
CompleteQuest = function() print("SIGUE " .. TITLE) end
GetQuestReward = function(n) print("ENTREGA " .. TITLE .. " " .. n) end
DeclineQuest = function() print("RECHAZA") end
IsQuestCompletable = function() return 1 end
GetNumQuestChoices = function() return CHOICES or 0 end
SelectGossipActiveQuest = function(i) print("ELIGE activa " .. i) end
SelectGossipAvailableQuest = function(i) print("ELIGE disponible " .. i) end
GetGossipActiveQuests = function() return unpack(GA, 1, GAn) end
GetGossipAvailableQuests = function() return unpack(GD, 1, GDn) end
LOOT_ITEM_SELF = "Recibes botín: %s."
RAID_CLASS_COLORS = {}
date=os.date; time=function() return NOWT or os.time() end; GetRealZoneText=function() return "Corona de Hielo" end
UnitFactionGroup=function() return "Horde","Horda" end
