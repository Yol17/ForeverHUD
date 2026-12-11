from t1 import *
C=(340,70,1580,960)
L.execute('''
local H=ForeverHUD
NOWT=os.time{year=2026,month=12,day=10,hour=20,min=10}
function row(t) for _,f in ipairs(ALL) do if f.title and f.onClick and f:IsVisible() and (f.title.text or ""):find(t,1,true) then return f end end end
function tab(t) for _,f in ipairs(ALL) do if f.tab==t and f.text then f:Click() return end end error("sin tab "..t) end
function sec(k) for _,f in ipairs(ALL) do if f.key==k and f.count and f:IsVisible() then f:Click() return end end error("sin sec "..k) end
''')
draw('/tmp/g0.png',crop=C)
L.execute('local t=os.clock(); tab("zone"); print("zona 1a",os.clock()-t); t=os.clock(); ForeverHUD.Map:Refresh(); print("zona 2a",os.clock()-t)')
draw('/tmp/g1.png',crop=C)
L.execute('''
for _,f in ipairs(ALL) do if f.title and f.onClick and f:IsVisible() and f.lines and f.lines[1].text and f.lines[1].text:find("^Falta: ") then LOCKED=f end end
print(LOCKED.title.text, LOCKED.lines[1].text); LOCKED:Click()''')
draw('/tmp/g2.png',crop=C)
L.execute('''
tab("find"); local e=ForeverHUDMapFind; e:SetText("cantera"); e:Fire("OnTextChanged"); local t=os.clock(); for i=1,4 do Tick(.2) end print("buscar",os.clock()-t)''')
draw('/tmp/g3.png',crop=C)
L.execute('''
for _,w in ipairs{"baron tajada","lobo","12992","harris pilton","zzzz","a"} do ForeverHUDMapFind:SetText(w); ForeverHUDMapFind:Fire("OnTextChanged"); local t=os.clock(); for i=1,4 do Tick(.2) end print(w,os.clock()-t) end
ForeverHUDMapFind:SetText("baron tajada"); ForeverHUDMapFind:Fire("OnTextChanged"); for i=1,4 do Tick(.2) end
row("Tajada"):Click()''')
draw('/tmp/g4.png',crop=C)
L.execute('''
NOWT=NOWT-90000
local DBD=ForeverHUD.db.quests.diary
ForeverHUDMapNote:SetText("juntar para el caballo"); ForeverHUDMapNote:Fire("OnEnterPressed")
Event("PLAYER_LEVEL_UP",78)
NOWT=NOWT+90000
-- aceptar
local q=ForeverHUDQuestsDB.quests
LOG[#LOG+1]={title=q[13119][1].."",level=80,id=13119,boards={}}
for i,v in ipairs(LOG) do if v.id==13084 then TITLE=v.title; GetQuestReward(1); table.remove(LOG,i) break end end
for i,v in ipairs(LOG) do if v.id==12992 then table.remove(LOG,i) break end end
Event("QUEST_LOG_UPDATE"); for i=1,4 do Tick(.5) end
LOG[#LOG+1]={title=q[12992][1],level=80,id=12992,boards={{"Vrykul asesinado: 0/15","monster"}}}
Event("QUEST_LOG_UPDATE"); for i=1,4 do Tick(.5) end
tab("diary"); print(#DBD)
row("Entregaste"):Click()
''')
draw('/tmp/g5.png',crop=C)
L.execute('print("NUEVOS") for k in pairs(NG) do io.write(k," ") end print()')
