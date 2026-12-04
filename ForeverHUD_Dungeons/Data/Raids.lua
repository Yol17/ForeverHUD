-- ForeverHUD_Dungeons - Data\Raids.lua
-- Jefes, entradas, portales y trash peligroso de las 9 bandas de WotLK (paso 7.6).
-- Coordenadas en % del mapa (0-100). Origen: posiciones de los NPC y objetos
-- del servidor (AzerothCore) pasadas al mapa de cada piso. Los que aparecen
-- por evento no tienen ubicacion o son aproximados (approx = true): se
-- corrigen solos al matarlos, y a mano con /fhud marcar.

local D = ForeverHUDDungeons
D.data = D.data or {}

D.data.naxxramas = {
    bosses = {
        { npc = 15956, name = "Anub'Rekhan", floor = 2, x = 30.7, y = 42.1, alt = { { floor = 5, x = 55.4, y = 27.7, label = "vista general" } } },
        { npc = 15953, name = "Gran viuda Faerlina", floor = 2, x = 43.9, y = 36.0, alt = { { floor = 5, x = 62.3, y = 24.5, label = "vista general" } } },
        { npc = 15952, name = "Maexxna", floor = 2, x = 71.4, y = 14.3, alt = { { floor = 5, x = 76.9, y = 13.0, label = "vista general" } } },
        { npc = 15954, name = "Noth el Pesteador", floor = 4, x = 33.5, y = 58.1, alt = { { floor = 5, x = 56.0, y = 73.9, label = "vista general" } } },
        { npc = 15936, name = "Heigan el Impuro", floor = 4, x = 51.7, y = 42.9, alt = { { floor = 5, x = 66.5, y = 65.0, label = "vista general" } } },
        { npc = 16011, name = "Loatheb", floor = 4, x = 75.8, y = 28.5, alt = { { floor = 5, x = 80.5, y = 56.7, label = "vista general" } } },
        { npc = 16061, name = "Instructor Razuvious", floor = 3, x = 43.3, y = 47.1, alt = { { floor = 5, x = 37.5, y = 67.6, label = "vista general" } } },
        { npc = 16060, name = "Gothik el Cosechador", floor = 3, x = 66.7, y = 61.7, alt = { { floor = 5, x = 51.1, y = 76.0, label = "vista general" } } },
        { npcs = { 16064, 16065, 30549, 16063 }, all = true, name = "Los Cuatro Jinetes", floor = 3, x = 30.7, y = 76.9, alt = { { floor = 5, x = 30.2, y = 84.8, label = "vista general" } } },
        { npc = 16028, name = "Remendejo", floor = 1, x = 53.9, y = 49.3, alt = { { floor = 5, x = 43.5, y = 31.5, label = "vista general" } } },
        { npc = 15931, name = "Grobbulus", floor = 1, x = 67.5, y = 53.2, alt = { { floor = 5, x = 50.6, y = 33.6, label = "vista general" } } },
        { npc = 15932, name = "Gluth", floor = 1, x = 47.2, y = 45.6, alt = { { floor = 5, x = 39.9, y = 29.6, label = "vista general" } } },
        { npc = 15928, name = "Thaddius", floor = 1, x = 26.2, y = 14.0, alt = { { floor = 5, x = 28.8, y = 12.9, label = "vista general" } } },
        { npc = 15989, name = "Sapphiron", floor = 6, x = 56.5, y = 67.3 },
        { npc = 15990, name = "Kel'Thuzad", floor = 6, x = 37.8, y = 15.3 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 73.8, y = 83.7 },
        { kind = "entrance", floor = 2, x = 28.1, y = 83.7 },
        { kind = "entrance", floor = 3, x = 71.7, y = 16.3 },
        { kind = "entrance", floor = 4, x = 30.1, y = 16.4 },
        { kind = "entrance", floor = 5, x = 54.0, y = 49.7 },
        { kind = "portal", name = "Orbe: volver a Naxxramas", floor = 6, x = 74.9, y = 73.3 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 4, x = 78.1, y = 28.5 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 5, x = 81.9, y = 56.7 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 2, x = 73.2, y = 20.7 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 5, x = 77.8, y = 16.4 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 3, x = 27.9, y = 80.4 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 5, x = 28.6, y = 86.8 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 1, x = 27.1, y = 10.5 },
        { kind = "portal", name = "Portal de vuelta a la entrada", floor = 5, x = 29.3, y = 11.0 },
        { kind = "portal", name = "Orbe: a la guarida de Sapphiron", floor = 1, x = 72.9, y = 84.8 },
        { kind = "portal", name = "Orbe: a la guarida de Sapphiron", floor = 2, x = 27.2, y = 84.8 },
        { kind = "portal", name = "Orbe: a la guarida de Sapphiron", floor = 3, x = 70.9, y = 17.3 },
        { kind = "portal", name = "Orbe: a la guarida de Sapphiron", floor = 4, x = 29.2, y = 17.4 },
        { kind = "portal", name = "Orbe: a la guarida de Sapphiron", floor = 5, x = 53.5, y = 50.3 },
        { kind = "trash", npc = 16168, name = "Gárgola piel de piedra", tip = "Interrumpir Piel de piedra: se cura y se vuelve inmune.", floor = 4, x = 34.2, y = 44.9 },
        { kind = "trash", npc = 16168, name = "Gárgola piel de piedra", tip = "Interrumpir Piel de piedra: se cura y se vuelve inmune.", floor = 4, x = 31.8, y = 34.0 },
        { kind = "trash", npc = 16168, name = "Gárgola piel de piedra", tip = "Interrumpir Piel de piedra: se cura y se vuelve inmune.", floor = 4, x = 34.4, y = 37.0 },
        { kind = "trash", npc = 16168, name = "Gárgola piel de piedra", tip = "Interrumpir Piel de piedra: se cura y se vuelve inmune.", floor = 4, x = 50.1, y = 72.0 },
        { kind = "trash", npc = 16021, name = "Monstruosidad viviente", tip = "Interrumpir Cadena de relámpagos.", floor = 1, x = 55.6, y = 84.4 },
        { kind = "trash", npc = 16021, name = "Monstruosidad viviente", tip = "Interrumpir Cadena de relámpagos.", floor = 1, x = 45.7, y = 80.9 },
        { kind = "trash", npc = 16021, name = "Monstruosidad viviente", tip = "Interrumpir Cadena de relámpagos.", floor = 1, x = 40.7, y = 70.0 },
        { kind = "trash", npc = 16145, name = "Capitán caballero de la Muerte", tip = "Pega fuerte y Golpe de peste: el tanque usa defensivos.", floor = 3, x = 48.6, y = 43.3 },
        { kind = "trash", npc = 16145, name = "Capitán caballero de la Muerte", tip = "Pega fuerte y Golpe de peste: el tanque usa defensivos.", floor = 4, x = 25.8, y = 42.4 },
        { kind = "trash", npc = 16145, name = "Capitán caballero de la Muerte", tip = "Pega fuerte y Golpe de peste: el tanque usa defensivos.", floor = 3, x = 59.0, y = 72.4 },
        { kind = "trash", npc = 16145, name = "Capitán caballero de la Muerte", tip = "Pega fuerte y Golpe de peste: el tanque usa defensivos.", floor = 3, x = 51.9, y = 74.4 },
    },
}

D.data.obsidiansanctum = {
    bosses = {
        { npc = 28860, name = "Sartharion", floor = 1, x = 50.1, y = 47.8 },
        { npc = 30452, name = "Tenebron (draco opcional)", floor = 1, x = 41.0, y = 48.7 },
        { npc = 30451, name = "Shadron (draco opcional)", floor = 1, x = 52.3, y = 32.7 },
        { npc = 30449, name = "Vesperon (draco opcional)", floor = 1, x = 52.7, y = 60.8 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 64.3, y = 50.1 },
        { kind = "trash", npc = 30681, name = "Ama de las llamas ónice", tip = "Pega en área de fuego: separarse.", floor = 1, x = 43.5, y = 34.2 },
        { kind = "trash", npc = 30681, name = "Ama de las llamas ónice", tip = "Pega en área de fuego: separarse.", floor = 1, x = 62.5, y = 42.8 },
        { kind = "trash", npc = 30681, name = "Ama de las llamas ónice", tip = "Pega en área de fuego: separarse.", floor = 1, x = 61.3, y = 56.8 },
        { kind = "trash", npc = 30681, name = "Ama de las llamas ónice", tip = "Pega en área de fuego: separarse.", floor = 1, x = 39.3, y = 58.9 },
    },
}

D.data.eyeofeternity = {
    bosses = {
        { npc = 28859, name = "Malygos", floor = 1, x = 38.3, y = 50.1 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 32.0, y = 59.2 },
    },
}

D.data.vaultofarchavon = {
    bosses = {
        { npc = 31125, name = "Archavon el Vigía de Piedra", floor = 1, x = 49.2, y = 17.1 },
        { npc = 33993, name = "Emalon el Vigía de la Tormenta", floor = 1, x = 62.5, y = 55.4 },
        { npc = 35013, name = "Koralon el Vigía de las Llamas", floor = 1, x = 34.4, y = 55.4 },
        { npc = 38433, name = "Toravon el Vigía de Hielo", floor = 1, x = 62.5, y = 36.6 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 49.3, y = 86.3 },
    },
}

D.data.ulduar = {
    bosses = {
        { npc = 33113, name = "Leviatán de llamas" },
        { npc = 33118, name = "Ignis el Maestro de la Caldera" },
        { npc = 33186, name = "Tajoescama" },
        { npc = 33293, name = "Desarmador XT-002" },
        { npcs = { 32867, 32927, 32857 }, all = true, name = "Asamblea de Hierro", floor = 1, x = 15.4, y = 56.4 },
        { npc = 32930, name = "Kologarn", floor = 1, x = 37.1, y = 9.4 },
        { npc = 33515, name = "Auriaya", floor = 2, x = 45.5, y = 68.7 },
        { npc = 32845, name = "Hodir", floor = 2, x = 64.6, y = 63.7 },
        { npc = 32865, name = "Thorim", floor = 2, x = 71.6, y = 49.0 },
        { npc = 32906, name = "Freya", floor = 2, x = 53.1, y = 25.5 },
        { npc = 33350, name = "Mimiron", floor = 4, x = 43.3, y = 32.3 },
        { npc = 33271, name = "General Vezax", floor = 3, x = 56.4, y = 60.3 },
        { npc = 33288, name = "Yogg-Saron", floor = 3, x = 68.0, y = 40.5, alt = { { floor = 5, x = 54.0, y = 64.4, label = "cerebro, fase 2" } } },
        { npc = 32871, name = "Algalon el Observador", floor = 1, x = 79.2, y = 45.8 },
    },
    marks = {
        { kind = "portal", name = "Teletransportador de Ulduar", floor = 2, x = 51.1, y = 79.6 },
        { kind = "portal", name = "Teletransportador de Ulduar", floor = 2, x = 51.0, y = 54.0 },
        { kind = "portal", name = "Teletransportador de Ulduar", floor = 3, x = 66.6, y = 60.0 },
        { kind = "portal", name = "Teletransportador de Ulduar", floor = 1, x = 37.1, y = 76.4 },
        { kind = "portal", name = "Teletransportador de Ulduar", floor = 4, x = 43.7, y = 62.2 },
        { kind = "trash", npc = 34198, name = "Reparador de hierro", tip = "Interrumpir: cura a los demás.", floor = 1, x = 38.9, y = 36.5 },
        { kind = "trash", npc = 34198, name = "Reparador de hierro", tip = "Interrumpir: cura a los demás.", floor = 1, x = 38.3, y = 64.5 },
        { kind = "trash", npc = 33772, name = "Horror sin rostro", tip = "Vacío: alejarse de la zona oscura.", floor = 3, x = 56.7, y = 55.8 },
        { kind = "trash", npc = 33772, name = "Horror sin rostro", tip = "Vacío: alejarse de la zona oscura.", floor = 3, x = 43.0, y = 51.9 },
        { kind = "trash", npc = 33772, name = "Horror sin rostro", tip = "Vacío: alejarse de la zona oscura.", floor = 3, x = 56.9, y = 65.6 },
        { kind = "trash", npc = 33819, name = "Mago de escarcha Crepuscular", tip = "Interrumpir: congela.", floor = 3, x = 51.6, y = 71.1 },
        { kind = "trash", npc = 33819, name = "Mago de escarcha Crepuscular", tip = "Interrumpir: congela.", floor = 3, x = 50.9, y = 52.9 },
        { kind = "trash", npc = 33819, name = "Mago de escarcha Crepuscular", tip = "Interrumpir: congela.", floor = 3, x = 51.3, y = 60.9 },
    },
}

D.data.trialofthecrusader = {
    bosses = {
        { npc = 34797, name = "Bestias de Rasganorte", floor = 1, x = 48.1, y = 52.4, approx = true },
        { npc = 34780, name = "Lord Jaraxxus", floor = 1, x = 51.1, y = 49.4, approx = true },
        { name = "Campeones de facción", floor = 1, x = 54.1, y = 52.4, approx = true },
        { npcs = { 34497, 34496 }, name = "Gemelas Val'kyr", floor = 1, x = 51.1, y = 55.4, approx = true },
        { npc = 34564, name = "Anub'arak", floor = 2, x = 53.4, y = 28.1, approx = true },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 67.0, y = 52.5 },
    },
}

D.data.onyxia = {
    bosses = {
        { npc = 10184, name = "Onyxia", floor = 1, x = 68.5, y = 33.8 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 37.8, y = 21.4 },
        { kind = "trash", npc = 12129, name = "Guardián de Onyxia", tip = "Están a los costados: no despertarlos antes de tiempo.", floor = 1, x = 43.4, y = 46.0 },
        { kind = "trash", npc = 12129, name = "Guardián de Onyxia", tip = "Están a los costados: no despertarlos antes de tiempo.", floor = 1, x = 65.6, y = 81.9 },
        { kind = "trash", npc = 12129, name = "Guardián de Onyxia", tip = "Están a los costados: no despertarlos antes de tiempo.", floor = 1, x = 67.0, y = 92.6 },
    },
}

D.data.icecrowncitadel = {
    bosses = {
        { npc = 36612, name = "Lord Tuétano", floor = 1, x = 39.0, y = 59.8 },
        { npc = 36855, name = "Lady Susurramuerte", floor = 1, x = 39.0, y = 85.6 },
        { name = "Batalla de naves" },
        { npc = 37813, name = "Libramorte Colmillosauro", floor = 3, x = 51.5, y = 8.8 },
        { npc = 36626, name = "Panzachancro", floor = 5, x = 19.8, y = 65.3 },
        { npc = 36627, name = "Carapútrea", floor = 5, x = 19.8, y = 42.1 },
        { npc = 36678, name = "Profesor Putricidio", floor = 5, x = 8.9, y = 53.8 },
        { npcs = { 37970, 37972, 37973 }, all = true, name = "Consejo de Príncipes de Sangre", floor = 5, x = 51.8, y = 11.5 },
        { npc = 37955, name = "Reina de Sangre Lana'thel", floor = 6, x = 51.4, y = 32.1 },
        { name = "Valithria Caminasueños", floor = 5, x = 76.7, y = 73.7 },
        { npc = 36853, name = "Sindragosa" },
        { npc = 36597, name = "El Rey Exánime", floor = 7, x = 49.6, y = 90.6 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 39.0, y = 6.9 },
        { kind = "trash", npc = 37007, name = "Vigía vinculado a la muerte", tip = "Despiertan al pasar: tanquearlos lejos del grupo.", floor = 1, x = 44.4, y = 36.8 },
        { kind = "trash", npc = 37007, name = "Vigía vinculado a la muerte", tip = "Despiertan al pasar: tanquearlos lejos del grupo.", floor = 1, x = 33.2, y = 36.8 },
        { kind = "trash", npc = 37007, name = "Vigía vinculado a la muerte", tip = "Despiertan al pasar: tanquearlos lejos del grupo.", floor = 1, x = 41.1, y = 48.6 },
        { kind = "trash", npc = 37007, name = "Vigía vinculado a la muerte", tip = "Despiertan al pasar: tanquearlos lejos del grupo.", floor = 1, x = 36.7, y = 48.6 },
        { kind = "trash", npc = 37664, name = "Archimago Caído Oscuro", tip = "Interrumpir Polimorfia y limpiarla.", floor = 6, x = 49.6, y = 70.9 },
        { kind = "trash", npc = 37664, name = "Archimago Caído Oscuro", tip = "Interrumpir Polimorfia y limpiarla.", floor = 6, x = 27.8, y = 56.1 },
        { kind = "trash", npc = 37664, name = "Archimago Caído Oscuro", tip = "Interrumpir Polimorfia y limpiarla.", floor = 6, x = 74.7, y = 56.0 },
        { kind = "trash", npc = 37098, name = "Heraldo Val'kyr", tip = "Matarlo rápido: aumenta su daño con el tiempo.", floor = 5, x = 51.9, y = 44.1 },
        { kind = "trash", npc = 37098, name = "Heraldo Val'kyr", tip = "Matarlo rápido: aumenta su daño con el tiempo.", floor = 5, x = 54.6, y = 58.1 },
        { kind = "trash", npc = 37531, name = "Cuidador de Guardias de Escarcha", tip = "Matar antes de Sindragosa: anillo de escarcha.", floor = 5, x = 74.0, y = 52.9 },
        { kind = "trash", npc = 37531, name = "Cuidador de Guardias de Escarcha", tip = "Matar antes de Sindragosa: anillo de escarcha.", floor = 5, x = 79.3, y = 53.2 },
    },
}

D.data.rubysanctum = {
    bosses = {
        { npc = 39751, name = "Baltharus el Batallador", floor = 1, x = 68.2, y = 55.0 },
        { npc = 39747, name = "Saviana Ira Llameante", floor = 1, x = 35.3, y = 55.3 },
        { npc = 39746, name = "General Zarithrian", floor = 1, x = 49.7, y = 75.6 },
        { npc = 39863, name = "Halion", floor = 1, x = 49.0, y = 54.4 },
    },
    marks = {
        { kind = "entrance", floor = 1, x = 49.0, y = 30.9 },
        { kind = "trash", npc = 40417, name = "Invocador Escamacalcinada", tip = "Interrumpir.", floor = 1, x = 64.4, y = 71.0 },
        { kind = "trash", npc = 40417, name = "Invocador Escamacalcinada", tip = "Interrumpir.", floor = 1, x = 42.7, y = 67.0 },
        { kind = "trash", npc = 40417, name = "Invocador Escamacalcinada", tip = "Interrumpir.", floor = 1, x = 59.9, y = 42.6 },
        { kind = "trash", npc = 40417, name = "Invocador Escamacalcinada", tip = "Interrumpir.", floor = 1, x = 35.9, y = 40.2 },
    },
}
