# Librerías disponibles para ForeverHUD

Sacadas el 04/12/2026 de los addons de 3.3.5a del usuario (todos con `Interface: 30300`). Se eligió la copia más nueva de cada una. Ninguna usa funciones de versiones más nuevas del juego.

**Todavía no se cargan.** Cuando una etapa necesite una, se copia a `ForeverHUD\Libs` y se agrega al `.toc`.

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

## Las que faltan

No venían en el paquete y hay que conseguirlas en versión 3.3.5a:

- **LibHealComm-4.0:** curaciones entrantes en los marcos (etapas 8 y 8b).
- **LibRangeCheck-2.0:** distancia exacta a cada jugador (8b y el aviso de Patada).
- **LibButtonGlow-1.0:** brillo de proc en los botones de acción (9).

## Licencias

- Si se incluye una librería **GPL** (AbsorbsMonitor), ForeverHUD tendría que compartirse con licencia GPL. Para uso propio no cambia nada, pero si se publica conviene preferir SpecializedAbsorbs o una propia.
- Las de **sin licencia declarada** se usan solo como referencia hasta confirmar la licencia.
