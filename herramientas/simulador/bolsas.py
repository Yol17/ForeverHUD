# Simulador de la ventana de bolsas y banco (UI\Bags.lua).
# Corre el archivo real con un WoW de mentira, prueba ordenar y guardar materiales,
# revisa globales nuevos y dibuja la ventana en PNG.
#   python3 bolsas.py [salida.png] [secciones]
import lupa.lua51 as l, re, sys, os, hashlib
from PIL import Image, ImageDraw, ImageFont
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')) + '/'
FONTS = ['/root/.fonts/marcellus-latin-400-normal.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']
FONT = next(f for f in FONTS if os.path.exists(f))
_f = {}
def font(s):
    s = max(6, round(s))
    if s not in _f: _f[s] = ImageFont.truetype(FONT, s)
    return _f[s]
def clean(t): return re.sub(r'\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t', '', str(t)).replace('|n', '\n')
L = l.LuaRuntime(unpack_returned_tuples=True)
g = L.globals()
g.MEASURE = lambda t, s, w, sp: (float(font(s * 4).getlength(clean(t)) / 4 * 1.04), float(s * 1.1))
L.execute('local m=MEASURE; MEASURE=function(...) local a,b=m(...); if type(a)=="userdata" then return a[0],a[1] end return a,b end')
src = lambda p: open(p, encoding='utf-8').read()
L.execute(src('stub.lua')); L.execute(src('world.lua'))
L.execute(src(R + 'ForeverHUD/Core.lua').split('-- Barra con panel, fondo tenue')[0] + '\n')
L.execute(r'''
-- ===== WoW de mentira para las bolsas =====
local W = getmetatable(UIParent).__index
local Wt = getmetatable(UIParent)
local mt = getmetatable(UIParent)
local function M(n, f) rawset(mt, n, f) end
M("CreateAnimationGroup", function() local a = {}; function a:CreateAnimation() return setmetatable({}, { __index = function() return function() end end }) end
  function a:SetLooping() end; function a:Play() end; function a:Stop() end; return a end)
M("SetID", function(s, i) s.id = i end); M("GetID", function(s) return s.id or 0 end)
M("LockHighlight", function(s) s.hl = true end); M("UnlockHighlight", function(s) s.hl = false end)
M("SetTexCoord", function() end); M("SetBlendMode", function(s, m) s.blend = m end)
M("GetStringWidth", function(s) return (MEASURE(tostring(s.text or ""), s.size or 12, 0, 0)) end)
M("Enable", function(s) s.disabled = nil end); M("Disable", function(s) s.disabled = true end)
M("IsOwned", function() return nil end)
M("GetRight", function(s) local l, t, r = s:Rect(); return r and r / s:GetEffectiveScale() end)
M("GetBottom", function(s) local l, t, r, b = s:Rect(); return b and (768 - b) / s:GetEffectiveScale() end)
M("SetNormalTexture", function(s, t) local x = s:CreateTexture(nil, "ARTWORK"); x:SetTexture(t); x:SetAllPoints(s); s.nt = x end)
M("GetNormalTexture", function(s) return s.nt end)
M("SetHighlightTexture", function() end); M("SetPushedTexture", function() end)
M("SetFontObject", function() end)
local mk = Make
Make = function(kind, name, parent, tpl)
  local f = mk(kind, name, parent, tpl)
  if tpl == "ContainerFrameItemButtonTemplate" then
    f.w, f.h = 37, 37; f.shown = false
    local ic = f:CreateTexture(name .. "IconTexture", "BORDER"); ic:SetAllPoints(f)
    local c = f:CreateFontString(name .. "Count", "ARTWORK"); c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 2); c.col = {1,1,1,1}
    local q = f:CreateTexture(name .. "IconQuestTexture", "OVERLAY"); q:SetAllPoints(f); q.shown = false
    local cd = mk("Cooldown", name .. "Cooldown", f); cd:SetAllPoints(f); cd.shown = false
    f.scripts.OnEnter = function() end
  elseif tpl == "UIPanelButtonTemplate" then
    f.h = 22; local t = f:CreateFontString(nil, "OVERLAY"); t:SetPoint("CENTER", f, "CENTER", 0, 0); f.label = t; t.col = {1,.82,0,1}
    f.SetText = function(s, x) s.label:SetText(x) end; f.isBtn = true
  elseif tpl == "InputBoxTemplate" then f.isEdit = true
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
SetItemButtonTexture = function(b, t) local ic = _G[b:GetName() .. "IconTexture"]; ic:SetTexture(t); if t then ic:Show() else ic:Hide() end end
SetItemButtonCount = function(b, c) _G[b:GetName() .. "Count"]:SetText((c or 0) > 1 and c or "") end
SetItemButtonDesaturated = function(b, d) b.desat = d end
ContainerFrame_UpdateCooldown = function(bag, b) _G[b:GetName() .. "IconTexture"]:SetVertexColor(1, 1, 1) end
TEXTURE_ITEM_QUEST_BANG, TEXTURE_ITEM_QUEST_BORDER = "Interface\\ContainerFrame\\UI-Icon-QuestBang", "Interface\\ContainerFrame\\UI-Icon-QuestBorder"
KEYRING_CONTAINER, NUM_CONTAINER_FRAMES = -2, 13
for i = 1, 13 do local f = Make("Frame", "ContainerFrame" .. i, UIParent); f.shown = false end
BankFrame = Make("Frame", "BankFrame", UIParent); BankFrame.shown = false
GameTooltip.SetBagItem = function() end
GameTooltip.SetInventoryItem = function() return 1 end
GameTooltip.SetHyperlink = function(s, l) s.item = l end
GameTooltip.HookScript = function(s, e, fn) s.scripts[e] = fn end
ItemRefTooltip.HookScript = GameTooltip.HookScript
GameTooltip.AddDoubleLine = function(s, a, b) s:AddLine(a .. "  ||  " .. b) end
RAID_CLASS_COLORS = { ROGUE = { r = 1, g = .96, b = .41 }, MAGE = { r = .41, g = .8, b = .94 } }
GetItemQualityColor = function(q) local c = { [0] = {.62,.62,.62}, {1,1,1}, {.12,1,0}, {0,.44,.87}, {.64,.21,.93}, {1,.5,0} }; local x = c[q] or c[1]; return x[1], x[2], x[3] end
GetAuctionItemClasses = function() return "Arma", "Armadura", "Recipiente", "Consumible", "Glifo", "Objeto comerciable", "Proyectil", "Carcaj", "Receta", "Gema", "Miscelánea", "Misión" end
GetAuctionItemSubClasses = function(i) if i == 2 then return "Misceláneo", "Tela", "Cuero", "Malla", "Placas" end
  return "Hachas de una mano", "Hachas de dos manos", "Arcos", "Armas de fuego", "Mazas de una mano", "Mazas de dos manos", "Armas de asta", "Espadas de una mano", "Espadas de dos manos", "Bastones", "Armas de puño", "Misceláneo", "Dagas", "Armas arrojadizas", "Ballestas", "Varitas", "Cañas de pescar" end
-- objetos: id = { nombre, calidad, nivel, req, tipo, subtipo, pila, ranura, precio, familia }
ITEMS = {
 [50736] = { "Yelmo de la Escarcha Eterna", 4, 245, 80, "Armadura", "Cuero", 1, "INVTYPE_HEAD", 120000 },
 [50604] = { "Hoja de Tajo Glacial", 4, 264, 80, "Arma", "Dagas", 1, "INVTYPE_WEAPON", 200000 },
 [47731] = { "Coraza de placas", 4, 232, 80, "Armadura", "Placas", 1, "INVTYPE_CHEST", 90000 },
 [40343] = { "Anillo del guardián", 3, 200, 80, "Armadura", "Misceláneo", 1, "INVTYPE_FINGER", 30000 },
 [37000] = { "Botas del viajero", 2, 187, 78, "Armadura", "Cuero", 1, "INVTYPE_FEET", 9000 },
 [33447] = { "Poción de sanación rúnica", 1, 80, 70, "Consumible", "Poción", 20, "", 500 },
 [33448] = { "Poción de maná rúnica", 1, 80, 70, "Consumible", "Poción", 20, "", 500 },
 [34722] = { "Venda de tejido de escarcha pesado", 1, 80, 0, "Consumible", "Venda", 20, "", 400 },
 [33470] = { "Paño de tejido de escarcha", 1, 80, 0, "Objeto comerciable", "Tela", 20, "", 100 },
 [36912] = { "Mineral de saronita", 1, 75, 0, "Objeto comerciable", "Metal y piedra", 20, "", 200, 1024 },
 [36901] = { "Loto de escarcha", 2, 80, 0, "Objeto comerciable", "Hierba", 20, "", 300, 32 },
 [39970] = { "Orquídea de fuego", 1, 75, 0, "Objeto comerciable", "Hierba", 20, "", 250, 32 },
 [40195] = { "Fragmento abisal", 3, 80, 0, "Gema", "Simple", 20, "", 0 },
 [44115] = { "Documento de la cantera", 1, 1, 0, "Misión", "Misión", 1, "", 0 },
 [6948]  = { "Piedra de hogar", 1, 1, 0, "Miscelánea", "Basura", 1, "", 0 },
 [43575] = { "Hueso roto", 0, 70, 0, "Miscelánea", "Basura", 20, "", 1500 },
 [33365] = { "Garra astillada", 0, 72, 0, "Miscelánea", "Basura", 10, "", 2400 },
 [41509] = { "Bolsa de tejido de escarcha", 3, 80, 0, "Recipiente", "Bolsa", 1, "INVTYPE_BAG", 10000 },
 [41599] = { "Patrón: túnica", 2, 80, 0, "Receta", "Sastrería", 1, "", 0 },
}
local QH = { [0] = "ff9d9d9d", "ffffffff", "ff1eff00", "ff0070dd", "ffa335ee" }
function LINK(id) local i = ITEMS[id]; return "|c" .. QH[i[2]] .. "|Hitem:" .. id .. ":0:0:0:0:0:0:0:80|h[" .. i[1] .. "]|h|r" end
GetItemInfo = function(l) local id = tonumber(tostring(l):match("item:(%d+)") or l); local i = ITEMS[id]; if not i then return end
  return i[1], LINK(id), i[2], i[3], i[4], i[5], i[6], i[7], i[8], "Interface\\Icons\\item" .. id, i[9] end
GetItemFamily = function(l) local id = tonumber(tostring(l):match("item:(%d+)")); local i = ITEMS[id]; return i and i[10] or 0 end
-- contenedores: [bolsa] = { size, fam, [casilla] = { id, cantidad } }
CONT = {}
local function bag(b, size, fam, items) local t = { size = size, fam = fam or 0 }; for s, v in pairs(items or {}) do t[s] = v end; CONT[b] = t end
bag(0, 16, 0, { [1] = { 6948, 1 }, [2] = { 33447, 12 }, [4] = { 50736, 1 }, [5] = { 43575, 7 }, [7] = { 33470, 14 }, [8] = { 36912, 20 }, [10] = { 44115, 1 }, [12] = { 33447, 5 } })
bag(1, 20, 0, { [1] = { 37000, 1 }, [3] = { 33448, 20 }, [4] = { 36901, 6 }, [6] = { 40343, 1 }, [9] = { 47731, 1 }, [11] = { 33365, 3 }, [12] = { 34722, 20 }, [15] = { 40195, 2 } })
bag(2, 20, 0, { [2] = { 33470, 20 }, [5] = { 39970, 9 }, [8] = { 50604, 1 }, [13] = { 36912, 7 }, [18] = { 41599, 1 } })
bag(3, 20, 32, { [1] = { 39970, 20 } })
bag(4, 20, 0, { [3] = { 33470, 6 }, [9] = { 34722, 4 } })
bag(-1, 28, 0, { [1] = { 33470, 20 }, [2] = { 40195, 5 }, [5] = { 47731, 1 }, [9] = { 36901, 20 } })
bag(5, 20, 0, { [3] = { 44115, 1 } }); bag(6, 16, 0, {})
for b = 7, 11 do CONT[b] = nil end
BANKSLOTS = 2
LOCKS = {}
GetContainerNumSlots = function(b) local t = CONT[b]; return t and t.size or 0 end
GetContainerItemInfo = function(b, s) local t = CONT[b]; local v = t and t[s]; if not v then return end
  local i = ITEMS[v[1]]; return "Interface\\Icons\\item" .. v[1], v[2], LOCKS[b .. ":" .. s], i[2] end
GetContainerItemLink = function(b, s) local t = CONT[b]; local v = t and t[s]; return v and LINK(v[1]) end
GetContainerItemQuestInfo = function(b, s) local t = CONT[b]; local v = t and t[s]; if v and v[1] == 44115 then return 1, nil, nil end end
GetContainerNumFreeSlots = function(b) local t = CONT[b]; if not t then return 0, 0 end; local n = 0; for s = 1, t.size do if not t[s] then n = n + 1 end end; return n, t.fam end
GetInventoryItemLink = function(_, inv) return LINK(41509) end
GetInventoryItemTexture = function(_, inv) return "Interface\\Icons\\bag" .. inv end
ContainerIDToInventoryID = function(b) return 19 + b end
BankButtonIDToInvSlotID = function(s) return 39 + s end
GetNumBankSlots = function() return BANKSLOTS, false end
GetBankSlotCost = function() return 100000 end
GetItemCount = function(id, bank) local n = 0; for b, t in pairs(CONT) do if (b >= 0 and b <= 4) or (bank and (b == -1 or b >= 5)) then for s = 1, t.size do local v = t[s]; if v and v[1] == id then n = n + v[2] end end end end; return n end
-- mover objetos (con bloqueo hasta el siguiente "paso del servidor")
CURSOR_ITEM = nil
CursorHasItem = function() return CURSOR_ITEM ~= nil end
ClearCursor = function() if CURSOR_ITEM then local b, s, v = unpack(CURSOR_ITEM); CONT[b][s] = v; CURSOR_ITEM = nil end end
MOVES = 0
PickupContainerItem = function(b, s)
  local t = CONT[b]
  if not CURSOR_ITEM then local v = t[s]; if not v then return end; CURSOR_ITEM = { b, s, v }; t[s] = nil; LOCKS[b .. ":" .. s] = true; return end
  local ob, os_, v = unpack(CURSOR_ITEM)
  local fam = t.fam or 0
  if fam ~= 0 and bit.band(ITEMS[v[1]][10] or 0, fam) == 0 then return end -- no entra: queda en el cursor
  local cur = t[s]
  if cur and cur[1] == v[1] and ITEMS[v[1]][7] > 1 then
    local st = ITEMS[v[1]][7]; local put = math.min(st - cur[2], v[2]); cur[2] = cur[2] + put; v[2] = v[2] - put
    if v[2] > 0 then CONT[ob][os_] = v end
  else t[s] = v; if cur then CONT[ob][os_] = cur end end
  CURSOR_ITEM = nil; LOCKS[b .. ":" .. s] = true; MOVES = MOVES + 1
end
UseContainerItem = function(b, s) if not BANKOPEN then return end
  local v = CONT[b][s]; if not v then return end
  for _, bb in ipairs({ -1, 5, 6 }) do local t = CONT[bb]; for x = 1, t.size do if not t[x] then t[x] = v; CONT[b][s] = nil; MOVES = MOVES + 1; return end end end end
SERVER = function() LOCKS = {} end
PutItemInBag = function() end; PutItemInBackpack = function() end; PickupBagFromSlot = function() end
CloseBankFrame = function() BANKOPEN = false; Event("BANKFRAME_CLOSED") end
StaticPopup_Show = function() end; StaticPopup_Hide = function() end
HandleModifiedItemClick = function() end; IsModifiedClick = function() end; CursorUpdate = function() end
InCombatLockdown = function() return COMBAT end
time = os.time; date = os.date
UnitFactionGroup = function() return "Horde" end
ToggleKeyRing = function() KEYRING_OPEN = true end
''')
L.execute('GL={} NG={} setmetatable(_G,{__index=function(_,k) GL[k]=true end,__newindex=function(t,k,v) NG[k]=true rawset(t,k,v) end})')
L.execute(src(R + 'ForeverHUD/UI/Bags.lua'))
L.execute('ForeverHUD:InitDB(); ForeverHUD.db.vendor = { keep = {} }; function ForeverHUD:CharKey() return UnitName("player") .. " - " .. GetRealmName() end')
if 'secciones' in sys.argv: L.execute('ForeverHUD.db.bags.view = "sections"')
L.execute('''
ForeverHUD.features.bags:Create()
ForeverHUDGlobal = ForeverHUDGlobal or {}; ForeverHUDGlobal.inv = ForeverHUDGlobal.inv or {}
ForeverHUDGlobal.inv["Thalia - X"] = { name = "Thalia", class = "MAGE", realm = "X", money = 1234500,
  bags = { [0] = { size = 16, [1] = "1;" .. LINK(6948), [2] = "8;" .. LINK(33470) } },
  bank = { [-1] = { size = 28, [3] = "1;" .. LINK(50736), [4] = "20;" .. LINK(36912) } }, bankTime = 1765400000, bankSlots = 1 }
Event("PLAYER_ENTERING_WORLD"); for i = 1, 10 do Tick(0.5) end
-- algo nuevo después de la foto
CONT[4][10] = { 50604, 1 }
Event("BAG_UPDATE", 4)
''')
L.execute('BANKOPEN = true; Event("BANKFRAME_OPENED"); for i=1,4 do Tick(0.1) end')
assert L.eval('ForeverHUDBags:IsShown()'), 'la ventana no se abrió con el banquero'
print('ventana:', L.eval('ForeverHUDBags.w'), 'x', L.eval('ForeverHUDBags.h'))
print('tooltip:', L.eval('''(function() GameTooltip:ClearLines(); GameTooltip.lines = {}; GameTooltip.GetItem = function() return "x", LINK(36912) end; GameTooltip.fhudCounted=nil; GameTooltip.scripts.OnTooltipSetItem(GameTooltip); return table.concat(GameTooltip.lines, " / ") end)()'''))

def draw(path, S=1.25):
    L.execute('''VIS={} ; for _,f in ipairs(ALL) do if f:IsVisible() and f~=UIParent then local a,b,c,d=f:Rect(); if a then
       local al,p=1,f; while p do al=al*(p.alpha or 1); p=p.parent end
       VIS[#VIS+1]={f=f,a=a,b=b,c=c,d=d,al=al,es=f:GetEffectiveScale()} end end end''')
    it = list(g.VIS.values())
    order = {'BACKGROUND': 0, 'BORDER': 1, 'ARTWORK': 2, 'OVERLAY': 3, 'HIGHLIGHT': 9}
    it.sort(key=lambda v: (v.f.level, -1 if v.f.kind not in ('Texture', 'FontString') else order.get(v.f.layer, 2), v.f.seq))
    xs = [v.a for v in it]; ys = [v.b for v in it]; xe = [v.c for v in it]; ye = [v.d for v in it]
    W, Hh = int(1365 * S), int(820 * S)
    img = Image.new('RGB', (W, Hh), (52, 64, 58))
    d = ImageDraw.Draw(img, 'RGBA')
    for v in it:
        f = v.f; x0, y0, x1, y1 = [q * S for q in (v.a, v.b, v.c, v.d)]
        a = int(255 * max(0, min(1, v.al)))
        if f.kind == 'Frame' and f.bd:
            d.rectangle([x0, y0, x1, y1], fill=(20, 17, 13, 240), outline=(150, 130, 100, 255), width=3)
        if f.isBtn:
            d.rounded_rectangle([x0, y0, x1, y1], 3, fill=(120, 20, 14, 255 if not f.disabled else 120), outline=(200, 160, 80))
        if f.isEdit:
            d.rounded_rectangle([x0, y0, x1, y1], 8, fill=(8, 8, 6, 255), outline=(110, 95, 70))
        if f.isDD:
            d.rectangle([x0 + 16, y0 + 4, x1 - 16, y1 - 6], fill=(10, 9, 7, 255), outline=(110, 95, 70))
        if f.isClose:
            d.rectangle([x0 + 6, y0 + 6, x1 - 6, y1 - 6], fill=(150, 30, 20), outline=(220, 170, 100)); d.text(((x0 + x1) / 2, (y0 + y1) / 2), 'x', font=font(14), fill=(255, 220, 160), anchor='mm')
        if f.kind == 'Texture' and f.layer != 'HIGHLIGHT':
            t = f.tex or ''
            if f.rgb: d.rectangle([x0, y0, x1, y1], fill=tuple(int(255 * f.rgb[i]) for i in (1, 2, 3)) + (int(a * f.rgb[4]),))
            elif 'EmptySlot' in t: d.rectangle([x0, y0, x1, y1], fill=(14, 13, 11, a), outline=(60, 54, 44, a))
            elif 'Icons' in t:
                h = hashlib.md5(t.encode()).digest(); c = (60 + h[0] % 150, 60 + h[1] % 150, 60 + h[2] % 150)
                vc = f.vc and [f.vc[i] for i in (1, 2, 3)] or [1, 1, 1]
                c = tuple(int(c[i] * vc[i]) for i in range(3))
                d.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], fill=c + (a,))
            elif 'ActionButton-Border' in t:
                vc = [f.vc[i] for i in (1, 2, 3)]; cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; r = (x1 - x0) * 37 / 66 / 2 * 0.98
                d.rectangle([cx - r, cy - r, cx + r, cy + r], outline=tuple(int(255 * q) for q in vc) + (a,), width=2)
            elif 'RaidTargetingIcon' in t: d.regular_polygon(((x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2), 5, fill=(255, 210, 0, a))
            elif 'GoldIcon' in t: d.ellipse([x0, y0, x1, y1], fill=(230, 180, 30, a))
            elif 'CheckButtonHilight' in t: d.rectangle([x0, y0, x1, y1], outline=(255, 230, 90, a), width=3)
            elif 'QuestBorder' in t or 'QuestBang' in t: d.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], outline=(255, 210, 0, a), width=2)
            elif 'ActiveTab' in t or 'InActiveTab' in t:
                d.rectangle([x0, y0, x1, y1 - 4], fill=(44, 36, 26, a) if 'InActive' in t else (80, 64, 40, a))
            elif 'Backpack' in t or 'bag' in t or 'Slot-Bag' in t: d.rectangle([x0, y0, x1, y1], fill=(140, 100, 60, a) if not f.vc or f.vc[2] > .5 else (160, 30, 30, a), outline=(110, 95, 70, a))
            elif 'KeyRing' in t: d.rectangle([x0 + 3, y0, x1 - 3, y1], fill=(120, 90, 40, a))
            elif 'MinusButton' in t or 'PlusButton' in t: d.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], outline=(220, 200, 150, a)); d.text(((x0 + x1) / 2, (y0 + y1) / 2), '-' if 'Minus' in t else '+', font=font(12), fill=(255, 255, 255), anchor='mm')
        elif f.kind == 'FontString' and f.text not in (None, ''):
            col = tuple(int(255 * f.col[i]) for i in (1, 2, 3)) + (a,)
            sz = (f.size or 12) * v.es * S
            txt = clean(f.text)
            if f.w and f.w > 0:
                words, lines, cur = txt.split(' '), [], ''
                for w_ in words:
                    n = (cur + ' ' + w_) if cur else w_
                    if font(sz).getlength(n) > f.w * S * v.es and cur: lines.append(cur); cur = w_
                    else: cur = n
                lines.append(cur); txt = '\n'.join(lines)
            d.multiline_text((x0, y0), txt, font=font(sz), fill=col, stroke_width=1 if f.outline else 0, stroke_fill=(0, 0, 0))
        if f.hl and f.kind == 'Button': d.rectangle([x0, y0, x1, y1], outline=(255, 230, 120, 255), width=2)
    bx = [min(xs) * S - 10, min(ys) * S - 10, max(xe) * S + 10, max(ye) * S + 10]
    img.crop([int(max(0, q)) for q in bx]).save(path)

out = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1].endswith('.png') else '/tmp/bolsas.png'
draw(out)
print('dibujo:', out)

# --- pruebas de funciones ---
L.execute('ForeverHUD.features.bags:Sort()')
for i in range(400):
    L.execute('SERVER(); Tick(0.07)')
    if not L.eval('ForeverHUD.Bags and true') : break
L.execute('''
local o = {}
for _, b in ipairs({0,1,2,4}) do for s = 1, CONT[b].size do local v = CONT[b][s]; o[#o+1] = v and (ITEMS[v[1]][1]:sub(1,14) .. "x" .. v[2]) or "." end end
ORDEN = table.concat(o, " | ")
local h = {}; for s = 1, 20 do local v = CONT[3][s]; h[#h+1] = v and (v[1] .. "x" .. v[2]) or "." end
HIERBAS = table.concat(h, " ")
''')
print('movimientos al ordenar:', L.eval('MOVES'))
print('bolsas ordenadas:', L.eval('ORDEN'))
print('bolsa de hierbas:', L.eval('HIERBAS'))
draw(out.replace('.png', '_ordenado.png'))
L.execute('MOVES=0; ForeverHUD.features.bags:Deposit()')
for i in range(100): L.execute('SERVER(); Tick(0.07)')
print('materiales guardados (movimientos):', L.eval('MOVES'))
# otro personaje y banco guardado lejos del banquero
L.execute('CloseBankFrame(); for i=1,3 do Tick(0.1) end')
L.execute('ForeverHUD.features.bags:Toggle(); ForeverHUDBagsChar.init(); for _,i in ipairs(DDITEMS) do if i.value=="Thalia - X" then i.func(nil, i.value) end end')
L.execute('''for _, k in ipairs(ALL) do if k.isBtn and k.label and k.label.text == "Ver banco" then k.scripts.OnClick(k) end end; for i=1,4 do Tick(0.1) end''')
draw(out.replace('.png', '_thalia.png'))
print('globales nuevos:', sorted(k for k in L.eval('NG').keys() if not k.startswith('ForeverHUDBagItem')))
print('globales leídos que no existen:', sorted(k for k in L.eval('GL').keys()))
print('métodos que faltan en el simulador:', sorted(L.eval('MISSING or {}').keys()) if L.eval('MISSING') else [])
# solo bolsas (lejos del banco), vista de este personaje
L.execute('ForeverHUD.features.bags:Close(); ForeverHUD.features.bags:Toggle(); for i=1,3 do Tick(0.1) end')
draw(out.replace('.png', '_solo.png'))
# botón "Ver por secciones": cambia la vista
L.execute('for _, k in ipairs(ALL) do if k.isBtn and k.label and (k.label.text == "Ver por secciones" or k.label.text == "Ver casillas") then VB = k end end')
antes = L.eval('ForeverHUD.db.bags.view'); L.execute('VB.scripts.OnClick(VB)'); print('vista:', antes, '->', L.eval('ForeverHUD.db.bags.view'), '| botón dice:', L.eval('VB.label.text'))
draw(out.replace('.png', '_boton.png'))
# el pie se actualiza al entrar un objeto
def pie(): return L.eval('(function() for _, k in ipairs(ALL) do if k.kind=="FontString" and k.text and tostring(k.text):find("Ocupadas") and k:IsVisible() then return k.text end end end)()')
a = pie(); L.execute('CONT[4][20] = { 33470, 3 }; Event("BAG_UPDATE", 4); for i=1,10 do Tick(0.1) end'); print('pie:', a, '->', pie())
