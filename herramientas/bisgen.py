# Genera ForeverHUD_BiS/Data (Lists, Sources, Faction).
# Uso: python3 herramientas/bisgen.py  (desde la carpeta del repositorio o cualquier otra)
#
# Fuentes:
#  - referencias/Bistooltip (MIT): listas BiS. Las fases PR, T9, T10 y RS salen de
#    Bistooltip_wowtbc_bislists.lua; T7 y T8, de Bistooltip_wowtbc_bislists_old.lua
#    (la version nueva ya no las trae).
#  - ForeverHUD_Dungeons/Data/Loot.lua (propio): que objeto cae de que jefe.
#  - referencias/AtlasLoot_WrathoftheLichKing (GPL v2) SOLO como referencia de hechos:
#    emblemas y su costo, conjuntos T7/T9/T10, reputaciones, JcJ, Conquista del Invierno,
#    botin de mundo. Se arma un texto propio en espanol; no se copia su tabla.
#  - Loot_Sources.lua de Bistooltip (MIT): respaldo para fichas de T7.
import re, sys, os, collections

R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')) + '/'
OUT = R + 'ForeverHUD_BiS/Data/'
def log(*a): print(*a, file=sys.stderr)
def rd(p): return open(R + p, encoding='utf-8').read()
def lstr(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

# ---------------------------------------------------------------- listas
def parse_lists(text):
    out = collections.OrderedDict()
    for line in text.splitlines():
        if not line.startswith('Bistooltip_wowtbc_bislists[') or 'slot_name' not in line:
            continue
        m = re.match(r'Bistooltip_wowtbc_bislists\["([^"]+)"\]\["([^"]+)"\]\["(\w+)"\]\[(\d+)\] = (.*)$', line)
        cls, spec, ph, idx, body = m.groups()
        slot = re.search(r'\["slot_name"\] = "([^"]+)"', body).group(1)
        enhs = re.findall(r'\["type"\] = "(\w+)", \["id"\] = (\d+)', body)
        rest = body[body.index('["enhs"]'):]
        items = [int(x) for x in re.findall(r'\[\d+\] = (\d+)(?=[, ])', rest)]
        out.setdefault(cls, collections.OrderedDict()).setdefault(spec, collections.OrderedDict()) \
           .setdefault(ph, []).append((int(idx), slot, [(t, int(i)) for t, i in enhs], items))
    return out

new = parse_lists(rd('referencias/Bistooltip/Bistooltip_wowtbc_bislists.lua'))
old = parse_lists(rd('referencias/Bistooltip/Bistooltip_wowtbc_bislists_old.lua'))
lists = collections.OrderedDict()
PH = ['PR', 'T7', 'T8', 'T9', 'T10', 'RS']
for cls, specs in new.items():
    for spec, phases in specs.items():
        merged = collections.OrderedDict()
        for ph in PH:
            if ph in phases and phases[ph]:
                merged[ph] = phases[ph]
            elif old.get(cls, {}).get(spec, {}).get(ph):
                merged[ph] = old[cls][spec][ph]
        lists.setdefault(cls, collections.OrderedDict())[spec] = merged
log('fases por spec:', {f'{c}/{s}': list(p) for c, v in lists.items() for s, p in v.items() if len(p) < 6})

allids = set()
for c in lists.values():
    for s in c.values():
        for p in s.values():
            for row in p: allids.update(row[3])

# ---------------------------------------------------------------- origen: botin propio
inst = rd('ForeverHUD_Dungeons/Data/Instances.lua')
iname = dict(re.findall(r'key = "(\w+)",\s*kind = "\w+", name = "([^"]+)"', inst))
dun = rd('ForeverHUD_Dungeons/Data/Dungeons.lua') + rd('ForeverHUD_Dungeons/Data/Raids.lua')
bosses = {}
for m in re.finditer(r'D\.data\.(\w+) = \{\s*bosses = \{(.*?)\n    \},', dun, re.S):
    bosses[m.group(1)] = [re.search(r'name = "([^"]+)"', l).group(1)
                          for l in m.group(2).split('\n') if l.strip().startswith('{')]
loot = rd('ForeverHUD_Dungeons/Data/Loot.lua')
itemname = {int(i): n for i, n in re.findall(r'D\.items\[(\d+)\] = "[^|]*\|[^|]*\|([^"]*)"', loot)}
drops = collections.defaultdict(list)   # id -> [(inst, boss, dif)]
for m in re.finditer(r'D\.loot\.(\w+) = \{\n(.*?)\n\}', loot, re.S):
    key = m.group(1)
    rows = [l for l in m.group(2).split('\n') if l.strip().startswith('{')]
    for bi, line in enumerate(rows):
        b = bosses.get(key, [])
        bname = b[bi] if bi < len(b) else '?'
        for dif, ids in re.findall(r'\["([\w-]+)"\] = \{([^}]*)\}', line):
            for i in re.findall(r'\d+', ids):
                drops[int(i)].append((key, bname, dif))

DIF = {'N': 'normal', 'H': 'heroico', '10': '10', '25': '25', '10H': '10 heroico', '25H': '25 heroico'}
def drop_text(i):
    by = collections.OrderedDict()
    for k, b, dif in drops[i]:
        fac = ''
        if dif.endswith('-A') or dif.endswith('-H'):
            fac = ' Alianza' if dif.endswith('-A') else ' Horda'
            dif = dif[:-2]
        by.setdefault((b, iname.get(k, k)), []).append(DIF.get(dif, dif) + fac)
    return '; '.join('%s, %s (%s)' % (b, n, ', '.join(dict.fromkeys(d))) for (b, n), d in by.items())

# ---------------------------------------------------------------- origen: AtlasLoot (hechos)
al = rd('referencias/AtlasLoot_WrathoftheLichKing/wrathofthelichking.lua')
tables = re.findall(r'AtlasLoot_Data\["(\w+)"\] = \{(.*?)\n\t\};', al, re.S)
COST = {
    'eofheroism': ('emblema de heroísmo', 'emblemas de heroísmo'),
    'eofvalor': ('emblema de valor', 'emblemas de valor'),
    'eofconquest': ('emblema de conquista', 'emblemas de conquista'),
    'eoftriumph': ('emblema de triunfo', 'emblemas de triunfo'),
    'eoffrost': ('emblema de escarcha', 'emblemas de escarcha'),
    'trophyofthecrusade': ('Trofeo de la Cruzada', 'Trofeos de la Cruzada'),
    'champseal': ('sello de campeón', 'sellos de campeón'),
    'wintergraspmark': ('marca de honor de Conquista del Invierno', 'marcas de honor de Conquista del Invierno'),
    'wintergrasp': ('fragmento de piedra', 'fragmentos de piedra'),
    'faction': ('punto de honor', 'puntos de honor'),
    'arena': ('punto de arena', 'puntos de arena'),
}
def cost_text(c):
    c = c.strip()
    if not c: return ''
    parts = []
    req = re.search(r'#reqrating# (\d+)', c)
    c = re.sub(r'#reqrating# \d+', '', c)
    for n, k in re.findall(r'(\d+) #(\w+)#', c):
        if k in COST:
            n = int(n)
            parts.append('%d %s' % (n, COST[k][0] if n == 1 else COST[k][1]))
    t = ' + '.join(parts)
    if req: t += ' (índice %s)' % req.group(1)
    return t

REP_LEVEL = {'r1': 'neutral', 'r2': 'amistoso', 'r3': 'honorable', 'r4': 'reverenciado', 'r5': 'exaltado'}
FACTIONS = {
    'ArgentCrusade': 'Cruzada Argenta', 'AshenVerdict': 'El Veredicto Cinéreo', 'KirinTor': 'Kirin Tor',
    'KnightsoftheEbonBlade': 'Caballeros de la Espada de Ébano', 'TheSonsofHodir': 'Los Hijos de Hodir',
    'TheWyrmrestAccord': 'El Acuerdo del Reposo del Dragón', 'AllianceVanguard': 'Vanguardia de la Alianza',
    'HordeExpedition': 'Expedición de la Horda', 'FrenzyheartTribe': 'Tribu Corazón Frenético',
    'TheOracles': 'Los Oráculos', 'TheKaluak': "Los Kalu'ak", 'WinterfinRetreat': 'Retiro Aleta Invernal',
}
T7BOSS = {"Kel'Thuzad": "Kel'Thuzad", 'Loatheb': 'Loatheb', 'The Four Horsemen': 'Los Cuatro Jinetes',
          'Sartharion': 'Sartharion', 'Thaddius': 'Thaddius'}
TRASH = {'Naxx80Trash': 'trash de Naxxramas (10)', 'Naxx80Trash25Man': 'trash de Naxxramas (25)',
         'UlduarTrash': 'trash de Ulduar (10)', 'UlduarTrash25Man': 'trash de Ulduar (25)',
         'ICCTrash25Man': 'trash de la Ciudadela (25)'}

alsrc = {}
repinfo = {}  # id -> (faccion, 'r2'..'r5')
def put(i, t):
    if i not in alsrc and t: alsrc[i] = t

for name, body in tables:
    entries = re.findall(r'\{ ?(\d+), (\d+), "[^"]*", "([^"]*)", ("[^"]*"(?:\.\.[^,}]*)?|[^,}]*)(?:, "([^"]*)")? ?\}', body)
    header = ''
    for pos, iid, title, desc, cost in entries:
        iid, pos = int(iid), int(pos)
        if iid == 0:
            header = title + ' ' + desc
            continue
        ct = cost_text(cost or '')
        base = re.sub(r'\d+$', '', name)
        if name.startswith('Emblemof'):
            put(iid, 'Emblemas: ' + ct if ct else 'Vendedor de emblemas')
        elif name.startswith('Naxx') and not name.startswith('Naxx80'):
            # Naxx<Clase>: conjuntos T7 y T8, con el jefe que da la ficha
            tier = 'T8' if 'Tier 8' in header else 'T7'
            size = '25' if '25 Man' in header else '10'
            b = re.search(r'BabbleBoss(?:\["([^"]+)"\]|\.(\w+))', desc)
            boss = (b.group(1) or b.group(2)) if b else '?'
            boss = T7BOSS.get(boss, boss)
            where = 'Ulduar' if tier == 'T8' else ('El Sagrario Obsidiana' if boss == 'Sartharion' else 'Naxxramas')
            put(iid, 'Conjunto %s: ficha de %s, %s (%s)' % (tier, boss, where, size))
        elif re.match(r'T9\w+_[AH]$', name):
            fac = ' (Alianza)' if name.endswith('_A') else ' (Horda)'
            if ct:
                put(iid, 'Conjunto T9' + fac + ': ' + ct)
            else:
                put(iid, 'Conjunto T9' + fac + ': Regalía del Gran Cruzado (Prueba del Gran Cruzado 25 heroico)')
        elif name.startswith('T10'):
            if ct:
                put(iid, 'Conjunto T10: ' + ct)
            elif pos < 16:
                put(iid, 'Conjunto T10 mejorado: pieza base + Marca de santificación (Ciudadela 10 heroico o 25)')
            else:
                put(iid, 'Conjunto T10 heroico: pieza mejorada + Marca de santificación heroica (Ciudadela 25 heroico)')
        elif base in FACTIONS:
            lv = re.search(r'#(r\d)#', desc) or re.search(r'#(r\d)#', header)
            if lv and iid not in repinfo: repinfo[iid] = (base, lv.group(1))
            put(iid, 'Reputación: %s%s' % (FACTIONS[base], (', ' + REP_LEVEL.get(lv.group(1), '')) if lv else ''))
        elif name.startswith('PvP80') or name.startswith('WrathfulGladiator'):
            put(iid, 'JcJ: ' + ct if ct else 'JcJ (vendedor de honor o arena)')
        elif name.startswith('LakeWintergrasp'):
            put(iid, 'Conquista del Invierno: ' + ct if ct else 'Conquista del Invierno')
        elif name == 'WorldEpicsWrath1':
            put(iid, 'Botín de mundo (Rasganorte, sale de cualquier criatura)')
        elif name in TRASH:
            put(iid, 'Botín de ' + TRASH[name])
        elif name == 'Legendaries':
            put(iid, 'Legendaria')

# ---------------------------------------------------------------- salida: Lists.lua
CLS = {'Death knight': 'DEATHKNIGHT', 'Druid': 'DRUID', 'Hunter': 'HUNTER', 'Mage': 'MAGE', 'Paladin': 'PALADIN',
       'Priest': 'PRIEST', 'Rogue': 'ROGUE', 'Shaman': 'SHAMAN', 'Warlock': 'WARLOCK', 'Warrior': 'WARRIOR'}
SPEC_ES = {'Blood tank': 'Sangre (tanque)', 'Frost': 'Escarcha', 'Unholy': 'Profano', 'Blood dps': 'Sangre (DPS)',
           'Balance': 'Equilibrio', 'Feral tank': 'Feral (tanque)', 'Feral dps': 'Feral (DPS)', 'Restoration': 'Restauración',
           'Beast mastery': 'Bestias', 'Marksmanship': 'Puntería', 'Survival': 'Supervivencia',
           'Arcane': 'Arcano', 'Fire': 'Fuego', 'Fire FFB': 'Fuego de Escarcha',
           'Holy': 'Sagrado', 'Protection': 'Protección', 'Retribution': 'Reprensión',
           'Discipline': 'Disciplina', 'Shadow': 'Sombra', 'Assassination': 'Asesinato', 'Combat': 'Combate',
           'Elemental': 'Elemental', 'Enhancement': 'Mejora', 'Affliction': 'Aflicción', 'Demonology': 'Demonología',
           'Destruction': 'Destrucción', 'Arms': 'Armas', 'Fury': 'Furia'}
cl = rd('referencias/Bistooltip/Bistooltip_classes.lua')
icons = {}
for m in re.finditer(r'\["([^"]+)"\] = \{\n(.*?)\n    \}', cl, re.S):
    for k, v in re.findall(r'\["([^"]+)"\] = "([^"]+)"', m.group(2)):
        icons[(m.group(1), k)] = v.replace('\\\\', '\\')
SLOT_ES = {'Head': 'Cabeza', 'Neck': 'Cuello', 'Shoulder': 'Hombros', 'Back': 'Espalda', 'Chest': 'Pecho',
           'Wrist': 'Muñecas', 'Hands': 'Manos', 'Waist': 'Cintura', 'Legs': 'Piernas', 'Feet': 'Pies',
           'Finger': 'Anillo', 'Trinket': 'Abalorio', 'Weapon': 'Arma', 'Weapon 1h': 'Arma (una mano)',
           'Weapon 2h': 'Arma (dos manos)', 'Off hand': 'Mano izquierda', 'Ranged': 'A distancia', 'Relic': 'Reliquia',
           'Main hand': 'Mano derecha'}
unk = {r[1] for c in lists.values() for s in c.values() for p in s.values() for r in p} - set(SLOT_ES)
if unk: log('RANURAS SIN TRADUCIR', unk)
def key(s): return re.sub(r'[^a-z]', '', s.lower())

out = ['-- ForeverHUD_BiS - Data\\Lists.lua',
       '-- Listas BiS de WotLK por clase, spec y fase. Datos de Bistooltip',
       '-- (v1.0.0-3.3.5a, Copyright (c) 2023 Hellixoid, licencia MIT; ver LICENSE-Bistooltip.txt),',
       '-- pasados a un formato propio con los nombres en español. T7 y T8 salen de la versión',
       '-- anterior de sus listas (la nueva ya no las trae).',
       '--   B.classes = { { class = token, specs = { { key, name, icon }, ... } }, ... }',
       '--   B.lists[clase][spec][fase] = { { ranura, { id1 (BiS), id2 (alt. 2), ... }, mejoras }, ... }',
       '--   mejoras: la primera es el encantamiento; "i<id>" objeto, "s<id>" hechizo, 0 nada',
       '-- Archivo generado con herramientas/bisgen.py: no editar a mano.', '',
       'local B = ForeverHUDBiS', 'B.phases = { "PR", "T7", "T8", "T9", "T10", "RS" }', 'B.classes = {']
for cname, specs in lists.items():
    out.append('    { class = "%s", specs = {' % CLS[cname])
    for sname in specs:
        out.append('        { key = "%s", name = %s, icon = %s },' % (key(sname), lstr(SPEC_ES[sname]),
                   lstr(icons.get((cname, sname), 'Interface\\Icons\\INV_Misc_QuestionMark'))))
    out.append('    } },')
out.append('}')
out.append('B.lists = {}')
for cname, specs in lists.items():
    t = CLS[cname]
    out.append('B.lists.%s = {}' % t)
    for sname, phases in specs.items():
        out.append('B.lists.%s.%s = {}' % (t, key(sname)))
        for ph, rows in phases.items():
            out.append('B.lists.%s.%s.%s = {' % (t, key(sname), ph))
            for idx, slot, enh, items in sorted(rows):
                e = ', '.join(('"%s%d"' % (ty[0], i)) if ty != 'none' else '0' for ty, i in enh)
                out.append('    { %s, { %s }, { %s } },' % (lstr(SLOT_ES[slot]), ', '.join(map(str, items)), e))
            out.append('}')
os.makedirs(OUT, exist_ok=True)
open(OUT + 'Lists.lua', 'w', encoding='utf-8', newline='\r\n').write('\n'.join(out) + '\n')

# ---------------------------------------------------------------- salida: Sources.lua
ls = rd('referencias/Bistooltip/Loot_Sources.lua')
lsrc = {}
for m in re.finditer(r'\n    \["([^"]+)"\] = \{(.*?)\n    \},', ls, re.S):
    for b, ids in re.findall(r'\["([^"]+)"\] = \{([^}]*)\}', m.group(2)):
        for i in re.findall(r'\d+', ids): lsrc.setdefault(int(i), (m.group(1), b))

# Origen consultado en Wowhead para lo que no esta en las referencias (herramientas/wowhead_origen.txt)
ZONE = {3457: 'Karazhan', 3923: 'Guarida de Gruul', 3607: 'Caverna Santuario Serpiente', 3606: 'Monte Hyjal',
        3959: 'Templo Oscuro', 3805: "Zul'Aman", 4075: 'Meseta de La Fuente del Sol', 4080: "Isla de Quel'Danas",
        4100: 'La Matanza de Stratholme', 206: 'Fortaleza de Utgarde', 4277: 'Azjol-Nerub', 4228: 'El Oculus',
        1196: 'Pináculo de Utgarde', 4264: 'Cámaras de Piedra', 4196: "Fortaleza de Drak'Tharon",
        4272: 'Cámaras de Relámpagos', 4415: 'El Bastión Violeta', 3456: 'Naxxramas', 4395: 'Dalaran',
        4273: 'Ulduar', 67: 'Las Cumbres Tormentosas', 3537: 'Tundra Boreal'}
RAID10_25 = {3456, 4273}
PROF = {164: 'Herrería', 165: 'Peletería', 197: 'Sastrería', 202: 'Ingeniería', 755: 'Joyería',
        773: 'Inscripción', 171: 'Alquimia', 333: 'Encantamiento'}
def wh_text(src_codes, more):
    out = []
    for ent in [e for e in more.split(';') if e.strip()]:
        f = (ent.split(',') + [''] * 6)[:6]
        t, ti, n, z, sk, dd = f
        z = int(z) if z.strip().isdigit() else None
        zone = ZONE.get(z, '')
        dif = ''
        if dd.strip():
            d = int(dd)
            if z in RAID10_25: dif = {1: ' (10)', 2: ' (25)'}.get(d, '')
            elif d == -2: dif = ' (heroico)'
            elif d == -1: dif = ' (normal)'
        if t == '6' and sk.strip():
            out.append('Profesión: ' + PROF.get(int(sk), 'profesión'))
        elif t == '5':
            out.append('Misión: ' + n + ' (nombre en inglés)')
        elif t == '3':
            out.append('Sale de: ' + n)
        elif t == '1' and ti.strip() and int(ti) >= 100000:
            continue  # vendedor de versiones nuevas del juego
        elif t == '1' and '5' in src_codes:
            out.append('Vendedor: %s%s' % (n, (', ' + zone) if zone else ''))
        elif t == '1':
            out.append('%s, %s%s' % (n, zone or '?', dif))
        elif zone:
            out.append('Botín en %s%s (trash o varios jefes)' % (zone, dif))
    if not out and '2' in src_codes:
        out.append('Botín (sin más datos)')
    return '; '.join(dict.fromkeys(out))
wh = {}
for line in open(R + 'herramientas/wowhead_origen.txt', encoding='utf-8'):
    if line.startswith('#') or not line.strip(): continue
    parts = line.rstrip('\n').split('|')
    i, codes, more = int(parts[0]), parts[2], parts[3] if len(parts) > 3 else ''
    t = wh_text(codes, more)
    if t: wh[i] = t

src, kinds = {}, collections.Counter()
for i in sorted(allids):
    parts = []
    if i in drops:
        parts.append(drop_text(i)); kinds['botín'] += 1
    if i in alsrc:
        parts.append(alsrc[i]); kinds['atlasloot'] += 1
    if not parts and i in lsrc:
        z, b = lsrc[i]
        if z.startswith('Tier 7 Tokens'):
            t = 'Conjunto T7: ficha de %s, Naxxramas (%s)' % (T7BOSS.get(b, b), '25' if '25' in z else '10')
        elif z.startswith('Trial of the Crusader'):
            t = 'Prueba del Gran Cruzado (%s): %s' % ('25' if '(25)' in z else '10', b)
        elif z == 'Level 80 Honor PVP':
            t = 'JcJ: vendedor de honor'
        elif z.startswith('Arena Season'):
            t = 'Arena, temporada ' + z.split()[-1]
        elif z == 'Tier 6 Tokens':
            t = 'Conjunto T6 (TBC): ficha de ' + b
        elif z == 'Heroic Mode Tokens':
            t = 'Insignias de justicia (TBC): ' + b
        else:
            t = '%s: %s' % (z, b)
        parts.append(t)
        kinds['bistooltip'] += 1
    if not parts and i in wh:
        parts.append(wh[i]); kinds['wowhead'] += 1
    if parts:
        src[i] = '; '.join(parts)
log('objetos BiS:', len(allids), 'con origen:', len(src), dict(kinds))
lines = ['-- ForeverHUD_BiS - Data\\Sources.lua',
         '-- Dónde se consigue cada objeto de las listas BiS: jefe, instancia y dificultad (del botín',
         '-- de ForeverHUD_Dungeons), emblemas y su costo, conjuntos, reputación, JcJ y Conquista del',
         '-- Invierno. Hechos tomados de AtlasLoot_WrathoftheLichKing (GPL v2) solo como referencia,',
         '-- con texto propio; fichas de T7 también de Loot_Sources.lua de Bistooltip (MIT).',
         '-- Archivo generado con herramientas/bisgen.py: no editar a mano.', '',
         'local B = ForeverHUDBiS', 'B.src = {']
for i, t in src.items(): lines.append('    [%d] = %s,' % (i, lstr(t)))
lines.append('}')
open(OUT + 'Sources.lua', 'w', encoding='utf-8', newline='\r\n').write('\n'.join(lines) + '\n')
missing = sorted(allids - set(src))
open('/tmp/bis_missing.txt', 'w').write('\n'.join(map(str, missing)))

# ---------------------------------------------------------------- salida: Faction.lua
fa = rd('referencias/Bistooltip/Bistooltip_horde_to_ali.lua')
pairs_ = re.findall(r'\[(\d+)\] = (\d+);', fa)
fl = ['-- ForeverHUD_BiS - Data\\Faction.lua',
      '-- Objetos equivalentes de Horda y Alianza (Prueba del Cruzado, etc.), de',
      '-- Bistooltip_horde_to_ali.lua (MIT). Archivo generado con herramientas/bisgen.py.', '',
      'local B = ForeverHUDBiS', 'B.faction = {']
for h, a in pairs_: fl.append('    [%s] = %s, [%s] = %s,' % (h, a, a, h))
fl.append('}')
open(OUT + 'Faction.lua', 'w', encoding='utf-8', newline='\r\n').write('\n'.join(fl) + '\n')
# ---------------------------------------------------------------- salida: Reps.lua
# Arcanos de cabeza e inscripciones de hombros que recomiendan las listas: AtlasLoot trae otros
# IDs para estos encantamientos, asi que van a mano (datos fijos de WotLK).
ENH_REP = {44871: ('TheSonsofHodir', 'r5'), 44872: ('TheSonsofHodir', 'r5'), 44874: ('TheSonsofHodir', 'r5'),
           44877: ('KirinTor', 'r4'), 44876: ('TheWyrmrestAccord', 'r4'),
           44878: ('ArgentCrusade', 'r4'), 44879: ('KnightsoftheEbonBlade', 'r4')}
FAC_EN = {'ArgentCrusade': 'Argent Crusade', 'AshenVerdict': 'The Ashen Verdict', 'KirinTor': 'Kirin Tor',
          'KnightsoftheEbonBlade': 'Knights of the Ebon Blade', 'TheSonsofHodir': 'The Sons of Hodir',
          'TheWyrmrestAccord': 'The Wyrmrest Accord', 'AllianceVanguard': 'Alliance Vanguard',
          'HordeExpedition': 'Horde Expedition', 'FrenzyheartTribe': 'Frenzyheart Tribe',
          'TheOracles': 'The Oracles', 'TheKaluak': "The Kalu'ak", 'WinterfinRetreat': 'Winterfin Retreat'}
STAND = {'r1': 4, 'r2': 5, 'r3': 6, 'r4': 7, 'r5': 8}
enhids = set()
for c in lists.values():
    for sp in c.values():
        for p in sp.values():
            for row in p:
                for ty, i in row[2]:
                    if ty == 'item': enhids.add(i)
reps = {}
for i in sorted(allids | enhids):
    r = ENH_REP.get(i) or repinfo.get(i)
    if r: reps[i] = r
used = sorted({f for f, _ in reps.values()})
rl = ['-- ForeverHUD_BiS - Data\\Reps.lua',
      '-- Reputacion que pide cada objeto de las listas BiS (y los arcanos e inscripciones',
      '-- recomendados). Hechos de AtlasLoot_WrathoftheLichKing (solo referencia) y datos fijos de WotLK.',
      '--   B.factions[clave] = { nombre en español, nombre en inglés } (se buscan en tu panel de reputación)',
      '--   B.rep[id] = "clave:nivel" (5 amistoso, 6 honorable, 7 reverenciado, 8 exaltado)',
      '-- Archivo generado con herramientas/bisgen.py: no editar a mano.', '',
      'local B = ForeverHUDBiS', 'B.factions = {']
for f in used: rl.append('    %s = { %s, %s },' % (f, lstr(FACTIONS[f]), lstr(FAC_EN[f])))
rl.append('}')
rl.append('B.rep = {')
for i, (f, lv) in reps.items(): rl.append('    [%d] = "%s:%d",' % (i, f, STAND[lv]))
rl.append('}')
open(OUT + 'Reps.lua', 'w', encoding='utf-8', newline='\r\n').write('\n'.join(rl) + '\n')
log('reputacion:', len(reps), 'objetos,', len(used), 'facciones')
log('listo')
