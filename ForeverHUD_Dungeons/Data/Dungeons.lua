-- ForeverHUD_Dungeons - Data\Dungeons.lua
-- Jefes, entradas y trash peligroso de las 16 mazmorras de WotLK (paso 7.2).
-- Coordenadas en % del mapa (0-100), igual que las de abajo de la ventana.
-- Origen: posiciones de los NPC del servidor (AzerothCore) pasadas al mapa
-- de cada piso. Las marcadas con approx = true son aproximadas (jefes que
-- aparecen por evento). Todas se corrigen solas al matar al jefe, y a mano
-- con /fhud marcar.

local D = ForeverHUDDungeons
D.data = D.data or {}

D.data.utgardekeep = {
    bosses = {
        { npc = 23953, name = "Príncipe Keleseth", floor = 1, x = 30.9, y = 65.8 },
        { npcs = { 24200, 24201 }, all = true, name = "Skarvald el Constructor y Dalronn el Controlador", floor = 2, x = 57.5, y = 60.8 },
        { npc = 23954, name = "Ingvar el Saqueador", floor = 3, x = 75.9, y = 35.2 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 69.5, y = 73.8 },
        { kind = "trash", npc = 23960, name = "Taumaturgo de runas Desollador de Dragones", tip = "Interrumpir: se pone un escudo de runas.", floor = 1, x = 46.5, y = 78.7 },
        { kind = "trash", npc = 23960, name = "Taumaturgo de runas Desollador de Dragones", tip = "Interrumpir: se pone un escudo de runas.", floor = 1, x = 50.9, y = 84.6 },
        { kind = "trash", npc = 23960, name = "Taumaturgo de runas Desollador de Dragones", tip = "Interrumpir: se pone un escudo de runas.", floor = 3, x = 32.5, y = 37.7 },
        { kind = "trash", npc = 24083, name = "Protodraco esclavizado", tip = "Aliento en cono y remolino: el tanque lo pone de espaldas.", floor = 1, x = 29.0, y = 36.4 },
        { kind = "trash", npc = 24083, name = "Protodraco esclavizado", tip = "Aliento en cono y remolino: el tanque lo pone de espaldas.", floor = 1, x = 34.6, y = 40.6 },
        { kind = "trash", npc = 24083, name = "Protodraco esclavizado", tip = "Aliento en cono y remolino: el tanque lo pone de espaldas.", floor = 1, x = 36.3, y = 24.0 },
        { kind = "trash", npc = 24085, name = "Supervisor Desollador de Dragones", tip = "Despierta a los protodracos: matarlo primero.", floor = 1, x = 20.6, y = 79.4 },
        { kind = "trash", npc = 24085, name = "Supervisor Desollador de Dragones", tip = "Despierta a los protodracos: matarlo primero.", floor = 1, x = 32.4, y = 85.6 },
        { kind = "trash", npc = 24085, name = "Supervisor Desollador de Dragones", tip = "Despierta a los protodracos: matarlo primero.", floor = 1, x = 45.7, y = 83.0 },
    },
}

D.data.nexus = {
    bosses = {
        { npc = 26731, name = "Gran maga Telestra", floor = 1, x = 27.6, y = 41.3 },
        { npc = 26763, name = "Anomalus", floor = 1, x = 62.0, y = 21.9 },
        { npc = 26794, name = "Ormorok el Moldeador de Árboles", floor = 1, x = 56.2, y = 72.6 },
        { npc = 26723, name = "Keristrasza", floor = 1, x = 36.2, y = 67.7 },
        { npcs = { 26796, 26798 }, name = "Comandante Kolurg o Barbarrecia (heroico)", floor = 1, x = 18.8, y = 50.9, heroic = true },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 36.7, y = 88.9 },
        { kind = "trash", npc = 26727, name = "Ascendiente cazamagos", tip = "Interrumpir y purgar: polimorfa y castea fuerte.", floor = 1, x = 30.0, y = 29.7 },
        { kind = "trash", npc = 26727, name = "Ascendiente cazamagos", tip = "Interrumpir y purgar: polimorfa y castea fuerte.", floor = 1, x = 22.0, y = 59.0 },
        { kind = "trash", npc = 26727, name = "Ascendiente cazamagos", tip = "Interrumpir y purgar: polimorfa y castea fuerte.", floor = 1, x = 28.0, y = 37.8 },
        { kind = "trash", npc = 26793, name = "Deshilachador cristalino", tip = "Al morir queda como semilla y revive: no pelear cerca de otro grupo.", floor = 1, x = 56.2, y = 53.8 },
        { kind = "trash", npc = 26793, name = "Deshilachador cristalino", tip = "Al morir queda como semilla y revive: no pelear cerca de otro grupo.", floor = 1, x = 52.3, y = 52.4 },
        { kind = "trash", npc = 26793, name = "Deshilachador cristalino", tip = "Al morir queda como semilla y revive: no pelear cerca de otro grupo.", floor = 1, x = 64.0, y = 52.0 },
        { kind = "trash", npc = 26722, name = "Magus azur", tip = "Interrumpir.", floor = 1, x = 41.8, y = 73.0 },
    },
}

D.data.azjolnerub = {
    bosses = {
        { npc = 28684, name = "Krik'thir el Vigía de la Puerta", floor = 3, x = 49.9, y = 45.1 },
        { npc = 28921, name = "Hadronox", floor = 2, x = 50.5, y = 63.1 },
        { npc = 29120, name = "Anub'arak", floor = 1, x = 63.0, y = 48.4 },
    },
    marks = {
        { kind = "entrance", floor = 3, x = 9.2, y = 92.5 },
        { kind = "trash", npc = 28733, name = "Taumaturgo de las Sombras Anub'ar", tip = "Interrumpir.", floor = 3, x = 45.6, y = 36.9 },
        { kind = "trash", npc = 28733, name = "Taumaturgo de las Sombras Anub'ar", tip = "Interrumpir.", floor = 3, x = 43.5, y = 54.6 },
        { kind = "trash", npc = 28730, name = "Vigía Gashra", tip = "Vigía de Krik'thir: enfurece. Separarlo.", floor = 3, x = 45.2, y = 46.3 },
    },
}

D.data.ahnkahet = {
    bosses = {
        { npc = 29309, name = "Anciano Nadox", floor = 1, x = 69.1, y = 26.0 },
        { npc = 29308, name = "Príncipe Taldaram", floor = 1, x = 63.0, y = 49.4 },
        { npc = 30258, name = "Amanitar (heroico)", floor = 1, x = 66.4, y = 78.4, heroic = true },
        { npc = 29310, name = "Jedoga Buscasombras", floor = 1, x = 48.5, y = 73.5 },
        { npc = 29311, name = "Heraldo Volazj", floor = 1, x = 21.4, y = 50.7 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 90.2, y = 79.5 },
        { kind = "trash", npc = 30319, name = "Taumaturgo oscuro Crepuscular", tip = "Interrumpir.", floor = 1, x = 57.6, y = 60.8 },
        { kind = "trash", npc = 30319, name = "Taumaturgo oscuro Crepuscular", tip = "Interrumpir.", floor = 1, x = 53.1, y = 58.3 },
        { kind = "trash", npc = 30319, name = "Taumaturgo oscuro Crepuscular", tip = "Interrumpir.", floor = 1, x = 58.1, y = 67.2 },
        { kind = "trash", npc = 30279, name = "Reptador de las profundidades", tip = "Veneno: muchos en grupo.", floor = 1, x = 76.1, y = 53.7 },
        { kind = "trash", npc = 30279, name = "Reptador de las profundidades", tip = "Veneno: muchos en grupo.", floor = 1, x = 76.3, y = 46.5 },
        { kind = "trash", npc = 30279, name = "Reptador de las profundidades", tip = "Veneno: muchos en grupo.", floor = 1, x = 78.4, y = 56.1 },
        { kind = "trash", npc = 30276, name = "Hilandero de telas Ahn'kahar", tip = "Enreda: interrumpir.", floor = 1, x = 74.3, y = 26.5 },
        { kind = "trash", npc = 30276, name = "Hilandero de telas Ahn'kahar", tip = "Enreda: interrumpir.", floor = 1, x = 78.5, y = 46.2 },
        { kind = "trash", npc = 30276, name = "Hilandero de telas Ahn'kahar", tip = "Enreda: interrumpir.", floor = 1, x = 66.4, y = 45.8 },
    },
}

D.data.draktharon = {
    bosses = {
        { npc = 26630, name = "Trollgore", floor = 1, x = 57.0, y = 20.2 },
        { npc = 26631, name = "Novos el Invocador", floor = 1, x = 69.5, y = 47.6 },
        { npc = 27483, name = "Rey Dred", floor = 1, x = 62.9, y = 87.7 },
        { npc = 26632, name = "El Profeta Tharon'ja", floor = 2, x = 47.3, y = 13.1 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 29.2, y = 81.0 },
        { kind = "trash", npc = 26626, name = "Reanimador de la Plaga", tip = "Interrumpir: revive a los muertos.", floor = 1, x = 48.0, y = 52.2 },
        { kind = "trash", npc = 26626, name = "Reanimador de la Plaga", tip = "Interrumpir: revive a los muertos.", floor = 1, x = 47.9, y = 75.4 },
        { kind = "trash", npc = 26641, name = "Destripador Drakkari", tip = "Sangrado fuerte: el tanque usa defensivos.", floor = 1, x = 63.8, y = 87.2 },
        { kind = "trash", npc = 26641, name = "Destripador Drakkari", tip = "Sangrado fuerte: el tanque usa defensivos.", floor = 1, x = 56.9, y = 83.5 },
        { kind = "trash", npc = 26641, name = "Destripador Drakkari", tip = "Sangrado fuerte: el tanque usa defensivos.", floor = 1, x = 67.0, y = 81.4 },
        { kind = "trash", npc = 26636, name = "Alzado Drakkari maga de almas", tip = "Interrumpir.", floor = 1, x = 56.6, y = 35.9 },
        { kind = "trash", npc = 26636, name = "Alzado Drakkari maga de almas", tip = "Interrumpir.", floor = 1, x = 48.3, y = 73.1 },
    },
}

D.data.violethold = {
    bosses = {
        { npc = 29315, name = "Erekem (celda)", floor = 1, x = 19.7, y = 66.0 },
        { npc = 29316, name = "Moragg (celda)", floor = 1, x = 75.5, y = 52.8 },
        { npc = 29313, name = "Ichoron (celda)", floor = 1, x = 67.1, y = 24.7 },
        { npc = 29266, name = "Xevozz (celda)", floor = 1, x = 29.6, y = 44.3 },
        { npc = 29312, name = "Lavanthor (celda)", floor = 1, x = 67.5, y = 81.7 },
        { npc = 29314, name = "Zuramat el Obliterador (celda)", floor = 1, x = 23.7, y = 29.3 },
        { npc = 31134, name = "Cyanigosa (jefa final)", floor = 1, x = 46.5, y = 50.0, approx = true },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 47.7, y = 92.0 },
    },
}

D.data.gundrak = {
    bosses = {
        { npc = 29304, name = "Slad'ran", floor = 1, x = 54.1, y = 48.7 },
        { npc = 29307, name = "Coloso Drakkari", floor = 1, x = 46.6, y = 65.6 },
        { npc = 29305, name = "Moorabi", floor = 1, x = 39.3, y = 49.1 },
        { npc = 29932, name = "Eck el Feroz (heroico)", heroic = true },
        { npc = 29306, name = "Gal'darah", floor = 1, x = 46.5, y = 25.5 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 36.8, y = 29.3 },
        { kind = "entrance", floor = 1, x = 56.6, y = 28.9 },
        { kind = "trash", npc = 29829, name = "Sacudetierra Drakkari", tip = "Derriba a todos: pelear lejos de bordes.", floor = 1, x = 34.9, y = 49.1 },
        { kind = "trash", npc = 29829, name = "Sacudetierra Drakkari", tip = "Derriba a todos: pelear lejos de bordes.", floor = 1, x = 38.4, y = 78.9 },
        { kind = "trash", npc = 29829, name = "Sacudetierra Drakkari", tip = "Derriba a todos: pelear lejos de bordes.", floor = 1, x = 34.0, y = 60.0 },
        { kind = "trash", npc = 29874, name = "Incitador Drakkari", tip = "Golpe que lanza: el tanque de espaldas a la pared.", floor = 1, x = 34.7, y = 48.2 },
        { kind = "trash", npc = 29822, name = "Tejedor de fuego Drakkari", tip = "Interrumpir.", floor = 1, x = 58.4, y = 67.9 },
        { kind = "trash", npc = 29822, name = "Tejedor de fuego Drakkari", tip = "Interrumpir.", floor = 1, x = 34.9, y = 53.2 },
        { kind = "trash", npc = 29822, name = "Tejedor de fuego Drakkari", tip = "Interrumpir.", floor = 1, x = 31.5, y = 80.9 },
    },
}

D.data.hallsofstone = {
    bosses = {
        { npc = 27977, name = "Krystallus", floor = 1, x = 39.8, y = 59.9 },
        { npc = 27975, name = "Doncella de Pena", floor = 1, x = 50.0, y = 86.9 },
        { name = "Tribunal de los Tiempos (con Brann)", floor = 1, x = 70.9, y = 48.7 },
        { npc = 27978, name = "Sjonnir el Afilador", floor = 1, x = 49.9, y = 13.2 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 34.8, y = 36.3 },
        { kind = "trash", npc = 27963, name = "Teúrgo Runa Oscura", tip = "Interrumpir.", floor = 1, x = 47.0, y = 33.6 },
        { kind = "trash", npc = 27963, name = "Teúrgo Runa Oscura", tip = "Interrumpir.", floor = 1, x = 49.1, y = 61.3 },
        { kind = "trash", npc = 27963, name = "Teúrgo Runa Oscura", tip = "Interrumpir.", floor = 1, x = 51.2, y = 40.9 },
        { kind = "trash", npc = 27965, name = "Moldeador Runa Oscura", tip = "Interrumpir.", floor = 1, x = 44.2, y = 54.0 },
        { kind = "trash", npc = 27965, name = "Moldeador Runa Oscura", tip = "Interrumpir.", floor = 1, x = 30.7, y = 58.1 },
        { kind = "trash", npc = 27965, name = "Moldeador Runa Oscura", tip = "Interrumpir.", floor = 1, x = 37.3, y = 51.4 },
    },
}

D.data.hallsoflightning = {
    bosses = {
        { npc = 28586, name = "General Bjarngrim", floor = 1, x = 54.9, y = 72.2 },
        { npc = 28587, name = "Volkhan", floor = 1, x = 68.1, y = 53.6 },
        { npc = 28546, name = "Ionar", floor = 2, x = 60.9, y = 74.1 },
        { npc = 28923, name = "Loken", floor = 2, x = 19.2, y = 52.0 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 4.3, y = 53.8 },
        { kind = "trash", npc = 28581, name = "Táctico forjado por la tormenta", tip = "Interrumpir.", floor = 1, x = 41.6, y = 37.3 },
        { kind = "trash", npc = 28581, name = "Táctico forjado por la tormenta", tip = "Interrumpir.", floor = 1, x = 38.4, y = 47.6 },
        { kind = "trash", npc = 28581, name = "Táctico forjado por la tormenta", tip = "Interrumpir.", floor = 1, x = 49.4, y = 70.1 },
        { kind = "trash", npc = 28579, name = "Rabioso de acero endurecido", tip = "Pega fuerte: controlar.", floor = 1, x = 56.1, y = 51.7 },
        { kind = "trash", npc = 28579, name = "Rabioso de acero endurecido", tip = "Pega fuerte: controlar.", floor = 1, x = 32.5, y = 52.4 },
        { kind = "trash", npc = 28579, name = "Rabioso de acero endurecido", tip = "Pega fuerte: controlar.", floor = 1, x = 42.4, y = 35.1 },
        { kind = "trash", npc = 28965, name = "Atronador de titanio", tip = "Lanza: separarse.", floor = 1, x = 75.8, y = 82.1 },
        { kind = "trash", npc = 28965, name = "Atronador de titanio", tip = "Lanza: separarse.", floor = 1, x = 82.5, y = 71.7 },
        { kind = "trash", npc = 28965, name = "Atronador de titanio", tip = "Lanza: separarse.", floor = 1, x = 75.7, y = 74.4 },
    },
}

D.data.oculus = {
    bosses = {
        { npc = 27654, name = "Drakos el Interrogador", floor = 1, x = 49.8, y = 79.4 },
        { npc = 27447, name = "Varos Zancanubes", floor = 2, x = 46.1, y = 19.1 },
        { npc = 27655, name = "Señor de los magos Urom", floor = 3, x = 70.8, y = 27.0 },
        { npc = 27656, name = "Guardián de Ley Eregos", floor = 4, x = 35.9, y = 55.9 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 61.2, y = 47.9 },
        { kind = "trash", npc = 27640, name = "Conjurador señor del anillo", tip = "Interrumpir.", floor = 2, x = 55.6, y = 67.2 },
        { kind = "trash", npc = 27640, name = "Conjurador señor del anillo", tip = "Interrumpir.", floor = 2, x = 41.7, y = 64.6 },
        { kind = "trash", npc = 27640, name = "Conjurador señor del anillo", tip = "Interrumpir.", floor = 2, x = 59.5, y = 55.9 },
        { kind = "trash", npc = 27641, name = "Ensamblaje de centrífuga", tip = "Matar los 10 para bajar el escudo de Varos.", floor = 2, x = 57.6, y = 66.2 },
        { kind = "trash", npc = 27641, name = "Ensamblaje de centrífuga", tip = "Matar los 10 para bajar el escudo de Varos.", floor = 2, x = 41.1, y = 67.4 },
        { kind = "trash", npc = 27641, name = "Ensamblaje de centrífuga", tip = "Matar los 10 para bajar el escudo de Varos.", floor = 2, x = 57.7, y = 54.3 },
    },
}

D.data.utgardepinnacle = {
    bosses = {
        { npc = 26668, name = "Svala Penaumbría", floor = 2, x = 46.9, y = 72.5, approx = true },
        { npc = 26687, name = "Gortok Pezuña Pálida", floor = 1, x = 55.5, y = 63.4 },
        { npc = 26693, name = "Skadi el Despiadado", floor = 1, x = 65.3, y = 57.3 },
        { npc = 26861, name = "Rey Ymiron", floor = 1, x = 25.2, y = 43.7 },
    },
    marks = {
        { kind = "entrance", floor = 2, x = 44.5, y = 15.4 },
        { kind = "trash", npc = 26670, name = "Cazador de carne Ymirjar", tip = "Veneno: limpiar.", floor = 1, x = 45.3, y = 88.5 },
        { kind = "trash", npc = 26670, name = "Cazador de carne Ymirjar", tip = "Veneno: limpiar.", floor = 1, x = 55.3, y = 72.3 },
        { kind = "trash", npc = 26670, name = "Cazador de carne Ymirjar", tip = "Veneno: limpiar.", floor = 1, x = 42.8, y = 74.2 },
        { kind = "trash", npc = 26553, name = "Fanático Desollador de Dragones", tip = "Pega fuerte.", floor = 1, x = 17.0, y = 30.4 },
        { kind = "trash", npc = 26553, name = "Fanático Desollador de Dragones", tip = "Pega fuerte.", floor = 1, x = 17.5, y = 63.5 },
        { kind = "trash", npc = 26553, name = "Fanático Desollador de Dragones", tip = "Pega fuerte.", floor = 1, x = 17.9, y = 41.0 },
    },
}

D.data.cullingofstratholme = {
    bosses = {
        { npc = 26529, name = "Garfio de carne (oleada 5)", floor = 2, x = 48.0, y = 86.0, approx = true },
        { npc = 26530, name = "Salramm el Esculpecarne (oleada 10)", floor = 2, x = 53.0, y = 86.0, approx = true },
        { npc = 26532, name = "Señor Crono Época", floor = 2, x = 45.0, y = 55.0, approx = true },
        { npc = 32273, name = "Corruptor Infinito (heroico, contrarreloj)", floor = 2, x = 31.7, y = 42.4, heroic = true, approx = true },
        { name = "Mal'Ganis", floor = 2, x = 50.0, y = 15.0, approx = true },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 87.4, y = 71.2 },
    },
}

D.data.trialofthechampion = {
    bosses = {
        { name = "Campeones (justa)", floor = 1, x = 52.5, y = 58.6, approx = true },
        { npcs = { 35119, 34928 }, name = "Eadric el Puro o Confesora Paletress", floor = 1, x = 54.5, y = 58.6, approx = true },
        { npc = 35451, name = "El Caballero Negro", floor = 1, x = 56.5, y = 58.6, approx = true },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 51.2, y = 28.7 },
    },
}

D.data.forgeofsouls = {
    bosses = {
        { npc = 36497, name = "Bronjahm", floor = 1, x = 43.3, y = 50.0 },
        { npc = 36502, name = "Devorador de Almas", floor = 1, x = 43.3, y = 12.2 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 66.2, y = 88.8 },
        { kind = "trash", npc = 36516, name = "Animador guardaalmas", tip = "Interrumpir.", floor = 1, x = 54.9, y = 63.7 },
        { kind = "trash", npc = 36516, name = "Animador guardaalmas", tip = "Interrumpir.", floor = 1, x = 39.3, y = 55.5 },
        { kind = "trash", npc = 36516, name = "Animador guardaalmas", tip = "Interrumpir.", floor = 1, x = 68.4, y = 62.7 },
        { kind = "trash", npc = 36551, name = "Aparición rencorosa", tip = "Explota: alejarse.", floor = 1, x = 47.4, y = 37.8 },
        { kind = "trash", npc = 36551, name = "Aparición rencorosa", tip = "Explota: alejarse.", floor = 1, x = 61.3, y = 85.4 },
        { kind = "trash", npc = 36551, name = "Aparición rencorosa", tip = "Explota: alejarse.", floor = 1, x = 66.4, y = 58.2 },
        { kind = "trash", npc = 36522, name = "Horror de almas", tip = "Pega fuerte: el tanque usa defensivos.", floor = 1, x = 40.2, y = 54.2 },
        { kind = "trash", npc = 36522, name = "Horror de almas", tip = "Pega fuerte: el tanque usa defensivos.", floor = 1, x = 39.5, y = 47.5 },
        { kind = "trash", npc = 36522, name = "Horror de almas", tip = "Pega fuerte: el tanque usa defensivos.", floor = 1, x = 54.2, y = 62.7 },
    },
}

D.data.pitofsaron = {
    bosses = {
        { npc = 36494, name = "Maestro de forja Garfrost", floor = 1, x = 68.8, y = 53.2 },
        { npc = 36476, name = "Ick y Krick", floor = 1, x = 46.7, y = 39.4 },
        { npc = 36658, name = "Señor de la Plaga Tyrannus", floor = 1, x = 43.7, y = 23.4 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 40.9, y = 81.3 },
    },
}

D.data.hallsofreflection = {
    bosses = {
        { npc = 38112, name = "Falric", floor = 1, x = 36.2, y = 73.2 },
        { npc = 38113, name = "Marwyn", floor = 1, x = 41.7, y = 64.4 },
        { name = "El Rey Exánime (huida)", floor = 1, x = 32.6, y = 59.8 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 47.4, y = 80.9 },
    },
}
