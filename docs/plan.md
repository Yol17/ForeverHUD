# ForeverHUD: plan completo (WotLK 3.3.5a)

Suite de utilidades en un solo addon, con estilo WoW: Forever (paneles oscuros con borde dorado). Cada módulo se puede activar y desactivar, y todos se configuran desde una sola ventana.

**Estado actual (v1.8.0):** HUD con vida, recurso y swing timer, módulo de Pícaro (combos, auras, venenos y cooldowns), ventana de configuración (`/fhud`), modo mover para todo lo de la pantalla (ForeverHUD y marcos de Blizzard) con grilla con imán, flechas y perfiles por personaje, botón del minimapa, barras de acción apiladas al medio, alertas en pantalla, barra de casteo del objetivo y del foco con aviso de Patada, medidor de amenaza arriba de la vida medidor de daño propio por habilidad y calidad de vida (reparar y vender basura, recordatorios antes de pelear y contador de oro). La v1.5.0 ya se probó en el juego y anda bien; faltan probar la v1.3.0, la v1.4.0, la v1.6.1, la v1.7.0 y la v1.8.0.

---

## Reglas de diseño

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
      UnitFrames.lua  Nameplates.lua  Skins.lua  Tooltips.lua  Bags.lua
    QoL\
      Vendor.lua (hecho)      reparar y vender basura
      Reminders.lua (hecho)   recordatorios antes de pelear
      Gold.lua (hecho)        contador de oro y farmeo
  ForeverHUD_Dungeons\        datos de mazmorras (se carga al entrar a una instancia)
    Dungeons.lua              panel junto al mapa
    Data\Classic.lua  Data\TBC.lua  Data\WotLK.lua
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
  - Se arrastra alrededor del minimapa, muestra un tooltip con los atajos y se puede ocultar desde la configuración.

## 2. HUD por clase

Todas las clases comparten la base (vida, recurso y swing timer). Cada una suma su módulo:

| Clase | Recurso / extra | Auras con tiempo | Cooldowns clave |
|---|---|---|---|
| **Pícaro** (hecho) | Combos, venenos | Hacer picadillo, Ruptura, Garrote, Envenenar, Ansia de sangre | Patada, Esfumarse, Evasión, Capa |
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

#### Qué vigila cada clase por defecto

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

### 3d. Medidor de daño (hecho, v1.7.0)
- Ventana movible con **solo tu daño, por habilidad:** daño total, %, golpes, críticos, % de crítico y DPS de cada habilidad, con ícono y barra en el color de la escuela. La mascota (y guardianes, tótems o vehículo) va al final, sumada aparte, con el detalle de sus habilidades al pasar el mouse.
- Arriba: el mob al que más le pegaste (en verde si la pelea sigue), duración, tu daño, tu DPS y el daño de la mascota.
- Segmentos: pelea actual (o la última), pelea anterior y total. La pelea empieza al entrar en combate y termina al salir; si no le pegaste a nada, no pisa la anterior. Opción de volver solo a "Actual" al empezar una pelea.
- Tooltip por habilidad: golpe promedio y máximo, crítico promedio y máximo, tics de DoT y fallos por tipo (esquivado, parado, etc.).
- **Botón Reiniciar** en la ventana (pide confirmación; con Shift no), más el comando `/fhud reset meter`.
- Botón **Chat** que manda el resumen del segmento al grupo o banda (sin grupo, se muestra solo a vos), con la cantidad de habilidades configurable.
- Se arrastra desde el título (se puede bloquear) o con el modo mover; rueda del mouse si hay más habilidades que filas. Página **Daño** con filas, ancho y escala. `/fhud daño` y Shift+clic en el botón del minimapa la muestran u ocultan.
- Los datos se guardan por personaje (`ForeverHUDMeterDB`), así no se pierden con /reload.

## 4. Interfaz: mapas de mazmorra

- **Panel junto al mapa del mundo**, que se abre solo al entrar a una instancia y también con un botón del minimapa.
- **Jefes:** lista en orden, con marcas numeradas en el mapa en el lugar aproximado de cada uno. Se tachan al matarlos durante esa visita.
- **Tips por jefe:** qué hace, qué interrumpir, de qué alejarse y qué rol tiene cada uno.
- **Otras ideas:**
  - **Botín para tu clase:** solo los objetos que te sirven de cada jefe.
  - **Misiones de la mazmorra:** cuáles se toman afuera, para que no se te pasen.
  - **Mobs peligrosos de trash:** los que hay que interrumpir, sapear o matar primero.
  - **Llaves, puertas y atajos** (por ejemplo, Llave de Sombraforja en Profundidades de Roca Negra).
  - **Ruta sugerida** con el orden de jefes más cómodo.
  - **Nivel recomendado** y si conviene ir con grupo.
- Conexión con combate: al apuntar a un jefe aparecen sus tips en pantalla y sus casteos peligrosos activan la alerta de Patada.
- **Volumen de datos:** hay unas 60 mazmorras y bandas entre Clásico, TBC y WotLK, cargadas a mano. Se empieza por las del rango de nivel actual (Profundidades de Roca Negra y alrededores) y se van sumando. Las posiciones en el mapa son aproximadas.

## 4b. Boss mods (DBM)

Análisis del DBM del usuario (DBM-Warmane 10.1.13 de Zidras, para 3.3.5a):

- **Bandas y mazmorras de TBC y WotLK:** módulos completos, con tiempos reales.
- **Mazmorras de Clásico:** 112 de 174 archivos usan temporizadores "AI" de relleno, sin tiempos reales. En Profundidades de Roca Negra son 17 de 18, y muchos módulos están comentados (no hacen nada).
- **Licencia:** DBM-Core trae dos archivos que no coinciden: `LICENSE` dice "All Rights Reserved" y `license.txt` es Creative Commons BY-NC-SA 3.0. Por eso ForeverHUD **no copia código de DBM**. Se conecta a él por sus callbacks públicos y usa los IDs de hechizos y tiempos solo como referencia.
- Callbacks disponibles: `DBM:RegisterCallback(evento, función)` con `DBM_Pull`, `DBM_Kill`, `DBM_Wipe`, `DBM_TimerStart`, `DBM_TimerStop`, `DBM_TimerUpdate`, `DBM_Announce`, `DBM_SetStage` y `DBM_PlaySound`.

**Plan (camino mixto):**
1. **Integración con DBM** (si está instalado): `DBM_Pull` abre los tips del jefe en el módulo de mapas, `DBM_Announce` de tipo interrupción enciende la alerta de Patada, y `DBM_Kill` tacha al jefe en la lista de la mazmorra.
2. **Skin opcional** de las barras y avisos de DBM con el estilo dorado de ForeverHUD.
3. **Motor propio** (`ForeverHUD_Bosses`) para las mazmorras de Clásico, donde DBM está vacío, empezando por Profundidades de Roca Negra: detección del jefe, avisos de interrupción, barras de cuenta regresiva y aviso de enrage. Los tiempos se afinan con logs de combate del servidor (`/combatlog` → `WoWCombatLog.txt`).
4. Si algún día se quiere dejar DBM, se migran las instancias de TBC y WotLK al motor propio de a una.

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
- Vida del jefe y fase actual (desde DBM, si está instalado).
- Para sanadores: maná de los demás sanadores.
- Para tanques: lista de amenaza del jefe.

**Herramientas de líder:** botones de marcas de banda, pull timer (usa el de DBM si está) y cuenta regresiva en el chat de banda.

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
  - Pull timer y cuenta regresiva en el chat (usa los de DBM si está instalado).
  - Dificultad de la banda (10/25, normal o heroico) y método de botín.
  - Asignar tanque principal y asistente principal, y dar asistente a un jugador.
- **Permisos:** en banda, marcar, hacer ready check o cambiar la dificultad requiere ser líder o asistente. Los botones que no podés usar quedan grises.
- **Diferencia con la captura:** las marcas en el piso (bengalas de mundo) no existen en 3.3.5a, así que no se incluyen.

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
- **Bolsas unificadas:** quedan para la etapa 10 (una sola ventana con búsqueda y orden por tipo).

## 7. Ajustes al HUD actual (de la captura en el juego)

- Barra de energía más alta, con el número más grande.
- Cooldowns más chicos para que entren en una sola fila, o elegir cuáles mostrar.
- Nueva posición por defecto, más abajo y lejos del personaje.
- Brillo del HUD al llegar a 5 combos (**hecho, v1.3.0**).

---

## Hoja de ruta (un chat por etapa)

| # | Etapa | Esfuerzo | Por qué en este orden |
|---|---|---|---|
| 1 | Ventana de configuración y modo mover, más los ajustes al HUD actual (**hecho, v1.1.0**; el brillo a 5 combos queda para Alertas) | Medio | Ordena todo lo que viene después |
| 1b | Botón del minimapa y barras de acción apiladas al medio (**hecho, v1.2.0**) | Chico | Completa la etapa 1 |
| 2 | Alertas en pantalla (**hecho, v1.3.0**) | Chico | Reusa lo que el HUD ya mide |
| 2b | Mover todo lo de la pantalla (barras, minimapa, marcos, chat, buffs, misiones, etc.) (**hecho, v1.4.0**) | Medio | Amplía el modo mover que ya existe |
| 3 | Barra de casteo con Patada (**hecho, v1.5.0**) | Chico | Muy útil y rápido |
| 4 | Medidor de amenaza arriba de la vida (**hecho, v1.6.0–1.6.1**) | Chico | La API ya da el dato exacto |
| 5 | Medidor de daño (solo propio) (**hecho, v1.7.0**) | Medio | Más simple al ser solo tuyo |
| 6 | Calidad de vida (reparar, vender, recordatorios, oro) (**hecho, v1.8.0**) | Chico | Rápido y se nota todos los días |
| 7 | Mapas de mazmorra: motor y primeras instancias | Grande | Se dejó para más adelante (decisión del 03/12) |
| 7b | Boss mods: integración con DBM y motor propio para mazmorras de Clásico | Medio | Va junto con los mapas: comparte jefes y tips |
| 8 | Marcos de jugador/objetivo/foco, tooltips, BiS en tooltip, GearScore/item level y panel de personaje con item level por objeto | Medio | Unifica el estilo; BiS empieza por Pícaro |
| 8b | HUD de banda: marcos, cooldowns de banda, chequeo de buffs | Grande | Usa los marcos y el rastreador de auras |
| 8c | Panel de grupo y banda: marcas, ready check, chequeo de roles, convertir a banda, pull timer | Chico | Herramientas de líder para bandas |
| 9 | Nameplates, skin de barras, minimapa y chat | Grande | Mucho trabajo visual |
| 10 | Bolsas unificadas | Grande | Reemplaza una parte importante de la UI |
| 11 | Rastreador de auras y HUD de las demás clases | Medio por clase | El motor primero; después cada clase con su lista |
| 12 | Más mazmorras, pulido y perfiles | Continuo | — |

## Decisiones (03/12/2026)

- **Mazmorras:** se dejan para más adelante (etapa 7, junto con los boss mods en la 7b). Al final se cubren todas (Clásico, TBC y WotLK), cargadas por tandas: primero las del nivel actual (Profundidades de Roca Negra y alrededores).
- **Clases:** el orden no importa; lo importante es que cada una de las 10 tenga su propio HUD.
- **Sonidos en alertas:** los del juego, con opción de apagarlos por alerta.
- **Medidor de daño:** solo el tuyo, por habilidad. Sin vista de grupo.
