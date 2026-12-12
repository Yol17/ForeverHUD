# Traspaso: rastreador de auras y HUD de las demás clases, 11/12/2026

Nota para arrancar en un chat nuevo la **etapa 11** de la hoja de ruta ("Rastreador de auras y HUD de las demás clases": el motor primero y después cada clase con su lista).

## Estado del addon
- **Actualización 11/12/2026: la v1.45.0 ya trae el motor (`HUD/Auras.lua`) y el apartado del Chamán (`HUD/Clases.lua`); ver "Etapa 11" en `docs/plan.md`. Después (hasta la v1.58.0) se sumaron configurar desde el modo mover, vista previa, armado por talentos, una sola lista, condiciones y el apartado de las 10 clases; ver los pasos de la etapa 11 en `docs/plan.md`.**
- Versión en el repo antes de esta etapa: **v1.44.2** (`ForeverHUD/ForeverHUD.toc` y `H.version` en `Core.lua`). Carpetas: `ForeverHUD`, `ForeverHUD_BiS`, `ForeverHUD_Dungeons`, `ForeverHUD_Quests` (las tres últimas LoadOnDemand).
- Última etapa cerrada: **14, bolsas y banco unificados** (`UI/Bags.lua`, probada por el usuario: "anda todo bien").
- `docs/plan.md` es la documentación más completa. Lo de esta etapa está en **"## 2. HUD por clase"** y **"### 2b. Rastreador de auras (estilo WeakAuras liviano)"**, con la tabla "Qué vigila cada clase por defecto". `docs/meta-final.md` tiene agregados que todavía no pasaron al plan.

## Qué ya existe y conviene reusar (no duplicar)
- **HUD base** (`Core.lua`): vida, recurso con colores por tipo, swing timer, `H:RegisterModule(clase, M)` con `M:Create(hud, topSlot, swingBox)`, `M:Refresh()`, `M:ConfigPages()`.
- **Módulo de Pícaro** (`HUD/Rogue.lua`, ~575 líneas): combos, barras de auras con tiempo (`UpdateAuras`/`UpdateTimers`), fila de cooldowns (una fila, tamaño, cuáles, separarla del HUD), aviso de venenos, páginas de opciones. **Es el modelo** para las demás clases: conviene sacar de ahí un motor común en vez de copiarlo diez veces.
- **Alertas** (`Combat/Alerts.lua`): ya tiene una lista editable de procs y buffs ("HUD > Procs", modo proc o falta) con sonido y color.
- **Marcos de banda** (`UI/RaidFrames.lua`): ya muestran las auras de tu clase en cada integrante (`CLASS_AURAS`, línea ~111: Alma debilitada, Renovar, Señal de luz, Rejuvenecimiento, Abstención...). El "en el grupo" del 2b ya está casi hecho ahí.
- Cooldowns de banda (`Combat/RaidCooldowns.lua`) y nameplates con combos (`UI/Nameplates.lua`).

## Forma de trabajo del usuario (respetar siempre)
- Escribe en español rioplatense; **no es programador**: respuestas claras y cortas.
- **Maquetas grandes antes de programar** (2 o 3) y que elija. Prefiere el **aspecto de Blizzard con algunos plus**, todo claro y no apretado. No le gustó el rediseño minimalista completo.
- **No agregar lo que el juego ya trae.** Antes de proponer algo como nuevo, revisarlo en `wowgaming/3.3.5-interface-files` (se puede clonar con `git clone --depth 1 --filter=blob:none --sparse`; FrameXML está en la raíz).
- Cada cambio: número de versión nuevo en el `.toc`, en `Core.lua`, en `LEEME.txt` y en `README.md`; nota en `docs/plan.md`; commit y push a `Yol17/ForeverHUD` (rama `main`); y un **zip con las 4 carpetas** del addon para reemplazar.
- Solo ve los errores en el **chat del juego**: el código nuevo tiene que avisar ahí (con `pcall`, sin repetir el mismo mensaje sin parar).
- **Archivo nuevo en el `.toc` = cerrar y abrir el juego** (con /reload no se carga). Evitar archivos nuevos si se puede; si se suma uno, avisarle.
- Revisar con `luac5.1 -l` que no queden lecturas globales de variables locales y ojo con el tope de 200 locales por archivo. Los `.lua` van con fin de línea CRLF (`.gitattributes`). En 3.3.5a **no existe `SetShown`** ni `C_Timer` (usar `H:After`).
- Simuladores en `herramientas/simulador` (`pip install lupa pillow`, `apt install lua5.1`): `bolsas.py` es el ejemplo más nuevo de cómo correr un archivo real con un WoW de mentira y dibujar un PNG.
- Regla del plan: sin depender de otros addons; librerías dentro de `ForeverHUD\Libs`.

## Datos del cliente 3.3.5a a tener en cuenta
- Auras: `UnitAura(unit, i, filtro)` / `UnitBuff` / `UnitDebuff` devuelven `name, rank, icon, count, debuffType, duration, expirationTime, unitCaster, isStealable, shouldConsolidate, spellId`. El filtro `"PLAYER"` da solo las tuyas. Evento `UNIT_AURA`.
- Nombres de hechizos con `GetSpellInfo(id)` (sirve en cualquier idioma). Cooldowns con `GetSpellCooldown`. Runas del CdM: `GetRuneCooldown`, `GetRuneType`, eventos `RUNE_POWER_UPDATE` y `RUNE_TYPE_UPDATE`. Tótems: `GetTotemInfo(1..4)`, evento `PLAYER_TOTEM_UPDATE`. Formas del druida: `GetShapeshiftForm`, `UPDATE_SHAPESHIFT_FORM`. Fragmentos de alma: `GetItemCount(6265)`. Mascota: `UnitHealth("pet")`, `GetPetHappiness()`.
- Blizzard 3.3.5a ya trae: el marco de runas del CdM debajo del marco del jugador, la barra de tótems del chamán, la barra de formas/posturas y los combos en el marco del objetivo. Revisar antes de proponer algo parecido.

## Qué proponerle (en maquetas, que elija)
Primero preguntarle qué clases juega o quiere primero y qué le molesta hoy. Ideas a ofrecer, sin dar nada por decidido:
- Un motor común de auras (íconos con contador o barras con tiempo, "solo míos", avisos de falta, de vencimiento y de proc) con una lista editable desde la configuración, que reemplace las barras propias del Pícaro sin perder nada de lo que tiene.
- Para cada clase: su recurso o extra (runas, tótems, fragmentos, formas, mascota), sus auras por defecto (tabla del plan) y su fila de cooldowns.
- Cómo se edita la lista (agregar por ID o por nombre, color, tamaño, dónde se ve).
