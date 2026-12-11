from t1 import *
C=(340,70,1580,960)
L.execute('''
local H=ForeverHUD
GetNumSkillLines=function() return 3 end
GetSkillLineInfo=function(i) if i==1 then return "Profesiones",1 end if i==2 then return "Minería",nil,nil,450 end return "Herboristería",nil,nil,300 end
Event("SKILL_LINES_CHANGED"); Tick(.1)
H.Map:Refresh()
local function count(p) local n=0 for _,f in ipairs(ALL) do if f.data and f:IsVisible() and f.tex and f.tex.tex and f.tex.tex:find(p) then n=n+1 end end return n end
print("iconos item", count("item"), count("INV_"))
local f; for _,x in ipairs(ALL) do if x.data and x:IsVisible() and x.tex and x.tex.tex and x.tex.tex:find("item%d") then f=x break end end
f:GetScript("OnEnter")(f); print("TIP "..table.concat((WorldMapTooltip.owner==f and WorldMapTooltip or GameTooltip).lines," / "))
ForeverHUDMapGather:Click()
local rows=0 for _,x in ipairs(ALL) do if x.set and x:IsVisible() then rows=rows+1 end end print("filas menu",rows)
''')
draw('/tmp/r1.png',crop=C)
L.execute('''
local H=ForeverHUD
-- apagar hierbas
for _,x in ipairs(ALL) do if x.set and x:IsVisible() and x.label and x.label.text=="Hierbas" then x.checked=true; x:Click() end end
-- juntar
GetNumLootItems=function() return 1 end; GetLootSlotLink=function() return "|Hitem:36912:0|h[x]|h" end
GetPlayerMapPosition=function() return .5,.5 end
Event("UNIT_SPELLCAST_SUCCEEDED","player",GetSpellInfo(2575)); Event("LOOT_OPENED")
Event("UNIT_SPELLCAST_SUCCEEDED","player",GetSpellInfo(2575)); Event("LOOT_OPENED")
local g=H.db.quests.gathered; for k,l in pairs(g) do for _,m in ipairs(l) do print("juntado",k,unpack(m)) end end
WorldMapFrame:Hide(); Tick(1.2); Tick(.2)
local m=0 for _,f in ipairs(ALL) do if f.parent==Minimap and f.data and f:IsVisible() then m=m+1 end end print("minimapa",m)
print("GLOBALES") for k in pairs(NG) do if not k:find("ForeverHUDMap") then io.write(k," ") end end print()
''')
L.execute('''
GetNumTrackingTypes=function() return 1 end; GetTrackingInfo=function() return "Buscar minerales","Interface\\\\Icons\\\\Spell_Nature_Earthquake",1 end
Event("MINIMAP_UPDATE_TRACKING"); Tick(1.2); Tick(.2)
local m=0 for _,f in ipairs(ALL) do if f.parent==Minimap and f.data and f:IsVisible() then m=m+1 end end print("minimapa con rastreo",m)
ForeverHUD.Map:Refresh(); WorldMapFrame:Show(); ForeverHUDMapGather:Click()
''')
