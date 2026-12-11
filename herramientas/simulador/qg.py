# Prueba del registro de misiones propio (UI/QuestGuide.lua, v1.43.0).
# Imita la API del registro de 3.3.5 con unas misiones de ejemplo y dibuja
# las dos pestañas. Uso: python3 qg.py  (dibuja /tmp/qg*.png)
from run import *
L.execute('QuestLogFrame = Make("Frame", "QuestLogFrame", UIParent); QuestLogFrame:Hide(); HideUIPanel = function(f) f:Hide() end; UISpecialFrames = {}')
L.execute(src(R + "ForeverHUD/UI/QuestGuide.lua")); L.execute("local p = ForeverHUD.Print; ForeverHUD.Print = function(s, m) if tostring(m):find(\"ERROR\") then print(debug.traceback()) end return p(s, m) end")
L.execute('ForeverHUD:InitDB()')
exec(open('t1.py', encoding='utf-8').read().split('from run import *', 1)[1])
L.execute('''
QuestFont, QuestTitleFont = {}, {}
GameFontNormal, GameFontDisableSmall, NumberFontNormal = {}, {}, {}
ITEM_QUALITY_COLORS = { [1] = { r = 1, g = 1, b = 1 }, [2] = { r = .1, g = 1, b = .1 }, [3] = { r = 0, g = .44, b = .87 }, [5] = { r = 1, g = .5, b = 0 } }
GetItemInfo = function(id) if id == 49623 then return "Agonía de Sombras", "|Hitem:49623|h", 5 end end
GetItemIcon = function() return "Interface\\\\Icons\\\\x" end
IsModifiedClick = function() return false end
LOCALIZED_CLASS_NAMES_MALE = { ROGUE = "Pícaro", WARRIOR = "Guerrero", PALADIN = "Paladín", DEATHKNIGHT = "Caballero de la Muerte" }
GetCoinTextureString = function(m) return math.floor(m / 10000) .. " oro" end
LOG = {
  { "Ciudadela de la Corona de Hielo", header = true },
  { "Infusión profana", 80, "Banda", id = 24749, obj = { { "Profesor Putricidio: 0/1", false } }, desc = "El Filo de las Sombras necesita poder profano.", objt = "Impregná el Filo de las Sombras con poder profano y matá al profesor Putricidio." },
  { "Tundra Boreal", header = true },
  { "Recuperar la cantera", 72, nil, id = 11920, obj = { { "Cazatesoros de Berilo: 4/12", false }, { "Fragmento: 1/1", true } }, desc = "Texto de la descripción, que puede ser largo y ocupar varias líneas en la ventana.", objt = "Matá cazatesoros.", reward = { { "Botas de cuero", "x", 1, 3 } }, choice = { { "Espada", "x", 1, 2 }, { "Escudo", "x", 1, 2 } }, money = 37000 },
  { "En medio de la confusión", 72, nil, id = 11925, complete = 1, obj = {}, desc = "", objt = "Hablá con alguien." },
  { "Las Cumbres Tormentosas", header = true },
  { "Saqueando Jotunheim", 80, nil, daily = 1, id = 13046, obj = { { "Saqueo: 2/6", false } }, desc = "x", objt = "y" },
}
SEL = 0
GetNumQuestLogEntries = function() local n = 0 for _, e in ipairs(LOG) do if not e.header then n = n + 1 end end return #LOG, n end
GetQuestLogTitle = function(i) local e = LOG[i]; if not e then return end
  if e.header then return e[1], 0, nil, nil, 1, e.collapsed end
  return e[1], e[2], e[3], nil, nil, nil, e.complete, e.daily, e.id end
GetQuestLink = function(i) local e = LOG[i]; return e and e.id and ("|Hquest:" .. e.id .. ":80|h[x]|h") end
SelectQuestLogEntry = function(i) SEL = i end
GetQuestLogSelection = function() return SEL end
GetQuestLogQuestText = function() local e = LOG[SEL] or {}; return e.desc, e.objt end
GetNumQuestLeaderBoards = function(i) return #(LOG[i].obj or {}) end
GetQuestLogLeaderBoard = function(j, i) local o = LOG[i].obj[j]; return o[1], "monster", o[2] end
GetNumQuestLogChoices = function() return #(LOG[SEL].choice or {}) end
GetNumQuestLogRewards = function() return #(LOG[SEL].reward or {}) end
GetQuestLogRewardMoney = function() return LOG[SEL].money or 0 end
GetQuestLogChoiceInfo = function(k) return unpack(LOG[SEL].choice[k]) end
GetQuestLogRewardInfo = function(k) return unpack(LOG[SEL].reward[k]) end
GetQuestLogItemLink = function() return nil end
IsQuestWatched = function(i) return i == 2 end
GetQuestLogPushable = function() return true end
GetNumPartyMembers = function() return 0 end
ExpandQuestHeader = function(i) LOG[i].collapsed = nil end
CollapseQuestHeader = function(i) LOG[i].collapsed = true end
MAX_QUESTLOG_QUESTS = 25
''')
L.execute('''
WorldMapFrame:Hide()
SEL = 2
QuestLogFrame:Show()   -- la tecla L
print("ventana", ForeverHUDQuestLog:IsShown(), "registro Blizzard", QuestLogFrame:IsShown())
function FIND(t)
  for _, f in ipairs(ALL) do
    if f.kind == "FontString" and f:IsVisible() and type(f.text) == "string" and f.text:find(t, 1, true) then
      local p = f.parent
      while p and not (p.kind == "Button" and p.scripts.OnClick) do p = p.parent end
      if p and p:IsVisible() then return p end
    end
  end
  error("sin " .. t)
end
''')
draw('/tmp/qg0.png')
L.execute('FIND("Recuperar la cantera"):Click()')
draw('/tmp/qg1.png')
L.execute('FIND("Guía"):Click(); FIND("Legendarios"):Click(); FIND("Agonía de Sombras"):Click()')
draw('/tmp/qg2.png')
L.execute('FIND("Legendarios"):Click(); FIND("Misiones de clase"):Click(); FIND("Mansión Ravenholdt"):Click()')
draw('/tmp/qg3.png')
L.execute('''
FIND("Misiones de clase"):Click()
for _, k in ipairs({ "Cadenas largas", "Reputaciones", "Eventos", "Diarias", "Profesiones", "Accesos", "Monturas" }) do
  local t = os.clock(); FIND(k):Click(); print(k, os.clock() - t); FIND(k):Click()
end
FIND("Monturas"):Click(); FIND("Dracos"):Click()
''')
draw('/tmp/qg4.png')
L.execute('FIND("Monturas"):Click(); FIND("Mis misiones"):Click(); FIND("Infusión profana"):Click()')
draw('/tmp/qg5.png')
L.execute('FIND("Ver en la Guía"):Click()')
draw('/tmp/qg6.png')
L.execute('''
ForeverHUDQuestLogFind:SetText("cantera"); ForeverHUDQuestLogFind:Fire("OnTextChanged"); for i = 1, 3 do Tick(.2) end
''')
draw('/tmp/qg7.png')
L.execute('''
ForeverHUDQuestLogFind:SetText("sarathstra"); ForeverHUDQuestLogFind:Fire("OnTextChanged"); for i = 1, 3 do Tick(.2) end
FIND("Sarathstra"):Click()
''')
draw('/tmp/qg10.png')
L.execute('''
ForeverHUDQuestLogFind:SetText("brecha"); ForeverHUDQuestLogFind:Fire("OnTextChanged"); for i = 1, 3 do Tick(.2) end
FIND("Una vez más en la brecha"):Click(); print("resultados brecha ok")
''')
draw('/tmp/qg8.png')
L.execute('''
ForeverHUDQuestLogFind:SetText(""); ForeverHUDQuestLogFind:Fire("OnTextChanged"); for i = 1, 3 do Tick(.2) end
FIND("Misiones de clase"):Click()
local n = 0
for _, f in ipairs(ALL) do if f.kind == "FontString" and f:IsVisible() and type(f.text) == "string" and f.text:find("equipo y bandas") then n = n + 1 end end
print("grupos de equipo visibles", n)
FIND("Pícaro: equipo y bandas"):Click()
''')
draw('/tmp/qg9.png')
L.execute('''
QuestLogFrame:Hide(); SEL = 2; QuestLogFrame:Show()  -- L otra vez: cierra
print("ventana tras L", ForeverHUDQuestLog:IsShown())
print("NUEVOS"); local t = {} for k in pairs(NG) do t[#t+1]=k end table.sort(t) print(table.concat(t, " "))
print("FALTAN"); local t = {} for k in pairs(GL) do t[#t+1]=k end table.sort(t) print(table.concat(t, " "))
''')
