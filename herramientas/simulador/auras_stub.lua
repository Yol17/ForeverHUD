-- WoW de mentira para el rastreador de auras y el HUD (lo usa auras.py)
local mt = getmetatable(UIParent)
local function M(n, f) rawset(mt, n, f) end
M("SetMinMaxValues", function(s, a, b) s.mn, s.mx = a, b end)
M("SetValue", function(s, v) s.val = v end)
M("SetStatusBarColor", function(s, r, g, b) s.sbc = { r, g, b } end)
M("SetTexCoord", function() end); M("SetBlendMode", function(s, m) s.blend = m end)
M("SetDesaturated", function(s, d) s.desat = d end)
M("Enable", function(s) s.disabled = nil end); M("Disable", function(s) s.disabled = true end)
M("SetNormalTexture", function() end); M("SetHighlightTexture", function() end); M("SetPushedTexture", function() end)
M("SetFontObject", function() end)
M("GetText", function(s) return s.text end)
M("SetGradientAlpha", function() end)
local mk = Make
Make = function(kind, name, parent, tpl)
  local f = mk(kind, name, parent, tpl)
  if tpl == "UIPanelButtonTemplate" then
    f.h = 22; local t = f:CreateFontString(nil, "OVERLAY"); t:SetPoint("CENTER", f, "CENTER", 0, 0); f.label = t; t.col = {1,.82,0,1}
    f.SetText = function(s, x) s.label:SetText(x) end; f.isBtn = true
  elseif tpl == "InputBoxTemplate" then f.isEdit = true
    f.SetText = function(s, x) s.text = x end; f.GetText = function(s) return s.text or "" end
  elseif tpl == "UIDropDownMenuTemplate" then f.w = 190; f.h = 32; local t = f:CreateFontString(name .. "Text"); t:SetPoint("LEFT", f, "LEFT", 24, 2); f.isDD = true
  elseif tpl == "UIPanelCloseButton" then f.w, f.h = 32, 32; f.isClose = true end
  return f
end
CreateFrame = function(k, n, p, t) return Make(k, n, p, t) end
UIDropDownMenu_SetWidth = function(f, w) f.w = w + 40 end
UIDropDownMenu_Initialize = function(f, fn) f.init = fn end
UIDropDownMenu_SetText = function(f, t) _G[f:GetName() .. "Text"]:SetText(t) end
UIDropDownMenu_CreateInfo = function() return {} end
DDITEMS = {}
UIDropDownMenu_AddButton = function(i) DDITEMS[#DDITEMS + 1] = i end
CooldownFrame_SetTimer = function(cd, s, d) cd.shown = true; cd.cdS, cd.cdD = s, d end
PRINTS = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) PRINTS[#PRINTS + 1] = m; print("CHAT: " .. m) end }
RAID_CLASS_COLORS = { ROGUE = { r = 1, g = .96, b = .41 }, SHAMAN = { r = 0, g = .44, b = .87 }, PRIEST = { r = 1, g = 1, b = 1 } }
UISpecialFrames, StaticPopupDialogs, SlashCmdList = {}, {}, {}
StaticPopup_Show = function(_, _, _, fn) if fn then CONFIRM = fn end end
PlaySound = function() SOUNDS = (SOUNDS or 0) + 1 end; PlaySoundFile = PlaySound
InCombatLockdown = function() return COMBAT end
UnitClass = function(u) return "Clase", (CLASSES and CLASSES[u]) or CLASS end
UnitName = function(u) return NAMES and NAMES[u] or "Yoel" end
UnitLevel = function(u) return (u == "target" and BOSS) and -1 or 80 end
UnitHealth = function() return 17600 end; UnitHealthMax = function() return 21400 end
UnitPower = function() return CLASS == "ROGUE" and 120 or 15000 end
UnitPowerMax = function() return CLASS == "ROGUE" and 120 or 24000 end
UnitPowerType = function() return CLASS == "ROGUE" and 3 or 0 end
UnitMana, UnitManaMax = UnitPower, UnitPowerMax
UnitAffectingCombat = function() return COMBAT end
UNITS = { player = true }
HOSTILE = {}
UnitExists = function(u) return UNITS[u] end
UnitCanAttack = function(_, u) return HOSTILE[u] end
UnitIsDead = function() return nil end
UnitIsDeadOrGhost = function() return nil end
UnitHasVehicleUI = function() return nil end
UnitGUID = function() return "0x1" end
UnitAttackSpeed = function() return 2.6, (CLASS ~= "SHAMAN" or SPEC == 2) and 2.6 or nil end
UnitIsUnit = function(a, b) return a == b end
GetComboPoints = function() return CP or 0 end
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return PARTY or 0 end
GetActiveTalentGroup = function() return ACTIVEGRP or 1 end
SPEC = 1
TREES = { SHAMAN = { "Elemental", "Mejora", "Restauración" }, ROGUE = { "Asesinato", "Combate", "Sutileza" }, PRIEST = { "Disciplina", "Sagrado", "Sombras" }, PALADIN = { "Sagrado", "Protección", "Reprensión" }, DRUID = { "Equilibrio", "Combate feral", "Restauración" }, WARRIOR = { "Armas", "Furia", "Protección" }, DEATHKNIGHT = { "Sangre", "Escarcha", "Profano" }, HUNTER = { "Bestias", "Puntería", "Supervivencia" }, MAGE = { "Arcano", "Fuego", "Escarcha" }, WARLOCK = { "Aflicción", "Demonología", "Destrucción" } }
GetTalentTabInfo = function(i) return TREES[CLASS][i], "x", (i == SPEC) and 51 or 10 end
SPELLS = {
  [55754] = "Escupir ácido", [702] = "Maldición de debilidad", [3043] = "Picadura de escórpido", [29859] = "Frenesí sangriento", [58413] = "Combate salvaje",
  [12579] = "Llamas invernales", [17800] = "Vulnerabilidad a las Sombras", [60433] = "Tierra y luna", [33198] = "Desgracia", [46856] = "Trauma",
  [21183] = "Corazón del cruzado", [58410] = "Maestro envenenador", [30708] = "Tótem de cólera", [99] = "Rugido desmoralizador", [26017] = "Vindicación",
  [58179] = "Heridas infectadas", [68055] = "Juicios del justo", [13218] = "Veneno hiriente",
  [172] = "Corrupción", [1490] = "Maldición de los elementos", [348] = "Inmolar", [980] = "Maldición de agonía", [30108] = "Aflicción inestable",
  [48181] = "Embrujo", [17941] = "Trance de las Sombras", [64371] = "Erradicación", [603] = "Maldición de perdición", [63167] = "Diezmar",
  [71165] = "Núcleo fundido", [47241] = "Metamorfosis", [34936] = "Contragolpe", [47283] = "Imp potenciado", [54277] = "Contracorriente",
  [47193] = "Potenciación demoníaca", [54785] = "Carga demoníaca", [17962] = "Conflagrar", [30283] = "Furia de las Sombras",
  [17877] = "Quemadura de las Sombras", [50796] = "Descarga de caos", [6789] = "Espiral de la muerte", [5484] = "Aullido de terror",
  [48020] = "Círculo demoníaco: teletransporte", [29858] = "Quebrar alma", [6229] = "Resguardo contra las Sombras", [1122] = "Inferno",
  [18540] = "Ritual de perdición",
  [41425] = "Hipotermia", [1463] = "Escudo de maná", [36032] = "Explosión Arcana", [44401] = "Andanada de proyectiles", [12536] = "Claridad mental",
  [12042] = "Poder Arcano", [12043] = "Presencia mental", [48108] = "Racha caliente", [54741] = "Iniciador de incendios", [44457] = "Bomba viviente",
  [22959] = "Abrasar mejorado", [11129] = "Combustión", [57761] = "¡Bola de Fuego!", [44544] = "Dedos de Escarcha", [12472] = "Venas heladas",
  [11426] = "Barrera de hielo", [31661] = "Aliento de dragón", [11113] = "Ola explosiva", [31687] = "Invocar elemental de agua", [44572] = "Congelación profunda",
  [11958] = "Preparación en frío", [2139] = "Contrahechizo", [45438] = "Bloque de hielo", [1953] = "Traslación", [12051] = "Evocación",
  [55342] = "Reflejo exacto", [66] = "Invisibilidad", [122] = "Nova de Escarcha", [120] = "Cono de frío",
  [1130] = "Marca del cazador", [1978] = "Picadura de serpiente", [136] = "Aliviar mascota", [34074] = "Aspecto de la víbora", [34477] = "Redirección",
  [3045] = "Fuego rápido", [19574] = "Cólera de las bestias", [34471] = "La bestia interior", [34027] = "Orden de matar", [53220] = "Disparo firme mejorado",
  [56453] = "Cerrar y cargar", [53301] = "Disparo explosivo", [3674] = "Flecha negra", [19577] = "Intimidación", [34026] = "Orden de matar",
  [53209] = "Disparo de quimera", [19434] = "Disparo apuntado", [34490] = "Disparo silenciador", [23989] = "Preparación", [19386] = "Picadura de dracontino",
  [3044] = "Disparo Arcano", [53351] = "Disparo mortal", [781] = "Separación", [5384] = "Fingir muerte", [19263] = "Disuasión",
  [19503] = "Disparo de dispersión", [1499] = "Trampa congelante", [13809] = "Trampa de escarcha", [13795] = "Trampa de inmolación", [13813] = "Trampa explosiva",
  [55095] = "Fiebre de Escarcha", [55078] = "Peste de sangre", [57330] = "Cuerno del invierno", [48707] = "Caparazón antimagia",
  [48792] = "Entereza ligada al hielo", [55233] = "Sangre vampírica", [51124] = "Máquina de matar", [59052] = "Niebla helada",
  [51271] = "Armadura inquebrantable", [51735] = "Plaga de ébano", [49222] = "Escudo de hueso", [66803] = "Desolación",
  [49028] = "Arma rúnica danzante", [49016] = "Histeria", [49143] = "Golpe de Escarcha", [49184] = "Explosión aullante",
  [49796] = "Escalofrío mortal", [49203] = "Frío famélico", [49206] = "Invocar gárgola", [51052] = "Zona antimagia", [47528] = "Helada mental",
  [47476] = "Estrangular", [49576] = "Atracción mortal", [56222] = "Orden oscura", [43265] = "Muerte y descomposición",
  [47568] = "Potenciar arma de runas", [42650] = "Ejército de muertos", [48743] = "Pacto de la Muerte", [61999] = "Resucitar a un aliado",
  [7386] = "Hender armadura", [6673] = "Grito de batalla", [469] = "Grito de orden", [18499] = "Ira rabiosa", [1719] = "Imprudencia",
  [772] = "Desgarrar", [12294] = "Golpe mortal", [60503] = "Gusto por la sangre", [52437] = "Muerte súbita", [46916] = "¡Embate!",
  [12292] = "Deseo de muerte", [50227] = "Espada y escudo", [6343] = "Atronar", [1160] = "Grito desmoralizador", [2565] = "Bloquear con escudo",
  [871] = "Muro de escudo", [12975] = "Último recurso", [7384] = "Abrumar", [46924] = "Filotormenta", [12328] = "Golpes arrolladores",
  [23881] = "Sed de sangre", [1680] = "Torbellino", [23922] = "Embate con escudo", [6572] = "Revancha", [46968] = "Ola de choque",
  [355] = "Provocar", [676] = "Desarmar", [3411] = "Intervenir", [72] = "Golpe de escudo", [100] = "Cargar", [20252] = "Interceptar",
  [6552] = "Zurrar", [20230] = "Represalia", [23920] = "Reflejo de hechizos", [5246] = "Grito intimidador", [57755] = "Lanzamiento heroico",
  [55694] = "Regeneración enfurecida",
  [16870] = "Claridad", [29166] = "Estimular", [22812] = "Piel de corteza", [770] = "Fuego feérico", [16857] = "Fuego feérico (feral)",
  [774] = "Rejuvenecimiento", [8936] = "Recrecimiento", [33763] = "Flor de vida", [48438] = "Crecimiento salvaje", [8921] = "Fuego lunar",
  [5570] = "Enjambre de insectos", [48517] = "Eclipse (solar)", [48518] = "Eclipse (lunar)", [24858] = "Forma de lechúcico lunar",
  [52610] = "Rugido salvaje", [1079] = "Destripar", [1822] = "Arañazo", [33876] = "Destrozar (felino)", [33878] = "Destrozar (oso)",
  [33745] = "Lacerar", [50213] = "Furia del tigre", [50334] = "Rabiar", [61336] = "Instintos de supervivencia", [33891] = "Árbol de vida",
  [48505] = "Lluvia de estrellas", [50516] = "Tifón", [33831] = "Fuerza de la naturaleza", [5229] = "Enfurecer", [49376] = "Carga feral: felino",
  [16979] = "Carga feral: oso", [17116] = "Presteza de la naturaleza", [18562] = "Alivio presto", [740] = "Tranquilidad", [20484] = "Renacer",
  [53601] = "Escudo sacro", [25771] = "Abstención", [20186] = "Juicio de sabiduría", [20185] = "Juicio de luz", [54428] = "Súplica divina",
  [31884] = "Cólera vengativa", [53563] = "Señal de la Luz", [54149] = "Infusión de Luz", [31842] = "Iluminación divina", [20216] = "Favor divino",
  [20925] = "Escudo Sagrado", [25780] = "Furia recta", [498] = "Protección divina", [59578] = "El arte de la guerra", [20473] = "Choque sagrado",
  [31935] = "Escudo de vengador", [53595] = "Martillo del honrado", [62124] = "Mano de reconocimiento", [35395] = "Golpe de cruzado",
  [53385] = "Tormenta divina", [879] = "Exorcismo", [24275] = "Martillo de cólera", [20066] = "Arrepentimiento", [20271] = "Sentencia de luz",
  [26573] = "Consagración", [853] = "Martillo de justicia", [642] = "Escudo divino", [633] = "Imposición de manos", [1022] = "Mano de protección",
  [1044] = "Mano de libertad", [6940] = "Mano de sacrificio",
  [588] = "Fuego interno", [47930] = "Gracia", [59889] = "Tiempo prestado", [33151] = "Oleada de luz", [63737] = "Serendipia",
  [34754] = "Concentración sagrada", [15258] = "Tejido de las sombras", [589] = "Palabra de las sombras: dolor", [34914] = "Toque vampírico",
  [2944] = "Plaga devoradora", [15473] = "Forma de las Sombras", [47585] = "Dispersión", [33206] = "Supresión de dolor", [10060] = "Infusión de poder",
  [47540] = "Penitencia", [33076] = "Rezo de alivio", [47788] = "Espíritu guardián", [34861] = "Círculo de sanación", [8092] = "Explosión mental",
  [32379] = "Palabra de las sombras: muerte", [15487] = "Silencio", [64044] = "Horror psíquico", [34433] = "Maligno de las sombras",
  [64843] = "Himno divino", [64901] = "Himno de esperanza", [8122] = "Grito psíquico", [586] = "Desvanecerse", [6346] = "Custodia de miedo",
  [6788] = "Alma debilitada", [17] = "Palabra de poder: escudo", [139] = "Renovar", [41635] = "Rezo de alivio",
  [8050] = "Choque de llamas", [57724] = "Saciado", [57723] = "Agotamiento", [32182] = "Heroísmo", [2825] = "Ansia de sangre",
  [324] = "Escudo de relámpagos", [16246] = "Concentración elemental", [16166] = "Maestría elemental",
  [53817] = "Arma vorágine", [17364] = "Golpe de tormenta", [30823] = "Ira chamanística", [974] = "Escudo de tierra",
  [61295] = "Mareas vivas", [52127] = "Escudo de agua", [53390] = "Ondas de marea", [57994] = "Corte de viento",
  [51505] = "Ráfaga de lava", [421] = "Cadena de relámpagos", [51490] = "Tormenta de truenos", [60103] = "Latigazo de lava",
  [8042] = "Choque de tierra", [51533] = "Espíritu feral", [1535] = "Nova de fuego", [16188] = "Presteza de la naturaleza",
  [16190] = "Tótem Marea de maná", [55198] = "Fuerza de las mareas", [8177] = "Tótem derribador", [2894] = "Tótem elemental de fuego",
  [20608] = "Reencarnación", [8024] = "Arma Lengua de Fuego", [8232] = "Arma Viento Furioso", [51730] = "Arma Vida terrestre",
  [5171] = "Hacer picadillo", [1943] = "Ruptura", [703] = "Garrote", [32645] = "Envenenar", [51662] = "Ansia de sangre", [8647] = "Exponer armadura",
  [2818] = "Veneno mortal", [1766] = "Patada", [408] = "Golpe en los riñones", [1776] = "Gubia", [2094] = "Ceguera", [51722] = "Desarmar",
  [5277] = "Evasión", [31224] = "Capa de las Sombras", [1856] = "Esfumarse", [2983] = "Sprint", [57934] = "Secretos del oficio",
  [36554] = "Paso de las Sombras", [51713] = "Danza de las Sombras", [13750] = "Subidón de adrenalina", [51690] = "Aluvión letal",
  [14177] = "Sangre fría", [14185] = "Preparación",
}
KNOWN = {}
GetSpellInfo = function(x)
  if type(x) == "number" then local n = SPELLS[x]; if n then return n, "", "Interface\\Icons\\spell" .. x end return end
  for id, n in pairs(SPELLS) do if n == x and KNOWN[n] then return n, "", "Interface\\Icons\\spell" .. id end end
end
CDS = {}
GetSpellCooldown = function(n) local c = CDS[n]; if c then return c[1], c[2], 1 end return 0, 0, 1 end
IsUsableSpell = function() return 1, nil end
AURAS = { player = {}, target = {}, focus = {}, party1 = {} }
local function find(unit, name, filter)
  local harm = filter and filter:find("HARMFUL"); local mine = filter and filter:find("PLAYER")
  for _, a in ipairs(AURAS[unit] or {}) do
    if a.name == name and ((a.harm and true or false) == (harm and true or false)) and (not mine or a.caster == "player") then return a end
  end
end
UnitAura = function(unit, name, rank, filter)
  local a = find(unit, name, filter)
  if a then return a.name, "", a.icon or ("Interface\\Icons\\" .. a.name), a.count or 0, a.dtype, a.dur or 0, a.exp or 0, a.caster end
end
local function nth(unit, i, harm)
  local k = 0
  for _, a in ipairs(AURAS[unit] or {}) do if (a.harm and true or false) == harm then k = k + 1; if k == i then
    return a.name, "", a.icon or ("Interface\\Icons\\" .. a.name), a.count or 0, a.dtype, a.dur or 0, a.exp or 0, a.caster, nil, nil, a.id end end end
end
UnitBuff = function(u, i) return nth(u, i, false) end
UnitDebuff = function(u, i) if type(i) == "string" then return UnitAura(u, i, nil, "HARMFUL") end return nth(u, i, true) end
TOTEMS = {}
GetTotemInfo = function(s) local t = TOTEMS[s]; if t then return true, t[1], t[2], t[3], "Interface\\Icons\\totem" .. s end return false, "", 0, 0, "" end
WEAPON = { true, 1800000, 0, true, 1800000, 0 }
GetWeaponEnchantInfo = function() return unpack(WEAPON) end
GetInventoryItemLink = function(_, s) return "|Hitem:1|h[x]|h" end
OffhandHasWeapon = function() return OH end
GetItemCount = function() return ANKH or 3 end
GetCVar = function() return "0" end; GetCVarBool = function() return nil end
GetScreenWidth = function() return 1365 end; GetScreenHeight = function() return 768 end
TargetFrame = Make("Frame", "TargetFrame", UIParent); TargetFrame.w, TargetFrame.h = 232, 100; TargetFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 250, -4)
GetRealmName = function() return "X" end
GetTime = GetTime
GetItemSpell = function() return nil end
GetInventoryItemID = function() return nil end
GetInventoryItemCooldown = function() return 0, 0, 0 end
UnitThreatSituation = function() return nil end
UnitDetailedThreatSituation = function() return nil end
GetNumShapeshiftForms = function() return 0 end
GetShapeshiftForm = function() return 0 end
IsInInstance = function() return nil, "none" end
GetZoneText = function() return "" end
UnitInRaid = function() return nil end; UnitInParty = function() return nil end
EasyMenu = function(menu) LASTMENU = menu end
CloseDropDownMenus = function() end
GetCursorPosition = function() return CURX or 0, CURY or 0 end
IsMouseButtonDown = function() return MOUSEDOWN end
GameTooltip = GameTooltip or Make("Frame", "GameTooltip", UIParent)
ClearOverrideBindings = function() end; SetOverrideBindingClick = function() end

GetShapeshiftFormID = function() return FORMID end

UnitOnTaxi = function() return nil end
GetPetHappiness = function() return PETHAPPY or 3 end
AURAS.pet = {}

GetItemInfo = function(id) if id == 6265 then return "Fragmento de alma", "", 1, 1, 1, "", "", 32, "", "Interface\\Icons\\INV_Misc_Gem_Amethyst_02" end end
GetItemIcon = function() return "Interface\\Icons\\INV_Misc_Gem_Amethyst_02" end

UnitClassification = function(u) return (u == "target" and BOSS) and "worldboss" or "normal" end

-- (v1.60) buffs de abalorios y encantamientos
SPELLS[60229] = "Grandeza"; SPELLS[59626] = "Magia negra"
time = time or os.time
