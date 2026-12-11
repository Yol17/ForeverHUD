# Traspaso: bolsas y banco unificados, 11/12/2026

Nota para arrancar en un chat nuevo la etapa de **bolsas unificadas** (en la hoja de ruta figura como "10 Bolsas unificadas"; el número 10 lo terminó usando el mapa con misiones, así que en el plan conviene registrarla con un número nuevo, por ejemplo 14, y corregir la tabla).

## Estado del addon
- Versión en el repo: **v1.43.3** (`ForeverHUD/ForeverHUD.toc`). Carpetas: `ForeverHUD`, `ForeverHUD_BiS`, `ForeverHUD_Dungeons`, `ForeverHUD_Quests` (las tres últimas LoadOnDemand).
- Hecho desde la última hoja de ruta: etapa 9 (nameplates, botones, minimapa, chat; después rehecha "un menú por paso": panel de personaje y talentos con columna plegable, profesiones más altas; el resto de las ventanas quedan como Blizzard), etapa 10 (mapa del mundo en ventana con misiones estilo Questie, lugares, recolección, tipos de misión) y 10.9 (registro de misiones propio con guía tipo wiki, v1.43.x, falta probar).
- **No hay nada de bolsas ni banco en el código todavía** (ningún archivo toca `ContainerFrame`, `BankFrame` ni `ToggleBackpack`).
- Documentación: `docs/plan.md` del repo es la más completa (la copia del proyecto quedó en v1.25.0). `docs/meta-final.md` tiene agregados que todavía no se pasaron al plan (meta DragonUI, librerías permitidas, guía de profesiones).

## Forma de trabajo del usuario (respetar siempre)
- Escribe en español rioplatense; no es programador. Respuestas claras y cortas.
- **Maquetas grandes antes de programar** y que elija. Prefiere el **aspecto de Blizzard con algunos plus**, todo claro y no apretado. No le gustó el rediseño minimalista completo.
- **No agregar lo que el juego ya trae.** Antes de proponer algo como nuevo, revisar en `wowgaming/3.3.5-interface-files` (FrameXML y Blizzard_*) que Blizzard no lo tenga.
- Cada cambio: número de versión nuevo en el `.toc` y en `Core.lua`, commit y push a `Yol17/ForeverHUD`, y un **zip con las carpetas del addon** para que reemplace.
- Solo ve los errores en el chat del juego: el código nuevo tiene que avisar ahí (con `pcall` donde pueda fallar).
- **Archivo nuevo en el `.toc` = reiniciar el juego** (con /reload no se carga). Evitar archivos nuevos si se puede; si se suma uno, avisarle.
- Revisar con `luac -l` que no queden lecturas globales de variables locales. Ojo con el tope de 200 locales por archivo (usar tablas o bloques `do ... end`).
- Hay simuladores en `herramientas/simulador` para probar fuera del juego y dibujar capturas.
- Regla del plan: sin depender de otros addons. Las librerías se pueden incluir dentro de `ForeverHUD\Libs` (decisión del 04/12).

## Referencias disponibles
- `libs-disponibles/LibItemSearch-1.0` (de Bagnon): búsqueda en bolsas. **Sin licencia declarada: solo referencia.**
- El usuario tiene instalados **Bagnon** (con Bagnon_Config, Bagnon_GuildBank, Bagnon_Tooltips, Bagnon_Forever) y **DataStore/DataStore_Inventory**. No están en el repo: si hacen falta como referencia, pedírselos y revisar la licencia antes de copiar nada.
- **La mejor referencia: `referencias/DragonUI/modules`** (MIT, solo código, sin arte). DragonUI ya resuelve casi todo esto en 3.3.5a:
  - `bagster/` (`bagster.lua`, `_frame`, `_search`, `_sets`, `_data`, `_classes`, `_system`, `_guild`): ventana unificada de bolsas y banco con búsqueda y conjuntos (filtros), derivada de **Combuctor** por KPack (Combuctor también es MIT, Tuller y Jaliborc; ver `THIRD_PARTY_NOTICES.md`, línea ~143).
  - `bagsort.lua`: orden de bolsas y banco por tipo, calidad, nivel y nombre (sin `SortBags`).
  - `bags_newitems.lua`, `bags_skin.lua`, `bags_usability.lua`: objetos nuevos, aspecto y objetos que no podés usar.
  - Se puede reusar código manteniendo el aviso de copyright (NeticSoul y DragonUI contributors; Combuctor: Jason Greer y João Cardoso). **El arte no:** sus texturas de bolsas vienen de DragonflightUI y pretty_actionbar.
- Módulos de ForeverHUD para reusar: `UI/Gear.lua` (nivel de objeto y GearScore por objeto), `ForeverHUD_BiS` (marcas BiS), `QoL/Vendor.lua` (basura y excepciones), `QoL/Gold.lua` (oro por personaje), `Screen.lua` (modo mover).

## Datos del cliente 3.3.5a a tener en cuenta
- Bolsas: 0 (mochila) y 1 a 4 (`NUM_BAG_SLOTS`); banco: -1 (`BANK_CONTAINER`, 28 casillas) y 5 a 11 (`NUM_BANKBAGSLOTS` = 7); llavero: -2 (`KEYRING_CONTAINER`).
- API: `GetContainerNumSlots`, `GetContainerItemInfo`, `GetContainerItemLink`, `GetContainerNumFreeSlots` (con familia de bolsa), `PickupContainerItem`, `UseContainerItem`, `GetItemInfo`.
- Eventos: `BAG_UPDATE`, `BAG_UPDATE_COOLDOWN`, `ITEM_LOCK_CHANGED`, `BANKFRAME_OPENED`/`BANKFRAME_CLOSED`, `PLAYERBANKSLOTS_CHANGED`, `PLAYERBANKBAGSLOTS_CHANGED`, `PLAYER_MONEY`.
- **No existe `SortBags`** (llegó en WoD): ordenar hay que hacerlo moviendo objetos con `PickupContainerItem`, de a poco, fuera de combate, esperando `ITEM_LOCK_CHANGED`/`BAG_UPDATE`.
- **Usar objetos desde una ventana propia:** los botones tienen que ser `ContainerFrameItemButtonTemplate` (seguros), con el padre con `SetID(bolsa)` y el botón con `SetID(casilla)`. No se pueden crear ni reacomodar en combate: crear de sobra antes o avisar.
- Las ventanas de Blizzard (`ContainerFrame1..13`, `BankFrame`) se pueden esconder y abrir la propia enganchando `ToggleBackpack`, `OpenAllBags`, `ToggleBag`, `OpenBackpack`, `CloseAllBags` y los eventos del banco.
- El banco solo se lee con el banquero abierto: para verlo lejos hay que guardar una copia en SavedVariables al abrirlo.
- 3.3.5a no colorea el borde de los objetos de las bolsas por calidad ni trae buscador: esos plus no los trae el juego.

## Qué proponerle (en maquetas, que elija)
Ideas a ofrecer, sin dar nada por decidido:
- Una sola ventana para la mochila y las 4 bolsas, y el banco con el mismo estilo (al abrir el banquero), con la barra de bolsas para cambiarlas.
- Buscador, orden y apilar, filtros por tipo (equipo, consumibles, materiales, misión, basura).
- Borde por calidad, nivel de objeto (y GearScore) sobre el equipo, marca BiS, objetos nuevos resaltados, basura atenuada (con las excepciones del Vendedor).
- Casillas libres, oro y llavero.
- Banco y bolsas de los demás personajes sin estar en el banco (copia guardada).

Primero preguntarle qué le molesta hoy de las bolsas y el banco de Blizzard y mostrar 2 o 3 maquetas grandes.
