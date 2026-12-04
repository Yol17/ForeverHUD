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
