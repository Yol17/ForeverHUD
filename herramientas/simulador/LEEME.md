# Simulador del mapa de misiones

Corre `ForeverHUD/UI/WorldMap.lua` y `ForeverHUD/UI/QuestPins.lua` fuera del juego (Lua 5.1 con `lupa`) con un
WoW 3.3.5 de mentira (`stub.lua`, `world.lua`) y dibuja la ventana en PNG para revisar.

- Requisitos: `pip install lupa pillow` (lupa con Lua 5.1: `import lupa.lua51`).
- `python3 b.py`: prueba general (misiones, tooltips, minimapa, globales nuevos).
- `g.py` pestañas (zona, buscar, diario), `l.py` Lugares, `r.py` Recolección, `z.py` zoom, `perf.py` tirones.
- En un script: `from t1 import *`, después `L.execute('...lua...')` y `draw('/tmp/x.png', crop=(340,70,1580,960))`.
- `mapa.jpg` es un dibujo de referencia de Corona de Hielo (no es el arte del juego).
- No dibuja recortes (ScrollFrame), líneas ni texturas reales: eso se prueba en el juego.
- Usa la fuente Marcellus en `/root/.fonts/marcellus-latin-400-normal.ttf` (cambiar `FONT` en `run.py` si está en otro lado).
- `python3 auras.py [carpeta]`: rastreador de auras y HUD (`HUD/Auras.lua`, `HUD/Clases.lua`, `HUD/Rogue.lua`): las tres ramas del chamán, el pícaro, las páginas de opciones (agregar, quitar, grupo nuevo, modo mover) y PNG en `/tmp/auras`. Usa `auras_stub.lua`.
- `python3 bolsas.py [salida.png] [secciones]`: ventana de bolsas y banco (`UI/Bags.lua`): dibuja, ordena, guarda materiales, otro personaje y banco guardado.
- `python3 config.py [carpeta] [CLASE ...]`: ventana de configuración con todos los módulos del `.toc`: abre cada página, avisa si algo pasa el borde de la ventana o si un nombre del árbol no entra, y dibuja Inicio, el árbol y el buscador (por defecto chamán y pícaro, PNG en `/tmp/config`).
- `python3 rayos.py [salida.png]`: rayos de luz y flecha (`UI/Beams.lua`): placas de mentira, quién tiene rayo y con qué estilo, lista, raros, élites, objetivo, combate, placas solas, flecha a misiones e hierbas (pasa al siguiente, clic para saltear), modo mover y PNG.
- `python3 medidor.py [carpeta]`: medidor estilo Details (`Combat/Meter.lua`, `Combat/MeterUI.lua`): grupo de 5 de mentira (con elemental y lobo), pelea con jefe, escudo, interrupción, disipación, CC, fuego amigo y una muerte; revisa los números, el registro de muerte, menús, detalle, chat, `/fhud reset meter`, modo mover y el paso de datos viejos, y dibuja PNG en `/tmp/medidor`.
