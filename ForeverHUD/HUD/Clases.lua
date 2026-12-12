-- ForeverHUD - HUD\Clases.lua
-- Apartado de cada clase para el rastreador de auras (HUD\Auras.lua):
-- que auras vigila por defecto, en que grupo van y que cooldowns muestra.
-- El motor es el mismo para todas las clases; sumar una clase es sumar su tabla aca.
--
-- Cada aura:
--   id      = hechizo (el nombre se lee del juego, sirve en cualquier idioma)
--   unit    = "player" (vos), "target", "focus" o "group" (el primero del grupo que la tenga)
--   harm    = true si es un debuff
--   mine    = true: solo la tuya (por ejemplo, tu Choque de llamas y no el de otro chaman)
--   group   = grupo donde se muestra: "under" (barras debajo del HUD), "buffs" (iconos al costado),
--             "procs" (iconos grandes arriba), "counter" (contador tipo combos)
--   spec    = 1, 2, 3 o una lista { 1, 2 }: solo con esa rama de talentos (sin spec = todas)
--   color   = color de la barra
--   max     = maximo de stacks (para el contador)
--   band    = true: tambien se ve en los marcos de banda (en cada integrante que la tenga)
--             (group = "none": solo en los marcos de banda, no en el HUD)
--   warn    = { missing = true (avisar si falta en combate), proc = true (avisar al entrar),
--               expire = segundos (avisar cuando esta por vencer), full = true (avisar al llegar al maximo) }
-- key     = (opcional) nombre propio si el mismo hechizo aparece dos veces en la lista
-- Cada cooldown: un numero (ID del hechizo) o { id, spec, item = objeto que cuenta, glow = aura que lo ilumina }
-- Solo se muestran los hechizos que el personaje conoce.

local H = ForeverHUD
H.AuraClasses = H.AuraClasses or {}
local D = H.AuraClasses

---------------------------------------------------------------------------
-- Picaro (lo mismo que tenia HUD\Rogue.lua hasta la v1.44)
---------------------------------------------------------------------------
D.ROGUE = {
    auras = {
        { id = 5171,  unit = "player", group = "under", color = { 1.00, 0.78, 0.15 } },                           -- Hacer picadillo
        { id = 1943,  unit = "target", harm = true, mine = true, group = "under", color = { 0.85, 0.12, 0.12 } },  -- Ruptura
        { id = 703,   unit = "target", harm = true, mine = true, group = "under", color = { 0.75, 0.20, 0.20 } },  -- Garrote
        { id = 32645, unit = "player", group = "under", color = { 0.35, 0.85, 0.25 } },                           -- Envenenar
        { id = 51662, unit = "player", group = "under", color = { 0.70, 0.10, 0.30 } },                           -- Ansia de sangre
        { id = 8647,  unit = "target", harm = true, mine = true, group = "under", color = { 0.60, 0.60, 0.65 } },  -- Exponer armadura
        { id = 2818,  unit = "target", harm = true, mine = true, group = "under", color = { 0.20, 0.75, 0.35 } },  -- Veneno mortal
    },
    cooldowns = {
        1766,  -- Patada
        408,   -- Golpe en los rinones
        1776,  -- Gubia
        2094,  -- Ceguera
        51722, -- Desarmar
        5277,  -- Evasion
        31224, -- Capa de las Sombras
        1856,  -- Esfumarse
        2983,  -- Sprint
        57934, -- Secretos del oficio
        36554, -- Paso de las Sombras
        51713, -- Danza de las Sombras
        13750, -- Subidon de adrenalina
        51690, -- Aluvion letal
        14177, -- Sangre fria
        14185, -- Preparacion
    },
}

---------------------------------------------------------------------------
-- Chaman (1 = Elemental, 2 = Mejora, 3 = Restauracion)
---------------------------------------------------------------------------
D.SHAMAN = {
    totems = true,   -- grupo de totems con tiempo y aviso de "lejos"
    purge = true,    -- grupo con los buffs de magia del objetivo que podes purgar
    -- Encantamiento de arma que tiene que estar (aviso como el de venenos)
    weapons = {
        [1] = { mh = 8024 },                 -- Elemental: Arma Lengua de Fuego
        [2] = { mh = 8232, oh = 8024 },      -- Mejora: Viento Furioso y Lengua de Fuego
        [3] = { mh = 51730 },                -- Restauracion: Arma Vida terrestre
    },
    auras = {
        -- Todas las ramas
        { id = 8050,  unit = "target", harm = true, mine = true, group = "under", color = { 0.95, 0.45, 0.10 }, spec = { 1, 2 } }, -- Choque de llamas
        { id = 57724, unit = "player", harm = true, group = "buffs" },                                         -- Saciado
        { id = 57723, unit = "player", harm = true, group = "buffs" },                                         -- Agotamiento
        { id = 32182, unit = "player", group = "buffs" },                                                      -- Heroismo
        { id = 2825,  unit = "player", group = "buffs" },                                                      -- Ansia de sangre
        -- Elemental
        { id = 324,   unit = "player", group = "buffs", spec = 1 },                                            -- Escudo de relampagos
        { id = 16246, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                   -- Concentracion elemental
        { id = 16166, unit = "player", group = "buffs", spec = 1 },                                            -- Maestria elemental
        -- Mejora
        { id = 53817, unit = "player", group = "counter", spec = 2, max = 5, color = { 0.45, 0.65, 1.00 }, warn = { full = true } },       -- Arma vorágine
        { id = 17364, unit = "target", harm = true, mine = true, group = "under", color = { 0.45, 0.50, 0.95 }, spec = 2 }, -- Golpe de tormenta
        { id = 324,   key = "324m", unit = "player", group = "buffs", spec = 2, warn = { missing = true } },                -- Escudo de relampagos
        { id = 30823, unit = "player", group = "buffs", spec = 2 },                                            -- Ira chamanistica
        -- Restauracion
        { id = 974,   unit = "group", mine = true, group = "under", color = { 0.70, 0.55, 0.20 }, spec = 3, band = true, warn = { missing = true } }, -- Escudo de tierra
        { id = 61295, unit = "target", mine = true, group = "under", color = { 0.20, 0.75, 0.70 }, spec = 3, band = true },                         -- Mareas vivas
        { id = 52127, unit = "player", group = "buffs", spec = 3, warn = { missing = true } },                -- Escudo de agua
        { id = 53390, unit = "player", group = "procs", spec = 3 },                                            -- Ondas de marea
    },
    cooldowns = {
        57994,                                                         -- Corte de viento
        { id = 51505, spec = 1, glow = { id = 8050, unit = "target", harm = true, mine = true } }, -- Ráfaga de lava (brilla con tu Choque de llamas)
        { id = 421,   spec = 1 },                                      -- Cadena de relámpagos
        { id = 51490, spec = 1 },                                      -- Tormenta de truenos
        { id = 16166, spec = 1 },                                      -- Maestria elemental
        { id = 17364, spec = 2 },                                      -- Golpe de tormenta
        { id = 60103, spec = 2 },                                      -- Latigazo de lava
        { id = 8042,  spec = { 1, 2 } },                               -- Choque de tierra (choques)
        { id = 51533, spec = 2 },                                      -- Espiritu feral
        { id = 30823, spec = 2 },                                      -- Ira chamanistica
        { id = 1535,  spec = 2 },                                      -- Nova de fuego
        { id = 61295, spec = 3 },                                      -- Mareas vivas
        { id = 16188, spec = 3 },                                      -- Presteza de la naturaleza
        { id = 16190, spec = 3 },                                      -- Totem Marea de mana
        { id = 55198, spec = 3 },                                      -- Fuerza de las mareas
        8177,                                                          -- Totem de grounding
        2894,                                                          -- Totem elemental de fuego
        32182,                                                         -- Heroismo
        2825,                                                          -- Ansia de sangre
        { id = 20608, item = 17030 },                                  -- Reencarnacion (cuenta los Ankh)
    },
}

---------------------------------------------------------------------------
-- Sanadores: por ahora solo las auras de los marcos de banda (las que antes
-- estaban fijas en UI\RaidFrames.lua). Su lista completa llega con su apartado.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Sacerdote (1 = Disciplina, 2 = Sagrado, 3 = Sombras)
---------------------------------------------------------------------------
D.PRIEST = {
    auras = {
        -- Todas las ramas
        { id = 588,   unit = "player", group = "buffs", warn = { missing = true } },                       -- Fuego interno (cargas)
        { id = 6788,  unit = "group", harm = true, group = "none", band = true },                           -- Alma debilitada (de cualquiera, marcos)
        { id = 17,    unit = "group", mine = true, group = "none", band = true },                           -- Palabra de poder: escudo (marcos)
        { id = 139,   unit = "group", mine = true, group = "none", band = true },                           -- Renovar (marcos)
        { id = 41635, unit = "group", mine = true, group = "under", color = { 1.00, 0.85, 0.35 }, spec = { 1, 2 }, band = true }, -- Rezo de alivio (quién lo tiene y cargas)
        -- Disciplina
        { id = 17,    key = "17t", unit = "target", mine = true, group = "under", color = { 0.95, 0.80, 0.30 }, spec = 1 }, -- Escudo en tu objetivo
        { id = 47930, unit = "target", mine = true, group = "under", color = { 0.95, 0.60, 0.20 }, spec = 1 },             -- Gracia (stacks)
        { id = 59889, unit = "player", group = "buffs", spec = 1 },                                         -- Tiempo prestado
        { id = 33151, unit = "player", group = "procs", spec = { 1, 2 }, warn = { proc = true } },         -- Oleada de luz
        -- Sagrado
        { id = 139,   key = "139t", unit = "target", mine = true, group = "under", color = { 0.45, 0.90, 0.35 }, spec = 2 }, -- Renovar en tu objetivo
        { id = 63737, unit = "player", group = "procs", spec = 2 },                                         -- Serendipia (stacks)
        { id = 34754, unit = "player", group = "procs", spec = 2 },                                         -- Concentración sagrada
        -- Sombras
        { id = 15258, unit = "player", group = "counter", spec = 3, max = 5, color = { 0.60, 0.35, 0.90 } },  -- Tejido de las sombras (0 a 5)
        { id = 589,   unit = "target", harm = true, mine = true, group = "under", color = { 0.70, 0.30, 0.85 }, spec = 3 },  -- Palabra de las sombras: dolor
        { id = 34914, unit = "target", harm = true, mine = true, group = "under", color = { 0.30, 0.45, 0.95 }, spec = 3 },  -- Toque vampírico
        { id = 2944,  unit = "target", harm = true, mine = true, group = "under", color = { 0.45, 0.75, 0.30 }, spec = 3 },  -- Plaga devoradora
        { id = 15473, unit = "player", group = "buffs", spec = 3, show = "missing", warn = { missing = true } }, -- Forma de las Sombras (se ve solo si falta)
        { id = 47585, unit = "player", group = "buffs", spec = 3 },                                         -- Dispersión
    },
    cooldowns = {
        { id = 33206, spec = 1 },   -- Supresión de dolor
        { id = 10060, spec = 1 },   -- Infusión de poder
        { id = 47540, spec = 1 },   -- Penitencia
        { id = 33076, spec = { 1, 2 } }, -- Rezo de alivio
        { id = 47788, spec = 2 },   -- Espíritu guardián
        { id = 34861, spec = 2 },   -- Círculo de sanación
        { id = 8092,  spec = 3 },   -- Explosión mental
        { id = 32379, spec = 3 },   -- Palabra de las sombras: muerte
        { id = 15487, spec = 3 },   -- Silencio
        { id = 64044, spec = 3 },   -- Horror psíquico
        { id = 47585, spec = 3 },   -- Dispersión
        34433,                      -- Maligno de las sombras
        64843,                      -- Himno divino
        64901,                      -- Himno de esperanza
        8122,                       -- Grito psíquico
        586,                        -- Desvanecerse
        6346,                       -- Custodia de miedo
    },
}
D.PALADIN = {
    auras = {
        { id = 53563, unit = "group", mine = true, group = "none", band = true },               -- Señal de la Luz
        { id = 53601, unit = "group", mine = true, group = "none", band = true },               -- Escudo sagrado
        { id = 25771, unit = "group", harm = true, group = "none", band = true },               -- Abstención (de cualquiera)
    },
}
D.DRUID = {
    auras = {
        { id = 774,   unit = "group", mine = true, group = "none", band = true },               -- Rejuvenecimiento
        { id = 8936,  unit = "group", mine = true, group = "none", band = true },               -- Recrecimiento
        { id = 33763, unit = "group", mine = true, group = "none", band = true },               -- Flor de vida
        { id = 48438, unit = "group", mine = true, group = "none", band = true },               -- Crecimiento salvaje
    },
}

-- Las demas clases van a sumar su apartado aca. Mientras tanto el motor
-- funciona igual: cada uno puede agregar sus auras desde HUD > Auras.
