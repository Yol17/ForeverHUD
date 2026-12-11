# Prueba de la guía del registro de misiones (UI/QuestGuide.lua, v1.42.0).
# Imita lo justo del registro de Blizzard 3.3.5 (QuestLogFrame.lua/.xml) y
# carga la guía encima. Uso: python3 qg.py  (dibuja /tmp/qg*.png)
from run import *
L.execute('''
-- Registro de Blizzard (lo mínimo, con los nombres y medidas reales)
QuestDifficultyColors = {}
for _, k in ipairs({ "impossible", "verydifficult", "difficult", "standard", "trivial", "header" }) do
  local f = { name = k }; _G["QuestDifficulty_" .. k] = f
end
QuestDifficulty_Standard = { r = 1, g = .82, b = 0 }; QuestDifficulty_Header = { r = .7, g = .7, b = .7 }
GameFontNormalLeft, GameFontBlack = {}, {}
QuestFont, QuestTitleFont, QuestFontNormalSmall = { size = 13 }, { size = 18 }, { size = 11 }
GetQuestDifficultyColor = function(l) return { r = 1, g = .82, b = 0, font = QuestDifficulty_Standard } end
CreateFont = function(n) local f = { }; function f:SetFontObject() end; function f:SetTextColor(r, g, b) self.c = { r, g, b } end; _G[n] = f; return f end
ITEM_QUALITY_COLORS = { [5] = { r = 1, g = .5, b = 0 } }
GetItemInfo = function(id) if id == 49623 then return "Agonía de Sombras", "|Hitem:49623|h", 5 end end
GetItemIcon = function() return "Interface\\\\Icons\\\\x" end
IsModifiedClick = function() return false end
LOCALIZED_CLASS_NAMES_MALE = { ROGUE = "Pícaro", WARRIOR = "Guerrero", PALADIN = "Paladín", DEATHKNIGHT = "Caballero de la Muerte" }

local Wt = getmetatable(UIParent)
local W = Wt.__index
function Wt.__index(t, k)
  if k == "SetNormalTexture" then return function(self, p) self.ntex = self.ntex or self:CreateTexture(); self.ntex.tex = p ~= "" and p or nil end end
  if k == "GetNormalTexture" then return function(self) return self.ntex end end
  if k == "SetHighlightTexture" then return function(self, p) self.htex = self.htex or self:CreateTexture(nil, "HIGHLIGHT"); self.htex.tex = p end end
  if k == "GetHighlightTexture" then return function(self) return self.htex end end
  if k == "SetNormalFontObject" then return function(self, f) self.fobj = f; if self.normalText and f and f.c then self.normalText:SetTextColor(unpack(f.c)) elseif self.normalText and f and f.r then self.normalText:SetTextColor(f.r, f.g, f.b) end end end
  if k == "SetFontObject" then return function(self, f) self.fobj = f; if f and f.size then self.size = f.size end end end
  if k == "SetText" and t.normalText then return function(self, x) self.text = x; self.normalText:SetText(x) end end
  return W(t, k)
end
local Make0 = Make
function Make(kind, name, parent, tpl)
  local f = Make0(kind, name, parent, tpl)
  if tpl == "QuestLogTitleButtonTemplate" then
    f.w, f.h = 299, 16
    f.tag = f:CreateFontString(); f.tag:SetPoint("RIGHT", f, "RIGHT", -2, 0); f.tag.just = "RIGHT"; f.tag.size = 12
    f.groupMates = f:CreateFontString(); f.check = f:CreateTexture()
    f.normalText = f:CreateFontString(name and name .. "NormalText"); f.normalText:SetPoint("LEFT", f, "LEFT", 20, 0); f.normalText.just = "LEFT"; f.normalText.size = 12
    f.scripts.OnClick = function(self) QuestLog_SetSelection(self:GetID()) end
  elseif tpl == "FauxScrollFrameTemplate" then
    local b = Make0("Slider", name .. "ScrollBar", f); b:SetPoint("TOPLEFT", f, "TOPRIGHT", 6, -16); b.w = 16; b.h = 50
    Make0("Frame", name .. "ScrollChildFrame", f)
    Make0("Button", name .. "ScrollBarScrollUpButton", b); Make0("Button", name .. "ScrollBarScrollDownButton", b)
  elseif tpl == "InputBoxTemplate" then
    f.text = ""
  end
  return f
end
CreateFrame = function(k, n, p, t) return Make(k, n, p, t) end
function Wt.SetID(self, i) self.id = i end
function Wt.GetID(self) return self.id end
function Wt.GetValue(self) return self.val or 0 end

FauxScrollFrame_GetOffset = function(f) return f.offset or 0 end
FauxScrollFrame_SetOffset = function(f, o) f.offset = o end
FauxScrollFrame_OnVerticalScroll = function(self, value, h, fn) self.offset = math.floor(value / h + .5); fn(self) end
FauxScrollFrame_Update = function(f, n, vis) if n > vis then f:Show() else f:Hide() end; FAUX = { n, vis } end
QuestLogTitleButton_Resize = function() end

QuestLogFrame = Make("Frame", "QuestLogFrame", UIParent); QuestLogFrame.w, QuestLogFrame.h = 682, 447
QuestLogFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -40); QuestLogFrame:SetBackdrop({}); QuestLogFrame:SetBackdropColor(.17, .14, .11, 1)
local right = QuestLogFrame:CreateTexture(); right:SetTexture(.91, .84, .68, 1); right.w, right.h = 310, 345; right:SetPoint("TOPRIGHT", QuestLogFrame, "TOPRIGHT", -26, -72)
QuestLogScrollFrame = Make("ScrollFrame", "QuestLogScrollFrame", QuestLogFrame); QuestLogScrollFrame.w, QuestLogScrollFrame.h = 305, 335
QuestLogScrollFrame:SetPoint("TOPLEFT", QuestLogFrame, "TOPLEFT", 19, -75)
local child = Make("Frame", nil, QuestLogScrollFrame); QuestLogScrollFrame.scrollChild = child; QuestLogScrollFrame:SetScrollChild(child); child.w, child.h = 305, 335
QuestLogScrollFrame.buttons = {}
for i = 1, 22 do local b = Make("Button", "QuestLogScrollFrameButton" .. i, child, "QuestLogTitleButtonTemplate"); b:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * 16); QuestLogScrollFrame.buttons[i] = b end
QuestLogDetailScrollFrame = Make("ScrollFrame", "QuestLogDetailScrollFrame", QuestLogFrame); QuestLogDetailScrollFrame.w, QuestLogDetailScrollFrame.h = 298, 333
QuestLogDetailScrollFrame:SetPoint("TOPRIGHT", QuestLogFrame, "TOPRIGHT", -32, -77)
DETAIL = QuestLogDetailScrollFrame:CreateFontString(); DETAIL:SetPoint("TOPLEFT", QuestLogDetailScrollFrame, "TOPLEFT", 0, 0); DETAIL.w = 290; DETAIL.col = { 0, 0, 0, 1 }; DETAIL.just = "LEFT"
QuestLogHighlightFrame = Make("Frame", "QuestLogHighlightFrame", UIParent)
EmptyQuestLogFrame = Make("Frame", "EmptyQuestLogFrame", QuestLogFrame); EmptyQuestLogFrame:Hide()
for _, n in ipairs({ "QuestLogFrameAbandonButton", "QuestLogFrameTrackButton", "QuestLogFramePushQuestButton" }) do local b = Make("Button", n, QuestLogFrame); b.Disable = function(s) s.off = true end; b.Enable = function(s) s.off = false end end

ENTRIES = {}
GetNumQuestLogEntries = function() return #ENTRIES, #ENTRIES end
GetQuestLogTitle = function(i) local e = ENTRIES[i]; if e then return e.title, e.level, nil, nil, e.header end end
SELECTION = 0
QuestLog_SetSelection = function(i) SELECTION = i; if i > 0 and ENTRIES[i] and not ENTRIES[i].header then QuestLog_UpdateQuestDetails() end end
QuestLog_UpdateQuestDetails = function() DETAIL:SetText("Detalle de Blizzard: " .. tostring(ENTRIES[SELECTION] and ENTRIES[SELECTION].title)); QuestLogDetailScrollFrame:Show() end
QuestLogControlPanel_UpdateState = function() QuestLogFrameAbandonButton:Enable(); QuestLogFrameTrackButton:Enable() end
QuestLog_Update = function()
  if not QuestLogFrame:IsShown() then return end
  local n = #ENTRIES
  for i, b in ipairs(QuestLogScrollFrame.buttons) do
    b:SetID(i)
    local e = ENTRIES[i]
    if e then b:SetText(e.header and e.title or "  " .. e.title); b.normalText.col = e.header and { .7, .7, .7, 1 } or { 1, .82, 0, 1 }; b:Show() else b:Hide() end
  end
end
QuestLogScrollFrame.update = QuestLog_Update
''')
L.execute(src(R + 'ForeverHUD/UI/QuestGuide.lua'))
L.execute('ForeverHUD:InitDB()')
exec(open('t1.py', encoding='utf-8').read().split('from run import *', 1)[1])
L.execute('''
ENTRIES = { { title = "Ciudadela de la Corona de Hielo", header = true }, { title = "Infusión profana", level = 80 },
  { title = "Tundra Boreal", header = true }, { title = "Recuperar la cantera", level = 72 }, { title = "En medio de la confusión", level = 72 } }
WorldMapFrame:Hide()
QuestLogFrame:Hide(); QuestLogFrame:Show()
QuestLog_SetSelection(2)
''')
C = (40, 40, 40 + 682 * 1.4 + 40, 40 + 447 * 1.4 + 120)
draw('/tmp/qg0.png', crop=None)
L.execute('''
local H = ForeverHUD
local function row(t) for _, f in ipairs(ALL) do if f.row and f:IsVisible() and (f.text or ""):find(t, 1, true) then return f end end error("sin fila " .. t) end
ROW = row
local head = ForeverHUDGuideFind.parent
local t = os.clock(); head:Click(); print("abrir guía", os.clock() - t)
print("alto lista Blizzard", QuestLogScrollFrame:GetHeight(), "filas guía", #ForeverHUDGuideRow1:GetParent().kids)
local t = os.clock(); row("Legendarios"):Click(); print("legendarios", os.clock() - t)
row("Agonía de Sombras"):Click()
print("página", ForeverHUDGuidePage:IsShown(), "detalle Blizzard", QuestLogDetailScrollFrame:IsShown(), "abandonar apagado", QuestLogFrameAbandonButton.off)
''')
draw('/tmp/qg1.png')
L.execute('''
ROW("Quel'Delar"):Click()
''')
draw('/tmp/qg2.png')
L.execute('''
ROW("Legendarios"):Click()
local t = os.clock(); ROW("Misiones de clase"):Click(); print("clase", os.clock() - t)
ROW("Mansión Ravenholdt"):Click()
''')
draw('/tmp/qg3.png')
L.execute('''
ROW("Misiones de clase"):Click()
for _, k in ipairs({ "Cadenas largas", "Reputaciones", "Eventos", "Diarias", "Profesiones", "Accesos", "Monturas" }) do
  local t = os.clock(); ROW(k):Click(); print(k, os.clock() - t); ROW(k):Click()
end
ROW("Monturas"):Click(); ROW("Dracos"):Click(); ROW("Monturas"):Click()
ForeverHUDGuideFind:SetText("cantera"); ForeverHUDGuideFind:Fire("OnTextChanged"); for i = 1, 3 do Tick(.2) end
''')
draw('/tmp/qg4.png')
L.execute('''
ROW("Recuperar la cantera"):Click()
''')
draw('/tmp/qg5.png')
L.execute('''
-- volver a una misión del registro
QuestLogScrollFrameButton2:Click()
print("página", ForeverHUDGuidePage:IsShown(), "detalle Blizzard", QuestLogDetailScrollFrame:IsShown(), DETAIL.text)
-- cerrar la guía: la lista de Blizzard vuelve a su alto
local head = ForeverHUDGuideFind.parent
head:Click(); print("alto lista Blizzard", QuestLogScrollFrame:GetHeight())
print("NUEVOS"); local t = {} for k in pairs(NG) do t[#t+1]=k end table.sort(t) print(table.concat(t, " "))
''')
L.execute('''print("FALTAN"); local t = {} for k in pairs(GL) do t[#t+1]=k end table.sort(t) print(table.concat(t, " "))''')
