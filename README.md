# ForeverHUD

HUD de combate y suite de utilidades para **World of Warcraft WotLK 3.3.5a**, con estilo WoW: Forever (paneles oscuros con borde dorado).

**Versión actual:** 1.2.0, con HUD base (vida, recurso, swing timer), módulo de Pícaro (combos, auras, venenos, cooldowns), ventana de configuración, modo mover, perfiles, botón del minimapa y barras de acción apiladas al medio.

## Instalación

1. En esta página: **Code > Download ZIP**.
2. Borrar la carpeta `ForeverHUD` vieja de `Interface\AddOns` (así no quedan archivos de versiones anteriores).
3. Descomprimir y copiar la carpeta `ForeverHUD` (la de adentro) a `World of Warcraft\Interface\AddOns\`.
4. Tiene que quedar `Interface\AddOns\ForeverHUD\ForeverHUD.toc`.
5. **Cerrar el juego por completo** y volver a abrirlo (con `/reload` no alcanza para addons nuevos).

## Comandos

| Comando | Qué hace |
|---|---|
| `/fhud` | Abrir la configuración (también en Interfaz > AddOns) |
| `/fhud help` | Lista de comandos |
| `/fhud mover` / `lock` | Modo mover: todos los elementos a la vez, con grilla |
| `/fhud scale 1.2` | Tamaño (0.5 a 2) |
| `/fhud fade on\|off` | Atenuar fuera de combate |
| `/fhud swing on\|off` | Swing timer |
| `/fhud cd on\|off` | Fila de cooldowns |
| `/fhud auras on\|off` | Barras de auras |
| `/fhud reset` | Configuración por defecto |

## Plan

Ver [docs/plan.md](docs/plan.md).
