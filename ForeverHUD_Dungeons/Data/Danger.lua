-- ForeverHUD_Dungeons - Data\Danger.lua
-- Casteos peligrosos de cada instancia (cierre del paso 7.3): al entrar a la
-- instancia, sus nombres (leídos del juego por ID, en el idioma del cliente)
-- se suman a la lista de la barra de casteo, así se ven en rojo y avisan.
-- Origen de los IDs: scripts de los jefes y IA de los NPC de AzerothCore.
-- Del trash se toman todos sus hechizos: los instantáneos nunca aparecen en
-- la barra de casteo, así que no molestan.

local D = ForeverHUDDungeons
D.danger = D.danger or {}

D.danger.ahnkahet = {
    56891, -- Jedoga: Descarga de relámpagos
    57941, -- Volazj: Tortura mental
    57942, -- Volazj: Salva de Descargas de las Sombras
    56640, -- Hilandero de telas Ahn'kahar
    59106, -- Hilandero de telas Ahn'kahar
    56632, -- Hilandero de telas Ahn'kahar
    12739, -- Taumaturgo oscuro Crepuscular
    61562, -- Taumaturgo oscuro Crepuscular
    56898, -- Taumaturgo oscuro Crepuscular
    61563, -- Taumaturgo oscuro Crepuscular
    13338, -- Taumaturgo oscuro Crepuscular
    56711, -- Taumaturgo oscuro Crepuscular
    56713, -- Taumaturgo oscuro Crepuscular
}
D.danger.azjolnerub = {
    52534, -- Taumaturgo de las Sombras Anub'ar
    52535, -- Taumaturgo de las Sombras Anub'ar
}
D.danger.cullingofstratholme = {
    57725, -- Salramm: Descarga de las Sombras
    52722, -- Mal'Ganis: Explosión mental
}
D.danger.draktharon = {
    49198, -- Novos: Explosión arcana
    49528, -- Tharon'ja: Salva de sombras
    50378, -- Reanimador de la Plaga
    50379, -- Reanimador de la Plaga
    49805, -- Reanimador de la Plaga
    49696, -- Alzado Drakkari maga de almas
    59013, -- Alzado Drakkari maga de almas
    35011, -- Alzado Drakkari maga de almas
    55847, -- Alzado Drakkari maga de almas
    59014, -- Alzado Drakkari maga de almas
    49701, -- Alzado Drakkari maga de almas
    59015, -- Alzado Drakkari maga de almas
}
D.danger.forgeofsouls = {
    69068, -- Animador guardaalmas
    69128, -- Animador guardaalmas
    69131, -- Animador guardaalmas
    68834, -- Animador guardaalmas
    68797, -- Animador guardaalmas
}
D.danger.gundrak = {
    55098, -- Moorabi: Transformación
    55106, -- Moorabi: Grito entumecedor
    55659, -- Tejedor de fuego Drakkari
    55613, -- Tejedor de fuego Drakkari
    61362, -- Tejedor de fuego Drakkari
}
D.danger.hallsoflightning = {
    52778, -- Táctico forjado por la tormenta
    59166, -- Táctico forjado por la tormenta
    59085, -- Táctico forjado por la tormenta
}
D.danger.hallsofstone = {
    50830, -- Sjonnir: Cadena de relámpagos
    15801, -- Teúrgo Runa Oscura
    35010, -- Teúrgo Runa Oscura
    51484, -- Teúrgo Runa Oscura
    53167, -- Teúrgo Runa Oscura
    59152, -- Teúrgo Runa Oscura
    51496, -- Moldeador Runa Oscura
    59034, -- Moldeador Runa Oscura
    50563, -- Moldeador Runa Oscura
}
D.danger.icecrowncitadel = {
    71420, -- Susurramuerte: Descarga de escarcha
    71254, -- Adeptos: Descarga de las Sombras
    70408, -- Archimago Caído Oscuro
    70407, -- Archimago Caído Oscuro
    70409, -- Archimago Caído Oscuro
    70410, -- Archimago Caído Oscuro
    70299, -- Archimago Caído Oscuro
}
D.danger.naxxramas = {
    28478, -- Kel'Thuzad: Descarga de escarcha
    28293, -- Monstruosidad viviente
    54334, -- Monstruosidad viviente
    28294, -- Monstruosidad viviente
    29325, -- Gárgola piel de piedra
    54714, -- Gárgola piel de piedra
    28995, -- Gárgola piel de piedra
    54722, -- Gárgola piel de piedra
}
D.danger.nexus = {
    47773, -- Telestra: Bomba de fuego
    47772, -- Telestra: Nova de hielo
    15530, -- Magus azur
    56775, -- Magus azur
    37132, -- Magus azur
    56776, -- Magus azur
    50182, -- Ascendiente cazamagos
    56827, -- Ascendiente cazamagos
    35191, -- Ascendiente cazamagos
    47789, -- Ascendiente cazamagos
    13323, -- Ascendiente cazamagos
    12737, -- Ascendiente cazamagos
    56837, -- Ascendiente cazamagos
    15244, -- Ascendiente cazamagos
    38384, -- Ascendiente cazamagos
    55040, -- Ascendiente cazamagos
    12466, -- Ascendiente cazamagos
    17290, -- Ascendiente cazamagos
    36808, -- Ascendiente cazamagos
    39376, -- Ascendiente cazamagos
    47784, -- Ascendiente cazamagos
}
D.danger.oculus = {
    50717, -- Conjurador señor del anillo
    59276, -- Conjurador señor del anillo
    51518, -- Conjurador señor del anillo
}
D.danger.rubysanctum = {
    75412, -- Invocador Escamacalcinada
    75419, -- Invocador Escamacalcinada
    75413, -- Invocador Escamacalcinada
}
D.danger.trialofthechampion = {
    66537, -- Paletress: Renovar
    66536, -- Paletress: Castigo
    66538, -- Paletress: Fuego sagrado
}
D.danger.trialofthecrusader = {
    66532, -- Jaraxxus: Bola de fuego vil
}
D.danger.ulduar = {
    61879, -- Brundir: Cadena de relámpagos
    62661, -- Vezax: Llamas abrasadoras
    64663, -- Mago de escarcha Crepuscular
    63758, -- Mago de escarcha Crepuscular
    63912, -- Mago de escarcha Crepuscular
    63913, -- Mago de escarcha Crepuscular
    64918, -- Reparador de hierro
    64971, -- Reparador de hierro
    64903, -- Reparador de hierro
    64970, -- Reparador de hierro
    64897, -- Reparador de hierro
    64968, -- Reparador de hierro
}
D.danger.utgardekeep = {
    43649, -- Dalronn: Descarga de las Sombras
    43667, -- Keleseth: Descarga de las Sombras
    42740, -- Taumaturgo de runas Desollador de Dragones
    59616, -- Taumaturgo de runas Desollador de Dragones
    54965, -- Taumaturgo de runas Desollador de Dragones
    59617, -- Taumaturgo de runas Desollador de Dragones
}
D.danger.violethold = {
    54481, -- Erekem: Sanación en cadena
    53044, -- Erekem: Descarga de relámpagos
}
