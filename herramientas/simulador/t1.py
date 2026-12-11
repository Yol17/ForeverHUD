from run import *
# datos: previas en cadena de las misiones del registro
Q={k:v for k,v in ()}
L.execute('''
LOADQ()
local Q=ForeverHUDQuestsDB.quests
DONE={}
local function need(id) local q=Q[id]; if not q then return end
  local function d(p) if not DONE[p] then DONE[p]=true; need(p) end end
  if q[14] then for _,p in ipairs(q[14]) do d(p) end end
  if q[15] then d(q[15][1]) end end
local ids={13174,12992,13172,13119,13084}
for _,i in ipairs(ids) do need(i) end
DONE[13117]=true
local function q(id,b,c) return {title=Q[id][1],level=Q[id][2],id=id,boards=b,complete=c} end
LOG={ {title="Corona de Hielo",header=true},
 q(13174,{{"Documento de Cantera Llorosa: 1/1","item",1},{"Libro de Cantera Llorosa: 0/1","item"},{"Mapa de Cantera Llorosa: 0/1","item"},{"Horario de Cantera Llorosa: 0/1","item"}}),
 q(12992,{{"Vrykul asesinado: 9/15","monster"}}), q(13172,{{"No-muertos de la cantera: 34/80","monster"}}),
 q(13119,{{"Primer altar de invocación destruido: 1/1","monster",1},{"Segundo altar de invocación destruido: 0/1","monster"}}),
 q(13084,{{"Estandarte vrykul quemado: 10/10","object",1}},1),
 {title="Fiordo Aquilonal",header=true,collapsed=true}, q(11247,{{"x: 0/1","object"}}) }
''')
L.execute('''SERVER_OK=true
local H=ForeverHUD
for _,k in ipairs(H.featureOrder) do H.features[k]:Create() end
Event("PLAYER_ENTERING_WORLD")
for i=1,40 do Tick(0.5) end
WorldMapFrame:Show()
''')
