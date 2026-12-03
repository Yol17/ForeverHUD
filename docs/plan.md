# ForeverHUD: plan completo (WotLK 3.3.5a)

Suite de utilidades en un solo addon, con estilo WoW: Forever (paneles oscuros con borde dorado). Cada módulo se puede activar y desactivar, y todos se configuran desde una sola ventana.

**Estado actual (v1.0.1, funcionando en el juego):** HUD con vida, recurso y swing timer, más el módulo de Pícaro (combos, auras, venenos y cooldowns).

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
      Rogue.lua  Warrior.lua  Druid.lua  ...
    Combat\
      Meter.lua               medidor de daño
      Threat.lua              amenaza
      CastBar.lua             casteo del objetivo y del foco
      Alerts.lua              alertas en pantalla
    UI\
      UnitFrames.lua  Nameplates.lua  Skins.lua  Tooltips.lua  Bags.lua
    QoL\
      Vendor.lua              reparar y vender basura
      Reminders.lua           recordatorios antes de pelear
      Gold.lua                contador de oro y farmeo
  ForeverHUD_Dungeons\        datos de mazmorras (se carga al entrar a una instancia)
    Dungeons.lua              panel junto al mapa
    Data\Classic.lua  Data\TBC.lua  Data\WotLK.lua
```

---

## 1. Núcleo y configuración

- Ventana `/fhud config`, también accesible desde Interfaz > AddOns, con casillas, deslizadores y colores por módulo.
- **Modo mover:** desbloquea todos los elementos a la vez para acomodarlos arrastrando, con una guía en pantalla.
- **Perfiles:** la configuración se guarda por personaje, con opción de copiarla de otro personaje.
- Escala general, transparencia, atenuado fuera de combate y sonidos.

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

## 3. Combate

### 3a. Alertas en pantalla
- Texto grande en el centro con sonido opcional y un breve destello.
- **Pícaro:** 5 combos ("¡FINALIZADOR!"), Hacer picadillo por vencer (menos de 3 s), proc de armas (Mangosta, Rabiar), Volver las tornas, abalorios.
- **Genérico:** lista editable de procs de cualquier clase, vida baja y "sin veneno/sin buff" al entrar en combate.
- Tiempo mínimo entre alertas iguales, para que no saturen.

### 3b. Barra de casteo del objetivo y del foco
- Barra grande con nombre del hechizo y tiempo restante, en dorado si se puede interrumpir y en gris si no (escudo).
- **Alerta de Patada:** si el objetivo castea algo interrumpible y tu Patada está lista, la barra se ilumina y suena. Si Patada está en recarga, muestra cuánto le falta.
- Lista de "casteos peligrosos" por mazmorra, conectada al módulo de mapas.

### 3c. Medidor de amenaza
- Barra con tu % de amenaza sobre el objetivo actual y el foco.
- Aviso en amarillo al 80% y en rojo al 95% ("¡Vas a sacar aggro!"), con sonido.
- Sugerencia de clase: en pícaro, "Usá Amago / Secretos del oficio".
- Lista chica del top 5 de amenaza del grupo sobre el objetivo.
- Usa la API oficial de amenaza de 3.3.5a (`UnitDetailedThreatSituation`), así que es exacta.

### 3d. Medidor de daño
- Ventana movible con dos vistas:
  - **Por habilidad (vos):** daño total, %, golpes, críticos, % de crítico y DPS de cada habilidad, con la mascota sumada aparte.
  - **Por jugador (grupo/banda):** daño y DPS de cada integrante.
- Segmentos: pelea actual, pelea anterior y total.
- **Botón Reiniciar** en la ventana, más el comando `/fhud reset meter`.
- Botón para mandar el resumen al chat de grupo.
- Limitación: el registro de combate solo ve lo que pasa a unos 50 m. Si alguien está lejos, se pierde parte de su daño, igual que en Recount.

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

## 5. Interfaz: resto de la UI

Cada parte es un reskin: los frames de Blizzard se mantienen y solo cambia la apariencia, así siguen funcionando igual. Cada una se puede apagar por separado.

- **Marcos de jugador, objetivo y foco** con el estilo dorado: vida en números y %, retrato, clase coloreada, auras propias resaltadas y objetivo del objetivo.
- **Nameplates:** vida en número, combos encima del enemigo, borde rojo si te está pegando a vos (amenaza) y barra de casteo chica.
- **Skin de barras de acción, minimapa y chat:** bordes dorados, minimapa cuadrado opcional, chat más limpio con copiar URL.
- **Tooltips mejorados:** nivel de objeto, a quién está apuntando el mob y clase coloreada del jugador.

## 6. Calidad de vida

- **Reparar automático** al hablar con un vendedor que repara, con opción de usar el banco de la hermandad.
- **Vender basura automático** (objetos grises), mostrando cuánto oro ganaste.
- **Bolsas unificadas:** una sola ventana con búsqueda y orden por tipo.
- **Recordatorios antes de pelear:** venenos, comida, frasco/elixir y buffs de grupo faltantes, cuando entrás a una instancia o a un grupo.
- **Contador de oro y farmeo por sesión:** oro ganado, oro por hora y objetos looteados.

## 7. Ajustes al HUD actual (de la captura en el juego)

- Barra de energía más alta, con el número más grande.
- Cooldowns más chicos para que entren en una sola fila, o elegir cuáles mostrar.
- Nueva posición por defecto, más abajo y lejos del personaje.
- Brillo del HUD al llegar a 5 combos (se hace junto con las Alertas).

---

## Hoja de ruta (un chat por etapa)

| # | Etapa | Esfuerzo | Por qué en este orden |
|---|---|---|---|
| 1 | Ventana de configuración y modo mover, más los ajustes al HUD actual | Medio | Ordena todo lo que viene después |
| 2 | Alertas en pantalla | Chico | Reusa lo que el HUD ya mide |
| 3 | Barra de casteo con Patada | Chico | Muy útil y rápido |
| 4 | Medidor de amenaza | Chico | La API ya da el dato exacto |
| 5 | Medidor de daño | Grande | Es lo más complejo del combate |
| 6 | Mapas de mazmorra: motor y primeras instancias | Grande | El motor primero, después datos por tandas |
| 7 | Calidad de vida (reparar, vender, recordatorios, oro) | Chico | Rápido y se nota todos los días |
| 8 | Marcos de jugador/objetivo/foco y tooltips | Medio | Unifica el estilo |
| 9 | Nameplates, skin de barras, minimapa y chat | Grande | Mucho trabajo visual |
| 10 | Bolsas unificadas | Grande | Reemplaza una parte importante de la UI |
| 11 | HUD de las demás clases | Medio por clase | A medida que juegues otras clases |
| 12 | Más mazmorras, pulido y perfiles | Continuo | — |

## Decisiones (03/12/2026: "todo por ahora, después vamos viendo")

- **Mazmorras:** todas (Clásico, TBC y WotLK). Se cargan por tandas en este orden: primero las del nivel actual (Profundidades de Roca Negra y alrededores), después el resto de Clásico, TBC y WotLK.
- **Clases:** las 10, con un módulo HUD para cada una. El Pícaro ya está hecho; las demás se suman por etapas.
- **Sonidos en alertas:** sí, con los sonidos del juego. Se pueden apagar por alerta desde la configuración.
- **Medidor de daño:** tuyo (por habilidad) y del grupo/banda (por jugador) desde la primera versión.
