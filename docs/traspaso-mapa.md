# Traspaso: mapa del mundo con misiones (etapa 10), 09/12/2026

**Actualizado 10/12/2026:** todo lo de abajo se resolvió en la v1.36.0 (falta probarla en el juego). Estado y próximos pasos: `docs/plan.md`, sección "10.4".

Nota para retomar en un chat nuevo. Leer también `docs/plan.md` (sección "Etapa 10").

## Qué quiere el usuario
- Un solo mapa (sin grande/chico), en ventana, que se pueda usar caminando, sin las franjas negras.
- Disposición de su dibujo (maqueta aprobada, hecha sobre su captura): mapa arriba a la izquierda, lista de misiones a la derecha en recuadros, abajo a la izquierda objetos/recompensa y abajo al centro la descripción.
- Misiones al estilo Questie: ! para tomar, ? para entregar, objetivos en el mapa. Base: Questie-335 (GPLv3, en español), ya en `ForeverHUD_Quests`.
- Prefiere el aspecto de Blizzard con plus, cosas claras y no apretadas, y ver maquetas grandes antes de programar. No agregar lo que el juego ya trae.
- Dice que "hubo una etapa en la que el mapa estaba perfecto y después dejó de estar". Versiones que tocaron el mapa: 1.27.0 (etapa 9, estilo dorado), 1.27.1, 1.27.2, 1.28.0, 1.28.1, 1.28.3, 1.29.0 (vuelta a Blizzard), 1.34.0 (ventana única). Preguntarle cuál era.

## Estado en v1.35.2 (capturas del usuario)
- La ventana única ya se arma (vista grande de Blizzard con lista, en ventana), pero se ve rara: el panel de la derecha (lista de Blizzard) queda vacío con una franja amarilla, la barra de arriba sigue siendo la de pantalla completa.
- Los puntos de objetivos son demasiados: zonas enteras tapadas de puntos rojos (por ejemplo Corona de Hielo). Hay que agrupar (un punto por grupo o zonas sombreadas, como hace Questie con los clusters) y bajar mucho la cantidad.
- No se ven los ! en zonas con misiones disponibles (en Dalaran sí aparecen algunos). Revisar el filtro de disponibles y el cálculo de misiones hechas (`QueryQuestsCompleted`).
- La lista de la derecha no muestra misiones: la de Blizzard solo lista las misiones de la zona con datos del servidor (POI). Probablemente convenga una lista propia (misiones del registro en la zona + disponibles cerca) en lugar de forzar la de Blizzard.

## Idea para seguir
Armar el mapa como ventana propia (no forzar la vista grande de Blizzard): marco de Blizzard, `WorldMapDetailFrame` reubicado, y paneles propios para lista, objetivos/recompensa y descripción. Mostrar maqueta antes.
