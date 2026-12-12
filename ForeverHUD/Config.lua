-- ForeverHUD - Config.lua
-- Ventana de configuracion (/fhud) y acceso desde Interfaz > AddOns.
-- Las paginas de cada clase las agrega su modulo con M:ConfigPages().

local H = ForeverHUD
local C = {}
H.Config = C

local floor, format = math.floor, string.format
local WIN_W, WIN_H = 750, 630
local NAV_W = 200
local TOP_Y = -44 -- donde empieza el contenido de la pagina (abajo del titulo)
local NAV_TOP = -74 -- (v1.63) donde empieza el arbol de secciones (abajo del buscador)
local CONTENT_W = WIN_W - NAV_W - 44
local GOLD_HEX = "|cffe6c34c"

local nameCount = 0
local function NewName()
    nameCount = nameCount + 1
    return "ForeverHUDCfgW" .. nameCount
end

local function Pct(v) return floor(v * 100 + 0.5) .. "%" end
local function Dec(v) return format("%.2f", v) end
local function Int(v) return tostring(floor(v + 0.5)) end

-- Para buscar: minusculas, sin tildes, sin colores
local ACC = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n" }
local function Norm(t)
    t = tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    t = t:gsub("[\195][\128-\191]", function(ch) return ACC[ch] or ch end)
    return (t:lower())
end

---------------------------------------------------------------------------
-- (v1.65) Textos para el que nunca jugo
---------------------------------------------------------------------------
-- Para que sirve cada pagina (y cada pestaña). Va arriba del contenido.
local DESC = {
    home = "Por dónde empezar: tres pasos y las palabras del juego que vas a ver en este menú.",
    bars = "Las dos barras del medio de la pantalla: tu vida y tu recurso (maná, energía, ira o poder rúnico).",
    rogue = "Lo propio del Pícaro: los puntos de combo (golpes guardados para un remate) y el aviso de venenos.",
    myclass = "Lo propio de tu clase: qué efectos y recargas vienen armados para cada forma de jugarla.",
    auras = "Qué efectos querés ver. Aura: cualquier efecto que tenés encima o que le pusiste al enemigo, bueno o malo.",
    auragroups = "Cómo y dónde se ven tus efectos: cada grupo es una fila de íconos o barras que acomodás a tu gusto.",
    auracond = "Cuándo aparece cada efecto: por ejemplo, solo en combate o solo si le quedan pocos segundos.",
    cooldowns = "Muestra cuándo podés volver a usar tus habilidades. Cooldown (recarga): la espera entre un uso y el siguiente.",
    trinkets = "Abalorios (objetos equipados con un efecto extra) e inventos de ingeniería: cuándo se pueden volver a usar.",
    alerts = "Avisos grandes en el medio de la pantalla: vida baja, efectos que se activan y otros momentos importantes.",
    castbar = "Muestra qué está lanzando el enemigo y cuánto le falta, para cortarlo a tiempo (interrumpir).",
    castlist = "Qué hechizos enemigos vale la pena cortar: los peligrosos se marcan en rojo y te avisan.",
    threat = "Amenaza (aggro): cuánto te quiere pegar el enemigo. Sirve para no robarle los golpes al tanque.",
    meter = "Cuánto daño y cuánta curación hace cada uno del grupo, pelea por pelea.",
    raidframes = "Los recuadros con la vida de cada compañero del grupo o la banda (hasta 40 jugadores).",
    raidstyle = "Cómo se ven esos recuadros: textos, colores e íconos de lo que le pasa a cada uno.",
    clicks = "Curar con un clic: elegís qué hechizo sale con cada botón del mouse sobre un compañero.",
    raidcds = "Las habilidades importantes de tus compañeros (las que salvan la pelea) y cuándo vuelven a estar listas.",
    raidfight = "Una ventanita con lo clave de la pelea: maná de los sanadores, amenaza sobre el jefe y quién murió.",
    raidleader = "Herramientas para el que arma el grupo: marcas, cuenta regresiva, chequeo de listos y de roles.",
    raiddebuffs = "Qué efectos malos (debuffs) tiene el jefe, para saber si falta alguno que la banda le debería poner.",
    unitframes = "Los recuadros de arriba a la izquierda: tu personaje, tu objetivo (a quién elegiste) y el foco.",
    interface = "Las barras de acción (los botones de tus habilidades) y el botón de ForeverHUD en el minimapa.",
    buttons = "Cómo se ven los botones de las barras de acción: borde, números de recarga y nombre de las macros.",
    nameplates = "Placas de nombre: las barritas de vida que flotan arriba de cada enemigo.",
    tooltips = "Cuadros de información: el recuadro que aparece al pasar el mouse por un objeto o un jugador.",
    minimapskin = "El mapa chico redondo de arriba a la derecha: forma, zoom con la rueda, reloj y coordenadas.",
    chat = "La ventana de mensajes: aspecto, copiar textos y abrir los enlaces con un clic.",
    skins = "El aspecto de las ventanas del juego (bolsas, personaje, misiones…): fondo oscuro y borde dorado.",
    charpanel = "El panel de tu personaje (tecla C): tu equipo y tus estadísticas, más claro y ordenado.",
    talents = "La ventana de talentos (tecla N): las mejoras que elegís para tu personaje a medida que subís de nivel.",
    talentside = "La columna al costado de los talentos: builds guardadas y la otra rama de talentos (spec).",
    tradeskill = "La ventana de profesiones (cocina, herrería, alquimia…), más alta para ver más recetas.",
    bags = "Tus bolsas y el banco en una sola ventana, con buscador, orden y filtros.",
    worldmap = "El mapa grande (tecla M): tamaño, transparencia mientras caminás y coordenadas.",
    quests = "Las misiones en el mapa: dónde tomarlas (!), dónde entregarlas (?) y dónde están los objetivos.",
    questhelp = "Ayudas para misiones: en el minimapa y en los cuadros de información, qué bicho u objeto te sirve.",
    questguide = "El registro de misiones (tecla L), con una guía de misiones de clase, cadenas y reputaciones.",
    dungeons = "Mapas de las mazmorras y bandas: dónde estás, dónde está tu grupo y marcas con los jefes.",
    gear = "El nivel de tu equipo: un número sobre cada objeto y el GearScore (un puntaje de todo tu equipo).",
    bis = "Mejor equipo (BiS, «lo mejor en su lugar»): qué objeto conviene en cada lugar y dónde se consigue.",
    vendor = "Al hablar con un vendedor: vende lo que no sirve (gris) y repara el equipo solo.",
    reminders = "Recordatorios antes de pelear: comida, frasco, tu buff de clase (efecto bueno) y durabilidad del equipo.",
    gold = "Cuánto oro ganaste en la sesión y cuánto valen los objetos que juntaste.",
    general = "Opciones de todo ForeverHUD: tamaño general, transparencia, borde y sonidos.",
    screen = "Dónde va cada cosa en la pantalla: mover, cambiar el tamaño u ocultar cada parte.",
    profiles = "Copiar la configuración de otro personaje tuyo o volver todo a como venía.",
    auraspec = "Un armado distinto de efectos para cada juego de talentos (spec), por si jugás de dos formas.",
    auraexport = "Pasar tu armado de efectos a otro personaje o a un amigo, como un texto para copiar y pegar.",
}

-- Palabras del juego: se explican solas en los tooltips la primera vez que aparecen
-- (patron sin tildes y en minusculas, explicacion)
local GLOSS = {
    { "cooldown interno", "Cooldown interno (ICD): la espera mínima entre dos activaciones de un efecto." },
    { "icd", "ICD (cooldown interno): la espera mínima entre dos activaciones de un efecto." },
    { "cooldowns?", "Cooldown (recarga): la espera para volver a usar algo." },
    { "procs?", "Proc: un efecto que se activa solo, de vez en cuando." },
    { "debuffs?", "Debuff: un efecto malo (veneno, maldición, lentitud)." },
    { "buffs?", "Buff: un efecto bueno, que te hace más fuerte." },
    { "dots?", "DoT: daño que sigue haciendo efecto durante unos segundos." },
    { "aggro", "Aggro: tener la atención del enemigo; te pega a vos." },
    { "amenaza", "Amenaza: cuánto te quiere pegar el enemigo." },
    { "hud", "HUD: lo que ForeverHUD dibuja en el medio de la pantalla." },
    { "abalorios?", "Abalorio: un objeto equipado que da un efecto extra." },
    { "bis", "BiS: «lo mejor en su lugar», el mejor objeto para cada lugar del equipo." },
    { "gearscore", "GearScore: un puntaje de todo tu equipo; más alto, mejor equipado." },
    { "nameplates", "Nameplates (placas de nombre): las barritas de vida arriba de cada enemigo." },
    { "tooltips?", "Tooltip (cuadro de información): el recuadro que sale al pasar el mouse." },
    { "specs?", "Spec: la forma de jugar la clase según tus talentos." },
    { "stacks", "Stacks: cuántas veces se acumuló un mismo efecto." },
    { "foco", "Foco: un segundo objetivo que marcás para vigilarlo sin dejar de pegarle al tuyo." },
    { "interrumpir", "Interrumpir: cortar el hechizo que está lanzando el enemigo." },
    { "trash", "Trash: los enemigos comunes de una mazmorra, los que no son jefes." },
    { "ready check", "Ready check: el líder pregunta si todos están listos para pelear." },
    { "macros?", "Macro: un botón armado por vos que hace varias cosas." },
    { "totems?", "Tótem: un objeto que el Chamán pone en el piso y da efectos alrededor." },
    { "id", "ID: el número que identifica a un hechizo u objeto." },
}

-- Ayuda de las opciones que no traian su propia explicacion (por el texto de la opcion).
-- [1] = que hace, [2] = cuando conviene
local HELP = {
    ["Activar alertas"] = { "Prende los avisos grandes en el medio de la pantalla.", "Apagalo si preferís la pantalla limpia." },
    ["Tamaño del texto"] = { "Qué tan grandes se ven las letras del aviso." },
    ["Duración"] = { "Cuántos segundos queda el aviso en pantalla." },
    ["Vida baja"] = { "Avisa cuando tu vida baja de este porcentaje.", "Subilo si solés morir sin darte cuenta." },
    ["Abrir Auras y efectos"] = { "Lleva a Auras y efectos, donde se eligen los efectos que querés ver." },
    ["Cómo se ven..."] = { "Lleva a la pestaña Cómo se ven: forma, lugar y tamaño de cada grupo." },
    ["Agregar"] = { "Suma lo que escribiste a la lista." },
    ["Quitar"] = { "Saca de la lista lo que elegiste." },
    ["<"] = { "Página anterior de la lista." },
    [">"] = { "Página siguiente de la lista." },
    ["Borrar"] = { "Borra lo elegido. No se puede deshacer." },
    ["Activar"] = { "Prende o apaga esta parte entera." },
    ["Objetivo"] = { "Muestra la barra de casteo de tu objetivo (el enemigo que elegiste)." },
    ["Foco"] = { "Muestra la barra de casteo de tu foco.", "Útil si tenés que cortar a un enemigo mientras le pegás a otro." },
    ["Ícono"] = { "Muestra el dibujo del hechizo al lado de la barra." },
    ["Se puede interrumpir"] = { "Color de la barra cuando el hechizo se puede cortar." },
    ["No se puede"] = { "Color de la barra cuando el hechizo no se puede cortar." },
    ["Peligroso"] = { "Color de la barra para los hechizos de la lista de peligrosos." },
    ["También con el foco"] = { "Avisa también por los hechizos de tu foco." },
    ["Solo si estoy al alcance"] = { "Avisa solo si estás lo bastante cerca para cortarlo.", "Evita avisos que no podés aprovechar." },
    ["Avisar al empezar"] = { "Avisa en cuanto el enemigo empieza un hechizo peligroso.", "Si sos el encargado de cortar, conviene prendido." },
    ["Texto grande"] = { "Muestra el aviso con letras grandes en el medio de la pantalla." },
    ["Filas"] = { "Cuántos renglones se ven a la vez." },
    ["Habilidades en el resumen al chat"] = { "Cuántas habilidades de cada uno se escriben al mandar el resumen al chat." },
    ["Mostrar / ocultar"] = { "Abre o cierra la ventana." },
    ["También en grupo (5)"] = { "Lo muestra también en grupos de 5, no solo en banda.", "Prendelo si jugás mazmorras." },
    ["Maná de los sanadores"] = { "Cómo se muestra el maná (la energía para curar) de los sanadores." },
    ["Amenaza del jefe"] = { "Cómo se muestra a quién le quiere pegar el jefe." },
    ["% del foco a la derecha (F 45%)"] = { "Muestra también tu amenaza sobre el foco, a la derecha." },
    ["Amarillo desde"] = { "Desde qué porcentaje de amenaza la barra se pone amarilla (cuidado)." },
    ["Rojo y aviso desde"] = { "Desde qué porcentaje se pone roja y te avisa.", "Bajalo si te cuesta frenar a tiempo." },
    ["Bajo"] = { "Color de la barra con poca amenaza (estás tranquilo)." },
    ["Amarillo"] = { "Color de la barra cuando te estás acercando al tanque." },
    ["Rojo / aggro"] = { "Color de la barra cuando el enemigo te va a pegar a vos." },
    ["Opacidad del fondo"] = { "Qué tan oscuro es el fondo de las ventanas de ForeverHUD." },
    ["Color del borde"] = { "Usa el color de tu clase en el borde, en vez del dorado." },
    ["Opacidad atenuado"] = { "Qué tan transparente queda el HUD fuera de combate.", "Bajalo si te molesta cuando no estás peleando." },
    ["Restablecer toda la configuración"] = { "Vuelve todo ForeverHUD a como venía. Pide confirmación y no se puede deshacer." },
    ["Alto de la barra"] = { "Qué tan gruesa es la barra." },
    ["Texto"] = { "Qué se escribe sobre la barra: números, porcentaje o nada." },
    ["Tamaño del número"] = { "Qué tan grande se ve el número sobre la barra." },
    ["Color por defecto"] = { "Vuelve al color con que venía." },
    ["Copiar desde"] = { "Elegí de qué personaje tuyo copiar." },
    ["Copiar a este personaje"] = { "Copia la configuración del personaje elegido a este. Pide confirmación.", "Al crear un personaje nuevo, para no armar todo de cero." },
    ["Borrar de la lista"] = { "Borra la configuración guardada de ese personaje." },
    ["Ir a Perfiles"] = { "Lleva a la página Perfiles." },
    ["Ver los efectos de mi clase"] = { "Lleva a Auras y efectos." },
    ["Ver mis cooldowns"] = { "Lleva a Cooldowns y abalorios." },
    ["Grupo"] = { "En qué grupo (fila de íconos o barras) aparece este efecto." },
    ["Dónde"] = { "A quién mirar: a vos, a tu objetivo, a tu foco o a tu mascota." },
    ["Color"] = { "El color de la barra de este efecto." },
    ["Condiciones..."] = { "Lleva a la pestaña Cuándo aparecen para este efecto." },
    ["Forma"] = { "Cómo se dibuja el grupo: íconos o barras con el tiempo." },
    ["Dónde va"] = { "En qué lugar de la pantalla va el grupo. «Suelto» se acomoda con el Modo mover." },
    ["Crece"] = { "Hacia dónde se agregan los efectos nuevos del grupo." },
    ["Orden"] = { "En qué orden se acomodan los efectos dentro del grupo." },
    ["Cuándo se ve"] = { "Si el grupo se ve siempre, solo en combate o solo con un objetivo elegido.", "«Solo en combate» deja la pantalla limpia mientras caminás." },
    ["Ancho de barra"] = { "Qué tan largas son las barras del grupo." },
    ["Alto de barra"] = { "Qué tan gruesas son las barras del grupo." },
    ["Tamaño de ícono"] = { "Qué tan grandes son los íconos del grupo." },
    ["Separación"] = { "Espacio entre un ícono o barra y el siguiente." },
    ["Letra"] = { "Tamaño de las letras del grupo." },
    ["Nombre"] = { "Escribe el nombre del efecto." },
    ["Tiempo"] = { "Escribe cuánto le queda al efecto." },
    ["Stacks o cargas"] = { "Escribe cuántas veces se acumuló el efecto." },
    ["Ícono en barras"] = { "Muestra el dibujo del efecto al lado de cada barra." },
    ["Parpadeo al vencer"] = { "Hace titilar el efecto cuando está por terminarse.", "Útil para efectos que tenés que renovar a tiempo." },
    ["Mostrar cooldowns"] = { "Muestra la fila con tus habilidades y cuándo vuelven a estar listas." },
    ["Tamaño de los íconos"] = { "Qué tan grandes son los íconos de la fila." },
    ["Dónde se ven (los que dicen «Uso:»)"] = { "Dónde aparecen los abalorios que se usan con un clic." },
    ["Cuál"] = { "Qué abalorio estás configurando." },
    ["Cooldown interno (s, 0 = aprender)"] = { "Cada cuánto puede volver a activarse solo. Con 0, ForeverHUD lo aprende mirándolo." },
    ["Aura"] = { "De qué efecto son estas condiciones." },
    ["Volver a la lista"] = { "Vuelve a la pestaña Qué vigilar." },
    ["Mostrar"] = { "Qué se muestra en esta lista." },
    ["Usar un armado distinto para cada juego de talentos"] = { "Guarda una lista de efectos aparte para cada spec.", "Si jugás de dos formas (por ejemplo, daño y curación)." },
    ["Auras y grupos (lista, forma, lugar y tamaños)"] = { "Esta parte cambia sola al cambiar de talentos." },
    ["Fila de cooldowns (tamaño, cuáles y dónde)"] = { "Esta parte cambia sola al cambiar de talentos." },
    ["Borrar el armado de los otros talentos"] = { "Borra lo guardado para el otro juego de talentos. Pide confirmación." },
    ["Importar"] = { "Carga un armado pegado como texto. Pide confirmación antes de reemplazar." },
    ["Mostrar el panel"] = { "Muestra el panel en la pantalla." },
    ["Mostrar puntos de combo"] = { "Muestra los puntos de combo: golpes guardados para gastar en un remate." },
    ["Color de los combos"] = { "Color de los puntos de combo." },
    ["Color con 5 combos"] = { "Color cuando tenés los 5 puntos: momento de rematar." },
    ["Avisar si falta veneno o está por vencer"] = { "Avisa si a tus armas les falta el veneno o se está por terminar.", "Prendido siempre: sin veneno pegás mucho menos." },
    ["Avisar cuando quedan menos de"] = { "Cuántos minutos antes de que se termine te avisa." },
    ["Objetos que cuenta"] = { "Qué objetos suma al valor de lo que juntaste." },
    ["En el ready check"] = { "Te recuerda lo que falta cuando el líder pregunta si están listos." },
    ["Al unirte a un grupo"] = { "Te recuerda lo que falta al entrar a un grupo." },
    ["Durabilidad del equipo"] = { "Avisa si tu equipo está muy gastado y hay que repararlo." },
    ["Avisar por debajo de"] = { "Desde qué porcentaje de durabilidad te avisa." },
    ["Comida"] = { "Qué comida te recuerda comer antes de pelear (da un buff)." },
    ["Frasco o elixir"] = { "Qué poción de efecto largo te recuerda tomar." },
    ["Avisar en el chat cuánto ganaste y pagaste"] = { "Al cerrar el vendedor, escribe en el chat lo que vendiste y lo que pagaste de reparación." },
    ["Apilar las barras al medio (principal e inferiores)"] = { "Pone las barras de acción una arriba de la otra en el centro." },
    ["Ocultar los grifos y el fondo de la barra original"] = { "Saca los dibujos de los costados y el fondo de la barra de Blizzard." },
    ["Orden de las filas (de arriba hacia abajo)"] = { "Qué barra va arriba y cuál abajo." },
    ["Tamaño de los botones"] = { "Qué tan grandes son los botones de las barras." },
    ["Mover el menú al costado"] = { "Lleva los botones del menú del juego al costado de la pantalla." },
    ["Mover las bolsas al costado"] = { "Lleva los botones de las bolsas al costado de la pantalla." },
    ["Mascota, posturas, tótems y casteo arriba de las filas"] = { "Acomoda esas barritas arriba de las barras de acción." },
    ["Cómo se acomodan los objetos"] = { "Si las bolsas se ven todas juntas o separadas por tipo de objeto." },
    ["Columnas de las bolsas"] = { "Cuántos casilleros por renglón tiene la ventana de bolsas." },
    ["Columnas del banco"] = { "Cuántos casilleros por renglón tiene el banco." },
    ["Tamaño de la ventana"] = { "Qué tan grande es la ventana." },
    ["Borde del color de la calidad"] = { "Pinta el borde de cada objeto con el color de su calidad (gris, verde, azul, violeta)." },
    ["Número sobre el equipo"] = { "Qué número se escribe sobre las piezas de equipo de las bolsas." },
    ["En el tooltip: cuántos tenés y en qué personaje"] = { "Al pasar el mouse por un objeto, dice cuántos tenés en cada personaje tuyo." },
    ["Qué specs mostrar"] = { "Para qué formas de jugar se muestra el mejor equipo." },
    ["También en objetos que no son BiS"] = { "Avisa también si un objeto sirve aunque no sea el mejor." },
    ["Tu spec"] = { "Tu forma de jugar, para saber qué equipo te conviene." },
    ["Fase (para la ventana y el panel de jefes)"] = { "Qué etapa del juego usar para elegir el mejor equipo disponible." },
    ["Marcar el BiS de tu spec en el botín del panel de jefes"] = { "Resalta en el botín de cada jefe lo que es lo mejor para vos." },
    ["Mostrar el nombre de las macros"] = { "Escribe el nombre de las macros sobre su botón." },
    ["Tamaño de los números"] = { "Qué tan grandes son los números de recarga sobre los botones." },
    ["Mostrar tu posición (flecha)"] = { "Muestra dónde estás en el mapa de la mazmorra." },
    ["Mostrar el grupo o la banda (puntos con el color de clase)"] = { "Muestra a tus compañeros en el mapa de la mazmorra." },
    ["Casteos peligrosos de jefes y trash en la barra de casteo"] = { "Marca como peligrosos los hechizos que hay que cortar en cada mazmorra." },
    ["Marcas también en el mapa del mundo (tecla M)"] = { "Muestra las marcas de jefes también en el mapa grande." },
    ["Transparencia"] = { "Qué tan transparente se ve." },
    ["Revisar mapas del juego"] = { "Busca mapas de mazmorras que el addon todavía no tenga." },
    ["Editor de marcas"] = { "Abre el editor para corregir dónde va cada jefe en el mapa." },
    ["Exportar correcciones"] = { "Arma un texto con tus correcciones de marcas para compartirlas." },
    ["Nivel de objeto sobre cada objeto de tu panel"] = { "Escribe el nivel de cada pieza sobre su casillero en el panel de personaje." },
    ["También en la ventana de inspeccionar"] = { "Lo mismo al inspeccionar a otro jugador." },
    ["Promedio y GearScore abajo del panel"] = { "Escribe el nivel promedio de tu equipo y su GearScore." },
    ["Compartir GearScore y spec con el grupo"] = { "Les manda tu puntaje y tu forma de jugar a los que también usan ForeverHUD." },
    ["Acercar y alejar con la rueda del mouse"] = { "Usa la rueda del mouse sobre el minimapa para hacer zoom." },
    ["Coordenadas"] = { "Escribe tu posición en números, para ubicar lugares que te pasan." },
    ["Botones + y - (abajo a la derecha)"] = { "Muestra los botones de zoom del minimapa." },
    ["Nombre de la zona arriba"] = { "Escribe en qué zona estás arriba del minimapa." },
    ["Reloj abajo"] = { "Muestra la hora abajo del minimapa." },
    ["Ancho"] = { "Qué tan ancho es." },
    ["Alto"] = { "Qué tan alto es." },
    ["Letra del nombre"] = { "Tamaño del nombre arriba de la barra." },
    ["Alto del casteo"] = { "Qué tan gruesa es la barra de casteo debajo de la placa." },
    ["Vida"] = { "Qué se escribe sobre la vida: porcentaje, números o nada." },
    ["Borde más claro en tu objetivo"] = { "Resalta la placa del enemigo que elegiste.", "Útil cuando hay muchos enemigos juntos." },
    ["! Misiones que podés tomar"] = { "Muestra con un ! dónde hay misiones disponibles." },
    ["También las de nivel bajo (grises)"] = { "Muestra también misiones que ya te quedan fáciles." },
    ["También las repetibles y diarias (celestes)"] = { "Muestra también misiones que se pueden hacer más de una vez." },
    ["? Dónde entregar tus misiones completas"] = { "Muestra con un ? a quién entregar las misiones terminadas." },
    ["Misiones en el minimapa"] = { "Muestra los mismos puntos en el minimapa." },
    ["También los objetivos"] = { "Muestra también dónde están los bichos u objetos de tus misiones." },
    ["En los tooltips, para qué misión sirve cada bicho u objeto"] = { "Al pasar el mouse por un enemigo u objeto, dice para qué misión tuya sirve." },
    ["Borrar todo"] = { "Borra toda la lista. Pide confirmación." },
    ["Ver"] = { "Muestra cómo queda." },
    ["Flecha hacia el jugador"] = { "Cuándo se dibuja una flecha que apunta hacia ese compañero." },
    ["Tamaño de"] = { "Elegí si cambiás el tamaño para grupo (5) o para banda." },
    ["Vista previa"] = { "Muestra marcos de ejemplo para ver cómo quedan sin estar en grupo." },
    ["En banda"] = { "Cómo se acomodan los marcos en banda." },
    ["En grupo"] = { "Cómo se acomodan los marcos en grupo de 5." },
    ["Barra de recurso"] = { "De quién se muestra la barra de maná, energía o ira.", "«Solo maná» deja ver solo a los que curan o usan maná." },
    ["Nombre y vida"] = { "Qué se escribe en cada marco." },
    ["Letra de la vida"] = { "Tamaño del número de vida." },
    ["Borde rojo con aggro"] = { "Marca en rojo a quien el enemigo le está pegando.", "Si sos sanador, para ver rápido a quién curar." },
    ["Qué debuffs mostrar"] = { "Qué efectos malos de tus compañeros se muestran.", "Si sos sanador, «los que podés sacar» es lo más útil." },
    ["Nombre del color del debuff"] = { "Pinta el nombre del compañero con el color del efecto malo que tiene." },
    ["Ícono de rol"] = { "Muestra si cada uno es tanque, sanador o daño." },
    ["Marcas de banda"] = { "Muestra las marcas (estrella, calavera…) que puso el líder." },
    ["Solo si sos líder o asistente"] = { "Muestra el panel solo si podés usarlo." },
    ["Mostrar sus recuadros en el modo mover"] = { "Muestra también las partes del juego de Blizzard para moverlas." },
    ["Elegí qué ajustar (* = cambiado)"] = { "Qué parte de la pantalla querés cambiar. El * marca las que ya cambiaste." },
    ["Ocultar"] = { "Oculta esa parte de la pantalla." },
    ["Volver a su lugar original"] = { "Devuelve esa parte a donde venía." },
    ["Restablecer todo"] = { "Devuelve todas las partes a donde venían. Pide confirmación." },
    ["Copiar posiciones"] = { "Copia dónde tenés cada cosa desde otro personaje tuyo." },
    ["Cambiar el aspecto de las ventanas"] = { "Le pone fondo oscuro y borde dorado a las ventanas del juego." },
    ["Tamaño de las ventanas"] = { "Qué tan grandes se ven las ventanas del juego." },
    ["Borde de las ventanas"] = { "Qué borde usan las ventanas del juego." },
    ["Abrir talentos"] = { "Abre la ventana de talentos." },
    ["Estilo ForeverHUD (fondo oscuro, borde dorado)"] = { "Cambia el aspecto de los cuadros de información." },
    ["Objetos: borde del color de la calidad"] = { "Pinta el borde con el color de la calidad del objeto." },
    ["Jugadores: borde del color de la clase"] = { "Pinta el borde con el color de la clase del jugador." },
    ["Nombre del jugador en el color de su clase"] = { "Escribe el nombre con el color de su clase." },
    ["GearScore y nivel de objeto de los jugadores"] = { "Agrega el puntaje del equipo del jugador." },
    ["También en combate"] = { "Muestra los cuadros de información también peleando.", "Apagalo si te tapan la pantalla en las peleas." },
    ["Mejorar los marcos"] = { "Le cambia el aspecto a los recuadros de tu personaje y tu objetivo." },
    ["Estilo"] = { "Qué aspecto tienen los recuadros." },
    ["Vida y recurso"] = { "Qué se escribe sobre la vida y el recurso." },
    ["Nombre del color de la clase"] = { "Escribe los nombres con el color de su clase." },
    ["También el foco (y su objetivo)"] = { "Aplica lo mismo al recuadro del foco." },
    ["Tamaño de la ventana del mapa"] = { "Qué tan grande es el mapa en modo ventana." },
    ["Coordenadas (tuyas y del cursor)"] = { "Escribe tu posición y la del mouse en números." },
    ["Transparencia al caminar"] = { "Qué tan transparente se pone el mapa mientras te movés.", "Así podés caminar con el mapa abierto." },
    ["Tamaño del mapa grande"] = { "Qué tan grande es el mapa maximizado." },
    ["Escala"] = { "El tamaño de todo junto." },
    ["Ancho (objetivo)"] = { "Qué tan larga es la barra de casteo del objetivo." },
    ["Alto (objetivo)"] = { "Qué tan gruesa es la barra de casteo del objetivo." },
    ["Ancho (foco)"] = { "Qué tan larga es la barra de casteo del foco." },
    ["Alto (foco)"] = { "Qué tan gruesa es la barra de casteo del foco." },
    ["Ancho (separada)"] = { "Qué tan larga es la barra de amenaza cuando la sacás del HUD." },
    ["También las de nivel bajo"] = { "Acepta solo también las misiones que ya te quedan fáciles (grises)." },
    ["Rechazar las que comparte alguien que no es amigo ni de tu hermandad"] = { "Si un desconocido te comparte una misión, la rechaza solo.", "Para que no te interrumpan con misiones que no buscabas." },
    ["Rechazar las que comparten en campos de batalla"] = { "Rechaza solo las misiones que te comparten en los campos de batalla (JcJ)." },
    ["También en banda"] = { "Avisa también cuando estás en banda, no solo en grupo de 5." },
    ["Cuando terminás un objetivo"] = { "Avisa al grupo cada vez que terminás una parte de una misión." },
    ["Cuando completás una misión"] = { "Avisa al grupo cuando terminaste toda la misión." },
    ["Cuando aceptás una"] = { "Avisa al grupo cuando tomás una misión nueva." },
    ["Cuando abandonás una"] = { "Avisa al grupo cuando dejás una misión." },
    ["Avisarte si un objeto que juntaste empieza una misión"] = { "Te avisa si recogiste un objeto que da una misión al usarlo.", "Prendido: esas misiones son fáciles de perder." },
    ["Sonido al completar una misión"] = { "Suena cuando terminaste toda la misión." },
    ["Sonido al terminar un objetivo"] = { "Suena cuando terminás una parte de la misión." },
    ["Sonido en cada avance"] = { "Suena cada vez que avanzás, por ejemplo con cada bicho que matás.", "Apagalo si te resulta mucho ruido." },
}

-- Cuando conviene, para opciones que ya traen su explicacion (por el texto de la opcion)
local WHEN = {
    ["Destello en pantalla"] = "Si se te pasan los avisos; apagalo si te molesta el parpadeo.",
    ["Solo enemigos"] = "Casi siempre: los hechizos de tus compañeros no hace falta vigilarlos.",
    ["Nombre en el foco"] = "Si usás foco para cortar a un enemigo en particular.",
    ["Ocultar las barras de casteo de Blizzard del objetivo y del foco"] = "Prendido, para no ver dos barras del mismo hechizo.",
    ["Iluminar y sonar si está lista"] = "Si sos el que corta los hechizos del grupo.",
    ["Mostrar cuánto le falta"] = "Para saber si llegás a cortarlo.",
    ["Al empezar una pelea, mostrar \"Actual\""] = "Prendido, para ver siempre la pelea que estás haciendo.",
    ["Contar mascota, guardianes y tótems (sumados aparte)"] = "Si tu clase pelea con mascota (cazador, brujo, caballero de la muerte).",
    ["Mostrar los que están listos"] = "Apagalo si solo te importa saber cuáles se están recargando.",
    ["Vida de los jefes"] = "En peleas con varios jefes a la vez.",
    ["También sin grupo"] = "Solo si querés verla jugando solo; casi no hace falta.",
    ["Separada del HUD (se mueve aparte en el modo mover)"] = "Si la querés en otro lugar de la pantalla, lejos del HUD.",
    ["Con mascota, mostrar la barra y la lista también sin grupo"] = "Si sos cazador o brujo y tu mascota hace de tanque.",
    ["Mostrar el top del grupo sobre tu objetivo"] = "Si sos tanque, para ver quién está por robarte el enemigo.",
    ["Atenuar el HUD fuera de combate"] = "Si querés la pantalla más limpia cuando no estás peleando.",
    ["Sonidos de ForeverHUD"] = "Apagalo si ya usás otros sonidos o te molestan.",
    ["Mostrar el temporizador de golpe blanco"] = "Para clases que pegan con armas y miden sus golpes (guerrero, cazador).",
    ["Aviso de mascota"] = "Siempre que tu clase pelee con mascota.",
    ["Aviso de arma"] = "Prendido: sin el encantamiento de arma hacés mucho menos daño.",
    ["Solo las mías"] = "En grupo, para no ver las que pusieron los demás.",
    ["En los marcos de banda"] = "Si sos sanador y querés ver tus curas sobre cada compañero.",
    ["Avisar al entrar (proc)"] = "Para efectos que tenés que aprovechar enseguida.",
    ["Avisar si falta en combate"] = "Para efectos que tenés que mantener siempre puestos.",
    ["Vista previa al editar"] = "Prendido mientras armás todo; muestra ejemplos en la pantalla.",
    ["Una sola fila"] = "Si tenés pocas habilidades con recarga.",
    ["Separados del HUD (se mueven aparte en el modo mover)"] = "Si los querés en otro lugar de la pantalla.",
    ["Solo con jefes"] = "Para no llenarte la pantalla con enemigos comunes.",
    ["Al entrar a una mazmorra o banda"] = "Prendido, así no empezás una pelea sin comida o frasco.",
    ["Buffs de las clases del grupo"] = "Si sos el que reparte los buffs de tu clase al grupo.",
    ["Reparar todo automáticamente"] = "Casi siempre: te olvidás de reparar y el equipo se rompe.",
    ["Usar primero el banco de la hermandad"] = "Si tu hermandad te deja reparar con su oro.",
    ["Vender los objetos grises"] = "Siempre: los grises (basura) solo sirven para venderlos.",
    ["Usar la ventana nueva (bolsas y banco juntos)"] = "Apagalo si preferís las bolsas de siempre.",
    ["En rojo lo que tu clase no puede usar"] = "Para no guardar equipo que no te sirve.",
    ["Atajos cortos (S1, C2, A3, M3, RU...)"] = "Si los nombres de las teclas no entran en los botones.",
    ["Números de cooldown"] = "Prendido, para ver cuántos segundos faltan sobre cada botón.",
    ["Canales abreviados ([2], [H], [G], [B]...)"] = "Si el chat se llena y querés más lugar para los mensajes.",
    ["Recordar el canal (al escribir de nuevo sigue en el mismo)"] = "Si hablás mucho por el mismo canal (grupo, hermandad).",
    ["Abrir el mapa al entrar a una instancia"] = "Si recién empezás y no conocés las mazmorras.",
    ["Panel de jefes al costado del mapa (tips y trash)"] = "Si querés saber qué hace cada jefe antes de pelear.",
    ["Tips en pantalla al apuntar a un jefe"] = "Si no conocés la pelea; apagalo cuando ya la sepas.",
    ["Avisar en rojo lo que falta (encantamientos, gemas, hebilla)"] = "En nivel 80, para no olvidarte de mejorar el equipo.",
    ["Borde según la amenaza"] = "Si sos tanque o querés saber quién te está por pegar.",
    ["Modo tanque (al revés)"] = "Solo si sos tanque: marca en rojo los enemigos que NO te pegan a vos.",
    ["Barra de casteo chica"] = "Para ver qué lanza cada enemigo sin elegirlo.",
    ["Puntos de todas las misiones a la vez"] = "Apagalo si el mapa queda muy cargado.",
    ["Usar los marcos de ForeverHUD"] = "Prendido si vas en grupo o banda; más claros que los del juego.",
    ["Más grande si sos sanador"] = "Si curás: vas a mirar estos marcos todo el tiempo.",
    ["Debuffs que podés limpiar"] = "Si tu clase saca efectos malos (sacerdote, paladín, chamán, druida, mago).",
    ["Curaciones entrantes"] = "Si sos sanador, para no curar dos veces al mismo.",
    ["Atenuar fuera de rango"] = "Si sos sanador, para ver a quién no llegás a curar.",
    ["Grilla con imán"] = "Para alinear todo prolijo al moverlo.",
    ["Mostrar el objetivo del objetivo"] = "Si sos tanque o sanador, para ver a quién le pega el enemigo.",
    ["Consultarlo solo cuando están cerca"] = "Prendido: así no se traba el juego preguntando por todos.",
    ["Transparente mientras caminás"] = "Para poder caminar con el mapa abierto.",
}

-- Cuando conviene, para las opciones de tamaño, color y transparencia
local function GenericWhen(n)
    if n:find("transparencia") or n:find("opacidad") then
        return "Bajala si tapa lo que hay detrás; subila si no se lee."
    elseif n:find("separacion") then
        return "Si los íconos quedan muy pegados o muy lejos entre sí."
    elseif n:find("color") then
        return "Para distinguirlo mejor o que combine con el resto."
    elseif n:find("escala") or n:find("tamano") or n:find("ancho") or n:find("alto") or n:find("letra")
        or n:find("columnas") or n:find("filas") then
        return "Si se ve muy chico, muy grande o tapa otra cosa."
    end
end

-- Sinonimos del buscador (sin tildes, en minusculas)
local SYN = {
    { "aggro", "amenaza", "threat" },
    { "cd", "cooldown", "recarga", "enfriamiento" },
    { "nameplate", "placas de nombre", "placa" },
    { "tooltip", "cuadros de informacion", "cuadro de informacion" },
    { "buff", "efecto bueno", "beneficio" },
    { "debuff", "efecto malo", "perjuicio" },
    { "proc", "se activa solo" },
    { "bis", "mejor equipo" },
    { "gs", "gearscore", "nivel de equipo", "nivel de objeto", "ilvl" },
    { "trinket", "abalorio" },
    { "interrumpir", "patada", "kick", "cortar" },
    { "cast", "casteo", "lanzar" },
    { "frames", "marcos", "recuadros" },
    { "raid", "banda" },
    { "party", "grupo" },
    { "dungeon", "mazmorra", "instancia" },
    { "spec", "talentos", "rama" },
    { "aura", "efecto" },
    { "hud", "vida y recurso" },
    { "mover", "acomodar", "posicion" },
    { "bolsas", "bags", "inventario", "banco" },
    { "mapa", "map" },
    { "quest", "mision" },
    { "heal", "curar", "sanador" },
    { "tank", "tanque" },
    { "dps", "dano" },
}

-- (v1.66) Opciones finas: se ven solo con "Opciones avanzadas" prendido
local FINE = { "ancho", "alto", "separacion", "letra", "tamano del numero", "tamano de los numeros",
    "tamano del texto", "opacidad", "transparencia", "desde", "cooldown interno", "grosor" }
local function IsFine(label)
    local n = Norm(label)
    for _, w in ipairs(FINE) do if n:find(w, 1, true) then return true end end
    return false
end

local function Tooltip(frame, title, text, hook)
    -- (v1.65) Que hace, cuando conviene y las palabras del juego que aparecen
    local key = tostring(title or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local h = HELP[key]
    local what = text or (h and h[1])
    local when = (h and h[2]) or WHEN[key] or GenericWhen(Norm(key))
    local n = Norm(key .. " " .. (what or ""))
    local gl, seen = {}, {}
    for _, g in ipairs(GLOSS) do
        if #gl >= 3 then break end
        local a, b = n:find("%f[%w]" .. g[1] .. "%f[%W]")
        if a and not seen[a] and n:sub(b + 1, b + 2) ~= " (" then
            gl[#gl + 1] = g[2]
            seen[a] = true
        end
    end
    if not what and not when and #gl == 0 then return end
    local function Enter(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 0.82, 0)
        if what then GameTooltip:AddLine(what, 1, 1, 1, true) end
        if when then GameTooltip:AddLine("Cuándo conviene: " .. when, 0.55, 0.9, 0.55, true) end
        for _, line in ipairs(gl) do GameTooltip:AddLine(line, 0.65, 0.65, 0.65, true) end
        GameTooltip:Show()
    end
    local function Leave() GameTooltip:Hide() end
    if hook then
        frame:HookScript("OnEnter", Enter)
        frame:HookScript("OnLeave", Leave)
    else
        frame:SetScript("OnEnter", Enter)
        frame:SetScript("OnLeave", Leave)
    end
end

local function Add(page, w)
    page.widgets[#page.widgets + 1] = w
    return w
end

---------------------------------------------------------------------------
-- Controles (x, y relativos a la esquina superior izquierda de la pagina)
---------------------------------------------------------------------------
function C:Header(page, x, y, text, width)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    fs:SetText(text)
    local line = page:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.35)
    line:SetHeight(1)
    line:SetWidth(width or (CONTENT_W - x))
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
    return fs
end

function C:Text(page, x, y, text, width, font)
    local fs = page:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    fs:SetWidth(width or (CONTENT_W - x))
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

function C:Check(page, x, y, label, get, set, tip)
    local name = NewName()
    local cb = CreateFrame("CheckButton", name, page, "UICheckButtonTemplate")
    cb:SetWidth(24)
    cb:SetHeight(24)
    cb:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    local t = _G[name .. "Text"]
    t:SetFontObject(GameFontHighlight)
    t:SetText(label)
    cb.label = t
    cb:SetScript("OnClick", function(self)
        local v = self:GetChecked() and true or false
        H:Sound(v and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        set(v)
    end)
    Tooltip(cb, label, tip)
    cb.Refresh = function(self) self:SetChecked(get() and true or false) end
    return Add(page, cb)
end

function C:Slider(page, x, y, label, minV, maxV, step, get, set, fmt, width, tip)
    local name = NewName()
    local s = CreateFrame("Slider", name, page, "OptionsSliderTemplate")
    s:SetWidth(width or 180)
    s:SetHeight(16)
    s:SetPoint("TOPLEFT", page, "TOPLEFT", x + 4, y - 16)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    fmt = fmt or Int
    _G[name .. "Low"]:SetText(fmt(minV))
    _G[name .. "High"]:SetText(fmt(maxV))
    local title = _G[name .. "Text"]
    local function Round(v) return tonumber(format("%.2f", floor(v / step + 0.5) * step)) end
    local function SetTitle(v) title:SetText(label .. ": " .. GOLD_HEX .. fmt(v) .. "|r") end
    s:SetScript("OnValueChanged", function(self, v)
        v = Round(v)
        SetTitle(v)
        if self.refreshing then return end
        if v ~= self.last then
            self.last = v
            set(v)
        end
    end)
    s.Refresh = function(self)
        self.refreshing = true
        local v = get()
        self.last = v
        self:SetValue(v)
        SetTitle(v)
        self.refreshing = false
    end
    Tooltip(s, label, tip)
    if IsFine(label) then s.fhAdv = true end
    return Add(page, s)
end

function C:Color(page, x, y, label, get, set, tip)
    local b = CreateFrame("Button", nil, page)
    b:SetWidth(18)
    b:SetHeight(18)
    b:SetPoint("TOPLEFT", page, "TOPLEFT", x + 3, y - 3)
    local border = b:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints(b)
    border:SetTexture(0.85, 0.85, 0.85, 1)
    local sw = b:CreateTexture(nil, "ARTWORK")
    sw:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    sw:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    sw:SetTexture(H.FLAT)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("LEFT", b, "RIGHT", 6, 0)
    t:SetText(label)
    b.label = t
    b.Refresh = function()
        local c = get()
        sw:SetVertexColor(c[1], c[2], c[3])
    end
    b:SetScript("OnClick", function()
        local c = get()
        local r, g, bl = c[1], c[2], c[3]
        -- Primero sin funciones: SetColorRGB dispara func
        ColorPickerFrame.func, ColorPickerFrame.cancelFunc, ColorPickerFrame.opacityFunc = nil, nil, nil
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = { r, g, bl }
        ColorPickerFrame:SetColorRGB(r, g, bl)
        ColorPickerFrame.func = function()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            set({ nr, ng, nb })
            b.Refresh()
        end
        ColorPickerFrame.cancelFunc = function(prev)
            if prev then set({ prev[1], prev[2], prev[3] }) end
            b.Refresh()
        end
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end)
    Tooltip(b, label, tip or "Clic para elegir el color.")
    b.fhAdv = true
    return Add(page, b)
end

function C:Dropdown(page, x, y, label, width, options, get, set, tip)
    local name = NewName()
    local t = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    t:SetText(label)
    local dd = CreateFrame("Frame", name, page, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", page, "TOPLEFT", x - 16, y - 12)
    UIDropDownMenu_SetWidth(dd, width)
    local function Opts()
        if type(options) == "function" then return options() end
        return options
    end
    UIDropDownMenu_Initialize(dd, function()
        local cur = get()
        for _, o in ipairs(Opts()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = o.text
            info.value = o.value
            info.arg1 = o.value
            info.checked = (o.value ~= nil and o.value == cur) and true or nil
            info.disabled = (o.value == nil) and true or nil
            info.func = function(_, v)
                set(v)
                dd.Refresh()
            end
            UIDropDownMenu_AddButton(info, 1)
        end
    end)
    dd.Refresh = function()
        local cur, txt = get(), dd.emptyText or ""
        for _, o in ipairs(Opts()) do
            if o.value ~= nil and o.value == cur then txt = o.text end
        end
        UIDropDownMenu_SetText(dd, txt)
    end
    local ddb = _G[name .. "Button"]
    if ddb then Tooltip(ddb, label, tip, true) end
    return Add(page, dd)
end

function C:Button(page, x, y, w, text, onClick, tip)
    local b = CreateFrame("Button", NewName(), page, "UIPanelButtonTemplate")
    b:SetWidth(w)
    b:SetHeight(22)
    b:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        onClick()
    end)
    Tooltip(b, text, tip)
    return b
end

function C:Confirm(text, fn)
    StaticPopupDialogs["FOREVERHUD_CONFIRM"] = StaticPopupDialogs["FOREVERHUD_CONFIRM"] or {
        text = "%s", button1 = YES or "Sí", button2 = NO or "No",
        OnAccept = function(_, data) if data then data() end end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    StaticPopup_Show("FOREVERHUD_CONFIRM", text, nil, fn)
end

-- Los textos de cada control quedan guardados en la pagina para el buscador
do
    local function Rec(page, ...)
        if not page or not page.kw then return end
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) == "string" and v ~= "" then page.kw[#page.kw + 1] = v end
        end
    end
    local pos = { Header = { 4 }, Text = { 4 }, Check = { 4, 7 }, Slider = { 4, 12 }, Color = { 4, 7 },
        Dropdown = { 4 }, Button = { 5, 7 } }
    for name, idx in pairs(pos) do
        local orig = C[name]
        C[name] = function(self, page, ...)
            local args = { ... }
            for _, k in ipairs(idx) do Rec(page, args[k - 1]) end
            if name == "Dropdown" and type(args[5]) == "table" then
                for _, o in ipairs(args[5]) do Rec(page, o.text) end
            end
            return orig(self, page, ...)
        end
    end
end

---------------------------------------------------------------------------
-- Paginas generales
---------------------------------------------------------------------------
local function Apply() H:ApplyAll() end

local function BuildGeneral(_, p)
    local db = function() return H.db end
    local y = 0
    C:Header(p, 0, y, "Apariencia")
    y = y - 24
    C:Slider(p, 0, y, "Escala", 0.5, 2, 0.05,
        function() return db().scale end, function(v) H:SetScale(v) end, Dec)
    C:Slider(p, 230, y, "Transparencia", 0.2, 1, 0.05,
        function() return db().alpha end, function(v) db().alpha = v end, Pct, nil,
        "Opacidad de todo el HUD cuando está visible.")
    y = y - 54
    C:Slider(p, 0, y, "Opacidad del fondo", 0, 1, 0.05,
        function() return db().bgAlpha end, function(v) db().bgAlpha = v; H:ApplyStyle() end, Pct)
    C:Color(p, 230, y - 14, "Color del borde",
        function() return db().borderColor end, function(c) db().borderColor = c; Apply() end)
    y = y - 62

    C:Header(p, 0, y, "Atenuado fuera de combate")
    y = y - 24
    C:Check(p, 0, y, "Atenuar el HUD fuera de combate",
        function() return db().fade end, function(v) db().fade = v end,
        "Vuelve a verse entero al entrar en combate, al seleccionar un enemigo o si te falta vida o energía.")
    y = y - 30
    C:Slider(p, 0, y, "Opacidad atenuado", 0, 1, 0.05,
        function() return db().fadeAlpha end, function(v) db().fadeAlpha = v end, Pct)
    y = y - 60

    C:Header(p, 0, y, "Sonido")
    y = y - 24
    C:Check(p, 0, y, "Sonidos de ForeverHUD",
        function() return db().sound end, function(v) db().sound = v end,
        "Usa los sonidos del juego: la ventana de configuración y las alertas. Apagado, no suena nada de ForeverHUD. El sonido de cada alerta se elige en Mi personaje > Avisos en pantalla.")
    y = y - 40

    C:Header(p, 0, y, "Posición")
    y = y - 28
    C:Button(p, 0, y, 140, "Modo mover", function() H:SetMoveMode(true) end,
        "Desbloquea todo a la vez (ForeverHUD y los marcos de Blizzard), con una grilla de guía. También: /fhud mover")
    C:Button(p, 150, y, 180, "Restablecer todo", function()
        C:Confirm("¿Devolver TODO a su lugar original? (ForeverHUD y los marcos de Blizzard que moviste)",
            function() H:ResetPositions() end)
    end, "Las posiciones, escalas y lo oculto de cada elemento. El resto de la configuración no cambia.")
    y = y - 40
    C:Button(p, 0, y, 260, "Restablecer toda la configuración", function()
        C:Confirm("¿Volver toda la configuración de ForeverHUD de este personaje a los valores por defecto?",
            function() H:ResetAll() end)
    end)
end

local HP_TEXT = {
    { text = "Valor y porcentaje", value = "both" },
    { text = "Solo valor", value = "value" },
    { text = "Solo porcentaje", value = "pct" },
    { text = "Sin texto", value = "none" },
}

local function BuildBars(_, p)
    local db = function() return H.db end
    local y = 0
    C:Header(p, 0, y, "Vida")
    y = y - 24
    C:Slider(p, 0, y, "Alto de la barra", 8, 26, 1,
        function() return db().hpHeight end, function(v) db().hpHeight = v; Apply() end)
    C:Dropdown(p, 230, y, "Texto", 150, HP_TEXT,
        function() return db().hpText end, function(v) db().hpText = v; Apply() end)
    y = y - 54
    C:Check(p, 0, y, "Vida con el color de tu clase",
        function() return db().hpClassColor end, function(v) db().hpClassColor = v; Apply() end,
        "Si está apagado, la barra va de verde a rojo según la vida que te queda.")
    y = y - 40

    C:Header(p, 0, y, "Recurso (energía, maná, ira...)")
    y = y - 24
    C:Slider(p, 0, y, "Alto de la barra", 6, 30, 1,
        function() return db().powerHeight end, function(v) db().powerHeight = v; Apply() end)
    C:Slider(p, 230, y, "Tamaño del número", 8, 26, 1,
        function() return db().powerFont end, function(v) db().powerFont = v; Apply() end)
    y = y - 58
    local pt = UnitPowerType("player") or 0
    local pname = H.POWER_NAMES[pt] or "recurso"
    C:Color(p, 0, y, "Color de la barra de " .. pname,
        function() return H:PowerColor(pt) end,
        function(c) db().powerColors[pt] = c; Apply() end)
    C:Button(p, 230, y, 150, "Color por defecto", function()
        db().powerColors[pt] = nil
        Apply()
        C:RefreshAll()
    end)
    y = y - 40

    C:Header(p, 0, y, "Swing timer")
    y = y - 24
    C:Check(p, 0, y, "Mostrar el temporizador de golpe blanco",
        function() return db().swing end, function(v) db().swing = v; Apply() end,
        "Barras finas debajo del recurso: mano principal y secundaria.")
end

local CLASS_HEX = function(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not c then return "|cffffffff" end
    return format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

local function BuildProfiles(_, p)
    local y = 0
    C:Header(p, 0, y, "Perfiles")
    y = y - 24
    C:Text(p, 0, y, "Cada personaje guarda su propia configuración. Desde acá podés copiar la de otro personaje tuyo. " ..
        "La lista se actualiza cada vez que un personaje entra o sale del juego.")
    y = y - 40
    local me = C:Text(p, 0, y, "", nil, "GameFontHighlight")
    p.onShow = function()
        H:SnapshotProfile()
        me:SetText("Este personaje: " .. GOLD_HEX .. H:CharKey() .. "|r")
    end
    y = y - 30
    local dd = C:Dropdown(p, 0, y, "Copiar desde", 220,
        function()
            local opts = {}
            for _, prof in ipairs(H:StoredProfiles()) do
                opts[#opts + 1] = { text = CLASS_HEX(prof.class) .. prof.key .. "|r", value = prof.key }
            end
            if #opts == 0 then opts[1] = { text = "(no hay otros personajes todavía)" } end
            return opts
        end,
        function() return C.profileSel end,
        function(v) C.profileSel = v end)
    dd.emptyText = "Elegí un personaje"
    y = y - 44
    C:Button(p, 0, y, 180, "Copiar a este personaje", function()
        local key = C.profileSel
        if not key then H:Print("primero elegí un personaje de la lista."); return end
        C:Confirm("¿Reemplazar la configuración de este personaje por la de " .. key .. "?",
            function() H:CopyProfileFrom(key) end)
    end)
    C:Button(p, 190, y, 150, "Borrar de la lista", function()
        local key = C.profileSel
        if not key then return end
        C:Confirm("¿Borrar a " .. key .. " de la lista de perfiles? (no cambia nada en ese personaje)", function()
            H:DeleteStoredProfile(key)
            C.profileSel = nil
            C:RefreshAll()
        end)
    end)
    y = y - 44
    C:Header(p, 0, y, "Este personaje")
    y = y - 28
    C:Button(p, 0, y, 260, "Restablecer toda la configuración", function()
        C:Confirm("¿Volver toda la configuración de ForeverHUD de este personaje a los valores por defecto?",
            function() H:ResetAll() end)
    end)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local win

---------------------------------------------------------------------------
-- (v1.63) Inicio: bienvenida con 3 pasos y un glosario corto
---------------------------------------------------------------------------
-- Lo que prende cada rol (solo prende: no apaga ni borra nada)
local ROLES = {
    dps = { name = "Daño", on = { "threat", "castbar", "meter" }, tank = false,
        says = "el medidor de amenaza, la barra de casteo del enemigo y el medidor de daño" },
    tank = { name = "Tanque", on = { "threat", "castbar", "nameplates" }, tank = true,
        says = "el medidor de amenaza, la barra de casteo del enemigo y las placas de nombre en modo tanque" },
    heal = { name = "Sanador", on = { "raidframes", "raidcds", "castbar" }, tank = false,
        says = "los marcos de grupo y banda, los cooldowns de la banda y la barra de casteo del enemigo" },
}

local function ApplyRole(key)
    local r = ROLES[key]
    if not r or not H.db then return end
    for _, k in ipairs(r.on) do
        if type(H.db[k]) == "table" then H.db[k].enabled = true end
    end
    if type(H.db.nameplates) == "table" then H.db.nameplates.tank = r.tank end
    H.db.role = key
    H:ApplyAll()
    C:RefreshAll()
    H:Print("rol elegido: " .. r.name .. ". Se prendió " .. r.says .. ".")
end

local GLOSSARY = {
    { "Aura", "un efecto que tenés encima, bueno o malo." },
    { "Proc", "un efecto que se activa solo, de vez en cuando." },
    { "Buff / debuff", "efecto bueno / efecto malo (veneno, lentitud)." },
    { "Cooldown (recarga)", "la espera para volver a usar algo." },
    { "Amenaza (aggro)", "a quién quiere pegarle el enemigo." },
    { "Abalorio", "un objeto equipado que da un efecto extra." },
    { "DoT", "daño que sigue haciendo efecto unos segundos." },
    { "HUD", "lo que ForeverHUD dibuja en el medio de la pantalla." },
}

local function Step(p, y, h, num, title, desc)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
    f:SetWidth(CONTENT_W)
    f:SetHeight(h)
    f:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.16, 0.11, 0.03, 0.9)
    f:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.8)
    local n = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    n:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)
    n:SetText(num)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 40, -10)
    t:SetText(title)
    local d = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d:SetPoint("TOPLEFT", f, "TOPLEFT", 40, -30)
    d:SetWidth(CONTENT_W - 190)
    d:SetJustifyH("LEFT")
    d:SetText(desc)
    p.kw[#p.kw + 1] = title
    p.kw[#p.kw + 1] = desc
    return f
end

local function BuildHome(_, p)
    local y = 0
    C:Text(p, 0, y, "¡Bienvenido a ForeverHUD!", nil, "GameFontNormalLarge")
    y = y - 24
    C:Text(p, 0, y, "ForeverHUD cambia lo que ves en la pantalla mientras jugás. Si es la primera vez, " ..
        "seguí estos tres pasos en orden; todo lo demás se puede tocar después.", nil, "GameFontHighlight")
    y = y - 40

    Step(p, y, 76, "1", "Acomodar la pantalla",
        "Arrastrá cada parte (tu vida, la del enemigo, los avisos) a donde te quede cómoda y cambiale el tamaño.")
    C:Button(p, CONTENT_W - 140, y - 20, 126, "Modo mover", function() H:SetMoveMode(true) end,
        "Desbloquea todo para moverlo con el mouse. También: /fhud mover")
    y = y - 84

    Step(p, y, 104, "2", "Elegir qué ves",
        "Según lo que hacés en el grupo, se prende lo que te sirve. Solo prende: no apaga ni borra nada, y podés cambiar de rol cuando quieras.")
    local bx = CONTENT_W - 140
    for i, key in ipairs({ "dps", "tank", "heal" }) do
        local r = ROLES[key]
        C:Button(p, bx, y - 6 - (i - 1) * 25, 126, r.name, function()
            C:Confirm("¿Elegir el rol " .. r.name .. "? Se prende " .. r.says .. ".", function()
                local ok, err = pcall(ApplyRole, key)
                if not ok then H:Print("|cffff4040ERROR al elegir el rol:|r " .. tostring(err)) end
            end)
        end, "Prende " .. r.says .. ".")
    end
    local cur = C:Text(p, 40, y - 84, "", CONTENT_W - 190)
    p.onShow = function()
        local r = H.db and ROLES[H.db.role]
        cur:SetText(r and ("Rol elegido: " .. GOLD_HEX .. r.name .. "|r") or "|cff999999Todavía no elegiste un rol.|r")
    end
    y = y - 112

    Step(p, y, 64, "3", "Perfiles",
        "Si ya armaste otro personaje tuyo, copiá su configuración y listo.")
    C:Button(p, CONTENT_W - 140, y - 20, 126, "Ir a Perfiles", function() C:Select("profiles") end)
    y = y - 80

    C:Header(p, 0, y, "Palabras del juego que vas a ver")
    y = y - 22
    local colW = floor((CONTENT_W - 20) / 2)
    for i, g in ipairs(GLOSSARY) do
        local col = (i - 1) % 2
        local row = floor((i - 1) / 2)
        C:Text(p, col * (colW + 20), y - row * 30, GOLD_HEX .. g[1] .. "|r: " .. g[2], colW)
    end
end

-- (v1.63) Mi clase: las clases sin pagina propia (todas menos el Picaro)
local function ClassName()
    return (UnitClass("player")) or "tu clase"
end

local function BuildMyClass(_, p)
    local y = 0
    C:Header(p, 0, y, "Mi clase: " .. ClassName())
    y = y - 24
    C:Text(p, 0, y, "Lo propio de tu clase. Para " .. ClassName() .. " ya viene armada una lista de efectos y recargas " ..
        "por cada rama de talentos (las tres formas de jugar la clase).", nil, "GameFontHighlight")
    y = y - 50
    C:Text(p, 0, y, "Los efectos de tu clase (por ejemplo, tus escudos, tus procs o lo que le ponés al enemigo) " ..
        "se eligen en Auras y efectos. Tus habilidades con espera se ven en Cooldowns y abalorios.")
    y = y - 40
    C:Button(p, 0, y, 200, "Ver los efectos de mi clase", function() C:Select("auras") end)
    C:Button(p, 210, y, 160, "Ver mis cooldowns", function() C:Select("cooldowns") end)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
-- (v1.63) Secciones del arbol de la izquierda y en cual va cada pagina, con su
-- nombre corto y su orden. Solo cambian los nombres y el lugar: las claves de
-- las paginas y de H.db son las mismas de antes.
local SECTIONS = {
    { key = "home",    name = "Inicio" },
    { key = "me",      name = "Mi personaje" },
    { key = "combat",  name = "Combate" },
    { key = "raid",    name = "Grupo y banda" },
    { key = "screen",  name = "Pantalla" },
    { key = "windows", name = "Ventanas del juego" },
    { key = "maps",    name = "Mapas y misiones" },
    { key = "gear",    name = "Equipo" },
    { key = "qol",     name = "Utilidades" },
    { key = "general", name = "General" },
}
local PAGE_MAP = {
    home = { "home", "Bienvenida", 1 },
    bars = { "me", "Vida y recurso", 1 },             rogue = { "me", "Mi clase", 2 },
    myclass = { "me", "Mi clase", 2 },                aurafx = { "me", "Auras y efectos", 3 },
    cdtrinkets = { "me", "Cooldowns y abalorios", 4 }, alerts = { "me", "Avisos en pantalla", 5 },
    casting = { "combat", "Casteo e interrupción", 1 },
    threat = { "combat", "Amenaza (aggro)", 3 },      meter = { "combat", "Medidor de daño", 4 },
    raidframesall = { "raid", "Marcos de grupo", 1 },
    clicks = { "raid", "Curar con clics", 3 },        raidcds = { "raid", "Cooldowns de la banda", 4 },
    raidfight = { "raid", "Ventana de pelea", 5 },    raidleader = { "raid", "Panel de líder", 6 },
    raiddebuffs = { "raid", "Debuffs en el jefe", 7 },
    unitframes = { "screen", "Jugador y objetivo", 1 }, actionbars = { "screen", "Barras y botones", 2 },
    nameplates = { "screen", "Placas de nombre", 4 },
    tooltips = { "screen", "Cuadros de información", 5 }, minimapskin = { "screen", "Minimapa", 6 },
    chat = { "screen", "Chat", 7 },
    skins = { "windows", "Aspecto de ventanas", 1 }, charpanel = { "windows", "Panel de personaje", 2 },
    talentsall = { "windows", "Talentos", 3 },
    tradeskill = { "windows", "Profesiones", 5 },     bags = { "windows", "Bolsas y banco", 6 },
    worldmap = { "maps", "Mapa del mundo", 1 },       quests = { "maps", "Misiones en el mapa", 2 },
    questhelp = { "maps", "Ayudas para misiones", 3 }, questguide = { "maps", "Registro de misiones", 4 },
    dungeons = { "maps", "Mapas de mazmorras", 5 },
    gear = { "gear", "Nivel y GearScore", 1 },        bis = { "gear", "Mejor equipo (BiS)", 2 },
    vendor = { "qol", "Vendedor y reparación", 1 },   reminders = { "qol", "Recordatorios", 2 },
    gold = { "qol", "Oro", 3 },
    general = { "general", "Opciones generales", 1 }, screen = { "general", "Pantalla y modo mover", 2 },
    profiles = { "general", "Perfiles", 3 },          auraspec = { "general", "Armado por talentos", 4 },
    auraexport = { "general", "Exportar e importar", 5 },
}
local SECTION_NAME = {}
for _, sc in ipairs(SECTIONS) do SECTION_NAME[sc.key] = sc.name end

-- (v1.64) Paginas que se juntan en una sola, con pestañas adentro. Cada pestaña
-- es la pagina de antes (misma clave y mismo armado), asi C:Select("auragroups")
-- sigue andando: abre "Auras y efectos" en la pestaña "Cómo se ven".
local MERGE = {
    aurafx = { title = "Auras y efectos", subs = {
        { "auras", "Qué vigilar" }, { "auragroups", "Cómo se ven" }, { "auracond", "Cuándo aparecen" } } },
    cdtrinkets = { title = "Cooldowns y abalorios", subs = {
        { "cooldowns", "Mis habilidades" }, { "trinkets", "Abalorios e ingeniería" } } },
    casting = { title = "Casteo del enemigo e interrupción", subs = {
        { "castbar", "Barra de casteo" }, { "castlist", "Qué interrumpir" } } },
    raidframesall = { title = "Marcos de grupo y banda", subs = {
        { "raidframes", "Marcos" }, { "raidstyle", "Estilo" } } },
    actionbars = { title = "Barras de acción y botones", subs = {
        { "interface", "Barras y minimapa" }, { "buttons", "Aspecto de los botones" } } },
    talentsall = { title = "Talentos", subs = {
        { "talents", "Ventana de talentos" }, { "talentside", "Columna lateral" } } },
}
local SUB_OF = {}
for pk, m in pairs(MERGE) do
    for i, sb in ipairs(m.subs) do SUB_OF[sb[1]] = { parent = pk, label = sb[2], order = i } end
end
-- Paginas que ya no van: (v1.64) Procs, que desde la v1.49 solo mandaba al rastreador
local GONE = { procs = "auras" }
local TAB_H = 32 -- alto de la fila de pestañas de una pagina fusionada


local HILITE = "Interface\\QuestFrame\\UI-QuestTitleHighlight"

-- (v1.64) Una pestaña de una pagina fusionada
function C:AddSub(key, title, build)
    local info = SUB_OF[key]
    local parent = self.byKey[info.parent]
    if not parent or parent.key ~= info.parent then
        local m = MERGE[info.parent]
        self:AddPage(info.parent, m.title, nil)
        parent = self.byKey[info.parent]
        parent.merged, parent.subs = true, {}
    end
    parent.subs[#parent.subs + 1] = { key = key, title = title, label = info.label, order = info.order, build = build }
    table.sort(parent.subs, function(a, b) return a.order < b.order end)
    self.byKey[key] = parent
end

function C:AddPage(key, title, build, section, short)
    if GONE[key] then return end
    if SUB_OF[key] then return self:AddSub(key, title, build) end
    local i = #self.pages + 1
    local map = PAGE_MAP[key]
    -- (v1.63) Manda el mapa de arriba; lo que diga la pagina queda para paginas nuevas
    section = (map and map[1]) or section or "general"
    if not SECTION_NAME[section] then section = "general" end
    short = (map and map[2]) or short or title
    if key == "rogue" or key == "myclass" then
        short = "Mi clase: " .. ClassName()
        title = short
    end
    local btn = CreateFrame("Button", nil, win)
    btn:SetWidth(NAV_W - 16)
    btn:SetHeight(18)
    btn:SetHighlightTexture(HILITE, "ADD")
    local sel = btn:CreateTexture(nil, "BACKGROUND")
    sel:SetAllPoints(btn)
    sel:SetTexture(HILITE)
    sel:SetBlendMode("ADD")
    sel:SetVertexColor(1, 0.82, 0, 0.9)
    sel:Hide()
    btn.sel = sel
    local t = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("LEFT", btn, "LEFT", 30, 0)
    t:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    t:SetHeight(12)
    t:SetJustifyH("LEFT")
    t:SetText(short)
    btn.text = t
    btn:SetScript("OnClick", function()
        H:Sound("igMainMenuOptionCheckBoxOn")
        local e = C.byKey[key]
        C:Select((C.searching and e and e.matchSub) or key)
    end)
    btn:SetScript("OnEnter", function(self)
        if not C.searching then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(SECTION_NAME[section] .. " > " .. short, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    btn:Hide()

    local page = CreateFrame("Frame", nil, win)
    page:SetPoint("TOPLEFT", win, "TOPLEFT", NAV_W + 24, TOP_Y - 2)
    page:SetWidth(CONTENT_W)
    page:SetHeight(WIN_H + TOP_Y - 24)
    page:Hide()
    page.widgets = {}
    page.kw = { title, short, SECTION_NAME[section] or "", DESC[key] or "" }

    local entry = { key = key, title = title, short = short, section = section,
        order = (map and map[3]) or (100 + i), build = build, btn = btn, page = page }
    self.pages[i] = entry
    self.byKey[key] = entry
end

local function RefreshOne(page)
    if page.onShow then page.onShow() end
    for _, w in ipairs(page.widgets) do
        if w.Refresh then w:Refresh() end
    end
end

local function RefreshPage(entry)
    if not entry.built then return end
    RefreshOne(entry.page)
    for _, sb in ipairs(entry.subs or {}) do
        if sb.built then RefreshOne(sb.page) end
    end
end

-- (v1.64) Pagina fusionada: titulo y pestañas arriba; cada pestaña es la pagina de antes
local function TabLook(tb, on)
    tb:SetBackdropColor(on and 0.30 or 0.10, on and 0.22 or 0.10, on and 0.06 or 0.12, 0.95)
    tb:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], on and 1 or 0.35)
    tb.text:SetTextColor(on and 1 or 0.85, on and 0.85 or 0.85, on and 0.3 or 0.85)
end

local function BuildMerged(entry)
    local p = entry.page
    local x = 0
    entry.tabs = {}
    for _, sb in ipairs(entry.subs) do
        local tb = CreateFrame("Button", nil, p)
        tb:SetHeight(22)
        tb:SetBackdrop({ bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        local t = tb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        t:SetPoint("CENTER", tb, "CENTER", 0, 0)
        t:SetText(sb.label)
        tb.text = t
        tb:SetWidth(floor(t:GetStringWidth() + 24))
        tb:SetPoint("TOPLEFT", p, "TOPLEFT", x, 0)
        x = x + tb:GetWidth() + 4
        tb:SetScript("OnClick", function() H:Sound("igMainMenuOptionCheckBoxOn"); C:Select(sb.key) end)
        tb.key = sb.key
        entry.tabs[#entry.tabs + 1] = tb
        p.kw[#p.kw + 1] = sb.label
    end
    local line = p:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.6)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -23)
    line:SetWidth(CONTENT_W)
end

local function BuildSub(entry, sb)
    if sb.built then return end
    local sp = CreateFrame("Frame", nil, entry.page)
    sp:SetPoint("TOPLEFT", entry.page, "TOPLEFT", 0, -TAB_H)
    sp:SetWidth(CONTENT_W)
    sp:SetHeight(entry.page:GetHeight() - TAB_H)
    sp:Hide()
    sp.widgets = {}
    sp.kw = { sb.title, sb.label, DESC[sb.key] or "" }
    sb.page = sp
    local ok, err = pcall(sb.build, C, sp)
    if not ok then H:Print("|cffff4040ERROR en la página " .. entry.title .. " > " .. sb.label .. ":|r " .. tostring(err)) end
    sb.built = true
end

local function ShowSub(entry, key)
    local cur
    for _, sb in ipairs(entry.subs) do if sb.key == key then cur = sb end end
    cur = cur or entry.subs[1]
    if not cur then return end
    BuildSub(entry, cur)
    for _, sb in ipairs(entry.subs) do
        if sb.page then if sb == cur then sb.page:Show() else sb.page:Hide() end end
    end
    for _, tb in ipairs(entry.tabs or {}) do TabLook(tb, tb.key == cur.key) end
    entry.curSub = cur.key
    C.currentSub = cur.key
    RefreshOne(cur.page)
    C:UpdateFooter()
end

-- Arma la pagina (y, si es fusionada, su fila de pestañas)
local function BuildEntry(entry)
    if entry.built then return end
    local ok, err
    if entry.merged then ok, err = pcall(BuildMerged, entry) else ok, err = pcall(entry.build, C, entry.page) end
    if not ok then H:Print("|cffff4040ERROR en la página " .. entry.title .. ":|r " .. tostring(err)) end
    entry.built = true
end

-- Paginas de una seccion, en orden
function C:PagesIn(sec)
    local list = {}
    for _, e in ipairs(self.pages) do if e.section == sec then list[#list + 1] = e end end
    table.sort(list, function(a, b) return a.order < b.order end)
    return list
end

-- (v1.63) Arbol como el de Opciones de interfaz de Blizzard: las secciones en
-- dorado con + y -, y abajo de la abierta sus paginas. Buscando, solo las
-- paginas que coinciden, una abajo de la otra.
function C:LayoutNav()
    for _, e in ipairs(self.pages) do e.btn:Hide() end
    local y = NAV_TOP
    local list = {}
    if self.searching then
        for _, tb in ipairs(self.tabs or {}) do tb:Hide() end
        for _, e in ipairs(self.pages) do if e.match then list[#list + 1] = e end end
        for _, e in ipairs(list) do
            e.btn:ClearAllPoints()
            e.btn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
            e.btn.text:SetPoint("LEFT", e.btn, "LEFT", 8, 0)
            e.btn:Show()
            y = y - 18
        end
    else
        for _, tb in ipairs(self.tabs or {}) do
            local pages = self:PagesIn(tb.key)
            local open = tb.key == self.section and not self.collapsed
            tb:ClearAllPoints()
            tb:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
            tb:Show()
            y = y - 20
            local single = #pages <= 1
            if single then tb.pm:Hide() else
                tb.pm:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
                tb.pm:Show()
            end
            if single then
                local on = pages[1] and pages[1].key == self.current
                if on then tb.sel:Show() else tb.sel:Hide() end
            else
                tb.sel:Hide()
            end
            if open and not single then
                for _, e in ipairs(pages) do
                    e.btn:ClearAllPoints()
                    e.btn:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
                    e.btn.text:SetPoint("LEFT", e.btn, "LEFT", 30, 0)
                    e.btn:Show()
                    y = y - 18
                    list[#list + 1] = e
                end
                y = y - 4
            end
        end
    end
    if self.noResults then
        if self.searching and #list == 0 then self.noResults:Show() else self.noResults:Hide() end
    end
    return list
end

function C:SelectSection(sec)
    if self.search and self.searching then
        self.search:SetText("")
        self.search:ClearFocus()
    end
    local pages = self:PagesIn(sec)
    -- Otro clic en la seccion abierta la pliega (si tiene varias paginas)
    if sec == self.section and #pages > 1 and not self.collapsed then
        self.collapsed = true
        self:LayoutNav()
        return
    end
    self.section = sec
    self.collapsed = false
    -- La ultima pagina abierta de esa seccion, o la primera
    local last = self.lastIn and self.lastIn[sec]
    self:Select((last and self.byKey[last] and last) or (pages[1] and pages[1].key))
end

-- Buscar en los titulos y en los textos de todas las paginas
function C:Search(text)
    local q = Norm(text):gsub("^%s+", ""):gsub("%s+$", "")
    if q == "" then
        self.searching = false
        self:LayoutNav()
        return
    end
    self.searching = true
    -- (v1.65) Sinonimos: "aggro" tambien busca "amenaza" y "threat"
    local terms = { q }
    for _, grp in ipairs(SYN) do
        local hit = false
        for _, t in ipairs(grp) do
            if t == q or (#q >= 3 and t:find(q, 1, true) == 1) then hit = true end
        end
        if hit then for _, t in ipairs(grp) do if t ~= q then terms[#terms + 1] = t end end end
    end
    local function Has(hay)
        for _, t in ipairs(terms) do if hay:find(t, 1, true) then return true end end
        return false
    end
    -- Las paginas se arman la primera vez que se busca, para conocer sus textos
    local function Hay(page)
        if not page.hay or page.hayN ~= #page.kw then
            local t = {}
            for _, k in ipairs(page.kw) do t[#t + 1] = Norm(k) end
            page.hay, page.hayN = table.concat(t, " | "), #page.kw
        end
        return page.hay
    end
    for _, e in ipairs(self.pages) do
        if not e.built then
            BuildEntry(e)
            if e.key ~= self.current then e.page:Hide() end
        end
        e.match = Has(Hay(e.page))
        e.matchSub = nil
        for _, sb in ipairs(e.subs or {}) do
            if not sb.built then
                BuildSub(e, sb)
                if not (e.key == self.current and e.curSub == sb.key) then sb.page:Hide() end
            end
            if Has(Hay(sb.page)) then
                e.match = true
                e.matchSub = e.matchSub or sb.key
            end
        end
    end
    self:LayoutNav()
end

---------------------------------------------------------------------------
-- (v1.66) Opciones avanzadas y "Volver a lo recomendado"
---------------------------------------------------------------------------
-- Paginas que acomodan sus controles solas (listas que cambian): ahi no se toca nada
local DYNAMIC = { auras = true, auracond = true, cooldowns = true, trinkets = true, castlist = true,
    vendor = true, screen = true, raidcds = true, questguide = true, dungeons = true, clicks = true }
-- Paginas sin "Volver a lo recomendado" (listas tuyas, perfiles o ya traen su propio boton)
local NO_RESET = { home = true, myclass = true, auras = true, auracond = true, auraspec = true,
    auraexport = true, profiles = true, screen = true, questguide = true }
-- Pestañas que se ven solo con avanzadas (o si estas parado en ellas)
local ADV_TABS = { auracond = true }

-- La pagina (o la pestaña) que se esta viendo, y su clave
function C:CurFrame()
    local e = self.byKey[self.current or ""]
    if not e then return end
    if e.merged then
        for _, sb in ipairs(e.subs) do if sb.key == self.currentSub then return sb.page, sb.key, e.short .. " > " .. sb.label end end
        return
    end
    return e.page, e.key, e.short
end

-- Junta las filas que quedan vacias al ocultar las opciones finas
local function AdvCapture(page)
    local items, count = {}, 0
    local objs = { page:GetChildren() }
    for _, r in ipairs({ page:GetRegions() }) do objs[#objs + 1] = r end
    for _, o in ipairs(objs) do
        if o.GetNumPoints and o:GetNumPoints() == 1 then
            local pt, rel, rp, x, y = o:GetPoint(1)
            if rel == page and y then
                items[#items + 1] = { o = o, pt = pt, rp = rp, x = x, y = y, adv = o.fhAdv, shown = o:IsShown() }
                if o.fhAdv then count = count + 1 end
            end
        end
    end
    table.sort(items, function(a, b) return a.y > b.y end)
    local rows, cur = {}, nil
    for _, it in ipairs(items) do
        if not cur or cur.y - it.y > 14 then
            cur = { y = it.y, items = {}, adv = true }
            rows[#rows + 1] = cur
        end
        cur.items[#cur.items + 1] = it
        if not it.adv then cur.adv = false end
    end
    page.adv = { rows = rows, count = count }
end

local function ApplyAdv(page, key)
    if not page or not page.widgets or DYNAMIC[key] then return 0 end
    if not page.adv then AdvCapture(page) end
    if page.adv.count == 0 then return 0 end
    local on = H.db and H.db.cfgAdv
    local shift = 0
    local rows = page.adv.rows
    for i, row in ipairs(rows) do
        for _, it in ipairs(row.items) do
            if not on and shift > 0 then
                it.o:ClearAllPoints()
                it.o:SetPoint(it.pt, page, it.rp, it.x, it.y + shift)
                it.moved = true
            elseif it.moved then
                it.o:ClearAllPoints()
                it.o:SetPoint(it.pt, page, it.rp, it.x, it.y)
                it.moved = nil
            end
            if it.adv then
                if on then if it.shown then it.o:Show() end else it.o:Hide() end
            end
        end
        if not on and row.adv and rows[i + 1] then shift = shift + (row.y - rows[i + 1].y) end
    end
    return page.adv.count
end

-- Que opciones guardadas toca esta pagina: se leen sus controles con un H.db "espía"
local function ResetPaths(page)
    local real, paths = H.db, {}
    local function Proxy(t, path)
        return setmetatable({}, {
            __index = function(_, k)
                local v = t[k]
                local np = { unpack(path) }
                np[#np + 1] = k
                if type(v) == "table" then return Proxy(v, np) end
                paths[#paths + 1] = np
                return v
            end,
            __newindex = function() end,
        })
    end
    H.db = Proxy(real, {})
    for _, w in ipairs(page.widgets or {}) do
        if w.Refresh then pcall(w.Refresh, w) end
    end
    H.db = real
    local out, seen = {}, {}
    for _, pth in ipairs(paths) do
        local root = pth[1]
        if root ~= "pos" and root ~= "role" and root ~= "cfgAdv" then
            local d = H.defaults
            for i = 1, #pth do
                if type(d) ~= "table" then d = nil break end
                d = d[pth[i]]
            end
            local parts = {}
            for i = 1, #pth do parts[i] = tostring(pth[i]) end
            local id = table.concat(parts, "\1")
            if d ~= nil and not seen[id] then
                seen[id] = true
                out[#out + 1] = { p = pth, d = d }
            end
        end
    end
    return out
end

local function DoReset(list)
    for _, it in ipairs(list) do
        local t = H.db
        for i = 1, #it.p - 1 do
            if type(t[it.p[i]]) ~= "table" then t[it.p[i]] = {} end
            t = t[it.p[i]]
        end
        local v = it.d
        if type(v) == "table" then v = H.DeepCopy(v) end
        t[it.p[#it.p]] = v
    end
end

function C:ResetPage()
    local page, key, name = self:CurFrame()
    if not page or NO_RESET[key] then return end
    C:Confirm("¿Volver las opciones de " .. (name or "esta página") .. " a lo recomendado? Las demás páginas no se tocan.", function()
        local ok, err = pcall(function()
            DoReset(ResetPaths(page))
            H:ApplyAll()
            C:RefreshAll()
            C:UpdateFooter()
        end)
        if ok then H:Print((name or "La página") .. ": volvió a lo recomendado.")
        else H:Print("|cffff4040ERROR al volver a lo recomendado:|r " .. tostring(err)) end
    end)
end

-- Abajo del arbol: interruptor de avanzadas, cuantas hay ocultas y el boton de recomendados
function C:UpdateFooter()
    if not self.advCheck then return end
    local page, key = self:CurFrame()
    local on = H.db and H.db.cfgAdv
    self.advCheck:SetChecked(on and true or false)
    local ok, n = pcall(ApplyAdv, page, key)
    if not ok then H:Print("|cffff4040ERROR en opciones avanzadas:|r " .. tostring(n)); n = 0 end
    local e = self.byKey[self.current or ""]
    for _, tb in ipairs((e and e.tabs) or {}) do
        if ADV_TABS[tb.key] then
            if on or self.currentSub == tb.key then tb:Show() else tb:Hide() end
        end
    end
    if on then
        self.advCount:SetText("|cff999999Se ve todo.|r")
    elseif (n or 0) > 0 then
        self.advCount:SetText("|cff999999" .. n .. (n == 1 and " opción oculta acá" or " opciones ocultas acá") .. "|r")
    else
        self.advCount:SetText("")
    end
    local can = false
    if page and not NO_RESET[key] then
        local ok2, list = pcall(ResetPaths, page)
        can = ok2 and #list > 0
    end
    if can then self.resetBtn:Enable() else self.resetBtn:Disable() end
end

function C:Select(key)
    key = GONE[key] or key
    local entry = self.byKey[key] or self.pages[1]
    if not self.searching and (entry.section ~= self.section or self.collapsed) then
        self.section = entry.section
        self.collapsed = false
    end
    self.lastIn = self.lastIn or {}
    self.lastIn[entry.section] = entry.key
    for _, e in ipairs(self.pages) do
        e.page:Hide()
        e.btn.sel:Hide()
        e.btn.text:SetTextColor(1, 1, 1)
    end
    entry.btn.sel:Show()
    entry.btn.text:SetTextColor(1, 0.82, 0)
    BuildEntry(entry)
    entry.page:Show()
    self.currentSub = nil
    if entry.merged then
        RefreshOne(entry.page)
        ShowSub(entry, (key ~= entry.key and key) or entry.curSub)
    else
        RefreshPage(entry)
    end
    self.current = entry.key
    self:UpdateFooter()
    if not self.searching then self:LayoutNav() end
end


function C:RefreshAll()
    if not win then return end
    for _, e in ipairs(self.pages) do RefreshPage(e) end
end

function C:Build()
    if win then return end
    win = CreateFrame("Frame", "ForeverHUDConfig", UIParent)
    win:SetWidth(WIN_W)
    win:SetHeight(WIN_H)
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetBackdrop({
        bgFile = H.FLAT, edgeFile = H.BORDER, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    win:SetBackdropColor(0.04, 0.04, 0.06, 0.96)
    win:SetBackdropBorderColor(H.GOLD[1], H.GOLD[2], H.GOLD[3], 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    win:SetScript("OnShow", function() H:Sound("igCharacterInfoOpen") end)
    win:SetScript("OnHide", function() H:Sound("igCharacterInfoClose") end)
    tinsert(UISpecialFrames, "ForeverHUDConfig") -- se cierra con Escape
    win:Hide()

    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -14)
    title:SetText(GOLD_HEX .. "Forever|rHUD  |cff999999v" .. H.version .. "|r")

    local close = CreateFrame("Button", "ForeverHUDConfigClose", win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)

    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.3)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", win, "TOPLEFT", 10, TOP_Y + 6)
    line:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, TOP_Y + 6)

    local sep = win:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(H.GOLD[1], H.GOLD[2], H.GOLD[3], 0.3)
    sep:SetWidth(1)
    sep:SetPoint("TOPLEFT", win, "TOPLEFT", NAV_W + 10, TOP_Y + 2)
    sep:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", NAV_W + 10, 14)

    -- (v1.63) Buscador arriba del arbol
    local sb = CreateFrame("EditBox", "ForeverHUDConfigSearch", win, "InputBoxTemplate")
    sb:SetWidth(NAV_W - 22)
    sb:SetHeight(20)
    sb:SetPoint("TOPLEFT", win, "TOPLEFT", 20, TOP_Y - 2)
    sb:SetAutoFocus(false)
    sb:SetMaxLetters(40)
    local hint = sb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", sb, "LEFT", 2, 0)
    hint:SetText("Buscar...")
    sb:SetScript("OnTextChanged", function(self)
        local t = self:GetText()
        if t == "" then hint:Show() else hint:Hide() end
        C:Search(t)
    end)
    sb:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    sb:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local list = C:LayoutNav()
        if list[1] then C:Select(list[1].matchSub or list[1].key) end
    end)
    self.search = sb
    self.noResults = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    self.noResults:SetPoint("TOPLEFT", win, "TOPLEFT", 18, NAV_TOP - 4)
    self.noResults:SetWidth(NAV_W - 20)
    self.noResults:SetJustifyH("LEFT")
    self.noResults:SetText("Nada con ese texto")
    self.noResults:Hide()

    -- (v1.63) Secciones del arbol
    self.tabs = {}
    for _, sc in ipairs(SECTIONS) do
        local tb = CreateFrame("Button", nil, win)
        tb:SetWidth(NAV_W - 16)
        tb:SetHeight(20)
        tb:SetHighlightTexture(HILITE, "ADD")
        local sel = tb:CreateTexture(nil, "BACKGROUND")
        sel:SetAllPoints(tb)
        sel:SetTexture(HILITE)
        sel:SetBlendMode("ADD")
        sel:SetVertexColor(1, 0.82, 0, 0.9)
        sel:Hide()
        tb.sel = sel
        local pm = tb:CreateTexture(nil, "ARTWORK")
        pm:SetWidth(14)
        pm:SetHeight(14)
        pm:SetPoint("LEFT", tb, "LEFT", 3, 0)
        tb.pm = pm
        local t = tb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("LEFT", tb, "LEFT", 20, 0)
        t:SetText(sc.name)
        tb.text = t
        tb.key = sc.key
        tb:SetScript("OnClick", function() H:Sound("igMainMenuOptionCheckBoxOn"); C:SelectSection(sc.key) end)
        tb:Hide()
        self.tabs[#self.tabs + 1] = tb
    end

    self.pages, self.byKey = {}, {}
    self:AddPage("home", "Inicio", BuildHome)
    self:AddPage("general", "General", BuildGeneral)
    self:AddPage("bars", "Barras", BuildBars)
    local hasClass = false
    if H.module and H.module.ConfigPages then
        for _, pg in ipairs(H.module:ConfigPages()) do
            self:AddPage(pg.key, pg.title, pg.build, pg.section, pg.short)
            hasClass = true
        end
    end
    if not hasClass then self:AddPage("myclass", "Mi clase", BuildMyClass) end
    H:EachFeature(function(f)
        if f.ConfigPages then
            for _, pg in ipairs(f:ConfigPages()) do self:AddPage(pg.key, pg.title, pg.build, pg.section, pg.short) end
        end
    end)
    self:AddPage("profiles", "Perfiles", BuildProfiles)


    -- (v1.66) Opciones avanzadas y Volver a lo recomendado
    local adv = CreateFrame("CheckButton", "ForeverHUDConfigAdv", win, "UICheckButtonTemplate")
    adv:SetWidth(24)
    adv:SetHeight(24)
    adv:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 12, 80)
    _G["ForeverHUDConfigAdvText"]:SetFontObject(GameFontHighlight)
    _G["ForeverHUDConfigAdvText"]:SetText("Opciones avanzadas")
    adv:SetScript("OnClick", function(b)
        H:Sound(b:GetChecked() and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        H.db.cfgAdv = b:GetChecked() and true or nil
        C:UpdateFooter()
    end)
    Tooltip(adv, "Opciones avanzadas", "Muestra también los tamaños finos, los colores y las condiciones de los efectos " ..
        "(pestaña Cuándo aparecen). Apagado, cada página muestra lo básico.",
        nil)
    self.advCheck = adv
    local cnt = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cnt:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 38, 70)
    cnt:SetWidth(NAV_W - 30)
    cnt:SetJustifyH("LEFT")
    self.advCount = cnt
    local reset = CreateFrame("Button", "ForeverHUDConfigReset", win, "UIPanelButtonTemplate")
    reset:SetWidth(NAV_W - 16)
    reset:SetHeight(22)
    reset:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 44)
    reset:SetText("Volver a lo recomendado")
    reset:SetScript("OnClick", function() H:Sound("igMainMenuOptionCheckBoxOn"); C:ResetPage() end)
    Tooltip(reset, "Volver a lo recomendado", "Vuelve las opciones de la página (o la pestaña) que estás viendo a como venían. " ..
        "Pide confirmación. No toca las demás páginas ni dónde está cada cosa en la pantalla.")
    self.resetBtn = reset

    local move = CreateFrame("Button", "ForeverHUDConfigMove", win, "UIPanelButtonTemplate")
    move:SetWidth(NAV_W - 16)
    move:SetHeight(24)
    move:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 16)
    move:SetText("Modo mover")
    move:SetScript("OnClick", function()
        H:SetMoveMode(not H.moveMode)
    end)

    self.section = "home"
    self:Select("home")
end

function C:Open(key)
    if not H.built then return end
    self:Build()
    win:Show()
    if key then self:Select(key) else self:RefreshAll() end
end

function C:Toggle()
    if win and win:IsShown() then win:Hide() else self:Open() end
end

---------------------------------------------------------------------------
-- Interfaz > AddOns > ForeverHUD
---------------------------------------------------------------------------
local panel = CreateFrame("Frame", "ForeverHUDOptionsPanel", UIParent)
panel.name = "ForeverHUD"
panel:Hide()
do
    local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    t:SetText(GOLD_HEX .. "Forever|rHUD")
    local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -10)
    d:SetWidth(380)
    d:SetJustifyH("LEFT")
    d:SetText("Toda la configuración está en su propia ventana. También se abre escribiendo /fhud.")
    local b = CreateFrame("Button", "ForeverHUDOptionsOpen", panel, "UIPanelButtonTemplate")
    b:SetWidth(200)
    b:SetHeight(24)
    b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -14)
    b:SetText("Abrir configuración")
    b:SetScript("OnClick", function()
        if InterfaceOptionsFrame then HideUIPanel(InterfaceOptionsFrame) end
        if GameMenuFrame then HideUIPanel(GameMenuFrame) end
        C:Open()
    end)
end
if InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
