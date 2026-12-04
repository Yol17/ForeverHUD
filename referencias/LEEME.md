# Referencias

## DragonUI (v3.0, NeticSoul)

Código de DragonUI para 3.3.5a, **sin texturas ni fuentes**, como referencia técnica para el reskin (etapas 8, 9 y 11b).

- **Licencia del código: MIT** (`DragonUI/LICENSE.txt`). Se puede reutilizar y modificar si se mantiene el aviso de copyright de NeticSoul y DragonUI contributors en lo que se copie.
- `DragonUI/LICENSES` y `THIRD_PARTY_NOTICES.md` listan lo que DragonUI tomó de otros proyectos (Ace3, DragonflightUI, KPack, RetailUI, NotPlater, Combuctor, fuentes OFL y Typodermic). Si se copia una parte que viene de uno de esos, vale la licencia de ese proyecto.
- **El arte no se incluye ni se usa:** las texturas imitan las de retail (arte de Blizzard), y la regla del plan es dibujar texturas propias (etapa 11b).
- No se carga en el juego: no tiene `.toc` en `Interface\AddOns`, solo está en el repositorio para leerlo.

## Bistooltip (v1.0.0-3.3.5a, Hellixoid y otros)

Listas de BiS por clase, spec y fase de WotLK, y de dónde sale cada objeto. Base para el BiS en el tooltip (etapa 8). **Usado en la v1.17.0:** `herramientas/bisgen.py` pasa las listas, el origen de los objetos y las equivalencias de facción a `ForeverHUD_BiS/Data` con formato propio y nombres en español (licencia en `ForeverHUD_BiS/LICENSE-Bistooltip.txt`).

- **Licencia: MIT** (`Bistooltip/LICENSE`). Se pueden reutilizar los datos y el código manteniendo el aviso de copyright de Hellixoid.
- Archivos clave: `Bistooltip_wowtbc_bislists.lua` (listas BiS), `Loot_Sources.lua` (de dónde cae cada objeto), `Bistooltip_horde_to_ali.lua` (equivalencias entre facciones), `Bistooltip_classes.lua` (clases y specs).
- Sin su carpeta `Libs` (son Ace3 y similares, que ya están en `libs-disponibles`).

## AtlasLoot_WrathoftheLichKing (v5.11.04, Hegarol)

Botín de cada jefe de las mazmorras y bandas de WotLK, con los IDs de los objetos y la dificultad. Base para "botín para tu clase" en el panel de jefes (etapa 7.3) y "dónde cae" del BiS.

- **Licencia: GPL v2** (`LICENSE-AtlasLoot-GPL2.txt`). Copiar sus tablas tal cual obligaría a que ForeverHUD sea GPL. Por eso se usa **solo como referencia**: de ahí se sacan los datos (qué objeto cae de qué jefe) y se arman las tablas propias con otro formato. Si algún día se decide que ForeverHUD sea GPL, se pueden copiar directo.

## No guardados en el repositorio

- **Questie-335** (10.0.1-335, 128 MB): base de datos de misiones, incluidas las de cada mazmorra. No trae archivo de licencia en la carpeta. Es muy grande para el repositorio: si hace falta para "misiones de la mazmorra", se extraen solo las de las instancias de WotLK.
- **Atlas** (1.17.0, 37 MB, casi todo imágenes): mapas de Clásico y TBC, fuera del alcance (los mapas son solo de WotLK).
- **Carpetas `Blizzard_`**: solo traen un archivo de firma (`.pub`) de 257 bytes, sin código. El código de esas ventanas está dentro de los archivos MPQ del cliente.
