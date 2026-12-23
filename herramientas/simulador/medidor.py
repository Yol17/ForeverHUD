# Simulador del medidor estilo Details (Combat\Meter.lua + Combat\MeterUI.lua).
# Arma un grupo de 5 de mentira (picaro, maga con elemental, cazador con lobo,
# guerrero y sacerdote), juega una pelea con jefe (escudo, interrupcion,
# disipacion, auras, fuego amigo, una muerte y el jefe muerto) y revisa los
# numeros, el registro de muerte, los menus, el chat y el paso de datos viejos.
# Dibuja las ventanas y el detalle en PNG.
#   python3 medidor.py [carpeta_salida]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, 'auras.py'), encoding='utf-8').read().split('\ndef new_world(')[0]
_src2 = open(os.path.join(_here, 'auras.py'), encoding='utf-8').read()
_draw = 'def draw(' + _src2.split('\ndef draw(')[1].split('\ndef ev(')[0]
_argv = sys.argv; sys.argv = [_argv[0], '/tmp/_med_tmp']
os.chdir(_here)
exec(_src)
exec(_draw)
sys.argv = _argv
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/medidor'
os.makedirs(OUT, exist_ok=True)

L = l.LuaRuntime(unpack_returned_tuples=True)
g = L.globals()
g.MEASURE = lambda t, s, w, sp: (float(max(font(s * 4).getlength(q) for q in clean(t).split('\n')) / 4 * 1.04), float(s * 1.1 * (clean(t).count('\n') + 1)))
L.execute('local m=MEASURE; MEASURE=function(...) local a,b=m(...); if type(a)=="userdata" then return a[0],a[1] end return a,b end')
L.execute(src('stub.lua')); L.execute(src('world.lua')); L.execute(src('auras_stub.lua'))
L.execute('CLASS = "ROGUE"')
# Grupo de mentira
L.execute(r'''
GROUP = {
  player = { g = "0x0000000000000001", n = "Yoel", c = "ROGUE" },
  party1 = { g = "0x0000000000000002", n = "Frostia", c = "MAGE" },
  party2 = { g = "0x0000000000000003", n = "Kael", c = "HUNTER" },
  party3 = { g = "0x0000000000000004", n = "Thorgar", c = "WARRIOR" },
  party4 = { g = "0x0000000000000005", n = "Sana", c = "PRIEST" },
  partypet2 = { g = "0xF140000000000099", n = "Lobo", c = "HUNTER" },
}
COMBAT = false
HP = { party3 = 100 }
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return 4 end
UnitGUID = function(u) return GROUP[u] and GROUP[u].g end
UnitName = function(u) return GROUP[u] and GROUP[u].n or "?" end
UnitClass = function(u) local x = GROUP[u]; return x and x.c, x and x.c end
UnitExists = function(u) return GROUP[u] ~= nil end
UnitAffectingCombat = function(u) return COMBAT and GROUP[u] ~= nil end
UnitHealth = function(u) return HP[u] or 100 end
UnitHealthMax = function() return 100 end
UnitIsFeignDeath = function() return false end
UnitBuff = function(u, i) if u == "player" and i == 1 then return "Hacer picadillo", nil, nil, nil, nil, nil, nil, nil, nil, nil, 6774 end end
GetSpellInfo = function(id) return SPELLN[id] or ("Hechizo" .. tostring(id)), "", "Interface\\Icons\\Spell" .. tostring(id) end
SPELLN = { [17] = "Palabra de poder: escudo", [26669] = "Evasión", [871] = "Muro de escudo", [12975] = "Último recurso",
  [6603] = "Ataque", [48638] = "Golpe siniestro", [1766] = "Patada" }
SENT = {}
SendChatMessage = function(m, c) SENT[#SENT + 1] = c .. ": " .. m end
IsShiftKeyDown = function() return false end
GetPlayerInfoByGUID = function() return "Pícaro", "ROGUE" end
ForeverHUDDungeons = { data = { prueba = { bosses = { { npc = 12006, name = "Garr" } } } } }
-- Datos viejos (v1.7 a v1.69) para probar el paso al medidor nuevo
ForeverHUDDB = { dbVersion = 2, meter = { enabled = true, rows = 11, width = 400, scale = 1.1, shown = true, segment = "cur" },
  pos = { meter = { "CENTER", "CENTER", 10, 20 } } }
ForeverHUDMeterDB = { cur = { dmg = 5 }, total = { dmg = 9 } }
''')
for f in ['Core.lua', 'Config.lua', 'UI/Screen.lua', 'Combat/Meter.lua', 'Combat/MeterUI.lua']:
    L.execute(src(R + 'ForeverHUD/' + f))
L.execute('Event("ADDON_LOADED", "ForeverHUD"); Event("PLAYER_LOGIN"); Event("PLAYER_ENTERING_WORLD"); for i=1,3 do Tick(0.1) end')

def lua(s): return L.execute(s)
problems = []
def check(cond, msg):
    print(('OK   ' if cond else 'MAL  ') + msg)
    if not cond: problems.append(msg)

# Paso de datos viejos
w1 = L.eval('ForeverHUD.db.meter.windows[1]')
check(w1.rows == 11 and abs(w1.scale - 1.1) < 1e-6 and w1.shown, 'opciones viejas pasan a la ventana 1 (filas 11, escala 1.1)')
check(L.eval('ForeverHUD.db.meter.rows == nil and ForeverHUD.db.pos.meter1 ~= nil and ForeverHUD.db.pos.meter == nil'), 'posición vieja pasa a meter1')
check(L.eval('ForeverHUDMeterDB.v == 2 and ForeverHUDMeterDB.cur == nil'), 'datos viejos del medidor se descartan (formato nuevo)')

lua(r'''
P, MAGE, HUNT, WAR, PRI, WOLF = "0x0000000000000001", "0x0000000000000002", "0x0000000000000003", "0x0000000000000004", "0x0000000000000005", "0xF140000000000099"
ELEM = "0xF130000000000077"
BOSS, ADD = "0xF130002EE6000123", "0xF1300011110000AA"
SELF, PTY, PETF, ENEMY, GUARD = 0x511, 0x512, 0x1112, 0xa48, 0x2112
function CL(ev, sg, sn, sf, dg, dn, df, ...) Event("COMBAT_LOG_EVENT_UNFILTERED", 0, ev, sg, sn, sf, dg, dn, df, ...) end
function T(dt) Tick(dt) end
''')
# Pelea
lua(r'''
COMBAT = true
Event("PLAYER_REGEN_DISABLED")
CL("SPELL_AURA_APPLIED", P, "Yoel", SELF, BOSS, "Garr", ENEMY, 48672, "Ruptura", 1, "DEBUFF")
CL("SPELL_SUMMON", MAGE, "Frostia", PTY, ELEM, "Elemental de agua", GUARD, 31687, "Invocar elemental de agua", 16)
for i = 1, 10 do
  CL("SWING_DAMAGE", P, "Yoel", SELF, BOSS, "Garr", ENEMY, 1000, 0, 1, 0, 0, 0, i % 3 == 0)
  CL("SPELL_DAMAGE", P, "Yoel", SELF, BOSS, "Garr", ENEMY, 48638, "Golpe siniestro", 1, 2000, 0, 1, 0, 0, 0, i % 2 == 0)
  CL("SPELL_DAMAGE", MAGE, "Frostia", PTY, BOSS, "Garr", ENEMY, 42842, "Descarga de Escarcha", 16, 2500, 0, 16, 0, 0, 0, false)
  CL("SPELL_DAMAGE", ELEM, "Elemental de agua", GUARD, BOSS, "Garr", ENEMY, 31707, "Descarga de agua", 16, 500, 0, 16, 0, 0, 0, false)
  CL("RANGE_DAMAGE", HUNT, "Kael", PTY, BOSS, "Garr", ENEMY, 75, "Disparo automático", 1, 1200, 0, 1, 0, 0, 0, false)
  CL("SWING_DAMAGE", WOLF, "Lobo", PETF, BOSS, "Garr", ENEMY, 400, 0, 1, 0, 0, 0, false)
  CL("SWING_DAMAGE", WAR, "Thorgar", PTY, ADD, "Esbirro", ENEMY, 800, 0, 1, 0, 0, 0, false)
  CL("SPELL_HEAL", PRI, "Sana", PTY, WAR, "Thorgar", PTY, 48071, "Sanación relámpago", 2, 3000, 500, 0, i == 5)
  T(1)
end
CL("SWING_MISSED", P, "Yoel", SELF, BOSS, "Garr", ENEMY, "DODGE")
CL("SPELL_AURA_APPLIED", PRI, "Sana", PTY, WAR, "Thorgar", PTY, 48066, "Palabra de poder: escudo", 2, "BUFF")
CL("SWING_DAMAGE", BOSS, "Garr", ENEMY, WAR, "Thorgar", PTY, 4000, 0, 1, 0, 0, 2000, false)
CL("SPELL_MISSED", BOSS, "Garr", ENEMY, WAR, "Thorgar", PTY, 19492, "Antimagia", 32, "ABSORB", 1500)
CL("SPELL_INTERRUPT", P, "Yoel", SELF, BOSS, "Garr", ENEMY, 1766, "Patada", 1, 19492, "Antimagia", 32)
CL("SPELL_DISPEL", PRI, "Sana", PTY, MAGE, "Frostia", PTY, 988, "Disipar magia", 2, 20475, "Bomba viviente", 4, "DEBUFF")
CL("SPELL_DAMAGE", MAGE, "Frostia", PTY, HUNT, "Kael", PTY, 42921, "Explosión Arcana", 64, 700, 0, 64, 0, 0, 0, false)
CL("SPELL_CAST_SUCCESS", P, "Yoel", SELF, P, "Yoel", SELF, 26669, "Evasión", 1)
CL("SPELL_AURA_BROKEN_SPELL", HUNT, "Kael", PTY, ADD, "Esbirro", ENEMY, 2094, "Ceguera", 1, 75, "Disparo automático", 1, "DEBUFF")
T(1)
HP.party3 = 60; CL("SWING_DAMAGE", BOSS, "Garr", ENEMY, WAR, "Thorgar", PTY, 6000, 0, 1, 0, 0, 0, false); T(1)
HP.party3 = 20; CL("SPELL_DAMAGE", BOSS, "Garr", ENEMY, WAR, "Thorgar", PTY, 19492, "Antimagia", 32, 9000, 0, 32, 0, 0, 0, true); T(1)
HP.party3 = 0; CL("SWING_DAMAGE", BOSS, "Garr", ENEMY, WAR, "Thorgar", PTY, 7000, 3000, 1, 0, 0, 0, false)
CL("UNIT_DIED", "", nil, 0, WAR, "Thorgar", PTY)
T(1)
CL("SPELL_RESURRECT", PRI, "Sana", PTY, WAR, "Thorgar", PTY, 48171, "Resurrección", 2)
CL("UNIT_DIED", "", nil, 0, BOSS, "Garr", ENEMY)
T(1)
COMBAT = false
for i = 1, 8 do T(0.3) end
''')
M = 'ForeverHUD.Meter'
check(L.eval(M + ':Live() == nil'), 'la pelea termina al salir todos de combate')
seg = L.eval(M + ':Seg()')
check(seg.boss == 'Garr' and seg.killed, 'la pelea queda como jefe Garr, muerto (por número de NPC)')
A = lambda gid: seg.actors[gid]
me, mage, hunt, war, pri = A('0x0000000000000001'), A('0x0000000000000002'), A('0x0000000000000003'), A('0x0000000000000004'), A('0x0000000000000005')
check(me.dmg == 30000, 'tu daño: 10x1000 + 10x2000 = 30000 (es %s)' % me.dmg)
check(mage.dmg == 30000 and mage.ff == 700, 'maga: 25000 + elemental 5000 = 30000 y 700 de fuego amigo (es %s, ff %s)' % (mage.dmg, mage.ff))
check(hunt.dmg == 16000 and hunt.petDmg == 4000, 'cazador con lobo: 12000 + 4000 (es %s)' % hunt.dmg)
check(pri.heal == 25000 + 3500 - 3500 + 0 and pri.over == 5000, 'sacerdote: 10x(3000-500) = 25000 curado, 5000 de sobrecuración (es %s / %s)' % (pri.heal, pri.over))
check(pri.absorb == 3500, 'escudo estimado: 2000 absorbido + 1500 absorbido entero = 3500 (es %s)' % pri.absorb)
check(war.taken == 4000 + 6000 + 9000 + 7000, 'daño recibido del guerrero: 26000 (es %s)' % war.taken)
check(war.healTaken == 25000, 'curación recibida del guerrero: 25000 (es %s)' % war.healTaken)
check(me.int == 1 and pri.disp == 1 and hunt.cc == 1 and pri.rez == 1 and me['def'] == 1, 'interrupción, disipación, CC roto, resurrección y defensivo')
check(war.deaths == 1 and len(list(seg.deaths.values())) == 1, 'una muerte registrada')
d = seg.deaths[1]
evs = list(d.ev.values())
check(len(evs) >= 4 and evs[-1].k == 'd' and evs[-1].hp == 0, 'registro de muerte con los últimos golpes y el %% de vida (%d eventos)' % len(evs))
check('Muro de escudo' in list(d.unused.values()), 'defensivos sin usar del guerrero: ' + ', '.join(d.unused.values()))
check(d.killer and 'Garr' in d.killer, 'quién lo mató: %s' % d.killer)
au = me.auras
check(au and au['Ruptura'] and au['Ruptura'].kind == 'DEBUFF' and au['Ruptura'].up > 10, 'tiempo activo de Ruptura en el jefe (%.1f s)' % (au['Ruptura'].up if au and au['Ruptura'] else -1))
check(au and au['Hacer picadillo'] and au['Hacer picadillo'].up > 10, 'buff que ya tenías al empezar (Hacer picadillo) cuenta')
check(seg.enemies['Garr'].amt == 30000 + 30000 + 16000, 'enemigo Garr recibió 76000 del grupo')
tot = L.eval(M + ':Seg(0)')
check(tot.actors['0x0000000000000001'].dmg == 30000 and tot.dur > 10, 'el total suma la pelea')

# Pelea vacía no pisa la anterior; tic suelto fuera de combate va a la última
lua('COMBAT = true; Event("PLAYER_REGEN_DISABLED"); T(1); COMBAT = false; for i=1,6 do T(0.3) end')
check(L.eval(M + ':Seg().boss') == 'Garr', 'una pelea sin nada no pisa la anterior')
lua('CL("SPELL_PERIODIC_DAMAGE", P, "Yoel", SELF, BOSS, "Garr", ENEMY, 48672, "Ruptura", 1, 300, 0, 1, 0, 0, 0, false)')
check(L.eval(M + ':Seg().actors[P].dmg') == 30300, 'un tic suelto fuera de combate suma a la última pelea')

# Segunda pelea (trash) y vistas
lua(r'''
COMBAT = true; Event("PLAYER_REGEN_DISABLED")
CL("SPELL_DAMAGE", P, "Yoel", SELF, ADD, "Esbirro", ENEMY, 48638, "Golpe siniestro", 1, 5000, 0, 1, 0, 0, 0, false)
T(2); COMBAT = false; for i=1,6 do T(0.3) end
''')
check(L.eval(M + ':SegName(' + M + ':Seg())') == 'Esbirro' and len(L.eval(M + ':Data().segs')) == 2, 'pelea de trash con el nombre del enemigo; 2 peleas guardadas')

# Ventanas: 4 vistas, menus, detalle, chat
lua(r'''
local db = ForeverHUD.db.meter
db.windows[1].width = 300
db.windows[1].rows = 8
db.windows[1].segId = ForeverHUD.Meter:Data().segs[2].id
db.windows[2] = { view = "heal", shown = true, rows = 6, width = 300, scale = 1, segId = ForeverHUD.Meter:Data().segs[2].id }
db.windows[3] = { view = "deaths", shown = true, rows = 4, width = 300, scale = 1, segId = ForeverHUD.Meter:Data().segs[2].id }
db.windows[4] = { view = "int", shown = true, rows = 4, width = 300, scale = 1, segId = 0 }
ForeverHUD.db.pos.meter1 = { "TOPLEFT", "TOPLEFT", 360, -330 }
ForeverHUD.db.pos.meter2 = { "TOPLEFT", "TOPLEFT", 680, -330 }
ForeverHUD.db.pos.meter3 = { "TOPLEFT", "TOPLEFT", 360, -520 }
ForeverHUD.db.pos.meter4 = { "TOPLEFT", "TOPLEFT", 680, -520 }
ForeverHUD:ApplyAll()
ForeverHUD.features.meter:DrawAll()
''')
F = 'ForeverHUD.features.meter'
for vk in [v.key for v in L.eval(F + '.VIEWS').values()]:
    ok = L.eval('function(k) local s = ForeverHUD.Meter:Data().segs[2]; local r, t = ForeverHUD.features.meter.Rows(ForeverHUD.features.meter.VIEWS[1].key and (function() for _, v in ipairs(ForeverHUD.features.meter.VIEWS) do if v.key == k then return v end end end)(), s); return #r end')(vk)
    print('     vista %-10s filas %d' % (vk, ok))
draw(L, g, OUT + '/ventanas.png', box=(340, 300, 1000, 660))
print('     PNG', OUT + '/ventanas.png')
check(L.eval('#ForeverHUD.features.meter.Rows(ForeverHUD.features.meter.VIEWS[1], ForeverHUD.Meter:Data().segs[2])') == 4, 'Daño hecho: 4 jugadores con daño')

# Menu de vistas y de peleas (clic en los botones del titulo)
lua('local w = ForeverHUD.Meter; for _, f in ipairs(ALL) do end')
lua(r'''
POPS = 0
local mover = ForeverHUD.movers["meter1"]
local fr = mover.frame
for _, c in ipairs({ fr:GetChildren() }) do
  if c.text and c.text:GetText() == "Daño hecho" then c:Click("LeftButton"); VIEWBTN = c end
end
''')
draw(L, g, OUT + '/menu_vistas.png', box=(340, 300, 1000, 660))
print('     PNG', OUT + '/menu_vistas.png')

# Detalle del picaro (habilidades y grafico) y registro de muerte
lua(r'''
local Fm = ForeverHUD.features.meter
-- cerrar el menu
for _, f in ipairs(ALL) do if f.GetFrameStrata and f:GetFrameStrata() == "DIALOG" and f:IsShown() and f.Click then f:Click("LeftButton") end end
ForeverHUD.db.pos.meterDetail = { "TOPLEFT", "TOPLEFT", 360, -40 }
local w1 = { cfg = ForeverHUD.db.meter.windows[1] }
Fm:OpenDetail(w1, { id = P, name = "Yoel" })
''')
draw(L, g, OUT + '/detalle_habilidades.png', box=(340, 20, 820, 380))
lua(r'''
local Fm = ForeverHUD.features.meter
for _, f in ipairs(ALL) do if f.text and f.text.GetText and f.text:GetText() == "Gráfico" and f:IsShown() then f:Click("LeftButton") end end
''')
draw(L, g, OUT + '/detalle_grafico.png', box=(340, 20, 820, 380))
lua(r'''
local Fm = ForeverHUD.features.meter
Fm:OpenDetail({ cfg = ForeverHUD.db.meter.windows[3] }, { id = 1, name = "Thorgar" })
''')
draw(L, g, OUT + '/detalle_muerte.png', box=(340, 20, 820, 380))
print('     PNG detalle_habilidades, detalle_grafico, detalle_muerte')

# Chat
lua('SENT = {}; GetNumPartyMembers = function() return 4 end; ForeverHUD.features.meter:Report()')
sent = list(L.eval('SENT').values())
for s in sent: print('     ' + s)
check(len(sent) >= 2 and sent[0].startswith('PARTY: ForeverHUD - Daño hecho') and '|' not in ''.join(sent), 'resumen al chat de grupo sin códigos de color')
lua('SENT = {}; ForeverHUD.features.meter:ReportDetail()')
sent = list(L.eval('SENT').values())
check(len(sent) >= 2 and 'Thorgar' in sent[0], 'resumen del registro de muerte al chat')

# Reiniciar, ocultar, comando y modo mover
lua('ForeverHUD.features.meter:Toggle()')
check(not L.eval('ForeverHUD.db.meter.windows[1].shown'), 'Shift+clic del minimapa (Toggle) oculta la ventana 1')
lua('ForeverHUD.features.meter:Toggle(); SlashCmdList.FOREVERHUD("reset meter")')
check(len(L.eval(M + ':Data().segs')) == 0 and L.eval(M + ':Seg(0)').total, '/fhud reset meter borra todas las peleas')
lua('ForeverHUD:SetMoveMode(true)')
q = L.eval('ForeverHUD.movers["meter2"].quick()')
check(len(list(q.values())) == 4, 'modo mover: la ventana 2 trae sus opciones rápidas')
lua('ForeverHUD:SetMoveMode(false)')
chat = [m for m in L.eval('CHATLOG and CHATLOG or {}').values()] if L.eval('CHATLOG') else []
errs = L.eval('ForeverHUD.Meter.errShown') or L.eval('ForeverHUD.features.meter.errShown')
check(not errs, 'sin errores del medidor en el chat')
print('\nTOTAL problemas:', len(problems))
