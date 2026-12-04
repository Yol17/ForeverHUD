-- ForeverHUD_Dungeons - Data\Tips.lua
-- Tips de cada jefe para el panel (paso 7.3), en el mismo orden que los jefes
-- de Data\Dungeons.lua y Data\Raids.lua.
--   t: qué hace   i: qué interrumpir   a: de qué alejarse   r: qué hace cada rol
-- Los nombres de las habilidades son descriptivos: pueden no coincidir letra
-- por letra con los del cliente.

local D = ForeverHUDDungeons
D.tips = D.tips or {}

---------------------------------------------------------------------------
-- Mazmorras
---------------------------------------------------------------------------
D.tips.utgardekeep = {
    { t = "Encierra a un jugador en una tumba de escarcha y levanta esqueletos (en heroico, varias veces).",
      r = "DPS: romper la tumba enseguida. Tanque: juntar los esqueletos; reviven si no se los mata a todos juntos." },
    { t = "Dos jefes a la vez: Skarvald carga y pega fuerte; Dalronn castea y, en heroico, invoca esqueletos.",
      i = "Descarga de las Sombras de Dalronn.",
      r = "Matar primero a Dalronn. Al morir uno, el otro vuelve como fantasma: hay que matar a los dos." },
    { t = "Dos fases: humano y, al morir, renace como no-muerto.",
      a = "Golpe Temible y Tajo en cono: el tanque lo pone de espaldas al grupo. Hacha Sombría: alejarse de donde cae.",
      r = "Tanque: defensivo en Grito estremecedor. Sanador: mucha sanación en área en la fase 2." },
}

D.tips.nexus = {
    { t = "Se divide en tres copias (fuego, escarcha y arcano) al 50% (y al 15% en heroico).",
      i = "Bola de fuego y Descarga de escarcha cuando no está dividida.",
      r = "En la división, matar las copias juntas. Polimorfa: limpiarla." },
    { t = "Abre fallas que escupen chispas; al abrirlas se pone un escudo.",
      r = "Matar las fallas rápido cuando está con escudo; si no, aparecen más." },
    { t = "Hace crecer pinchos de cristal del suelo y refleja hechizos un rato.",
      a = "Pinchos que avanzan en línea: salirse de su camino.",
      r = "Lanzadores: no castear durante el reflejo. En heroico invoca adds de cristal: el tanque los junta." },
    { t = "Dragón que congela: hay que moverse para que no se acumule Frío intenso.",
      a = "Aliento de escarcha: el tanque la pone de costado.",
      r = "Todos: saltar o moverse seguido para quitarse el Frío intenso. Al 25% se enfurece." },
    { t = "Comandante (solo heroico), según tu facción. Guerrero con Torbellino y Carga.",
      a = "Torbellino: alejarse mientras gira.",
      r = "Tanque: aguantar el Grito y la Carga; el resto lejos en el Torbellino." },
}

D.tips.azjolnerub = {
    { t = "Lo despiertan sus tres vigías (Gashra, Narjil y Silthik) si se pelea mucho tiempo cerca.",
      a = "Enjambre de mosquitos y Maldición de la fatiga: el sanador limpia lo que pueda.",
      r = "Matar a los vigías de a uno. Al 10% se enfurece: guardar defensivos." },
    { t = "Araña gigante; sube por la sala mientras se pelea con su escolta. Ácido en nube.",
      a = "Nube de ácido: salir de ella.",
      r = "Tanque: llevarlo a la entrada de los túneles. En heroico hay que ganarle a las oleadas." },
    { t = "Se entierra al 75%, 50% y 25% y salen adds (asesinos, guardianes, conjuradores).",
      a = "Púas que salen del suelo en línea: salirse de su camino.",
      r = "Cuando se entierra: matar primero a los conjuradores y a los asesinos que atacan a los lanzadores." },
}

D.tips.ahnkahet = {
    { t = "Invoca crías de Ahn'kahar y un guardián que le da un escudo (inmune) mientras vive.",
      r = "Matar al guardián cuando aparece (al 50%). Las crías: con área." },
    { t = "Esferas de fuego flotantes que persiguen; se desvanece y muerde a un jugador.",
      a = "Esferas de llamas: alejarse, persiguen y explotan.",
      r = "Para activarlo hay que romper las dos esferas del pedestal. Sanador: curar fuerte al mordido (Abrazo del vampiro)." },
    { t = "Solo en heroico. Hongos alrededor: los rojos agrandan; los morados venenosos.",
      a = "No pararse sobre los hongos venenosos.",
      r = "Matar hongos rojos para sacarse el veneno Mini (reduce el tamaño y el daño)." },
    { t = "Elige a un voluntario del culto para sacrificar en el altar: si llega, se cura y mejora.",
      i = "Descarga de relámpagos.",
      r = "DPS: matar al voluntario antes de que llegue al altar." },
    { t = "Locura (Insania): cada jugador queda en su fase y ve a los demás como enemigos.",
      i = "Rayo mental.",
      r = "En la Insania matar las copias de tu grupo lo más rápido posible." },
}

D.tips.draktharon = {
    { t = "Acumula Infección y sale un trol muerto cada tanto; el daño crece con el tiempo.",
      r = "Matar rápido: es una carrera contra el aumento de daño. Tanque: defensivos al final." },
    { t = "Fase 1: se protege con cristales mientras salen adds. Fase 2: se pelea normal.",
      i = "Descarga arcana en la fase 2.",
      r = "Fase 1: matar a los no-muertos que suben y romper los 4 cristales; el tanque toma los adds." },
    { t = "Raptor que hace Bramido (miedo) y Pisotón.",
      a = "Golpe en cono: el tanque lo pone de costado.",
      r = "Matar primero a los raptores que lo acompañan." },
    { t = "Al 50% convierte al grupo en esqueletos con habilidades nuevas.",
      i = "Rayo de las Sombras (fase normal).",
      r = "Como esqueleto, usar las teclas de la barra nueva: 1 golpea, 2 tauntea (tanque), 4 cura." },
}

D.tips.violethold = {
    { t = "Chamán con dos guardias: se cura y cura a sus guardias.",
      i = "Ola de sanación y Cadena de sanación.",
      r = "Matar a los guardias o cortarle las curas." },
    { t = "Elemental de agua de baba con Mirada ácida y Corrosión.",
      r = "Sanador: curar el ácido. Pelea sencilla." },
    { t = "Se divide en glóbulos de agua que vuelven a él.",
      a = "Burbuja: al estallar, matar los glóbulos antes de que lleguen.",
      r = "DPS: área sobre los glóbulos cuando se separa." },
    { t = "Invoca esferas etéreas que persiguen y lo agrandan si lo alcanzan.",
      a = "Alejarse de las esferas.",
      r = "Tanque: moverlo lejos de las esferas." },
    { t = "Elemental de lava con Cascada de magma y Ola de fuego.",
      a = "Fuego del suelo.",
      r = "Pelea sencilla: no quedarse parado en el fuego." },
    { t = "Invoca vacíos; con el debuff de Sombra se ven y se pueden matar.",
      a = "Rayo del vacío.",
      r = "Matar los vacíos (solo los ve quien tiene el debuff)." },
    { t = "Jefa final de la oleada 18. Nube arcana y Silencio.",
      a = "Nube arcana en el suelo.",
      r = "Lanzadores: cuidado con el silencio; dispersarse un poco." },
}

D.tips.gundrak = {
    { t = "Serpiente que invoca serpientes; en heroico atrapan (Constricción).",
      a = "Nube venenosa en el suelo.",
      r = "Matar las serpientes que atrapan a los lanzadores." },
    { t = "El Coloso se transforma en elemental al 50%: se pelea a los dos.",
      a = "Charcos de mojo.",
      r = "Matar el elemental; el Coloso vuelve y se termina." },
    { t = "Se transforma en mamut: pega mucho más.",
      i = "Transformación (¡interrumpir siempre!) y Grito de entumecimiento.",
      r = "El que tenga interrupción tiene que cortar cada Transformación." },
    { t = "Solo en heroico. Se activa tocando la puerta de su sala; deja Residuo de Eck.",
      r = "Pelea corta y fuerte: el tanque usa defensivos." },
    { t = "Cambia de troll a rinoceronte; empala y hace remolinos.",
      a = "Torbellino y Pisotón: alejarse los que no son tanque.",
      r = "Sanador: curar al empalado." },
}

D.tips.hallsofstone = {
    { t = "Gólem de piedra: salta, pisotea y rompe cristales.",
      a = "Separarse: Fragmentar hace más daño cuanto más cerca estén.",
      r = "Dispersarse antes del Fragmentar." },
    { t = "Doncella que llora: Tormenta de pena en el suelo y Pilar de dolor (miedo).",
      a = "Tormenta de pena: salir.",
      r = "Sanador: muchos sanados en el Grito de pena." },
    { t = "Escolta: proteger a Brann mientras activa la consola. Salen adds de los rostros.",
      a = "Rayos de los rostros del Tribunal.",
      r = "Matar adds rápido y no dejar que lleguen a Brann." },
    { t = "Herrero de hierro: invoca adds de hierro y babas.",
      i = "Descarga de Relámpagos.",
      r = "Matar los adds; sanadores: curar Cadena de relámpagos." },
}

D.tips.hallsoflightning = {
    { t = "Cambia de postura (Batalla, Defensiva, Rabiosa). Patrulla con escoltas.",
      r = "Pelear cuando tiene Carga Estática (le pega más pero se lo baja rápido). Matar las escoltas." },
    { t = "Funde gólems que, al morir, quedan como escombros.",
      a = "Cuando hace Machacar, salirse de los escombros (explotan).",
      r = "Matar los gólems lejos y alejarse de sus restos." },
    { t = "Se divide en chispas que vuelven a él.",
      a = "Sobrecarga estática: el afectado se aleja del grupo.",
      r = "Juntar a los lanzadores cerca del jefe para que vuelva rápido." },
    { t = "Daño en área que crece cuanto más lejos estés (Pulso de Relámpagos).",
      a = "Nova de relámpago: alejarse de él justo antes.",
      r = "Todos cerca del jefe salvo en la Nova; sanadores: mucha área." },
}

D.tips.oculus = {
    { t = "Bombas de magia que se acercan; tira a todos hacia afuera.",
      a = "Bombas de magia: no tocarlas.",
      r = "Después de él, subirse a los dracos (verde cura, ámbar frena, rubí ataca)." },
    { t = "Jefe en la plataforma: matar los 10 Ensamblajes para bajarle el escudo.",
      a = "Rayo de Varos: salirse de la línea.",
      r = "Romper los Ensamblajes desde los dracos." },
    { t = "Se teletransporta entre plataformas con adds y al final hace Explosión de bomba de tiempo.",
      a = "Explosión arcana: alejarse justo antes.",
      r = "Juntarlo con los adds en la última plataforma." },
    { t = "Se pelea desde los dracos.",
      a = "En el escudo de Fervor: dejar de atacar.",
      r = "Dracos verdes curan, ámbar paran el tiempo, rubí hacen daño." },
}

D.tips.utgardepinnacle = {
    { t = "Ritual: sacrifica a un jugador en el altar con tres acompañantes.",
      r = "DPS: cuando empieza el ritual, matar rápido a los tres acompañantes que rodean al sacrificado." },
    { t = "Antes del jefe hay 4 bestias (de a 2 en normal, 4 en heroico).",
      a = "Golpe con impulso: el tanque lo pone de espaldas.",
      r = "Matar las bestias de a una; Gortok sale al final." },
    { t = "Primero el pasillo en el dragón (Grauf): disparar los arpones.",
      a = "Aliento de Grauf: salirse del pasillo donde sopla.",
      r = "Tomar los arpones del suelo y dispararlos al dragón. Skadi cae a pie." },
    { t = "Bendice a los espíritus de sus reyes: cada uno cambia la pelea.",
      a = "Bola de fuego de los barcos y espíritus.",
      r = "Juntar el grupo; el sanador cuida la Maldición." },
}

D.tips.cullingofstratholme = {
    { t = "Oleada 5. Abominación con Cadenas y Explosión.",
      r = "Pelea sencilla; el tanque lo toma al salir de la oleada." },
    { t = "Oleada 10. Invoca necrófagos y explota a un jugador.",
      i = "Descarga de las Sombras.",
      r = "Matar los necrófagos con área." },
    { t = "Dragón infinito: detiene el tiempo y maldice.",
      a = "Distorsión temporal.",
      r = "Sanador: limpiar la maldición." },
    { t = "Solo heroico y contrarreloj: hay 25 minutos para matarlo.",
      r = "No perder tiempo en el trash; ir directo." },
    { t = "Final. No muere: huye al 1%.",
      i = "Explosión mental.",
      r = "Pelea larga; sanador cuida el sueño." },
}

D.tips.trialofthechampion = {
    { t = "Justa a caballo: usar las teclas del vehículo (1 ataca, 2 escudo, 3 carga).",
      r = "Mantener 3 cargas de escudo y bajarles el escudo a los rivales con Carga." },
    { t = "Eadric (paladín) o Paletress (sacerdotisa), según el día.",
      i = "Paletress: Renovación y Sanar.",
      a = "Eadric: Esplendor (darse vuelta para no quedar cegado).",
      r = "Paletress: matar su Recuerdo invocado. Eadric: girar en el Esplendor." },
    { t = "Tres fases: vivo, esqueleto y fantasma.",
      a = "Muerte y descomposición en el suelo.",
      r = "Fase 1: matar a su necrófago. Fase 3: dispersarse." },
}

D.tips.forgeofsouls = {
    { t = "Fragmentos de alma que se le acercan y lo curan; Torbellino de almas al final.",
      a = "Corrupción del alma: el afectado se aleja.",
      r = "Matar los fragmentos; en la fase final, juntarse al lado del jefe." },
    { t = "Cara triste, enojada o de hambre: cambia lo que hace.",
      a = "Rayo de las almas: cuando gira, moverse detrás.",
      r = "Cuando pone la cara de Reflejo (rojo), dejar de atacarlo." },
}

D.tips.pitofsaron = {
    { t = "Lanza rocas de saronita; hay que esconderse detrás para sacarse el frío.",
      a = "Pisotón: alejarse al cambiar de arma.",
      r = "Romper la línea de visión con las rocas para limpiar Escarcha permanente." },
    { t = "Krick monta a Ick: persigue y explota.",
      a = "Persecución de Ick: correr lejos. Bombas del suelo.",
      r = "Al 30% Krick se baja: terminar rápido." },
    { t = "Pelea con Tyrannus a pie mientras Rimefang congela desde el aire.",
      a = "Escarcha de Rimefang en el suelo.",
      r = "Tanque: defensivos en la Fuerza del Señor de la Plaga." },
}

D.tips.hallsofreflection = {
    { t = "Oleadas de espíritus antes del jefe (5 oleadas y él).",
      a = "Desesperanza: el sanador limpia.",
      r = "Tanque: juntar cada oleada en el centro." },
    { t = "Segunda tanda de 5 oleadas y él.",
      a = "Corrupción de la carne y explosiones.",
      r = "Igual que Falric; cuidar los aggros." },
    { t = "Huida del Rey Exánime: no se lo mata, hay que escapar.",
      r = "Romper las paredes de hielo que crea Jaina o Sylvanas y no frenar." },
}

---------------------------------------------------------------------------
-- Bandas
---------------------------------------------------------------------------
D.tips.naxxramas = {
    { t = "Enjambre de langostas: se mueve lento y pega a todos los que están cerca.",
      a = "Durante el Enjambre: alejarse; el tanque lo pasea por la sala.",
      r = "Matar los escarabajos que salen de los cadáveres." },
    { t = "Se enfurece cada tanto; un adorador sacrificado cerca de ella se lo quita.",
      a = "Lluvia de fuego: salir del área.",
      r = "Matar un adorador al lado de ella cuando se enfurece (Abrazo de la viuda)." },
    { t = "Envuelve a jugadores en la pared y paraliza a todos con Spray de telaraña.",
      a = "Antes del Spray (cada 40 s) estar con la vida alta.",
      r = "A distancia: romper los capullos de la pared. Al 30% se enfurece." },
    { t = "Se teletransporta a su balcón y salen esqueletos; maldice.",
      r = "Limpiar la Maldición. Matar los esqueletos cuando sube al balcón." },
    { t = "El baile: el piso explota por franjas, en orden.",
      a = "Seguir el baile: estar siempre en la franja que no explota.",
      r = "En la fase de la plataforma, todos arriba; después bailar juntos." },
    { t = "Casi no se puede curar: solo hay ventanas cortas. Suelta esporas.",
      a = "No es para alejarse: pararse en las esporas da crítico (por turnos).",
      r = "Sanadores: curar en las ventanas. DPS: tomar esporas por turnos." },
    { t = "Lo tanquean sus estudiantes, controlados por los sacerdotes con los orbes.",
      r = "Sacerdotes o quienes usen los orbes: controlar a los estudiantes y tauntear con ellos." },
    { t = "Lado de vivos y lado de muertos; lo que muere de un lado aparece en el otro.",
      r = "Repartir la banda en los dos lados. A la mitad se abre la puerta y baja el jefe." },
    { t = "Cuatro jinetes: cada uno pone su marca, que se acumula y pega más.",
      a = "Marcas: cambiar de jinete antes de tener 3 o 4 marcas.",
      r = "Tanques rotando entre las esquinas; lanzadores en los de atrás." },
    { t = "Golpe odioso: pega al de más vida (después del tanque) que esté al alcance.",
      r = "Dos o tres tanques al alcance con la vida al máximo. Carrera de DPS: enfurece a los 6 minutos." },
    { t = "Deja nubes venenosas e inyecta mutación a un jugador.",
      a = "Inyección mutante: el afectado se va al borde antes de que explote.",
      r = "Tanque: moverlo por la sala para no pelear sobre las nubes." },
    { t = "Diezmar deja a todos al 5% y come zombis para curarse.",
      a = "Zombis: que no lleguen al jefe.",
      r = "Uno o dos kitean a los zombis. Sanadores: área enseguida después del Diezmar." },
    { t = "Fase 1: Stalagg y Feugen (matarlos juntos). Fase 2: Polaridad.",
      a = "Cambio de polaridad: ponerse del lado de tu carga (+ a un lado, − al otro).",
      r = "Si te tocan cargas distintas cerca, pegan mucho: moverse enseguida." },
    { t = "En tierra: Escalofrío y ventisca. En el aire: bloques de hielo y Aliento escarcha.",
      a = "Cuando vuela: esconderse detrás de un bloque de hielo para el Aliento.",
      r = "En tierra, dispersarse. Ayuda la resistencia a escarcha." },
    { t = "Fase 1: adds; fase 2: él; fase 3: guardianes de la Corona de Hielo.",
      i = "Descarga de escarcha (cortar siempre).",
      a = "Fisuras de las sombras en el suelo. Desintegración: separarse un poco.",
      r = "Fase 2: limpiar Control mental. Fase 3: controlar o tanquear a los guardianes." },
}

D.tips.obsidiansanctum = {
    { t = "Con cada draco vivo, Sartharion se vuelve más difícil (y da mejor botín).",
      a = "Ola de lava (muros de fuego): pasar por los huecos.",
      r = "Para empezar, matar los dracos antes de tirar al jefe." },
    { t = "Draco: abre un portal y aparecen huevos que se convierten en crías.",
      r = "Un grupo entra al portal y rompe los huevos." },
    { t = "Draco: abre un portal; mientras vive su acólito, Sartharion es inmune.",
      r = "Un grupo entra al portal y mata al acólito." },
    { t = "Draco: abre un portal; su acólito pone Debilidad a la banda.",
      r = "Un grupo entra al portal y mata al acólito." },
}

D.tips.eyeofeternity = {
    { t = "Fase 1: chispas de poder y vórtice. Fase 2: jinetes en discos. Fase 3: en dracos.",
      a = "Fase 1: alejarse del Aliento. Fase 2: no pararse en los charcos de poder.",
      r = "Fase 1: matar las chispas lejos del jefe. Fase 2: bajar a los jinetes. Fase 3: usar las teclas del draco." },
}

D.tips.vaultofarchavon = {
    { t = "Pisotón, Choque de roca y Empalar al tanque.",
      r = "Tanques: rotar en Empalar. Se enfurece a los 5 minutos." },
    { t = "Lo acompañan cuatro esbirros: uno se Sobrecarga y explota.",
      a = "Nova de relámpago de Emalon: alejarse.",
      r = "Matar primero al esbirro sobrecargado." },
    { t = "Llamas en el suelo y Puño ardiente al tanque.",
      a = "Fuego del suelo.",
      r = "Tanques: rotar cuando se acumula el Puño." },
    { t = "Orbes de escarcha y Escarcha creciente al tanque.",
      a = "Orbes congelantes: moverse.",
      r = "Tanques: rotar en Escarcha creciente; matar los orbes." },
}

D.tips.ulduar = {
    { t = "Se pelea con vehículos (Demoledor, Asediador y Motos).",
      a = "Si te elige para perseguirte, alejar el vehículo.",
      r = "Cuantas más torres queden en pie, más difícil. Motos: sacar el aceite y las minas." },
    { t = "Crea Ensamblajes de hierro; Escoria y Losas.",
      a = "Cuando un ensamblaje está calentado al máximo, llevarlo al agua.",
      r = "Romper los ensamblajes enfriados al lado del jefe para bajarle el bonus." },
    { t = "Dragón que vuela: hay que bajarlo con los arpones.",
      a = "Bolas de fuego y llamas del suelo.",
      r = "Matar los enanos oscuros; en tierra el tanque lo pone de costado." },
    { t = "Corazón expuesto: al 75%, 50% y 25% se le ve el corazón.",
      a = "Bomba de gravedad y Bomba de luz: el afectado se aleja del grupo.",
      r = "DPS al corazón cuando aparece; romperlo lo potencia (modo difícil)." },
    { t = "Tres jefes: Rompeacero, Maestro de runas Molgeim y Clamatormentas Brundir.",
      i = "Cadena de relámpagos de Brundir.",
      a = "Runa de muerte de Molgeim en el suelo. Sobrecarga de Brundir: alejarse.",
      r = "El que muera último decide el botín y el modo difícil." },
    { t = "Brazos y cuerpo; el brazo derecho agarra jugadores.",
      a = "Rayos de los ojos en el suelo: moverse.",
      r = "Romper el brazo derecho para liberar al agarrado. Al romper brazos salen escombros." },
    { t = "Grito de terror, Defensor feral y gatos.",
      a = "Grito: el tanque la pone de costado al grupo.",
      r = "Matar al Defensor feral hasta que no reviva. Gatos: juntarlos." },
    { t = "Congela todo el tiempo: hay que moverse.",
      a = "Carámbanos que caen y hielo del suelo.",
      r = "Usar los buffs de los PNJ (fuego, tormenta) para hacer más daño." },
    { t = "Dos fases: la arena con adds y, después, él baja a pelear.",
      a = "Golpe de relámpago en la arena y Cadena de relámpagos: dispersarse.",
      r = "Un grupo hace el pasillo, otro aguanta en la arena." },
    { t = "Tres ancianos opcionales; olas de adds de naturaleza.",
      a = "Bombas y fuego verde en el suelo.",
      r = "Los adds de a tres hay que matarlos juntos para que no revivan." },
    { t = "Cuatro fases: tanque, nave, cabeza y todo junto.",
      a = "Cohetes, minas y rayo láser.",
      r = "Cambiar de objetivo según la fase." },
    { t = "Aura que reduce la curación; sombras de saronita.",
      i = "Llamas abrasadoras: cortarlas siempre.",
      a = "Llamas oscuras del suelo.",
      r = "Sanadores: cuidar el maná; el vapor de saronita lo recupera." },
    { t = "Tres fases: guardianes, el cerebro y Yogg-Saron.",
      a = "Ojos y tentáculos. La cordura baja si te alcanzan.",
      r = "Mantener la cordura; elegir cuántos ayudantes al empezar." },
    { t = "Opcional y con límite de tiempo: una hora para matarlo.",
      a = "Estrellas colapsantes y Agujeros negros.",
      r = "Entrar al agujero negro antes del Golpe." },
}

D.tips.trialofthecrusader = {
    { t = "Tres bestias seguidas: Gormok, los gusanos y Aullahielo.",
      a = "Fuego y veneno en el suelo.",
      r = "Tanque: mantener a los gusanos separados." },
    { t = "Señor del Infierno: portales y volcanes.",
      i = "Cortar Descarga de vil.",
      r = "Romper los portales y volcanes antes de que salgan adds." },
    { t = "Grupo de jugadores de la otra facción.",
      r = "Controlar a sus sanadores y matarlos de a uno." },
    { t = "Dos gemelas: una de luz y una de oscuridad.",
      a = "Orbes del color opuesto.",
      r = "Tomar la esencia del mismo color que la gemela que castea." },
    { t = "Se entierra y salen adds; las esferas de escarcha frenan a los excavadores.",
      a = "Púas de Anub'arak: correr lejos.",
      r = "Romper las esferas de escarcha debajo de los excavadores." },
}

D.tips.onyxia = {
    { t = "Tres fases: en tierra, en el aire y en tierra con huevos.",
      a = "Aliento profundo: salir del frente.",
      r = "Tanque: ponerla de costado. Fase 2: matar a los dragoncitos." },
}

D.tips.icecrowncitadel = {
    { t = "Tormenta de huesos (gira por la sala) y Púas de hueso que atrapan jugadores.",
      a = "Llamas frías en línea: salirse. En la Tormenta: dispersarse.",
      r = "Dos tanques juntos para el Tajo de saeta. DPS: romper las púas enseguida." },
    { t = "Fase 1: escudo de maná y oleadas de adeptos y fanáticos. Fase 2: sin escudo, pega.",
      i = "Descarga de las sombras de los adeptos.",
      a = "Muerte y descomposición en el suelo. Fase 2: Sombras vengativas, alejarse.",
      r = "Fase 2: tanques rotan en Toque de insignificancia. En 25: Dominar mente, controlar al dominado." },
    { t = "Batalla en las naves: los cañones y un grupo que salta a la nave enemiga.",
      r = "Saltar con los cohetes y matar al mago que congela los cañones; los demás matan a los que abordan." },
    { t = "Poder de sangre: al llegar a 100 pone Marca del Caído (si el marcado muere, cura al jefe).",
      a = "Bestias de sangre: matarlas lejos, con frenos o aturdimientos.",
      r = "Sanadores: cuidar a los marcados. Se enfurece al 30%." },
    { t = "Inhala gas 3 veces y después suelta Plaga punzante (mucho daño en área).",
      a = "Gas espora vil: dispersarse a distancia.",
      r = "Esporas gaseosas: juntarse con los que la tienen para inmunizarse. Tanques: rotar en Hinchazón gástrica." },
    { t = "Babas chicas (Infección mutada) que se juntan en una grande que explota.",
      a = "Rocío de babas en cono: salirse. Explosión de la baba grande: alejarse.",
      r = "El infectado lleva su baba chica al tanque de babas. Un tanque pasea las babas." },
    { t = "Tres fases: experimentos (babas), bombas y gases, y Peste mutada acumulable.",
      a = "Bombas de gas asfixiante y Baba maleable: salirse.",
      r = "Fase 1: baba verde la frenan los de distancia; la naranja persigue a uno, kitearla. Fase 3: tanques rotan." },
    { t = "Tres príncipes; solo el que tiene el poder recibe el daño completo.",
      a = "Esferas de llamas de Taldaram: el marcado se aleja. Bombas cinéticas: pegarles para que suban.",
      r = "Cambiar al príncipe empoderado. Keleseth lo tanquea alguien a distancia." },
    { t = "Muerde y el mordido gana la habilidad de morder; si no muerde a tiempo, queda controlado.",
      a = "Enjambre de sombras: no cruzar su línea. Pacto: juntarse con el otro pactado.",
      r = "Pasar la mordida a los DPS en orden. Fase en el aire: Incitar terror." },
    { t = "Hay que curarla al 100%, no matarla. Salen adds de los portales.",
      r = "Sanadores entran a los portales y toman los orbes; DPS matan los adds (primero los supresores)." },
    { t = "Fase 1: Escalofrío permanente e Inestabilidad. Fase en el aire: Bombas de escarcha y tumbas.",
      a = "Aliento escarcha: el tanque la pone de costado. Bombas: esconderse detrás de una tumba.",
      r = "Escalofrío: quedarse quieto para que baje. Al 35%: Rayo místico, rotar tanques." },
    { t = "Fase 1: Plaga necrótica y Horrores. Transición: Invierno sin remordimientos. Fase 2: Val'kyr y Profanar.",
      a = "Profanar: el elegido lo saca afuera del grupo (crece si alguien lo pisa).",
      r = "Matar o frenar a las Val'kyr antes de que tiren a alguien. Tanques: rotar en Tajo de alma." },
}

D.tips.rubysanctum = {
    { t = "Se divide en una copia al 50% (en 25: al 66% y al 33%).",
      a = "Tempestad de espadas: alejarse.",
      r = "Tanques: rotar en Tajo enervante." },
    { t = "Dragona: se enfurece y vuela; en el aire marca jugadores con Conflagración.",
      a = "Conflagración: los marcados se separan del resto.",
      r = "Quitarle el enfurecer con Tranquilizar o Calmar." },
    { t = "Invoca Clamallamas ónice de a dos.",
      r = "Tanques: rotar en Rasgar armadura. Matar los adds." },
    { t = "Fase 1 en el reino físico, fase 2 en el crepuscular y fase 3 en los dos.",
      a = "Combustión (físico) y Consumición (crepuscular): el afectado se aleja. Corte crepuscular: no cruzar los rayos.",
      r = "Fase 3: repartir la banda en los dos reinos y equilibrar el daño." },
}
