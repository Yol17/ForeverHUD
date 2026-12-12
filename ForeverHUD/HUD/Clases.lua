-- ForeverHUD - HUD\Clases.lua
-- Apartado de cada clase para el rastreador de auras (HUD\Auras.lua):
-- que auras vigila por defecto, en que grupo van y que cooldowns muestra.
-- El motor es el mismo para todas las clases; sumar una clase es sumar su tabla aca.
--
-- Cada aura:
--   id      = hechizo (el nombre se lee del juego, sirve en cualquier idioma)
--   unit    = "player" (vos), "target", "focus", "pet" (tu mascota) o "group" (el primero del grupo que la tenga)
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
-- Otros tipos: type = "combo" (puntos de combo), type = "item" + item = ID (cuántos objetos tenés),
--             type = "cd" (un cooldown en un grupo, con cdShow = "ready" | "cd" | "always")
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
---------------------------------------------------------------------------
-- Paladín (1 = Sagrado, 2 = Protección, 3 = Reprensión)
---------------------------------------------------------------------------
D.PALADIN = {
    auras = {
        -- Todas las ramas
        { id = 53601, unit = "group", mine = true, group = "under", color = { 0.95, 0.85, 0.45 }, band = true },             -- Escudo sacro (en quién)
        { id = 25771, unit = "group", harm = true, group = "none", band = true },                                            -- Abstención (marcos, de cualquiera)
        { id = 25771, key = "25771p", unit = "player", harm = true, group = "buffs" },                                       -- Abstención en vos (no hay burbuja)
        { id = 20186, unit = "target", harm = true, group = "under", color = { 0.35, 0.55, 0.95 } },                         -- Juicio de sabiduría (de cualquiera)
        { id = 20185, unit = "target", harm = true, group = "under", color = { 0.95, 0.85, 0.40 } },                         -- Juicio de luz (de cualquiera)
        { id = 54428, unit = "player", group = "buffs" },                                                                    -- Súplica divina
        { id = 31884, unit = "player", group = "buffs" },                                                                    -- Ira vengativa
        -- Sagrado
        { id = 53563, unit = "group", mine = true, group = "under", color = { 1.00, 0.95, 0.55 }, spec = 1, band = true, warn = { missing = true } }, -- Señal de la Luz
        { id = 54149, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                                  -- Infusión de luz
        { id = 31842, unit = "player", group = "buffs", spec = 1 },                                                          -- Iluminación divina
        { id = 20216, unit = "player", group = "buffs", spec = 1 },                                                          -- Favor divino
        -- Protección
        { id = 20925, unit = "player", group = "buffs", spec = 2, warn = { missing = true } },                               -- Escudo sagrado (cargas)
        { id = 25780, unit = "player", group = "buffs", spec = 2, show = "missing", warn = { missing = true } },             -- Furia recta (se ve solo si falta)
        { id = 498,   unit = "player", group = "buffs", spec = 2 },                                                          -- Protección divina
        -- Reprensión
        { id = 59578, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                                  -- El arte de la guerra
    },
    cooldowns = {
        { id = 20473, spec = 1 },   -- Choque sagrado
        { id = 20216, spec = 1 },   -- Favor divino
        { id = 31842, spec = 1 },   -- Iluminación divina
        { id = 31935, spec = 2 },   -- Escudo del vengador
        { id = 53595, spec = 2 },   -- Martillo del honrado
        { id = 20925, spec = 2 },   -- Escudo sagrado
        { id = 62124, spec = 2 },   -- Mano de reconocimiento
        { id = 35395, spec = 3 },   -- Golpe de cruzado
        { id = 53385, spec = 3 },   -- Tormenta divina
        { id = 879,   spec = 3, glow = { id = 59578, unit = "player" } }, -- Exorcismo (brilla con El arte de la guerra)
        { id = 24275, spec = { 2, 3 } }, -- Martillo de cólera
        { id = 20066, spec = 3 },   -- Arrepentimiento
        20271,                      -- Juicio de luz (los juicios comparten tiempo)
        26573,                      -- Consagración
        853,                        -- Martillo de justicia
        642,                        -- Escudo divino
        633,                        -- Imposición de manos
        498,                        -- Protección divina
        31884,                      -- Ira vengativa
        54428,                      -- Súplica divina
        1022,                       -- Mano de protección
        1044,                       -- Mano de libertad
        6940,                       -- Mano de sacrificio
    },
}
---------------------------------------------------------------------------
-- Druida (1 = Equilibrio, 2 = Combate feral, 3 = Restauración)
---------------------------------------------------------------------------
D.DRUID = {
    auras = {
        -- Todas las ramas
        { id = 16870, unit = "player", group = "procs", warn = { proc = true } },                              -- Claridad (Presagio de claridad)
        { id = 29166, unit = "player", group = "buffs" },                                                      -- Estimular (de cualquiera)
        { id = 22812, unit = "player", group = "buffs" },                                                      -- Piel de corteza
        { id = 770,   unit = "target", harm = true, group = "under", color = { 0.85, 0.45, 0.95 }, spec = 1 },  -- Fuego feérico (de cualquiera)
        { id = 16857, unit = "target", harm = true, group = "under", color = { 0.85, 0.45, 0.95 }, spec = 2 },  -- Fuego feérico (feral)
        -- Marcos de banda (sanación)
        { id = 774,   unit = "group", mine = true, group = "none", band = true },                              -- Rejuvenecimiento
        { id = 8936,  unit = "group", mine = true, group = "none", band = true },                              -- Recrecimiento
        { id = 33763, unit = "group", mine = true, group = "none", band = true },                              -- Flor de vida (stacks)
        { id = 48438, unit = "group", mine = true, group = "none", band = true },                              -- Crecimiento salvaje
        -- Equilibrio
        { id = 8921,  unit = "target", harm = true, mine = true, group = "under", color = { 0.45, 0.65, 1.00 }, spec = 1 }, -- Fuego lunar
        { id = 5570,  unit = "target", harm = true, mine = true, group = "under", color = { 0.45, 0.85, 0.35 }, spec = 1 }, -- Enjambre de insectos
        { id = 48517, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                   -- Eclipse (solar)
        { id = 48518, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                   -- Eclipse (lunar)
        { id = 24858, unit = "player", group = "buffs", spec = 1, show = "missing", warn = { missing = true } }, -- Forma de lechúcico lunar (si falta)
        -- Combate feral
        { key = "combo", type = "combo", group = "counter", spec = 2, max = 5, color = { 1.00, 0.80, 0.20 } }, -- Puntos de combo (forma felina)
        { id = 52610, unit = "player", group = "under", color = { 1.00, 0.75, 0.15 }, spec = 2 },             -- Rugido salvaje
        { id = 1079,  unit = "target", harm = true, mine = true, group = "under", color = { 0.85, 0.15, 0.15 }, spec = 2 }, -- Destripar
        { id = 1822,  unit = "target", harm = true, mine = true, group = "under", color = { 0.90, 0.40, 0.20 }, spec = 2 }, -- Arañazo
        { id = 33876, unit = "target", harm = true, group = "under", color = { 0.75, 0.30, 0.30 }, spec = 2 },  -- Destrozar (felino) (de cualquiera)
        { id = 33878, unit = "target", harm = true, group = "under", color = { 0.75, 0.30, 0.30 }, spec = 2 },  -- Destrozar (oso) (de cualquiera)
        { id = 33745, unit = "target", harm = true, mine = true, group = "under", color = { 0.70, 0.20, 0.20 }, spec = 2 }, -- Lacerar (stacks)
        { id = 50213, unit = "player", group = "buffs", spec = 2 },                                            -- Furia del tigre
        { id = 50334, unit = "player", group = "buffs", spec = 2 },                                            -- Rabiar
        { id = 61336, unit = "player", group = "buffs", spec = 2 },                                            -- Instintos de supervivencia
        -- Restauración
        { id = 33763, key = "33763t", unit = "target", mine = true, group = "under", color = { 0.45, 0.90, 0.40 }, spec = 3 }, -- Flor de vida en tu objetivo
        { id = 774,   key = "774t", unit = "target", mine = true, group = "under", color = { 0.85, 0.45, 0.85 }, spec = 3 },   -- Rejuvenecimiento en tu objetivo
        { id = 8936,  key = "8936t", unit = "target", mine = true, group = "under", color = { 0.40, 0.80, 0.55 }, spec = 3 },  -- Recrecimiento en tu objetivo
        { id = 33891, unit = "player", group = "buffs", spec = 3, show = "missing" },                         -- Árbol de vida (se ve si falta)
    },
    cooldowns = {
        { id = 48505, spec = 1 },   -- Lluvia de estrellas
        { id = 50516, spec = 1 },   -- Tifón
        { id = 33831, spec = 1 },   -- Fuerza de la naturaleza
        { id = 50213, spec = 2 },   -- Furia del tigre
        { id = 50334, spec = 2 },   -- Rabiar
        { id = 61336, spec = 2 },   -- Instintos de supervivencia
        { id = 5229,  spec = 2 },   -- Enfurecer
        { id = 49376, spec = 2 },   -- Carga feral (felino)
        { id = 16979, spec = 2 },   -- Carga feral (oso)
        { id = 17116, spec = 3 },   -- Presteza de la naturaleza
        { id = 18562, spec = 3 },   -- Alivio presto
        { id = 48438, spec = 3 },   -- Crecimiento salvaje
        740,                        -- Tranquilidad
        20484,                      -- Renacer
        29166,                      -- Estimular
        22812,                      -- Piel de corteza
    },
}

---------------------------------------------------------------------------
-- Guerrero (1 = Armas, 2 = Furia, 3 = Protección)
---------------------------------------------------------------------------
D.WARRIOR = {
    auras = {
        -- Todas las ramas
        { id = 7386,  unit = "target", harm = true, group = "under", color = { 0.70, 0.55, 0.45 } },            -- Hender armadura (stacks, de cualquiera)
        { id = 6673,  unit = "player", group = "buffs" },                                                       -- Grito de batalla
        { id = 469,   unit = "player", group = "buffs" },                                                       -- Grito de orden
        { id = 18499, unit = "player", group = "buffs" },                                                       -- Ira rabiosa
        { id = 1719,  unit = "player", group = "buffs" },                                                       -- Imprudencia
        -- Armas
        { id = 772,   unit = "target", harm = true, mine = true, group = "under", color = { 0.85, 0.15, 0.15 }, spec = 1 }, -- Desgarrar
        { id = 12294, unit = "target", harm = true, group = "under", color = { 0.60, 0.20, 0.20 }, spec = 1 },  -- Golpe mortal (curación reducida)
        { id = 60503, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                    -- Gusto por la sangre
        { id = 52437, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                    -- Muerte súbita
        -- Furia
        { id = 46916, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                    -- Oleada de sangre (Embate instantáneo)
        { id = 12292, unit = "player", group = "buffs", spec = 2 },                                             -- Deseo de muerte
        -- Protección
        { id = 50227, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                    -- Espada y escudo
        { id = 6343,  unit = "target", harm = true, group = "under", color = { 0.40, 0.55, 0.85 }, spec = 3, warn = { missing = true } }, -- Atronador (de cualquiera)
        { id = 1160,  unit = "target", harm = true, group = "under", color = { 0.55, 0.40, 0.70 }, spec = 3, warn = { missing = true } }, -- Grito desmoralizador (de cualquiera)
        { id = 2565,  unit = "player", group = "buffs", spec = 3 },                                             -- Bloquear con escudo
        { id = 871,   unit = "player", group = "buffs", spec = 3 },                                             -- Muro de escudo
        { id = 12975, unit = "player", group = "buffs", spec = 3 },                                             -- Último recurso
    },
    cooldowns = {
        { id = 12294, spec = 1 },   -- Golpe mortal
        { id = 7384,  spec = 1, glow = { id = 60503, unit = "player" } }, -- Abrumar (brilla con Gusto por la sangre)
        { id = 46924, spec = 1 },   -- Filotormenta
        { id = 12328, spec = 1 },   -- Golpes arrolladores
        { id = 23881, spec = 2 },   -- Sed de sangre
        { id = 1680,  spec = 2 },   -- Torbellino
        { id = 12292, spec = 2 },   -- Deseo de muerte
        { id = 23922, spec = 3, glow = { id = 50227, unit = "player" } }, -- Embate con escudo (brilla con Espada y escudo)
        { id = 6572,  spec = 3 },   -- Revancha
        { id = 46968, spec = 3 },   -- Onda de choque
        { id = 12975, spec = 3 },   -- Último recurso
        { id = 2565,  spec = 3 },   -- Bloquear con escudo
        { id = 355,   spec = 3 },   -- Provocar
        { id = 676,   spec = 3 },   -- Desarmar
        { id = 3411,  spec = 3 },   -- Intervenir
        { id = 72,    spec = 3 },   -- Golpe de escudo
        871,                        -- Muro de escudo
        100,                        -- Carga
        20252,                      -- Interceptar
        6552,                       -- Zurrar
        18499,                      -- Ira rabiosa
        20230,                      -- Represalia
        1719,                       -- Imprudencia
        23920,                      -- Reflejo de hechizos
        5246,                       -- Grito intimidador
        57755,                      -- Lanzamiento heroico
        55694,                      -- Regeneración enfurecida
    },
}

---------------------------------------------------------------------------
-- Caballero de la Muerte (1 = Sangre, 2 = Escarcha, 3 = Profano)
-- (las runas ya las muestra el juego)
---------------------------------------------------------------------------
D.DEATHKNIGHT = {
    auras = {
        -- Todas las ramas
        { id = 55095, unit = "target", harm = true, mine = true, group = "under", color = { 0.35, 0.65, 1.00 }, warn = { missing = true } }, -- Fiebre de Escarcha
        { id = 55078, unit = "target", harm = true, mine = true, group = "under", color = { 0.45, 0.85, 0.30 }, warn = { missing = true } }, -- Peste de sangre
        { id = 57330, unit = "player", group = "buffs" },                                                      -- Cuerno del invierno
        { id = 48707, unit = "player", group = "buffs" },                                                      -- Caparazón antimagia
        { id = 48792, unit = "player", group = "buffs" },                                                      -- Entereza ligada al hielo
        -- Sangre
        { id = 55233, unit = "player", group = "buffs", spec = 1 },                                            -- Sangre vampírica
        -- Escarcha
        { id = 51124, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                   -- Máquina de matar
        { id = 59052, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                   -- Niebla helada (Escarcha)
        { id = 51271, unit = "player", group = "buffs", spec = 2 },                                            -- Armadura inquebrantable
        -- Profano
        { id = 51735, unit = "target", harm = true, mine = true, group = "under", color = { 0.55, 0.30, 0.75 }, spec = 3 }, -- Plaga de ébano
        { id = 49222, unit = "player", group = "buffs", spec = 3 },                                            -- Escudo de hueso (cargas)
        { id = 66803, unit = "player", group = "buffs", spec = 3 },                                            -- Desolación
    },
    cooldowns = {
        { id = 49028, spec = 1 },   -- Arma rúnica danzante
        { id = 55233, spec = 1 },   -- Sangre vampírica
        { id = 49016, spec = 1 },   -- Histeria
        { id = 49143, spec = 2, glow = { id = 51124, unit = "player" } }, -- Golpe de Escarcha (brilla con Máquina de matar)
        { id = 49184, spec = 2, glow = { id = 59052, unit = "player" } }, -- Explosión aullante (brilla con Niebla helada)
        { id = 51271, spec = 2 },   -- Armadura inquebrantable
        { id = 49796, spec = 2 },   -- Escalofrío mortal
        { id = 49203, spec = 2 },   -- Frío famélico
        { id = 49206, spec = 3 },   -- Invocar gárgola
        { id = 49222, spec = 3 },   -- Escudo de hueso
        { id = 51052, spec = 3 },   -- Zona antimagia
        47528,                      -- Helada mental
        47476,                      -- Estrangular
        49576,                      -- Atracción mortal
        56222,                      -- Orden oscura (provocar)
        57330,                      -- Cuerno del invierno
        48707,                      -- Caparazón antimagia
        48792,                      -- Entereza ligada al hielo
        43265,                      -- Muerte y descomposición
        47568,                      -- Potenciar arma de runas
        42650,                      -- Ejército de muertos
        48743,                      -- Pacto de la Muerte
        61999,                      -- Resucitar a un aliado
    },
}

---------------------------------------------------------------------------
-- Cazador (1 = Bestias, 2 = Puntería, 3 = Supervivencia)
---------------------------------------------------------------------------
D.HUNTER = {
    pet = true,    -- aviso de sin mascota en combate, mascota muerta o descontenta
    auras = {
        -- Todas las ramas
        { id = 1130,  unit = "target", harm = true, group = "under", color = { 0.95, 0.35, 0.25 }, warn = { missing = true } }, -- Marca del cazador (de cualquiera)
        { id = 1978,  unit = "target", harm = true, mine = true, group = "under", color = { 0.40, 0.80, 0.30 } },  -- Picadura de serpiente
        { id = 136,   unit = "pet", mine = true, group = "buffs" },                                                 -- Aliviar mascota
        { id = 34074, unit = "player", group = "buffs" },                                                           -- Aspecto de la víbora (para que lo veas)
        { id = 34477, unit = "player", group = "buffs" },                                                           -- Redirección
        { id = 3045,  unit = "player", group = "buffs" },                                                           -- Fuego rápido
        -- Bestias
        { id = 19574, unit = "pet", group = "buffs", spec = 1 },                                                    -- Cólera de las bestias (en la mascota)
        { id = 34471, unit = "player", group = "buffs", spec = 1 },                                                 -- La bestia interior
        { id = 34027, unit = "player", group = "buffs", spec = 1 },                                                 -- Orden de matar (cargas)
        -- Puntería
        { id = 53220, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                        -- Disparo firme mejorado
        -- Supervivencia
        { id = 56453, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                        -- Cerrar y cargar
        { id = 53301, unit = "target", harm = true, mine = true, group = "under", color = { 0.95, 0.55, 0.15 }, spec = 3 }, -- Disparo explosivo
        { id = 3674,  unit = "target", harm = true, mine = true, group = "under", color = { 0.45, 0.30, 0.60 }, spec = 3 }, -- Flecha negra
    },
    cooldowns = {
        { id = 19574, spec = 1 },   -- Cólera de las bestias
        { id = 19577, spec = 1 },   -- Intimidación
        { id = 34026, spec = 1 },   -- Orden de matar
        { id = 53209, spec = 2 },   -- Disparo de quimera
        { id = 19434, spec = 2 },   -- Disparo apuntado
        { id = 34490, spec = 2 },   -- Disparo silenciador
        { id = 23989, spec = 2 },   -- Preparación
        { id = 53301, spec = 3, glow = { id = 56453, unit = "player" } }, -- Disparo explosivo (brilla con Cerrar y cargar)
        { id = 3674,  spec = 3 },   -- Flecha negra
        { id = 19386, spec = 3 },   -- Picadura de dracontino
        3044,                       -- Disparo Arcano
        53351,                      -- Disparo mortal
        3045,                       -- Fuego rápido
        34477,                      -- Redirección
        781,                        -- Separación
        5384,                       -- Fingir muerte
        19263,                      -- Disuasión
        19503,                      -- Disparo de dispersión
        1499,                       -- Trampa congelante
        13809,                      -- Trampa de escarcha
        13795,                      -- Trampa de inmolación
        13813,                      -- Trampa explosiva
    },
}

---------------------------------------------------------------------------
-- Mago (1 = Arcano, 2 = Fuego, 3 = Escarcha)
---------------------------------------------------------------------------
D.MAGE = {
    purge = true,  -- buffs de magia del enemigo (para Robar hechizo)
    auras = {
        -- Todas las ramas
        { id = 41425, unit = "player", harm = true, group = "buffs" },                                          -- Hipotermia (no hay Bloque de hielo)
        { id = 1463,  unit = "player", group = "buffs" },                                                       -- Escudo de maná
        -- Arcano
        { id = 36032, unit = "player", harm = true, group = "counter", spec = 1, max = 4, color = { 0.80, 0.45, 1.00 } }, -- Explosión arcana (0 a 4)
        { id = 44401, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                    -- Andanada de proyectiles
        { id = 12536, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                    -- Claridad (Concentración arcana)
        { id = 12042, unit = "player", group = "buffs", spec = 1 },                                             -- Poder arcano
        { id = 12043, unit = "player", group = "buffs", spec = 1 },                                             -- Presencia de ánimo
        -- Fuego
        { id = 48108, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                    -- Racha caliente
        { id = 54741, unit = "player", group = "procs", spec = 2 },                                             -- Iniciador de incendios
        { id = 44457, unit = "target", harm = true, mine = true, group = "under", color = { 1.00, 0.45, 0.10 }, spec = 2 }, -- Bomba viviente
        { id = 22959, unit = "target", harm = true, group = "under", color = { 0.95, 0.60, 0.20 }, spec = 2 },  -- Abrasar mejorado (de cualquiera)
        { id = 11129, unit = "player", group = "buffs", spec = 2 },                                             -- Combustión
        -- Escarcha
        { id = 57761, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                    -- Cerebro congelado
        { id = 44544, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                    -- Dedos de escarcha (cargas)
        { id = 12472, unit = "player", group = "buffs", spec = 3 },                                             -- Venas heladas
        { id = 11426, unit = "player", group = "buffs", spec = 3 },                                             -- Barrera de hielo
    },
    cooldowns = {
        { id = 12042, spec = 1 },   -- Poder arcano
        { id = 12043, spec = 1 },   -- Presencia de ánimo
        { id = 11129, spec = 2 },   -- Combustión
        { id = 31661, spec = 2 },   -- Aliento de dragón
        { id = 11113, spec = 2 },   -- Onda explosiva
        { id = 12472, spec = 3 },   -- Venas heladas
        { id = 31687, spec = 3 },   -- Invocar elemental de agua
        { id = 44572, spec = 3, glow = { id = 44544, unit = "player" } }, -- Ultracongelación (brilla con Dedos de escarcha)
        { id = 11426, spec = 3 },   -- Barrera de hielo
        { id = 11958, spec = 3 },   -- Preparación en frío
        2139,                       -- Contrahechizo
        45438,                      -- Bloque de hielo
        1953,                       -- Traslación
        12051,                      -- Evocación
        55342,                      -- Imagen reflejada
        66,                         -- Invisibilidad
        122,                        -- Nova de escarcha
        120,                        -- Cono de frío
    },
}

---------------------------------------------------------------------------
-- Brujo (1 = Aflicción, 2 = Demonología, 3 = Destrucción)
---------------------------------------------------------------------------
D.WARLOCK = {
    pet = true,    -- aviso de sin demonio en combate
    auras = {
        -- Todas las ramas
        { key = "shards", type = "item", item = 6265, group = "buffs" },                                        -- Fragmentos de alma (cuántos tenés)
        { id = 172,   unit = "target", harm = true, mine = true, group = "under", color = { 0.75, 0.30, 0.85 } }, -- Corrupción
        { id = 1490,  unit = "target", harm = true, group = "under", color = { 0.45, 0.45, 0.95 } },            -- Maldición de los elementos (de cualquiera)
        { id = 348,   unit = "target", harm = true, mine = true, group = "under", color = { 1.00, 0.45, 0.10 }, spec = { 2, 3 } }, -- Inmolar
        -- Aflicción
        { id = 980,   unit = "target", harm = true, mine = true, group = "under", color = { 0.55, 0.85, 0.30 }, spec = 1 }, -- Maldición de agonía
        { id = 30108, unit = "target", harm = true, mine = true, group = "under", color = { 0.40, 0.30, 0.80 }, spec = 1 }, -- Aflicción inestable
        { id = 48181, unit = "target", harm = true, mine = true, group = "under", color = { 0.30, 0.75, 0.65 }, spec = 1 }, -- Embrujo
        { id = 17941, unit = "player", group = "procs", spec = 1, warn = { proc = true } },                    -- Trance de las Sombras (Anochecer)
        { id = 64371, unit = "player", group = "procs", spec = 1 },                                             -- Erradicación
        -- Demonología
        { id = 603,   unit = "target", harm = true, mine = true, group = "under", color = { 0.50, 0.20, 0.20 }, spec = 2 }, -- Maldición de perdición
        { id = 63167, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                    -- Diezmar
        { id = 71165, unit = "player", group = "procs", spec = 2, warn = { proc = true } },                    -- Núcleo fundido (stacks)
        { id = 47241, unit = "player", group = "buffs", spec = 2 },                                             -- Metamorfosis
        -- Destrucción
        { id = 34936, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                    -- Contragolpe
        { id = 47283, unit = "player", group = "procs", spec = 3, warn = { proc = true } },                    -- Imp potenciado
        { id = 54277, unit = "player", group = "procs", spec = 3 },                                             -- Contracorriente (stacks)
    },
    cooldowns = {
        { id = 48181, spec = 1 },   -- Embrujo
        { id = 47241, spec = 2 },   -- Metamorfosis
        { id = 47193, spec = 2 },   -- Potenciación demoníaca
        { id = 54785, spec = 2 },   -- Carga demoníaca
        { id = 17962, spec = 3 },   -- Conflagrar
        { id = 30283, spec = 3 },   -- Furia de las Sombras
        { id = 17877, spec = 3 },   -- Quemadura de las Sombras
        { id = 50796, spec = 3 },   -- Descarga de caos
        6789,                       -- Espiral de la muerte
        5484,                       -- Aullido de terror
        48020,                      -- Círculo demoníaco: teletransporte
        29858,                      -- Quebrar alma
        6229,                       -- Resguardo contra las Sombras
        1122,                       -- Inferno
        18540,                      -- Ritual de perdición
    },
}

-- Con el Brujo quedan las 10 clases. Cada uno puede cambiar o agregar
-- auras desde Mi personaje > Auras: qué vigilar.
