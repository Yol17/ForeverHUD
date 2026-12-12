# Simulador del rastreador de auras (HUD\Auras.lua + HUD\Clases.lua) y del HUD.
# Corre los archivos reales con un WoW de mentira, prueba las tres ramas del
# chaman y el picaro, las paginas de opciones, y dibuja PNG.
#   python3 auras.py [carpeta_salida]
import lupa.lua51 as l, re, sys, os, hashlib
from PIL import Image, ImageDraw, ImageFont
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')) + '/'
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/auras'
os.makedirs(OUT, exist_ok=True)
FONTS = ['/root/.fonts/marcellus-latin-400-normal.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']
FONT = next(f for f in FONTS if os.path.exists(f))
_f = {}
def font(s):
    s = max(6, round(s))
    if s not in _f: _f[s] = ImageFont.truetype(FONT, s)
    return _f[s]
def clean(t): return re.sub(r'\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t', '', str(t)).replace('|n', '\n')
src = lambda p: open(p, encoding='utf-8').read()

def new_world(cls):
    L = l.LuaRuntime(unpack_returned_tuples=True)
    g = L.globals()
    g.MEASURE = lambda t, s, w, sp: (float(max(font(s * 4).getlength(q) for q in clean(t).split('\n')) / 4 * 1.04), float(s * 1.1 * (clean(t).count('\n') + 1)))
    L.execute('local m=MEASURE; MEASURE=function(...) local a,b=m(...); if type(a)=="userdata" then return a[0],a[1] end return a,b end')
    L.execute(src('stub.lua')); L.execute(src('world.lua'))
    L.execute(src('auras_stub.lua'))
    L.execute('CLASS = "%s"' % cls)
    L.execute('GL={} NG={} setmetatable(_G,{__index=function(_,k) GL[k]=true end,__newindex=function(t,k,v) NG[k]=true rawset(t,k,v) end})')
    for f in ['Core.lua', 'Config.lua', 'HUD/Rogue.lua', 'HUD/Clases.lua', 'HUD/Auras.lua', 'Combat/Alerts.lua', 'UI/Screen.lua', 'UI/RaidFrames.lua']:
        L.execute(src(R + 'ForeverHUD/' + f))
    L.execute('Event("ADDON_LOADED", "ForeverHUD"); Event("PLAYER_LOGIN"); Event("PLAYER_ENTERING_WORLD"); for i=1,5 do Tick(0.1) end')
    return L, g


def draw(L, g, path, box=(330, 300, 1040, 760), S=1.6):
    L.execute('''VIS={} ; for _,f in ipairs(ALL) do if f:IsVisible() and f~=UIParent then local a,b,c,d=f:Rect(); if a then
       local al,p=1,f; while p do al=al*(p.alpha or 1); p=p.parent end
       VIS[#VIS+1]={f=f,a=a,b=b,c=c,d=d,al=al,es=f:GetEffectiveScale()} end end end''')
    it = list(g.VIS.values())
    order = {'BACKGROUND': 0, 'BORDER': 1, 'ARTWORK': 2, 'OVERLAY': 3, 'HIGHLIGHT': 9}
    it.sort(key=lambda v: (v.f.level, -1 if v.f.kind not in ('Texture', 'FontString') else order.get(v.f.layer, 2), v.f.seq))
    W_, H_ = int(1365 * S), int(768 * S)
    img = Image.new('RGB', (W_, H_), (64, 74, 60))
    d = ImageDraw.Draw(img, 'RGBA')
    for v in it:
        f = v.f; x0, y0, x1, y1 = [q * S for q in (v.a, v.b, v.c, v.d)]
        if x1 < x0 or y1 < y0: continue
        a = int(255 * max(0, min(1, v.al)))
        if f.kind == 'Frame' and f.bd:
            bc = f.bdc and [f.bdc[i] for i in (1, 2, 3, 4)] or [.04, .04, .06, .8]
            bb = f.bbc and [f.bbc[i] for i in (1, 2, 3, 4)] or [.95, .78, .3, 1]
            d.rectangle([x0, y0, x1, y1], fill=tuple(int(255 * q) for q in bc[:3]) + (int(a * bc[3]),),
                        outline=tuple(int(255 * q) for q in bb[:3]) + (int(a * bb[3]),), width=2)
        if f.kind == 'StatusBar' and f.mx:
            frac = 0 if not f.val else max(0, min(1, (f.val - (f.mn or 0)) / ((f.mx - (f.mn or 0)) or 1)))
            c = f.sbc and [f.sbc[i] for i in (1, 2, 3)] or [1, 1, 1]
            d.rectangle([x0, y0, x1, y1], fill=tuple(int(255 * q * .25) for q in c) + (a,))
            d.rectangle([x0, y0, x0 + (x1 - x0) * frac, y1], fill=tuple(int(255 * q) for q in c) + (a,))
        if f.isBtn: d.rounded_rectangle([x0, y0, x1, y1], 3, fill=(120, 20, 14, 255 if not f.disabled else 110), outline=(200, 160, 80))
        if f.isEdit: d.rounded_rectangle([x0, y0, x1, y1], 6, fill=(8, 8, 6, 255), outline=(110, 95, 70))
        if f.isDD: d.rectangle([x0 + 16, y0 + 4, x1 - 16, y1 - 6], fill=(10, 9, 7, 255), outline=(110, 95, 70))
        if f.kind == 'CheckButton':
            d.rectangle([x0 + 4, y0 + 4, x1 - 4, y1 - 4], fill=(10, 10, 10, a), outline=(200, 170, 90, a))
            if f.checked: d.line([x0 + 7, (y0 + y1) / 2, (x0 + x1) / 2, y1 - 7, x1 - 6, y0 + 6], fill=(240, 200, 40, a), width=3)
        if f.kind == 'Texture' and f.layer != 'HIGHLIGHT':
            t = f.tex or ''
            vc = f.vc and [f.vc[i] for i in (1, 2, 3, 4)] or [1, 1, 1, 1]
            if f.rgb: d.rectangle([x0, y0, x1, y1], fill=tuple(int(255 * f.rgb[i]) for i in (1, 2, 3)) + (int(a * f.rgb[4]),))
            elif 'Icons' in t:
                h = hashlib.md5(t.encode()).digest(); c = [60 + h[0] % 170, 60 + h[1] % 170, 60 + h[2] % 170]
                if f.desat: m = sum(c) // 3; c = [m, m, m]
                c = tuple(int(c[i] * vc[i]) for i in range(3))
                d.rectangle([x0, y0, x1, y1], fill=c + (a,))
            elif 'ActionButton-Border' in t:
                cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; r = (x1 - x0) * 0.30
                d.rectangle([cx - r, cy - r, cx + r, cy + r], outline=tuple(int(255 * q) for q in vc[:3]) + (int(a * vc[3]),), width=3)
            elif 'UI-StatusBar' in t and f.parent and f.parent.kind != 'StatusBar':
                d.rectangle([x0, y0, x1, y1], fill=tuple(int(255 * q) for q in vc[:3]) + (a,))
            elif 'WHITE8' in t and f.vc: d.rectangle([x0, y0, x1, y1], fill=tuple(int(255 * q) for q in vc[:3]) + (int(a * vc[3]),))
        elif f.kind == 'FontString' and f.text not in (None, ''):
            col = tuple(int(255 * f.col[i]) for i in (1, 2, 3)) + (a,)
            sz = (f.size or 12) * v.es * S
            txt = clean(f.text)
            if f.w and f.w > 0:
                lines = []
                for para in txt.split('\n'):
                    cur = ''
                    for w_ in para.split(' '):
                        n = (cur + ' ' + w_) if cur else w_
                        if font(sz).getlength(n) > f.w * S * v.es and cur: lines.append(cur); cur = w_
                        else: cur = n
                    lines.append(cur)
                txt = '\n'.join(lines)
            d.multiline_text((x0, y0 - sz * 0.1), txt, font=font(sz), fill=col, stroke_width=1 if f.outline else 0, stroke_fill=(0, 0, 0))
    img.crop([int(q * S) for q in box]).save(path)
    return path

def ev(L, *a): L.execute('Event(%s)' % ','.join(repr(x) if isinstance(x, str) else str(x) for x in a))
def tick(L, n=3): L.execute('for i=1,%d do Tick(0.11) end' % n)
def report(L, g, name):
    gl = sorted(k for k in L.eval('GL').keys())
    ng = sorted(k for k in L.eval('NG').keys() if not str(k).startswith('ForeverHUDCfgW'))
    miss = sorted(L.eval('MISSING or {}').keys()) if L.eval('MISSING') else []
    # los marcos de Blizzard del modo mover no existen en este simulador (UI/Screen.lua los busca)
    errs = [p for p in L.eval('PRINTS').values() if 'ERROR' in str(p) and not ('en screen' in str(p) and 'GetLeft' in str(p))]
    print(f'[{name}] globales leídos que no existen:', gl)
    print(f'[{name}] globales nuevos:', ng)
    print(f'[{name}] métodos que faltan en el simulador:', miss)
    print(f'[{name}] errores en el chat:', errs)
    return errs

KNOWN_SHAMAN = ['Choque de llamas', 'Escudo de relámpagos', 'Arma vorágine', 'Golpe de tormenta', 'Ira chamanística', 'Escudo de tierra',
    'Mareas vivas', 'Escudo de agua', 'Corte de viento', 'Ráfaga de lava', 'Cadena de relámpagos', 'Tormenta de truenos', 'Latigazo de lava',
    'Choque de tierra', 'Espíritu feral', 'Presteza de la naturaleza', 'Tótem Marea de maná', 'Heroísmo', 'Reencarnación',
    'Arma Lengua de Fuego', 'Arma Viento Furioso', 'Arma Vida terrestre', 'Maestría elemental', 'Tótem elemental de fuego']

SETUP = {
 1: '''local now = GetTime()
    table.insert(AURAS.player, { name = "Escudo de relámpagos", count = 3, dur = 600, exp = now + 500, caster = "player" })
    table.insert(AURAS.player, { name = "Concentración elemental", count = 2, dur = 15, exp = now + 12, caster = "player" })
    table.insert(AURAS.target, { name = "Choque de llamas", harm = true, dur = 18, exp = now + 2.4, caster = "player" })
    CDS["Cadena de relámpagos"] = { now - 3, 6 }; CDS["Maestría elemental"] = { now - 80, 180 }
    WEAPON = { true, 1500000, 0, nil, 0, 0 }''',
 2: '''local now = GetTime()
    table.insert(AURAS.player, { name = "Arma vorágine", count = 5, dur = 30, exp = now + 20, caster = "player" })
    table.insert(AURAS.player, { name = "Escudo de relámpagos", count = 6, dur = 600, exp = now + 500, caster = "player" })
    table.insert(AURAS.player, { name = "Ira chamanística", dur = 15, exp = now + 7, caster = "player" })
    table.insert(AURAS.target, { name = "Choque de llamas", harm = true, dur = 18, exp = now + 8, caster = "player" })
    table.insert(AURAS.target, { name = "Golpe de tormenta", harm = true, count = 2, dur = 12, exp = now + 10, caster = "player" })
    CDS["Golpe de tormenta"] = { now - 4, 8 }; CDS["Espíritu feral"] = { now - 50, 180 }
    WEAPON = { true, 1500000, 0, nil, 0, 0 }''',
 3: '''local now = GetTime()
    PARTY = 1; UNITS.party1 = true; NAMES = { party1 = "Thorgar" }
    AURAS.party1 = { { name = "Escudo de tierra", count = 6, dur = 600, exp = now + 492, caster = "player" } }
    HOSTILE.target = nil
    AURAS.target = { { name = "Mareas vivas", dur = 15, exp = now + 9, caster = "player" } }
    table.insert(AURAS.player, { name = "Ondas de marea", count = 2, dur = 15, exp = now + 11, caster = "player" })
    CDS["Mareas vivas"] = { now - 3, 6 }; CDS["Tótem Marea de maná"] = { now - 60, 300 }
    WEAPON = { true, 1500000, 0, nil, 0, 0 }''',
}

def shaman(spec):
    L, g = new_world('SHAMAN')
    L.execute('SPEC=%d; OH=%s' % (spec, 'true' if spec == 2 else 'nil'))
    L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_SHAMAN))
    L.execute('''
      local now = GetTime()
      COMBAT = true; UNITS.target = true; HOSTILE.target = true
      TOTEMS = { { "Tótem Fuerza de la Tierra", now - 20, 300 }, { "Tótem abrasador", now - 50, 60 }, { "Tótem Manantial de maná", now - 5, 300 }, { "Tótem Viento Furioso", now - 10, 300 } }
      AURAS.player = {
        { name = "Fuerza de la Tierra", dur = 0 }, { name = "Manantial de maná", dur = 0 }, { name = "Tótem Viento Furioso", dur = 0 },
        { name = "Saciado", harm = true, dur = 600, exp = now + 460 },
      }
      AURAS.target = { { name = "Escudo de hielo", dtype = "Magic", dur = 60, exp = now + 40 } }
    ''')
    L.execute(SETUP[spec])
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'PLAYER_TOTEM_UPDATE'); ev(L, 'UNIT_AURA', 'player'); tick(L, 6)
    # se aleja del Manantial de maná: el totem tiene que decir "lejos"
    L.execute('for i = #AURAS.player, 1, -1 do if AURAS.player[i].name == "Manantial de maná" then table.remove(AURAS.player, i) end end')
    ev(L, 'UNIT_AURA', 'player'); tick(L, 6)
    return L, g

names = {1: 'elemental', 2: 'mejora', 3: 'restauracion'}
allerr = []
for sp in (1, 2, 3):
    L, g = shaman(sp)
    A = 'ForeverHUD.Auras'
    print('-----', names[sp], '| rama detectada:', L.eval(A + '.specName'), '| aviso:', clean(L.eval(A + '.warnText') or ''))
    print('   grupos:', {k: L.eval('#%s.groups["%s"].items' % (A, k)) for k in ['counter', 'procs', 'under', 'totems', 'buffs', 'purge']})
    print('   cooldowns:', [L.eval('%s.activeCDs[%d].spell' % (A, i + 1)) for i in range(L.eval('#%s.activeCDs' % A))])
    print('   brillo Ráfaga de lava:', L.eval('(function() for _,b in ipairs(%s.activeCDs) do if b.spell=="Ráfaga de lava" then return b.glow:IsShown() end end end)()' % A))
    print('   ankh:', L.eval('(function() for _,b in ipairs(%s.activeCDs) do if b.spell=="Reencarnación" then return b.count.text end end end)()' % A))
    print('   totems:', L.eval('(function() local t={} for _,it in ipairs(%s.groups.totems.items) do t[#t+1]=it.name..(it.warn and "(LEJOS)" or "") end return table.concat(t,", ") end)()' % A))
    print('   dibujo:', draw(L, g, f'{OUT}/chaman_{names[sp]}.png', box=(250, 0, 1100, 760)))
    allerr += report(L, g, names[sp])

# ----- Picaro: tiene que verse como antes (barras debajo del HUD, cooldowns, combos y venenos) -----
L, g = new_world('ROGUE')
L.execute('''local now = GetTime()
  for _, n in ipairs({ "Patada", "Golpe en los riñones", "Gubia", "Ceguera", "Evasión", "Esfumarse", "Sprint", "Capa de las Sombras" }) do KNOWN[n] = true end
  COMBAT = true; UNITS.target = true; HOSTILE.target = true; CP = 3
  AURAS.player = { { name = "Hacer picadillo", dur = 21, exp = now + 2.7, caster = "player" } }
  AURAS.target = { { name = "Ruptura", harm = true, dur = 16, exp = now + 9, caster = "player" }, { name = "Veneno mortal", harm = true, count = 5, dur = 12, exp = now + 10, caster = "player" } }
  CDS["Evasión"] = { now - 10, 180 }; WEAPON = { nil, 0, 0, nil, 0, 0 }
  ForeverHUD.db.rogue.auraColor[1943] = { 0.2, 0.2, 1 }  -- color viejo del Picaro
''')
# simula una base vieja: lo migra (el color tiene que pasar a la lista nueva)
L.execute('ForeverHUD.db.aura.rogueMigrated = nil; ForeverHUD.Auras:MigrateRogue(); ForeverHUD.Auras:Refresh()')
ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); ev(L, 'UNIT_COMBO_POINTS', 'player'); tick(L, 12)
print('----- picaro | barras:', L.eval('#ForeverHUD.Auras.groups.under.items'), '| color Ruptura migrado:', L.eval('ForeverHUD.db.aura.over["1943"] and ForeverHUD.db.aura.over["1943"].color[3]'),
      '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'), '| venenos:', clean(L.eval('ForeverHUD.module.warn.text') or ''))
draw(L, g, f'{OUT}/picaro.png', box=(250, 0, 1100, 760))
allerr += report(L, g, 'picaro')

# ----- Configuracion: paginas y cambios -----
L, g = shaman(2)
L.execute('ForeverHUD.Config:Build(); ForeverHUD.Config:Open("auras"); for i=1,3 do Tick(0.1) end')
draw(L, g, f'{OUT}/config_auras.png', box=(330, 30, 1040, 720))
# agregar por ID y por nombre
L.execute('ForeverHUDAuraAdd:SetText("2825"); ForeverHUDAuraAdd.scripts.OnEnterPressed(ForeverHUDAuraAdd)')
L.execute('ForeverHUDAuraAdd:SetText("Furia del Nexo"); ForeverHUDAuraAdd.scripts.OnEnterPressed(ForeverHUDAuraAdd)')
print('propias:', L.eval('#ForeverHUD.db.aura.custom'), '| última:', L.eval('ForeverHUD.db.aura.custom[2].name'))
# quitar una de la clase y cambiarla de grupo
L.execute('local A = ForeverHUD.Auras; for _, e in ipairs(A.all) do if e.name == "Golpe de tormenta" then A:Remove(e) end; if e.name == "Choque de llamas" then A:SetField(e, "group", "procs") end end; for i=1,3 do Tick(0.1) end')
print('Golpe de tormenta quitado:', L.eval('ForeverHUD.db.aura.over["17364"].off'), '| procs ahora:', L.eval('#ForeverHUD.Auras.groups.procs.items'))
# grupo nuevo suelto, en modo mover
L.execute('local k = ForeverHUD.Auras:NewGroup(); NEWG = k; local A = ForeverHUD.Auras; for _, e in ipairs(A.all) do if e.name == "Ira chamanística" then A:SetField(e, "group", k) end end; for i=1,3 do Tick(0.1) end')
print('grupo nuevo:', L.eval('NEWG'), '| items:', L.eval('#ForeverHUD.Auras.groups[NEWG].items'), '| mover:', L.eval('ForeverHUD.movers["aura_"..NEWG] ~= nil'))
# cambiar forma de "Debajo del HUD" a iconos que crecen a la derecha
L.execute('local s = ForeverHUD.db.aura.groups.under; s.form = "icons"; s.grow = "center"; s.icon = 30; ForeverHUD.Auras:Refresh(); for i=1,3 do Tick(0.1) end')
L.execute('ForeverHUD.Config:Open("auragroups"); for i=1,3 do Tick(0.1) end')
draw(L, g, f'{OUT}/config_grupos.png', box=(330, 30, 1040, 720))
L.execute('ForeverHUD.Config:Open("cooldowns"); for i=1,3 do Tick(0.1) end')
draw(L, g, f'{OUT}/config_cooldowns.png', box=(330, 30, 1040, 720))
L.execute('ForeverHUDConfig:Hide(); ForeverHUD:SetMoveMode(true); for i=1,3 do Tick(0.1) end')
draw(L, g, f'{OUT}/mejora_personalizado_mover.png', box=(250, 0, 1100, 760))
L.execute('ForeverHUD:SetMoveMode(false); ForeverHUD.Auras:RestoreClass(); ForeverHUD.Auras:ResetGroup("under"); for i=1,3 do Tick(0.1) end')
print('restaurar:', L.eval('#ForeverHUD.db.aura.custom'), L.eval('next(ForeverHUD.db.aura.over) == nil'))
allerr += report(L, g, 'config')
print('TOTAL errores:', len(allerr))

# ----- Modo mover con opciones (v1.46): ventanita y clic derecho -----
L, g = shaman(2)
L.execute('ForeverHUD:SetMoveMode(true); for i=1,3 do Tick(0.1) end')
sel = lambda k: L.execute('ForeverHUD:Select(ForeverHUD.movers["%s"]); for i=1,2 do Tick(0.1) end' % k)
print('elegibles en el modo mover:', sorted(k for k in L.eval('(function() local t={} for k,m in pairs(ForeverHUD.movers) do if ForeverHUD:MoverSelectable(m) then t[#t+1]=k end end return t end)()').values()))
sel('aura_under')
print('ventanita:', L.eval('ForeverHUD.selected.label'), '| opciones:', len(L.eval('ForeverHUD.MoveItemsFor(ForeverHUD.selected)')))
draw(L, g, f'{OUT}/mover_ventanita_auras.png', box=(250, 0, 1100, 760))
# cambiar la forma desde la ventanita (boton >)
L.execute('local it = ForeverHUD.MoveItemsFor(ForeverHUD.selected)[1]; it.set("icons"); for i=1,3 do Tick(0.1) end')
print('forma ahora:', L.eval('ForeverHUD.db.aura.groups.under.form'))
# arrastrar el grupo pegado: pasa a suelto
L.execute('''local m = ForeverHUD.movers["aura_under"]; local o = m.overlay
  CURX, CURY = 100, 100; MOUSEDOWN = true; o.scripts.OnMouseDown(o, "LeftButton")
  CURX, CURY = 160, 140; o.scripts.OnUpdate(o, 0.1); MOUSEDOWN = nil; o.scripts.OnMouseUp(o, "LeftButton"); for i=1,3 do Tick(0.1) end''')
print('después de arrastrar:', L.eval('ForeverHUD.db.aura.groups.under.anchor'), L.eval('ForeverHUD.db.pos.aura_under and ForeverHUD.db.pos.aura_under[1]'))
sel('hud')
print('HUD:', [L.eval('ForeverHUD.MoveItemsFor(ForeverHUD.selected)[%d].label' % (i + 1)) for i in range(len(L.eval('ForeverHUD.MoveItemsFor(ForeverHUD.selected)')))])
draw(L, g, f'{OUT}/mover_ventanita_hud.png', box=(250, 0, 1100, 760))
# clic derecho en los cooldowns
L.execute('local m = ForeverHUD.movers["cd"]; local o = m.overlay; o.scripts.OnMouseUp(o, "RightButton")')
print('menú cooldowns:', [L.eval('LASTMENU[%d].text' % (i + 1)) for i in range(len(L.eval('LASTMENU')))])
L.execute('for _, it in ipairs(LASTMENU) do if it.text and it.text:find("Tamaño") then it.menuList[#it.menuList].func() end end; for i=1,3 do Tick(0.1) end')
print('tamaño de cooldowns:', L.eval('ForeverHUD.db.cdSize'))
L.execute('for _, it in ipairs(LASTMENU) do if it.text == "Todas las opciones..." then it.func() end end; for i=1,3 do Tick(0.1) end')
print('página abierta:', L.eval('ForeverHUDConfig and ForeverHUDConfig:IsShown()'))
allerr += report(L, g, 'mover')
print('TOTAL errores (con mover):', len(allerr))

# ----- Vista previa (v1.47): fuera de combate, sin auras, en el modo mover -----
for cls, setup in (('SHAMAN', 2), ('ROGUE', None)):
    if cls == 'SHAMAN':
        L, g = new_world('SHAMAN')
        L.execute('SPEC=2; OH=true')
        L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_SHAMAN))
    else:
        L, g = new_world('ROGUE')
        L.execute('for _, n in ipairs({ "Patada", "Evasión", "Sprint" }) do KNOWN[n] = true end')
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); tick(L, 4)
    real = {k: L.eval('#ForeverHUD.Auras.groups["%s"].items' % k) for k in ['counter', 'procs', 'under', 'totems', 'buffs', 'purge']}
    L.execute('ForeverHUD:SetMoveMode(true); for i=1,4 do Tick(0.1) end')
    prev = {k: L.eval('#ForeverHUD.Auras.groups["%s"].items' % k) for k in ['counter', 'procs', 'under', 'totems', 'buffs', 'purge']}
    print(f'vista previa {cls}: sin vista previa {real} | en el modo mover {prev}')
    draw(L, g, f'{OUT}/vista_previa_{cls.lower()}.png', box=(250, 0, 1100, 760))
    # se apaga desde la casilla del modo mover
    L.execute('ForeverHUDMovePreview:SetChecked(false); ForeverHUDMovePreview.scripts.OnClick(ForeverHUDMovePreview); for i=1,3 do Tick(0.1) end')
    print('   apagada:', L.eval('#ForeverHUD.Auras.groups.under.items'), '| alertas disparadas por la vista previa:', [p for p in L.eval('PRINTS').values() if 'por vencer' in str(p)])
    L.execute('ForeverHUD:SetMoveMode(false); for i=1,3 do Tick(0.1) end')
    print('   fuera del modo mover:', L.eval('#ForeverHUD.Auras.groups.under.items'))
    allerr += report(L, g, 'vista previa ' + cls)
print('TOTAL errores (con vista previa):', len(allerr))

# ----- Armado por talentos (v1.48) -----
L, g = shaman(2)
L.execute('''local A = ForeverHUD.Auras; local L = ForeverHUD.db.specLayouts
  L.enabled = true; L.current = 1
  ForeverHUD.db.aura.groups.under.form = "icons"; ForeverHUD.db.cdSize = 30; ForeverHUD:ApplyAll()''')
L.execute('ACTIVEGRP = 2; Event("ACTIVE_TALENT_GROUP_CHANGED", 2, 1); for i=1,3 do Tick(0.1) end')
print('talentos 2 (sin armado propio):', L.eval('ForeverHUD.db.aura.groups.under.form'), L.eval('ForeverHUD.db.cdSize'))
L.execute('ForeverHUD.db.aura.groups.under.form = "bars"; ForeverHUD.db.aura.groups.under.barW = 300; ForeverHUD.db.cdSize = 18; ForeverHUD:ApplyAll()')
L.execute('ACTIVEGRP = 1; Event("ACTIVE_TALENT_GROUP_CHANGED", 1, 2); for i=1,3 do Tick(0.1) end')
print('vuelta a talentos 1:', L.eval('ForeverHUD.db.aura.groups.under.form'), L.eval('ForeverHUD.db.aura.groups.under.barW'), L.eval('ForeverHUD.db.cdSize'))
L.execute('ACTIVEGRP = 2; Event("ACTIVE_TALENT_GROUP_CHANGED", 2, 1); for i=1,3 do Tick(0.1) end')
print('otra vez talentos 2:', L.eval('ForeverHUD.db.aura.groups.under.form'), L.eval('ForeverHUD.db.aura.groups.under.barW'), L.eval('ForeverHUD.db.cdSize'))
L.execute('ForeverHUD.Config:Build(); ForeverHUD.Config:Open("auraspec"); for i=1,3 do Tick(0.1) end')
draw(L, g, f'{OUT}/config_talentos.png', box=(330, 30, 1040, 720))
allerr += report(L, g, 'talentos')
print('TOTAL errores (con talentos):', len(allerr))

# ----- Una sola lista (v1.49): Procs y marcos de banda -----
L, g = new_world('PRIEST')
L.execute('TREES.PRIEST = { "Disciplina", "Sagrado", "Sombras" }')
print('sacerdote, auras de banda:', [L.eval('select(1, ForeverHUD.Auras:BandDefs())[%d].name' % (i + 1)) for i in range(L.eval('#select(1, ForeverHUD.Auras:BandDefs())'))])
print('   ninguna en el HUD:', sum(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k) for k in ['under', 'buffs', 'procs']))
allerr += report(L, g, 'sacerdote')
# lista vieja de Procs: tiene que pasar al rastreador
L, g = new_world('ROGUE')
L.execute('''local al = ForeverHUD.db.alerts
  al.list = { { id = 51662, name = "Ansia de sangre", mode = "proc" }, { name = "Furia del Nexo", mode = "missing" } }
  ForeverHUD.db.aura.alertsMigrated = nil; ForeverHUD.Auras:MigrateAlertsList(); ForeverHUD.Auras:Refresh()''')
print('migración Procs:', L.eval('#ForeverHUD.db.alerts.list'), 'en la vieja |', L.eval('#ForeverHUD.db.aura.custom'), 'en el rastreador |',
      L.eval('ForeverHUD.db.aura.custom[1].group'), L.eval('ForeverHUD.db.aura.custom[1].warnProc'), '|', L.eval('ForeverHUD.db.aura.custom[2].group'), L.eval('ForeverHUD.db.aura.custom[2].warnMissing'))
# "vistos en esta sesión" -> agregar al rastreador
L.execute('''local F = ForeverHUD.features.alerts; F.recent = { { id = 2983, name = "Sprint", icon = "x" } }
  ForeverHUD.Config:Build(); ForeverHUD.Config:Open("procs"); for i=1,2 do Tick(0.1) end''')
draw(L, g, f'{OUT}/config_procs.png', box=(330, 30, 1040, 720))
L.execute('local p = ForeverHUD.features.alerts.procsPage; for _, w in ipairs(ALL) do end')
L.execute('''for _, f in ipairs(ALL) do if f.isBtn and f.label and f.label.text == "Agregar" and f:IsVisible() then f.scripts.OnClick(f); break end end''')
print('agregado desde vistos:', L.eval('ForeverHUD.db.aura.custom[#ForeverHUD.db.aura.custom].id'), L.eval('ForeverHUD.db.aura.custom[#ForeverHUD.db.aura.custom].group'))
allerr += report(L, g, 'procs')
# chamán resto: Escudo de tierra y Mareas vivas en los marcos
L, g = shaman(3)
print('chamán resto, banda:', [L.eval('select(1, ForeverHUD.Auras:BandDefs())[%d].name' % (i + 1)) for i in range(L.eval('#select(1, ForeverHUD.Auras:BandDefs())'))])
print('TOTAL errores (con una sola lista):', len(allerr + report(L, g, 'resto banda')))

# ----- Condiciones (v1.50) -----
L, g = new_world('ROGUE')
L.execute('''local now = GetTime()
  for _, n in ipairs({ "Patada", "Evasión", "Sprint", "Ruptura" }) do KNOWN[n] = true end
  COMBAT = true; UNITS.target = true; HOSTILE.target = true
  AURAS.player = { { name = "Hacer picadillo", dur = 21, exp = now + 15, caster = "player" } }
  AURAS.target = { { name = "Exponer armadura", harm = true, count = 5, dur = 30, exp = now + 20, caster = "player" },
                   { name = "Veneno mortal", harm = true, count = 3, dur = 12, exp = now + 10, caster = "player" } }
  local A = ForeverHUD.Auras
  local function E(n) for _, e in ipairs(A.all) do if e.name == n then return e end end end
  A:SetField(E("Exponer armadura"), "maxStacks", 4)   -- solo si le faltan stacks
  A:SetField(E("Hacer picadillo"), "below", 5)        -- solo en sus ultimos 5 s
  A:SetField(E("Ruptura"), "show", "missing")         -- avisar visualmente que falta
  A:AddCustom("Patada", "cd")                          -- cooldown: solo cuando esta listo
  Event("SPELLS_CHANGED"); Event("UNIT_AURA", "target"); for i=1,4 do Tick(0.1) end''')
names = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) + (' (gris)' if L.eval('ForeverHUD.Auras.groups["%s"].items[%d].missing' % (k, i + 1)) else '') for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
print('condiciones, barras:', names('under'), '| procs:', names('procs'))
L.execute('CDS["Patada"] = { GetTime(), 10 }; Event("SPELL_UPDATE_COOLDOWN"); for i=1,3 do Tick(0.1) end')
print('   patada en cooldown:', names('procs'))
L.execute('local now = GetTime(); AURAS.player[1].exp = now + 4; AURAS.target[1].count = 3; Event("UNIT_AURA", "player"); for i=1,6 do Tick(0.1) end')
print('   picadillo con 4 s y exponer con 3 stacks:', names('under'))
draw(L, g, f'{OUT}/condiciones.png', box=(250, 300, 1100, 760))
L.execute('ForeverHUD.Config:Build(); ForeverHUD.Auras.selKey = "8647"; ForeverHUD.Config:Open("auracond"); for i=1,2 do Tick(0.1) end')
draw(L, g, f'{OUT}/config_condiciones.png', box=(330, 30, 1040, 720))
print('TOTAL errores (con condiciones):', len(allerr + report(L, g, 'condiciones')))

# ----- Sacerdote (v1.51) -----
KNOWN_PRIEST = ['Fuego interno', 'Palabra de poder: escudo', 'Renovar', 'Rezo de alivio', 'Penitencia', 'Supresión de dolor', 'Infusión de poder',
    'Forma de las Sombras', 'Dispersión', 'Explosión mental', 'Palabra de las sombras: dolor', 'Toque vampírico', 'Plaga devoradora',
    'Palabra de las sombras: muerte', 'Silencio', 'Horror psíquico', 'Maligno de las sombras', 'Himno divino', 'Himno de esperanza',
    'Grito psíquico', 'Desvanecerse', 'Custodia de miedo', 'Espíritu guardián', 'Círculo de sanación']
for sp in (1, 3):
    L, g = new_world('PRIEST')
    L.execute('SPEC=%d' % sp)
    L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_PRIEST))
    if sp == 3:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "Tejido de las sombras", count = 4, dur = 15, exp = now + 12, caster = "player" }, { name = "Fuego interno", count = 18, dur = 1800, exp = now + 1500, caster = "player" } }
          AURAS.target = { { name = "Palabra de las sombras: dolor", harm = true, dur = 18, exp = now + 11, caster = "player" },
                           { name = "Toque vampírico", harm = true, dur = 15, exp = now + 2, caster = "player" },
                           { name = "Plaga devoradora", harm = true, dur = 24, exp = now + 17, caster = "player" },
                           { name = "Palabra de las sombras: dolor", harm = true, dur = 18, exp = now + 3, caster = "otro" } }
          CDS["Explosión mental"] = { now - 2, 8 }''')
    else:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; PARTY = 1; UNITS.party1 = true; NAMES = { party1 = "Thorgar", target = "Thorgar" }
          AURAS.player = { { name = "Tiempo prestado", dur = 6, exp = now + 4, caster = "player" }, { name = "Oleada de luz", dur = 10, exp = now + 8, caster = "player" } }
          AURAS.target = { { name = "Palabra de poder: escudo", dur = 30, exp = now + 22, caster = "player" }, { name = "Gracia", count = 3, dur = 15, exp = now + 12, caster = "player" },
                           { name = "Alma debilitada", harm = true, dur = 15, exp = now + 7, caster = "player" } }
          AURAS.party1 = { { name = "Rezo de alivio", count = 4, dur = 30, exp = now + 19, caster = "player" } }
          CDS["Penitencia"] = { now - 3, 10 }''')
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); ev(L, 'PLAYER_REGEN_DISABLED'); tick(L, 8)
    nm = {1: 'disciplina', 3: 'sombras'}[sp]
    print(f'----- sacerdote {nm} | rama:', L.eval('ForeverHUD.Auras.specName'), '| aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''))
    print('   grupos:', {k: L.eval('#ForeverHUD.Auras.groups["%s"].items' % k) for k in ['counter', 'procs', 'under', 'buffs']},
          '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'))
    print('   debajo del HUD:', [L.eval('ForeverHUD.Auras.groups.under.items[%d].name' % (i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups.under.items'))])
    draw(L, g, f'{OUT}/sacerdote_{nm}.png', box=(250, 300, 1100, 760))
    allerr += report(L, g, 'sacerdote ' + nm)
print('TOTAL errores (con sacerdote):', len(allerr))

# ----- Paladín (v1.52) -----
KNOWN_PALADIN = ['Escudo sacro', 'Súplica divina', 'Cólera vengativa', 'Señal de la Luz', 'Iluminación divina', 'Favor divino', 'Escudo Sagrado',
    'Furia recta', 'Protección divina', 'Choque sagrado', 'Escudo de vengador', 'Martillo del honrado', 'Mano de reconocimiento', 'Golpe de cruzado',
    'Tormenta divina', 'Exorcismo', 'Martillo de cólera', 'Arrepentimiento', 'Sentencia de luz', 'Consagración', 'Martillo de justicia',
    'Escudo divino', 'Imposición de manos', 'Mano de protección', 'Mano de libertad', 'Mano de sacrificio']
for sp in (1, 3):
    L, g = new_world('PALADIN')
    L.execute('SPEC=%d' % sp)
    L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_PALADIN))
    if sp == 3:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "El arte de la guerra", dur = 15, exp = now + 12, caster = "player" }, { name = "Abstención", harm = true, dur = 120, exp = now + 80 },
                           { name = "Escudo sacro", dur = 30, exp = now + 20, caster = "player" } }
          AURAS.target = { { name = "Juicio de sabiduría", harm = true, dur = 20, exp = now + 14, caster = "otro" } }
          CDS["Golpe de cruzado"] = { now - 1, 4 }''')
    else:
        L.execute('''local now = GetTime(); COMBAT = true; PARTY = 1; UNITS.party1 = true; NAMES = { party1 = "Thorgar" }
          AURAS.party1 = { { name = "Señal de la Luz", dur = 60, exp = now + 41, caster = "player" }, { name = "Escudo sacro", dur = 30, exp = now + 25, caster = "player" } }
          AURAS.player = { { name = "Infusión de Luz", dur = 15, exp = now + 9, caster = "player" } }''')
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); tick(L, 8)
    nm = {1: 'sagrado', 3: 'reprension'}[sp]
    items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
    print(f'----- paladín {nm} | rama:', L.eval('ForeverHUD.Auras.specName'), '| aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''))
    print('   debajo:', items('under'), '| buffs:', items('buffs'), '| procs:', items('procs'))
    print('   cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'), '| Exorcismo brilla:', L.eval('(function() for _,b in ipairs(ForeverHUD.Auras.activeCDs) do if b.spell=="Exorcismo" then return b.glow:IsShown() end end end)()'),
          '| banda:', [L.eval('select(1, ForeverHUD.Auras:BandDefs())[%d].name' % (i + 1)) for i in range(L.eval('#select(1, ForeverHUD.Auras:BandDefs())'))])
    draw(L, g, f'{OUT}/paladin_{nm}.png', box=(250, 300, 1100, 760))
    allerr += report(L, g, 'paladín ' + nm)
print('TOTAL errores (con paladín):', len(allerr))

# ----- Druida (v1.53) -----
KNOWN_DRUID = ['Estimular', 'Piel de corteza', 'Fuego feérico', 'Fuego feérico (feral)', 'Fuego lunar', 'Enjambre de insectos', 'Forma de lechúcico lunar',
    'Rugido salvaje', 'Destripar', 'Arañazo', 'Destrozar (felino)', 'Destrozar (oso)', 'Lacerar', 'Furia del tigre', 'Rabiar', 'Instintos de supervivencia',
    'Lluvia de estrellas', 'Tifón', 'Fuerza de la naturaleza', 'Enfurecer', 'Carga feral: felino', 'Carga feral: oso', 'Tranquilidad', 'Renacer',
    'Rejuvenecimiento', 'Recrecimiento', 'Flor de vida']
for sp in (2, 1):
    L, g = new_world('DRUID')
    L.execute('SPEC=%d' % sp)
    L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_DRUID))
    if sp == 2:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true; FORMID = 1; CP = 0
          AURAS.player = { { name = "Rugido salvaje", dur = 34, exp = now + 21, caster = "player" }, { name = "Claridad", dur = 15, exp = now + 10, caster = "player" } }
          AURAS.target = { { name = "Destripar", harm = true, dur = 16, exp = now + 9, caster = "player" }, { name = "Destrozar (oso)", harm = true, dur = 60, exp = now + 40, caster = "otro" },
                           { name = "Fuego feérico (feral)", harm = true, dur = 300, exp = now + 200, caster = "otro" } }''')
    else:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "Eclipse (lunar)", dur = 15, exp = now + 11, caster = "player" } }
          AURAS.target = { { name = "Fuego lunar", harm = true, dur = 15, exp = now + 6, caster = "player" }, { name = "Enjambre de insectos", harm = true, dur = 14, exp = now + 12, caster = "player" } }''')
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); ev(L, 'UPDATE_SHAPESHIFT_FORM'); tick(L, 8)
    nm = {1: 'equilibrio', 2: 'feral'}[sp]
    items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
    print(f'----- druida {nm} | aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''), '| contador:', items('counter'), L.eval('ForeverHUD.Auras.groups.counter.items[1] and ForeverHUD.Auras.groups.counter.items[1].count'))
    print('   debajo:', items('under'), '| procs:', items('procs'), '| buffs:', items('buffs'), '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'))
    if sp == 2:
        L.execute('CP = 5; Event("UNIT_COMBO_POINTS", "player"); for i=1,3 do Tick(0.1) end')
        print('   con 5 combos:', L.eval('ForeverHUD.Auras.groups.counter.items[1].count'))
        L.execute('CP = 0; FORMID = 5; Event("UPDATE_SHAPESHIFT_FORM"); for i=1,3 do Tick(0.1) end')
        print('   en forma de oso sin combos:', items('counter'))
    draw(L, g, f'{OUT}/druida_{nm}.png', box=(250, 300, 1100, 760))
    allerr += report(L, g, 'druida ' + nm)
print('TOTAL errores (con druida):', len(allerr))

# ----- Guerrero (v1.54) -----
KNOWN_WARRIOR = ['Hender armadura', 'Desgarrar', 'Golpe mortal', 'Abrumar', 'Filotormenta', 'Golpes arrolladores', 'Embate con escudo', 'Revancha',
    'Ola de choque', 'Último recurso', 'Bloquear con escudo', 'Provocar', 'Desarmar', 'Intervenir', 'Golpe de escudo', 'Muro de escudo', 'Cargar',
    'Interceptar', 'Zurrar', 'Ira rabiosa', 'Represalia', 'Imprudencia', 'Reflejo de hechizos', 'Grito intimidador', 'Lanzamiento heroico',
    'Atronar', 'Grito desmoralizador', 'Sed de sangre', 'Torbellino', 'Deseo de muerte']
for sp in (3, 1):
    L, g = new_world('WARRIOR')
    L.execute('SPEC=%d' % sp)
    L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_WARRIOR))
    if sp == 3:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "Espada y escudo", dur = 5, exp = now + 4, caster = "player" }, { name = "Grito de orden", dur = 120, exp = now + 90, caster = "player" } }
          AURAS.target = { { name = "Hender armadura", harm = true, count = 5, dur = 30, exp = now + 25, caster = "player" },
                           { name = "Grito desmoralizador", harm = true, dur = 30, exp = now + 12, caster = "otro" } }''')
    else:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "Gusto por la sangre", dur = 9, exp = now + 7, caster = "player" } }
          AURAS.target = { { name = "Desgarrar", harm = true, dur = 15, exp = now + 8, caster = "player" }, { name = "Golpe mortal", harm = true, dur = 10, exp = now + 6, caster = "player" } }''')
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); tick(L, 8)
    nm = {1: 'armas', 3: 'proteccion'}[sp]
    items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
    glow = lambda n: L.eval('(function() for _,b in ipairs(ForeverHUD.Auras.activeCDs) do if b.spell=="%s" then return b.glow:IsShown() end end end)()' % n)
    print(f'----- guerrero {nm} | aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''))
    print('   debajo:', items('under'), '| procs:', items('procs'), '| buffs:', items('buffs'), '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'),
          '| brilla:', glow('Embate con escudo') if sp == 3 else glow('Abrumar'))
    draw(L, g, f'{OUT}/guerrero_{nm}.png', box=(250, 300, 1100, 760))
    allerr += report(L, g, 'guerrero ' + nm)
print('TOTAL errores (con guerrero):', len(allerr))

# ----- Caballero de la Muerte (v1.55) -----
KNOWN_DK = ['Fiebre de Escarcha', 'Peste de sangre', 'Golpe de Escarcha', 'Explosión aullante', 'Armadura inquebrantable', 'Escalofrío mortal',
    'Frío famélico', 'Helada mental', 'Estrangular', 'Atracción mortal', 'Orden oscura', 'Cuerno del invierno', 'Caparazón antimagia',
    'Entereza ligada al hielo', 'Muerte y descomposición', 'Potenciar arma de runas', 'Ejército de muertos', 'Pacto de la Muerte', 'Resucitar a un aliado']
L, g = new_world('DEATHKNIGHT')
L.execute('SPEC=2')
L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_DK))
L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
  AURAS.player = { { name = "Máquina de matar", dur = 30, exp = now + 25, caster = "player" }, { name = "Cuerno del invierno", dur = 120, exp = now + 100, caster = "player" } }
  AURAS.target = { { name = "Fiebre de Escarcha", harm = true, dur = 15, exp = now + 9, caster = "player" } }''')
ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); tick(L, 8)
items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
glow = lambda n: L.eval('(function() for _,b in ipairs(ForeverHUD.Auras.activeCDs) do if b.spell=="%s" then return b.glow:IsShown() end end end)()' % n)
print('----- caballero escarcha | aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''))
print('   debajo:', items('under'), '| procs:', items('procs'), '| buffs:', items('buffs'), '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'),
      '| Golpe de Escarcha brilla:', glow('Golpe de Escarcha'), '| Explosión aullante brilla:', glow('Explosión aullante'))
draw(L, g, f'{OUT}/caballero_escarcha.png', box=(250, 300, 1100, 760))
print('TOTAL errores (con caballero):', len(allerr + report(L, g, 'caballero')))

# ----- Cazador (v1.56) -----
KNOWN_HUNTER = ['Marca del cazador', 'Picadura de serpiente', 'Aliviar mascota', 'Disparo explosivo', 'Flecha negra', 'Picadura de dracontino',
    'Disparo Arcano', 'Disparo mortal', 'Fuego rápido', 'Redirección', 'Separación', 'Fingir muerte', 'Disuasión', 'Disparo de dispersión',
    'Trampa congelante', 'Trampa de escarcha', 'Trampa de inmolación', 'Trampa explosiva']
L, g = new_world('HUNTER')
L.execute('SPEC=3')
L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_HUNTER))
L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
  AURAS.player = { { name = "Cerrar y cargar", count = 2, dur = 12, exp = now + 10, caster = "player" } }
  AURAS.target = { { name = "Picadura de serpiente", harm = true, dur = 15, exp = now + 9, caster = "player" }, { name = "Disparo explosivo", harm = true, dur = 2, exp = now + 1.5, caster = "player" } }''')
ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); tick(L, 8)
items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
glow = lambda n: L.eval('(function() for _,b in ipairs(ForeverHUD.Auras.activeCDs) do if b.spell=="%s" then return b.glow:IsShown() end end end)()' % n)
print('----- cazador superv. sin mascota | aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''))
print('   debajo:', items('under'), '| procs:', items('procs'), '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'), '| Disparo explosivo brilla:', glow('Disparo explosivo'))
L.execute('''local now = GetTime(); UNITS.pet = true; PETHAPPY = 1; AURAS.pet = { { name = "Aliviar mascota", dur = 15, exp = now + 8, caster = "player" } }
  Event("UNIT_PET", "player"); Event("UNIT_AURA", "pet"); for i=1,8 do Tick(0.1) end''')
print('   con mascota descontenta:', clean(L.eval('ForeverHUD.Auras.warnText') or ''), '| buffs:', items('buffs'))
draw(L, g, f'{OUT}/cazador_supervivencia.png', box=(250, 300, 1100, 760))
print('TOTAL errores (con cazador):', len(allerr + report(L, g, 'cazador')))

# ----- Mago (v1.57) -----
KNOWN_MAGE = ['Escudo de maná', 'Poder Arcano', 'Presencia mental', 'Venas heladas', 'Invocar elemental de agua', 'Congelación profunda', 'Barrera de hielo',
    'Preparación en frío', 'Contrahechizo', 'Bloque de hielo', 'Traslación', 'Evocación', 'Reflejo exacto', 'Invisibilidad', 'Nova de Escarcha', 'Cono de frío']
for sp in (1, 3):
    L, g = new_world('MAGE')
    L.execute('SPEC=%d' % sp)
    L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_MAGE))
    if sp == 1:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "Explosión Arcana", harm = true, count = 3, dur = 6, exp = now + 5, caster = "player" }, { name = "Andanada de proyectiles", dur = 15, exp = now + 12, caster = "player" } }
          AURAS.target = { { name = "Intelecto Arcano", dtype = "Magic", dur = 1800, exp = now + 1000 } }''')
    else:
        L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
          AURAS.player = { { name = "Dedos de Escarcha", count = 2, dur = 15, exp = now + 12, caster = "player" }, { name = "Hipotermia", harm = true, dur = 30, exp = now + 20 } }''')
    ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); tick(L, 8)
    nm = {1: 'arcano', 3: 'escarcha'}[sp]
    items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
    glow = lambda n: L.eval('(function() for _,b in ipairs(ForeverHUD.Auras.activeCDs) do if b.spell=="%s" then return b.glow:IsShown() end end end)()' % n)
    print(f'----- mago {nm} | contador:', items('counter'), L.eval('ForeverHUD.Auras.groups.counter.items[1] and ForeverHUD.Auras.groups.counter.items[1].count'),
          '| procs:', items('procs'), '| buffs:', items('buffs'), '| purgar:', items('purge'), '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'),
          '| Ultracongelación brilla:', glow('Congelación profunda'))
    draw(L, g, f'{OUT}/mago_{nm}.png', box=(250, 0, 1100, 760))
    allerr += report(L, g, 'mago ' + nm)
print('TOTAL errores (con mago):', len(allerr))

# ----- Brujo (v1.58) -----
KNOWN_WARLOCK = ['Corrupción', 'Maldición de los elementos', 'Inmolar', 'Maldición de agonía', 'Aflicción inestable', 'Embrujo', 'Conflagrar',
    'Furia de las Sombras', 'Quemadura de las Sombras', 'Descarga de caos', 'Espiral de la muerte', 'Aullido de terror', 'Círculo demoníaco: teletransporte',
    'Quebrar alma', 'Resguardo contra las Sombras', 'Inferno', 'Ritual de perdición']
L, g = new_world('WARLOCK')
L.execute('SPEC=1; ANKH = 14')
L.execute('for _, n in ipairs({%s}) do KNOWN[n] = true end' % ','.join('"%s"' % k for k in KNOWN_WARLOCK))
L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true; UNITS.pet = true
  AURAS.player = { { name = "Trance de las Sombras", dur = 10, exp = now + 8, caster = "player" } }
  AURAS.target = { { name = "Corrupción", harm = true, dur = 18, exp = now + 12, caster = "player" }, { name = "Aflicción inestable", harm = true, dur = 15, exp = now + 3, caster = "player" },
                   { name = "Maldición de los elementos", harm = true, dur = 300, exp = now + 250, caster = "otro" } }''')
ev(L, 'SPELLS_CHANGED'); ev(L, 'PLAYER_TALENT_UPDATE'); ev(L, 'PLAYER_TARGET_CHANGED'); ev(L, 'UNIT_AURA', 'player'); tick(L, 8)
items = lambda k: [L.eval('ForeverHUD.Auras.groups["%s"].items[%d].name' % (k, i + 1)) + (' x%s' % L.eval('ForeverHUD.Auras.groups["%s"].items[%d].count' % (k, i + 1)) if L.eval('ForeverHUD.Auras.groups["%s"].items[%d].showCount' % (k, i + 1)) else '') for i in range(L.eval('#ForeverHUD.Auras.groups["%s"].items' % k))]
print('----- brujo aflicción | aviso:', clean(L.eval('ForeverHUD.Auras.warnText') or ''))
print('   debajo:', items('under'), '| procs:', items('procs'), '| buffs:', items('buffs'), '| cooldowns:', L.eval('#ForeverHUD.Auras.activeCDs'))
L.execute('ANKH = 0; Event("BAG_UPDATE"); for i=1,4 do Tick(0.1) end')
print('   sin fragmentos:', items('buffs'), '| borde rojo:', L.eval('ForeverHUD.Auras.groups.buffs.items[1].warn'))
draw(L, g, f'{OUT}/brujo_afliccion.png', box=(250, 300, 1100, 760))
print('TOTAL errores (con brujo):', len(allerr + report(L, g, 'brujo')))

# ----- Debuffs de banda en el jefe (v1.59) -----
L, g = new_world('WARRIOR')
L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true; BOSS = true
  PARTY = 4; for i = 1, 4 do UNITS["party" .. i] = true end
  CLASSES = { party1 = "ROGUE", party2 = "MAGE", party3 = "DRUID", party4 = "WARLOCK" }
  AURAS.target = { { name = "Hender armadura", harm = true, count = 5, dur = 30, exp = now + 25, caster = "player" },
                   { name = "Fuego feérico", harm = true, dur = 300, exp = now + 200, caster = "otro" },
                   { name = "Abrasar mejorado", harm = true, count = 5, dur = 30, exp = now + 20, caster = "otro" },
                   { name = "Grito desmoralizador", harm = true, dur = 30, exp = now + 20, caster = "player" } }
  Event("PLAYER_TARGET_CHANGED"); for i=1,3 do Tick(0.1) end''')
RD = 'ForeverHUD.RaidDebuffs'
rows = lambda: [clean(L.eval('%s.rows[%d].label.text' % (RD, i + 1))) + ' / ' + clean(L.eval('%s.rows[%d].sub.text' % (RD, i + 1))) for i in range(L.eval('#%s.rows' % RD)) if L.eval('%s.rows[%d]:IsShown()' % (RD, i + 1))]
print('debuffs (solo lo que tiene):', clean(L.eval('%s.frame.title.text' % RD)), rows())
L.execute('ForeverHUD.db.raiddebuffs.mode = "missing"; %s:Refresh()' % RD)
print('   solo lo que falta:', rows())
L.execute('ForeverHUD.db.raiddebuffs.mode = "all"; %s:Refresh()' % RD)
print('   todo:', len(rows()), 'filas')
draw(L, g, f'{OUT}/debuffs_jefe.png', box=(250, 0, 1100, 500))
L.execute('BOSS = nil; Event("PLAYER_TARGET_CHANGED")')
print('   con un enemigo común:', L.eval('%s.frame:IsShown()' % RD))
print('TOTAL errores (con debuffs del jefe):', len(allerr + report(L, g, 'debuffs')))

# ----- Cooldowns internos de abalorios y encantamientos (v1.60) -----
L, g = new_world('ROGUE')
L.execute('''local now = GetTime(); COMBAT = true; UNITS.target = true; HOSTILE.target = true
  AURAS.player = { { name = "Grandeza", id = 60229, dur = 15, exp = now + 15, caster = "player" } }
  Event("PLAYER_TARGET_CHANGED"); Event("UNIT_AURA", "player"); for i=1,4 do Tick(0.11) end''')
A_ = 'ForeverHUD.Auras'
icd = lambda: [(L.eval('%s.groups.icd.items[%d].name' % (A_, i + 1)), L.eval('%s.groups.icd.items[%d].rise and "espera" or (%s.groups.icd.items[%d].rtext or "activo")' % (A_, i + 1, A_, i + 1)))
               for i in range(L.eval('#%s.groups.icd.items' % A_))]
print('abalorio reconocido:', icd(), '| en la lista:', [L.eval('ForeverHUD.db.aura.custom[%d].key' % (i + 1)) for i in range(L.eval('#ForeverHUD.db.aura.custom'))])
draw(L, g, f'{OUT}/icd_activo.png', box=(330, 300, 1040, 700))
L.execute('AURAS.player = {}; Event("UNIT_AURA", "player"); for i=1,4 do Tick(0.11) end')
print('   terminó el efecto:', icd(), '| texto:', clean(L.eval('%s.groups.icd.pool.bars[1].rtext.text' % A_)))
draw(L, g, f'{OUT}/icd_espera.png', box=(330, 300, 1040, 700))
L.execute('for i=1,300 do Tick(0.11) end')
print('   después de 33 s:', icd())
# uno agregado a mano que aprende el tiempo
L.execute('ForeverHUD.Auras:AddCustom("Furia de ejemplo", "icd")')
L.execute('''local now = GetTime(); AURAS.player = { { name = "Furia de ejemplo", dur = 10, exp = now + 10, caster = "player" } }; Event("UNIT_AURA", "player"); for i=1,3 do Tick(0.11) end
  AURAS.player = {}; Event("UNIT_AURA", "player"); for i=1,3 do Tick(0.11) end''')
print('   a mano, tras el 1er proc:', icd())
L.execute('''for i=1,450 do Tick(0.11) end; local now = GetTime(); AURAS.player = { { name = "Furia de ejemplo", dur = 10, exp = now + 10, caster = "player" } }; Event("UNIT_AURA", "player"); for i=1,3 do Tick(0.11) end''')
print('   aprendido:', L.eval('(function() for _,e in ipairs(ForeverHUD.Auras.entries) do if e.name=="Furia de ejemplo" then return e.icdLearned end end end)()'))
L.execute('AURAS.player = {}; Event("UNIT_AURA", "player"); for i=1,3 do Tick(0.11) end')
# quitar el reconocido: no vuelve
L.execute('(function() for _,e in ipairs(ForeverHUD.Auras.entries) do if e.id==60229 then ForeverHUD.Auras:Remove(e) end end end)()')
L.execute('''local now = GetTime(); AURAS.player = { { name = "Grandeza", id = 60229, dur = 15, exp = now + 15, caster = "player" } }; Event("UNIT_AURA", "player"); for i=1,3 do Tick(0.11) end''')
print('   quitado y vuelve a saltar:', icd(), '| ignorado:', L.eval('ForeverHUD.db.aura.icdIgnore[60229]'))
# vista previa en el modo mover y pagina de cooldowns
L.execute('AURAS.player = {}; ForeverHUD.db.aura.icdIgnore[60229] = nil; ForeverHUD:SetMoveMode(true); for i=1,3 do Tick(0.11) end')
print('   modo mover:', icd())
draw(L, g, f'{OUT}/icd_mover.png', box=(330, 300, 1040, 700))
L.execute('ForeverHUD:SetMoveMode(false); for i=1,3 do Tick(0.11) end')
L.execute('ForeverHUD.Config:Open("cooldowns"); for i=1,3 do Tick(0.11) end')
draw(L, g, f'{OUT}/icd_config.png', box=(300, 60, 1065, 720), S=1.3)
print('TOTAL errores (con cooldowns internos):', len(allerr + report(L, g, 'cooldowns internos')))

# ----- (v1.60.1) la vista previa no queda prendida con la configuración cerrada -----
L, g = new_world('WARRIOR')
L.execute('ForeverHUD.Config:Open("auras"); for i=1,3 do Tick(0.11) end')
on1 = L.eval('ForeverHUD.Auras:PreviewOn()')
L.execute('ForeverHUDConfig:Hide(); for i=1,3 do Tick(0.11) end')
L.execute('ForeverHUD.Config:RefreshAll(); COMBAT = true; Event("PLAYER_REGEN_DISABLED"); for i=1,4 do Tick(0.11) end')
on2 = L.eval('ForeverHUD.Auras:PreviewOn()')
n = L.eval('(function() local n=0 for _,g in pairs(ForeverHUD.Auras.groups) do for _,it in ipairs(g.items) do if it.preview then n=n+1 end end end return n end)()')
print('vista previa con la página abierta:', on1, '| cerrada y refrescada:', on2, '| ítems de ejemplo:', n)
print('TOTAL errores (vista previa trabada):', len(allerr + report(L, g, 'vista previa trabada')) + (1 if on2 or n else 0))

# ----- (v1.61) abalorios de uso y cosas de ingeniería en la fila de cooldowns -----
L, g = new_world('ROGUE')
L.execute('''
  EQUIP = { [13] = "|Hitem:47131|h[Veredicto de la muerte]|h", [14] = "|Hitem:44253|h[Carta de la Luna Negra: Grandeza]|h",
            [10] = "|Hitem:47106:3604|h[Guantes]|h", [6] = "|Hitem:1|h[Cinturón]|h" }
  ITEMUSE = { [EQUIP[13]] = "Fuerza del paragón" }       -- abalorio de uso
  TIPUSE = { [10] = true }                                -- Aceleradores: solo en el tooltip
  ITEMCD = {}
  GetInventoryItemLink = function(_, s) return EQUIP[s] end
  GetItemSpell = function(link) return ITEMUSE[link] end
  GetInventoryItemTexture = function(_, s) return EQUIP[s] and ("Interface\\\\Icons\\\\slot" .. s) end
  GetInventoryItemCooldown = function(_, s) local c = ITEMCD[s]; if c then return c[1], c[2], 1 end return 0, 0, 1 end
  -- el tooltip de lectura ya se creó al entrar: se le dan los métodos de un GameTooltip
  local f = ForeverHUDUseTip
  local lines = {}
  f.ClearLines = function() lines = {} end
  f.SetOwner = function() end
  f.SetInventoryItem = function(_, u, s) lines = { "objeto" }; if TIPUSE[s] then lines[2] = "Uso: Aumenta tu índice de celeridad en 340 durante 12 s." end
    for i, t in ipairs(lines) do _G["ForeverHUDUseTipTextLeft" .. i] = { GetText = function() return t end } end end
  f.NumLines = function() return #lines end
  Event("UNIT_INVENTORY_CHANGED", "player"); for i=1,3 do Tick(0.11) end''')
L.execute('ForeverHUD.db.cdItemsWhere = "row"; ForeverHUD.Auras:BuildCooldowns()')
slots = lambda: [L.eval('ForeverHUD.Auras.activeCDs[%d].slot or false' % (i + 1)) for i in range(L.eval('#ForeverHUD.Auras.activeCDs'))]
print('fila de cooldowns (ranura de objeto o false = hechizo):', slots())
L.execute('ITEMCD[10] = { GetTime(), 60 }; Event("BAG_UPDATE_COOLDOWN"); for i=1,5 do Tick(0.11) end')
b = '(function() for _,b in ipairs(ForeverHUD.Auras.activeCDs) do if b.slot==10 then return b end end end)()'
print('   guantes usados:', L.eval(b + '.time.text'), '| gris:', L.eval(b + '.icon.desat'))
draw(L, g, f'{OUT}/cd_objetos.png', box=(330, 300, 1040, 700))
L.execute('ForeverHUD.db.cdItems = false; ForeverHUD.Auras:BuildCooldowns()')
print('   apagado:', slots())
L.execute('ForeverHUD.db.cdItems = true; ForeverHUD.Auras:BuildCooldowns(); ForeverHUD.Config:Open("cooldowns"); for i=1,3 do Tick(0.11) end')
draw(L, g, f'{OUT}/cd_objetos_config.png', box=(300, 60, 1065, 800), S=1.3)
print('TOTAL errores (con objetos en la fila):', len(allerr + report(L, g, 'objetos en la fila')))

# ----- (v1.61.1) objetos de uso en las barras de Abalorios y encantamientos (por defecto) -----
L.execute('ForeverHUDConfig:Hide(); ForeverHUD.db.cdItemsWhere = nil; ForeverHUD.Auras:BuildCooldowns(); COMBAT = nil; UNITS.target = nil; ITEMCD = {}; Event("BAG_UPDATE_COOLDOWN"); for i=1,4 do Tick(0.11) end')
bars = lambda: [(L.eval('ForeverHUD.Auras.groups.icd.items[%d].name' % (i + 1)), L.eval('ForeverHUD.Auras.groups.icd.items[%d].rise and "recargando" or (ForeverHUD.Auras.groups.icd.items[%d].rtext or "activo")' % (i + 1, i + 1))) for i in range(L.eval('#ForeverHUD.Auras.groups.icd.items'))]
print('barras, fuera de combate y todo listo:', bars(), '| fila:', L.eval('#ForeverHUD.Auras.activeCDs'))
L.execute('ITEMCD[13] = { GetTime(), 120 }; AURAS.player = { { name = "Fuerza del paragón", dur = 15, exp = GetTime() + 15, caster = "player" } }; Event("UNIT_AURA", "player"); Event("BAG_UPDATE_COOLDOWN"); for i=1,4 do Tick(0.11) end')
print('   usé el abalorio (fuera de combate):', bars())
L.execute('AURAS.player = {}; Event("UNIT_AURA", "player"); for i=1,4 do Tick(0.11) end')
print('   terminó su efecto:', bars())
L.execute('COMBAT = true; Event("PLAYER_REGEN_DISABLED"); for i=1,4 do Tick(0.11) end')
print('   en combate:', bars())
draw(L, g, f'{OUT}/cd_objetos_barras.png', box=(330, 300, 1040, 700))
L.execute('SlashCmdList.FOREVERHUD("abalorios")')
print('   comando:', [clean(p) for p in list(L.eval('PRINTS').values())[-5:]])
print('TOTAL errores (con objetos en las barras):', len(allerr + report(L, g, 'objetos en las barras')))

# ----- (v1.61.2) página Abalorios: elegir qué se muestra -----
L.execute('ForeverHUD.Auras:AddCustom("Furia de ejemplo", "icd"); ForeverHUD.Config:Open("trinkets"); for i=1,3 do Tick(0.11) end')
draw(L, g, f'{OUT}/abalorios_pagina.png', box=(300, 60, 1065, 800), S=1.3)
pg = '(function() for _,e in ipairs(ForeverHUD.Config.pages) do if e.key=="trinkets" then return e.page end; for _,sb in ipairs(e.subs or {}) do if sb.key=="trinkets" then return sb.page end end end end)()'
print('página abalorios, filas:', [clean(w.label.text) for w in L.eval(pg + '.widgets').values() if w.label and w.IsShown(w) and str(w.label.text) not in ('', 'None')][:6])
L.execute('ForeverHUD.db.cdItemHidden[47131] = true; ForeverHUD.Auras:BuildCooldowns(); ForeverHUD.Auras.dirty = true; for i=1,3 do Tick(0.11) end')
print('   sin el Veredicto:', bars())
L.execute('(function() for _,e in ipairs(ForeverHUD.Auras.all) do if e.name=="Furia de ejemplo" then ForeverHUD.Auras:SetField(e, "off", true) end end end)(); for i=1,3 do Tick(0.11) end')
print('   sin la Furia:', bars())
print('TOTAL errores (con la página de abalorios):', len(allerr + report(L, g, 'página abalorios')))

# ----- (v1.62) exportar e importar el armado -----
L, g = new_world('ROGUE')
A_ = 'ForeverHUD.Auras'
L.execute(A_ + ':AddCustom("Furia de ejemplo", "icd"); ' + A_ + ':NewGroup(); ForeverHUD.db.aura.groups.g1.label = "Mi grupo | con {raros}; y 100%"; ForeverHUD.db.cdSize = 30')
txt = L.eval(A_ + ':ExportText(true)')
print('texto exportado:', len(txt), 'caracteres,', txt.count('\n') + 1, 'renglones | empieza:', txt[:20], '| tiene "|":', '|' in txt)
L.execute('ForeverHUD.db.aura.groups.g1 = nil; ForeverHUD.db.aura.custom = {}; ForeverHUD.db.cdSize = 22; ' + A_ + ':Refresh()')
g.TXT = txt
print('   importar:', L.eval('{' + A_ + ':ImportText(TXT, true)}')[2])
print('   vuelve el grupo:', L.eval('ForeverHUD.db.aura.groups.g1 and ForeverHUD.db.aura.groups.g1.label'), '| auras propias:', L.eval('#ForeverHUD.db.aura.custom'), '| tamaño:', L.eval('ForeverHUD.db.cdSize'))
g.TXT2 = txt.replace('\n', '  \r\n ')
print('   con espacios y saltos al pegar:', L.eval('{' + A_ + ':ImportText(TXT2, true)}')[1])
g.TXT3 = txt[:-30]
print('   cortado:', L.eval('{' + A_ + ':ImportText(TXT3, true)}')[2])
print('   cualquier cosa:', L.eval('{' + A_ + ':ImportText("hola", true)}')[2])
L2, g2 = new_world('SHAMAN')
g2.TXT = txt
print('   en un chamán:', L2.eval('{ForeverHUD.Auras:ImportText(TXT, false)}')[2], '| grupo:', L2.eval('ForeverHUD.db.aura.groups.g1 and ForeverHUD.db.aura.groups.g1.label'))
allerr += report(L2, g2, 'importar en otra clase')
L.execute('ForeverHUD.Config:Open("auraexport"); for i=1,3 do Tick(0.11) end')
draw(L, g, f'{OUT}/exportar.png', box=(300, 60, 1065, 800), S=1.3)
print('TOTAL errores (con exportar e importar):', len(allerr + report(L, g, 'exportar e importar')))
