import sys
from t1 import *
L.execute('''
local Q=ForeverHUDQuestsDB.quests
local function q(id,b) return {title=Q[id][1],level=Q[id][2],id=id,boards=b or {{"Cosa "..id..": 0/20","monster"},{"Otra "..id..": 0/5","item"}}} end
LOG={{title="Corona",header=true},q(13174),q(12992),q(13172),q(13119),q(13092),q(13170),q(13169),q(13171),q(13071)}
for z,ids in ipairs({{11247,11248},{11301,11300},{12000,12004},{12100,12104},{12200,12201},{12500,12501}}) do LOG[#LOG+1]={title="Zona"..z,header=true,collapsed=true}; for _,i in ipairs(ids) do if Q[i] then LOG[#LOG+1]=q(i) end end end
WorldMapFrame:Hide(); Event("QUEST_LOG_UPDATE"); for i=1,40 do Tick(.6) end
EXPANDED=0
local worst,tot=0,0
for k=1,15 do LOG[4].boards[1][1]="Cosa 13172: "..k.."/20"; Event("QUEST_LOG_UPDATE")
 for i=1,3 do local t=os.clock(); Tick(.6); t=os.clock()-t; tot=tot+t; if t>worst then worst=t end end end
print(string.format("peor cuadro %.1f ms, total %.1f ms, desplegados %d",worst*1000,tot*1000,EXPANDED))
''')
