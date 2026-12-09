# ForeverHUD

HUD de combate y suite de utilidades para **World of Warcraft WotLK 3.3.5a**, con estilo WoW: Forever (paneles oscuros con borde dorado).

**Versión actual:** 1.30.0, con HUD base (vida, recurso, swing timer), módulo de Pícaro (combos, auras, venenos, cooldowns), ventana de configuración, modo mover para todo lo de la pantalla (también los marcos de Blizzard, con grilla con imán y flechas), perfiles, botón del minimapa, barras de acción apiladas al medio, alertas en pantalla, barra de casteo del objetivo y del foco con aviso de Patada, medidor de amenaza arriba de la vida (con aviso antes de sacar aggro y top 5 del grupo con el % de cada uno y las mascotas) y medidor de daño propio por habilidad (pelea actual, anterior y total, con la mascota aparte y resumen al chat), y calidad de vida: reparar y vender basura solos, recordatorios antes de pelear (venenos, comida, frasco, buffs, durabilidad) y contador de oro y farmeo por sesión. Mapas de instancia de WotLK (16 mazmorras y 9 bandas) con pisos, tu posición y la del grupo; nuevo en 1.15.0: jefes, entrada, escaleras y trash peligroso en las 16 mazmorras, que se corrigen solos y con un editor; nuevo en 1.15.0: panel de jefes con tips de cada pelea y tips en pantalla al apuntar a un jefe. Nuevo en 1.16.0: nivel de objeto y GearScore en tu panel de personaje y al inspeccionar (con aviso de encantamientos, gemas y hebilla que faltan), y tooltips mejorados (nivel de objeto, GearScore de cada jugador, a quién apunta, color de clase y estilo dorado). Nuevo en 1.17.0: BiS en el tooltip (para qué spec y fase es BiS o alternativa cada objeto, y dónde cae) y lista BiS de tu spec con lo que tenés y lo que te falta; en 1.17.1, ventana rediseñada (ranuras a la izquierda y las 6 opciones de cada una con su origen a la derecha), fases T7 y T8 y origen de emblemas, conjuntos, reputación y JcJ; en 1.17.2, origen de todos los objetos (también profesiones, misiones y vendedores); en 1.18.0, reputaciones a subir para tu BiS (idea de Nemii). Nuevo en 1.19.0 (cierre de la etapa 8): spec de los demás en el tooltip, GearScore y spec compartidos entre jugadores con ForeverHUD, y marcos de jugador, objetivo y foco con estilo dorado (vida en números, colores de clase y tus auras resaltadas). En 1.19.1, tres estilos de marcos a elegir: compacto, retrato redondo o Blizzard con mejoras. Nuevo en 1.20.0 (etapa 8b, paso 8b.1): marcos de grupo y banda estilo Grid con el borde dorado (vida que falta, maná con números, aggro, rango, debuffs que podés limpiar, rol y marca de banda, tamaño propio para grupo, 10, 25 y 40). Nuevo en 1.21.0 (paso 8b.2): clic para curar (página Clics, con sugeridos por clase), curaciones entrantes (LibHealComm-4.0, incluida) y las auras de tu clase en cada integrante (Alma debilitada, Renovar, Señal de luz, Rejuvenecimiento...); en 1.21.1, flecha hacia cada integrante con los metros, como la de VuhDo; en 1.21.2, vida como actual / máxima (13000/15000); en 1.21.3, rango según un hechizo que elijas, hechizos por nombre en el clic para curar y nuevo diseño de la celda; en 1.21.5, opciones al estilo VuhDo (texto de aggro, colores de debuff, segundos sobre los íconos, nombre centrado y tamaño de letra) y clic inteligente (resucitar o limpiar); en 1.21.6, el clic inteligente es automático, el aggro se ve más y los debuffs se ven aunque tu clase no los limpie; en 1.21.7, resucitar con la Navaja del ejército gnómico o los Cables de arranque. Nuevo en 1.22.0 (paso 8b.3): cooldowns de la banda (Heroísmo, Renacer, Supresión de dolor, muros de los tanques...) con quién los tiene listos y cuánto le falta a cada uno. Nuevo en 1.23.0 (paso 8b.4, cierre de la etapa 8b): ventana de pelea (vida de los jefes, maná de los sanadores y amenaza del jefe). Nuevo en 1.24.0: la configuración ordenada en 7 secciones (General, HUD, Combate, Interfaz, Banda, Mapas y equipo, Utilidades) con buscador. Nuevo en 1.25.0 (etapa 8c): panel de líder con marcas de banda, chequeo de roles propio, pull timer, convertir a banda, dificultad, botín, tanque y asistente principal. Nuevo en 1.26.0 (etapa 9, paso 9.1): nameplates con el estilo dorado (vida en número y %, nivel, combos encima de tu objetivo, borde rojo o naranja según la amenaza, con modo tanque, y barra de casteo chica con el nombre del hechizo). Nuevo en 1.27.0 (cierre de la etapa 9): las ventanas de Blizzard con el estilo dorado (personaje, hechizos, talentos, glifos, profesiones, instructores, misiones, diálogos, social, buscador de grupo, JcJ, vendedor, correo, subasta, comercio, logros, inspeccionar, menú, opciones, atajos, macros y avisos), mapa del mundo con estilo, coordenadas, notas y un sistema de marcas listo para sumar misiones al estilo Questie, botones de acción con borde dorado, color por rango y recurso, atajos cortos y números de cooldown, minimapa cuadrado con zona, reloj y coordenadas, y chat con canales cortos, colores de clase, links para copiar y copia del chat. En 1.27.1, arreglos al probarla: borde dorado visible en los botones, franja de título en las ventanas, sin los retratos de las esquinas, buscador de mazmorras, JcJ y logros con el estilo completo, y el mapa chico sin el panel estirado. En 1.27.2, borde dorado labrado en las ventanas, botones y pestañas redondeados con relieve, ventanas un 10% más grandes (ajustable), íconos y talentos sin el velo oscuro, mapa grande más chico y centrado (ajustable), y los botones + y - del minimapa de vuelta. Nuevo en 1.28.0: talentos con los 3 árboles juntos en una ventana ancha (vista previa con clic izquierdo y derecho, Aplicar, Reiniciar y cambio de talentos principales o secundarios), panel de personaje con el modelo grande y una columna de estadísticas (nivel de objeto, GearScore, atributos y mejoras de cuerpo a cuerpo, distancia, hechizos y defensa), profesiones en una ventana ancha (lista larga a la izquierda y la receta a la derecha con el ícono de la profesión de fondo), títulos de ventana centrados en su franja y arreglado el error del mapa grande. En 1.28.1, arreglos al probarla: la X de cerrar dentro del borde en todas las ventanas, sin la línea que cruzaba los subtítulos, profesiones con la parte de arriba ordenada, columna del personaje que no pasa el alto de la ventana (las mejoras se ven de a una), talentos con márgenes, pestañas de principales y secundarios abajo y el botón Activar en el pie, y el mapa grande otra vez más chico y centrado con el título dentro del panel. En 1.28.2, el marco del jugador ya no muestra el brillo amarillo de descanso. En 1.28.3, glifos dentro de la ventana de talentos (3 sublimes y 3 menores, también al usar un glifo de la mochila; `/fhud glifos`), botones del pie de talentos sin pisarse, profesiones con "Todo" y la lista en su propia fila, y el mapa grande vuelve al tamaño de Blizzard (con la lista y las zonas de misión) y el título arriba de los menús. En 1.28.4, ventana de comercio en dos columnas (vos y el otro jugador, cada una con su nombre, su oro y sus objetos). En 1.28.5, ya no aparece en el chat "partyN no está en tu grupo" al estar en grupo. En 1.28.6, las habilidades de las barras ya no se ven oscuras. **Nuevo en 1.29.0 (etapa 9.R):** vuelve el aspecto de Blizzard en las ventanas, talentos, panel de personaje, mapa del mundo, chat, minimapa y botones; siguen los plus (números de cooldown, color por rango, atajos cortos, zoom con la rueda y coordenadas en el minimapa, canales cortos, links y copia del chat, coordenadas y notas en el mapa). El estilo dorado se puede volver a prender en cada página, y el rediseño sigue menú por menú (9.5a a 9.5j). **Nuevo en 1.30.0 (paso 9.5a):** panel de personaje de Blizzard con una columna a la derecha (con el marco de Blizzard) de nivel de objeto, GearScore, atributos y mejoras; cada objeto muestra su nivel abajo, su GearScore arriba y el borde del color de la calidad; y un botón BiS arriba del modelo.

## Instalación

1. En esta página: **Code > Download ZIP**.
2. Borrar las carpetas `ForeverHUD`, `ForeverHUD_Dungeons` y `ForeverHUD_BiS` viejas de `Interface\AddOns` (así no quedan archivos de versiones anteriores).
3. Descomprimir y copiar **las tres carpetas**, `ForeverHUD`, `ForeverHUD_Dungeons` y `ForeverHUD_BiS`, a `World of Warcraft\Interface\AddOns\`.
4. Tienen que quedar `Interface\AddOns\ForeverHUD\ForeverHUD.toc`, `Interface\AddOns\ForeverHUD_Dungeons\ForeverHUD_Dungeons.toc` y `Interface\AddOns\ForeverHUD_BiS\ForeverHUD_BiS.toc`.
5. **Cerrar el juego por completo** y volver a abrirlo (con `/reload` no alcanza para addons nuevos).

## Comandos

| Comando | Qué hace |
|---|---|
| `/fhud` | Abrir la configuración (también en Interfaz > AddOns) |
| `/fhud help` | Lista de comandos |
| `/fhud mover` / `lock` | Modo mover: todo lo de la pantalla (ForeverHUD y Blizzard), con grilla con imán y flechas |
| `/fhud scale 1.2` | Tamaño (0.5 a 2) |
| `/fhud fade on\|off` | Atenuar fuera de combate |
| `/fhud swing on\|off` | Swing timer |
| `/fhud cd on\|off` | Fila de cooldowns |
| `/fhud auras on\|off` | Barras de auras |
| `/fhud reset` | Configuración por defecto |
| `/fhud reset meter` | Reiniciar el medidor de daño |
| `/fhud probar` | Mostrar una alerta de prueba |
| `/fhud buffs` | Tus buffs actuales con su ID (para la lista de procs) |
| `/fhud casteo` | Casteo de prueba en la barra del objetivo |
| `/fhud amenaza` | Prueba del medidor de amenaza |
| `/fhud daño` | Mostrar u ocultar el medidor de daño (`/fhud daño chat`: resumen al grupo) |
| `/fhud vender` / `reparar` | Vender los grises o reparar (con un vendedor abierto) |
| `/fhud guardar` | Un gris que no se vende solo (Shift+clic en el objeto; otra vez lo quita) |
| `/fhud recordar` | Revisar qué te falta antes de pelear |
| `/fhud oro` | Mostrar u ocultar el contador de oro (`oro info`: resumen, `oro reset`: sesión nueva) |
| `/fhud mapa` | Mapa de instancia (`/fhud mapa ciudadela`: abrir otra por nombre). También Alt+clic en el botón del minimapa |
| `/fhud marcar` | Corregir marcas del mapa parado en el lugar (`/fhud marcar ayuda`) |
| `/fhud editor` | Arrastrar y borrar marcas en el mapa |
| `/fhud exportar` | Ver las marcas corregidas y aprendidas para copiarlas |
| `/fhud equipo` | Tu nivel de objeto, GearScore y lo que falta encantar o engarzar (o el de tu objetivo) |
| `/fhud bis` | Lista BiS de tu clase y spec por fase: lo que tenés, alternativas, gemas y encantamientos recomendados y dónde cae |
| `/fhud banda` | Marcos de grupo y banda (`on`/`off`; `/fhud banda prueba 25`: grilla de prueba de 5, 10, 25 o 40) |
| `/fhud cds` | Cooldowns de banda (`prueba`: datos de prueba; `reset`: borrar recargas) |
| `/fhud pelea` | Ventana de pelea: jefes, maná de los sanadores y amenaza (`prueba`: datos de prueba) |
| `/fhud lider` | Panel de grupo y banda (`prueba`: verlo sin grupo) |
| `/fhud pull [s]` | Pull timer en el chat (otra vez lo cancela) |
| `/fhud placas` | Estado de las nameplates (se muestran con V) |
| `/fhud skins` | Errores al cambiarle el aspecto a alguna ventana |
| `/fhud nota [texto]` | Nota en el mapa del mundo donde estás parado |
| `/fhud copiar` | Copiar el chat de la pestaña elegida |
| `/fhud roles [ver]` | Chequeo de roles (`ver`: lista para ponerlos a mano) |
| `/fhud mapinfo` | Qué mapas de instancia encontró en el cliente y cuántos pisos tiene cada uno |

## Plan

Ver [docs/plan.md](docs/plan.md).
