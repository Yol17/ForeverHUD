# Genera ForeverHUD_BiS/Data (Lists, Sources, Faction) a partir de referencias/Bistooltip (MIT)
# y del botín de ForeverHUD_Dungeons. Uso: python3 herramientas/bisgen.py (desde cualquier carpeta).
import re,json,sys,collections
R='/home/claude/foreverhud/'
bis=open(R+'referencias/Bistooltip/Bistooltip_wowtbc_bislists.lua',encoding='utf-8').read()
# lists
pat=re.compile(r'Bistooltip_wowtbc_bislists\["([^"]+)"\]\["([^"]+)"\]\["(\w+)"\]\[(\d+)\] = \{ \["slot_name"\] = "([^"]+)", \["enhs"\] = \{(.*?)\}\s*\}?,((?: \[\d+\] = \d+,?)*) \}')
lists=collections.OrderedDict()
n=0
for line in bis.splitlines():
    if not line.startswith('Bistooltip_wowtbc_bislists[') or 'slot_name' not in line: continue
    m=re.match(r'Bistooltip_wowtbc_bislists\["([^"]+)"\]\["([^"]+)"\]\["(\w+)"\]\[(\d+)\] = (.*)$',line)
    cls,spec,ph,idx,body=m.groups()
    slot=re.search(r'\["slot_name"\] = "([^"]+)"',body).group(1)
    enh_part=re.search(r'\["enhs"\] = \{(.*?)\}\s*\},|\["enhs"\] = \{ \},',body)
    enhs=re.findall(r'\["type"\] = "(\w+)", \["id"\] = (\d+)',body)
    # ids: after enhs
    rest=body[body.index('["enhs"]'):]
    # strip enhs block: find items " [n] = id" not inside braces with type
    items=[int(x) for k,x in re.findall(r'\[(\d+)\] = (\d+)(?=[, ])',rest) ]
    lists.setdefault(cls,collections.OrderedDict()).setdefault(spec,collections.OrderedDict()).setdefault(ph,[]).append((int(idx),slot,[(t,int(i)) for t,i in enhs],items))
    n+=1
print('rows',n,file=sys.stderr)
json.dump(lists,open('/tmp/bis.json','w'),indent=0)

# ---- fuentes: Loot.lua propio
dun=open(R+'ForeverHUD_Dungeons/Data/Dungeons.lua',encoding='utf-8').read()+open(R+'ForeverHUD_Dungeons/Data/Raids.lua',encoding='utf-8').read()
inst=open(R+'ForeverHUD_Dungeons/Data/Instances.lua',encoding='utf-8').read()
iname=dict(re.findall(r'key = "(\w+)",\s*kind = "\w+", name = "([^"]+)"',inst))
bosses={}
for m in re.finditer(r'D\.data\.(\w+) = \{\s*bosses = \{(.*?)\n    \},',dun,re.S):
    bosses[m.group(1)]=[re.search(r'name = "([^"]+)"',l).group(1) for l in m.group(2).split('\n') if l.strip().startswith('{')]
loot=open(R+'ForeverHUD_Dungeons/Data/Loot.lua',encoding='utf-8').read()
src=collections.defaultdict(list)
for m in re.finditer(r'D\.loot\.(\w+) = \{\n(.*?)\n\}',loot,re.S):
    key=m.group(1)
    for bi,line in enumerate([l for l in m.group(2).split('\n') if l.strip().startswith('{')]):
        bname=bosses.get(key,[])
        bname=bname[bi] if bi<len(bname) else '?'
        for dif,ids in re.findall(r'\["([\w-]+)"\] = \{([^}]*)\}',line):
            for i in re.findall(r'\d+',ids):
                src[int(i)].append((key,bi,dif))
print('src items',len(src),file=sys.stderr)
allids=set()
for c in lists.values():
    for s in c.values():
        for p in s.values():
            for row in p: allids.update(row[3])
cov=sum(1 for i in allids if i in src)
print('bis ids',len(allids),'with source',cov,file=sys.stderr)
missing=[i for i in allids if i not in src]
ls=open(R+'referencias/Bistooltip/Loot_Sources.lua',encoding='utf-8').read()
lsrc={}
zone=None
for line in ls.splitlines():
    m=re.match(r'\s{4}\["([^"]+)"\] = \{\s*$',line)
    if m: zone=m.group(1);continue
for m in re.finditer(r'\n    \["([^"]+)"\] = \{(.*?)\n    \},',ls,re.S):
    z=m.group(1)
    for b,ids in re.findall(r'\["([^"]+)"\] = \{([^}]*)\}',m.group(2)):
        for i in re.findall(r'\d+',ids): lsrc.setdefault(int(i),(z,b))
c2=sum(1 for i in missing if i in lsrc)
print('missing',len(missing),'in Loot_Sources',c2,file=sys.stderr)
print(collections.Counter(lsrc[i][0] for i in missing if i in lsrc).most_common(40),file=sys.stderr)

# ---------- salida ----------
CLS={'Death knight':'DEATHKNIGHT','Druid':'DRUID','Hunter':'HUNTER','Mage':'MAGE','Paladin':'PALADIN','Priest':'PRIEST','Rogue':'ROGUE','Shaman':'SHAMAN','Warlock':'WARLOCK','Warrior':'WARRIOR'}
SPEC_ES={'Blood tank':'Sangre (tanque)','Frost':'Escarcha','Unholy':'Profano','Blood dps':'Sangre (DPS)',
'Balance':'Equilibrio','Feral tank':'Feral (tanque)','Feral dps':'Feral (DPS)','Restoration':'Restauración',
'Beast mastery':'Bestias','Marksmanship':'Puntería','Survival':'Supervivencia',
'Arcane':'Arcano','Fire':'Fuego','Fire FFB':'Fuego de Escarcha',
'Holy':'Sagrado','Protection':'Protección','Retribution':'Reprensión',
'Discipline':'Disciplina','Shadow':'Sombra','Assassination':'Asesinato','Combat':'Combate',
'Elemental':'Elemental','Enhancement':'Mejora','Affliction':'Aflicción','Demonology':'Demonología','Destruction':'Destrucción',
'Arms':'Armas','Fury':'Furia'}
# icono por spec (de Bistooltip_classes.lua)
cl=open(R+'referencias/Bistooltip/Bistooltip_classes.lua',encoding='utf-8').read()
icons={}
for m in re.finditer(r'\["([^"]+)"\] = \{\n(.*?)\n    \}',cl,re.S):
    for k,v in re.findall(r'\["([^"]+)"\] = "([^"]+)"',m.group(2)): icons[(m.group(1),k)]=v.replace('\\\\','\\')
SLOT_ES={'Head':'Cabeza','Neck':'Cuello','Shoulder':'Hombros','Back':'Espalda','Chest':'Pecho','Wrist':'Muñecas','Hands':'Manos','Waist':'Cintura','Legs':'Piernas','Feet':'Pies','Finger':'Anillo','Trinket':'Abalorio','Weapon':'Arma','Weapon 1h':'Arma (una mano)','Weapon 2h':'Arma (dos manos)','Off hand':'Mano izquierda','Ranged':'A distancia','Relic':'Reliquia','Main hand':'Mano derecha','Ranged/Relic':'A distancia/Reliquia','Totem':'Tótem','Idol':'Ídolo','Libram':'Tratado','Sigil':'Sigilo','Wand':'Varita','Ring':'Anillo'}
slots=collections.Counter(r[1] for c in lists.values() for s in c.values() for p in s.values() for r in p)
unk=[s for s in slots if s not in SLOT_ES]
if unk: print('SLOTS SIN TRADUCIR',unk,file=sys.stderr)
def key(s): return re.sub(r'[^a-z]','',s.lower())
def lstr(s): return '"'+s.replace('\\','\\\\').replace('"','\\"')+'"'
out=['-- ForeverHUD_BiS - Data\\Lists.lua',
'-- Listas BiS de WotLK por clase, spec y fase. Datos de Bistooltip',
'-- (v1.0.0-3.3.5a, Copyright (c) 2023 Hellixoid, licencia MIT; ver LICENSE-Bistooltip.txt),',
'-- pasados a un formato propio con los nombres en español.',
'--   B.classes = { { class = token, specs = { { key, name, icon }, ... } }, ... }',
'--   B.lists[clase][spec][fase] = { { ranura, { id1 (BiS), id2 (alt. 2), ... }, mejoras }, ... }',
'--   mejoras: "i<id>" objeto (gema o encantamiento), "s<id>" hechizo (encantamiento), 0 nada',
'-- Archivo generado: no editar a mano.','',
'local B = ForeverHUDBiS','B.phases = { "PR", "T7", "T8", "T9", "T10", "RS" }','B.classes = {']
for cname,specs in lists.items():
    out.append('    { class = "%s", specs = {'%CLS[cname])
    for sname in specs:
        out.append('        { key = "%s", name = %s, icon = %s },'%(key(sname),lstr(SPEC_ES[sname]),lstr(icons.get((cname,sname),'Interface\\Icons\\INV_Misc_QuestionMark'))))
    out.append('    } },')
out.append('}')
out.append('B.lists = {}')
for cname,specs in lists.items():
    t=CLS[cname]
    out.append('B.lists.%s = {}'%t)
    for sname,phases in specs.items():
        out.append('B.lists.%s.%s = {}'%(t,key(sname)))
        for ph,rows in phases.items():
            out.append('B.lists.%s.%s.%s = {'%(t,key(sname),ph))
            for idx,slot,enh,items in sorted(rows):
                e=', '.join(('"%s%d"'%(ty[0],i)) if ty!='none' else '0' for ty,i in enh)
                out.append('    { %s, { %s }, { %s } },'%(lstr(SLOT_ES[slot]),', '.join(map(str,items)),e))
            out.append('}')
import os
os.makedirs(R+'ForeverHUD_BiS/Data',exist_ok=True)
open(R+'ForeverHUD_BiS/Data/Lists.lua','w',encoding='utf-8',newline='\r\n').write('\n'.join(out)+'\n')

# fuentes
DIF={'N':'normal','H':'heroico','10':'10','25':'25','10H':'10 heroico','25H':'25 heroico'}
short={}
lines=['-- ForeverHUD_BiS - Data\\Sources.lua','-- Dónde cae cada objeto de las listas BiS: jefe, instancia y dificultad.',
'-- Sale del botín de ForeverHUD_Dungeons (Data\\Loot.lua) y, para JcJ y fichas de T7,',
'-- de Loot_Sources.lua de Bistooltip (MIT). Archivo generado: no editar a mano.','',
'local B = ForeverHUDBiS','B.src = {}']
FALL={'Level 80 Honor PVP':'JcJ (puntos de honor)','Tier 7 Tokens (10)':'Ficha de T7, Naxxramas 10','Tier 7 Tokens (25)':'Ficha de T7, Naxxramas 25'}
for s in range(5,9): FALL['Arena Season %d'%s]='Arena, temporada %d'%s
nsrc=0
for i in sorted(allids):
    if i in src:
        by=collections.OrderedDict()
        for k,bi,dif in src[i]:
            b=bosses.get(k,[]); b=b[bi] if bi<len(b) else '?'
            fac=''
            if dif.endswith('-A') or dif.endswith('-H'): fac=' Alianza' if dif.endswith('-A') else ' Horda'; dif=dif[:-2]
            by.setdefault((b,iname.get(k,k)),[]).append(DIF.get(dif,dif)+fac)
        txt='; '.join('%s, %s (%s)'%(b,n,', '.join(dict.fromkeys(d))) for (b,n),d in by.items())
        lines.append('B.src[%d] = %s'%(i,lstr(txt))); nsrc+=1
    elif i in lsrc and lsrc[i][0] in FALL:
        z,b=lsrc[i]
        txt=FALL[z]+((', '+b) if z.startswith('Tier') else '')
        lines.append('B.src[%d] = %s'%(i,lstr(txt))); nsrc+=1
open(R+'ForeverHUD_BiS/Data/Sources.lua','w',encoding='utf-8',newline='\r\n').write('\n'.join(lines)+'\n')
# faccion
fa=open(R+'referencias/Bistooltip/Bistooltip_horde_to_ali.lua',encoding='utf-8').read()
pairs_=re.findall(r'\[(\d+)\] = (\d+);',fa)
fl=['-- ForeverHUD_BiS - Data\\Faction.lua','-- Objetos equivalentes de Horda y Alianza (Prueba del Cruzado, etc.), de','-- Bistooltip_horde_to_ali.lua (MIT). Archivo generado: no editar a mano.','','local B = ForeverHUDBiS','B.faction = {']
for h,a in pairs_: fl.append('    [%s] = %s, [%s] = %s,'%(h,a,a,h))
fl.append('}')
open(R+'ForeverHUD_BiS/Data/Faction.lua','w',encoding='utf-8',newline='\r\n').write('\n'.join(fl)+'\n')
print('src lines',nsrc,'faction',len(pairs_),file=sys.stderr)
