# ForeverHUD: plan completo (WotLK 3.3.5a)

Suite de utilidades en un solo addon, con estilo WoW: Forever (paneles oscuros con borde dorado). Cada módulo se puede activar y desactivar, y todos se configuran desde una sola ventana.

**Estado actual (v1.27.0):** HUD con vida, recurso y swing timer, módulo de Pícaro (combos, auras, venenos y cooldowns), ventana de configuración (`/fhud`), modo mover para todo lo de la pantalla (ForeverHUD y marcos de Blizzard) con grilla con imán, flechas y perfiles por personaje, botón del minimapa, barras de acción apiladas al medio, alertas en pantalla, barra de casteo del objetivo y del foco con aviso de Patada, medidor de amenaza arriba de la vida medidor de daño propio por habilidad y calidad de vida (reparar y vender basura, recordatorios antes de pelear y contador de oro), y los mapas de instancia de WotLK (motor en v1.9.0; marcas de las 16 mazmorras en v1.10.x y de las 9 bandas en v1.11.0). La v1.5.0 y la v1.9.0 ya se probaron en el juego y andan bien; faltan probar la v1.3.0, la v1.4.0, la v1.6.1, la v1.7.0, la v1.8.0 y la v1.15.0 (de la etapa 8, todo probado el 04/12: anda bien). Desde la v1.16.0 también hay nivel de objeto y GearScore en el panel de personaje, al inspeccionar y en los tooltips; desde la v1.17.0, BiS en el tooltip y lista BiS.

**Etapa 8 (completa):** marcos, tooltips, BiS y equipo. **v1.16.0 = paso 8.1 hecho** (nivel de objeto y GearScore en el panel de personaje y al inspeccionar, aviso de lo que falta encantar o engarzar, y tooltips mejorados); **probado en el juego el 04/12: anda todo**. **v1.17.0 = paso 8.2 hecho** (BiS en el tooltip, lista BiS y marcas en el panel de jefes, para las 10 clases). **v1.17.1:** la ventana se rediseñó por pedido del usuario (no decía de dónde salían las alternativas y faltaban T7 y T8); **el usuario la probó el 04/12: "está muy bueno"**. **v1.17.2:** origen de todos los objetos (los 228 que faltaban, consultados en Wowhead). **v1.18.0:** reputaciones para tu BiS (idea de Nemii, amigo del usuario); falta probarla. **v1.19.0 = pasos 8.3 y 8.4 hechos** (spec de los demás y GearScore compartido; marcos de jugador, objetivo y foco con estilo dorado): **con esto la etapa 8 queda completa**. **El usuario probó la v1.19.3 el 04/12: "anda todo perfecto"** (incluye las reputaciones de la v1.18.0, los marcos en estilo A con números de recurso, la spec y el GearScore compartido). **v1.19.1:** al usuario no le convenció el primer diseño de los marcos (captura del 04/12); ahora hay tres estilos a elegir; **probados en el juego el 04/12: el usuario prefiere el A (compacto), "se ve más ordenado en las bandas"**. **v1.19.2:** se oculta el texto de recurso de Blizzard que quedaba entre la vida y la energía. **v1.19.3:** números sobre la barra de recurso (pedido del usuario: ver cuánto maná o energía le queda a cada uno). Sigue la etapa 8b (HUD de banda), con el mismo estilo que el A.

**Etapa 8b (completa y probada):** **v1.20.0 = paso 8b.1 hecho** (marcos de grupo y banda: grilla por grupo, vida que falta, maná con números, aggro, rango, debuffs que podés limpiar, rol, marca de banda, tamaños por modo y vista previa); **probado en el juego el 05/12 (v1.20.1): anda bien**. **v1.21.0 = paso 8b.2 hecho** (clic para curar, curaciones entrantes con LibHealComm y auras de tu clase en cada integrante); el usuario probó la vista previa de 10 el 05/12: anda. **v1.21.1:** flecha hacia cada integrante con los metros (pedido del usuario, con captura de otro addon); falta probarla. **v1.21.2:** vida como actual / máxima (13000/15000), pedido del usuario. **v1.21.3:** cambios pedidos al probar (diseño de la celda, rango por hechizo, hechizos por nombre); **el usuario la probó el 05/12: anda bien**. **v1.21.4:** arreglo del aviso de "no encontré el hechizo". **v1.21.5:** opciones al estilo VuhDo, clic inteligente y arreglo del tamaño. **v1.21.6:** clic inteligente automático, aggro más visible y debuffs para todas las clases. **v1.21.7:** resucitar con la Navaja del ejército gnómico (pedido del usuario, pícaro ingeniero); **probado el 05/12: anda todo**. **v1.22.0 = paso 8b.3 hecho** (cooldowns de banda). **v1.23.0 = paso 8b.4 hecho** (chequeo antes del pull y ventana de pelea): **con esto la etapa 8b queda completa**; el usuario pidió probar 8b.3 y 8b.4 juntos. **v1.23.1:** se saca todo lo del ready check (pedido del usuario). **v1.23.2:** se saca por completo el chequeo antes del pull; queda solo la ventana de pelea (pedido del usuario, 07/12). **El usuario probó la v1.23.2 el 07/12: "está todo probado"** (cooldowns de banda y ventana de pelea). **v1.24.0:** configuración ordenada en secciones con buscador (pedido del usuario); **probada el 07/12: "está perfecto"**. **v1.25.0 = etapa 8c hecha** (panel de líder); **probada el 07/12: anda todo bien**. Sigue la etapa 9. Ver 5c.

**Etapa 9 (rehecha por menú, v1.29.0):** el 09/12 el usuario probó la v1.28.6 y no le gustó el rediseño completo: "quiero dejar el diseño antiguo con algunos plus, es preferible a un diseño full minimalista; separemos el desarrollo en etapas, así para cada menú del juego". Se queda el código de la v1.28.6 (no se vuelve atrás en git). **v1.29.0 = paso 9.R hecho:** aspecto de Blizzard por defecto (se apagan una sola vez, con `look9r` en la base: ventanas, talentos propios, panel de personaje propio, mapa con estilo, estilo del chat, del minimapa y de los botones; también vuelven las flechas del chat). Los plus quedan prendidos y separados del estilo con una opción nueva `style` en botones, minimapa y chat. Los nameplates (9.1) quedan como estaban. Falta probar. Sigue el 9.5a. Ver 5d.

**Etapa 9 (versión anterior, reemplazada por la de arriba):** pasos en 5d. **v1.26.0 = paso 9.1 hecho** (nameplates). **v1.27.0 = pasos 9.2 a 9.6 hechos** (botones, minimapa, chat, ventanas de Blizzard y mapa del mundo), pedido del usuario el 07/12: "completá la etapa, después corregimos; cambiá TODO el HUD (profesiones, talentos, glifos, mapa preparado para algo tipo Questie, panel de personaje), basándote en DragonUI". Falta probar todo junto. **v1.27.1:** cambios pedidos al ver las capturas del 07/12 ("todavía se puede mejorar mucho"): el borde de los botones quedaba tapado (ahora va encima del ícono), franja de título dorada en todas las ventanas, se ocultan los retratos e íconos grandes de las esquinas (libro, ojo del buscador), buscador sin el arte de piedra, recuadros de arena en JcJ, logros con encabezado, categorías y filas sin pergamino, y en el mapa chico el panel ya no se estira hacia arriba y las coordenadas van dentro del mapa. **v1.27.2:** segunda ronda de capturas del 07/12 ("se ve demasiado minimalista, los botones muy rectangulares, los talentos apagados, el menú de personaje muy compacto, el mapa chico descentrado, el buscador mal, cosas de JcJ que se salen, faltan + y - en el minimapa y se pisa con el calendario; el mapa grande me gusta, quizá un poco más chico"): borde de ventana dorado labrado (`UI-DialogBox-Gold-Border`, o fino a elección), botones y pestañas con esquinas redondeadas y degradé de bronce, íconos con el borde encima (el fondo quedaba arriba cuando el marco estaba en el nivel 0: eso apagaba los talentos), ventanas al 110% (ajustable), el panel crece para abarcar los botones de abajo, el mapa chico se anclaba con coordenadas de pantalla (por eso se corría), mapa grande al 90% centrado, recuadros de arena sin el estandarte, fondo para el modelo de monturas y mascotas, y en el minimapa + y - abajo a la derecha con el calendario arriba a la derecha. **v1.28.0:** talentos con los 3 árboles juntos, panel de personaje con columna de estadísticas, profesiones anchas, títulos centrados y arreglo del mapa grande (ver "Cómo quedó la v1.28.0").

**Etapa 7 (completa, v1.9.0 a v1.15.0):** **v1.9.0 = paso 7.1 hecho** (motor del mapa: ventana, pisos, tu posición y la del grupo, desplegable, guía, `/fhud mapinfo`); **probado en el juego el 04/12: anda todo** (se abre solo, sigue el piso, flecha bien ubicada y girando bien, `/fhud mapinfo`). **v1.10.1 = paso 7.2 hecho para las 16 mazmorras** (marcas, aprendizaje solo y editor); falta probarlo. **v1.11.0 = marcas de las 9 bandas** (adelanta las ubicaciones del 7.6). **v1.12.0 = paso 7.3 hecho** (panel de jefes con tips y tips al apuntar); falta probarlo. **v1.13.0:** botín para tu clase en el panel y marcas en el mapa del mundo (paso 7.4). **v1.14.x:** rediseño. **v1.15.0:** casteos peligrosos; con esto la etapa 7 queda completa (falta probar la v1.15.0).

---

## Reglas de diseño

- **Sin dependencias:** ForeverHUD no necesita ni se conecta con otros addons (tampoco con DBM). Todo lo que hace sale de sus propios archivos y de la API del juego.
- **No rompe nada del juego.** No oculta frames de Blizzard salvo que el usuario lo pida, y no captura clics.
- **Solo informa, no juega por vos.** La API de 3.3.5a no permite que un addon lance hechizos solo: puede avisar, pero el botón lo apretás vos.
- **Modular:** cada función es un archivo propio que se puede apagar. Los datos pesados (mazmorras) van en un addon aparte que se carga solo cuando hace falta (LoadOnDemand), para no consumir memoria fuera de las instancias.
- **Funciona en cualquier idioma del cliente:** los nombres de hechizos se leen del juego por ID.
- **Un módulo por chat:** se construye, se prueba en el juego y recién después se pasa al siguiente.

## Estructura de carpetas

```
Interface\AddOns\
  ForeverHUD\                 núcleo y módulos de combate
    Core.lua                  estilo, base de datos, eventos, comandos
    Config.lua                ventana de opciones y modo mover
    HUD\                      un archivo por clase
      Rogue.lua (hecho)  Warrior.lua  Druid.lua  ...
    Combat\
      Meter.lua (hecho)       medidor de daño
      Threat.lua (hecho)      amenaza
      CastBar.lua (hecho)     casteo del objetivo y del foco
      Alerts.lua (hecho)      alertas en pantalla
    UI\
      Minimap.lua  ActionBars.lua  Screen.lua  (hechos)
      UnitFrames.lua (hecho)  RaidFrames.lua (hecho, 8b.1)  Nameplates.lua (hecho, 9.1)  Skins.lua  Bags.lua
    QoL\
      Vendor.lua (hecho)      reparar y vender basura
      Reminders.lua (hecho)   recordatorios antes de pelear
      Gold.lua (hecho)        contador de oro y farmeo
    UI\Gear.lua (hecho)       nivel de objeto, GearScore, panel de personaje e inspeccionar (8.1)
    UI\Tooltips.lua (hecho)   tooltips mejorados (8.1)
    UI\BiS.lua (hecho)        cargador de ForeverHUD_BiS, página BiS y /fhud bis (8.2)
    UI\Dungeons.lua (hecho)   cargador de los mapas, página Mapas, /fhud mapa y mapinfo
    Bindings.xml (hecho)      tecla para el mapa de instancia
  ForeverHUD_BiS\             listas BiS (LoadOnDemand: se carga al mirar un objeto o con /fhud bis) (8.2)
    BiS.lua (hecho)           tooltip, ventana de lista BiS y marca para el panel de jefes
    Data\Lists.lua, Sources.lua, Faction.lua (hechos)  generados con herramientas\bisgen.py
  ForeverHUD_Dungeons\        mapas de instancia (LoadOnDemand: se carga al entrar o al abrir el mapa)
    Map.lua (hecho)           ventana propia: texturas, pisos, posición propia y del grupo
    Marks.lua (hecho)         marcas, jefes muertos, aprendizaje solo y editor (7.2)
    Panel.lua (hecho)         panel de jefes con tips y tips al apuntar (7.3)
    Data\Instances.lua (hecho) las 25 instancias: área, archivo de mapa, pisos, Wowhead
    Data\Dungeons.lua (hecho)  jefes, entrada y trash de las 16 mazmorras (7.2)
    Data\Raids.lua (hecho)     jefes, entrada, portales y trash de las 9 bandas (v1.11.0)
    WorldMap.lua (hecho)      marcas y botón al panel sobre el mapa del mundo (7.4)
    Data\Loot.lua (hecho)      botín de cada jefe (7.3)
    Data\Tips.lua (hecho)      tips de los 124 jefes (7.3)
```

---

## 1. Núcleo y configuración

- Ventana `/fhud config`, también accesible desde Interfaz > AddOns, con casillas, deslizadores y colores por módulo.
- **Modo mover:** desbloquea todos los elementos a la vez para acomodarlos arrastrando, con una guía en pantalla.
- **Mover todo lo de la pantalla** (**hecho, v1.4.0**; no solo lo de ForeverHUD): con el modo mover activo, cada elemento muestra un recuadro con su nombre y se puede arrastrar.
  - **Qué se puede mover:** barras de acción (cada una por separado), barra de mascota y de posturas, minimapa, marcos de jugador, objetivo, foco y grupo, barra de casteo propia, buffs y debuffs, seguimiento de misiones, chat, menú y bolsas, barra de experiencia y reputación, durabilidad, asiento de vehículo, tiradas de botín y ventanas de avisos.
  - **Por cada elemento:** escala propia, transparencia, ocultar y volver a su lugar original.
  - **Ayudas:** grilla con imán para alinear, flechas del teclado para moverlo de a un píxel y botón "Restablecer todo".
  - Las posiciones se guardan en el perfil del personaje y se pueden copiar a otro.
  - Las posiciones se reaplican cuando Blizzard intenta reacomodar sus marcos (por ejemplo, al aparecer la barra de vehículo o la de experiencia), para que no vuelvan solos a su lugar.
  - Limitación del 3.3.5a: los marcos protegidos (barras de acción, marcos de unidad, grupo) no se pueden mover durante el combate. Si se activa el modo mover en combate, esos quedan bloqueados (en rojo) hasta salir de combate.
  - Cómo quedó (v1.4.0): recuadros verdes para ForeverHUD y azules para Blizzard. Un clic elige el elemento (flechas de a 1 px, Shift de a 10) y la ventana del modo mover muestra su escala, transparencia, ocultar y "Original". Página **Pantalla** en la configuración, con copia de solo las posiciones desde otro personaje. Con las barras apiladas activas, la principal y las inferiores se mueven juntas; lo que se mueva a mano (mascota, posturas, tótems, casteo) deja de acomodarse solo.
- **Perfiles:** la configuración se guarda por personaje, con opción de copiarla de otro personaje.
- Escala general, transparencia, atenuado fuera de combate y sonidos.
- **Botón en el minimapa** con el ícono de ForeverHUD y borde dorado:
  - Clic izquierdo: abre la ventana de configuración.
  - Clic derecho: activa o desactiva el modo mover.
  - Shift+clic: muestra u oculta el medidor de daño (v1.7.0).
  - Ctrl+clic: muestra u oculta el contador de oro (v1.8.0).
  - Alt+clic: abre o cierra el mapa de instancia (v1.9.0).
  - Se arrastra alrededor del minimapa, muestra un tooltip con los atajos y se puede ocultar desde la configuración.

## 2. HUD por clase

Todas las clases comparten la base (vida, recurso y swing timer). Cada una suma su módulo:

| Clase | Recurso / extra | Auras con tiempo | Cooldowns clave |
|---|---|---|---|
| **Pícaro** | Combos, venenos | Hacer picadillo, Ruptura, Garrote, Envenenar, Ansia de sangre | Patada, Esfumarse, Evasión, Capa |
| Guerrero | Ira | Grito de batalla, Desgarrar, Golpe atronador | Represalia, Muro de escudo, Carga |
| Paladín | Maná | Sello activo, Juicio, Consagración | Escudo divino, Mano de protección |
| Cazador | Maná, mascota (vida y felicidad) | Picadura de serpiente, Marca del cazador | Disparo arcano, Fingir muerte, Desvanecerse |
| Sacerdote | Maná | PW: Escudo, Palabra de las sombras: dolor, Toque vampírico | Disipar, Grito psíquico |
| Chamán | Maná, tótems activos y su duración | Escudo de agua/relámpago, Choque de llamas | Golpe de tormenta, Ansia de sangre |
| Mago | Maná | Proc de Bola de fuego/Explosión arcana, stacks | Bloque de hielo, Contrahechizo, Traslación |
| Brujo | Maná, fragmentos de alma | Corrupción, Agonía, Inmolar | Espiral de muerte, Miedo |
| Druida | Cambia con la forma: energía + combos (gato), ira (oso), maná | Rajar, Destrozar, Rejuvenecimiento | Rugido, Innervación |
| Caballero de la Muerte | Runas (6, con recarga) y poder rúnico | Fiebre de escarcha, Plaga de sangre | Helada mental, Escudo antimagia |

### 2b. Rastreador de auras (estilo WeakAuras liviano)

Un motor común para todas las clases, que muestra buffs y debuffs con su tiempo restante donde haga falta.

- **Qué puede seguir:** cualquier buff o debuff, por ID de hechizo, en vos, objetivo, foco, mouseover y miembros del grupo.
- **Filtro "solo míos":** muestra únicamente lo que lanzaste vos (por ejemplo, tu Alma debilitada y no la de otro sacerdote).
- **Formas de mostrarlo:** ícono con contador, barra con tiempo, brillo del ícono o borde, y texto de stacks o cargas.
- **Avisos:** cuando falta un aura ("¡Sin Escudo de agua!"), cuando está por vencer (menos de X segundos) o cuando entra un proc.
- **En el grupo:** íconos chicos sobre los marcos de grupo de Blizzard (y sobre los marcos propios cuando estén), para ver de un vistazo a quién no le podés volver a tirar algo.
- **Lista editable** desde la configuración: agregar o quitar auras sin tocar código. Cada clase trae su lista por defecto (abajo).

**Ejemplo pedido:** el sacerdote ve, en el objetivo y en cada miembro del grupo, el ícono de **Alma debilitada** con los segundos que le quedan (15 s), para saber cuándo puede volver a tirarle Palabra de poder: Escudo.

#### Qué vigila cada clase por defecto (idea original; lo que quedó en cada una está en los pasos de la etapa 11 y en `HUD/Clases.lua`)

| Clase | En el objetivo / grupo | En vos (procs y buffs) | Generales |
|---|---|---|---|
| **Sacerdote** | Alma debilitada, Renovar, Rezo de alivio (quién lo tiene y cargas), Gracia (stacks), Palabra de las sombras: dolor, Toque vampírico, Plaga devoradora | Tiempo prestado, Oleada de luz, Serendipia, Tejido de las sombras (stacks), Fuego interno (cargas) | Maldoliente/Sombra CD |
| **Paladín** | Señal de luz (en quién y cuánto queda), Juicio activo, **Abstención** (no se puede volver a tirar burbuja/Imposición de manos/Mano de protección) | Arte de la guerra, Infusión de luz, Escudo sagrado (cargas), Sello activo | Ira vengativa, Escudo divino |
| **Guerrero** | Desgarrar, Hender armadura (5 stacks), Grito desmoralizador, Atronador | Gusto por la sangre, Muerte súbita, Oleada de sangre, Espada y escudo, Enfurecer | Represalia, Muro de escudo |
| **Cazador** | Picadura de serpiente, Marca del cazador, Disparo explosivo, Redirección (a quién) | Cerrar y cargar, Disparo firme mejorado, Ira bestial | Vida y felicidad de la mascota |
| **Chamán** | Escudo de tierra (cargas), Mareas vivas en el grupo, Choque de llamas | Arma vorágine (5 stacks), Ondas de marea, Escudo de agua/relámpago | Duración de cada tótem, **Agotamiento/Saciado** tras Ansia de sangre/Heroísmo |
| **Mago** | Bomba viviente, Abrasar mejorado (stacks) | Racha caliente, Andanada de proyectiles, Cerebro congelado, Dedos de escarcha, Explosión arcana (stacks) | **Hipotermia** (bloqueo de Bloque de hielo) |
| **Brujo** | Corrupción, Agonía/Perdición, Inmolar, Aflicción inestable, Embrujo, Maldición de los elementos | Diezmar, Núcleo fundido (stacks), Contragolpe, Erradicación | Fragmentos de alma |
| **Druida** | Rajar, Destrozar, Mutilar, Fuego feérico, Fuego lunar, Enjambre de insectos; en el grupo: Rejuvenecimiento, Recrecimiento, Flor de vida (stacks) | Rugido salvaje, Eclipse solar/lunar (y su recarga interna), Claridad | Combos en forma de gato |
| **Caballero de la Muerte** | Fiebre de escarcha, Plaga de sangre (con tiempo para no dejarlas caer) | Máquina de matar, Escarcha (Rime), Fatalidad súbita, Escudo de hueso (cargas), Desolación | Runas y su recarga |
| **Pícaro** (hecho) | Ruptura, Garrote, Exponer armadura, Veneno mortal (stacks) | Hacer picadillo, Envenenar, Ansia de sangre | Venenos en las armas |

Los nombres se leen del cliente por ID de hechizo, así que funcionan en cualquier idioma. Las listas se pueden ampliar en cualquier momento.

### Etapa 11, paso 1: motor común y Chamán (v1.45.0, 11/12/2026)

**Qué pidió el usuario:** vio las maquetas A (barras), B (íconos) y C (mixto por zonas) y dijo que su HUD actual "no le disgusta" pero que tiene que ser "extremadamente personalizable para que cada uno lo acomode como quiera"; de ahí salió el modelo de **grupos**. Después: "seguimos con el chamán, una lista con lo que tiene que estar sí o sí en pantalla para la gente pro, agregalo y que sea personalizable", y "una buena base para todas las clases y después una para cada clase por apartado".

**Cómo quedó:**
- `HUD\Auras.lua` (archivo nuevo, feature `auras`): motor para todas las clases. Cada aura (ID o nombre; en vos, objetivo, foco o grupo; buff o debuff; solo las tuyas con el filtro `PLAYER`) va en un **grupo**. Cada grupo tiene forma (barras, íconos con contador y espiral, texto grande o contador tipo combos), lugar (debajo del HUD encadenado bajo el swing, arriba encadenado sobre los combos, a la izquierda o derecha del HUD, al lado del `TargetFrame` o suelto con mover propio `aura_<grupo>`), crecimiento, orden (lista o vencimiento), cuándo se ve (siempre, en combate, en combate o con enemigo), tamaños, letra, nombre, tiempo, stacks, ícono, brillo (`UI-ActionButton-Border` en ADD) y aviso de vencimiento (borde rojo y parpadeo). Grupos que trae: `counter`, `procs`, `under`, `totems`, `buffs`, `purge`; el usuario crea los suyos (`g1`, `g2`...). Guardado en `H.db.aura` (`over` = cambios a la lista de la clase por clave, `custom` = auras propias, `groups`, `order`).
- Avisos: texto arriba del HUD (falta en combate y encantamiento de arma) y alertas nuevas en `Combat\Alerts.lua` (`aproc`, `amissing`, `aexpire`) con su sonido y color.
- Fila de cooldowns: pasó de `Rogue.lua` al motor con las mismas claves (`cds`, `cdSize`, `cdOneRow`, `cdDetached`, `cdHidden`, mover `cd`), ahora por clase y rama, con brillo condicional (Ráfaga de lava con tu Choque de llamas) y contador de objeto (Ankh).
- Rama de talentos: la de más puntos (`GetTalentTabInfo`), se actualiza con `PLAYER_TALENT_UPDATE` y `ACTIVE_TALENT_GROUP_CHANGED`.
- Tótems: `GetTotemInfo(1..4)` con tiempo; "lejos" si el buff que da el tótem (aprendido al verlo, por nombre parecido) ya no está en vos. Blizzard ya muestra los tótems puestos, pero sin números ni alcance.
- Purgar: buffs `Magic` del objetivo enemigo (Blizzard solo marca los robables para el mago).
- `HUD\Clases.lua` (archivo nuevo): apartado de cada clase. **Pícaro:** sus 7 auras y 16 cooldowns de antes. **Chamán:** ver la lista en `ForeverHUD\LEEME.txt` ("RASTREADOR DE AURAS").
- `HUD\Rogue.lua` queda con combos y venenos; lo que el usuario había ocultado o recoloreado en las barras del Pícaro se pasa solo a la lista nueva (`MigrateRogue`).
- Configuración: HUD > Rastreador de auras (lista paginada, agregar, quitar/poner, editar), HUD > Grupos de auras y HUD > Cooldowns.
- Simulador: `herramientas/simulador/auras.py`.
- **Pendiente:** que el usuario lo pruebe; apartado de las otras 8 clases (tabla de arriba); pasar la lista de "HUD > Procs" de Alertas al rastreador; exportar e importar armados (perfiles en texto); usar la lista del rastreador en los marcos de banda (`CLASS_AURAS`).

### Etapa 11, paso 2: configurar desde el modo mover (v1.46.0, 12/12/2026)

**Qué pidió el usuario:** "¿podés hacer que todo sea personalizable desde este modo además del menú?" (con una captura del modo mover). De las maquetas eligió la mezcla: **B** (ventanita al lado del elemento) con el **clic derecho de C** (menú como los de Blizzard).

**Cómo quedó:**
- `UI/Screen.lua` (bloque nuevo al final): ventanita (`H:ShowQuick`) que sale al lado del recuadro elegido (a la derecha si entra, si no a la izquierda; apoyada abajo si no entra hacia abajo) con filas de tres tipos: ciclo (`<` valor `>`), deslizador (se aplica como mucho cada 0,15 s) y casilla; abajo "Más opciones..." (abre su página) y "Original". El clic derecho (`H:OpenMoveMenu`) arma un menú con `EasyMenu`: los ciclos y deslizadores como submenús (5 valores del rango más el actual), las casillas tildables, "Volver a su lugar", "Todas las opciones..." y "Cerrar". En los marcos de Blizzard: escala, transparencia y ocultar (salieron de la ventana del modo mover, que quedó más chica).
- Opciones de cada elemento: `H.MOVER_EXTRAS[clave] = { quick, page, selectable, detach, beforePage }` (HUD, amenaza y su lista, casteos, medidor, alertas, cooldowns de banda, pelea, barras de acción, marcos de banda, panel de líder, recordatorios, oro); los grupos de auras y los cooldowns traen las suyas desde `HUD/Auras.lua` (`A:QuickItems`). `H:RegisterMover` acepta esas mismas claves en `opts`.
- Lo pegado al HUD (grupos de auras, cooldowns, amenaza) es elegible (`H:MoverSelectable`); si se arrastra más de 8 px se separa donde está (`detach`) y se guarda su posición. En el modo mover, los grupos de auras vacíos que tu clase usa muestran su lugar para poder elegirlos.
- Simulador: `auras.py` prueba elegir, cambiar la forma desde la ventanita, arrastrar un grupo pegado, el menú de los cooldowns y "Todas las opciones...".

### Etapa 11: orden de lo que sigue (decidido el 12/12/2026)

El usuario preguntó "¿qué le falta?" y pidió ordenarlo y empezar. Orden acordado:
1. **Vista previa de auras** (v1.47.0, hecho).
2. **Armado por spec** (v1.48.0, hecho): ubicaciones y grupos propios para cada juego de talentos, que cambian solos.
3. **Una sola lista** (v1.49.0, hecho): la página Procs de Alertas y los marcos de banda leen del rastreador.
4. **Condiciones por aura** (v1.50.0, hecho): stacks mínimos o máximos, tiempo restante, cooldown "solo cuando está listo".
5. Las otras 8 clases, una por versión, en este orden: Sacerdote (v1.51.0, hecho), Paladín (v1.52.0, hecho), Druida (v1.53.0, hecho), Guerrero (v1.54.0, hecho), Caballero de la Muerte (v1.55.0, hecho), Cazador (v1.56.0, hecho), Mago (v1.57.0, hecho), Brujo (v1.58.0, hecho). **Las 10 clases listas.**
6. **Debuffs de banda en el jefe** (v1.59.0, hecho; maqueta A con modos).
7. **Cooldowns internos de abalorios y encantamientos** (v1.60.0, hecho; maqueta C, barras debajo del HUD).
8. **Exportar e importar el armado como texto** (v1.62.0, hecho). **Orden terminado.**
Pendiente de confirmar en el juego: el aviso de "lejos" de los tótems.

### Etapa 11, paso 3: vista previa (v1.47.0, 12/12/2026)

- `HUD/Auras.lua`: `A:PreviewOn()` (modo mover con `previewMove`, páginas de auras abiertas con `previewCfg`, o forzada con `A:SetPreview`) y `A:AddPreview()`: cada aura de tu lista que no está activa entra con datos de ejemplo (tiempos distintos que vuelven a empezar, stacks y el contador a medio llenar); tótems y purgar de ejemplo para el chamán; un ícono de ejemplo en los grupos propios sueltos sin auras. Los ítems de ejemplo no disparan alertas de vencimiento.
- `Core.lua`: casilla "Vista previa de auras" en la ventana del modo mover.
- Grupos de auras: casilla "Vista previa al editar"; las dos páginas de auras prenden la vista previa al abrirse y la apagan al cerrarse (`HookScript("OnHide")`).

### Etapa 11, paso 4: armado por talentos (v1.48.0, 12/12/2026)

- `HUD/Auras.lua`: `H.db.specLayouts` (`enabled`, `auras`, `cds`, `pos`, `current`, `saved[1|2]`). Va por **juego de talentos** (`GetActiveTalentGroup`, principales o secundarios), que es lo que cambia el doble talento. Con `ACTIVE_TALENT_GROUP_CHANGED` (y al entrar al mundo, por si cambió en otro lado) guarda el armado del juego anterior (`A:Snapshot`) y carga el del nuevo (`A:Restore`) antes de `H:ApplyAll()`; si el nuevo nunca tuvo armado, se queda con el actual. Qué entra: lista y grupos de auras (`groups`, `order`, `over`, `custom`, `nextId` y las posiciones `aura_*`), la fila de cooldowns (`cds`, `cdSize`, `cdOneRow`, `cdDetached`, `cdHidden`, posición `cd`) y, opcional, todas las posiciones (`H.db.pos` y `H.db.blizz`).
- Página nueva HUD > Armado por talentos (clave `auraspec`): activar, qué cambia, estado, "Copiar este armado a los otros talentos" y "Borrar el armado de los otros talentos".

### Etapa 11, paso 5: una sola lista (v1.49.0, 12/12/2026)

- Procs: `A:MigrateAlertsList()` pasa `H.db.alerts.list` al rastreador una sola vez (`proc` → grupo `procs` con `warnProc`; `missing` → grupo `buffs` con `warnMissing`), deja una copia en `alerts.listOld` y vacía la lista vieja (así no hay avisos dobles). La página Procs quedó con un botón al rastreador y los "Vistos en esta sesión" (`F.recent`), que se agregan al rastreador (`A:AddCustom(texto, "player", { group = "procs", warnProc = true })`); `InList` mira el rastreador (`A:HasEntry`).
- Marcos de banda: `ClassAuraDefs()` en `UI/RaidFrames.lua` usa `A:BandDefs()` (auras activas de tu lista con `band`; `any` = no es "solo las mías"); `CLASS_AURAS` queda solo de respaldo. Los nombres se recalculan cuando cambia la lista (`bandVersion`).
- `HUD/Clases.lua`: campo `band` y grupo especial `none` ("Solo en los marcos de banda": el HUD no la busca ni la muestra). Sacerdote, Paladín y Druida traen por ahora solo sus auras de banda (las mismas de antes); Chamán suma `band` a Escudo de tierra y Mareas vivas.
- Página del rastreador: casilla "En los marcos de banda" y el grupo "Solo en los marcos de banda".

### Etapa 11, paso 6: condiciones por aura (v1.50.0, 12/12/2026)

- Campos nuevos en cada aura: `show` (`present`, `missing` = en gris cuando falta, `always`), `minStacks`, `maxStacks`, `below` (solo con menos de X s; el motor vuelve a armar los grupos cada 0,5 s si hay alguna) y `type = "cd"` con `cdShow` (`ready` con brillo, `cd` mientras se recarga, `always`). Todo se decide en `A:ItemFor(e, now)`; las de tipo cooldown no se buscan como aura y se rearman con `SPELL_UPDATE_COOLDOWN`.
- Lo que falta se ve con el ícono gris y transparente (en barras, barra vacía y "(falta)"); el cooldown en recarga, gris con su tiempo.
- Configuración: página HUD > Condiciones de auras (clave `auracond`) y botón "Condiciones..." en el editor; en "Agregar", la opción "Cooldown (hechizo)".

### Etapa 11, paso 7: Sacerdote (v1.51.0, 12/12/2026)

- `HUD/Clases.lua`, `D.PRIEST`: Disciplina (Escudo `17t` y Gracia en el objetivo, Tiempo prestado, Oleada de luz), Sagrado (Renovar `139t` en el objetivo, Serendipia, Concentración sagrada), Sombras (sus tres DoTs solo propios, Tejido de las sombras en el contador, Forma de las Sombras con `show = "missing"` y aviso, Dispersión) y en todas Fuego interno con aviso y Rezo de alivio en el grupo (quién y cargas, también en los marcos). Siguen las auras de banda de antes (Alma debilitada de cualquiera, Escudo, Renovar). 17 cooldowns por rama.
- Simulador: Disciplina y Sombras en `auras.py` (el Dolor de otro sacerdote no aparece).

### Etapa 11, paso 8: Paladín (v1.52.0, 12/12/2026)

- `HUD/Clases.lua`, `D.PALADIN`: Sagrado (Señal de la Luz en el grupo con aviso si falta y en los marcos, Infusión de Luz, Iluminación divina, Favor divino), Protección (Escudo Sagrado con aviso, Furia recta con `show = "missing"`, Protección divina), Reprensión (El arte de la guerra con aviso; Exorcismo brilla con `glow = { id = 59578, unit = "player" }`) y en todas Escudo sacro en el grupo, juicios en el objetivo (de cualquiera), Abstención en vos (`25771p`) y en los marcos, Súplica divina y Cólera vengativa. 23 cooldowns por rama.
- No se agregó el sello activo: son seis buffs distintos y el motor avisa de a una aura; queda para los recordatorios.

### Etapa 11, paso 9: Druida (v1.53.0, 12/12/2026)

- Motor: tipo nuevo `type = "combo"` (puntos de combo sobre el objetivo, `GetComboPoints("player", "target")`); se ve en forma felina (`GetShapeshiftFormID() == 1`) o con combos, se rearma con `UNIT_COMBO_POINTS` y `UPDATE_SHAPESHIFT_FORM`, y avisa al llegar a 5 si tiene `warnFull`. Sirve para cualquier clase (el Pícaro sigue con los combos de su módulo).
- `HUD/Clases.lua`, `D.DRUID`: Equilibrio (Fuego lunar e Enjambre propios, Fuego feérico, Eclipses con aviso, Forma de lechúcico lunar si falta), Combate feral (combos, Rugido salvaje, Destripar y Arañazo propios, Destrozar felino/oso y Fuego feérico feral de cualquiera, Lacerar, Furia del tigre, Rabiar, Instintos), Restauración (Flor de vida, Rejuvenecimiento y Recrecimiento en el objetivo, Árbol de vida si falta) y en todas Claridad, Estimular, Piel de corteza y las cuatro auras de banda de antes. 16 cooldowns.
- No se agregó el maná en forma de oso o gato ni la recarga interna del Eclipse.

### Etapa 11, paso 10: Guerrero (v1.54.0, 12/12/2026)

- `HUD/Clases.lua`, `D.WARRIOR`: Armas (Desgarrar propio, Golpe mortal, Gusto por la sangre y Muerte súbita con aviso; Abrumar brilla con Gusto por la sangre), Furia (Oleada de sangre con aviso, Deseo de muerte), Protección (Espada y escudo con aviso y Embate con escudo que brilla; Atronar y Grito desmoralizador de cualquiera con aviso si faltan en el enemigo; Bloquear con escudo, Muro de escudo, Último recurso) y en todas Hender armadura (stacks, de cualquiera), los dos gritos, Ira rabiosa e Imprudencia. 27 cooldowns.

### Etapa 11, paso 11: Caballero de la Muerte (v1.55.0, 12/12/2026)

- `HUD/Clases.lua`, `D.DEATHKNIGHT`: Fiebre de Escarcha y Peste de sangre propias con aviso si faltan; Sangre (Sangre vampírica), Escarcha (Máquina de matar y Niebla helada con aviso; Golpe de Escarcha y Explosión aullante brillan con ellas; Armadura inquebrantable), Profano (Plaga de ébano, Escudo de hueso, Desolación) y en todas Cuerno del invierno, Caparazón antimagia y Entereza ligada al hielo. 23 cooldowns. Las runas no: ya las trae el juego (`RuneFrame`).

### Etapa 11, paso 12: Cazador (v1.56.0, 12/12/2026)

- Motor: unidad nueva `pet` (auras en tu mascota; `UNIT_AURA` de `pet`, `UNIT_PET`) y aviso de mascota en `A:UpdateWarn` para las clases con `pet = true`: "¡Sin mascota!" en combate, "¡Mascota muerta!" o "¡Mascota descontenta!" (`GetPetHappiness() == 1`); casilla "Aviso de mascota" (`H.db.aura.petWarn`). El marco de la mascota de Blizzard ya muestra vida y felicidad, pero no avisa.
- `HUD/Clases.lua`, `D.HUNTER`: Bestias (Cólera de las bestias en la mascota, La bestia interior, Orden de matar), Puntería (Disparo firme mejorado con aviso), Supervivencia (Cerrar y cargar con aviso, Disparo explosivo que brilla con él, Disparo explosivo y Flecha negra propios) y en todas Marca del cazador de cualquiera con aviso si falta, Picadura de serpiente propia, Aliviar mascota, Aspecto de la víbora, Redirección y Fuego rápido. 22 cooldowns.

### Etapa 11, paso 13: Mago (v1.57.0, 12/12/2026)

- `HUD/Clases.lua`, `D.MAGE` (con `purge = true`: el grupo Purgar muestra los buffs de magia del enemigo, que el mago roba con Robar hechizo): Arcano (Explosión arcana como contador de 4, debuff propio; Andanada de proyectiles y Claridad con aviso; Poder arcano, Presencia mental), Fuego (Racha caliente con aviso, Iniciador de incendios, Bomba viviente propia, Abrasar mejorado de cualquiera, Combustión), Escarcha (Cerebro congelado y Dedos de escarcha con aviso; Congelación profunda brilla con Dedos de escarcha; Venas heladas, Barrera de hielo) y en todas Hipotermia y Escudo de maná. 18 cooldowns. La armadura activa no tiene aviso (son tres buffs distintos).

### Etapa 11, paso 14: Brujo (v1.58.0, 12/12/2026) — cierre de las 10 clases

- Motor: tipo nuevo `type = "item"` con `item = ID`: cuántos objetos tenés (`GetItemCount`), con el número siempre visible y borde rojo en 0; se rearma con `BAG_UPDATE`.
- `HUD/Clases.lua`, `D.WARLOCK` (con `pet = true`): Fragmentos de alma (6265), Corrupción propia, Maldición de los elementos de cualquiera, Inmolar propio (Demonología y Destrucción); Aflicción (Agonía, Aflicción inestable, Embrujo, Trance de las Sombras con aviso, Erradicación), Demonología (Perdición, Diezmar y Núcleo fundido con aviso, Metamorfosis), Destrucción (Contragolpe e Imp potenciado con aviso, Contracorriente). 15 cooldowns.
- Siguen en el orden de la etapa: debuffs de banda que faltan en el jefe (con maquetas antes), cooldowns internos de abalorios y encantamientos, exportar e importar el armado.

### Etapa 11, paso 15: debuffs de banda en el jefe (v1.59.0, 12/12/2026)

**Qué pidió el usuario:** de las maquetas eligió "la A pero por default que salga solo lo que el boss tiene y una opción para que salga también lo que no tiene o solo lo que no tiene".

- `HUD/Auras.lua`, feature nueva `raiddebuffs` (`H.RaidDebuffs`, bloque al final): panel (`H:Panel`, estrato MEDIUM, mover `raiddebuffs`) con 11 tipos (`CATS`: cada uno con los debuffs que lo cumplen y la clase que los pone). Busca cada debuff por nombre en el objetivo (`UnitDebuff`, de cualquiera); "falta" si alguna clase de tu grupo o banda lo puede poner, "nadie" si no. Modos `present` (por defecto), `all`, `missing`. Marcas con las texturas del chequeo de banda (`ReadyCheck-Ready/NotReady/Waiting`). Sale con jefes (`worldboss` o nivel -1) u, opcional, élites; en el modo mover se ve con datos de ejemplo. Página Banda > Debuffs en el jefe y opciones rápidas en el modo mover.
- Aproximación: "Golpe de hechizos +3%" cuenta Desgracia y también Fuego feérico (con el talento Fuego feérico mejorado da el golpe, y el juego no deja distinguirlo).

### Etapa 11, paso 16: cooldowns internos de abalorios y encantamientos (v1.60.0, 12/12/2026)

**Qué pidió el usuario:** de las tres maquetas (en la fila de cooldowns, con los procs, barras debajo del HUD) eligió la C, barras debajo del HUD.

- `HUD/Auras.lua`: grupo nuevo `icd` ("Abalorios y encantamientos", barras debajo del HUD, se ve en combate o con enemigo) y tipo de entrada `icd`. Bloque `do` con `ICD_DB` ([ID del buff] = segundos), `A:IcdDetect()` (en cada `Scan`: busca en tus buffs, por el ID que devuelve `UnitBuff`, uno conocido que no esté en la lista y lo agrega a `custom` con `auto`), `A:IcdProc()` (al aparecer el buff guarda el inicio, `exp - dur`, y si no sabe el tiempo lo aprende: el hueco más corto entre dos procs, de 10 a 300 s), `A:IcdItem()` (activo: dorada con el tiempo del efecto; espera: gris que se llena, `rise`, "listo en N"; sin tiempo todavía: "aprendiendo"; si no: verde "listo") y `A:IcdPreview()` (tres de ejemplo en el modo mover). Las barras con `rise` se llenan en `UpdateTimers` y piden redibujar al terminar la espera.
- Quitar uno reconocido lo anota en `icdIgnore` para que no vuelva solo; uno reconocido que no salta hace una semana (`seen`, con `time()`) no se muestra.
- Rastreador: "Cooldown interno (abalorio)" en el desplegable de agregar. HUD > Cooldowns del HUD: casilla "Reconocer solos los conocidos", botón al grupo y un control para fijar el tiempo de cada uno (0 = aprender).
- Por qué así: la lista conocida usa IDs de buff (no de objeto), así no depende del idioma ni de leer el tooltip; lo que no esté se aprende solo.

### Arreglo v1.60.1 (12/12/2026): vista previa trabada

**Qué pasó:** el usuario entró en combate mientras movía el HUD y quedaron en pantalla las auras de ejemplo (íconos con tiempos que se repetían al costado del HUD).
**Por qué:** `Config:RefreshAll()` (lo llaman los perfiles, comandos, el medidor de daño y otros) ejecuta el `onShow` de todas las páginas aunque la ventana esté cerrada; las de auras ponían `A.cfgOpen = true` y, como la página nunca se había mostrado, su `OnHide` no lo apagaba. La vista previa quedaba prendida para siempre.
**Arreglo:** `A:CfgVisible()`: la vista previa por configuración solo vale si alguna página de auras (`A.cfgPages`, anotadas en `PreviewHook`) se ve de verdad (`IsVisible`). Prueba nueva en `auras.py` ("vista previa trabada"), que con el código anterior daba 12 ítems de ejemplo.

### Etapa 11, paso 16b: abalorios de uso y de ingeniería en la fila de cooldowns (v1.61.0, 12/12/2026)

**Qué pidió el usuario:** probando la v1.60 con el pícaro, activaba abalorios y cosas de ingeniería y no veía su cooldown (la v1.60 solo cubre los que saltan solos, con cooldown interno). Le propuse sumarlos a la fila de cooldowns y dijo "dale".

- `HUD/Auras.lua`: `A.ITEM_SLOTS` (13, 14, 10, 6, 8, 15, 1) y `A:UsableSlot(slot)`: un objeto equipado entra si `GetItemSpell(link)` devuelve algo o si su tooltip tiene una línea "Uso:" (o "Use:"), leído con un tooltip oculto propio (`ForeverHUDUseTip`; `ForeverHUDScanTip` ya lo usa UI/Gear.lua). Así entran los inventos de ingeniería, que son encantamientos del objeto. `BuildCooldowns` los suma al final (`b.slot`), `UpdateCooldowns` usa `GetInventoryItemCooldown` para ellos. Se rearma con `UNIT_INVENTORY_CHANGED` y se actualiza también con `BAG_UPDATE_COOLDOWN`.
- `Core.lua`: `cdItems = true`. Página Cooldowns del HUD: casilla "Abalorios de uso y de ingeniería".

### Arreglo v1.61.1 (12/12/2026): abalorios de uso en las barras

**Qué pasó:** el usuario usó un abalorio de uso con el pícaro y esperaba verlo en las barras de "Abalorios y encantamientos"; en la v1.61 iban a la fila de íconos de cooldowns. Además las barras solo se ven en combate o con enemigo, y lo probó fuera de combate.
- `HUD/Auras.lua`: `A:ItemsWhere()` (`cdItemsWhere`: "bars" por defecto, "row" u "off"; si tenía `cdItems = false`, "off"). `BuildCooldowns` guarda `A.useSlots` y solo pone íconos con "row". `A:UseItems(list)` los suma al grupo `icd` en `CollectAll`: dorada si tenés puesto el buff de su hechizo de uso (`GetItemSpell`), gris que se llena con `GetInventoryItemCooldown`, verde "listo". Con cooldowns de objetos (`SPELL_UPDATE_COOLDOWN`, `BAG_UPDATE_COOLDOWN`) se redibuja.
- El grupo `icd` fuera de combate ya no se vacía entero: quedan los que tienen tiempo (activos o recargándose).
- `/fhud abalorios`: lista cada ranura con su objeto y si tiene "Uso:".
- Página Cooldowns del HUD: la casilla pasa a desplegable (barras, fila o no mostrar).

### v1.61.2 (12/12/2026): elegir qué abalorios se muestran

**Qué pidió el usuario:** "me gustaría elegir qué aparece y qué no".
- Página nueva **HUD > Abalorios** (`trinkets`, `A:BuildTrinketPage`; en el menú va después de Cooldowns del HUD): desplegable de dónde van los de uso, lista de 9 filas con casilla, ícono y tipo (los de uso que tenés puestos y los de cooldown interno de tu lista) y abajo la sección de cooldown interno (reconocer solos, grupo y barras, tiempo de cada uno). La página Cooldowns del HUD queda con la fila de hechizos y un botón a esta página.
- De uso: `cdItemHidden[ID de objeto]` (por objeto, así sigue oculto aunque lo cambies de ranura); `A:ItemHidden(slot)` lo salta en `BuildCooldowns`. Cooldown interno: la casilla cambia `off` de la entrada (el mismo campo que "quitar" en el rastreador, sin anotarlo en `icdIgnore`).

### Etapa 11, paso 17: exportar e importar el armado (v1.62.0, 12/12/2026)

- `HUD/Auras.lua`, bloque `do`: serializador propio (`Ser`/`Parse`: n número; T/F; s texto con `%XX` para `% ; { } |`, espacios y controles; `{ clave valor ... }`), así el texto no tiene espacios ni "|" (que el cuadro de texto del juego toma como código de color) y se lee sin `loadstring`: pegar el texto de otro no ejecuta nada. Formato `FHUD1:CLASE:datos:control`, con un control de 4 cifras para detectar textos cortados; se exporta en renglones de 76 y al importar se sacan todos los espacios.
- `A:ExportText(withPos)`: lo mismo que el armado por talentos (`AURA_KEYS`, `CD_KEYS`) más `icdAuto`, `cdItemsWhere` y `cdItemHidden`; con posiciones, `pos.aura_*` y `pos.cd`. `A:ImportText(text, withPos)`: valida tipos campo por campo; de otra clase solo grupos y orden (y los cooldowns generales), no la lista ni los ocultos.
- Página **HUD > Exportar / importar** (`auraexport`): casilla de posiciones, botones Generar texto, Importar (con confirmación) y Borrar, cuadro de texto con barra.
- Con esto queda hecho el orden acordado de la etapa 11.

### Etapa 12: menú para quien nunca jugó (desde v1.63.0, 12/12/2026)

**Qué pidió el usuario:** reformar la ventana de configuración para que la entienda alguien que nunca jugó WoW, sin cambiar qué hace cada opción (solo dónde está, cómo se llama y cómo se explica). Vio maquetas y, a pedido suyo, se siguió la recomendación: **menú B** (árbol lateral como las Opciones de interfaz de Blizzard, con la Inicio de 3 pasos y la explicación de cada rol de la C), **Auras 1** (pestañas internas Qué vigilar / Cómo se ven / Cuándo aparecen, con la tira "Así se ve ahora" de la 2) y **avanzadas forma 1** (un solo interruptor que agrega un bloque "AVANZADO" al final de cada página). Por partes, una versión por parte:
1. **Estructura y nombres** (v1.63.0, hecho).
2. **Fusiones** (v1.64.0, hecho): Auras y efectos (rastreador, grupos y condiciones; se va Procs), Cooldowns y abalorios, Casteo del enemigo e interrupción, Marcos de grupo y banda (marcos y estilo), Barras de acción y botones.
3. **Textos y glosario** (v1.65.0, hecho): una línea de "para qué sirve" en cada página, términos explicados la primera vez, tooltips de "qué hace" y "cuándo conviene", sinónimos en el buscador (aggro, amenaza, threat, cd, recarga).
4. **Avanzadas y recomendados** (v1.66.0, hecho): interruptor "Opciones avanzadas" (apagado por defecto) y "Volver a lo recomendado" con confirmación en cada página.

**v1.63.0 (parte 1):**
- `Config.lua`: la ventana pasa de 700 a 750 de ancho (`NAV_W` 150 → 200; el contenido sigue en 506 para que ninguna página se salga) y el contenido empieza más arriba (`TOP_Y` -76 → -44), así cada página gana 32 de alto.
- Se van las pestañas de arriba: árbol a la izquierda (`C:LayoutNav`), con las secciones en `GameFontNormal` y +/- (`UI-PlusButton-Up` / `UI-MinusButton-Up`), las páginas de la abierta debajo con sangría y resaltado `UI-QuestTitleHighlight`. Otro clic en la sección abierta la pliega (`C.collapsed`). Buscando, solo las páginas que coinciden. El buscador pasa arriba del árbol. `C:PagesIn(sec)` nuevo.
- `SECTIONS` (10) y `PAGE_MAP` nuevos. **Las claves de las páginas y de `H.db` no cambian**, así los botones internos (`C:Select("auras")`, etc.) y el modo mover siguen andando. El `PAGE_MAP` ahora manda sobre la sección que diga cada página (antes era al revés); una página nueva que no esté en el mapa va a su `section` o a General.
- Página **Inicio** (`home`, se abre primero): 3 pasos (Modo mover; elegir rol Daño / Tanque / Sanador, con confirmación, que solo prende: amenaza, casteo y medidor de daño / amenaza, casteo y placas en modo tanque / marcos de grupo, cooldowns de banda y casteo; se guarda en `H.db.role`; y Perfiles) y un glosario de 8 palabras.
- **Mi clase:** la página del Pícaro (`rogue`) se llama "Mi clase: Pícaro"; las demás clases tienen `myclass` ("Mi clase: Chamán", con botones a sus auras y cooldowns) hasta que tengan página propia.
- Cooldowns de la banda: los nombres largos de la tercera columna ("Instintos de supervivencia") se cortan a 132 de ancho para no salirse de la página.
- Los textos que nombraban rutas viejas ("HUD > Alertas", "Banda > Estilo"…) dicen las nuevas.
- `herramientas/simulador/config.py` nuevo: carga todo el `.toc`, abre cada página, avisa si algo pasa el borde de la ventana o si un nombre del árbol no entra, y dibuja Inicio, el árbol y el buscador.

**v1.64.0 (parte 2, fusiones):**
- `Config.lua`: tabla `MERGE` (página nueva → sus pestañas, cada una con la clave de la página de antes) y `SUB_OF`. `C:AddPage` manda esas claves a `C:AddSub`, que crea la página nueva la primera vez y suma la pestaña; `C.byKey[clave vieja]` apunta a la página nueva, así `C:Select("auragroups")` abre Auras y efectos en "Cómo se ven". Por eso los botones internos y el "Más opciones…" del modo mover no se tocaron.
- Páginas nuevas: `aurafx` (auras, auragroups, auracond), `cdtrinkets` (cooldowns, trinkets), `casting` (castbar, castlist), `raidframesall` (raidframes, raidstyle), `actionbars` (interface, buttons) y `talentsall` (talents, talentside).
- Página fusionada: fila de pestañas arriba (`BuildMerged`, alto `TAB_H` = 32) y cada pestaña se arma la primera vez que se abre (`BuildSub`, con `pcall` y error al chat). `C.currentSub` dice cuál está abierta. Las páginas ganaron 32 de alto en la v1.63, así que con la fila de pestañas nada se sale (probado con `config.py`, que ahora abre cada pestaña).
- Buscador: busca también dentro de cada pestaña y, al elegir el resultado, abre la pestaña donde está la palabra (`matchSub`).
- `GONE = { procs = "auras" }`: la página Procs ya no se agrega y `C:Select("procs")` lleva a Auras y efectos.
- La tira "Así se ve ahora" de la maqueta 2 no hizo falta: con las pestañas de auras abiertas, los grupos de verdad ya se llenan con auras de ejemplo en la pantalla (vista previa de la v1.47), que muestra mejor cómo queda.
- Textos con rutas viejas actualizados ("Mi personaje > Auras y efectos", "Cooldowns y abalorios", "Casteo e interrupción", "la pestaña Estilo de esta página").

**v1.65.0 (parte 3, textos):**
- `Config.lua`: tablas `DESC` (para qué sirve cada página y cada pestaña, por clave), `GLOSS` (24 palabras del juego con su explicación), `HELP` (qué hace y cuándo conviene, por el texto de la opción, para las ~200 que no traían explicación), `WHEN` (cuándo conviene, para opciones que ya traían su explicación y tienen algo que decidir), `GenericWhen` (tamaños, colores, transparencias) y `SYN` (sinónimos del buscador). `Norm` pasó arriba porque la usa el tooltip.
- La línea de "para qué sirve" va arriba de la columna del contenido, en la fila del título (`C.desc`, 2 renglones como mucho), así no le quita alto a las páginas. Cambia con la página y con la pestaña (`C:UpdateDesc`). También entra en el buscador.
- `Tooltip` (el de todos los controles) arma: qué hace (el texto propio o `HELP`), "Cuándo conviene" en verde (`HELP`, `WHEN` o `GenericWhen`) y, en gris, hasta 3 palabras del juego que aparezcan y no estén ya explicadas entre paréntesis. `C:Dropdown` acepta tooltip (último parámetro) y lo engancha al botón con `HookScript`.
- Tooltips que faltaban en listas armadas por código: avisos, categorías de cooldowns de banda, habilidades y abalorios de la fila, grupos de ventanas, marcas del mapa y recordatorios de arma y buff de clase.
- Buscador: si lo escrito es (o empieza) un término de `SYN`, busca también sus sinónimos.
- Textos que nombraban páginas viejas: "Rastreador de auras" → "Auras y efectos", "Grupos de auras..." → "Cómo se ven...", "página Equipo/BiS/Vendedor/Pícaro" → la ruta nueva. Los tres avisos de auras se llaman "Auras: …" (las claves no cambian).
- `config.py`: revisa que cada página y pestaña tenga su línea (y que entre en 2 renglones), que cada opción tenga tooltip, muestra un tooltip de ejemplo y prueba sinónimos del buscador.

**v1.66.0 (parte 4, avanzadas y recomendados):**
- Al usuario no le gustó la línea de "para qué sirve" arriba del contenido: se sacó (`C.desc`, `C:UpdateDesc`). `DESC` queda solo para el buscador.
- Opciones finas: `C:Slider` marca `fhAdv` si el texto tiene ancho, alto, separación, letra, tamaño del número/de los números/del texto, opacidad, transparencia, "desde", cooldown interno o grosor (`FINE`, `IsFine`); `C:Color` siempre. La pestaña `auracond` (Cuándo aparecen) se ve solo con avanzadas o si estás parado en ella (`ADV_TABS`), así "Condiciones..." sigue andando.
- `AdvCapture` (la primera vez): toma los controles anclados a la página con un solo punto, los agrupa en filas (14 px de tolerancia) y marca las filas que son todas finas. `ApplyAdv`: con avanzadas apagado, oculta los finos y sube lo que está abajo de cada fila vacía; prendido, vuelve todo a su lugar. No se aplica en las páginas que acomodan sus controles solas (`DYNAMIC`: listas de auras, cooldowns, abalorios, casteos, vendedor, pantalla, cooldowns de banda, registro, mazmorras, clics), para no pisar su orden.
- "Volver a lo recomendado" (`C:ResetPage`): `ResetPaths` refresca los controles de la página con un `H.db` espía (metatabla) y anota qué valores guardados leen; vuelven a `H.defaults` solo los que tienen valor por defecto (nunca `pos`, `role` ni `cfgAdv`, ni entradas que creaste vos, como auras agregadas). Después `H:ApplyAll()` y `C:RefreshAll()`. Sin valores para volver, o en `NO_RESET` (Inicio, Mi clase, la lista de efectos y sus condiciones, armado por talentos, exportar, perfiles, pantalla, registro), el botón queda apagado.
- Abajo del árbol: casilla "Opciones avanzadas" (`H.db.cfgAdv`, clave nueva, apagada de entrada), cuántas hay ocultas en la página y el botón; `C:UpdateFooter` en cada `Select` y cada cambio de pestaña.
- Simulador: `stub.lua` suma `GetChildren`; `config.py` cuenta las finas por página, prueba volver a lo recomendado en Amenaza (vuelve `warn`, `solo` y un color, y no toca Casteo) y dibuja Grupos de efectos en básico y en avanzado. Con avanzadas apagado ninguna página se sale.

**v1.67.0:** al usuario no le sirvió el interruptor "Opciones avanzadas": se sacó entero (`FINE`/`IsFine`, las marcas `fhAdv`, `AdvCapture`/`ApplyAdv`, `DYNAMIC`, `ADV_TABS`, la casilla y el contador). Todas las opciones y la pestaña "Cuándo aparecen" se ven siempre. `H.db.cfgAdv` (de la v1.66) se borra al abrir la ventana. Queda "Volver a lo recomendado" (`C:UpdateFooter` ahora solo prende o apaga ese botón). `config.py` prueba que las tres pestañas de auras se vean y que el botón ande.

**v1.68.0:** el usuario vio la ventana en el juego y pidió que quede igual a la maqueta B. Cambios en `Config.lua`:
- Recuadros con fondo y borde (`Box`): uno para el árbol (abajo del buscador) y otro para la página. Se van la línea de abajo del título y el separador vertical.
- Barra de abajo: "Volver a lo recomendado", "Modo mover" (el de antes, que estaba abajo del árbol) y "Cerrar" a la derecha.
- La ventana pasa a 764 × 664 (`NAV_W` 214): la barra de abajo ocupa 34 de alto y la columna del árbol pierde lugar por el recuadro. Las páginas mantienen el alto (`WIN_H + TOP_Y - 58`) y el ancho (506), así que no se sale nada.
- Inicio: `Step` arma filas con degradé (`SetGradientAlpha`), borde dorado, número grande (`GameFontNormalHuge`), título y explicación; la 1 (Modo mover) y la 3 (Perfiles) son botones enteros con resaltado y un ícono a la derecha (`UI-Cursor-Move`, `INV_Misc_GroupNeedMore`). La 2 lleva Daño, Tanque y Sanador en fila; el rol elegido queda con `LockHighlight` (se va el texto gris "Todavía no elegiste un rol"). Glosario corto de 6 palabras debajo de una línea.
- `config.py` revisa que nada pase el borde del recuadro (no el de la ventana).

## 3. Combate

### 3a. Alertas en pantalla (hecho, v1.3.0)
- Texto grande en el centro (hasta 3 a la vez, con animación), destello en los bordes de la pantalla y sonido del juego elegible por alerta (o sin sonido).
- **Pícaro:** 5 combos ("¡FINALIZADOR!", con brillo del HUD), Hacer picadillo por vencer (menos de X s, en combate), Exponer armadura tuya por vencer o caída del objetivo, Volver las tornas y sin veneno al entrar en combate.
- **Genérico:** proc de armas (Mangosta, Rabiar), abalorio de uso listo, vida baja y una lista editable de procs (por ID o nombre) con dos modos: "al aparecer" y "si falta al pelear". La página Procs muestra los buffs cortos vistos en la sesión para agregarlos con un clic, y `/fhud buffs` lista tus buffs con su ID.
- Tiempo mínimo entre alertas iguales, para que no saturen.
- `/fhud probar` muestra una alerta de prueba. Se ubican con el modo mover.

### 3b. Barra de casteo del objetivo y del foco (hecho, v1.5.0)
- Barra grande con ícono, nombre del hechizo y tiempo restante, en dorado si se puede interrumpir y en gris con escudo si no. En el foco, también quién castea.
- **Alerta de Patada:** si el objetivo castea algo interrumpible y tu Patada está lista (y estás al alcance), la barra brilla en verde y suena una vez por casteo; opcional, texto grande al centro. Si está en recarga, muestra cuánto le falta (verde si llega antes del fin del casteo, rojo si no), y también "sin energía" o "fuera de alcance". Con el foco también (se puede apagar).
- Las demás clases usan su interrupción, leída del juego por ID (Zurrar/Azote de escudo, Contrahechizo, Corte de viento, Helada mental, Disparo silenciador, Silencio, Cargar salvaje). Paladín y brujo no tienen.
- Al terminar: "¡Cortado!" en verde si lo cortaste vos, "Interrumpido" o "Fallido" en rojo.
- **Casteos peligrosos:** lista editable (página Peligrosos) por nombre o ID, con los casteos enemigos vistos en la sesión para sumarlos con un clic. Se ven en rojo y avisan con su sonido y texto. Queda el enganche `F.extraDanger` para que el módulo de mazmorras (etapa 7) cargue los suyos.
- Opción de ocultar las barras de casteo de Blizzard del objetivo y del foco. Se ubican con el modo mover; `/fhud casteo` muestra una de prueba.

### 3c. Medidor de amenaza (hecho, v1.6.0; mascotas y % de todos en v1.6.1)
- **Barra fina justo arriba de tu vida** con tu % de amenaza sobre el objetivo (100% = le sacás el aggro al que lo tiene). Los combos quedan arriba de ella. Se puede separar del HUD y ubicar con el modo mover.
- Verde, amarillo desde el 80% y rojo desde el 95% (umbrales y colores configurables). Con aggro dice "¡AGGRO!".
- A la derecha, el % sobre el foco ("F 45%"), en su color. A la izquierda, el de tu mascota ("M 100%"): verde si tiene el aggro, naranja si no.
- **Mascotas (v1.6.1):** con mascota (cazador, brujo, necrófago), la barra y la lista aparecen también sin grupo, y "¡Sacaste aggro!" avisa si se lo sacás a tu mascota.
- Aviso "¡Vas a sacar aggro!" al llegar al rojo (una vez; vuelve a avisar al bajar del amarillo) y "¡Sacaste aggro!" en grupo, con su sonido. Usan las alertas en pantalla.
- Sugerencia de clase en el aviso: el primero que conozcas y tengas listo (pícaro: Amago, Secretos del oficio, Esfumarse; también cazador, mago, sacerdote, brujo, druida y paladín).
- Lista del top 5 sobre tu objetivo (de 3 a 10 filas) con el **% de cada uno** en su color (100% = le saca el aggro al que lo tiene), color de clase, vos en dorado, las mascotas con "(mascota)" en el color apagado de su dueño y > en quien tiene el aggro. En grupo o banda, o solo con mascota.
- Por defecto solo aparece en grupo (solo siempre tenés el aggro); se puede activar también sin grupo.
- Página **Amenaza** en la configuración y `/fhud amenaza` para una prueba.
- Usa la API oficial de amenaza de 3.3.5a (`UnitDetailedThreatSituation`), así que es exacta.

### 3d. Medidor de daño y curación estilo Details (v1.7.0; renovado en v1.70.0)
**v1.70.0 (22/12/2026), pedido del usuario:** "volver a este paso para renovarlo, añadir las mismas funcionalidades que tiene el addon Details". Cambia la decisión del 03/12 ("solo el tuyo, sin vista de grupo"): ahora mide a **todo el grupo o banda**. Eligió las cuatro familias de vistas, el estilo ForeverHUD (no el de Details) y las dos formas de ventana (una por defecto, hasta 4). Aprobó las maquetas A (ventana), B (menú de vistas y peleas), C (detalle) y D (registro de muerte) y pidió los cuatro pasos de una.

**Cómo quedó (dos archivos: `Combat\Meter.lua` motor y `Combat\MeterUI.lua` ventanas, archivo nuevo en el `.toc`):**
- **Motor:** lee `COMBAT_LOG_EVENT_UNFILTERED` de todo el grupo (lista de `player`/`party`/`raid` y, si la banda tarda, por las banderas del registro). Mascotas: `pet`, `partypetN`, `raidpetN` y cada `SPELL_SUMMON` (guardianes, tótems, elemental, ejército); suman al dueño con el nombre de la mascota en la habilidad.
- **Peleas:** empiezan con `PLAYER_REGEN_DISABLED` o con el primer evento del grupo en combate, y terminan cuando nadie del grupo está en combate durante 1 s. Una pelea sin nada no pisa la anterior. Jefe: número de NPC de `ForeverHUD_Dungeons` (`guid:sub(9,12)`) y marcos `boss1`-`boss4`; muerto cuando mueren todos sus NPC (encuentros de varios). Sin jefe, se llama como el enemigo al que más le pegaron. Hasta `maxSegs` (20, de 5 a 25) más el total. Un tic suelto fuera de combate va a la última pelea.
- **Por jugador:** daño hecho (habilidades con golpes, críticos, máximo, tics y fallos por tipo; objetivos; enemigos), curación efectiva y sobrecuración, escudos estimados (el 3.3.5a no informa cuánto absorbe cada uno: lo absorbido en los golpes y los `ABSORB` enteros se le dan al escudo más viejo activo de la lista de escudos), curación recibida y de quién, daño recibido por habilidad y fuente, fuego amigo, interrupciones (qué cortó), disipaciones y robos, CC roto, resurrecciones, defensivos de su clase usados, muertes y tiempo activo de buffs propios y de sus debuffs en enemigos (los buffs que ya tenía se cuentan al empezar la pelea). Línea de tiempo cada 3 s para el gráfico.
- **Muertes:** guarda los últimos 30 golpes y curas de cada uno con el % de vida; al morir (no cuenta Fingir muerte) quedan los de los últimos `deathSecs` segundos, quién lo mató y los defensivos de su clase que no usó en la pelea.
- **Ventanas (maqueta A):** hasta 4 (`meter1` a `meter4` en el modo mover, con filas, ancho, escala y bloquear). Barras con color de clase, vos en dorado, número de puesto, pie con el total y DPS/HPS. Botones Chat, Reiniciar, + y x (la 1 se oculta, las otras se cierran).
- **Menús (maqueta B):** panel propio con el estilo dorado y columnas (Daño, Curación, Utilidad, Otros) y la lista de peleas con jefe/wipe; se cierra al elegir o al hacer clic afuera.
- **Detalle (maqueta C) y registro de muerte (D):** ventana movible con pestañas según la vista, rueda del mouse, tooltip por habilidad, gráfico de barras doradas y Chat de la pestaña.
- **Configuración:** Combate > Medidor de daño (misma clave `meter`): opciones generales, ventana elegida (mostrar, bloquear, vista, filas, ancho, escala, agregar y quitar) y botones de datos. Se migran filas, escala, mostrar, bloquear y la posición del medidor viejo a la ventana 1; sus datos guardados no sirven y se descartan.
- **v1.70.1 (22/12), con captura del usuario (pelea contra el Muñeco de entrenamiento heroico):** el nombre largo de la pelea se partía en dos líneas y se salía del botón: ahora es una línea (`SetHeight` + sin corte) y se corta con "…". Una barra "listo" del rastreador de auras se colaba adelante de las filas (misma capa `MEDIUM`): las ventanas del medidor pasan a nivel 20 y `SetToplevel`.
- Errores al chat con `pcall` (una vez por sesión). Simulador: `herramientas/simulador/medidor.py` (grupo de 5 con elemental y lobo, pelea con jefe, escudo, interrupción, disipación, CC, fuego amigo, una muerte, menús, detalle, chat, comando, modo mover y paso de datos viejos; dibuja PNG).

## 4. Interfaz: mapas de mazmorra (solo WotLK)

Referencia: captura de un mapa de instancia con pisos (Blackrock Spire) que el usuario pasó el 03/12. La idea es lograr lo mismo para cada instancia de WotLK.

### Alcance
- **Solo instancias de Wrath of the Lich King** (decisión del 03/12). Clásico y TBC quedan fuera.
- **16 mazmorras:** Fortaleza de Utgarde, El Nexo, Azjol-Nerub, Ahn'kahet: El Antiguo Reino, Fortaleza de Drak'Tharon, El Bastión Violeta, Gundrak, Cámaras de Piedra, Cámaras de Relámpagos, El Oculus, Pináculo de Utgarde, La Matanza de Stratholme, Prueba del Campeón, La Forja de Almas, Foso de Saron y Cámaras de Reflexión.
- **9 bandas:** Naxxramas, El Sagrario Obsidiana, El Ojo de la Eternidad, Cámara de Archavon, Ulduar, Prueba del Cruzado, Guarida de Onyxia (versión nivel 80), Ciudadela de la Corona de Hielo y El Sagrario Rubí.

### Por qué solo WotLK
- El cliente 3.3.5a ya trae los mapas dibujados de todas las instancias de WotLK, con sus pisos (texturas en `Interface\WorldMap\<archivo>\<archivo><piso>_<1..12>`, 4×3 tiles). Clásico y TBC recién los recibieron en Cataclysm, así que habría que dibujarlos a mano.
- Dentro de estas instancias funciona la posición del jugador y del grupo (`GetPlayerMapPosition`) y el piso actual (`GetCurrentMapDungeonLevel`).

### Ventana propia (como la captura)
- Estilo dorado de ForeverHUD. Se abre sola al entrar a una instancia de WotLK (se puede apagar), con tecla asignable, con el botón del minimapa y con `/fhud mapa`. Se mueve con el modo mover.
- **Desplegable de instancia:** se puede ver cualquier mazmorra o banda desde cualquier lugar, no solo estando adentro.
- **Botones de piso** (Todos, 1, 2, …): el piso donde estás queda resaltado y se cambia solo al pasar de piso.
- **Piso donde estás con borde rojo** (en su botón y en su miniatura).
- **"Todos":** miniaturas de todos los pisos en grilla; clic en una para verla. Reemplaza a "otros pisos tenues" y "ver a través" de la captura: en el cliente 3.3.5a cada piso es una imagen aparte con su propia escala, así que no se pueden superponer alineados.
- **Tu posición** (flecha con orientación) y **el grupo o la banda** (un punto por integrante con su color de clase y nombre en el tooltip).
- **Botón de guía:** el juego no puede abrir el navegador, así que muestra el enlace de Wowhead de la instancia en un cuadro para copiarlo (Ctrl+C).
- **No se puede:** la vista 3D (no existe en 3.3.5a).

### También en el mapa del mundo (tecla M)
- Las mismas marcas (jefes, escaleras, portales, trash) y el panel de jefes, encima del mapa de Blizzard cuando muestra una instancia de WotLK. Se puede apagar por separado.

### Qué se muestra sobre el mapa
- **Jefes numerados** (círculo dorado con el número del orden) en su lugar real; tooltip con nombre y resumen. Se ven tachados o atenuados al matarlos.
- **Escaleras y conexiones entre pisos** (▲5, ▼3): indican a qué piso llevan y con un clic cambian a ese piso.
- **Entrada, salida y portales** con su nombre (incluidos los teleportadores de Ulduar, Ciudadela de la Corona de Hielo y Naxxramas).
- **Trash peligroso:** marca de advertencia en los grupos de mobs que hay que interrumpir, controlar o matar primero.

### Panel de jefes al costado
- Lista de jefes en orden; se tachan al matarlos durante esa visita (ForeverHUD detecta la muerte del jefe en el registro de combate; no usa otros addons).
- **Tips por jefe:** qué hace, qué interrumpir, de qué alejarse y qué rol tiene cada uno. Dificultad normal y heroica (o 10/25) cuando cambian las mecánicas.
- **Botín para tu clase:** solo los objetos que te sirven de cada jefe, por dificultad.
- **Trash peligroso** de la instancia, con qué hacer con cada uno.
- Clic en un jefe de la lista: centra el mapa en él y cambia al piso donde está.

### Ubicaciones de jefes y marcas
- **Coordenadas de Wowhead** como base (los mapas de WotLK no cambiaron, así que coinciden con las texturas del cliente).
- **Modo editor** para corregirlas en el juego: parado en el jefe (o en la escalera, el portal o el trash), `/fhud marcar` guarda tu posición exacta y el piso. También se pueden arrastrar las marcas con el editor activo.
- Las correcciones se guardan por cuenta (SavedVariables) y se pueden exportar con `/fhud exportar` en un cuadro para copiar, para pasarlas después a los datos fijos del addon.

### Conexión con combate
- Al apuntar a un jefe aparecen sus tips en pantalla y sus casteos peligrosos se cargan en la alerta de Patada (`F.extraDanger`).

### Datos
- Van en `ForeverHUD_Dungeons` (LoadOnDemand): se carga al entrar a una instancia o al abrir el mapa, así no ocupa memoria fuera de las instancias.
- Por instancia: archivo de mapa, pisos con nombre, jefes (ID de NPC, piso, coordenadas, tips, casteos peligrosos, botín), conexiones, portales y trash.

### A verificar en el juego antes de cargar datos
- El nombre de archivo de cada mapa y la cantidad de pisos. Se confirma con `/fhud mapinfo` dentro de cada instancia (o, sin el addon: `/run SetMapToCurrentZone() print(GetMapInfo(), GetNumDungeonMapLevels(), GetCurrentMapDungeonLevel())`).
- Que la Guarida de Onyxia y la Cámara de Archavon tengan mapa propio en el cliente. Si no lo tienen, se muestran solo con el panel de jefes.

### Cómo quedó el 7.1 (v1.9.0)
- **Dos carpetas:** `ForeverHUD` (con el cargador `UI\Dungeons.lua`) y `ForeverHUD_Dungeons` (LoadOnDemand, con sus datos guardados en `ForeverHUDDungeonsDB`).
- **Se abre:** sola al entrar a una instancia de WotLK (una vez por entrada), `/fhud mapa [nombre]`, Alt+clic en el botón del minimapa y tecla en Asignar teclas > ForeverHUD.
- **Ventana:** desplegable (Mazmorras y Bandas, con "estás acá"), botones Todos y 1..N, botón Guía (enlace de Wowhead para copiar), piso y su nombre del cliente (`DUNGEON_FLOOR_*`), "Estás acá, piso N" o "Vista previa", coordenadas del cursor abajo. Se arrastra desde el título o con el modo mover; tamaño y transparencia en la página **Mapas**.
- **Reconoce la instancia** por el nombre del mapa y, si no, por el ID de área. Prueba del Campeón y Prueba del Cruzado comparten mapa: decide si es mazmorra o banda.
- **Pisos:** se prueban las texturas del cliente desde afuera (si el juego avisa cuando falta una) y al entrar se guarda lo que dice el juego (archivo, área y cantidad de pisos), que tiene prioridad.
- **Posición:** `SetMapToCurrentZone` cada 1 s solo si el mapa del mundo está cerrado; flecha girada con `GetPlayerFacing` y puntos del grupo o banda con color de clase (gris si está muerto o desconectado). El mapa cambia solo de piso cuando cambiás de piso.
- **Probado en el juego (04/12):** se abre solo al entrar, sigue el piso, la flecha está bien ubicada y gira para el lado correcto, y `/fhud mapinfo` funciona.

### Cómo quedó el 7.2 (v1.10.0)
- **Datos de las 16 mazmorras** (`Data\Dungeons.lua`): jefes en orden con su ID de NPC, entrada y hasta 3 grupos por tipo de trash peligroso con su tip. Origen: posiciones de los NPC de AzerothCore (`creature.sql`) pasadas al mapa de cada piso con los límites de `UiMapAssignment` de WotLK Classic (CSV del repositorio de Questie). El piso se eligió por altura cuando un punto cae en varios.
- **Aproximadas** (gris en el mapa): los jefes que aparecen por evento: La Matanza de Stratholme, Prueba del Campeón, Cyanigosa y Svala. Eck (heroico) no tiene ubicación todavía.
- **Marcas:** jefe = círculo dorado con su número (violeta si es solo heroico, gris si es aproximado, tachado con X al morir en esta visita); entrada, portal, nota (íconos), trash (ícono de alerta con tip) y escaleras (flecha arriba o abajo con el número de piso; clic cambia de piso).
- **Se corrigen solas:** al morir un jefe (registro de combate, ID de NPC del GUID) se guarda tu posición si la marca estaba en otro piso o a más de 6%; al cambiar de piso caminando se guardan las dos puntas de la escalera (no en El Oculus, donde se vuela).
- **Editor:** `/fhud marcar <n>|entrada|escalera <piso>|portal|trash|nota|borrar`, `/fhud editor` (arrastrar; clic derecho borra o devuelve el jefe a su lugar) y `/fhud exportar` (texto para copiar y pasarlo a los datos fijos). Prioridad: corregido a mano > aprendido > datos.
- Guardado por cuenta en `ForeverHUDDungeonsDB` (edits, auto, learned). Página Mapas: casilla de marcas y botones de editor y exportar.
- **v1.10.1 (04/12), con capturas del juego:** los mapas del cliente del usuario traen las calaveras de los jefes dibujadas, y las coordenadas coinciden con ellas; lo que fallaba era el piso. Corregido: Pináculo de Utgarde (Svala en el piso 1; Gortok, Skadi e Ymiron en el 2), Ahn'kahet tiene 2 pisos en el cliente (Amanitar al 2), La Matanza de Stratholme tiene 1 piso en el cliente (jefes ubicados por las calaveras: Época en el ayuntamiento, Mal'Ganis en la Plaza de los Cruzados), trash asignado al piso del jefe más cercano, Atronadores de titanio de Cámaras de Relámpagos al piso 2, y "Piso 2: Piso 2" pasa a "Piso 2" cuando el piso no tiene nombre.
- **v1.11.2 (04/12):** Ahn'kahet corregida con captura y aviso del usuario: en el piso 2, Jedoga Buscasombras en el Altar Profanado y el Heraldo Volazj en la sala violeta del centro (posiciones de sus calaveras). Amanitar vuelve al piso 1, como aproximado.
- **v1.11.3 (04/12):** Eck el Feroz (Gundrak, heroico) ubicado por su calavera. Un jefe puede tener marcas extra en otros pisos (`alt`, mismo número, clic lleva a su sala): Naxxramas piso 5 (La Necrópolis Inferior, vista general) con los 13 jefes de las alas, la entrada, el orbe y los portales; Ulduar piso 5 con el cerebro de Yogg-Saron (fase 2).
- **Pendiente:** escaleras y portales fijos (hoy se aprenden solos o se marcan a mano), ubicación de Eck y revisar en el juego los pisos elegidos (sobre todo Azjol-Nerub y Pináculo de Utgarde).

### Bandas (v1.11.0)
- **Datos de las 9 bandas** (`Data\Raids.lua`), con el mismo método que las mazmorras: 124 jefes en total entre mazmorras y bandas. Pisos elegidos a mano donde un jefe cae en varios (Naxxramas: ala de Ensamblajes 1, Arácnida 2, Militar 3, Peste 4, Sapphiron y Kel'Thuzad 6; Ulduar: Leviatán, Ignis, Tajoescama y XT 1, Asamblea y Kologarn 2, Guardianes 3, Vezax 4, Mimiron 5; Ciudadela: Tuétano y Susurramuerte 1, Colmillosauro 3, Alas de Peste, Carmesí y Escarcha 5, Lana'thel 6, Rey Exánime 7). El piso 1 de Naxxramas se comparó con una captura del juego y coincide con las calaveras.
- **Portales** (de los objetos del servidor): portales de vuelta y orbe a Sapphiron en Naxxramas, teletransportadores de Ulduar. Los teletransportadores de la Ciudadela los crea un script, así que se aprenden solos: en la Ciudadela y Ulduar el cambio de piso se guarda como portal (con el piso al que lleva), no como escalera.
- **Sin ubicación todavía** (se aprenden al matarlos): Yogg-Saron, Algalon, Sindragosa y la Batalla de naves. **Aproximados:** los de Prueba del Cruzado (centro de la arena y sala de Anub'arak).
- **v1.11.1 (04/12), con capturas del juego:** Naxxramas coincide con las calaveras (pisos 1 y 4 revisados). **Ulduar tiene 5 pisos en el cliente, no 6:** no existe el piso de afuera, y los demás quedan un número más abajo (1 Antecámara con Asamblea, Kologarn y Algalon; 2 Sagrario Interior con los Guardianes; 3 Prisión de Yogg-Saron con Vezax y Yogg-Saron; 4 Chispa de la Imaginación con Mimiron; 5 Ojo de la Mente). Leviatán, Ignis, Tajoescama y XT-002 quedan sin marca porque están afuera, en una zona sin mapa (piso 0), donde tampoco se aprende nada. Malygos, Yogg-Saron, Algalon y Mimiron ubicados por sus calaveras. La Guarida de Onyxia no tiene mapa en el cliente: no se dibujan marcas sobre el fondo negro.
- Jefes de varios NPC: Cuatro Jinetes, Asamblea de Hierro y Consejo de Príncipes de Sangre se tachan cuando mueren todos; Gemelas Val'kyr, con una.

### Cómo quedó el 7.3 (v1.12.0)
- **Panel** (`Panel.lua`) pegado a la derecha de la ventana del mapa, con botón **Jefes** para mostrarlo u ocultarlo. Lista de jefes con su número (violeta si es solo heroico), tachados en gris al morir en esta visita y el conteo "3/5 muertos". Clic en un jefe: despliega sus tips, cambia al piso donde está y hace titilar su marca. Abajo, el trash peligroso de la instancia (un renglón por tipo con qué hacer).
- **Tips** (`Data\Tips.lua`) de los 124 jefes de las 16 mazmorras y 9 bandas: qué hace, qué interrumpir, de qué alejarse y qué hace cada rol. Escritos a mano; los nombres de habilidades son descriptivos y pueden no coincidir con los del cliente.
- **Tips al apuntar:** al poner de objetivo a un jefe vivo de la instancia aparece un cuadro con sus tips (20 s, 8 si se repite). Mover "Tips del jefe"; casillas en la página Mapas.
- **Casteos peligrosos (v1.15.0, `Data\Danger.lua`):** 117 hechizos en 18 instancias. Jefes: los que los tips mandan interrumpir, con los IDs de sus scripts de AzerothCore (Dalronn, Telestra, Jedoga, Volazj, Novos, Tharon'ja, Erekem, Moorabi, Sjonnir, Salramm, Mal'Ganis, Paletress, Kel'Thuzad, Brundir, Vezax, Jaraxxus, Susurramuerte y sus adeptos). Trash: todos los hechizos del trash marcado "Interrumpir", sacados de `smart_scripts` (los instantáneos no aparecen en la barra de casteo). Al entrar a la instancia sus nombres (por ID, en el idioma del cliente) se suman a `F.extraDanger` de la barra de casteo y se sacan al salir; la lista del usuario no cambia. Casilla en la página Mapas.

### Botín y mapa del mundo (v1.13.0)
- **Botín** (`Data\Loot.lua`, 3.569 objetos): sacado de `referencias/AtlasLoot_WrathoftheLichKing` (GPL v2) **solo como referencia**: se tomaron los hechos (qué objeto cae de qué jefe y en qué dificultad, ranura, armadura, mano y tipo de arma) y se armó una tabla con formato propio. Mazmorras: Normal y Heroico; bandas: 10, 25, 10 heroico y 25 heroico, con las variantes de Alianza y Horda de Prueba del Cruzado y Koralon. Fuera: emblemas, patrones y monturas.
- **Filtro por clase:** armadura de la clase (placas, malla, cuero o tela), armas que la clase puede usar (con las de una mano para pícaro, sacerdote, mago y brujo), sostener en mano izquierda para lanzadores, reliquias de cada clase, fichas de conjunto (Conquistador, Protector, Vencedor) y accesorios para todos. Casilla "Botín: solo lo de mi clase" abajo del panel.
- **En el panel:** debajo de los tips, con ícono y color de calidad; nombre del cliente si el objeto ya está en caché (si no, en inglés). Mouse: tooltip del objeto; Shift+clic: link al chat; Ctrl+clic: probador. Adentro de la instancia muestra solo la dificultad actual.
- **Mapa del mundo** (`WorldMap.lua`): mismas marcas sobre el mapa de Blizzard en el piso que muestra, con los tips del jefe en el tooltip; clic en un jefe o en el botón "ForeverHUD: jefes" cierra el mapa del mundo y abre la ventana con el panel. Las escaleras y portales cambian de piso en el mapa del mundo. Casilla en la página Mapas.

### Rediseño (v1.14.0, pedido del 04/12 con captura del mapa del mundo)
- **Mapa del mundo:** las marcas se dibujan con escala propia para verse del mismo tamaño que el resto de la interfaz aunque el mapa esté achicado (modo ventana); jefes más grandes (anillo dorado, violeta si es heroico, gris si es aproximado, número con borde grueso), trash más chico y tenue. Botón **ForeverHUD Jefes** arriba a la derecha que abre o cierra una lista plegable con todos los jefes (número, nombre, piso, muertos en gris); mouse: tips; clic: va al piso del jefe y, si ya está ahí, abre ForeverHUD con el panel y el jefe desplegado. Se recuerda si la lista quedó abierta.
- **v1.14.1:** en el mapa del mundo, el desplegable de pisos de Blizzard quedaba afuera del marco en el modo ventana (captura del usuario). Se reemplaza por una barra "Piso 1 2 3 + nombre" de ForeverHUD arriba a la izquierda, adentro del mapa y con escala fija; el piso actual en dorado y el tuyo con borde rojo. Solo en instancias de WotLK con varios pisos; en el resto vuelve el de Blizzard.
- **v1.14.2:** la barra de pisos pasa abajo a la izquierda, porque arriba tapaba el cartel con el nombre de la instancia (captura del usuario).
- **Ventana de ForeverHUD:** barra de título con degradé y línea dorada (nombre grande y "Mazmorra/Banda, nivel" al lado), selector de instancia propio (el menú sigue siendo el desplegable de Blizzard en modo menú), "Piso" con botones más grandes, botones Jefes y Guía juntos a la derecha, marco dorado alrededor del mapa y barra de abajo para el piso, las coordenadas y "Estás acá". El panel de jefes tiene la misma barra de título y pie, y filas con rayas alternadas.

### Orden de trabajo de la etapa 7
| Paso | Qué | Prueba en el juego |
|---|---|---|
| 7.1 | Motor: ventana propia, texturas, pisos, posición propia y del grupo, botones de piso, desplegable, `/fhud mapinfo` (**hecho, v1.9.0**, probado en el juego) | Con 2 instancias de ejemplo (una de un piso y una de varios: Fortaleza de Utgarde y Ciudadela de la Corona de Hielo) |
| 7.2 | Marcas sobre el mapa (jefes, escaleras, portales, trash), modo editor y exportación (**hecho, v1.10.0, con los datos de las 16 mazmorras**; adelanta parte del 7.5) | Recorrer mazmorras y ver si las marcas caen bien |
| 7.3 | Panel de jefes (lista tachable, tips, botín para tu clase, trash) y conexión con combate (**hecho, v1.12.0, v1.13.0 y v1.15.0**) | Abrir el panel y apuntar a un jefe |
| 7.4 | Mismo contenido sobre el mapa del mundo de Blizzard (**hecho, v1.13.0**) | Abrir el mapa (M) dentro de una instancia |
| 7.5 | Datos de las 16 mazmorras: ya están las ubicaciones (v1.10.0); faltan tips, botín y trash completo para el panel | Recorrerlas y corregir con el editor |
| 7.6 | Datos de las 9 bandas: ya están las ubicaciones (v1.11.0); faltan tips, botín y trash completo para el panel | Ídem |

## 4b. Boss mods

**Decisión del 03/12:** ForeverHUD no se integra con DBM ni con ningún otro addon. El usuario sigue usando DBM por separado para los temporizadores de las peleas, hasta que haya tiempo para un boss mod propio.

- **Hoy:** DBM y ForeverHUD conviven sin conectarse. Lo que hace ForeverHUD en las peleas (tachar jefes, tips, alerta de Patada con casteos peligrosos) sale de sus propios datos y del registro de combate.
- **Más adelante (etapa 13, grande): boss mod propio** (`ForeverHUD_Bosses`) para los jefes de WotLK (unos 130), para dejar de necesitar DBM:
  - Detección del jefe y del pull, temporizadores de habilidades, fases, enfurecer, avisos en pantalla con las alertas de ForeverHUD y barras con el estilo dorado.
  - Los tiempos se cargan a mano y se afinan con registros de combate del servidor (`/combatlog` → `WoWCombatLog.txt`).
  - Se puede usar DBM solo como referencia de IDs de hechizos y tiempos. **No se copia su código:** su licencia es confusa (`LICENSE` dice "All Rights Reserved" y `license.txt` es Creative Commons BY-NC-SA 3.0).
  - Se migra de a una instancia, empezando por las bandas que más se jueguen.

## 5. Interfaz: resto de la UI

Cada parte es un reskin: los frames de Blizzard se mantienen y solo cambia la apariencia, así siguen funcionando igual. Cada una se puede apagar por separado.

- **Marcos de jugador, objetivo y foco** con el estilo dorado: vida en números y %, retrato, clase coloreada, auras propias resaltadas y objetivo del objetivo.
- **Nameplates:** vida en número, combos encima del enemigo, borde rojo si te está pegando a vos (amenaza) y barra de casteo chica.
- **Barras de acción apiladas en el medio:** la barra principal y las dos barras inferiores (izquierda y derecha) quedan una arriba de la otra, centradas abajo de la pantalla, en 3 filas de 12 botones.
  - Se pueden ocultar los grifos y el arte de la barra original, y el menú y las bolsas se reubican al costado.
  - Se puede elegir el orden de las filas, el tamaño de los botones y la separación.
  - Usa las barras de Blizzard (solo las mueve), así que los atajos de teclado, las macros y el cambio de páginas siguen igual.
  - Limitación del 3.3.5a: las barras no se pueden mover durante el combate. Se acomodan al entrar al juego y al salir de combate.
- **Skin de barras de acción, minimapa y chat:** bordes dorados, minimapa cuadrado opcional, chat más limpio con copiar URL.
- **Tooltips mejorados:** nivel de objeto, a quién está apuntando el mob y clase coloreada del jugador.
- **GearScore e item level:**
  - Cálculo propio del GearScore (la fórmula clásica de 3.3.5a) y del item level promedio. El juego no trae item level promedio en esta versión, así que lo calcula ForeverHUD.
  - Se muestra en el tooltip de cualquier jugador al pasarle el mouse (con colores por rango, como el GearScore original), en tu panel de personaje y en la ventana de inspeccionar.
  - Para ver el de otros hay que inspeccionarlos: se hace solo y de a uno por vez cuando están cerca, con una pausa entre consultas para no saturar al servidor. Los valores quedan guardados un rato para no repetir consultas.
- **Panel de personaje e inspeccionar como en la captura de referencia:**
  - Número de item level sobre o debajo de cada ícono de equipo, con el borde del color de la calidad (verde, azul, épico, legendario).
  - Item level promedio y GearScore abajo del panel.
  - Aviso en rojo de lo que falta: encantamientos, gemas en huecos vacíos y hebilla en el cinturón.
  - Funciona en tu panel (tecla C) y al inspeccionar a otro jugador.
- **BiS en el tooltip** (estilo BiS Tooltip):
  - Al pasar el mouse sobre un objeto: "BiS para Pícaro Combate (Fase ICC)" o "Alternativa #2 para Asesinato", con el ícono de cada clase/spec para la que sirve.
  - Dónde cae: jefe, instancia y dificultad (10/25, normal/heroico), o si es de facción, profesión o emblemas.
  - Fases de WotLK: pre-banda, Naxxramas/T7, Ulduar/T8, Prueba del Cruzado/T9, Ciudadela de la Corona de Hielo/T10 y Sagrario Rubí.
  - Ventana de lista BiS: tu equipo actual contra el BiS de la fase elegida, marcando lo que ya tenés y lo que te falta.
  - Conexión con mapas: en el panel de cada mazmorra, el botín de tu lista BiS aparece resaltado.
  - Datos: listas por clase/spec/fase cargadas a mano, empezando por Pícaro. Van en un addon aparte (`ForeverHUD_BiS`) que se carga solo al usarlo.

## 5a. Etapa 8: pasos

| Paso | Qué | Prueba en el juego |
|---|---|---|
| 8.1 | Nivel de objeto y GearScore: panel de personaje e inspeccionar (nivel por objeto, borde de calidad, promedio, faltantes) y tooltips mejorados (**hecho, v1.16.0**) | Abrir C, inspeccionar a alguien y pasar el mouse por jugadores y objetos (**probado el 04/12: anda todo**) |
| 8.2 | BiS en el tooltip y ventana de lista BiS (datos de Bistooltip, MIT, para las 10 clases); resaltado del BiS en el botín del panel de jefes (**hecho, v1.17.0**) | Mirar objetos de tu lista y abrir `/fhud bis` |
| 8.3 | Spec de los demás en el tooltip; GearScore y spec compartidos por el canal del addon (**hecho, v1.19.0**) | En grupo con otro jugador con ForeverHUD |
| 8.4 | Marcos de jugador, objetivo y foco con el estilo dorado (reskin: vida en número y %, clase coloreada, objetivo del objetivo, auras propias resaltadas) (**hecho, v1.19.0**) | Pelear con objetivo y foco |

### Cómo quedó el 8.1 (v1.16.0)
- **Motor** (`UI\Gear.lua`): GearScore con la fórmula clásica de 3.3.5a (modificador por ranura, tablas para nivel mayor o menor a 120, épicos y legendarios, reliquias, Titan Grip y el ajuste del cazador), con colores por rango. Nivel de objeto promedio propio: las 17 ranuras (sin camisa ni tabardo), una vacía cuenta 0, un arma de dos manos sin mano izquierda cuenta doble y las reliquias no cuentan.
- **Panel de personaje (C) e inspeccionar:** nivel de objeto abajo de cada ícono en el color de su calidad, borde del ícono del mismo color, y un cuadro abajo del modelo con el promedio y el GearScore. En rojo arriba del ícono lo que falta (en nivel 80): E encantamiento, G gema, H hebilla; pasando el mouse lo dice completo. Encantables: cabeza, hombros, espalda, pecho, muñecas, manos, piernas, pies y armas (mano izquierda si es arma o escudo, a distancia solo cazador); anillos solo si sos encantador y huecos extra de muñecas y manos solo si sos herrero (solo para vos, de los demás no se sabe). Las ranuras de gemas salen de `GetItemStats` del objeto base (o del tooltip si no está).
- **Tooltips** (`UI\Tooltips.lua`): nivel de objeto en los objetos equipables (y opcional cuánto suman al GearScore), borde del color de la calidad; en jugadores, nombre y borde en el color de la clase y su GearScore y nivel promedio; "Objetivo: ..." ("¡VOS!" en rojo) que se actualiza mientras se mira; fondo oscuro con borde dorado.
- **Consulta de otros jugadores:** al pasarles el mouse a menos de 28 m (`CheckInteractDistance`), `NotifyInspect` de a uno con 1,5 s de pausa, fuera de combate por defecto; se guarda 10 minutos. No consulta si tu ventana de inspeccionar está abierta, para no cambiarle el jugador. Si un objeto no está en la caché, lo pide y reintenta.
- Páginas **Equipo** y **Tooltips** en la configuración; `/fhud equipo` (o `/fhud gs`) muestra tu resumen objeto por objeto, o el de tu objetivo.

### Cómo quedó el 8.2 (v1.17.0)
- **Datos para las 10 clases, no solo Pícaro:** las listas de Bistooltip son MIT, así que se pasaron todas (31 specs, fases PR, T7, T8, T9, T10 y RS según la spec; hasta 6 objetos por ranura: BiS y alternativas #2 a #6, más el encantamiento y las gemas recomendadas). `herramientas/bisgen.py` las convierte a `ForeverHUD_BiS/Data` con formato propio y nombres en español; la licencia va en `ForeverHUD_BiS/LICENSE-Bistooltip.txt`.
- **Addon aparte `ForeverHUD_BiS`** (LoadOnDemand): se carga la primera vez que mirás un objeto, al abrir `/fhud bis` o la página BiS.
- **Tooltip:** "BiS" con el ícono de cada spec y "BiS T9, T10 · #3 PR"; por defecto las specs de tu clase (tu spec primero), opcional solo tu spec o todas; con Alt, todas las clases. Los objetos de Horda y Alianza equivalentes (Prueba del Cruzado) cuentan como el mismo. Abajo "Cae de: jefe, instancia (dificultad)".
- **Dónde cae:** del botín de `ForeverHUD_Dungeons` (25 instancias, con dificultad y facción) y, para JcJ y fichas de T7, de `Loot_Sources.lua` de Bistooltip.
- **v1.17.1 (04/12), pedido del usuario con captura:** la ventana no decía de dónde salían las alternativas y no había T7 ni T8.
  - **T7 y T8:** la versión nueva de Bistooltip ya no los trae; salen de su versión anterior (`Bistooltip_wowtbc_bislists_old.lua`, mismo autor y licencia). Ahora las 31 specs tienen las 6 fases, menos Sangre (DPS), que no existía en la anterior.
  - **Origen:** se suman los hechos de AtlasLoot_WrathoftheLichKing (solo como referencia, texto propio): emblemas con su costo, conjuntos T7 y T8 con el jefe que da la ficha, T9 (emblemas de triunfo y trofeos, o Regalía del Gran Cruzado), T10 (emblemas de escarcha y Marcas de santificación), reputación con su nivel, JcJ (honor, arena e índice), Conquista del Invierno, botín de mundo y trash. Si un objeto sale de varios lados, se muestran todos. 2.524 de 2.752 objetos tienen origen (92%); faltan profesiones y misiones, que no están en las referencias.
- **v1.17.2 (04/12), pedido del usuario:** los 228 objetos sin origen se consultaron uno por uno en Wowhead (versión WotLK) y quedaron en `herramientas/wowhead_origen.txt`, que lee `bisgen.py`. Ahora el 100% tiene origen: profesión (herrería, peletería, sastrería, ingeniería, joyería, inscripción, alquimia), misión, vendedor (Yrma de Quel'Danas, Harold Winston de Dalaran), jefes y trash de TBC (las listas pre-banda traen objetos de La Fuente del Sol, Templo Oscuro, Karazhan...) y trash de mazmorras heroicas, Naxxramas y Ulduar. Los nombres de misiones, vendedores y jefes de TBC quedan en inglés (Wowhead no los da en español). Unos pocos se dedujeron de objetos vecinos de la misma serie (gafas de ingeniería, joyería de titanio, cinturones de Ulduar), marcados en el archivo.
  - **Ventana nueva:** clase (desplegable con color), spec (botones con ícono), fase (pestañas; las que no hay quedan grises), "tenés X de 15" en la barra de título; a la izquierda las 15 ranuras con el BiS y tilde si lo tenés o "#3" si tenés esa alternativa; a la derecha las 6 opciones de la ranura elegida, cada una con su puesto, ícono, nombre, nivel, si la tenés puesta o en bolsas/banco y su origen completo; abajo, el encantamiento y las gemas recomendados (con su tooltip). Se abre en la primera ranura donde no tenés el BiS.
- **Ventana `/fhud bis`:** clase, spec y fase (desplegables y botón "Mi spec"), una fila por ranura con el BiS, si lo tenés (puesto, bolsas o banco) o qué alternativa tenés, las 5 alternativas en íconos chicos (con tilde si la tenés) y dónde cae; arriba "tenés 6 de 15". Mouse: el objeto con el encantamiento y las gemas recomendadas; Shift+clic al chat, Ctrl+clic probador.
- **Reputaciones (v1.18.0, idea de Nemii, amigo del usuario):** botón **Reputaciones** en la ventana BiS. Para la spec elegida (todas las fases) junta los objetos que piden reputación y los arcanos de cabeza e inscripciones de hombros recomendados; una línea por facción con tu nivel ("estás en Honorable 3200/12000 · hasta Exaltado") y debajo cada objeto con su ranura, puesto ("BiS PR", "#3 T7"), tilde si lo tenés y el nivel que pide, en verde o rojo. Primero las facciones que te faltan; rueda del mouse para bajar. También en el tooltip y en el detalle de cada objeto ("Kirin Tor, Reverenciado: te falta (estás en Honorable)").
  - Datos: `ForeverHUD_BiS/Data/Reps.lua` (48 objetos, 7 facciones), de AtlasLoot (solo hechos) más los 7 arcanos e inscripciones a mano (AtlasLoot trae otros IDs para esos encantamientos).
  - Tus reputaciones se leen del panel de reputación (`GetFactionInfo`); los encabezados cerrados se abren un instante para leerlas y se vuelven a cerrar. Las facciones se buscan por nombre en español o en inglés, sin tildes ni artículo. Si una facción no se encuentra, dice "todavía no la descubriste".
- **Tu spec:** por el árbol de talentos con más puntos (de tu especialización activa); Sutileza usa la lista de Combate y Sangre la de tanque. Se puede fijar en la página **BiS**, junto con la fase.
- **Panel de jefes:** el botín BiS de tu spec dice "BiS T10" o "#3 T9" al lado (prefiere la fase elegida).
- **Pendiente:** origen de lo de emblemas, profesiones y conjuntos; la spec de los demás jugadores llega en el 8.3.

### Cómo quedó el 8.3 (v1.19.0)
- **Sin librerías:** al final no hicieron falta LibGroupTalents ni AceComm. La spec se lee con `GetTalentTabInfo(tab, true)` en el mismo `INSPECT_TALENT_READY` de la consulta de equipo (o de tu ventana de inspeccionar), y los mensajes son cortos, así que alcanza con `SendAddonMessage`.
- **Spec:** el árbol con más puntos de la especialización activa, con nombre en español por clase e ícono del árbol: "Spec: Combate 7/51/13" en el tooltip y en `/fhud equipo`.
- **Compartido (prefijo `FHUD1`):** `D:gs:ilvl:árbol:p1/p2/p3` al grupo o banda al entrar al mundo, cuando alguien entra al grupo, al cambiar de equipo o de talentos (como mucho uno cada 8 s). `Q` por susurro de addon pide los datos a un jugador del grupo que está lejos (al pasarle el mouse; una vez cada 30 s). Lo recibido se guarda 10 minutos como "compartido"; si ya lo inspeccionaste hace menos de 1 minuto, vale lo inspeccionado (tiene el detalle de cada objeto). Casilla "Compartir GearScore y spec con el grupo" en la página Equipo.
- Queda listo para el chequeo de roles de la etapa 8c (el mismo canal).

### Cómo quedó el 8.4 (v1.19.0)
- **`UI\UnitFrames.lua`**, página **Marcos**. Reskin de `PlayerFrame`, `TargetFrame` y `FocusFrame`: los marcos siguen siendo los de Blizzard.
- **Estilo dorado:** el arte (`PlayerFrameTexture`, `TargetFrameTextureFrameTexture`, `FocusFrameTextureFrameTexture`, y los brillos de descanso y de aggro que tienen su forma) queda con transparencia 0, así no importa que Blizzard le cambie la textura (élite, raro). Detrás de nombre y barras va un panel ForeverHUD y alrededor del retrato un marco dorado cuadrado; son hijos de UIParent un nivel debajo del marco (quedan debajo del retrato y los textos), siguen su transparencia y se ocultan con él (también si el modo mover lo oculta). "Élite", "Élite raro", "Raro" o "Jefe" arriba del retrato. En vehículo se ve el marco de Blizzard.
- **Textos:** vida y recurso propios sobre las barras (valor y %, valor, % o nada); el texto de Blizzard se oculta mientras se usa el propio. "Muerto" o "Fantasma".
- **Colores:** barra de vida y nombre del color de la clase en jugadores (también el nombre del objetivo del objetivo); se reaplican después de `HealthBar_OnValueChanged` y `UnitFrame_Update`.
- **Tus auras:** después de `TargetFrame_UpdateAuras`, borde dorado en los buffs y debuffs del objetivo y del foco lanzados por vos, tu mascota o tu vehículo.
- **Objetivo del objetivo:** activa la opción del juego `showTargetOfTarget`.
- **v1.19.1 (04/12), con captura del usuario:** el primer diseño no convenció (vida y energía del mismo amarillo en el pícaro, la franja de color de Blizzard detrás del nombre, retrato cuadrado separado, objetivo del objetivo con el arte de Blizzard). Se le mostraron tres bocetos y pidió A y B como opciones. Ahora hay un desplegable **Estilo**:
  - **A. Compacto:** panel dorado sin retrato (nombre y nivel arriba, vida de 18 px, recurso de 9 px), en el lugar del retrato y las barras de Blizzard.
  - **B. Retrato redondo:** retrato con aro dorado encimado sobre la punta de las barras, nivel en una placa abajo del aro, "Élite" arriba. Primeras texturas propias: `Media\Ring.tga` y `Media\RingBg.tga`, dibujadas con `herramientas/texturas.py` (adelanta parte de la 11b).
  - **C. Blizzard con mejoras:** lo de la v1.19.0 sin el panel dorado (números, colores, auras).
  - **Cómo:** en A y B el marco propio es hijo del de Blizzard (hereda su escala, transparencia y visibilidad, y el modo mover lo mueve igual); las partes visibles de Blizzard (arte, retrato, barras, nombre, nivel, fondo y franja) quedan con transparencia 0, pero el marco sigue recibiendo los clics y se siguen viendo auras, combos e íconos. La zona de clic se ajusta al marco propio (`SetHitRectInsets`, fuera de combate). El objetivo del objetivo (y el del foco) tienen su versión chica.
  - **v1.19.2 (04/12), con capturas de A y B:** entre la vida y la energía se veía el texto de recurso de Blizzard ("Energía 110/110"): `PlayerFrameManaBarText` y `PlayerFrameHealthBarText` no son hijos de las barras, así que se ocultan aparte (también los del objetivo y el foco). El usuario eligió el **A** como el que más le gusta.
  - **v1.19.3 (04/12), pedido del usuario:** números sobre la barra de recurso, para ver cuánto le queda a cada uno. Maná con valor y % ("8,2k / 10k 82%"; en B "8,2k 82%"), energía, ira y poder rúnico con el valor ("110 / 110"). Barra de recurso de 13 px en A (antes 9) y 10 px en B (antes 6). Casilla "Números sobre la barra de recurso". **En la 8b, los marcos de grupo y banda tienen que mostrar el maná igual** (lo pidió para ver el de los demás del grupo).
  - **Colores:** tu vida siempre verde; otros jugadores por clase (opcional); PNJ por reacción (rojo, amarillo, verde; gris si lo tocó otro). Recurso con los colores de Blizzard (`PowerBarColor`). Nombre por clase o por reacción, que se corta con "...". Nivel con el color de dificultad.

## 5b. HUD de banda

Un modo especial que se activa solo al entrar a una banda (o a mano con `/fhud raid`) y cambia según el tamaño del grupo (5, 10, 25, 40) y tu rol.

**Marcos de banda (estilo Grid/VuhDo, con el borde dorado):**
- Grilla compacta por grupo, coloreada por clase, con la vida que le falta a cada uno en número.
- **Borde rojo con aggro**, gris si está fuera de rango, y marcas de muerto, fantasma o desconectado.
- **Debuffs que vos podés limpiar** resaltados con el color del tipo (magia, maldición, veneno, enfermedad), según tu clase.
- Íconos del rastreador de auras (punto 2b) en cada integrante, como Alma debilitada, Mareas vivas, Señal de luz o Abstención.
- Íconos de rol (tanque, sanador, DPS) y de marca de banda.
- **Clic para curar** (click-casting): asignás hechizos a clic izquierdo, derecho, Shift+clic, etc. Se configura fuera de combate, que es lo que permite el juego.
- Layout más grande para sanadores y más chico para DPS, que se cambia solo según tu spec.
- Limitación del 3.3.5a: el orden y el tamaño de la grilla no se pueden cambiar en medio del combate (lo protege Blizzard). Se acomoda antes del pull.

**Cooldowns de la banda:**
- Quién tiene disponible y quién ya usó: Heroísmo/Ansia de sangre, Renacer (resurrección en combate), Supresión de dolor, Espíritu guardián, Mano de sacrificio, Guardián divino, Innervación, Secretos del oficio, Redirección y los muros de los tanques.
- Barras con lo que le falta a cada uno, leídas del registro de combate.

**Chequeo de buffs (antes del pull):**
- Quién no tiene frasco, comida, ni los buffs de clase (Reyes, Fortaleza, Marca de lo salvaje, Intelecto, etc.).
- Resumen del ready check: quién está listo, quién no respondió y quién está lejos.

**Info de la pelea:**
- Vida del jefe (leída del juego); la fase actual llega con el boss mod propio (etapa 13).
- Para sanadores: maná de los demás sanadores.
- Para tanques: lista de amenaza del jefe.

**Herramientas de líder:** botones de marcas de banda, pull timer propio y cuenta regresiva en el chat de banda.

### Etapa 8b: pasos

| Paso | Qué | Prueba en el juego |
|---|---|---|
| 8b.1 | Marcos de grupo y banda: grilla segura por grupo, vida que falta, maná con números, aggro, rango, muerto o desconectado, debuffs que podés limpiar, rol, marca de banda, tamaño por modo (5, 10, 25, 40) y para sanador, vista previa (**hecho, v1.20.0; probado el 05/12 con v1.20.1: anda bien**) | En grupo y en banda: entrar y salir gente, aggro, debuffs, rango; `/fhud banda prueba 25` |
| 8b.2 | Clic para curar (página propia), curaciones entrantes (LibHealComm-4.0) y auras de clase en cada integrante (Alma debilitada, Renovar, Señal de luz, Abstención, Escudo de tierra, Rejuvenecimiento...) (**hecho, v1.21.0**) | Curar en grupo con clics y ver las auras |
| 8b.3 | Cooldowns de la banda (Heroísmo, Renacer, Supresión de dolor, Espíritu guardián, muros...) leídos del registro de combate (**hecho, v1.22.0**) | En banda, con los cooldowns usados |
| 8b.4 | Chequeo de buffs antes del pull, resumen del ready check e info de la pelea (vida del jefe, maná de los sanadores, amenaza del jefe para tanques) (**hecho, v1.23.0**) | Antes de un pull y durante la pelea |

### Cómo quedó el 8b.2 (v1.21.0)
- **Primeras librerías cargadas** (decisión del 04/12, `meta-final.md`): `ForeverHUD\Libs` con LibStub, CallbackHandler-1.0 y LibHealComm-4.0 v1.6.6 (con ChatThrottleLib), copiadas de `libs-disponibles`, antes de `Core.lua` en el `.toc`. El usuario no instala nada aparte.
- **Clic para curar** (página **Clics**): un desplegable por combinación: clic, Shift, Ctrl y Alt con izquierdo, derecho y medio, más los botones 4 y 5. Opciones: Apuntar, Menú, Nada (macro vacía) o un hechizo del libro (submenú por pestaña, solo de ayuda y no pasivos; se guarda el ID del rango más alto y se usa el nombre del cliente). Se guarda en `raidframes.clicks` (`"shift-1" = "spell:17"`).
  - Se aplica como atributos de `SecureUnitButtonTemplate` (`shift-type1 = spell`, `shift-spell1 = nombre`), con `*type1 = target` y `*type2 = menu` de base. Los mismos atributos van escritos dentro del fragmento seguro `initialConfigFunction`, que se rearma al cambiarlos, así los botones creados en combate ya tienen los clics.
  - **Sugeridos para tu clase:** sacerdote, paladín, chamán y druida (curaciones, escudos y disipaciones en Shift/Ctrl/Alt y el clic del medio); solo los que el personaje conoce (`GetSpellInfo(nombre)`). No tocan el clic izquierdo ni el derecho solos. **Borrar todo** vuelve a apuntar y menú.
- **Curaciones entrantes:** `GetHealAmount(guid, ALL_HEALS, ahora + 3)` por el modificador de curación, como franja verde clara a continuación de la vida (sin pasar del máximo). Se actualiza con los avisos de la librería (empezó, cambió, se demoró, terminó) y con los eventos de vida.
- **Auras de tu clase** (arriba a la derecha, hasta 4, con espiral de tiempo y cargas): sacerdote Alma debilitada (de cualquiera, borde rojo), Escudo, Renovar, Rezo de alivio; paladín Señal de luz, Escudo sagrado, Abstención (de cualquiera, borde rojo); chamán Escudo de tierra, Mareas vivas; druida Rejuvenecimiento, Recrecimiento, Flor de vida, Crecimiento salvaje. Por ID con `UnitAura(nombre, filtro "PLAYER")`. La lista editable queda para el rastreador de auras (etapa 11). La marca de banda pasó arriba a la izquierda, al lado del rol.
- La ventana de configuración pasa a 600 px de alto (ya son 23 páginas).
- **v1.21.1 (05/12), pedido del usuario con captura de otro addon:** flecha hacia cada integrante, como la de VuhDo. Textura propia `Media\Arrow.tga` (punta de flecha dorada con borde oscuro, dibujada con `herramientas/texturas.py`), girada con `SetTexCoord` de 8 valores. Ángulo: posición en el mapa (`GetPlayerMapPosition`, con x ×1,5 porque los mapas de zona son 3:2) menos hacia dónde mirás (`GetPlayerFacing`). Metros con **LibRangeCheck-2.0** r112 (dominio público, ahora en `Libs`): el máximo del rango ("35") o "40+". Roja fuera de rango. Opciones: fuera de rango o con el mouse (por defecto), siempre o nunca, y los metros aparte. Se actualiza cada 0,1 s solo en los marcos que la muestran; el mapa se pone en tu zona cada 3 s si el mapa del mundo está cerrado. No anda donde el juego no da la posición del grupo.
- **v1.21.2 (05/12), pedido del usuario:** opción de vida "Actual / máxima" (13000/15000) en la página Banda; si el texto no entra en el ancho de la celda, se abrevia (13.0k/15.0k).
- **v1.21.3 (05/12), con captura del usuario:** "el diseño es raro" (nombre y vida centrados y encimados, el ícono de rol tapaba el nombre, texto blanco sobre el amarillo del pícaro), la distancia límite del rango estaba mal y en el clic para curar no aparecía Disipar magia.
  - **Celda:** nombre arriba a la izquierda, corrido después del ícono de rol si se ve; vida abajo a la izquierda, más chica; marca de banda arriba al medio, montada en el borde; flecha a la derecha con los metros a su izquierda; barra de vida un 22% más oscura que el color de la clase para que se lea el texto.
  - **Rango por hechizo:** "Fuera de rango según" (`raidframes.rangeSpell`): automático (`UnitInRange`, unos 40 m) o un hechizo del libro o escrito a mano; usa `IsSpellInRange` y, si el hechizo no sirve para ese jugador, vuelve al automático.
  - **Hechizos:** el libro lista todos los hechizos no pasivos (el juego no marca Disipar magia como "de ayuda", por eso faltaba) y hay "Escribir el nombre..." (ventanita del juego): si está en tu libro se guarda por ID, si no por nombre (`name:<nombre>`).
  - La página **Clics** pasa a **Clics y alcance**, con la flecha y los metros (salen de la página Banda).
- **v1.21.4 (05/12), con captura del usuario:** al escribir "secretos de oficio" salía "no encontré..." aunque el clic andaba. Ahora el nombre escrito se compara con el libro sin importar mayúsculas, tildes ni espacios de más, y se guarda con el nombre exacto del libro; si no está, se prueba `GetSpellLink(nombre)` y recién después se avisa, en amarillo, que se guarda igual y que revise cómo se escribe. Los hechizos del libro sin enlace (`GetSpellLink` por índice vacío) ya no se saltean: se guardan por nombre.
- **v1.21.5 (05/12), pedidos del usuario con capturas de VuhDo:**
  - **Bug del tamaño:** los deslizadores editaban "Banda de 25" aunque el usuario estuviera en grupo, así que no se veía ningún cambio. Ahora la página abre en el tamaño que estás viendo y dice "Ahora estás en: ...". "Cuánto" pasa a **"Escala"**.
  - **Página nueva "Banda: estilo"** (la página Banda quedaba llena): nombre y vida a la izquierda o centrados, tamaño de letra del nombre y de la vida (60% a 160%), `>>Nombre<<` con aggro (como VuhDo), segundos que le quedan a cada debuff y aura de clase en grande sobre el ícono (rojo en los últimos 3; se repasan cada 0,2 s), fondo de la barra y nombre del color del debuff que podés limpiar (como los colores de debuff de VuhDo).
  - **Clic inteligente** (como el Smart Cast de VuhDo): opción "Inteligente" en cualquier clic; arma una macro con `[target=mouseover]`: muerto en combate → Renacer o Reanimar aliado, muerto fuera de combate → tu resurrección, vivo → tu disipación (la primera que conozcas). Casillas Resucitar, Limpiar y Resucitar en combate, y botón "Ver" que muestra la macro.

- **v1.21.6 (05/12), con captura del usuario:**
  - **Aggro más visible:** marco rojo grueso que late (50% a 100%) encima del borde dorado de la celda, y la línea roja de arriba pasa a 3 px.
  - **Debuffs:** el pícaro no veía el veneno de Pocketcam porque solo se mostraban los debuffs que tu clase puede quitar. Nueva opción "Qué debuffs mostrar": automático (los tuyos o, si tu clase no quita ninguno, todos), solo los tuyos o todos.
  - **Clic inteligente automático** (no ocupa un clic): los clics con hechizo pasan a ser una macro `[target=mouseover,dead,combat] resurrección de combate; [target=mouseover,dead,nocombat] resurrección; [target=mouseover] hechizo`; el clic izquierdo que apunta también resucita fuera de combate. **Limpiar:** fuera de combate, si el jugador tiene un debuff que tu clase quita, el clic izquierdo de ese botón pasa a ser tu disipación para ese tipo (sacerdote: magia o enfermedad; druida: maldición o veneno...); en `PLAYER_REGEN_DISABLED` (lo último que permite el juego antes del combate) vuelve a lo normal. Se quita la opción "Inteligente" del desplegable (lo guardado de la v1.21.5 pasa a apuntar).

- **v1.21.7 (05/12), pedido del usuario (pícaro con ingeniería):** resucitar con objetos: Navaja del ejército gnómico (40772), Cables de arranque goblin XL (18587) y Cables de arranque goblin (7148), el primero que tengas en las bolsas. En el clic inteligente se usan donde la clase no tiene resurrección: fuera de combate en cualquier clic (también el izquierdo) y en combate en los clics con hechizo (`/use [target=mouseover,dead] item:ID` antes del `/cast`; el hechizo del clic pasa a `[target=mouseover,nodead]`). Opción de clic "Resucitar con Navaja gnómica o Cables" para ponerlo en un clic propio (útil para el pícaro en combate). Casilla "Navaja"; al cambiar las bolsas (`BAG_UPDATE`) se rearman los clics si aparece o desaparece el objeto.

### Cómo quedó el 8b.3 (v1.22.0)
- **`Combat\RaidCooldowns.lua`**, página **Banda: cooldowns**, `/fhud cds [prueba|reset]`.
- **24 cooldowns en 5 categorías** (Banda, Resurrección, Externos, Tanques, Utilidad), por ID con nombre e ícono del cliente; otros rangos (Renacer, Piedra de alma, Mano de protección) se reconocen por el mismo nombre. Recarga de base (los talentos y glifos que la bajan no se cuentan).
- **Quién los tiene:** por clase; los de talento (Supresión de dolor, Espíritu guardián, Marea de maná, Dominio de auras, Sacrificio divino, Último recurso, Sangre vampírica, Instintos de supervivencia) solo con la spec que corresponde (la propia por talentos, la de los demás desde la inspección o el canal del 8.3) o si se lo vio usar.
- **Registro de combate:** `SPELL_CAST_SUCCESS` (y `SPELL_RESURRECT`, contado una sola vez) de alguien del grupo o la banda. Las recargas en curso se guardan con `time()` en `raidcds.saved` y sobreviven a `/reload`.
- **Ventana** con el estilo de ForeverHUD: una fila por jugador y cooldown (ícono, nombre en el color de la clase, barra con lo que falta o "Listo" en verde, "muerto" en gris), ordenada por categoría, cooldown y primero los listos; filas máximas, ancho y escala configurables; opción de ver solo los que están en recarga. Tooltip con la recarga de base; Shift+clic avisa al grupo o la banda. Se muestra en banda (opcional en grupo); en el modo mover sin grupo muestra datos de prueba.
- Cada categoría y cada cooldown se prende o apaga por separado (Utilidad apagada por defecto).

### Cómo quedó el 8b.4 (v1.23.0)
- **`Combat\RaidCheck.lua`**, página **Banda: chequeo**, `/fhud chequeo [prueba]`.
- **Antes del pull:** ventana que se abre sola en `READY_CHECK` (opcional) o con el comando. Una fila por jugador al que le falta algo, con íconos: frasco o elixir (frascos por ID de WotLK, TBC y clásico; elixires por ícono), comida ("Bien alimentado" o ícono de comida) y los buffs de las clases presentes (Entereza, Marca/Don de lo salvaje, Intelecto arcano solo a quien usa maná, una bendición). Estado del ready check (`GetReadyCheckStatus`: Listo, No, ... sin responder), "lejos" si no está a la vista (`UnitIsVisible`) y Desc. Ordenada: primero los que no están listos. "Completos: X de N". Botón **Avisar** (al chat de banda, partido en mensajes de hasta 250 caracteres) y botón **Ready check**. Se cierra al entrar en combate. Usa los mismos datos que los recordatorios (6).
- **Ventana de pelea:** aparece al entrar en combate (o en `INSTANCE_ENCOUNTER_ENGAGE_UNIT`) en banda (opcional en grupo) y se va 5 s después de salir. Vida de `boss1` a `boss4` (o del objetivo si es jefe), maná de los sanadores (rol del 8b.1, el más bajo arriba; siempre / si sos sanador / nunca) y amenaza del primer jefe con `UnitDetailedThreatSituation` (top 5, ">" el que tanquea; siempre / si sos tanque / nunca). Se repasa cada 0,3 s.
- Las dos ventanas se ubican con el modo mover (con datos de prueba) y tienen escala.
- **v1.23.2 (07/12), pedido del usuario: "sacalo por completo, tampoco quiero ver qué le falta a cada uno".** Se borra el chequeo antes del pull entero (frascos, comida, buffs, "lejos", aviso al chat). El archivo pasa a ser **`Combat\RaidFight.lua`** (solo la ventana de pelea), página **Banda: pelea**, `/fhud pelea [prueba]`, datos en `raidfight`. **Decisión:** ForeverHUD no revisa los buffs ni el ready check de los demás (el chequeo de buffs del 5b queda descartado); los recordatorios propios (6) siguen.
- **v1.23.1 (05/12), pedido del usuario: "sacá lo del ready check".** Se quitan el estado del ready check en la lista, el botón Ready check y la apertura automática en el ready check: el chequeo se abre con `/fhud chequeo` o con el botón de la página. Queda frasco, comida, buffs y "lejos". El resumen del ready check del plan (5b) queda descartado.

### Opciones ordenadas (v1.24.0, pedido del 05/12 y del 07/12)
- Eran 27 páginas en una sola columna. Ahora la ventana (700 × 630) tiene **7 secciones** como pestañas arriba y, a la izquierda, solo las páginas de la sección elegida, con nombres más claros:
  - **General:** General, Pantalla y modo mover, Perfiles.
  - **HUD:** Vida y recurso, Pícaro, Cooldowns del HUD, Alertas, Procs.
  - **Combate:** Casteo y Patada, Casteos peligrosos, Amenaza, Medidor de daño.
  - **Interfaz:** Marcos, Barras y minimapa, Tooltips.
  - **Banda:** Marcos de banda, Estilo, Clics y alcance, Cooldowns de banda, Pelea.
  - **Mapas y equipo:** Mapas, Equipo y GearScore, BiS.
  - **Utilidades:** Vendedor, Recordatorios, Oro.
- **Buscador** arriba a la derecha: busca sin importar mayúsculas ni tildes en los títulos y en los textos y explicaciones de todos los controles (`C:Header`, `Text`, `Check`, `Slider`, `Color`, `Dropdown` con sus opciones y `Button` guardan su texto en la página); la primera búsqueda arma todas las páginas. La lista de la izquierda muestra las que coinciden (tooltip con la sección); Enter abre la primera; Escape o una pestaña vuelve a las secciones.
- Cada sección recuerda la última página abierta. `H.Config:Open("clave")` sigue andando y cambia de sección sola.
- **Regla para lo que venga:** cada página nueva va en el mapa de secciones de `Config.lua` (`PAGE_MAP`: sección, nombre corto y orden) o trae `section` y `short` en su `ConfigPages`. Si una sección pasa de 7 u 8 páginas, se parte.

### Cómo quedó el 8b.1 (v1.20.0)
- **`UI\RaidFrames.lua`**, página **Banda**, `/fhud banda [on|off]` y `/fhud banda prueba 5|10|25|40`.
- **Marcos seguros:** 8 `SecureGroupHeaderTemplate` (uno por grupo, `groupFilter`), con botones `SecureUnitButtonTemplate`: clic izquierdo apunta, derecho abre el menú del jugador (`UnitPopup`). El grupo 1 también muestra el grupo de 5 (`showParty`, `showPlayer`). El tamaño y los clics se ponen con un fragmento seguro (`initialConfigFunction`) al crear cada botón, así anda también si alguien entra en combate; lo visual lo dibuja ForeverHUD encima (`CallMethod` + revisión de los hijos cada 2 s fuera de combate). Se registran en `ClickCastFrames` para Clique.
- **Celda (estilo A):** panel oscuro con borde dorado; vida del color de la clase con el nombre arriba y lo que le falta abajo ("-3,2k"; también %, valor o nada); Muerto, Fantasma y Desc. en gris; barra de maná abajo con números (en grupo "8,2k 82%", en banda "82%"; opción todos los recursos o ninguno).
- **Estado:** borde del color del tipo si tiene un debuff que tu clase puede limpiar (con ícono, tiempo y cargas), rojo con aggro (`UnitThreatSituation` ≥ 2, más una línea roja arriba), blanco en tu objetivo; atenuado fuera de rango (`UnitInRange` o fuera de vista); ícono de rol (buscador de mazmorras, tanque principal o spec conocida por el 8.3) y marca de banda.
- **Tamaños:** uno por modo (grupo 124×46, banda de 10 88×42, de 25 74×36, de 40 62×30, con su barra de maná) y ×1,15 si sos sanador por tu spec. El modo sale de la cantidad de gente o del tamaño de la instancia. Grupos en columnas o filas; el grupo de 5 en columna o fila.
- **Datos por GUID:** los eventos de vida, recurso y auras se cruzan por GUID con los botones (sirve para `player` y `raidN`); integrantes, rango, amenaza y rol se repasan cada 0,2 s.
- **Blizzard:** los marcos de grupo (`PartyMemberFrame1-4`) pasan a un padre oculto mientras se usan los de ForeverHUD en grupo (opcional).
- **Modo mover:** elemento "Marcos de banda" (protegido: no se mueve en combate). Sin grupo, el modo mover muestra una banda de 25 de prueba; la vista previa usa celdas falsas con todos los estados (aggro, muerto, desconectado, fuera de rango, debuffs, marcas).
- **v1.20.1 (05/12), con captura del usuario:** el clic derecho daba error en `UnitPopup_HideButtons` ('ipairs' con nil): se le pasaba a `UnitPopup_ShowMenu` el desplegable que estaba abierto antes en lugar del que se inicializa, y el menú no encontraba su tipo. Ahora recibe el propio desplegable. En la captura los marcos del grupo de 2 se ven bien (color de clase, maná con números).
- **Probado (05/12):** en un grupo de 2 los marcos aparecen y el menú del clic derecho anda (v1.20.1). Un problema de ese día fue de instalación: el juego cargaba una copia vieja (v1.11.2).
- **A confirmar en el juego:** que el cliente cree los botones con el fragmento seguro y `CallMethod` (si no, se ven al rato por la revisión de hijos), y que el menú del clic derecho no dé error de taint.

## 5c. Panel de grupo y banda (estilo panel de líder)

Una ventanita chica con el estilo dorado, plegable hacia un costado de la pantalla, que aparece al estar en grupo o banda.

- **Encabezado:** cantidad de integrantes ("Grupo 4/5", "Banda 18/25") y un botón de información con el resumen de clases y roles.
- **Selector de perfil** de los marcos de banda: por ejemplo, Principal, Sanador o 25 jugadores.
- **Marcas de banda:** los 8 íconos (calavera, cruz, cuadrado, luna, triángulo, diamante, círculo, estrella) y un botón para quitar la marca. Un clic marca a tu objetivo. Clic derecho sobre un ícono: "marcar con el mouse encima".
- **Botones:**
  - **Ready check.**
  - **Chequeo de roles:** el 3.3.5a no tiene el chequeo de roles de las versiones nuevas. Se arma uno propio: pregunta el rol por el chat del addon a quienes usan ForeverHUD, y a los demás se les asigna a mano desde el panel.
  - **Convertir a banda** y volver a grupo.
  - **Bloquear o desbloquear** los marcos de banda para moverlos.
  - **Ocultar** los marcos de banda.
- **Extras del 3.3.5a:**
  - Pull timer propio y cuenta regresiva en el chat.
  - Dificultad de la banda (10/25, normal o heroico) y método de botín.
  - Asignar tanque principal y asistente principal, y dar asistente a un jugador.
- **Permisos:** en banda, marcar, hacer ready check o cambiar la dificultad requiere ser líder o asistente. Los botones que no podés usar quedan grises.
- **Diferencia con la captura:** las marcas en el piso (bengalas de mundo) no existen en 3.3.5a, así que no se incluyen.

### Cómo quedó la 8c (v1.25.0)
- **`UI\RaidLeader.lua`**, página **Banda > Panel de líder**, `/fhud lider [prueba]`, `/fhud pull [s]`, `/fhud roles [ver]`.
- **Panel** (estilo ForeverHUD, 214 px, plegable con clic en el título; se recuerda): "Banda 18/25" o "Grupo 4/5" (el máximo sale de la instancia o de la cantidad); tooltip del título con tanques, sanadores, DPS, sin rol, clases, dificultad y botín. Aparece en banda y en grupo (opcional: solo si sos líder o asistente). Se ubica con el modo mover.
- **Marcas:** 8 íconos y quitar; clic: `SetRaidTarget("target", i)`; clic derecho: `mouseover`. En banda, grises si no sos líder ni asistente.
- **Chequeo de roles:** `R?` por el canal `FHUD1` (el mismo del 8.3; `Gear.lua` ignora estos mensajes); a quien lo recibe le aparece una ventanita con tanque, sanador y DPS (marcado el de su spec) que se responde sola a los 20 s; la respuesta `R:<rol>` llega a todos. **Ventana Roles:** todos los del grupo con su rol (elegido, por spec o "sin responder") y tres íconos para ponerlo a mano. Los roles quedan en `H.RaidRoles` (por nombre, se borran al salir del grupo) y `Role()` de los marcos de banda los usa primero, así llegan a los marcos, los cooldowns y la ventana de pelea.
- **Pull timer:** "Pull en N s", 5 a 1 y "¡Pull!" en aviso de banda (si sos líder o asistente) o en el chat de banda o grupo, y en las alertas de pantalla propias; otro clic cancela ("Pull cancelado"). Segundos configurables (3 a 30). **Sin conexión con DBM** (regla del plan): es solo chat.
- **Botones:** Convertir a banda (`ConvertToRaid`; el 3.3.5a no tiene volver a grupo), Dificultad (`SetRaidDifficulty` 1 a 4 o `SetDungeonDifficulty`), Botín (`SetLootMethod`, maestro despojador = vos, y `SetLootThreshold`), Tanque principal (`SetPartyAssignment`/`ClearPartyAssignment` en tu objetivo), Asistente (`PromoteToAssistant`/`DemoteAssistant`), Ocultar o mostrar marcos de banda. Los que piden ser líder (o líder o asistente) quedan grises y lo dicen en el tooltip.
- **Fuera, por pedido del usuario:** ready check. **No existen en 3.3.5a:** marcas en el piso y volver a grupo. Lo de "selector de perfil" de los marcos y "bloquear marcos" lo cubren las páginas de Banda y el modo mover.

## 5d. Etapa 9: pasos

| Paso | Qué | Prueba en el juego |
|---|---|---|
| 9.1 | Nameplates con el estilo dorado: vida en número y %, nombre y nivel, combos encima del objetivo, borde por amenaza (con modo tanque), casteo chico con ícono y nombre (**hecho, v1.26.0**) | Pelear contra varios mobs con V prendido; ver combos, borde rojo al tener aggro y un casteo del objetivo |
| 9.2 | Botones de acción: borde dorado, rango y falta de recurso en color, atajos abreviados, números de cooldown (**hecho, v1.27.0**; el brillo de proc queda para la etapa 11) | Usar las barras en combate |
| 9.3 | Minimapa: borde dorado, cuadrado opcional, zoom con la rueda, zona, reloj y coordenadas, íconos en las esquinas (**hecho, v1.27.0**) | Mirar el minimapa y moverlo |
| 9.4 | Chat: borde, canales abreviados, links web para copiar, copiar el chat, colores de clase, canal fijo (**hecho, v1.27.0**) | Chatear y pegar un link |
| 9.5 | Ventanas de Blizzard con el estilo (motor de skins + lista por grupos) (**hecho, v1.27.0**) | Abrir cada ventana (C, P, N, L, O, J, profesión, vendedor, correo, logros, Esc) |
| 9.6 | Mapa del mundo: estilo, coordenadas, transparente al caminar, sistema de marcas `H.Map` y notas (**hecho, v1.27.0**) | M, grande y chico; `/fhud nota prueba` |

### Etapa 9 rehecha: un menú por paso (desde v1.29.0)

Regla: **el diseño de Blizzard no se toca** salvo que el usuario lo pida; en cada paso se propone una lista de plus para ese menú y el usuario elige cuáles van. El código del rediseño anterior (motor de skins, talentos con 3 árboles, panel de personaje con columna, profesiones anchas, comercio en dos columnas) queda en el addon, apagado, por si se quiere recuperar alguna parte.

| Paso | Menú | Estado |
|---|---|---|
| 9.R | Volver al aspecto de Blizzard con los plus prendidos | **hecho, v1.29.0** (falta probar) |
| 9.5a | Personaje (C): equipo, reputación, monedas | **terminado y probado, v1.32.5** |
| 9.5b | Hechizos, talentos y glifos (P, N) | **talentos terminados y probados, v1.32.5** (el usuario lo dio por cerrado el 09/12); libro de hechizos (opción C) sin pedir |
| 9.5c | Profesiones e instructores | **ventana más alta, v1.33.1** (cerrado así) |
| 9.5d | Misiones, diálogos y cartas | quedan como están (pedido del usuario el 09/12) |
| 9.5e | Social (amigos, hermandad, banda) | quedan como están (pedido del usuario el 09/12) |
| 9.5f | Buscador de grupo y JcJ | quedan como están (pedido del usuario el 09/12) |
| 9.5g | Vendedor, correo, subasta y comercio | quedan como están (pedido del usuario el 09/12) |
| 9.5h | Logros e inspeccionar | quedan como están (pedido del usuario el 09/12) |
| 9.5i | Menú Esc, opciones, atajos y macros | quedan como están (pedido del usuario el 09/12) |
| 9.5j | Minimapa, chat, botones y mapa del mundo | quedan como están (pedido del usuario el 09/12) |

**Cómo quedó el 9.R (v1.29.0):**
- Botones: `buttons.style` (apagado) separa el borde dorado y el ícono recortado; con el estilo apagado los botones de Blizzard igual tienen color por rango y recurso, atajos cortos y números de cooldown (`enabled`).
- Minimapa: `minimapskin.style` (apagado); sin estilo queda el minimapa de Blizzard con zoom con la rueda y coordenadas en texto debajo. Zona, reloj, cuadrado y + / - quedan como opciones del estilo.
- Chat: `chat.style` (apagado) separa borde, pestañas y caja de texto; canales cortos, colores de clase, links, canal fijo y copiar siguen. `hideButtons` vuelve a apagado.
- Ventanas (`skins.enabled`), talentos (`talents.enabled`), panel de personaje (`charpanel.enabled`) y mapa (`worldmap.enabled`): apagados. Coordenadas, notas y marcas del mapa siguen.
- `MigrateLook` en `Core.lua` hace el cambio una sola vez (también al copiar un perfil viejo).

**Cómo quedó el 9.5a (v1.30.0):** pedido del usuario el 09/12: "tiene que mostrar GS e IL, las estadísticas se tienen que ver claras, cada ítem tiene que mostrar IL y GS como teníamos antes (aura de color y encima el IL), y un botón para el BiS".
- `CharacterPanel.lua`: `charpanel.side` (prendido) = columna a la derecha del panel de Blizzard, con el marco de los cuadros de diálogo (`UI-DialogBox-Border`), etiquetas doradas y valores blancos: nivel de objeto (color por nivel) y GearScore (color del rango), atributos, y una de las mejoras por vez (cuerpo a cuerpo, distancia, hechizos, defensa; la de entrada sale de la clase y la rama). El cuadro de estadísticas y el modelo de Blizzard no se tocan. `charpanel.enabled` sigue siendo el rediseño de la v1.28 (apagado).
- `charpanel.bisButton`: botón "BiS" (plantilla de Blizzard) al lado de los botones de girar el modelo; abre la lista BiS (`/fhud bis`).
- **v1.30.1** (captura del usuario del 09/12: "que no se sobreponga la vida del grupo, reubicar el botón de BiS, sacar las estadísticas para que no salgan los mismos datos 2 veces, y al poner el cursor encima de los stats que me diga las especificaciones"): la columna va en estrato `HIGH` (los marcos de grupo la tapaban); botón "Lista BiS" abajo de la columna; `charpanel.hideBlizzStats` (prendido) esconde el cuadro de estadísticas de Blizzard y el modelo crece a 302; el recuadro de nivel y GearScore de `Gear.lua` no se dibuja en tu panel si está la columna; tooltip por fila: un marco invisible con `StatFrameTemplate` del tamaño de la fila, llenado con la función de Blizzard (`PaperDollFrame_SetStat`, `SetDamage`, `SetRating`, `SetSpellBonusDamage`...), y se corre su `OnEnter`; si falla, tooltip propio. Filas de 13 px para que entre el botón.
- **v1.30.2** (el usuario: "está espectacular, ¿podemos hacer que se pliegue el menú?"): botón de flecha (`UI-SpellbookIcon-PrevPage/NextPage`) arriba a la derecha del panel, debajo de la X; `charpanel.collapsed` guarda el estado. Plegada: se esconde la columna, vuelve el cuadro de estadísticas de Blizzard y el botón Lista BiS pasa arriba a la derecha del modelo. La columna además fija su estrato `HIGH` y nivel 40 al mostrarse (en la captura los marcos de grupo seguían encima), y el título "Nivel de objeto y GearScore" pasa a "Nivel y GearScore" (se salía del borde).
- **v1.31.1** (captura del panel plegado: "es rara la versión plegada"): la flecha y el BiS ya no van dentro del panel. La flecha es una pestañita (fondo de tooltip, borde dorado) colgada del borde derecho: del panel cuando está plegada y de la columna cuando está abierta. Plegada, el BiS es otra pestañita "BiS" debajo de la flecha; abierta, sigue el botón "Lista BiS" abajo de la columna.
- `Gear.lua`: `gear.itemGS` = GearScore de cada objeto arriba del ícono (color del rango, escalado x17); el nivel sigue abajo y el borde de calidad (aura) igual; los avisos E/G/H pasan al medio del ícono.

**Cómo quedó el 9.5b, talentos (v1.31.0):** desde esta etapa se muestran maquetas antes de programar. El usuario vio tres (A: franja arriba de la ventana; B: columna como la del personaje; C: libro de hechizos con buscador) y eligió la B.
- `TalentSide.lua` (nuevo, `talentside`): columna a la derecha de `PlayerTalentFrame` con el marco de Blizzard, estrato `HIGH`, plegable con la flecha (`collapsed`). Secciones: Specs (nombre por rama con más puntos, "14 / 57 / 0", clic en la inactiva = `SetActiveTalentGroup`), Glifos de la spec activa (mayores primero, "Vacío" en rojo, "Bloqueado" en gris, tooltip `GameTooltip:SetGlyph`), Builds guardadas por clase (`builds[CLASE]`, máx. 6, rangos como dígitos por rama separados por "-"; clic = carga en la vista previa con `AddPreviewTalentPoints` por fila y columna, varias pasadas; necesita puntos libres y se confirma con Aprender; clic derecho = borrar con confirmación). Botón "Guardar build actual" abajo (pide nombre; si existe, la actualiza).
- Las pestañas de spec de Blizzard (`PlayerSpecTab1`, las demás cuelgan de esa) se corren al borde derecho de la columna y vuelven a su lugar al plegarla.
- **v1.31.2** (captura: "pasa algo parecido acá con la flecha, la cambiaría de lugar y podría ser más estética"): la flecha de la columna de talentos pasa a ser la misma pestañita colgada que la del personaje, debajo de la última pestaña de spec de Blizzard (si no hay, a la altura de arriba del borde).
- **v1.31.3** (captura de las dos ventanas: "no me convence la flecha; no pondría el botón BiS cuando el menú está plegado"): en las dos ventanas el plegado pasa a ser el botón de Blizzard de achicar/agrandar (`UI-Panel-SmallerButton` / `UI-Panel-BiggerButton`, como el del mapa), pegado a la izquierda de la X. Con la columna plegada no hay botón BiS (solo está abajo de la columna abierta).
- **v1.31.4** (el usuario no veía el botón: "¿cómo se abre el menú?"): las rutas de textura del botón de plegar estaban con barras simples (`"Interface\Buttons\..."` quedó sin escapar al generar el código) y el botón salía invisible. Arreglado en los dos archivos; si el cliente no tuviera `UI-Panel-SmallerButton/BiggerButton`, usa las flechas del libro de hechizos.
- **v1.31.5**: el botón de plegar prueba si la textura existe (`SetTexture` en una textura oculta devuelve nil si falta) y si no usa las flechas del libro; en la ventana de talentos se vio bien, en el personaje el usuario no lo veía. Nuevo `/fhud columna` (pliega o abre las dos columnas). Al cambiar de spec (`ACTIVE_TALENT_GROUP_CHANGED`) la ventana de talentos pasa sola a la spec activa con un clic en su `PlayerSpecTab` (Blizzard se quedaba mostrando la otra con "Activar estos talentos"). Filas de spec sin "(clic: cambiar)" (se cortaba; queda en el tooltip), nombres de glifo con mayúscula inicial, "Sin builds guardadas.".
- **v1.31.6** (capturas: el botón de plegar desapareció en las dos ventanas y las pestañas de spec quedan detrás de la columna): el botón dibuja sus propias texturas (`UI-Panel-SmallerButton/BiggerButton`, Up y Down) en vez de `SetNormalTexture`, sin la prueba de la 1.31.5, en estrato `HIGH` nivel 100. Las pestañas de spec van en `HIGH` nivel 90 con la columna abierta (vuelven a su estrato al plegar) y se reubican en cada actualización de la columna, porque Blizzard las vuelve a acomodar.
- **v1.31.7** (captura: el botón sigue invisible, pero con el mouse encima se ve su brillo y su tooltip, o sea que está ahí sin textura; las pestañas de spec quedaron encima de la columna pero en el borde izquierdo): el botón vuelve a `SetNormalTexture`/`SetPushedTexture` (lo que se vio en la 1.31.4) y se dibuja dentro de un `pcall` que avisa en el chat si falla. Pestañas de spec: Blizzard reubica la primera visible contra el borde de la ventana en cada actualización; un `hooksecurefunc(tab, "SetPoint")` la pasa al borde de la columna cuando está abierta y guarda su lugar original para cuando se pliega.
- **v1.32.0**: el cliente del usuario no tiene `UI-Panel-SmallerButton/BiggerButton` (el botón respondía al mouse pero sin dibujo). Se mostraron 4 maquetas (botón rojo «, flecha dorada redonda, pestaña con ícono, barrita) y eligió la 4. `Fold.lua` (nuevo): `H:FoldButton` = "«" dorado (texto) arriba a la derecha de la columna abierta; `H:FoldBar` = barrita de 30 px con el marco de diálogo de Blizzard (borde 16), "»" y el nombre en letras apiladas ("ESTADÍSTICAS" / "SPECS Y GLIFOS"), clic en toda la barrita la abre. Solo usa marco de diálogo y texto. Se sacó el botón al lado de la X. El contenido de las columnas baja 8 px para dejar lugar al «. Las pestañas de spec siguen a la columna o a la barrita.
- **v1.32.1** (error de Lua del usuario: `CharacterPanel.lua:396: attempt to call upvalue 'SetCollapsed'`): `Fold.lua` era un archivo nuevo y WoW 3.3.5 no carga archivos nuevos del .toc con /reload, solo al reiniciar el juego, así que `H:FoldBar` no existía. El código pasó al final de `Talents.lua` (archivo que ya existía) y se sacó `Fold.lua`. **Regla:** no sumar archivos nuevos al .toc salvo que haga falta; si se suma uno, avisar al usuario que reinicie el juego.
- **v1.32.2** (captura: la barrita de talentos se ve bien, pero las pestañas de spec quedaron lejos, donde estaba el borde de la columna abierta): las pestañas se anclan siempre a `PlayerTalentFrame` con el desplazamiento de la columna o de la barrita (no a la columna, que se esconde), y se vuelven a ubicar 0,05 s después de abrir la ventana.
- **v1.32.3** (recorte de la barrita: "emparejalo y hacé que el botón sea más pequeño"): la barrita ya no ocupa todo el alto: 24 px de ancho, alto justo para "»" y las letras (fuente 9), arriba a -50 del borde superior de la ventana. Plegada, la primera pestaña de spec va pegada al borde derecho de la barrita y a su misma altura.
- **v1.32.4** (el usuario marcó con recuadros blancos dónde quiere las pestañas de spec: pegadas a la derecha de la barrita, desde su borde de arriba; estaban mucho más abajo): `Follow` leía `bar` antes de que se declarara el `local` (quedaba como global nil). Ahora `fold, bar` se declaran arriba y la primera pestaña se ancla a la barrita (plegada, `TOPRIGHT` -1, +2) o a la columna (abierta, -6, -40), elegido por `DB().collapsed`. Revisar siempre con `luac -l` que no queden lecturas globales de variables locales.
- **v1.32.5**: aclaración del usuario: los recuadros blancos no eran una marca, eran el hueco de donde recortó las pestañas en Paint para mostrarlas más abajo. Lo que quería: con la columna plegada, las pestañas de spec **debajo** de la barrita, alineadas con su borde izquierdo (`TOPLEFT` a `BOTTOMLEFT` de la barrita, +2, -22). Abierta, siguen al borde derecho de la columna.
- La opción C (libro de hechizos con buscador, solo último rango y aviso de lo que falta entrenar) queda para cuando el usuario la pida.

**Cómo quedó el 9.5c, profesiones (v1.33.0):** maquetas A (datos en la lista), B (columna), C (ventana más alta) y D (instructor con filtro y aprender todo); el usuario pidió maquetas más grandes y eligió la A.
- `TradeSkill.lua` (nuevo, `tradeskill`; archivo nuevo = reiniciar el juego): `hooksecurefunc("TradeSkillFrame_Update")` y en cada fila de receta (`TradeSkillSkill1..8`, índice con `GetID`) un texto a la derecha: el cooldown que falta (`GetTradeSkillCooldown`, en rojo) o el costo de los materiales comprados a un vendedor. El nombre se acorta si no entra. Blizzard ya muestra `[n]` (cuántas podés hacer).
- Precios: WoW no da el precio de compra sin el vendedor abierto; en `MERCHANT_SHOW/UPDATE` se anota `precio / cantidad` de lo que se paga con oro en `tradeskill.prices[itemID]` (cuenta entera). Si falta el precio de algún material, la receta no muestra costo.
- **v1.33.1** (el usuario: "hiciste cambios con los que el juego ya cuenta; lo único que buscaba era que se pueda ver todo más claro, menos compacto"): error de las maquetas, se marcaron como nuevas cosas de Blizzard (`[n]`, buscador, "Tengo materiales", cooldown en el detalle). Se sacó todo lo de la A (costo y cooldown en la lista, precios de vendedor). Ahora `tradeskill.tall`: la ventana de Blizzard 144 px más alta: la lista pasa de 8 a 13 filas (se crean `TradeSkillSkill9..13` con `TradeSkillSkillButtonTemplate` y se sube `TRADE_SKILLS_DISPLAYED`), la barra horizontal y el detalle bajan 80, el detalle crece 64, Crear y Salir bajan 144; el hueco entre las esquinas de arriba (256) y las de abajo se rellena con la franja 236-250 de `UI-ClassTrainer-TopLeft/TopRight`. **Regla para maquetas:** antes de marcar algo como nuevo, revisar en la fuente de Blizzard 3.3.5 que el juego no lo tenga.
- Fuente de Blizzard 3.3.5 para consultar: repo `wowgaming/3.3.5-interface-files` (FrameXML y Blizzard_*).

### Etapa 10: mapa del mundo con misiones (estilo Mapster + Questie)

Pedido del usuario el 09/12: del 9.5c al 9.5j quedan como están; lo próximo es el mapa del mundo "con las misiones, muy similar a Mapster y Questie". Le molestaban las franjas negras del mapa grande y el botón suelto del chico. Dibujó en Paint su diseño: mapa arriba a la izquierda, misiones a la derecha (en recuadros), abajo a la izquierda casillas de objetos y la recompensa, abajo al centro la descripción. Eligió la opción 3 (Questie completo) y pidió que el mapa grande y el chico sean uno solo y que se pueda usar caminando. Base de datos: **pfQuest** (versión 3.3.5, con nombres en español, licencia MIT; Questie-335 es GPL). Maqueta aprobada: `Maqueta mapa.html` (hecha con su captura).

| Paso | Qué | Estado |
|---|---|---|
| 10.1 | Un solo mapa en ventana con la vista de misiones de Blizzard (es casi su dibujo), sin fondo negro, movible, Ctrl + rueda para el tamaño, deja caminar | **hecho, v1.34.0** (falta probar) |
| 10.2 | Base de datos de misiones en un addon aparte (LoadOnDemand), como el BiS: **Questie-335** en vez de pfQuest | **hecho, v1.35.0** |
| 10.3 | En el mapa: ! para tomar, ? para entregar, puntos de los objetivos, con tooltips | **hecho, v1.35.0** (falta probar) |
| 10.4 | Ventana propia con la maqueta B2, lista propia, minimapa, filtros y tooltips | **hecho, v1.36.0** (falta probar) |
| 10.5 a 10.7 | El resto de las funciones de Questie (tabla en 10.4) | |
| 10.9 | Guía tipo wiki en el registro de misiones (L) | v1.42.0 dentro del registro de Blizzard; **v1.43.0: ventana propia con el estilo del mapa** (falta probar) |

**Retomar en chat nuevo:** leer el 10.4; `docs/traspaso-mapa.md` describe la v1.35.2 y ya está resuelto en la v1.36.0.

**10.4 (v1.36.0): ventana propia y maqueta B2.** El usuario vio las maquetas A (zonas de todas), B (número, y zona de la elegida) y C (ícono por grupo), eligió la B y pidió los puntos de cada PNJ como Questie con un color por misión; de las dos variantes eligió la **B2: puntos solo de la misión elegida**. También pidió "exactamente las mismas funciones que Questie" (tabla abajo).
- **Versión que le gustaba:** la 1.34.0 ("el diseño me gusta"). Se rehízo esa disposición con marco propio.
- **`WorldMap.lua`:** se parte de la vista *chica* de Blizzard (`WORLDMAP_WINDOWED_SIZE`, 0,573), que ya es ventana, y se le pone encima `M.win` (902 x 640, paneles `list`, `items`, `desc`). El mapa queda en 0,573 porque la flecha y el grupo se calculan con esa escala; el tamaño es `mapScale` de toda la ventana (0,95) y la posición `mapPos`. `WorldMapBlobFrame` (zonas del servidor) se saca del mapa una sola vez: está protegido y trababa el mapa en combate. `HideBlizzard` vuelve a esconder lo que Blizzard muestra en cada actualización.
- **Zona sombreada (`M:DrawZone`):** celdas de 6 a 25 según el tamaño, tiras de color parejo con borde, hasta 900 texturas.
- **`QuestPins.lua` (reescrito):** estado por mapa (`State`), selección, marcas, lista, objetivos, recompensa, descripción, minimapa y tooltips de bichos, objetos e ítems (no repite los títulos que ya ponga el juego). `allDots` prende los puntos de todas (B1).
- **Por qué faltaban los !:** (1) `GetQuestID` no existe en 3.3.5, así que al entregar no se marcaba como hecha y no aparecía la siguiente: ahora se busca por título; (2) si el servidor no contesta `QueryQuestsCompleted` se esconde todo lo que tiene previa: ahora reintenta, avisa en el chat y usa la última lista guardada (`done`); (3) las de nivel bajo estaban ocultas sin decirlo: casilla "De nivel bajo" en la ventana; (4) las misiones de zonas plegadas en el registro no se leían: se despliegan un instante.
- **Base regenerada:** más textos (600), sin cortar letras con tilde, y campo 21 con reputación, siguiente, madre, nivel máximo, hechizo, lugares de explorar y objetivos extra; `maps` (tamaño en metros, para el minimapa) y `factions`.
- **Simulador:** se probó fuera del juego con marcos simulados y toda la base. Falta probar en el juego.

- **v1.36.1 (probada la 1.36.0 en el juego, 10/12; el servidor manda 562 misiones hechas):** (1) "no me anda ningún botón que abra un menú": causa sin confirmar (los desplegables de Blizzard comparten una sola lista y `WorldMapFrame_UpdateMap` la cierra); continente, zona y piso usan ahora un menú propio (`TakeMenu`/`OpenMenu`), y `/fhud menus` anota en el chat quién abre y quién cierra los menús del juego, por si pasa en otro lado. (2) Sin zona sombreada (quedaba cuadrada y, con puntos sueltos, un recuadro en cada uno): se sacó `DrawZone`. (3) El fondo del tooltip quedaba detrás del mapa (`SetFrameStrata` de la ventana arrastra a sus hijos): se vuelve a `TOOLTIP`. (4) Los ! celestes y grises se veían verdes: primero `SetDesaturated`. (5) Título a todo el ancho, con el nivel debajo.

**10.5 (v1.37.0): ayudas** (el usuario probó la 1.36.1: "anda perfecto, seguí con lo que sigue"). Todo en `QuestPins.lua` (tabla `X`, opciones `questhelp`, página "Misiones: ayudas"); la marca de las placas la dibuja `Nameplates.lua` con `H.QuestPlateMark`.
- Apagado de entrada lo que actúa o escribe por el usuario: aceptar, entregar, rechazar compartidas y avisar al grupo. Prendido: sonidos (completa y objetivo), compañeros, nameplates y aviso propio de objetos que empiezan misión.
- Aceptar y entregar: Mayús lo frena mientras dure la charla; nunca elige recompensa ni paga; excluye la lista de Questie (escoltas, canjes), JcJ y repetibles que no sean diarias; freno si la misma misión vuelve enseguida (`Again`).
- Compañeros: mensajes de addon `FHUDQ` solo en grupo de 5 (`S;id:a/b,...`, `C` completa, `X` fuera, `Q` pide todo).
- No se hizo: ícono en el marco de objetivo (hay tres estilos de marco; ver si lo pide).

- **v1.37.1** (el usuario: "cada vez que mato un enemigo me da un tirón, solo con enemigos de misión; lo demás anda bien"): con cada baja se recalculaba todo, y si había zonas plegadas en el registro se desplegaban y plegaban (Blizzard redibuja el seguimiento en cada una). Ahora un cambio de número se anota en el lugar, sin recalcular; terminar un objetivo recalcula solo tus misiones (`DirtyOwn`), y tomar o dejar una, también las disponibles (`Dirty`). Las zonas plegadas se despliegan solo si hace falta (`WithOpenLog`); su avance sale de `UI_INFO_MESSAGE`. La reputación solo cuenta al cruzar un valor que pide alguna misión. En el simulador, 15 bajas: de 159 ms a 5 ms.

**10.6 (v1.38.0): pestañas Ahora / Toda la zona / Buscar / Diario** (maqueta "opción 1", elegida por el usuario; la 1.37.1 probada: "no hubo tirones"). Todo en `QuestPins.lua`, tabla `T` dentro de un bloque `do ... end` (el archivo llegó al tope de 200 locales de Lua: lo nuevo va en bloques o tablas). `T.other` = lo elegido en esas pestañas (misión, PNJ, objeto o ítem); con `T.other` no corre `CheckSelection`. `T.Status(id)` devuelve estado, motivo y previas que faltan.
- **Zona:** la base trae `zones` (área de Questie → mapa) y `zoneNames` (nombre en español). Las repetibles no cuentan para el total; lo que no es para el personaje no aparece. Si no cambió nada, la lista no se redibuja (`T.drawn`).
- **Buscar:** desde 3 letras, sin tildes ni mayúsculas, o por número; 40 por grupo. `/fhud buscar texto`.
- **Diario:** `db.quests.diary`, hasta 600 entradas, se muestran 200; anota desde esta versión (aceptadas, entregadas, abandonadas, niveles y notas).
- Falta probar en el juego.

**10.7 (v1.39.0): botón "Lugares" y rutas** (maqueta "A", elegida por el usuario; la 1.38.0 probada: "anda todo bien"). La base (`Npcs.lua`) trae `towns` ([mapa] = máscara, pnj, x, y, facción, clases; de a 6) y `routes` ([pnj][mapa] = caminos), sacados como Questie (`npcFlags`, `ClassTrainers.lua`, `Mailboxes.lua`); los PNJ de lugares se suman a `npcs`. En `QuestPins.lua`, bloque `do` aparte: proveedor `places` (íconos de rastreo de Blizzard, agrupados a 40/1000 por campamento, con número), `T.Routes` dentro de `Pins` (claritas: dadores de los ! y objetivos de la elegida; roja con flechas: el PNJ elegido en Buscar) y el menú con casillas (`db.quests.places`). `WorldMap.lua`: los puntos aceptan `rot` (flecha girada). Sin íconos en el minimapa: el juego ya los marca con el rastreo.
- Falta probar en el juego (sobre todo que se vean los íconos `Interface\Minimap\Tracking\*`).

- **v1.39.1** (el usuario, con captura de Tundra Boreal: "íconos más pequeños y en la posición real, no en línea; el camino de un PNJ que sea una línea, no puntos; algo para hacer zoom en el mapa"): cada PNJ en su lugar (11 px, sobre un círculo de 15), uno por PNJ con prioridad vuelo > posada > buzón > banco > subasta > clase > profesión > establo > reparar > vendedor, juntando solo los del mismo tipo a menos de 8/1000 (con número). Rutas con `DrawRouteLine` de `TaxiFrame.lua` y la textura `TaxiFrame\UI-Taxi-Line` (el proveedor devuelve `{ line = {x1, y1, x2, y2}, width, color }`). Zoom: `WorldMapDetailFrame` y `WorldMapButton` pasan a un marco (`zc`) que es hijo de un ScrollFrame (`ForeverHUDMapClip`) del tamaño del mapa; rueda (x1,25 hacia el cursor), botones + y -, hasta x4, arrastrar con el izquierdo (si se movió no cuenta como clic: se envuelve el `OnMouseUp` de Blizzard), vuelve a x1 al cambiar de mapa. La flecha del jugador se recoloca con `PositionWorldMapArrowFrame` (y se esconde si queda fuera de lo que se ve). `M.K()` da el factor de tamaño con escala y zoom. Falta probar en el juego.

- **v1.39.2** (el usuario: "cuando hago zoom se va el mapa; se sale del recuadro solo la flecha; las líneas se ven muy raras, casi no se ven"; lo demás anda): con x1,5 el mapa quedaba corrido y sobraba fondo abajo a la derecha: el rango del ScrollFrame viene con el zoom y `SetHorizontalScroll` toma unidades del marco de adentro (sin zoom); ahora se desplaza `ox * ancho` sin usar el rango. La flecha se escondía con esa cuenta mal. Línea propia `Media\Line.tga` (franja blanca de 30 de 32 px, como espera `DrawRouteLine`): la de los vuelos se veía punteada. **Archivo nuevo: hay que reiniciar el juego.**

**10.8 (v1.40.0): Recolección** (maqueta "A", botón aparte, y también en el minimapa, elegido por el usuario; la 1.39.2 probada: "anda todo bien"). `Objects.lua` trae `gather = { types = { clase, ítem, nivel, nombre }, nodes = { [mapa] = { { x, y, tipo, tipo... } } } }`: 113 tipos y ~21300 lugares de objetos de Questie, reconocidos por su nombre en inglés (tablas `ORES`, `HERBS`, `CHESTS` y " School" en `build.lua`); el nombre en español sale del ítem (menas y hierbas). En `QuestPins.lua`, bloque `do` aparte: proveedor `gather` (ícono del ítem, 11 px), menú con casillas por clase y por tipo del mapa, "solo lo que puedo juntar" (lee Minería/Herboristería/Pesca de `GetSkillLineInfo`), anotar lo que juntás (`UNIT_SPELLCAST_SUCCEEDED` de Minería o Herboristería y después `LOOT_OPENED`: el tipo sale del ítem; `db.quests.gathered`) y `T.MiniGather` en `MiniBuild` (el minimapa ahora muestra hasta 200 cerca). Falta probar en el juego.

- **v1.40.1** (captura de Corona de Hielo: el mapa tapado de íconos de saronita): íconos de 9 px y uno cada ~14 px de pantalla (primero los que juntaste); con zoom aparecen los demás (x1: ~100 de 323, x4: casi todos).

- **v1.40.2** (el usuario: "que en el minimapa solo aparezca si realmente está"): ningún addon de 3.3.5 puede saber si una veta está de verdad (solo el rastreo del juego). En el minimapa: los tipos con su rastreo prendido (`GetTrackingInfo`: minerales, hierbas, tesoros, pesca) no se dibujan, así quedan solo los reales del juego; lo juntado hace menos de 5 min no aparece. `MINIMAP_UPDATE_TRACKING` rearma el minimapa.

- **v1.41.0** (el usuario: "¿podés especificar cuándo una misión es de mazmorra, banda, élite, etc.?"): la base trae `tags` (de `Compat/QuestTag.lua` de Questie-335: 1 élite, 41 JcJ, 62 banda, 81 mazmorra, 82 evento, 83 legendaria, 84 escolta, 85 heroica, 88/89 banda de 10/25). `T.Tag(id, oscuro)` agrega "(Mazmorra)" con color a los títulos de la lista (colores oscuros, sobre el pergamino), a los tooltips (`QuestLine` y los demás, claros) y al renglón "Nivel N · Mazmorra · ..." del detalle.

- **v1.41.1** (el usuario: "faltó diaria"): `T.Period` lee las marcas de la misión (4096 diaria, 32768 semanal) y se suman al tipo: "(Heroica, Diaria)".

**10.9 (v1.42.0): guía tipo wiki en el registro de misiones** (pedido del usuario el 10/12: "un registro de misiones que sirva como wiki, para ayudar a jugadores nuevos"; aclaró que el mapa no se toca, solo el registro de Blizzard). Maquetas: A (pestañas Mis misiones / Guía abajo), B (columna plegable al lado) y C (la guía dentro de la misma lista); eligió la **C**.
- `UI/QuestGuide.lua` (nuevo, `questguide`; **archivo nuevo = reiniciar el juego**). El registro de Blizzard no se toca salvo el alto de su lista: con la guía abierta, `QuestLogScrollFrame` se achica a tus filas (2 a 8) y abajo va la barra "Guía" (+/-, buscador) y una lista propia (`FauxScrollFrame`, filas con `QuestLogTitleButtonTemplate`, mismo aspecto). Cerrada, queda solo la barra. Las filas de Blizzard que quedan debajo del alto nuevo se esconden (`ClipBlizzard`, en un `hooksecurefunc("QuestLog_Update")`; también `QuestLogScrollFrame.update` pasa por el enganche).
- **Por qué no en las filas de Blizzard:** se probó en papel sumar filas después de la última misión, pero `QuestLog_Update` llama a `HybridScrollFrame_Update` con `GetNumQuestLogEntries` y la barra se recorta en cada actualización (vuelve arriba o salta al final). Con una lista propia abajo no hay que pisar nada de Blizzard.
- **Página:** `ScrollFrame` propio en el lugar del detalle (`TOPRIGHT -32,-77`, 298x333), con las fuentes del detalle (`QuestTitleFont`, `QuestFont`). Mientras se ve la página: el detalle de Blizzard se esconde (`QuestLog_UpdateQuestDetails` enganchado), Abandonar/Seguir/Compartir se apagan (`QuestLogControlPanel_UpdateState`) y no se marca tu misión elegida. Elegir una misión tuya (`QuestLog_SetSelection`, no en cabeceras) vuelve al detalle de Blizzard; cerrar el registro también.
- **Contenido de la página:** objeto (ícono con tooltip, nombre del color de la calidad si está en caché), qué es, quién la puede hacer (clases y facción de la primera misión; "Tu clase no puede hacerla"), nota, cómo empieza (primera misión y quién la da), la cadena agrupada por zona con estado (`H.QuestAPI.Status`: hecha, para tomar, en tu registro, para entregar, falta algo, no es para vos) y "la que sigue", y el paso elegido (nivel, zona, tipo, quién la da y a quién se entrega, texto corto, estado) con "Ver en el mapa". Una misión sola no repite título ni lista.
- **Cadenas:** grafo de previas (campos 14 y 15 y `next`), hacia atrás y hacia adelante, hasta 80 por lado, solo lo que es para tu raza y clase (si no queda nada, con todas las clases y el aviso); en orden por profundidad. Entradas a mano: `ends` (la o las últimas) y `start` (la primera, o una por facción): cadena = antepasados de las últimas que salen de la primera.
- **Categorías:** a mano (tabla `HAND`): Legendarios (Agonía de Sombras, Quel'Delar, Val'anyr, Trueno Furioso, Atiesh, que no se puede hacer en 3.3.5), Accesos (Planetario Celestial 10 y 25, llave heroica del Iris de enfoque) y Monturas (corcel vil y nefasto del Brujo, dracos Ala Abisal). Solas, desde la base: Misiones de clase (las 10 clases, la tuya primero y abierta; una entrada por cada misión que no depende de otra de esa clase), Cadenas largas por zona (desde 8 pasos), Reputaciones (las que piden reputación, por facción), Eventos (categorías de Questie: festividades, Feria de la Luna Negra, Torneo Argenta, Invasión...), Diarias y semanales (por zona) y Profesiones (campo 18 y categorías de profesión). Buscador: desde 3 letras, sin tildes, hasta 100.
- `QuestPins.lua`: `T.ForMe` y, al final, `H.QuestAPI` (Data, Status, ForMe, Done, InLog, Tag, Show; Show abre el mapa en Buscar con la misión elegida). Sin locales nuevos.
- Opción: página "Guía de misiones" (Interfaz). Simulador: `herramientas/simulador/qg.py` (imita el registro de 3.3.5 y dibuja `/tmp/qg*.png`).
- Pendiente: la "capa de Onyxia" que pidió el usuario (falta saber cuál) y más objetos importantes en `HAND`; no hay recompensas en la base, así que se cargan a mano.

**v1.43.0: el registro con el estilo del mapa.** Al probar la 1.42 el usuario dijo "no me gusta la ui, me gustaría que se parezca más al mapa, objetivamente que se vea más amplia y entendible". Maquetas nuevas: 1 (lista a la izquierda y página grande), 2 (tres columnas) y 3 (pestaña Mis misiones con el mismo estilo); eligió **la 1 con la pestaña de la 3**.
- `UI/QuestGuide.lua` (mismo archivo; no hace falta reiniciar si ya estaba la 1.42): se saca todo lo que iba dentro del registro de Blizzard. Ventana `ForeverHUDQuestLog` de 902x640, con el marco, el fondo, los pergaminos, los botones y las filas del mapa (mismas texturas y colores que `WorldMap.lua`/`QuestPins.lua`), la escala del mapa, se arrastra por el título, se cierra con Esc (`UISpecialFrames`) y guarda su lugar.
- **La tecla L:** `QuestLogFrame:HookScript("OnShow")` → `HideUIPanel(QuestLogFrame)` y abre la nuestra; si ya estaba abierta con la misma misión, la cierra (así la L abre y cierra); si viene de otra misión (clic en el seguimiento) muestra esa. Lo mismo con `QuestLogDetailFrame`. Opción "La tecla L abre el registro con el estilo del mapa" (apagada: Blizzard; `/fhud registro` y `/fhud guia` siempre).
- **Mis misiones:** lista por zonas (cabeceras que se pliegan con `CollapseQuestHeader`/`ExpandQuestHeader`), cada misión en un recuadro con su número y color (la paleta del mapa, en el orden del registro) o el ? si está completa, y hasta 2 objetivos. Página: título, nivel, tipo, zona, quién la da y a quién se entrega (de la base), "Es parte de ...: paso N de M" con un segmento por paso y "Ver en la Guía", Objetivos y Recompensa lado a lado (objetos para elegir y fijos con su tooltip, oro) y Descripción (`GetQuestLogQuestText`), "Ver en el mapa". Abandonar (`SetAbandonQuest` + `ABANDON_QUEST`), Compartir (`QuestLogPushQuest`, solo en grupo) y Seguir/Dejar de seguir.
- **Guía (maqueta 1):** lista con títulos de sección como el mapa y entradas en recuadros (ícono del objeto o !, nombre y "zona · N de M pasos"). Página: ícono, nombre (color de la calidad del objeto), qué es, "N de M pasos" con barra; tres tarjetas (Quién la puede hacer, Cómo empieza o Dónde, Qué hace falta); la cadena en dos columnas de tarjetas (estado con ícono, "La que sigue"); el paso elegido abajo con su detalle y "Ver en el mapa". Una misión sola: "Qué hay que hacer" sin repetir quién la da.
- Los textos de las tarjetas son de cada tarjeta (no se cambia de padre a un FontString).

**v1.43.1** (el usuario, con una captura: en Misiones de clase del Pícaro salían "Una vez más en la brecha, héroe", "¡Bomba va!", las del Torneo Argenta y una "cadena" de 91 pasos; "arreglalo para que quede bien y claro, de paso fijate si hay más errores"):
- **Misiones de clase:** Blizzard hace dos versiones de algunas misiones, una para el Caballero de la Muerte y otra para "todas menos DK" (máscara 1503) o similares, y se tomaban como de clase. Ahora cuentan solo las de 1 o 2 clases. Cada clase tiene dos grupos: "de la clase" (la categoría de clase de Questie, que también suma "Se necesitan cajas de trastos", sin clase marcada, y las de nivel bajo de una sola clase) y "equipo y bandas" (Naxxramas, Ahn'Qiraj, Zul'Gurub, Valthalak...). Se listan todas las misiones del grupo por nivel (antes solo la primera de cada cadena), con "paso N de M".
- **Cadenas:** antes se juntaba todo lo que se abría después de una misión (toda Corona de Hielo desde la Puerta de Cólera). Ahora: las previas que pide de verdad y, hacia adelante, solo mientras se abra una sola misión; donde se abren varias, la cadena termina y una tarjeta dice "Después se abren N misiones" con sus nombres. "Cadenas largas por zona" usa ese largo (desde 6 pasos).
- **Otros arreglos:** la cadena ya no muestra los pasos que no son para vos (versión de la otra facción o de otra clase, o una alternativa que ya no se puede; el paso 1 con la cruz roja de la captura); el buscador muestra solo lo que es para tu raza y clase (antes salía dos veces "Una vez más en la brecha" por la versión de DK); las misiones de nivel 0 o -1 (suben con vos) se ordenan por el nivel desde el que se toman; las entradas a mano ya no muestran "Legendarias" como si fuera una zona.

**v1.43.2** (el usuario, con capturas de "El honor es para los blandengues": la Guía decía que estaba en el paso 25, "Oportunidad", y Mis misiones "paso 30 de 30" con la barra toda verde, como si la hubiera terminado):
- Las previas de una cadena: del campo 15 ("pide una de estas") se toma una sola (la que hiciste, o la primera que es para vos), no todas; también la anterior por "siguiente" (`G.prevn`). Así no se meten ramas que no hacen falta, como "Oportunidad".
- "La que sigue" es la que estás haciendo (en tu registro o lista para entregar); si no tenés ninguna, la primera que podés tomar.
- La barra de "Es parte de" muestra los 20 pasos alrededor del tuyo (antes, los primeros 20: el tuyo, el 30, no se veía) y dice "(la última)" si es el último paso.

**v1.43.3** (el usuario, con captura de "Sarathstra, Plaga del norte": los pasos 1 y 2, "Se busca: Magister Keldonus" y "Gigantauro", salían sin hacer y como "la que sigue", aunque ya había hecho el 4 y tenía el 5; "La da: Wanted!."; "Es de tipo Élite."):
- La base de Questie pide los tres carteles antes de "A Caída del Dragón" y alcanza con uno. Regla general: si hiciste o tenés un paso, lo que quedó sin hacer antes de él (sus previas dentro de la cadena) pasa a "Opcional: no hacía falta para seguir"; no cuenta en "N de M pasos" ni puede ser "la que sigue".
- Objetos en inglés que dan misiones: "Wanted!"/"Wanted Poster" → "un cartel de Se busca" (y tablones), tabla `OBJ_ES`.
- "Qué hace falta" explicado según los tipos de la cadena (banda, heroica, mazmorra, élite, JcJ, escolta, diaria, semanal); en una cadena, "Algunos pasos: ...". Simulador: `qg.py` imita la API del registro con misiones de ejemplo y dibuja las dos pestañas.

| Función de Questie | Estado |
|---|---|
| !, ?, objetivos, repetibles, nivel bajo, esconder una misión, Mayús para más datos, cadena | hecho, v1.36.0 |
| Íconos en el minimapa | hecho, v1.36.0 |
| Tooltips de bichos, objetos e ítems | hecho, v1.36.0 |
| Aceptar y entregar solo, avisar avances al grupo, sonidos, ícono en las nameplates | hecho, v1.37.0 |
| Progreso de los compañeros en los tooltips (necesita que ellos también lo usen) | hecho, v1.37.0 |
| Diario (Mi viaje), misiones por zona y buscador | hecho, v1.38.0 |
| Rutas de los PNJ que caminan; instructores, buzones, vuelos, posadas, etc. | hecho, v1.39.0 |
| Seguimiento de misiones | lo trae Blizzard (hasta 25): no se hace salvo que lo pida |
| Texto de misión instantáneo, nivel en el mapa, seguir solo al aceptar | los trae Blizzard (Interfaz) |
| Flecha de TomTom, HUD de DBM, runas de SoD | dependen de otros addons o versiones: no van |

**10.1 (v1.34.0), `WorldMap.lua`, `worldmap.single`:** se fuerza la vista grande con lista (`WorldMap_ToggleSizeUp` + `WorldMapFrame_SetQuestMapView` aunque la zona no tenga misiones) y después se la hace ventana: `UIPanelLayout-enabled` en false (ya no es panel de pantalla completa: `ShowUIPanel` solo lo muestra), padre `UIParent`, 1024 x 768 con escala `winScale` (0,72), posición guardada en `winPos`, sin `BlackoutWorld`, `EnableKeyboard(false)` para poder caminar, en `UISpecialFrames` para cerrar con Esc, sin los botones de agrandar/achicar. Barra de arrastre arriba (Ctrl + rueda cambia el tamaño). `SetupFullscreenScale` del `OnShow` de Blizzard se pisa en nuestro `OnShow`.

**10.2 y 10.3 (v1.35.0):** al revisar pfQuest se vio que el original no trae Rasganorte y que pfQuest Reforged lo completa con datos de Questie (GPL) y solo en inglés; el usuario aprobó usar **Questie-335** (https://github.com/corang/questie): base completa de WotLK + nombres esES. Licencia: el equipo de Questie acepta forks/copias bajo GPLv3 y pide no usar su nombre ni logo (LICENSE.md de Questie/Questie).
- `ForeverHUD_Quests` (addon nuevo, LoadOnDemand, GPLv3 con `gpl-3.0.md` y `Questie-LICENSE.md`): `Quests.lua`, `Npcs.lua`, `Objects.lua`, `Items.lua` (~3,6 MB de archivo, ~17 MB en memoria; solo se carga al abrir el mapa). Se generan con `herramientas/questie/build.lua` (lua5.1): carga los archivos de Questie con un entorno simulado, aplica las correcciones en el orden de `QuestieCorrections:Initialize` para WotLK (classic, tbc, wotlk, `Compat/Corrections.lua`), las listas negras y la facción por el dador, y exporta solo los PNJ/objetos/ítems que usan las misiones. Lugares por mapa con clave `GetCurrentMapAreaID()*10 + piso` (zona de Questie -> `subZoneToParentZone` -> `areaIdToUiMapId` -> `UiMapData[ui].mapID`), coordenadas 0-1000. Revisión de Questie usada: 4c5e04d (08/02/2026). 7724 misiones (1503 ocultas), 10827 PNJ, 1489 objetos, 3226 ítems.
- `UI/QuestPins.lua` (`quests`): proveedor de marcas de `H.Map`. ! (`GossipFrame\AvailableQuestIcon`) donde hay dadores con misiones disponibles (nivel, raza y clase con `bit.band`, previas `preQuestGroup`/`preQuestSingle`, excluyentes, sin las de profesión; grises opcionales), ? (`ActiveQuestIcon`) en las entregas de tus misiones completas, y puntos (`Media\Dot.tga`, nuevo) en los objetivos de las incompletas (rojo bichos, azul objetos, naranja de dónde cae el ítem; hasta 40 por objetivo). Misiones hechas: `QueryQuestsCompleted` / `QUEST_QUERY_COMPLETE` + `GetQuestReward` hookeado. Página de configuración "Misiones en el mapa".
- Pendiente 10.4: disponibles cerca en la lista, minimapa, filtros.
- **v1.35.1** (el usuario: "aprieto la M y no abre el mapa, me esconde el HUD"): `GetUIPanelWindowInfo` de Blizzard, la primera vez que ve un panel sin `UIPanelLayout-defined`, copia `UIPanelWindows` y pone `UIPanelLayout-enabled` en true, así que nuestro false se perdía; el mapa se abría como panel de pantalla completa, que esconde `UIParent` (y nuestro mapa ahora es hijo de `UIParent`). Ahora se pone `UIPanelLayout-defined` en true antes. Al cerrar el mapa, si `UIParent` quedó escondido se vuelve a mostrar. La base de misiones se carga 6 s después de entrar (no en el `OnShow` del mapa).
- **v1.35.2** (capturas: volvieron el mapa chico y el grande de Blizzard, sin la vista con la lista): si `ApplyWindow` fallaba una vez dejaba `guard` en true para siempre y además cortaba `F:Create` antes de registrar los hooks. Ahora el armado va dentro de `pcall` (avisa el error una vez en el chat y siempre libera `guard`), los hooks se registran antes y el primer armado se hace 2 s después de entrar.

### Cómo quedó el 9.1 (v1.26.0)

- `UI\Nameplates.lua`. Reskin: son las placas de Blizzard (hijos sin nombre de `WorldFrame`, se reconocen por la textura `Nameplate-Border`); en 3.3.5a no tienen unidad, así que se leen sus partes.
- Objetivo: la placa con transparencia 1 y el mismo nombre que el objetivo. Amenaza: para el objetivo `UnitThreatSituation`; para las demás, el color del brillo de amenaza de Blizzard (oculto, pero se lee).
- Casteo: la barra de Blizzard se reubica cada vez que aparece; el nombre del hechizo sale de `UnitCastingInfo` del objetivo o del foco. Gris si tiene el escudo de "no se puede interrumpir".
- Página Interfaz > Nameplates: ancho, alto, letra, alto del casteo, texto de la vida, nivel, combos, borde por amenaza, modo tanque, casteo y borde del objetivo. `/fhud placas` dice cuántas tienen el estilo. Al apagarlo, vuelven a las de Blizzard con /reload.

### Cómo quedó el 9.2 a 9.6 (v1.27.0)

- **Motor de skins** (`UI\Skins.lua`): oculta el arte de una ventana (texturas con transparencia 0, sin tocar íconos ni lo que tenga "Icon" o "Highlight" en el nombre), pone un panel dorado con márgenes (las ventanas de 3.3.5a tienen bordes transparentes; `STD = 11, 12, 32, 76`) y reconoce solos los controles por su textura: botones (`UI-Panel-Button`), cerrar (`MinimizeButton`), casillas (`UI-CheckBox`), pestañas (tienen `LeftDisabled`), barras de scroll, cajas de texto, desplegables (`UI-DropDown`) y barras de estado. Repasa la ventana cada vez que se muestra. Cada ventana corre en `pcall`: si falla, sigue el resto y `/fhud skins` lo dice.
- **Lista de ventanas** (`UI\SkinsList.lua`), por grupos que se apagan en Interfaz > Ventanas: personaje, hechizos/talentos/glifos (el fondo de glifos y de talentos se deja), profesiones e instructores, misiones/diálogos/cartas (texto negro pasado a blanco y dorado, también los títulos de misión de los PNJ), social, buscador y JcJ, vendedor/correo/subasta/comercio, logros e inspeccionar, menú/opciones/atajos/macros/avisos y menús desplegables, y otras (probador, vuelos, estable, tabardo, cartas de hermandad). Quedan para después: bolsas y banco (etapa 10), botín, calendario, banco de hermandad y engarzar.
- **Mapa del mundo** (`UI\WorldMap.lua`): panel que abarca el mapa y la lista de misiones, coordenadas, transparencia al caminar. **Sistema de marcas `ForeverHUD.Map:Register(clave, nombre, fn)`**: `fn(mapFile, piso, continente, zona)` devuelve marcas `{ x, y, icon, size, title, lines, color, onClick }`; se dibujan del mismo tamaño en el mapa grande y en el chico y cada capa se prende o apaga en la página. Es la base para una capa de misiones tipo Questie, la guía de profesiones o rares. Primera capa: notas propias (`/fhud nota texto`, clic derecho borra). Falta: las mismas marcas en el minimapa.
- **Botones** (`UI\ButtonSkin.lua`), **minimapa** (`UI\MinimapSkin.lua`; el botón de ForeverHUD sigue el borde del cuadrado) y **chat** (`UI\Chat.lua`; canales cortos con `[2]`, `[H]`, `[G]`, `[B]`; URL con `SetItemRef`; copia desde un historial propio de 300 líneas por pestaña).
- Base: DragonUI (MIT) como referencia de qué marcos tocar; el código es propio y el arte sigue siendo el de ForeverHUD (texturas de Blizzard genéricas: borde de tooltip y barras).

### Cómo quedó la v1.28.0 (capturas del 07/12, "que se vean como DragonUI")

- Pedido: "el texto de buscador de mazmorras aparece muy arriba (pasa en otros menús); ¿podemos hacer que los talentos, el menú de personaje y las profesiones se vean así, como DragonUI?" y error Lua del mapa grande (`WorldMapFrame.lua:750`, `centerX` nil).
- **Mapa grande:** solo `SetScale` (y solo si tiene 2 anclas); moverle las anclas lo dejaba sin tamaño y rompía el código de Blizzard.
- **Títulos:** `S:Title` baja el título de la ventana al centro de la franja dorada.
- **Talentos** (`UI\Talents.lua`, página Interfaz > Talentos): ventana propia con los 3 árboles lado a lado, fondo de cada rama, puntos por rama, líneas de requisitos y borde verde/dorado/gris según el estado. Usa la vista previa del juego (`AddPreviewTalentPoints`, `LearnPreviewTalents`): clic izquierdo suma, derecho saca, Aplicar con confirmación, Reiniciar. Principales / Secundarios y Activar. La N y el micro botón abren la de Blizzard, que se cierra y abre la nuestra (salvo glifos y mascota, que siguen en Blizzard: botones Glifos y Mascota / Blizzard). `/fhud talentos`.
- **Personaje** (`UI\CharacterPanel.lua`, Interfaz > Panel de personaje): se esconde el cuadro de estadísticas de abajo, el modelo se alarga a 302 px y a la derecha va una columna (196 px) con nivel de objeto promedio y GearScore, atributos, cuerpo a cuerpo, distancia, hechizos y defensa; cada sección se pliega (se recuerda; de entrada abiertas según la clase).
- **Profesiones** (en `SkinsList.lua`, `WideTradeSkill`): ventana de 714 px, 19 filas de recetas a la izquierda (filas extra con `TradeSkillSkillButtonTemplate` y `TRADE_SKILLS_DISPLAYED = 19`), detalle a la derecha con el ícono de la profesión de marca de agua, botones de crear abajo a la derecha.
- Falta probar en el juego: posición de la columna de personaje, que el detalle de profesiones no se corte y el redireccionamiento de la N.

- **v1.28.1** (capturas del 07/12 a la noche: "se superponen cosas en profesiones, la columna del personaje pisa las barras, la X por fuera del cuadro y la línea a la par del texto amarillo en casi todos los menús, el botón de activar talentos mal puesto, no sé para qué es Mascota/Blizzard, el mapa dejó de verse como lo hiciste"): la X se pasa a la esquina de adentro del panel (`S:CloseSpot`, desde `S:Close` y `S:Fit`); sin la línea de la franja; profesiones con barra de habilidad, casilla, búsqueda y filtros en dos filas debajo del título y 18 filas; columna del personaje anclada al alto de la ventana y de las mejoras se ve una sola (la de entrada según clase y rama); talentos 20 px más anchos, Principales/Secundarios como pestañas debajo, "Activar estos talentos" en el pie, sin el botón Mascota/Blizzard (Mascota solo para cazadores); mapa grande de nuevo centrado al 90% pero dándole el tamaño a mano (así no falla Blizzard) y el título dentro del panel.
- **v1.28.2:** el brillo de descanso (`PlayerStatusTexture`/`PlayerRestGlow`) se veía sobre el marco del jugador: Blizzard le cambia la transparencia cada cuadro; ahora las partes ocultas tienen un hook a `SetAlpha` que las vuelve a 0.
- **v1.28.3** (capturas del 07/12, 22:24: "se pisan Glifos y Activar; Glifos me manda a la página de Blizzard; el mapa no se ve como antes, con las misiones; profesiones se sigue viendo mal"): pie de talentos encadenado de derecha a izquierda (Aplicar, Reiniciar, Activar, Glifos, Mascota); **glifos propios** en la misma ventana (Glifos/Talentos alterna; huecos redondos con `Media\\Ring`, `GetGlyphSocketInfo`, `PlaceGlyphInSocket` si hay un glifo en el cursor, Mayús+clic derecho saca con confirmación, `USE_GLYPH` y la pestaña de glifos de Blizzard abren este modo; falta probar si `PlaceGlyphInSocket` funciona desde un addon); profesiones con casilla/búsqueda/filtros en -58, "Todo" en -90 y la primera fila en -116 (anclas fijas); mapa grande `bigScale` = 1 por defecto (se resetea una vez con `scaleReset`) para no romper la lista ni las zonas de misión, y el panel 86 px arriba del mapa para que el título no pise los menús.
- **v1.28.4** ("mejorar comercio"): `TradeWindowLayout` en SkinsList: título "Comercio", dos recuadros (jugador / el otro) con franja, nombre centrado y oro arriba, recuadro aparte para "No se comerciará", nombres de objetos en blanco, sin retratos.
- **v1.28.5:** en grupo de 5 el chat se llenaba de "partyN no está en tu grupo": venía de `GetPartyAssignment("MAINTANK", unit)` en `Role()` de los marcos de banda; ahora solo se llama en banda y con `UnitInRaid(unit)`.
- **v1.28.6:** habilidades de las barras negras: el fondo oscuro del botón (`BACKGROUND` con subnivel -7) se dibujaba encima del ícono en el cliente de Warmane (el subnivel no se respeta). Ahora el ícono pasa a la capa `BORDER` (en `ButtonSkin.lua` y en `S:Icon`).

## 6. Calidad de vida (hecho, v1.8.0)

- **Reparar automático** al abrir un vendedor que repara (página **Vendedor**):
  - Primero con el banco de la hermandad si tu rango puede; si al banco o a tu límite del día no le alcanza, el servidor lo rechaza y se paga lo que falte con tu oro.
  - Se repara después de vender la basura, así ese oro ayuda a pagar. Si no alcanza, avisa cuánto cuesta.
- **Vender basura automático** (objetos grises), de a pocos para que el servidor no rechace ventas, con el total en el chat ("vendiste 7 objetos grises por 1o 23p").
  - **Excepciones:** grises que no se venden, con `/fhud guardar` + Shift+clic en el objeto (otra vez lo quita) o por ID en la página.
  - `/fhud vender` y `/fhud reparar` lo hacen a mano.
- **Recordatorios antes de pelear** (página **Recordatorios**):
  - **Cuándo:** al entrar a una mazmorra o banda (también al volver después de morir), al unirte a un grupo y en el ready check. `/fhud recordar` revisa en el momento.
  - **Qué revisa:** veneno en cada arma (pícaro) o mejora de arma (chamán); comida (por defecto en instancias); frasco o elixir (por defecto solo en bandas); tu buff de clase (armadura de mago o brujo, Fuego interno, escudo del chamán, aspecto, sello); los buffs de las clases que hay en el grupo (Entereza, Marca de lo salvaje, Intelecto arcano si usás maná, una bendición), y la durabilidad del equipo.
  - En amarillo lo que vence en menos de X minutos.
  - **Cómo avisa:** lista en pantalla que se va limpiando sola a medida que lo resolvés (termina en "¡Todo listo!") y alerta en el centro con su sonido. Clic la cierra; se cierra sola al entrar en combate. Se ubica con el modo mover.
  - Los buffs se leen por ID (cualquier idioma). Para buffs que no estén, la página Procs con "Si falta al pelear".
- **Contador de oro y farmeo por sesión** (página **Oro**, `/fhud oro`, Ctrl+clic en el botón del minimapa):
  - Ventanita con tiempo, ganado, gastado, neto, oro por hora y objetos looteados con su valor en el vendedor.
  - El oro se separa según la ventana abierta: vendedor (ventas y reparaciones), subasta, correo, comercio, banco de la hermandad, vuelos y entrenador; lo demás es botín y misiones.
  - Tooltip con ese detalle, lo más valioso que looteaste y el oro de todos tus personajes del reino con el total.
  - La sesión sigue si volvés antes de 15 minutos (configurable). Clic derecho o `/fhud oro reset`: sesión nueva. Se guarda por personaje (`ForeverHUDGoldDB`).
- **Bolsas unificadas:** hechas en la etapa 14 (v1.44.0), ver "Etapa 14".

## 7. Ajustes al HUD actual (de la captura en el juego)

- Barra de energía más alta, con el número más grande.
- Cooldowns más chicos para que entren en una sola fila, o elegir cuáles mostrar.
- Nueva posición por defecto, más abajo y lejos del personaje.
- Brillo del HUD al llegar a 5 combos (**hecho, v1.3.0**).

---

## Etapa 14: bolsas y banco unificados (v1.44.0, 11/12/2026)

**Qué pidió el usuario:** de 3 maquetas eligió la **B** (una sola ventana; al hablar con el banquero se agranda con el banco a la izquierda y las bolsas a la derecha, un solo buscador, pestañas de filtro abajo como las del panel de personaje) y que la **C** (por secciones) sea una opción para elegir entre las dos.

**Cómo quedó (`UI\Bags.lua`, archivo nuevo en el `.toc`):**
- Se reemplazan `ToggleBackpack`, `ToggleBag`, `OpenBag`, `OpenBackpack`, `CloseBackpack`, `OpenAllBags` y `CloseAllBags`; el llavero sigue siendo el de Blizzard (botón en el pie). `BankFrame` deja de escuchar `BANKFRAME_OPENED/CLOSED` y el banco lo maneja la ventana; al cerrarla con el banco abierto se llama `CloseBankFrame()`. `OpenBackpack` devuelve si ya estaba abierta (lo usa el vendedor para saber si cerrarla).
- Botones de los objetos: `ContainerFrameItemButtonTemplate` (uno por bolsa y casilla, padre con `SetID(bolsa)`), así usar, arrastrar, Shift+clic y dividir pilas son de Blizzard. En el banco (-1) el `OnEnter` usa `SetInventoryItem(BankButtonIDToInvSlotID)`. Fondo de casilla vacía `Interface\PaperDoll\UI-Backpack-EmptySlot`.
- Marcas (en un marco hijo, arriba del cooldown): borde `UI-ActionButton-Border` con el color de la calidad (verde o más), nivel de objeto o GearScore (`H.Gear.ItemScore`) arriba a la izquierda en el equipo, estrella (`UI-RaidTargetingIcon_1`) si es BiS de tu spec (`ForeverHUD_BiS`, `B:Tag`), brillo animado en lo nuevo (lo que aumentó desde que cerraste la ventana; se apaga al pasar el mouse), moneda y atenuado en los grises (respeta las excepciones del Vendedor), rojo en lo que no podés usar (nivel, tipo de armadura o arma por clase, escudo, y líneas rojas del tooltip; tablas adaptadas de DragonUI, MIT, ver `LICENSE-DragonUI.txt`). Marcas de misión de Blizzard (`GetContainerItemQuestInfo`).
- Categorías por `GetAuctionItemClasses()` (sin depender del idioma): Equipo (armas y armaduras), Consumibles (consumibles, glifos, proyectiles), Materiales (comerciables y gemas), Misión, Otros, Basura (grises).
- Vista "casillas" (por defecto): cada objeto en su lugar real, bolsas seguidas; columnas configurables (12 bolsas, 14 banco) y se suman solas si pasa de 14 filas. Vista "secciones": un título por categoría (clic para plegar), lo nuevo primero y después calidad, nivel y nombre; la basura dice por cuánto se vende; las casillas libres plegadas muestran una sola casilla con el total (para soltar objetos). Botón "Ver por secciones / Ver casillas" arriba a la derecha y en las opciones.
- Buscador (nombre, tipo y subtipo, sin tildes, desde 2 letras) y pestañas: lo que no coincide se apaga (en secciones, la pestaña muestra solo esa sección). Al pasar el mouse por una bolsa de la barra se iluminan sus casillas.
- **Ordenar** (sin `SortBags`): cola de trabajos de a un movimiento cada 0,06 s, esperando que no haya objetos bloqueados ni nada en el cursor; 1) lo que entra en una bolsa especial (hierbas, minerales, etc., por `GetItemFamily`) se manda ahí, 2) se juntan las pilas incompletas, 3) las bolsas comunes se ordenan por tipo, calidad, nivel, nombre (se compara por ID de objeto, así nunca se mezclan pilas al cambiar de lugar). Con el banco abierto ordena primero el banco. Se corta en combate, al cerrar el banco o si un objeto queda trabado.
- **Guardar materiales en el banco:** con el banquero, `UseContainerItem` de a uno sobre los comerciables y gemas de las bolsas (no los de misión) mientras haya lugar.
- **Otros personajes:** copia en `ForeverHUDGlobal.inv[personaje]` (bolsas al entrar, al cambiar y al salir; banco al abrirlo y mientras está abierto; oro). Desplegable arriba con los personajes del reino; "Ver banco" muestra la copia del banco lejos del banquero (con la fecha). Los objetos de otro personaje son botones de solo lectura (tooltip y Shift+clic).
- **Tooltip:** cuántos tenés en bolsas y banco de cada personaje y el total (`GetItemCount` para el actual).
- Barra de bolsas: arrastrar una bolsa para sacarla, soltar una para ponerla; en el banco, clic en una casilla roja abre la compra (`CONFIRM_BUY_BANK_SLOT`) y el pie dice cuánto cuesta.
- Pie: casillas libres de las bolsas comunes y de cada bolsa especial, oro y llavero.
- Opciones (Interfaz > Bolsas y banco): usar la ventana (con /reload), vista, columnas, tamaño, borde, número sobre el equipo (nivel, GearScore o nada), BiS, nuevos, basura, no usables y tooltip. `/fhud bolsas`.
- **v1.44.1** (el usuario: "el botón de ver por secciones no anda, sacaría lo de BOLSAS en amarillo"): la franja invisible para arrastrar la ventana estaba arriba del botón y le robaba los clics (ahora queda debajo del botón y del desplegable); sin los títulos "Bolsas" y "Banco" al lado de la barra de bolsas.
- **v1.44.2** (el usuario: "lo de libres anda raro... 59/80 no tiene sentido; que diga los espacios libres o los ocupados 21/80", y que no se actualiza): el pie dice "Ocupadas: 21 / 80" (y cada bolsa especial igual); después de cada cambio se vuelve a dibujar otra vez a los 0,6 s; los errores se vuelven a avisar cada 30 s en vez de una sola vez.
- Errores al chat con `pcall` (cada mensaje se repite como mucho cada 30 s). Simulador: `herramientas/simulador/bolsas.py` (prueba dibujar, ordenar, guardar materiales, otro personaje y dibuja PNG).

## Etapa 15: rayos de luz y flecha (v1.69.0, 12/12/2026)

**Qué pidió el usuario:** un addon como uno que le mostraron, que pone un rayo de luz sobre los objetivos que quieras (plantas, menas, enemigos, objetos de misión) "para encontrar más fácil materiales, enemigos u objetos de misión". Se le explicó el límite del cliente: en 3.3.5a un addon solo sabe dónde están en pantalla las unidades con placa de nombre; los objetos del mundo (plantas, menas, cofres, objetos del suelo) no tienen placa ni API de posición en pantalla (los addons de WoW: Forever lo hacen con el sistema de soft-interact, que no existe en 3.3.5a; un mod del cliente que lea la memoria no se hace). De las maquetas (A pilar fino, B columna con aro, C pilar con ícono y D flecha para materiales) pidió **las 4, personalizables**.

**Cómo quedó (`UI\Beams.lua`, archivo nuevo en el `.toc`; texturas nuevas `Media\Beam.tga` y `Media\BeamRing.tga`, de `herramientas/texturas.py`):**
- **Placas:** se reconocen igual que en `Nameplates.lua` (hijo sin nombre de `WorldFrame` con la textura `Nameplate-Border`); como el estilo dorado les saca esa textura, `Nameplates.lua` exporta `H.IsNameplate(f)`. Se lee el nombre, el ícono de jefe y el dragón de élite de las regiones. Al reciclarse una placa (`OnShow`) se mira de nuevo en el próximo cuadro.
- **Rayo:** marco hijo de la placa (aparece, desaparece y la sigue sola), anclado `BOTTOM` al centro de la placa menos "largo hacia abajo". Texturas blancas con mezcla `ADD` teñidas con el color: núcleo, columna y halo (B), aro aplastado en el suelo (B), disco con número o marca de banda/calavera y texto (C). Pulso por `OnUpdate` (seno sobre el alfa).
- **Categorías, por prioridad:** tu lista (nombre exacto o parcial, sin mayúsculas), raros (`UnitClassification` al apuntar o pasar el mouse; se guardan en `H.db.beams.rares`, tope 400), objetivos de misiones (`H.QuestBeamInfo`: lo mismo que la marca en las nameplates de QuestPins pero sin depender de esa opción; trae número, color y el renglón del registro para el "3/8"), élites y jefes (regiones de la placa) y tu objetivo. Cada una con encendido, estilo y color.
- **Placas solas:** con la opción prendida se pone `nameplateShowEnemies` (y `nameplateShowFriends` si se pide) y se guarda el valor anterior en `H.db.beams.platesPrev` para devolverlo al apagar.
- **Flecha (D):** marco movible (`beamArrow`). Destinos del mapa actual: `H.QuestArrowPoints` (objetivos sin terminar con el color de la misión y entregas de las terminadas) y `H.GatherArrowNodes` (lugares de la base de Recolección por tipo, sin los filtros del mapa, con "solo si te da la profesión"). Distancia en metros con `H.QuestMapDims` (tamaño del mapa en yardas), ángulo como la flecha de los marcos de banda (`atan2` + `GetPlayerFacing`). Al quedar a menos de "pasa al siguiente" el lugar se marca visitado por N minutos; clic saltea, clic derecho abre la página. Con el mapa del mundo abierto no cambia de destino (puede estar mirando otra zona); sin posición, `SetMapToCurrentZone` cada 3 s.
- **Modo mover:** muestra de tres rayos (misiones, raros, tu lista) registrada como `beams` con opciones rápidas (ancho, alto, largo, brillo, pulso y estilo de cada tipo), y la flecha de muestra con las suyas.
- **Configuración:** Mapas y misiones > "Rayos de luz y flecha", página fusionada con pestañas Rayos, Mi lista y Flecha (`MERGE.beamsall`), sinónimos en el buscador (rayo, luz, flecha, hierbas, minerales...). Comandos `/fhud rayos`, `/fhud rayo [nombre]`, `/fhud flecha`.
- **QuestPins:** solo se agregan funciones (`X.PlateInfo`, `H.QuestBeamInfo`, `H.QuestMapKey`, `H.QuestMapDims`, `H.QuestArrowPoints`, `H.GatherArrowNodes`); el mapa no cambia.
- Errores al chat con `pcall` (cada uno como mucho cada 30 s). Simulador: `herramientas/simulador/rayos.py` (con la base real de Questie y el registro de Corona de Hielo de `t1.py`) y `config.py` dibuja las tres pestañas.

## Hoja de ruta (un chat por etapa)

| # | Etapa | Esfuerzo | Por qué en este orden |
|---|---|---|---|
| 1 | Ventana de configuración y modo mover, más los ajustes al HUD actual (**hecho, v1.1.0**; el brillo a 5 combos queda para Alertas) | Medio | Ordena todo lo que viene después |
| 1b | Botón del minimapa y barras de acción apiladas al medio (**hecho, v1.2.0**) | Chico | Completa la etapa 1 |
| 2 | Alertas en pantalla (**hecho, v1.3.0**) | Chico | Reusa lo que el HUD ya mide |
| 2b | Mover todo lo de la pantalla (barras, minimapa, marcos, chat, buffs, misiones, etc.) (**hecho, v1.4.0**) | Medio | Amplía el modo mover que ya existe |
| 3 | Barra de casteo con Patada (**hecho, v1.5.0**) | Chico | Muy útil y rápido |
| 4 | Medidor de amenaza arriba de la vida (**hecho, v1.6.0–1.6.1**) | Chico | La API ya da el dato exacto |
| 5 | Medidor de daño (**hecho, v1.7.0**); renovado estilo Details para todo el grupo (**hecho, v1.70.0**, falta probar en el juego; ver 3d) | Medio | Más simple al ser solo tuyo; después, pedido del usuario |
| 6 | Calidad de vida (reparar, vender, recordatorios, oro) (**hecho, v1.8.0**) | Chico | Rápido y se nota todos los días |
| 7 | **Mapas de mazmorra solo WotLK** (**hecho, v1.9.0 a v1.15.0**; falta probar la v1.15.0): motor, marcas, editor, panel de jefes, mapa del mundo y datos de 16 mazmorras + 9 bandas, en los pasos 7.1 a 7.6 | Grande | Usa los mapas reales del cliente |
| 8 | Marcos de jugador/objetivo/foco, tooltips, BiS en tooltip, GearScore/item level y panel de personaje con item level por objeto (**hecho, v1.16.0 a v1.19.0**: 8.1 equipo y tooltips, 8.2 BiS y reputaciones, 8.3 spec y GearScore compartido, 8.4 marcos; ver 5a) | Medio | Unifica el estilo; BiS empieza por Pícaro |
| 8b | HUD de banda: marcos, cooldowns de banda, chequeo de buffs (**hecho, v1.20.0 a v1.23.0**: 8b.1 marcos, 8b.2 clic para curar y curaciones, 8b.3 cooldowns, 8b.4 chequeo y pelea; ver 5b) | Grande | Usa los marcos y el rastreador de auras |
| 8c | Panel de grupo y banda: marcas, chequeo de roles, convertir a banda, pull timer (**hecho, v1.25.0**; sin ready check, ver 5c) | Chico | Herramientas de líder para bandas |
| 9 | Nameplates, skin de barras, minimapa, chat, ventanas de Blizzard y mapa del mundo (pasos 9.1 a 9.6, ver 5d; **hecho, v1.26.0 y v1.27.0**, falta probar) | Grande | Mucho trabajo visual |
| 10 | Mapa del mundo con misiones estilo Questie y registro de misiones (**hecho, v1.36.0 a v1.43.3**; el número 10 era de bolsas unificadas, que pasó a la 14) | Grande | Pedido del usuario |
| 11 | Rastreador de auras y HUD de las demás clases (**motor y Chamán hechos, v1.45.0**; falta probar y las otras clases) | Medio por clase | El motor primero; después cada clase con su lista |
| 12 | Pulido, perfiles y correcciones de marcas de mapas | Continuo | — |
| 13 | Boss mod propio para WotLK (reemplaza a DBM) | Grande | Cuando haya tiempo; mientras tanto, DBM por separado |
| 14 | Bolsas y banco unificados (**hecho y probado, v1.44.0 a v1.44.2**; ver "Etapa 14") | Grande | Reemplaza una parte importante de la UI |
| 15 | Rayos de luz y flecha (**hecho, v1.69.0**, falta probar en el juego; ver "Etapa 15") | Medio | Pedido del usuario (como un addon que le mostraron) |

## Decisiones (03/12/2026)

- **Sin dependencias:** ForeverHUD no depende ni se integra con otros addons, DBM incluido. El usuario usa DBM aparte hasta que se haga el boss mod propio (etapa 13).
- **Mazmorras (actualizado):** los mapas son **solo de WotLK** (16 mazmorras + 9 bandas, incluida Onyxia 80), usando los mapas reales del cliente. Clásico y TBC quedan fuera. Reemplaza la decisión anterior de cubrir las tres expansiones empezando por Profundidades de Roca Negra.
- **Mapas, dónde se ven:** ventana propia (como la captura) y también marcas y panel sobre el mapa del mundo de Blizzard.
- **Mapas, primera versión:** jefes y pisos, posición del grupo, panel de jefes con tips, y botín para tu clase y trash peligroso.
- **Mapas, ubicaciones:** coordenadas de Wowhead más un modo editor en el juego para corregirlas.
- **Clases:** el orden no importa; lo importante es que cada una de las 10 tenga su propio HUD.
- **Sonidos en alertas:** los del juego, con opción de apagarlos por alerta.
- **Medidor de daño (actualizado el 22/12):** estilo Details para todo el grupo o banda, con estilo ForeverHUD y hasta 4 ventanas; tu vista de antes queda como "Solo yo". Reemplaza la decisión del 03/12 (solo el tuyo, sin vista de grupo).
