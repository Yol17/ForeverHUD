# Simulador de la ventana de configuracion (Config.lua) con todos los modulos.
# Carga todo lo del .toc, abre cada pagina, avisa si algo se sale de la pagina
# o si un nombre del arbol no entra, y dibuja PNG.
#   python3 config.py [carpeta_salida] [CLASE ...]
import os, sys, re
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, 'auras.py'), encoding='utf-8').read().split('\ndef ev(')[0]
_src = _src.replace('it.sort(key=lambda v: (v.f.level,', 'it.sort(key=lambda v: ((v.f.level if isinstance(v.f.level, (int, float)) else 0),')
_argv = sys.argv; sys.argv = [_argv[0], '/tmp/_cfg_tmp']
os.chdir(_here)
exec(_src)
sys.argv = _argv
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/config'
CLASSES_ = sys.argv[2:] or ['SHAMAN', 'ROGUE']
os.makedirs(OUT, exist_ok=True)

TOC = [ln.strip().replace('\\', '/') for ln in open(R + 'ForeverHUD/ForeverHUD.toc', encoding='utf-8')
       if ln.strip().endswith('.lua') and not ln.startswith('#') and not ln.startswith('Libs')]

def world(cls):
    L = l.LuaRuntime(unpack_returned_tuples=True)
    g = L.globals()
    g.MEASURE = lambda t, s, w, sp: (float(max(font(s * 4).getlength(q) for q in clean(t).split('\n')) / 4 * 1.04), float(s * 1.1 * (clean(t).count('\n') + 1)))
    L.execute('local m=MEASURE; MEASURE=function(...) local a,b=m(...); if type(a)=="userdata" then return a[0],a[1] end return a,b end')
    L.execute(src('stub.lua')); L.execute(src('world.lua')); L.execute(src('auras_stub.lua'))
    L.execute('CLASS = "%s"' % cls)
    # Lo que falta en el WoW de mentira para cargar todos los modulos (solo para abrir la configuracion)
    L.execute('''
      WorldFrame = WorldFrame or CreateFrame("Frame"); WorldFrame.GetNumChildren = function() return 0 end
      BankFrame = BankFrame or CreateFrame("Frame")
      IsAddOnLoaded = IsAddOnLoaded or function() return false end
      LoadAddOn = LoadAddOn or function() return false end
      SetRaidTargetIconTexture = SetRaidTargetIconTexture or function() end
      GetContainerNumSlots = GetContainerNumSlots or function() return 0 end
      LOADQ = LOADQ or function() end
      ChatFrame_AddMessageEventFilter = ChatFrame_AddMessageEventFilter or function() end
      local T = Tick; Tick = function(...) local ok, e = pcall(T, ...); if not ok then TICKERR = TICKERR or {}; TICKERR[tostring(e)] = true end end
    ''')
    fails = []
    for f in TOC:
        ok = L.eval('function(s, n) local fn, e = loadstring(s, n); if not fn then return e end; local ok, e2 = pcall(fn); if not ok then return e2 end end')(src(R + 'ForeverHUD/' + f), f)
        if ok: fails.append((f, ok))
    L.execute('pcall(Event, "ADDON_LOADED", "ForeverHUD"); pcall(Event, "PLAYER_LOGIN"); pcall(Event, "PLAYER_ENTERING_WORLD"); for i=1,5 do pcall(Tick, 0.1) end')
    return L, g, fails

CHECK = r'''
local C = ForeverHUD.Config
local out = {}
local win = ForeverHUDConfig
local wl, wt, wr, wb = win:Rect()
local KEYS = {}
for _, e in ipairs(C.pages) do
    if e.subs then for _, sb in ipairs(e.subs) do KEYS[#KEYS + 1] = { e, sb.key } end else KEYS[#KEYS + 1] = { e, e.key } end
end
for _, ek in ipairs(KEYS) do
    local e, key = ek[1], ek[2]
    local okSel, errSel = pcall(C.Select, C, key)
    if not okSel then out[#out + 1] = "ERROR al abrir " .. key .. ": " .. tostring(errSel) end
    if C.current ~= e.key or (e.subs and C.currentSub ~= key) then out[#out + 1] = "NO ABRE: " .. key end
    for i = 1, 2 do Tick(0.05) end
    for _, r in ipairs(ALL) do
        local p, inPage = r.parent, false
        while p do if p == e.page then inPage = true break end p = p.parent end
        -- (el titulo de los deslizadores en el simulador queda anclado a la izquierda; en el juego va centrado)
        if inPage and r:IsVisible() and not (r.parent and r.parent.kind == "Slider") then
            local a, b, c, d = r:Rect()
            if a and (c > wr - 6 or d > wb - 6) then
                out[#out + 1] = key .. " :: " .. tostring(r.text or r.name or r.kind) .. string.format(" (%d,%d)-(%d,%d) ventana hasta (%d,%d)", a, b, c, d, wr, wb)
            end
        end
    end
end
for _, e in ipairs(C.pages) do
    local tw = e.btn.text:GetStringWidth()
    local avail = (e.btn:GetWidth() - 32)
    if tw > avail then out[#out + 1] = "NOMBRE LARGO: " .. e.short .. string.format(" (%d de %d)", tw, avail) end
end
return out
'''


TEXTS = r"""
local C = ForeverHUD.Config
local out = { nodesc = {}, notip = {}, sample = {}, syn = {} }
local KEYS = {}
for _, e in ipairs(C.pages) do
    if e.subs then for _, sb in ipairs(e.subs) do KEYS[#KEYS + 1] = { e, sb.key } end else KEYS[#KEYS + 1] = { e, e.key } end
end
for _, ek in ipairs(KEYS) do
    local e, key = ek[1], ek[2]
    pcall(C.Select, C, key)
    local d = C.desc and C.desc.text
    local page = e.page
    if e.subs then for _, sb in ipairs(e.subs) do if sb.key == key then page = sb.page end end end
    for _, w in ipairs(page.widgets or {}) do
        local target = w
        if w.kind == "Frame" and w.name and _G[w.name .. "Button"] then target = _G[w.name .. "Button"] end
        local lab = (w.label and w.label.text) or (w.name and _G[w.name .. "Text"] and _G[w.name .. "Text"].text) or "?"
        if w.kind and w.kind ~= "Frame" and not (target.scripts and target.scripts.OnEnter) then
            out.notip[#out.notip + 1] = key .. ": " .. tostring(lab) .. " [" .. tostring(w.kind) .. "]"
        end
    end
end
-- Un tooltip de muestra
C:Select("auras")
for _, e in ipairs(C.pages) do if e.key == "aurafx" then
    for _, w in ipairs(e.subs[1].page.widgets) do
        if w.scripts and w.scripts.OnEnter and w.label and tostring(w.label.text):find("Usar el rastreador") then
            GameTooltip.lines = {}
            w.scripts.OnEnter(w)
            for _, l in ipairs(GameTooltip.lines or {}) do out.sample[#out.sample + 1] = l end
        end
    end
end end
for _, q in ipairs({ "aggro", "threat", "cd", "recarga", "nameplates", "tooltip", "bis", "patada", "dps" }) do
    ForeverHUDConfigSearch:SetText(q)
    C:Search(q)
    local list = {}
    for _, e in ipairs(C.pages) do if e.match then list[#list + 1] = e.short end end
    out.syn[#out.syn + 1] = q .. " -> " .. table.concat(list, ", ")
end
ForeverHUDConfigSearch:SetText("")
C:Search("")
return out
"""

ADV = r"""
local C = ForeverHUD.Config
local out = {}
local KEYS = {}
for _, e in ipairs(C.pages) do
    if e.subs then for _, sb in ipairs(e.subs) do KEYS[#KEYS + 1] = sb.key end else KEYS[#KEYS + 1] = e.key end
end
for _, key in ipairs(KEYS) do
    pcall(C.Select, C, key)
    local page = C:CurFrame()
    local n = page and page.adv and page.adv.count or 0
    local hidden = 0
    if page and page.adv then
        for _, row in ipairs(page.adv.rows) do for _, it in ipairs(row.items) do if it.adv and not it.o:IsShown() then hidden = hidden + 1 end end end
    end
    local resetOn = C.resetBtn.disabled ~= true
    out[#out + 1] = key .. "=" .. n .. "/" .. hidden .. (C.resetBtn:IsEnabled() == 0 and " (sin recomendado)" or "")
end
-- Volver a lo recomendado en Amenaza: cambiar un valor y volver
local d0 = ForeverHUD.db.threat.alpha
C:Select("threat")
ForeverHUD.db.threat.warn = 12
ForeverHUD.db.threat.solo = true
ForeverHUD.db.threat.colHigh = { 0, 0, 1 }
ForeverHUD.db.alerts = ForeverHUD.db.alerts or {}
local otherBefore = ForeverHUD.db.castbar.enabled
ForeverHUD.db.castbar.enabled = not otherBefore
C.Confirm = function(_, _, fn) fn() end
C:ResetPage()
out[#out + 1] = "RESET amenaza: warn=" .. tostring(ForeverHUD.db.threat.warn) .. " (debe 80), solo=" .. tostring(ForeverHUD.db.threat.solo) .. " (debe false), colHigh[3]=" .. tostring(ForeverHUD.db.threat.colHigh[3]) .. " (debe 0.15), casteo sin tocar=" .. tostring(ForeverHUD.db.castbar.enabled == not otherBefore)
-- Prender avanzadas y volver a mirar
ForeverHUD.db.cfgAdv = true
C:Select("auragroups")
local page = C:CurFrame()
local shown = 0
for _, row in ipairs(page.adv.rows) do for _, it in ipairs(row.items) do if it.adv and it.o:IsShown() then shown = shown + 1 end end end
out[#out + 1] = "con avanzadas, auragroups muestra " .. shown .. " de " .. page.adv.count
ForeverHUD.db.cfgAdv = nil
C:Select("auragroups")
return out
"""

total = 0
for cls in CLASSES_:
    L, g, fails = world(cls)
    for f, e in fails: print(f'[{cls}] no cargó {f}: {e}')
    L.execute('ForeverHUD.Config:Build(); ForeverHUD.Config:Open(); for i=1,3 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_inicio.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUD.Config:Select("auras"); for i=1,3 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_arbol_mi_personaje.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUD.Config:Select("auragroups"); for i=1,3 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_auras_como_se_ven.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUD.Config:Select("procs"); for i=1,3 do Tick(0.1) end')
    print(f'[{cls}] Select("procs") abre:', L.eval('ForeverHUD.Config.current'), L.eval('ForeverHUD.Config.currentSub'))
    L.execute('ForeverHUD.Config:Select("raidframes"); for i=1,3 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_arbol_banda.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUDConfigSearch:SetText("aggro"); local f = ForeverHUDConfigSearch:GetScript("OnTextChanged"); if f then f(ForeverHUDConfigSearch) end; for i=1,2 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_buscar_aggro.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUDConfigSearch:SetText(""); local f = ForeverHUDConfigSearch:GetScript("OnTextChanged"); if f then f(ForeverHUDConfigSearch) end')
    probs = list(L.execute(CHECK).values())
    for p in probs: print(f'[{cls}] {p}')
    # Secciones sin paginas y paginas fuera del arbol
    L.execute('''SECS = {} ; for _, tb in ipairs(ForeverHUD.Config.tabs) do SECS[#SECS+1] = tb.key .. "=" .. #ForeverHUD.Config:PagesIn(tb.key) end''')
    print(f'[{cls}] páginas por sección:', ', '.join(L.eval('SECS').values()))
    tx = L.execute(TEXTS)
    nd = list(tx.nodesc.values()); nt = list(tx.notip.values())
    print(f'[{cls}] opciones sin tooltip: {len(nt)}', nt)
    print(f'[{cls}] tooltip de muestra:', list(tx.sample.values()))
    for q in tx.syn.values(): print(f'[{cls}] buscar {q}')
    total += len(nd)
    L.execute('ForeverHUD.Config:Select("auragroups"); for i=1,2 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_grupos_basico.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUD.db.cfgAdv = true; ForeverHUD.Config:Select("auragroups"); for i=1,2 do Tick(0.1) end')
    draw(L, g, f'{OUT}/{cls}_grupos_avanzado.png', box=(300, 40, 1070, 740))
    L.execute('ForeverHUD.db.cfgAdv = nil')
    av = list(L.execute(ADV).values())
    print(f'[{cls}] avanzadas (página=finas/ocultas):', ' '.join(av[:-2]))
    for a_ in av[-2:]: print(f'[{cls}] {a_}')
    L.execute('ForeverHUD.Config:Select("home"); for i=1,2 do Tick(0.1) end')
    errs = [p for p in L.eval('PRINTS').values() if 'ERROR' in str(p) and not ('en screen' in str(p) and 'GetLeft' in str(p))]
    for e in errs: print(f'[{cls}] CHAT: {e}')
    total += len(errs) + len([p for p in probs if p.startswith('NOMBRE') or p.startswith('NO ABRE') or p.startswith('ERROR') or '::' in p])
print('TOTAL problemas:', total, '| PNG en', OUT)
