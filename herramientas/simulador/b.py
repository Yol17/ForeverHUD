from t1 import *
L.execute('''
local H=ForeverHUD
function pins(icon) local r={} for _,f in ipairs(ALL) do if f.data and f.tex and f:IsVisible() and f.tex.tex and f.tex.tex:find(icon) then r[#r+1]=f end end return r end
function row(t) for _,f in ipairs(ALL) do if f.title and f.onClick and f:IsVisible() and (f.title.text or ""):find(t,1,true) then return f end end end
function tip(f) (f:GetScript("OnEnter"))(f); local t=(WorldMapTooltip.owner==f) and WorldMapTooltip or GameTooltip; print("  TIP "..table.concat(t.lines," / "):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
row("Aplastar"):Click()
print("puntos",#pins("Dot"))
for i,f in ipairs(pins("Dot")) do if i<3 then tip(f) end end
tip(pins("Active")[1])
''')
draw('/tmp/s2.png',crop=(340,70,1580,960))
L.execute('''
for _,f in ipairs(pins("Avail")) do tip(f) end
SHIFT=1; tip(pins("Avail")[1]); SHIFT=nil
pins("Avail")[1]:Click()
row("En otras zonas"):Click()
''')
draw('/tmp/s3.png',crop=(340,70,1580,960))
L.execute('''
local H=ForeverHUD
-- esconder
SHIFT=1; local n=#pins("Avail"); row("Decreto"):Click(); SHIFT=nil; print("escondida",n,#pins("Avail")); H.commands.misiones("mostrar")
-- ir a otra zona
row("11247") ; local r=row("Fiordo") ; for _,f in ipairs(ALL) do if f.lines and f.title and f.onClick and f:IsVisible() and f.lines[1] and f.lines[1].text=="Fiordo Aquilonal" then f:Click() break end end
print("fue a",WENT); H.commands.misiones("")
MAP=486; H.Map:Refresh(); print("continente?"); MAP=-1; H.Map:Refresh(); MAP=493; H.Map:Refresh()
-- entregar 12992? y siguiente de la cadena
WorldMapFrame:Hide()
GetPlayerMapPosition=function() return .442,.249 end
Tick(1.1);Tick(.1)
local m=0 for _,f in ipairs(ALL) do if f.parent==Minimap and f.data and f:IsVisible() then m=m+1; if m<3 then tip(f) end end end print("minimapa",m)
-- tooltips
GameTooltip.unitName="Guerrero"; GameTooltip.unit="mouseover"
local function guid(id) return string.format("0xF130%06X00005A",id) end
Q,N=ForeverHUDQuestsDB.quests,ForeverHUDQuestsDB.npcs
for id,n in pairs(N) do if n[1]=="Guerrero de Jotunheim" then GUID=guid(id) end end
GameTooltip.lines={"Guerrero de Jotunheim"}; GameTooltip:Fire("OnTooltipSetUnit"); print("  UNIT "..table.concat(GameTooltip.lines," / "))
for id,n in pairs(N) do if n[1]=="Barón Tajada" then GUID=guid(id); GameTooltip.lines={"Barón"}; GameTooltip:Fire("OnTooltipSetUnit"); print("  UNIT "..id.." "..table.concat(GameTooltip.lines," / ")) end end
GameTooltip.unitName,GameTooltip.unit=nil; GameTooltip.owner=UIParent; GameTooltip.lines={"x"}
CreateFrame("Frame","GameTooltipTextLeft1"); GameTooltipTextLeft1.text="Weeping Quarry Map"; GameTooltip:Fire("OnShow"); print("  OBJ "..table.concat(GameTooltip.lines," / "))
GameTooltip.item="|Hitem:43140:0|h"; GameTooltip.itemName="x"; 
''')
draw('/tmp/s4.png',crop=(1600,0,1910,300))
L.execute('''
local H=ForeverHUD
-- cadena al entregar (13174 hecha -> siguiente 13155 necesita 13172 y 13174)
DONE[13172]=true; for i,q in ipairs(LOG) do if q.id==13172 then table.remove(LOG,i) break end end
Event("QUEST_QUERY_COMPLETE")
TITLE="En medio de la confusión"; GetQuestReward(1)
for i,q in ipairs(LOG) do if q.id==13174 then table.remove(LOG,i) break end end
Event("QUEST_LOG_UPDATE"); for i=1,4 do Tick(.5) end
WorldMapFrame:Show(); print("siguiente visible:", row("Vereth el Maquiavélico")~=nil)
-- nivel bajo
LEVEL=80; MAP=32; H.commands.misiones(""); ForeverHUDMapLow:Click(); H.commands.misiones("")
-- combate: abrir y cerrar
COMBAT=true; WorldMapFrame:Hide(); WorldMapFrame:Show(); ForeverHUDMapTrack:Click(); COMBAT=nil
WorldMap_ToggleSizeUp(); print("tamaño",WORLDMAP_SETTINGS.size, WorldMapTrackQuest:IsShown(), WorldMapPOIFrame:IsShown())
-- config
local C={} ; setmetatable(C,{__index=function() return function(_,p,x,y,a,b,c,d) if type(b)=="function" then b() end end end}); for _,p in ipairs(H.features.quests:ConfigPages()) do p.build(C,UIParent) end
-- estrés: todas las misiones de la base de a 25 en el registro, en sus mapas
local maps={} for k in pairs(ForeverHUDQuestsDB.maps) do maps[#maps+1]=k end table.sort(maps)
local ids={} for id in pairs(Q) do ids[#ids+1]=id end table.sort(ids)
local worst,wt=0,0
for a=1,#ids,25 do
  LOG={{title="Z",header=true}}
  for i=a,math.min(a+24,#ids) do local q=Q[ids[i]]; LOG[#LOG+1]={title=q[1],level=q[2],id=ids[i],boards={{"algo: 0/5","monster"},{"otro: 0/5","item"}}} end
  Event("QUEST_LOG_UPDATE"); for i=1,2 do Tick(.6) end
  MAP=math.floor(maps[(a%#maps)+1]/10); H.Map:Refresh()
  for _,r in ipairs({"["}) do local f=row(r); if f then local t=os.clock(); f:Click(); t=os.clock()-t; if t>worst then worst=t end end end
  local z=0; for _,f in ipairs(ALL) do if f.kind=="Texture" and f.tex==H.FLAT and f.shown and f.parent and f.parent.parent==WorldMapButton then z=z+1 end end
  if z>wt then wt=z end
end
print("peor clic (s)",worst,"tiras de zona máx",wt)
''')
L.execute('''
LEVEL=80; MAP=493; LOG={{title="Z",header=true}}; DONE={}
local function need(id) local q=Q[id]; if not q then return end
  local function d(p) if not DONE[p] then DONE[p]=true; need(p) end end
  if q[14] then for _,p in ipairs(q[14]) do d(p) end end
  if q[15] then d(q[15][1]) end end
need(13155); Event("QUEST_QUERY_COMPLETE"); Event("QUEST_LOG_UPDATE"); for i=1,3 do Tick(.6) end; ForeverHUD.Map:Refresh()
for _,f in ipairs(pins("Avail")) do tip(f) end
''')
L.execute('print("GLOBALES LEIDOS NIL"); for k in pairs(GL) do io.write(tostring(k)," ") end print("\\nNUEVOS") for k in pairs(NG) do if not k:find("ForeverHUDMap") then io.write(k," ") end end print()')
