-- ForeverHUD_Dungeons - Data\Instances.lua
-- Las 25 instancias de WotLK (16 mazmorras y 9 bandas).
--   area:    ID del mapa en el juego (GetCurrentMapAreaID)
--   file:    nombre del mapa en el cliente (Interface\WorldMap\<file>\...)
--   floors:  pisos esperados (se confirman solos: probando las texturas
--            del cliente y, al entrar, con GetNumDungeonMapLevels)
--   wowhead: zona en Wowhead, para el boton Guia
-- Los jefes, escaleras, portales y trash se suman en los pasos 7.2 a 7.6.

local D = ForeverHUDDungeons

D.instances = {
    -- Mazmorras
    { key = "utgardekeep",   kind = "dungeon", name = "Fortaleza de Utgarde",        level = "69-72", area = 523, file = "UtgardeKeep",       floors = 3, wowhead = 206 },
    { key = "nexus",         kind = "dungeon", name = "El Nexo",                     level = "71-73", area = 520, file = "TheNexus",          floors = 1, wowhead = 4120 },
    { key = "azjolnerub",    kind = "dungeon", name = "Azjol-Nerub",                 level = "72-74", area = 533, file = "AzjolNerub",        floors = 3, wowhead = 3477 },
    { key = "ahnkahet",      kind = "dungeon", name = "Ahn'kahet: El Antiguo Reino", level = "73-75", area = 522, file = "Ahnkahet",          floors = 1, wowhead = 4494 },
    { key = "draktharon",    kind = "dungeon", name = "Fortaleza de Drak'Tharon",    level = "74-76", area = 534, file = "DrakTharonKeep",    floors = 2, wowhead = 4196 },
    { key = "violethold",    kind = "dungeon", name = "El Bastión Violeta",          level = "75-77", area = 536, file = "VioletHold",        floors = 1, wowhead = 4415 },
    { key = "gundrak",       kind = "dungeon", name = "Gundrak",                     level = "76-78", area = 530, file = "Gundrak",           floors = 1, wowhead = 4416 },
    { key = "hallsofstone",  kind = "dungeon", name = "Cámaras de Piedra",           level = "77-79", area = 526, file = "Ulduar77",          floors = 1, wowhead = 4264 },
    { key = "hallsoflightning", kind = "dungeon", name = "Cámaras de Relámpagos",    level = "80",    area = 525, file = "HallsofLightning",  floors = 2, wowhead = 4272 },
    { key = "oculus",        kind = "dungeon", name = "El Oculus",                   level = "80",    area = 528, file = "Nexus80",           floors = 4, wowhead = 4228 },
    { key = "utgardepinnacle", kind = "dungeon", name = "Pináculo de Utgarde",       level = "80",    area = 524, file = "UtgardePinnacle",   floors = 2, wowhead = 1196 },
    { key = "cullingofstratholme", kind = "dungeon", name = "La Matanza de Stratholme", level = "80", area = 521, file = "CoTStratholme",     floors = 1, wowhead = 4100,
      -- El juego tiene 2 niveles con el mismo dibujo (afuera de la puerta y la
      -- ciudad): se muestran como un solo piso.
      floorAlias = { [2] = 1 } },
    { key = "trialofthechampion", kind = "dungeon", name = "Prueba del Campeón",     level = "80",    area = 542, file = "TheArgentColiseum", floors = 1, wowhead = 4723 },
    { key = "forgeofsouls",  kind = "dungeon", name = "La Forja de Almas",           level = "80",    area = 601, file = "TheForgeofSouls",   floors = 1, wowhead = 4809 },
    { key = "pitofsaron",    kind = "dungeon", name = "Foso de Saron",               level = "80",    area = 602, file = "PitofSaron",        floors = 1, wowhead = 4813 },
    { key = "hallsofreflection", kind = "dungeon", name = "Cámaras de Reflexión",    level = "80",    area = 603, file = "HallsofReflection", floors = 1, wowhead = 4820 },

    -- Bandas
    { key = "naxxramas",     kind = "raid", name = "Naxxramas",                       level = "80", area = 535, file = "Naxxramas",          floors = 6, wowhead = 3456 },
    { key = "obsidiansanctum", kind = "raid", name = "El Sagrario Obsidiana",         level = "80", area = 531, file = "TheObsidianSanctum", floors = 1, wowhead = 4493 },
    { key = "eyeofeternity", kind = "raid", name = "El Ojo de la Eternidad",          level = "80", area = 527, file = "TheEyeofEternity",   floors = 1, wowhead = 4500 },
    { key = "vaultofarchavon", kind = "raid", name = "La Cámara de Archavon",         level = "80", area = 532, file = "VaultofArchavon",    floors = 1, wowhead = 4603 },
    { key = "ulduar",        kind = "raid", name = "Ulduar",                          level = "80", area = 529, file = "Ulduar",             floors = 6, wowhead = 4273 },
    { key = "trialofthecrusader", kind = "raid", name = "Prueba del Cruzado",         level = "80", area = 543, file = "TheArgentColiseum",  floors = 2, wowhead = 4722 },
    { key = "onyxia",        kind = "raid", name = "Guarida de Onyxia",               level = "80", area = nil, file = "OnyxiasLair",        floors = 1, wowhead = 2159 },
    { key = "icecrowncitadel", kind = "raid", name = "Ciudadela de la Corona de Hielo", level = "80", area = 604, file = "IcecrownCitadel",  floors = 8, wowhead = 4812 },
    { key = "rubysanctum",   kind = "raid", name = "El Sagrario Rubí",                level = "80", area = 609, file = "TheRubySanctum",     floors = 1, wowhead = 4987 },
}
