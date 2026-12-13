import lupa.lua51 as l, re, sys
from PIL import Image, ImageDraw, ImageFont
import os
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..'))+'/'
FONT=next(f for f in ('/root/.fonts/marcellus-latin-400-normal.ttf','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf') if os.path.exists(f))
_f={}
def font(s):
    s=max(1,round(s)); 
    if s not in _f:_f[s]=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf' if 0 else FONT,s)
    return _f[s]
def clean(t): return re.sub(r'\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t','',t).replace('|n','\n')
def wrap(t,size,w):
    f=font(size*4); out=[]
    for para in clean(t).split('\n'):
        cur=''
        for word in para.split(' '):
            n=(cur+' '+word) if cur else word
            if w and f.getlength(n)/4*1.04>w and cur: out.append(cur);cur=word
            else: cur=n
        out.append(cur)
    return out
def measure(t,size,w,sp):
    ls=wrap(t,size,w); return (w or max(font(size*4).getlength(x)/4*1.04 for x in ls)), (len(ls)*size*1.08+(len(ls)-1)*sp if clean(t) else 0.0)
L=l.LuaRuntime(unpack_returned_tuples=True)
g=L.globals(); g.MEASURE=lambda t,s,w,sp:tuple(float(v) for v in measure(t,s,w,sp))
L.execute('local m=MEASURE; MEASURE=function(...) local r=m(...); if type(r)=="userdata" then return r[0],r[1] end return m(...) end')
src=lambda p:open(p,encoding='utf-8').read()
L.execute(src('stub.lua')); L.execute(src('world.lua'))
def loadq():
    for f in('Init','Quests','Npcs','Objects','Items'): L.execute(src(R+f'ForeverHUD_Quests/{f}.lua'))
g.LOADQ=loadq
# Core real (solo utilidades) sin eventos de juego
L.execute(src(R+'ForeverHUD/Core.lua').split('-- Barra con panel, fondo tenue')[0]+'\n')
L.execute('ForeverHUD.Skin = {}')
L.execute('''GL={} NG={} setmetatable(_G,{__index=function(_,k) GL[k]=true end,__newindex=function(t,k,v) NG[k]=true rawset(t,k,v) end})''');L.execute(src(R+'ForeverHUD/UI/WorldMap.lua')); L.execute(src(R+'ForeverHUD/UI/QuestPins.lua'))
L.execute('ForeverHUD.defaults.minimapskin={} ; ForeverHUD:InitDB()')
def draw(path,S=1.4,crop=None):
    W,H=int(1365*S),int(768*S); img=Image.new('RGB',(W,H),(95,120,140))
    vis=[]
    L.execute('''VIS={} ; for _,f in ipairs(ALL) do if f:IsVisible() and f~=UIParent then local a,b,c,d=f:Rect(); if a then
       local al,p=1,f; while p do al=al*p.alpha; p=p.parent end
       local st,p=0,f; while p do if p.strata=="HIGH" then st=1 end if p.isTip then st=2 end p=p.parent end
       local cl=nil; p=f; while p do if p.kind=="ScrollFrame" and p~=f then cl={p:Rect()} end p=p.parent end
       VIS[#VIS+1]={f=f,a=a,b=b,c=c,d=d,al=al,st=st,cl=cl,es=f:GetEffectiveScale()} end end end''')
    order={'BACKGROUND':0,'BORDER':1,'ARTWORK':2,'OVERLAY':3,'HIGHLIGHT':9}
    it=[v for v in g.VIS.values()]
    it.sort(key=lambda v:(v.st, v.f.level if v.f.kind not in('x',) else 0, -1 if v.f.kind not in('Texture','FontString') else order.get(v.f.layer,2), v.f.seq))
    for v in it:
        f=v.f; box=[v.a*S,v.b*S,v.c*S,v.d*S]
        lay=Image.new('RGBA',(W,H),(0,0,0,0)) if False else None
        x0,y0,x1,y1=[int(round(q)) for q in box]
        if v.cl:
            c=[v.cl[i]*S for i in(1,2,3,4)]
            if y1<c[1] or y0>c[3]: continue
            clip=c
        else: clip=None
        def blend(box,col,a,shape='rect'):
            bx=list(box)
            if clip: bx[1]=max(bx[1],int(clip[1]));bx[3]=min(bx[3],int(clip[3]))
            if bx[2]<=bx[0] or bx[3]<=bx[1]: return
            bx=[max(0,bx[0]),max(0,bx[1]),min(W,bx[2]),min(H,bx[3])]
            if bx[2]<=bx[0] or bx[3]<=bx[1]: return
            col=tuple(int(max(0,min(1,q))*255) for q in col)
            reg=img.crop(bx); ov=Image.new('RGB',reg.size,col); m=Image.new('L',reg.size,0); d=ImageDraw.Draw(m)
            (d.rectangle if shape=='rect' else d.ellipse)([0,0,reg.size[0]-1,reg.size[1]-1],fill=int(255*a)); img.paste(ov,bx[:2],m)
        if f.kind=='Texture':
            if f.layer=='HIGHLIGHT': continue
            a=v.al
            if f.rgb: blend([x0,y0,x1,y1],[f.rgb[i] for i in(1,2,3)],f.rgb[4]*a)
            elif f.tex:
                t=f.tex; vc=f.vc and [f.vc[i] for i in(1,2,3,4)] or [1,1,1,1]
                if 'Media' in t: blend([x0,y0,x1,y1],(0,0,0),a,'e'); blend([x0+1,y0+1,x1-1,y1-1],vc,a,'e')
                elif 'QuestIcon' in t:
                    d=ImageDraw.Draw(img); d.text(((x0+x1)/2,(y0+y1)/2),'!' if 'Avail' in t else '?',font=font((y1-y0)*1.0),fill=tuple(int(255*q) for q in (vc[0],vc[1]*.82 if vc[0]==1 else vc[1],0.1 if vc[0]==1 else vc[2])),anchor='mm',stroke_width=2,stroke_fill=(40,20,0))
                elif 'WHITE8' in t: blend([x0,y0,x1,y1],vc[:3],vc[3]*a)
                elif 'Parch' in t: pass
                else: blend([x0,y0,x1,y1],(.35,.4,.5),a)
        elif f.kind=='FontString':
            if not f.text: continue
            if clip and (y0<clip[1]-2 or y1>clip[3]+6): continue
            d=ImageDraw.Draw(img); col=tuple(int(255*f.col[i]) for i in(1,2,3)); y=y0; sz=f.size*v.es*S
            for ln in wrap(str(f.text),f.size,f.w or 0):
                tw=font(sz).getlength(ln); x=x0 if f.just=='LEFT' else (x1-tw if f.just=='RIGHT' else (x0+x1-tw)/2)
                d.text((x,y-sz*.1),ln,font=font(sz),fill=col,stroke_width=1 if f.outline else 0,stroke_fill=(0,0,0)); y+=(f.size*1.08+(f.spacing or 0))*v.es*S
        else:
            if f.name=='WorldMapButton':
                m=Image.open(os.path.join(os.path.dirname(__file__),'mapa.jpg')).resize((x1-x0,y1-y0)); img.paste(m,(x0,y0)); continue
            if f.bd:
                bc=f.bdc and [f.bdc[i] for i in(1,2,3,4)] or [.15,.13,.1,1]
                blend([x0+2,y0+2,x1-2,y1-2],bc[:3],bc[3]*v.al)
                b=f.bbc and [f.bbc[i] for i in(1,2,3)] or [.65,.6,.5]
                if not clip or (y0>=clip[1] and y1<=clip[3]): ImageDraw.Draw(img).rounded_rectangle([x0,y0,x1,y1],4,outline=tuple(int(255*q) for q in b),width=2)
            elif f.name and ('DropDown' in f.name or 'Button' in f.name or f.kind=='CheckButton' or 'ScrollBar' in f.name): ImageDraw.Draw(img).rectangle([x0,y0,x1,y1],outline=(200,160,60))
            elif f.isTip and f.lines:
                ls=[clean(q) for q in f.lines.values()]; d=ImageDraw.Draw(img); o=f.owner; 
                x=20;y=20; w=max(font(16).getlength(q) for q in ls); d.rectangle([x,y,x+w+16,y+20*len(ls)+10],fill=(10,10,25),outline=(160,160,160))
                for q in ls: d.text((x+8,y+5),q,font=font(16),fill=(255,255,255)); y+=20
            elif f.name=='Minimap': ImageDraw.Draw(img).ellipse([x0,y0,x1,y1],fill=(70,90,70),outline=(200,160,60))
    img.crop(crop).save(path) if crop else img.save(path)
