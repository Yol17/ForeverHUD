from t1 import *
C=(340,70,1580,960)
L.execute('''
local M=ForeverHUD.Map
print("clip",M.clip~=nil, WorldMapDetailFrame:GetParent()~=WorldMapFrame, WorldMapButton:GetEffectiveScale())
CURSOR={600,500}
local s=os.clock()
WorldMapButton:GetScript("OnMouseWheel")(WorldMapButton,1)
WorldMapButton:GetScript("OnMouseWheel")(WorldMapButton,1)
WorldMapButton:GetScript("OnMouseWheel")(WorldMapButton,1)
Tick(.1)
print("z",M.zoom.z,M.zoom.ox,M.zoom.oy,"K",M.K(), "scroll",M.clip.hs,M.clip.vs, "lineas",#LINES)
''')
draw('/tmp/z1.png',crop=C)
L.execute('''
local M=ForeverHUD.Map
-- arrastrar
CURSOR={600,500}; MOUSEDOWN=true; WorldMapButton:GetScript("OnMouseDown")(WorldMapButton,"LeftButton")
CURSOR={700,450}; Tick(.02)
local mapBefore=MAP
MOUSEDOWN=false; WorldMapButton:GetScript("OnMouseUp")(WorldMapButton,"LeftButton")
print("tras arrastrar",M.zoom.ox,M.zoom.oy,"mapa igual",MAP==mapBefore)
M.ZoomTo(1); print("z1",M.zoom.z,M.clip.hs,M.clip.vs)
''')
