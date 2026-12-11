from t1 import *
C=(340,70,1580,960)
L.execute('''
local H=ForeverHUD
function row(t) for _,f in ipairs(ALL) do if f.title and f.onClick and f:IsVisible() and (f.title.text or ""):find(t,1,true) then return f end end end
function tab(t) for _,f in ipairs(ALL) do if f.tab==t and f.text then f:Click() return end end error("sin tab "..t) end
local n=0 for _,f in ipairs(ALL) do if f.data and f:IsVisible() and f.tex and f.tex.tex and (f.tex.tex:find("Tracking") or f.tex.tex:find("Gossip")) then n=n+1 if n<4 then (f:GetScript("OnEnter"))(f); print("TIP "..table.concat(WorldMapTooltip.lines or GameTooltip.lines," / ")) end end end
print("iconos lugares",n)
''')
draw('/tmp/l0.png',crop=C)
L.execute('''
ForeverHUDMapPlaces:Click()
''')
draw('/tmp/l1.png',crop=C)
L.execute('''
ForeverHUDMapPlaces:Click()
tab("find"); ForeverHUDMapFind:SetText("el saltador"); ForeverHUDMapFind:Fire("OnTextChanged"); for i=1,3 do Tick(.2) end
row("El Saltador"):Click()
local a=0 for _,f in ipairs(ALL) do if f.data and f.data.rot and f:IsVisible() then a=a+1 end end print("flechas",a)
''')
draw('/tmp/l2.png',crop=C)
L.execute('''
-- todas las zonas con lugares: errores y cantidad de pines
local worst,wk=0
for k in pairs(ForeverHUDQuestsDB.towns) do MAP=math.floor(k/10); FLOOR=k%10; local t=os.clock(); ForeverHUD.Map:Refresh(); t=os.clock()-t; if t>worst then worst,wk=t,k end end
print("peor zona",worst,wk)
''')
L.execute('''
MAP=493; FLOOR=0; ForeverHUD.Map:Refresh()
ForeverHUDMapPlaces:Click()
local c=0 for _,f in ipairs(ALL) do if f.key=="vende" and f.SetChecked then f.checked=true; f:Click(); c=c+1 end end
local n=0 for _,f in ipairs(ALL) do if f.data and f:IsVisible() and f.tex and f.tex.tex and f.tex.tex:find("Vendor") then n=n+1 end end
print("casilla",c,"vendedores visibles",n, ForeverHUD.db.quests.places.vende)
print("GLOBALES NUEVOS") for k in pairs(NG) do if not k:find("ForeverHUDMap") then io.write(k," ") end end print()
''')
