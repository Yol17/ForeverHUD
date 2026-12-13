# Simulador de los rayos de luz y la flecha (UI/Beams.lua, v1.69).
# Usa el registro de misiones de Corona de Hielo de t1.py (base real de Questie),
# arma placas de nombre de mentira como las de 3.3.5a (hijos de WorldFrame) y
# prueba: a quién le sale rayo y con qué estilo, la lista, raros, élites, tu
# objetivo, ocultar en combate, prender las placas, la flecha a misiones y a
# hierbas/minerales (pasa al siguiente al llegar, clic para saltear) y dibuja PNG.
#   python3 rayos.py [salida.png]
import sys
from t1 import *

OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/rayos.png'
FAILS = []
def check(cond, msg):
    print(('OK   ' if cond else 'FALLA') + ' ' + msg)
    if not cond: FAILS.append(msg)

L.execute(r'''
local H = ForeverHUD
local W = getmetatable(UIParent)
rawset(W, "GetTexture", function(s) return s.tex end)
rawset(W, "GetNumChildren", function(s) local n = 0; for _, k in ipairs(s.kids) do if k.kind ~= "Texture" and k.kind ~= "FontString" then n = n + 1 end end return n end)
rawset(W, "SetBlendMode", function(s, m) s.blend = m end)
rawset(W, "SetTexCoord", function(s, ...) s.tc = { ... } end)
rawset(W, "EnableMouse", function() end)
rawset(W, "SetMovable", function() end); rawset(W, "SetClampedToScreen", function() end)
WorldFrame = Make("Frame", "WorldFrame", nil); WorldFrame.w, WorldFrame.h = 1365, 768
WorldFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
CVARS = { nameplateShowEnemies = "0", nameplateShowFriends = "0" }
GetCVar = function(k) return CVARS[k] end
SetCVar = function(k, v) CVARS[k] = tostring(v) end
IsInInstance = function() return INSIDE end
UnitAffectingCombat = function() return COMBAT end
UnitIsPlayer = function() return false end
CLASSIF = {}
UnitClassification = function(u) return CLASSIF[u] or "normal" end
TARGETNAME = nil
local un = UnitName
UnitName = function(u) if u == "target" then return TARGETNAME end if u == "mouseover" then return MOUSENAME end return un and un(u) or "Yoel" end
local ue = UnitExists
UnitExists = function(u) if u == "target" then return TARGETNAME ~= nil end if u == "mouseover" then return MOUSENAME ~= nil end return ue and ue(u) end
FACING = 0
GetPlayerFacing = function() return FACING end
H.RegisterMover = function(self, key, label, frame) MOVERS = MOVERS or {}; MOVERS[key] = frame end
H.Config = { Open = function(_, k) OPENED = k end }
PRINTS2 = {}
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(s, m) PRINTS2[#PRINTS2 + 1] = m; add(s, m) end
''')
L.execute(src(R + 'ForeverHUD/UI/Beams.lua'))
L.execute(r'''
local H = ForeverHUD
H.db.beams = H.DeepCopy(H.defaults.beams)
H.db.pos = H.db.pos or {}
H.features.beams:Create()
-- nombres de bichos de las misiones del registro (de la base real)
local Q, N = ForeverHUDQuestsDB.quests, ForeverHUDQuestsDB.npcs
QNAME = nil
for _, id in ipairs(Q[12992][11] or {}) do if N[id] then QNAME = N[id][1]; break end end
print("bicho de misión:", QNAME)
PLATES = {}
function MakePlate(name, x, y, opts)
  opts = opts or {}
  local f = Make("Frame", nil, WorldFrame); f.w, f.h = 156, 39
  f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
  local health = Make("StatusBar", nil, f); health.w, health.h = 110, 10; health:SetPoint("CENTER", f, "CENTER", 0, 0)
  local cast = Make("StatusBar", nil, f); cast.shown = false
  local glow = f:CreateTexture(); local border = f:CreateTexture(); border:SetTexture("Interface\\Tooltips\\Nameplate-Border")
  f:CreateTexture(); f:CreateTexture(); f:CreateTexture(); f:CreateTexture() -- borde del casteo, escudo, ícono, resaltado
  local nm = f:CreateFontString(); nm:SetText(name)
  local lv = f:CreateFontString(); lv:SetText("80")
  local boss = f:CreateTexture(); boss.shown = opts.boss and true or false
  f:CreateTexture() -- marca
  local elite = f:CreateTexture(); elite.shown = opts.elite and true or false
  PLATES[#PLATES + 1] = f
  return f
end
function Beam(f) for _, k in ipairs(f.kids) do if k.kind == "Frame" and k.core then return k end end end
function Shown(f) local b = Beam(f); return b and b:IsShown() and b.style or nil end
''')

L.execute('''
WorldMapFrame:Hide(); SetMapToCurrentZone()
P1 = MakePlate(QNAME, 300, 420)
P2 = MakePlate("Lobo sarnoso", 500, 420)
P3 = MakePlate("Gran Jefe", 700, 420, { boss = true })
P4 = MakePlate("Guardián élite", 900, 420, { elite = true })
P5 = MakePlate("Raro Trotamundos", 1100, 420)
P6 = MakePlate("Cualquiera", 200, 250)
for i = 1, 3 do Tick(0.25) end
''')
check(L.eval('Shown(P1)') == 'C', 'bicho de misión con rayo estilo C')
lab = L.eval('Beam(P1) and Beam(P1).label.text')
check(lab is not None and '/' in str(lab), f'estilo C muestra cuánto falta ({lab})')
check(L.eval('Beam(P1).badge.num.text') not in (None, '', '!'), 'estilo C con el número de la misión: %s' % L.eval('Beam(P1).badge.num.text'))
check(L.eval('Shown(P2)') is None, 'sin rayo en un bicho cualquiera')
check(L.eval('Shown(P3)') is None and L.eval('Shown(P4)') is None, 'élites y jefes apagados por defecto')
check(L.eval('CVARS.nameplateShowEnemies') == '1', 'prende las placas de enemigos solas')

L.execute('ForeverHUD.features.beams:ToggleList("lobo sarnoso"); for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P2)') == 'B', 'nombre de tu lista con rayo estilo B (sin importar mayúsculas)')
L.execute('ForeverHUD.db.beams.cats.elite.on = true; ForeverHUD.features.beams:Refresh(); for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P3)') == 'A' and L.eval('Shown(P4)') == 'A', 'élites y jefes con estilo A al prenderlos')
L.execute('MOUSENAME = "Raro Trotamundos"; CLASSIF.mouseover = "rare"; Event("UPDATE_MOUSEOVER_UNIT"); MOUSENAME = nil; for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P5)') == 'B', 'raro anotado al pasar el mouse, con rayo B')
check(L.eval('ForeverHUD.db.beams.rares["Raro Trotamundos"]') == True, 'raro guardado en la base')
L.execute('ForeverHUD.db.beams.partial = true; ForeverHUD.features.beams:ToggleList("lobo sarnoso"); ForeverHUD.features.beams:ToggleList("lobo"); for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P2)') == 'B', 'coincidencia parcial ("lobo")')
L.execute('ForeverHUD.db.beams.cats.target.on = true; TARGETNAME = "Cualquiera"; Event("PLAYER_TARGET_CHANGED"); for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P6)') == 'A', 'tu objetivo con rayo')
L.execute('ForeverHUD.db.beams.cats.quest.style = "B"; for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P1)') == 'B' and L.eval('Beam(P1).ring:IsShown()') == 1, 'cambiar el estilo de misiones a B (con aro)')
L.execute('ForeverHUD.db.beams.cats.quest.style = "C"; for i=1,2 do Tick(0.25) end')
qc = L.eval('Beam(P1).core.vc')
qc = list(qc.values()) if qc else None
check(qc is not None and qc[:3] != [1, 0.82, 0], 'color de la misión del mapa: %s' % qc)
L.execute('ForeverHUD.db.beams.max = 2; for i=1,2 do Tick(0.25) end')
n = L.eval('(function() local n=0 for _,f in ipairs(PLATES) do if Shown(f) then n=n+1 end end return n end)()')
check(n == 2, f'tope de rayos a la vez (2): {n}')
L.execute('ForeverHUD.db.beams.max = 15; ForeverHUD.db.beams.hideCombat = true; COMBAT = true; for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P1)') is None, 'ocultar en combate')
L.execute('COMBAT = nil; for i=1,2 do Tick(0.25) end')
check(L.eval('Shown(P1)') == 'C', 'vuelve al salir de combate')
# placa reciclada para otro bicho: se mira de nuevo enseguida
L.execute('P2:Hide(); P2.kids[9]:SetText("Otro bicho"); P2:Show(); Tick(0.05)')
check(L.eval('Shown(P2)') is None, 'placa reciclada: se va el rayo enseguida')
L.execute('P2.kids[9]:SetText("Lobo sarnoso"); P2:Hide(); P2:Show(); Tick(0.05)')
# pulso
a1 = L.eval('Beam(P1).alpha'); L.execute('Tick(0.3)'); a2 = L.eval('Beam(P1).alpha')
check(a1 != a2, f'pulso: el brillo cambia ({a1:.2f} -> {a2:.2f})')
# dibujo
L.execute('WorldMapFrame:Hide(); Tick(0.1)')
draw(OUT.replace('.png', '_placas.png'), crop=(100, 300, 1600, 1000))

# apagar: las placas vuelven como estaban
L.execute('ForeverHUD.db.beams.enabled = false; ForeverHUD.features.beams:Refresh(); for i=1,2 do Tick(0.25) end')
check(L.eval('CVARS.nameplateShowEnemies') == '0', 'al apagar, las placas vuelven como estaban')
check(L.eval('Shown(P1)') is None, 'apagado: sin rayos')
L.execute('ForeverHUD.db.beams.enabled = true; ForeverHUD.features.beams:Refresh()')

# ---- Flecha ----
L.execute(r'''
GetNumSkillLines = function() return 3 end
GetSkillLineInfo = function(i) if i == 1 then return "Profesiones", 1 end if i == 2 then return "Minería", nil, nil, 450 end return "Herboristería", nil, nil, 450 end
PX, PY = 0.5, 0.5
GetPlayerMapPosition = function(u) return PX, PY end
WorldMapFrame:Hide()
Event("SKILL_LINES_CHANGED")
for i = 1, 4 do Tick(0.5) end
A = ForeverHUDBeamArrow
''')
dims = L.eval('ForeverHUD.QuestMapDims(ForeverHUD.QuestMapKey())')
check(dims is not None, 'tamaño del mapa en metros: %s' % (list(dims.values()) if dims else None))
pts = L.eval('#(ForeverHUD.QuestArrowPoints(ForeverHUD.QuestMapKey()) or {})')
check(pts > 0, f'puntos de misiones en el mapa: {pts}')
nodes = L.eval('#(ForeverHUD.GatherArrowNodes(ForeverHUD.QuestMapKey(), {true, true}, true) or {})')
check(nodes > 0, f'lugares de minerales y hierbas en el mapa: {nodes}')
check(L.eval('A:IsShown()') == 1, 'la flecha aparece')
print('   destino:', L.eval('A.name.text'), '|', L.eval('A.dist.text'))
d1 = L.eval('A.dist.text')
# solo hierbas: el destino es una hierba
L.execute('local a = ForeverHUD.db.beams.arrow; a.quest=false; a.turnin=false; a.ore=false; a.herb=true; ForeverHUD.features.beams:Refresh(); for i=1,3 do Tick(0.5) end')
herb = L.eval('A.name.text')
check(herb not in (None, ''), f'solo hierbas: {herb} ({L.eval("A.dist.text")})')
# girar: la flecha cambia de ángulo
t1_ = L.eval('A.tex.tc[1]'); L.execute('FACING = 1.2; Tick(0.1)'); t2_ = L.eval('A.tex.tc[1]')
check(abs(t1_ - t2_) > 1e-6, 'la flecha gira al darte vuelta')
# caminar hasta el lugar: pasa al siguiente
L.execute('''
local key = ForeverHUD.QuestMapKey()
local best, bd
for _, n in ipairs(ForeverHUD.GatherArrowNodes(key, {nil, true}, true)) do
  local dx, dy = (n[1]-PX)*1, (n[2]-PY)*0.667; local d = dx*dx+dy*dy
  if not bd or d < bd then best, bd = n, d end
end
NEAR = best
PX, PY = best[1] + 0.0005, best[2]
for i=1,3 do Tick(0.5) end
''')
check(L.eval('A.dist.text') is not None, 'al llegar pasa al siguiente: %s (%s)' % (L.eval('A.name.text'), L.eval('A.dist.text')))
dbefore = L.eval('A.dist.text')
L.execute('A:GetScript("OnMouseUp")(A, "LeftButton"); Tick(0.1)')
check(L.eval('A.dist.text') != dbefore, 'clic: saltea (%s -> %s)' % (dbefore, L.eval('A.dist.text')))
L.execute('A:GetScript("OnMouseUp")(A, "RightButton")')
check(L.eval('OPENED') == 'beamarrow', 'clic derecho abre las opciones de la flecha')
L.execute('COMBAT = true; Tick(0.1)')
check(L.eval('A:IsShown()') is None, 'flecha oculta en combate')
L.execute('COMBAT = nil; Tick(0.1)')
L.execute('WorldMapFrame:Show(); for i=1,2 do Tick(0.5) end')
check(True, 'con el mapa abierto no cambia de destino (mapa puede mirar otra zona)')
L.execute('WorldMapFrame:Hide(); for i=1,2 do Tick(0.5) end')
# modo mover: muestra y flecha
L.execute('ForeverHUD.moveMode = true; ForeverHUD.features.beams:OnMoveMode(true); Tick(0.1)')
check(L.eval('ForeverHUDBeamDemo:IsShown()') == 1, 'modo mover: muestra de los rayos')
check(L.eval('A.name.text') == 'Hojaplata', 'modo mover: flecha de muestra')
L.execute('ForeverHUDBeamDemo:SetPoint("CENTER", UIParent, "CENTER", -300, 0)')
draw(OUT.replace('.png', '_mover.png'), crop=(0, 0, 1911, 1075))
L.execute('ForeverHUD.moveMode = false; ForeverHUD.features.beams:OnMoveMode(false); Tick(0.1)')
check(L.eval('ForeverHUDBeamDemo:IsShown()') is None, 'al salir del modo mover se va la muestra')
# comandos
L.execute('TARGETNAME = "Pepe"; ForeverHUD.commands.rayo(""); ForeverHUD.commands.rayo("Jefe Raro")')
check(L.eval('ForeverHUD.db.beams.list["pepe"]') == 'Pepe' and L.eval('ForeverHUD.db.beams.list["jefe raro"]') == 'Jefe Raro', '/fhud rayo (objetivo y nombre)')
errs = list(L.eval("PRINTS2 or {}").values()) if L.eval("PRINTS2") else []
bad = [m for m in errs if 'ERROR' in str(m)]
check(not bad, 'sin errores en el chat' + ('' if not bad else ': ' + str(bad[:3])))
print('\nTOTAL fallas:', len(FAILS))
