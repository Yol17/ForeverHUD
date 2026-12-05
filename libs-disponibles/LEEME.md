# Librerías disponibles para ForeverHUD

Sacadas el 04/12/2026 de los addons de 3.3.5a del usuario (todos con `Interface: 30300`). Se eligió la copia más nueva de cada una. Ninguna usa funciones de versiones más nuevas del juego.

**Se cargan solo las que una etapa necesita:** se copian a `ForeverHUD\Libs` y se agregan al `.toc`. Cargadas desde la v1.21.0 (paso 8b.2): LibStub, CallbackHandler-1.0 y LibHealComm-4.0 (con ChatThrottleLib); desde la v1.21.1, LibRangeCheck-2.0.

| Librería | Versión | De dónde | Licencia | Para qué | Etapa |
|---|---|---|---|---|---|
| LibStub | — | Mapster | Dominio público | Base de todas | Al sumar la primera |
| CallbackHandler-1.0 | 8 | OmniBar | BSD (Ace3) | Base de eventos | Al sumar la primera |
| AceComm-3.0 (+ ChatThrottleLib) | 14 | OmniBar | BSD (Ace3); ChatThrottleLib dominio público | Pasar datos entre jugadores con ForeverHUD | 8, 8c |
| AceSerializer-3.0 | 5 | OmniBar | BSD (Ace3) | Empaquetar esos datos | 8, 8c |
| LibSharedMedia-3.0 | 3030002 | Grid2 | LGPL 2.1 | Texturas, fuentes y sonidos de otros addons | 9, 11b |
| LibDualSpec-1.0 | 12 | Grid2 | BSD | Perfil por spec | 12 |
| LibGroupTalents-1.0 + LibTalentQuery-1.0 | — | Grid2 | LGPL 2.1 | Talentos y spec de los demás | 8, 8c |
| SpecializedAbsorbs-1.0 | 3 | Grid2 | Sin licencia declarada (solo referencia) | Escudos de absorción en los marcos | 8b |
| AbsorbsMonitor-1.0 | 90004 | DragonUI | GPL | Ídem, alternativa | 8b |
| LibSwingTimer-1.0 | 2 | DragonUI | MIT | Swing timer (ForeverHUD ya tiene uno propio) | Referencia |
| LibItemSearch-1.0 | 2 | Bagnon | Sin licencia declarada (solo referencia) | Búsqueda en las bolsas | 10 |
| LibBossIDs-1.0 | — | Recount | Dominio público | IDs de jefes para detectar peleas | 7, 13 |
| LibHealComm-4.0 | 66 (v1.6.6) | Pasada por el usuario | Sin licencia declarada (de uso común dentro de otros addons) | Curaciones entrantes en los marcos | 8, 8b |
| LibRangeCheck-2.0 | r112 (3.5.5) | Pasada por el usuario | Dominio público | Distancia exacta a cada jugador | 8b (y mejora el aviso de Patada) |

## Las que faltan

El usuario pasó las tres que faltaban (04/12):

- **LibHealComm-4.0 v1.6.6:** es para 3.3.5a (`Interface: 30300`) y no usa funciones nuevas. **Lista para usar** (arriba en la tabla).
- **LibRangeCheck-2.0:** la primera versión que pasó el usuario era la de retail (queda en `referencias/libs-retail`). Después pasó la **r112 para 3.3.5a**, que compila con Lua 5.1 y no usa funciones nuevas: **lista para usar** (arriba en la tabla).
- **LibButtonGlow-1.0 v1.3.7:** es para retail y los clientes Classic nuevos. Usa una textura (`SpellActivationOverlay\IconAlert`) que el cliente 3.3.5a no tiene y animaciones de transparencia (`SetFromAlpha`/`SetToAlpha`) que en 3.3.5a se hacen con `SetChange`. Quedó en `referencias/libs-retail`. **Se adapta en la etapa 9 u 11b** con una textura propia de brillo.

## Licencias

- Si se incluye una librería **GPL** (AbsorbsMonitor), ForeverHUD tendría que compartirse con licencia GPL. Para uso propio no cambia nada, pero si se publica conviene preferir SpecializedAbsorbs o una propia.
- Las de **sin licencia declarada** se usan solo como referencia hasta confirmar la licencia.
