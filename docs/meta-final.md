# ForeverHUD: meta final (referencia DragonUI)

Agregado el 04/12/2026. Se suma al plan principal (`plan.md`) cuando se sincronice.

## Meta final: toda la interfaz con estilo propio

Al terminar, ForeverHUD tiene que cambiar el aspecto de **toda** la interfaz, como DragonUI (que lleva el estilo de Dragonflight a 3.3.5a), pero con el estilo propio de ForeverHUD (paneles oscuros con borde dorado) en lugar del de retail.

- **Qué cubre:** marcos de jugador, objetivo, foco, grupo, objetivo del objetivo y del foco; barras de casteo; barras de acción, de mascota y de posturas; menú y barra de bolsas; minimapa; chat; barra de experiencia y reputación; nameplates; tooltips; bolsas; panel de personaje.
- **Arte propio:** las texturas (bordes, marcos redondos de retrato, barras, botones, íconos del menú) se dibujan para ForeverHUD y van en `ForeverHUD\Media`. No se usan texturas sacadas de retail ni de otros addons, porque son arte de Blizzard o de sus autores.
- **Todo es reskin:** los marcos de Blizzard se mantienen y solo cambia su aspecto, así siguen funcionando igual (atajos, macros, vehículo, combate).
- **Modular:** cada parte del reskin se puede apagar por separado para volver al aspecto original de Blizzard.
- **Editor de pantalla:** el modo mover (etapa 2b, hecho) cumple el papel del modo edición de retail.
- **Sin dependencias:** ForeverHUD no depende de DragonUI ni se conecta con él. Si el usuario pasa sus archivos, se usan solo como referencia técnica (qué marcos toca y cómo): se revisa la licencia y no se copia código ni arte.

## Etapas nuevas para la hoja de ruta

| # | Etapa | Esfuerzo | Por qué en este orden |
|---|---|---|---|
| 11b | Texturas propias del estilo ForeverHUD (bordes, retratos redondos, barras, botones, menú) | Medio | Base visual para que todo el reskin se vea parejo |
| 14 | Pulido final: revisar toda la interfaz junta para que se vea como un solo estilo (meta DragonUI) | Continuo | Cierre del proyecto |

## Decisión del 04/12: librerías permitidas

El usuario aprueba usar todas las librerías que hagan falta, si el trabajo queda más prolijo o las funciones más útiles. Esto ajusta la regla "sin dependencias" del plan:

- **Van adentro de ForeverHUD**, en `ForeverHUD\Libs`, cargadas desde el `.toc`. El usuario no tiene que instalar nada aparte, así que ForeverHUD sigue sin depender de otros addons.
- **Solo versiones para 3.3.5a** (`Interface: 30300`). Las de retail rompen el cliente.
- **Licencia revisada** antes de incluir cada una, igual que con DBM.
- **Se suman cuando una etapa las necesita**, no todas de golpe.

| Librería | Para qué | Etapa |
|---|---|---|
| LibStub, CallbackHandler-1.0 | Base que usan casi todas las demás | Al sumar la primera |
| LibHealComm-4.0 | Curaciones entrantes en los marcos | 8, 8b |
| LibRangeCheck-2.0 | Distancia exacta al objetivo y a cada integrante | 8b (y mejora el aviso de Patada) |
| LibGroupTalents-1.0 o LibTalentQuery-1.0 | Talentos y spec de los demás | 8 (BiS y GearScore por spec), 8c (roles) |
| AceComm-3.0 + AceSerializer-3.0 | Pasar datos entre jugadores con ForeverHUD (chequeo de roles, GearScore) | 8, 8c |
| LibSharedMedia-3.0 | Elegir texturas, fuentes y sonidos de otros addons | 9, 11b |
| LibDualSpec-1.0 | Un perfil por spec que cambia solo | 12 |
| LibButtonGlow-1.0 | Brillo de proc en los botones de acción, igual al de Blizzard | 9 |

**Pendiente:** que el usuario pase las carpetas `Libs` de addons de 3.3.5a que ya tenga (Skada, Recount, Omen, Grid, VuhDo, Bartender4, GearScoreLite) para revisar versiones y licencias.

## Inventario del 04/12 (paquete de addons del usuario)

- Librerías elegidas en `libs-disponibles/` (ver su `LEEME.md`): versiones, licencias y en qué etapa entra cada una. Faltan LibHealComm-4.0, LibRangeCheck-2.0 y LibButtonGlow-1.0.
- **DragonUI es MIT:** su código está en `referencias/DragonUI` (sin arte) y se puede reutilizar manteniendo su aviso de copyright. Cambia lo dicho arriba sobre "no copiar código": se puede copiar código de DragonUI con atribución; el arte sigue sin usarse.
- **04/12, más referencias:** Bistooltip (MIT, listas BiS de WotLK) y AtlasLoot_WrathoftheLichKing (GPL v2, solo como referencia de datos) en `referencias/`. Ver `referencias/LEEME.md`.

## Guía de profesiones (idea de un amigo del usuario, 04/12)

Un módulo nuevo, `ForeverHUD_Professions` (LoadOnDemand), con una guía de todas las profesiones de WotLK que se adapta a tu nivel de habilidad actual.

**Profesiones:** las 11 principales (Alquimia, Herrería, Encantamiento, Ingeniería, Herboristería, Inscripción, Joyería, Peletería, Minería, Desuello, Sastrería) y las secundarias (Cocina, Primeros auxilios, Pesca), de 1 a 450.

### 1. Ruta de subida por nivel
- **Qué craftear en cada tramo**, por ejemplo: "de 350 a 375, 25 Brazales X". Toma tu habilidad actual del juego y muestra el paso que te toca.
- **Alternativas** por si un ingrediente está muy caro o es difícil de conseguir.
- **Avisos de color:** cuándo la receta se vuelve amarilla, verde o gris (por ejemplo, "a 365 se vuelve amarilla, conviene pasar a la siguiente").
- **Lista de compras:** todos los materiales del tramo, cuántos tenés en las bolsas y cuántos te faltan.
- **Ítems recomendados para craftear** por profesión: los que dan buena ganancia o te sirven a vos.

### 2. Dónde se consigue cada receta
- **Tipo de origen:** instructor, vendedor, botín (de mazmorra o banda, como Prueba del Cruzado o Ulduar), reputación, misión o descubrimiento.
- **NPC con nombre y ubicación en el mapa:** marca sobre el mapa del mundo de Blizzard (y en el mapa propio si es dentro de una instancia), con el nombre del NPC, la zona y las coordenadas. Por ejemplo, la vara de encantamiento de 350: si te la enseña un instructor o si se compra a un vendedor de Shattrath.
- **Recetas de existencias limitadas:** si el vendedor tiene pocas unidades, cuánto tarda en reponerse.
- **Recetas de jefes:** qué jefe la suelta, en qué dificultad, y conexión con el panel de jefes de los mapas.

### 3. Reputaciones útiles
- Qué facciones dan recetas o ayudas para cada profesión, a qué nivel de reputación y cuánto cuestan. Por ejemplo, el Kirin Tor para encantadores.
- Resalta las que te faltan según tu reputación actual.

### 4. Dónde farmear los materiales
- Mejores lugares para cada material, con marca en el mapa. Por ejemplo: paños de seda en el Monasterio Escarlata, menas por zona, hierbas por zona.

### Integración
- Panel propio, más un botón en la ventana de profesión de Blizzard que abre la guía en el paso que corresponde.
- La receta del paso actual se resalta en la ventana de profesión.
- Tooltip de materiales: "lo usás en tu siguiente paso de Sastrería".

### Fuentes de datos
- **Rutas de subida:** guías conocidas de WotLK, escritas a mano por profesión.
- **Recetas, materiales y orígenes:** base de datos de AzerothCore (instructores, vendedores con existencias y tiempo de reposición, botín) y AtlasLoot_Crafting (GPL v2, solo como referencia de datos).
- **Ubicación de NPCs:** AzerothCore (posiciones de los NPC, el mismo método que se usó para los jefes en los mapas) o la base de datos de Questie-335.
- **Precios:** el 3.3.5a no tiene precios de subasta sin escanear la casa de subastas. Opcional más adelante: un escaneo propio simple para estimar qué alternativa conviene.

### Etapa
| # | Etapa | Esfuerzo | Por qué |
|---|---|---|---|
| 15 | Guía de profesiones: motor (habilidad actual, panel, lista de compras, marcas en el mapa) y luego datos por profesión, de a una | Grande (sobre todo los datos) | Independiente del resto; reusa el motor de marcas de los mapas |
