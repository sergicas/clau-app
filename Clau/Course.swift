import Foundation

// MARK: - Model

/// Amb què toca l'alumne.
enum Instrument: String {
    /// El teclat que hi ha dibuixat a la pantalla.
    case screen
    /// Un piano o teclat de debò; l'app escolta amb el micròfon.
    case real

    static let storageKey = "instrument"
}

/// Una nota d'un exemple: quina i quants temps dura.
struct Tone: Equatable {
    let midi: Int
    var beats: Double = 1
    /// Un silenci: dura, però no sona.
    var rest = false
    /// Una nota de sota que s'aguanta: sona i s'escriu així de llarga, però la següent comença al cap de `beats`,
    /// mentre aquesta encara sona. Pel micròfon l'app no ho pot corregir (només sent una nota): l'alumne s'escolta.
    var hold: Double?
    /// Una segona nota que comença alhora, amb l'altra mà. El micròfon no les sent totes dues: només es comproven
    /// amb el teclat de la pantalla o amb un piano connectat per cable; si no, l'alumne s'escolta.
    var also: Int?
    /// La nota de l'altra mà (`also`) s'aguanta més: sona i s'escriu així de llarga, mentre la primera mà continua.
    var alsoHold: Double?
    /// Les altres notes d'un acord, a la mateixa mà: de la nota de l'altra mà si n'hi ha (`also`), i si no, de la primera.
    /// Comencen i duren el mateix que ella, i es jutgen una per una.
    var chord: [Int] = []
    /// Si és una tecla negra, s'escriu amb bemoll (mi♭, a la ratlla del mi) i no amb sostingut (re♯, a la del re).
    var flat = false

    /// El que dura escrita i el que sona.
    var written: Double { hold ?? beats }
    /// El que dura la nota de l'altra mà.
    var alsoWritten: Double { alsoHold ?? written }
    /// Les notes que comencen alhora amb la primera, i quant dura cada una.
    var others: [(midi: Int, written: Double)] {
        (also.map { [$0] } ?? []).map { ($0, alsoWritten) } + chord.map { ($0, also == nil ? written : alsoWritten) }
    }
    /// El nom de la nota tal com s'escriu.
    var name: String { Music.name(midi, flat: flat) }

    static func rest(_ beats: Double = 1) -> Tone { Tone(midi: 60, beats: beats, rest: true) }
}

/// Què ha de tocar l'alumne perquè un pas compti.
enum Accept: Equatable {
    /// Qualsevol tecla.
    case any
    /// Qualsevol tecla d'aquest nom, a qualsevol altura (0 = do, 2 = re…).
    case named(Int)
    /// Aquesta tecla i cap altra.
    case exact(Int)

    func matches(_ midi: Int) -> Bool {
        switch self {
        case .any: return true
        case .named(let pitchClass): return Music.pitchClass(midi) == pitchClass
        case .exact(let wanted): return midi == wanted
        }
    }
}

/// Una nota que es demana a l'alumne.
struct Goal: Equatable {
    let accept: Accept
    /// El que es veu a la fitxa: «do», «dit 3», «negra»…
    let label: String
    /// Tecla que s'il·lumina al teclat dibuixat, si n'hi ha.
    var key: Int?

    /// Una nota pel seu nom, il·luminada al voltant del do del mig.
    static func note(_ midi: Int) -> Goal {
        Goal(accept: .named(Music.pitchClass(midi)), label: Music.name(midi), key: midi)
    }
}

/// Notes escrites en un pentagrama.
struct Score: Equatable {
    var tones: [Tone] = []
    var clef = true
    /// El nom de cada nota, escrit a sota.
    var names = false
    /// Quants cops dura cada nota, escrit a sota.
    var counts = false
    /// Les ratlles numerades de l'1 al 5.
    var numbered = false
    /// Amb compassos: ratlles verticals, els dos quatres i les notes repartides segons el que duren.
    var bars = false
    /// Clau de fa, per a la mà esquerra.
    var bass = false
    /// La música s'acaba aquí: ratlla doble final. Si és un tros d'una peça més llarga, ratlla simple.
    var ends = true
    /// Es toca dues vegades: signe de repetició al final.
    var repeats = false
    /// Els dos pentagrames de les dues mans: del do del mig cap amunt, la clau de sol; cap avall, la de fa.
    var grand = false
    /// Cops a cada compàs: 4 (el quatre per quatre de sempre) o 3 (tres per quatre, com un vals).
    var meter = 4
    /// Cops a cada rengle, si ha de ser més ample que el de sempre: els bemolls i els sostinguts demanen lloc.
    var rowBeats: Int?
}

/// El teclat dibuixat que acompanya un pas.
struct Keyboard: Equatable {
    var low = 60
    var high = 71
    /// Tecles marcades encara que no sonin.
    var marked: [Int] = []
    /// Nom escrit a sobre de la tecla.
    var names: [Int: String] = [:]
    /// Número de dit a sobre de la tecla.
    var fingers: [Int: Int] = [:]
    /// Les tecles negres que es diuen pel bemoll (mi♭ i no re♯), com a classe de nota (3 per al mi♭).
    /// Les de la partitura ja ho diuen elles: això és per als passos sense partitura.
    var flats: Set<Int> = []
    /// Partitura que s'ensenya amb el pas, si es llegeix.
    var score: Score?

    static let oneOctave = Keyboard()
    static let threeOctaves = Keyboard(low: 48, high: 83)
}

enum Picture: Equatable {
    case symbol(String)
    case keyboard(Keyboard)
    case staff(Score)
}

enum Step: Equatable {
    /// Mira: una idea i un dibuix.
    case look(text: String, picture: Picture)
    /// Escolta: l'app toca.
    /// Amb `pulse`, sonen quatre cops abans i el pols segueix durant l'exemple.
    case listen(text: String, tones: [Tone], bpm: Double, keyboard: Keyboard, pulse: Bool = false)
    /// Toca: l'alumne toca i l'app escolta. `distinct` vol dir que no val repetir la mateixa tecla.
    case play(text: String, goals: [Goal], rounds: Int, keyboard: Keyboard, distinct: Bool)

    /// Toca a temps: l'app marca el pols i mira que cada nota caigui al seu cop.
    case rhythm(text: String, tones: [Tone], bpm: Double, rounds: Int, keyboard: Keyboard)

    static func play(_ text: String, _ goals: [Goal], rounds: Int = 3, keyboard: Keyboard = .oneOctave, distinct: Bool = false) -> Step {
        .play(text: text, goals: goals, rounds: rounds, keyboard: keyboard, distinct: distinct)
    }
}

/// Les estrelles d'un pas acabat (el joc del mètode: PLA-METODE-I-JOC.md).
enum Stars {
    /// Tocar: 3 sense cap error, 2 amb un o dos, 1 amb més.
    /// A temps: 3 sense cap error a velocitat normal, 2 amb un o dos (o net però més lent), 1 amb més.
    static func earned(slips: Int, rhythm: Bool, normalSpeed: Bool) -> Int {
        if slips == 0 { return rhythm && !normalSpeed ? 2 : 3 }
        return slips <= 2 ? 2 : 1
    }
}

extension Step {
    /// Un pas on es toca i l'app ho comprova: dona estrelles.
    var scored: Bool {
        switch self {
        case .play, .rhythm: return true
        case .look, .listen: return false
        }
    }
}

struct Lesson: Identifiable, Equatable {
    let id: String
    let number: Int
    let title: String
    /// Una ratlla per a la llista del curs.
    let summary: String
    let minutes: Int
    let steps: [Step]
    /// Les peces tenen un tracte diferent a la llista.
    var isPiece = false
    /// Passos diferents per a qui toca a la pantalla, quan el text d'un piano de debò no hi escau.
    var screenSteps: [Step]?

    func steps(for instrument: Instrument) -> [Step] {
        instrument == .screen ? (screenSteps ?? steps) : steps
    }

    /// Quant costa, comparada amb el que ja se sap en arribar-hi.
    var effort: Effort { Effort(rawValue: Course.effort[number] ?? 2) ?? .some }
    /// Què se sabrà fer en acabar-la: surt a l'inici de la lliçó i, de la següent, al final.
    var goal: String { Course.goals[number] ?? summary }
    /// El nivell (1 a 5) on és: dona el color de la lliçó.
    var level: Int {
        let stage = Course.stages.first { $0.lessons.contains { $0.id == id } }?.id ?? 1
        return Course.levels.first { $0.stages.contains(stage) }?.number ?? 1
    }
    /// Quins dels cinc camins del mètode fa avançar (METODE.md).
    var paths: [Skill] { (Course.paths[number] ?? "").compactMap(Skill.init(rawValue:)) }
}

/// Els cinc camins del mètode de Clau: tot el que s'aprèn va per un d'aquests (METODE.md).
enum Skill: Character, CaseIterable {
    case keys = "T", rhythm = "R", reading = "L", hands = "M", harmony = "H"

    var name: String {
        switch self {
        case .keys: return "Teclat"
        case .rhythm: return "Ritme"
        case .reading: return "Lectura"
        case .hands: return "Mans"
        case .harmony: return "Harmonia"
        }
    }
}

/// Quant costa una lliçó a qui ve de la d'abans: es diu a la llista del curs i en acabar la lliçó anterior.
enum Effort: Int {
    case little = 1, some, much

    /// Per al final de la lliçó d'abans, després d'«Esforç:».
    var word: String { ["petit", "mitjà", "gran"][rawValue - 1] }
}

extension Course {
    /// 1: costa poc (una cosa nova i petita, o repassar). 2: una mica (una cosa nova que cal practicar).
    /// 3: força (una peça llarga, o una cosa nova i difícil, com les dues mans alhora o el pas del polze).
    /// Les lliçons on el principiant de `alumne.sh` passa menys són de 3. Cada lliçó nova hi ha de ser: ho mira `prova.sh`.
    /// Quins camins fa avançar cada lliçó: T teclat, R ritme, L lectura, M mans, H harmonia. El primer és el principal.
    /// Cada lliçó nova hi ha de ser: ho mira `prova.sh`.
    static let paths: [Int: String] = [
        1: "T", 2: "T", 3: "T", 4: "T", 5: "T", 6: "T", 7: "T", 8: "T", 9: "R", 10: "R",
        11: "R", 12: "R", 13: "R", 14: "R", 15: "R", 16: "L", 17: "L", 18: "L", 19: "L", 20: "L",
        21: "LR", 22: "LR", 23: "L", 24: "L", 25: "M", 26: "M", 27: "L", 28: "MR", 29: "M", 30: "M",
        31: "L", 32: "M", 33: "M", 34: "M", 35: "M", 36: "M", 37: "MH", 38: "R", 39: "TL", 40: "TL",
        41: "L", 42: "RT", 43: "M", 44: "M", 45: "M", 46: "M", 47: "M", 48: "H", 49: "H", 50: "H",
        51: "H", 52: "H", 53: "M", 54: "M", 55: "M", 56: "M", 57: "H", 58: "MR", 59: "MR", 60: "H",
        61: "HR", 62: "H", 63: "LM", 64: "M", 65: "R", 66: "HM", 67: "HM", 68: "HM", 69: "LT", 70: "H",
        71: "M", 72: "HT", 73: "HL", 74: "H", 75: "M", 76: "M", 77: "MH", 78: "H", 79: "HR", 80: "H",
        81: "M", 82: "MH", 83: "M", 84: "MR", 85: "RL", 86: "M", 87: "RH", 88: "H", 89: "MH",
    ]

    static let effort: [Int: Int] = [
        1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 2, 8: 2,
        9: 1, 10: 1, 11: 1, 12: 2, 13: 2, 14: 2, 15: 3,
        16: 1, 17: 1, 18: 1, 19: 2, 20: 2, 21: 2, 22: 1, 23: 2, 24: 3,
        25: 1, 26: 2, 27: 2, 28: 2, 29: 2, 30: 2, 31: 2, 32: 2,
        33: 2, 34: 2, 35: 3, 36: 3, 37: 3, 38: 2,
        39: 1, 40: 1, 41: 2, 42: 3,
        43: 3, 44: 2, 45: 2, 46: 3, 47: 3,
        48: 2, 49: 2, 50: 1, 51: 3, 52: 3,
        53: 2, 54: 2, 55: 3, 56: 3, 57: 1, 58: 3, 59: 3, 60: 3, 61: 2,
        62: 2, 63: 3, 64: 3, 65: 3, 66: 2, 67: 2, 68: 3,
        69: 2, 70: 2, 71: 2, 72: 1, 73: 3, 74: 2,
        75: 2, 76: 3, 77: 3,
        78: 2, 79: 2, 80: 3,
        81: 2, 82: 2, 83: 3,
        84: 2, 85: 2, 86: 3,
        87: 2, 88: 2, 89: 3,
    ]

    /// L'objectiu de cada lliçó: què se sabrà fer en acabar-la, en una o dues frases. Comença amb un verb.
    /// Cada lliçó nova hi ha de ser: ho mira `prova.sh`.
    static let goals: [Int: String] = [
        // Nivell 1
        1: "Seure ben col·locat davant del piano i trobar la forma de la mà: arrodonida, com si agafés una taronja, i deixant-la caure sobre la tecla sense empènyer.",
        2: "Orientar-te pel teclat gràcies a les tecles negres: reconèixer els grups de dues i de tres, que es repeteixen d'una punta a l'altra.",
        3: "Trobar el do, la tecla blanca just a l'esquerra de les dues negres, en qualsevol lloc del teclat.",
        4: "Trobar tots els dos del teclat, del més greu al més agut, i saber quin és el do del mig, d'on surt gairebé tot.",
        5: "Saber el número de cada dit, del polze (1) al petit (5), i col·locar la mà dreta amb el polze sobre el do del mig.",
        6: "Tocar do, re i mi amb els dits 1, 2 i 3, un dit per tecla, sense moure la mà de lloc.",
        7: "Tocar les cinc notes de do a sol amb els cinc dits, pujant i baixant, amb la mà quieta.",
        8: "Tocar la teva primera melodia, l'Oda a l'alegria de Beethoven, amb la mà dreta i les cinc notes que ja saps.",
        9: "Seguir el pols, els cops iguals de la música: entrar al moment just i tocar un do a cada cop.",
        10: "Distingir notes curtes i llargues: tocar notes d'un cop i de dos, i aguantar la tecla fins que s'acaben.",
        11: "Comptar els cops de quatre en quatre i aguantar una nota fins al quart cop sense perdre el compte.",
        12: "Fer silencis: aixecar el dit, callar un cop sense perdre el pols i tornar a entrar a temps.",
        13: "Tocar dues notes en un sol cop, de mig cop cadascuna, comptant «u i, dos i».",
        14: "Tocar la mateixa melodia lenta, normal i ràpida, sense córrer i sense encallar-te.",
        15: "Tocar una cançó sencera amb el seu ritme, Jingle Bells, que barreja notes de mig cop, d'un, de dos i de quatre.",
        16: "Entendre on s'escriu la música: les cinc ratlles, les notes sobre una ratlla o en un espai, i que com més amunt, més aguda.",
        17: "Reconèixer la clau de sol i trobar el sol, escrit a la segona ratlla i al teclat.",
        18: "Llegir do, re i mi a la partitura i tocar-los mirant les notes escrites, no les tecles.",
        19: "Llegir les cinc notes, de do a sol, a la partitura i tocar-les llegint.",
        20: "Llegir pel dibuix de les notes: veure si pugen, baixen, es repeteixen o salten, sense haver de dir-ne el nom.",
        21: "Saber quant dura cada nota per la seva forma: la negra, un cop; la blanca, dos; la rodona, quatre.",
        22: "Entendre el compàs: les ratlles verticals i el quatre per quatre del començament, i comptar u, dos, tres, quatre a cada compàs.",
        23: "Tocar una melodia que no has sentit mai, només llegint-la: primer les notes, després amb el pols.",
        24: "Tocar una peça sense haver-la escoltat abans: el començament d'Au clair de la lune, llegit a trossos.",
        25: "Col·locar la mà esquerra, amb el petit (dit 5) sobre el do greu, i saber que els seus dits van al revés que els de la dreta.",
        26: "Pujar i baixar de do a sol amb la mà esquerra, amb els dits 5, 4, 3, 2 i 1.",
        27: "Reconèixer la clau de fa, la de la mà esquerra, i llegir-hi les cinc notes de do a sol.",
        28: "Tocar notes llargues amb la mà esquerra, de quatre cops, que fan de base, comptant fins al final de cadascuna.",
        29: "Tocar l'Oda a l'alegria amb la mà esquerra, una octava més greu, llegint-la en clau de fa.",
        30: "Passar la melodia d'una mà a l'altra: la dreta llegeix la clau de sol i l'esquerra, la clau de fa.",
        31: "Llegir les dues claus alhora i saber quina mà toca cada nota, amb el do del mig de pont entre totes dues.",
        32: "Tocar l'Oda a l'alegria repartida entre les dues mans, una frase cadascuna, sense aturar-te quan canvies de mà.",
        // Nivell 2
        33: "Tocar per primer cop amb les dues mans juntes: l'esquerra aguanta una nota llarga i la dreta fa la melodia a sobre.",
        34: "Canviar la nota de l'esquerra a mig compàs mentre la dreta continua, alternant les mans sense perdre el pols.",
        35: "Tocar amb les dues mans exactament alhora, la mateixa nota a dues altures, perquè sonin com una sola.",
        36: "Moure les mans en direccions contràries, la dreta pujant i l'esquerra baixant, amb el mateix dit a cada mà.",
        37: "Tocar la peça de l'etapa: l'Oda a l'alegria amb la melodia a la dreta i el do i el sol a l'esquerra, les dues mans juntes.",
        38: "Comptar i tocar en compàs de tres, u, dos, tres: el compàs dels valsos.",
        39: "Conèixer el sostingut (♯): trobar el fa sostingut, la tecla negra just a la dreta del fa, i llegir-lo a la partitura.",
        40: "Conèixer el bemoll (♭): trobar el mi bemoll, la tecla negra just a l'esquerra del mi, i sentir com torna més trista una melodia.",
        41: "Conèixer el becaire (♮), que anul·la un sostingut o un bemoll, i saber que aquests signes valen fins a la ratlla de compàs.",
        42: "Tocar la peça de l'etapa, un vals amb les dues mans que ho ajunta tot: el compàs de tres, el sostingut, el bemoll i el becaire.",
        43: "Fer el pas del polze: passar-lo per sota de la mà per arribar més enllà del sol sense que la mà salti.",
        44: "Pujar l'escala de do, de do a do agut, passant el polze sense que el so es trenqui.",
        45: "Baixar l'escala de do, amb el dit 3 que passa per sobre del polze, i fer-la seguida, pujant i baixant.",
        46: "Fer l'escala de do amb la mà esquerra, pujant i baixant, amb els dits al revés que a la dreta.",
        47: "Tocar la peça de l'etapa, una melodia que puja per l'escala fins al do agut i torna a baixar, passant el polze moltes vegades.",
        48: "Tocar l'acord de do (do, mi i sol, amb els dits 1, 3 i 5): primer nota a nota, després les tres alhora, i reconèixer-lo escrit.",
        49: "Tocar els acords de fa i de sol i passar d'un acord a l'altre movent la mà el mínim, amb el do a sota.",
        50: "Convertir un acord major en menor baixant la nota del mig, i sentir-ne la diferència: el menor sona més fosc.",
        51: "Acompanyar una melodia: la dreta canta i l'esquerra toca un acord a cada compàs i l'aguanta.",
        52: "Tocar la peça de l'etapa, una melodia amb acords a l'esquerra en tres parts: clara, amb núvols (do menor) i clara un altre cop.",
        // Nivell 3
        53: "Tocar una cançó popular sencera amb les dues mans, El xai de la Maria, amb el do i el sol a l'esquerra.",
        54: "Tocar la frase d'Au clair de la lune dues vegades, cada vegada amb un acompanyament diferent a l'esquerra.",
        55: "Fer l'acompanyament «um-pa» a l'esquerra (la nota de baix sola i després les altres dues juntes) en una cançó alemanya.",
        56: "Tocar la tornada de Jingle Bells amb el seu ritme a la dreta i els acords de do, fa i sol en «um-pa» a l'esquerra.",
        57: "Tocar l'acord de la menor (la, do i mi), el quart acord del pop, i passar-hi des de l'acord de do.",
        58: "Tocar una cançó llarga, Oh, Susanna, de quatre estrofes, amb acords a l'esquerra i sense perdre el fil.",
        59: "Tocar When the Saints, on cada frase comença amb l'esquerra sola i la dreta entra al segon cop.",
        60: "Tocar una cançó pop sencera amb els quatre acords (do, sol, la menor i fa): estrofa, tornada i final.",
        61: "Tocar una balada lenta que comença en la menor, amb l'esquerra que aguanta el baix i fa pujar i baixar les altres notes de l'acord.",
        62: "Tocar l'acord de re major (re, fa sostingut i la), el primer amb una tecla negra, per poder tocar en sol.",
        63: "Tocar el Minuet en sol de Bach, una dansa de tres per quatre en dues parts, amb les dues mans.",
        64: "Tocar Per a Elisa de Beethoven, amb el balanceig entre el mi i el re sostingut i les dues mans que s'alternen.",
        65: "Tocar síncopes, notes que cauen entre dos cops, en una cançó pop amb les dues mans.",
        // Nivell 4
        66: "Desplegar un acord a l'esquerra amb el baix d'Alberti (baix, dalt, mig, dalt), de mig en mig cop.",
        67: "Tocar la cançó de les variacions de Mozart (la melodia d'Estrelleta) amb el baix d'Alberti a l'esquerra.",
        68: "Tocar la peça de l'etapa, una sonatina en tres parts: la dreta canta i l'esquerra desplega els acords.",
        69: "Tocar l'escala de re major, amb el fa sostingut i el do sostingut, i entendre per què calen aquestes dues tecles negres.",
        70: "Tocar el començament del Cànon de Pachelbel: el baix de vuit notes que es repeteix sempre a l'esquerra, i la melodia a la dreta.",
        71: "Tocar l'escala de fa major, amb el si bemoll i el polze que passa després del dit 4, i Frère Jacques en fa.",
        72: "Tocar l'escala de la menor, de la a la per les tecles blanques, i sentir com sona de trista.",
        73: "Tocar Greensleeves, una cançó en la menor de tres per quatre que comença amb una nota abans del primer compàs.",
        74: "Tocar la peça de l'etapa, una cançó sense paraules en la menor amb el baix d'Alberti, que s'aclareix al mig i torna al començament.",
        75: "Tocar a dues veus: cada mà fa la seva melodia, l'una aguanta mentre l'altra camina, sense moure's juntes.",
        76: "Tocar un cànon a dues veus: l'esquerra repeteix la melodia de la dreta dos compassos més tard.",
        77: "Tocar el Preludi en do de Bach, on cada compàs és un acord desplegat que passa d'una mà a l'altra.",
        // Nivell 5
        78: "Girar acords: tocar el do amb una altra nota a baix (mi, sol, do; sol, do, mi), per passar d'un acord a l'altre movent poc la mà.",
        79: "Tocar Amazing Grace, un himne de tres per quatre, amb la melodia a la dreta i els acords a l'esquerra.",
        80: "Tocar la peça de l'etapa, un coral a quatre veus: tres notes a la dreta, amb acords girats, i la de baix a l'esquerra.",
        81: "Tocar l'escala de do amb les dues mans alhora, a dues octaves, encara que cada polze passi en un moment diferent.",
        82: "Tocar l'arpegi de do (do, mi, sol, do) per dues octaves, amb el polze que passa per sota sense que es noti.",
        83: "Tocar la peça de l'etapa, un estudi en do que encadena escales i arpegis amb les dues mans.",
        84: "Tocar el començament de la Petita serenata nocturna de Mozart, primer amb les dues mans en octaves i després amb acords.",
        85: "Tocar A la cova del rei de la muntanya de Grieg, en la menor, cada vegada més de pressa sense perdre el pols.",
        86: "Tocar la primera frase de la Marxa turca de Mozart, amb els girs de la dreta al voltant de cada nota i l'esquerra en «um-pa».",
        87: "Tocar la primera meitat de la Cançó de bressol de Brahms, de tres per quatre: les dues notes curtes del començament i l'esquerra de vals.",
        88: "Tocar el començament de la Gimnopèdia de Satie, molt lenta: l'esquerra salta del baix greu a un acord de tres notes i la dreta canta per sobre.",
        89: "Tocar un vals amb terceres a la dreta, dues notes sempre juntes, mentre l'esquerra fa una nota a cada cop: el baix i dues més de l'acord.",
    ]
}

struct Stage: Identifiable, Equatable {
    let id: Int
    let title: String
    let summary: String
    let lessons: [Lesson]
}

/// Un grau de dificultat: unes quantes etapes seguides.
struct Level: Identifiable {
    let number: Int
    let title: String
    let summary: String
    let stages: ClosedRange<Int>
    var id: Int { number }
    /// Un indicador d'agulla: com més amunt l'agulla, més difícil.
    var symbol: String {
        switch number {
        case 1: return "gauge.with.dots.needle.0percent"
        case 2: return "gauge.with.dots.needle.50percent"
        case 3: return "gauge.with.dots.needle.100percent"
        case 4: return "star.fill"
        default: return "trophy.fill"
        }
    }
}

// MARK: - Contingut

enum Course {
    static let stages: [Stage] = [stage1, stage2, stage3, stage4, stage5, stage6, stage7, stage8, stage9, stage10, stage11, stage12, stage13, stage14, stage15, stage16, stage17, stage18, stage19]

    /// Els graus de dificultat, per a l'índex de la pantalla del curs: cada nivell agrupa unes quantes etapes seguides.
    static let levels: [Level] = [
        Level(number: 1, title: "Inicial", summary: "Trobar les notes, tocar a temps i llegir-les", stages: 1...4),
        Level(number: 2, title: "Mitjà", summary: "Les dues mans, les tecles negres, l'escala i els acords", stages: 5...8),
        Level(number: 3, title: "Avançat", summary: "Cançons i peces senceres amb les dues mans", stages: 9...11),
        Level(number: 4, title: "Concert", summary: "L'esquerra desplega els acords, tonalitats noves, el menor i dues veus", stages: 12...15),
        Level(number: 5, title: "Mestre", summary: "La dreta també fa acords: himnes, corals i peces a quatre veus", stages: 16...19),
    ]

    /// Etapes que encara no hi són, per ensenyar el camí.
    static let upcoming: [(title: String, summary: String)] = [
    ]

    static var allLessons: [Lesson] { stages.flatMap(\.lessons) }

    static func lesson(after lesson: Lesson) -> Lesson? {
        let all = allLessons
        guard let index = all.firstIndex(of: lesson), index + 1 < all.count else { return nil }
        return all[index + 1]
    }

    // Notes al voltant del do del mig.
    private static let C = 60, D = 62, E = 64, F = 65, G = 67

    private static func tones(_ midis: [Int]) -> [Tone] { midis.map { Tone(midi: $0) } }
    private static func goals(_ midis: [Int]) -> [Goal] { midis.map(Goal.note) }

    /// Els cinc dits de la mà dreta, col·locats de do a sol.
    private static let fiveFingerKeyboard = Keyboard(
        marked: [C, D, E, F, G],
        names: [C: "do", D: "re", E: "mi", F: "fa", G: "sol"],
        fingers: [C: 1, D: 2, E: 3, F: 4, G: 5]
    )

    static let stage1 = Stage(
        id: 1,
        title: "El teclat",
        summary: "Seure, trobar el do i col·locar els cinc dits",
        lessons: [seure, negres, elDo, totsElsDos, dits, doReMi, cincDits, oda]
    )

    // 1
    static let seure = Lesson(
        id: "1-seure", number: 1,
        title: "Seure i deixar caure la mà",
        summary: "Com seure i quina forma té la mà",
        minutes: 2,
        steps: [
            .look(text: "Seu al mig del piano, a la punta de la banqueta. Els peus plans a terra i l'esquena llarga, sense tibar.",
                  picture: .symbol("chair.fill")),
            .look(text: "Deixa penjar el braç al costat del cos i mira't la mà: queda arrodonida, com si agafés una taronja. Aquesta és la forma.",
                  picture: .symbol("hand.raised.fill")),
            .look(text: "Puja la mà al teclat sense canviar-li la forma i deixa-la caure sobre una tecla. No l'empenyis: deixa que pesi.",
                  picture: .keyboard(.oneOctave)),
            .play("Deixa caure la mà sobre una tecla, la que vulguis. Tres vegades.",
                  [Goal(accept: .any, label: "una tecla")]),
        ],
        screenSteps: [
            .look(text: "Deixa el telèfon pla sobre una taula i gira'l de costat. Així les tecles són gairebé tan amples com les d'un piano.",
                  picture: .symbol("rectangle.landscape.rotate")),
            .look(text: "Deixa penjar el braç al costat del cos i mira't la mà: queda arrodonida, com si agafés una taronja. Aquesta és la forma.",
                  picture: .symbol("hand.raised.fill")),
            .look(text: "Posa la mà sobre el teclat sense canviar-li la forma. Es toca amb la punta del dit, no amb el dit pla.",
                  picture: .keyboard(.oneOctave)),
            .play("Toca una tecla, la que vulguis. Tres vegades.",
                  [Goal(accept: .any, label: "una tecla")]),
        ]
    )

    // 2
    static let negres = Lesson(
        id: "1-negres", number: 2,
        title: "Les tecles negres",
        summary: "Van de dues en dues i de tres en tres",
        minutes: 2,
        steps: [
            .look(text: "Mira les tecles negres. No estan repartides igual: van en grups de dues i en grups de tres. Són el mapa del teclat.",
                  picture: .keyboard(Keyboard(low: 60, high: 83, marked: [61, 63, 73, 75]))),
            .play("Busca un grup de dues negres i toca-les, d'esquerra a dreta.",
                  [Goal(accept: .named(1), label: "negra", key: 61), Goal(accept: .named(3), label: "negra", key: 63)],
                  rounds: 2),
            .look(text: "Al costat hi ha el grup de tres.",
                  picture: .keyboard(Keyboard(low: 60, high: 83, marked: [66, 68, 70, 78, 80, 82]))),
            .play("Ara toca les tres negres d'un grup de tres, d'esquerra a dreta.",
                  [Goal(accept: .named(6), label: "negra", key: 66), Goal(accept: .named(8), label: "negra", key: 68), Goal(accept: .named(10), label: "negra", key: 70)],
                  rounds: 2),
        ]
    )

    // 3
    static let elDo = Lesson(
        id: "1-do", number: 3,
        title: "On és el do",
        summary: "A l'esquerra de les dues negres",
        minutes: 2,
        steps: [
            .look(text: "El do és la tecla blanca que hi ha just a l'esquerra del grup de dues negres.",
                  picture: .keyboard(Keyboard(marked: [C], names: [C: "do"]))),
            .listen(text: "Així sona un do.", tones: [Tone(midi: C, beats: 2)], bpm: 60,
                    keyboard: Keyboard(names: [C: "do"])),
            .play("Busca dues negres i toca el do que tenen a l'esquerra. Tres vegades.",
                  [.note(C)]),
        ]
    )

    private static func totsElsDosSteps(middleText: String) -> [Step] {
        [
        .look(text: "Hi ha un do a cada grup de dues negres. Tots es diuen do: els de l'esquerra sonen greus i els de la dreta, aguts.",
              picture: .keyboard(Keyboard(low: 48, high: 83, marked: [48, 60, 72], names: [48: "do", 60: "do", 72: "do"]))),
        .listen(text: "Tres dos, del més greu al més agut.",
                tones: [Tone(midi: 48, beats: 2), Tone(midi: 60, beats: 2), Tone(midi: 72, beats: 2)], bpm: 72,
                keyboard: Keyboard(low: 48, high: 83, names: [48: "do", 60: "do", 72: "do"])),
        .play("Toca tres dos diferents, començant per l'esquerra.",
              [Goal(accept: .named(0), label: "do"), Goal(accept: .named(0), label: "do"), Goal(accept: .named(0), label: "do")],
              rounds: 1, keyboard: Keyboard(low: 48, high: 83, marked: [48, 60, 72]), distinct: true),
        .look(text: middleText,
              picture: .keyboard(Keyboard(low: 48, high: 83, marked: [60], names: [60: "do"]))),
        .play("Toca el do del mig. Tres vegades.",
              [Goal(accept: .exact(C), label: "do del mig", key: C)],
              keyboard: Keyboard(low: 48, high: 83)),
        ]
    }

    // 4
    static let totsElsDos = Lesson(
        id: "1-dos", number: 4,
        title: "Tots els dos i el do del mig",
        summary: "N'hi ha un a cada grup de dues negres",
        minutes: 3,
        steps: totsElsDosSteps(middleText: "El do del mig és el que et queda al davant quan seus al centre del piano. Sovint és a prop del nom de la marca."),
        screenSteps: totsElsDosSteps(middleText: "El do del mig és el que queda al centre del teclat. Aquí és el segon dels tres.")
    )

    // 5
    static let dits = Lesson(
        id: "1-dits", number: 5,
        title: "Els dits tenen número",
        summary: "De l'1, el polze, al 5, el petit",
        minutes: 3,
        steps: [
            .look(text: "Els dits tenen número. El polze és l'1, l'índex el 2, el del mig el 3, l'anular el 4 i el petit el 5. Igual a les dues mans.",
                  picture: .symbol("hand.raised.fingers.spread.fill")),
            .look(text: "Posa el polze de la mà dreta sobre el do del mig i un dit a cada tecla blanca. La mà, arrodonida. Ja la tens col·locada.",
                  picture: .keyboard(Keyboard(marked: [C, D, E, F, G], fingers: [C: 1, D: 2, E: 3, F: 4, G: 5]))),
            .play("Sense moure la mà de lloc, toca amb el dit que et demano.",
                  [Goal(accept: .named(0), label: "dit 1", key: C), Goal(accept: .named(4), label: "dit 3", key: E), Goal(accept: .named(7), label: "dit 5", key: G)],
                  rounds: 2, keyboard: Keyboard(fingers: [C: 1, D: 2, E: 3, F: 4, G: 5])),
            .play("Ara els dos que falten.",
                  [Goal(accept: .named(2), label: "dit 2", key: D), Goal(accept: .named(5), label: "dit 4", key: F)],
                  rounds: 2, keyboard: Keyboard(fingers: [C: 1, D: 2, E: 3, F: 4, G: 5])),
        ]
    )

    // 6
    static let doReMi = Lesson(
        id: "1-doremi", number: 6,
        title: "Do, re, mi",
        summary: "Les tres primeres notes, amb els dits 1, 2 i 3",
        minutes: 3,
        steps: [
            .look(text: "Les tecles blanques que venen després del do es diuen re i mi. Les toquen els dits 1, 2 i 3.",
                  picture: .keyboard(Keyboard(marked: [C, D, E], names: [C: "do", D: "re", E: "mi"], fingers: [C: 1, D: 2, E: 3]))),
            .listen(text: "Do, re, mi.", tones: tones([C, D, E]), bpm: 66,
                    keyboard: Keyboard(names: [C: "do", D: "re", E: "mi"], fingers: [C: 1, D: 2, E: 3])),
            .play("Toca do, re, mi. Un dit per a cada tecla.", goals([C, D, E]),
                  keyboard: Keyboard(names: [C: "do", D: "re", E: "mi"], fingers: [C: 1, D: 2, E: 3])),
            .listen(text: "I ara cap avall: mi, re, do.", tones: tones([E, D, C]), bpm: 66,
                    keyboard: Keyboard(names: [C: "do", D: "re", E: "mi"], fingers: [C: 1, D: 2, E: 3])),
            .play("Toca mi, re, do.", goals([E, D, C]), rounds: 2,
                  keyboard: Keyboard(names: [C: "do", D: "re", E: "mi"], fingers: [C: 1, D: 2, E: 3])),
        ]
    )

    // 7
    static let cincDits = Lesson(
        id: "1-cincdits", number: 7,
        title: "Els cinc dits",
        summary: "De do a sol, pujant i baixant",
        minutes: 3,
        steps: [
            .look(text: "Després del mi venen el fa i el sol. Amb els cinc dits col·locats tens cinc notes sense moure la mà.",
                  picture: .keyboard(fiveFingerKeyboard)),
            .listen(text: "Do, re, mi, fa, sol.", tones: tones([C, D, E, F, G]), bpm: 72, keyboard: fiveFingerKeyboard),
            .play("Puja de do a sol.", goals([C, D, E, F, G]), rounds: 2, keyboard: fiveFingerKeyboard),
            .play("Baixa de sol a do.", goals([G, F, E, D, C]), rounds: 2, keyboard: fiveFingerKeyboard),
            .listen(text: "Pujar i baixar, sense aturar-se a dalt.", tones: tones([C, D, E, F, G, F, E, D, C]), bpm: 80, keyboard: fiveFingerKeyboard),
            .play("Puja i baixa d'una tirada.", goals([C, D, E, F, G, F, E, D, C]), rounds: 2, keyboard: fiveFingerKeyboard),
        ]
    )

    // 8
    private static let odaA: [Tone] = tones([E, E, F, G, G, F, E, D])
    private static let odaB: [Tone] = tones([C, C, D, E]) + [Tone(midi: E, beats: 1.5), Tone(midi: D, beats: 0.5), Tone(midi: D, beats: 2)]
    private static let odaD: [Tone] = tones([C, C, D, E]) + [Tone(midi: D, beats: 1.5), Tone(midi: C, beats: 0.5), Tone(midi: C, beats: 2)]
    private static let odaWhole: [Tone] = odaA + odaB + odaA + odaD

    static let oda = Lesson(
        id: "1-oda", number: 8,
        title: "Oda a l'alegria",
        summary: "La teva primera peça, amb la mà dreta",
        minutes: 6,
        steps: [
            .look(text: "Amb aquestes cinc notes ja pots tocar una melodia de Beethoven: l'Oda a l'alegria. La farem en quatre trossos.",
                  picture: .keyboard(fiveFingerKeyboard)),
            .listen(text: "Escolta-la sencera.", tones: odaWhole, bpm: 92, keyboard: fiveFingerKeyboard),
            .listen(text: "Primer tros. Comença en el mi, amb el dit 3.", tones: odaA, bpm: 80, keyboard: fiveFingerKeyboard),
            .play("Toca el primer tros.", odaA.map { Goal.note($0.midi) }, rounds: 2, keyboard: fiveFingerKeyboard),
            .listen(text: "Segon tros. Comença en el do.", tones: odaB, bpm: 80, keyboard: fiveFingerKeyboard),
            .play("Toca el segon tros.", odaB.map { Goal.note($0.midi) }, rounds: 2, keyboard: fiveFingerKeyboard),
            .look(text: "El tercer tros és igual que el primer. Ja el saps.", picture: .keyboard(fiveFingerKeyboard)),
            .listen(text: "Quart tros. S'assembla al segon, però acaba en el do.", tones: odaD, bpm: 80, keyboard: fiveFingerKeyboard),
            .play("Toca el quart tros.", odaD.map { Goal.note($0.midi) }, rounds: 2, keyboard: fiveFingerKeyboard),
            .play("Ara tota sencera, sense pressa.", odaWhole.map { Goal.note($0.midi) }, rounds: 1, keyboard: fiveFingerKeyboard),
        ],
        isPiece: true
    )

    // MARK: Etapa 2 · El pols

    private static func long(_ midi: Int, _ beats: Double) -> Tone { Tone(midi: midi, beats: beats) }
    /// Dues notes dins d'un sol cop.
    private static func pair(_ first: Int, _ second: Int) -> [Tone] { [Tone(midi: first, beats: 0.5), Tone(midi: second, beats: 0.5)] }

    private static let doKeyboard = Keyboard(marked: [C], names: [C: "do"], fingers: [C: 1])

    static let stage2 = Stage(
        id: 2,
        title: "El pols",
        summary: "Tocar a temps: notes llargues i curtes, comptar i callar",
        lessons: [pulsacio, llarguesICurtes, comptar, silenci, duesPerCop, lentaIDePressa, jingle]
    )

    // 9
    static let pulsacio = Lesson(
        id: "2-pulsacio", number: 9,
        title: "La pulsació",
        summary: "Tocar un do seguint el pols",
        minutes: 3,
        steps: [
            .look(text: "Tota la música té un pols, com el cor: uns cops iguals, sempre a la mateixa distància. Tocar bé vol dir tocar amb el pols.",
                  picture: .symbol("metronome.fill")),
            .listen(text: "Primer sonen quatre cops sols, per agafar el pols. Després, un do a cada cop.",
                    tones: tones([C, C, C, C]), bpm: 60, keyboard: doKeyboard, pulse: true),
            .look(text: "Ara tu. Quan premis «Comença» sonaran quatre cops: escolta'ls sense tocar i entra just al cinquè.",
                  picture: .keyboard(doKeyboard)),
            .rhythm(text: "Un do a cada cop. Quatre dos.", tones: tones([C, C, C, C]), bpm: 60, rounds: 2, keyboard: doKeyboard),
            .rhythm(text: "Ara vuit dos seguits, sense perdre el pols.", tones: tones([C, C, C, C, C, C, C, C]), bpm: 66, rounds: 2, keyboard: doKeyboard),
        ]
    )

    // 10
    private static let llargues: [Tone] = [long(C, 2), long(C, 2)] + tones([C, C, C, C])
    private static let llarguesMelodia: [Tone] = tones([C, D]) + [long(E, 2)] + tones([E, D]) + [long(C, 2)]

    static let llarguesICurtes = Lesson(
        id: "2-llargues", number: 10,
        title: "Notes llargues i curtes",
        summary: "Una nota pot durar un cop, o dos",
        minutes: 4,
        steps: [
            .look(text: "No totes les notes duren igual. Una nota pot durar un cop o més d'un. Una nota llarga es toca al primer cop i s'aguanta la tecla, sense tornar-la a tocar.",
                  picture: .symbol("metronome.fill")),
            .listen(text: "Dos dos llargs, de dos cops cadascun, i quatre de curts.",
                    tones: llargues, bpm: 60, keyboard: doKeyboard, pulse: true),
            .rhythm(text: "Primer, un do llarg i dos de curts. La xifra diu quants cops dura cada nota, i la vora gruixuda, per on va el pols: mentre hi és, aguanta.",
                    tones: [long(C, 2)] + tones([C, C]), bpm: 60, rounds: 2, keyboard: doKeyboard),
            .rhythm(text: "Ara dos dos de dos cops i quatre d'un cop.",
                    tones: llargues, bpm: 60, rounds: 2, keyboard: doKeyboard),
            .listen(text: "Ara amb tres notes: do, re i un mi llarg. Després torna: mi, re i un do llarg.",
                    tones: llarguesMelodia, bpm: 66, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Do, re, mi llarg. Mi, re, do llarg.", tones: llarguesMelodia, bpm: 66, rounds: 2, keyboard: fiveFingerKeyboard),
        ]
    )

    // 11
    private static let compasSencer: [Tone] = [long(C, 4), long(C, 4)]
    private static let unITres: [Tone] = [long(C, 2), long(E, 2), long(C, 2), long(E, 2)]
    private static let quatreIUnaLlarga: [Tone] = tones([C, D, E, F]) + [long(G, 4)]

    static let comptar = Lesson(
        id: "2-comptar", number: 11,
        title: "Comptar fins a quatre",
        summary: "Comptar els cops de quatre en quatre",
        minutes: 4,
        steps: [
            .look(text: "En aquests exercicis comptarem els cops de quatre en quatre: u, dos, tres, quatre, u, dos, tres, quatre. L'u sona una mica més agut, perquè no et perdis.",
                  picture: .symbol("4.circle.fill")),
            .listen(text: "Compta en veu alta mentre sona. Hi ha un do a cada u, i dura els quatre cops.",
                    tones: compasSencer, bpm: 66, keyboard: doKeyboard, pulse: true),
            .rhythm(text: "Toca un do només a l'u i aguanta'l fins al quatre. Dues vegades seguides.",
                    tones: compasSencer, bpm: 66, rounds: 2, keyboard: doKeyboard),
            .rhythm(text: "Puja de do a fa, una nota a cada cop, i acaba amb un sol de quatre cops.",
                    tones: quatreIUnaLlarga, bpm: 66, rounds: 2, keyboard: fiveFingerKeyboard),
            .rhythm(text: "Primer, un do de dos cops i dos mis d'un cop.",
                    tones: [long(C, 2)] + tones([E, E]), bpm: 66, rounds: 2, keyboard: Keyboard(marked: [C, E], names: [C: "do", E: "mi"], fingers: [C: 1, E: 3])),
            .rhythm(text: "Ara a l'u i al tres: do a l'u, mi al tres. Cada nota s'aguanta dos cops.",
                    tones: unITres, bpm: 66, rounds: 2, keyboard: Keyboard(marked: [C, E], names: [C: "do", E: "mi"], fingers: [C: 1, E: 3])),
        ]
    )

    // 12
    private static let ambSilenci: [Tone] = tones([C, C]) + [.rest()] + tones([C]) + tones([C, C]) + [.rest()] + tones([C])
    private static let silencisMelodia: [Tone] = [Tone(midi: C), .rest(), Tone(midi: E), .rest()] + tones([G, G, G]) + [.rest()]

    static let silenci = Lesson(
        id: "2-silenci", number: 12,
        title: "El silenci també compta",
        summary: "Callar un cop sense perdre el pols",
        minutes: 4,
        steps: [
            .look(text: "De vegades toca callar. Un silenci dura igual que una nota: el pols continua, però tu no toques. Aixeca el dit i espera el cop següent.",
                  picture: .symbol("hand.raised.fill")),
            .listen(text: "Do, do, silenci, do. Al tercer cop no sona res.",
                    tones: ambSilenci, bpm: 60, keyboard: doKeyboard, pulse: true),
            .rhythm(text: "Do, do, silenci, do. Dues vegades seguides. La ratlla és el silenci.",
                    tones: ambSilenci, bpm: 60, rounds: 2, keyboard: doKeyboard),
            .listen(text: "Ara els silencis van entre nota i nota: do, silenci, mi, silenci, i tres sols.",
                    tones: silencisMelodia, bpm: 66, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Do, silenci, mi, silenci. Sol, sol, sol, silenci.",
                    tones: silencisMelodia, bpm: 66, rounds: 2, keyboard: fiveFingerKeyboard),
        ]
    )

    // 13
    private static let duesNotes: [Tone] = tones([C, C]) + pair(C, C) + tones([C])
    private static let duesNotesMelodia: [Tone] = pair(C, D) + pair(E, F) + [long(G, 2)]
    private static let duesNotesBarreja: [Tone] = tones([E, E]) + pair(E, E) + tones([E]) + pair(D, D) + pair(D, D) + [long(C, 2)]

    static let duesPerCop = Lesson(
        id: "2-dues", number: 13,
        title: "Dues notes per cop",
        summary: "Notes la meitat de llargues",
        minutes: 4,
        steps: [
            .look(text: "En un cop hi caben dues notes, si cadascuna dura la meitat. Compta «u i, dos i»: una nota cau sobre el cop i l'altra, just al mig.",
                  picture: .symbol("metronome.fill")),
            .listen(text: "Do, do, do-do, do. Al tercer cop n'hi ha dues.",
                    tones: duesNotes, bpm: 60, keyboard: doKeyboard, pulse: true),
            .rhythm(text: "Do, do, do-do, do. Les notes petites duren mig cop.",
                    tones: duesNotes, bpm: 60, rounds: 2, keyboard: doKeyboard),
            .listen(text: "Pujant de dues en dues: do-re, mi-fa, i un sol llarg.",
                    tones: duesNotesMelodia, bpm: 60, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Do-re, mi-fa, sol llarg.", tones: duesNotesMelodia, bpm: 60, rounds: 2, keyboard: fiveFingerKeyboard),
            .rhythm(text: "Tot barrejat: notes d'un cop, de mig cop i de dos.",
                    tones: duesNotesBarreja, bpm: 63, rounds: 2, keyboard: fiveFingerKeyboard),
        ]
    )

    // 14
    static let lentaIDePressa = Lesson(
        id: "2-tempo", number: 14,
        title: "Lenta i de pressa",
        summary: "La mateixa melodia a tres velocitats",
        minutes: 5,
        steps: [
            .look(text: "El pols pot anar lent o de pressa. La melodia no canvia: cada nota dura els mateixos cops, però els cops passen més lents o més ràpids.",
                  picture: .symbol("metronome.fill")),
            .listen(text: "El començament de l'Oda a l'alegria, ben lent.",
                    tones: odaA, bpm: 56, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Toca-la lenta. No corris: espera cada cop.", tones: odaA, bpm: 56, rounds: 1, keyboard: fiveFingerKeyboard),
            .listen(text: "La mateixa, a pas de caminar.",
                    tones: odaA, bpm: 76, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Ara a pas de caminar.", tones: odaA, bpm: 76, rounds: 1, keyboard: fiveFingerKeyboard),
            .listen(text: "I de pressa.",
                    tones: odaA, bpm: 100, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "De pressa. Si no surt, no passa res: torna-hi.", tones: odaA, bpm: 100, rounds: 1, keyboard: fiveFingerKeyboard),
        ]
    )

    // 15
    private static let jingleA: [Tone] = tones([E, E]) + [long(E, 2)] + tones([E, E]) + [long(E, 2)]
    private static let jingleB: [Tone] = tones([E, G, C, D]) + [long(E, 4)]
    private static let jingleC: [Tone] = tones([F, F, F, F]) + tones([F, E, E]) + pair(E, E)
    private static let jingleD: [Tone] = tones([E, D, D, E]) + [long(D, 2), long(G, 2)]
    private static let jingleE: [Tone] = tones([G, G, F, D]) + [long(C, 4)]
    private static let jingleWhole: [Tone] = jingleA + jingleB + jingleC + jingleD + jingleA + jingleB + jingleC + jingleE

    static let jingle = Lesson(
        id: "2-jingle", number: 15,
        title: "Jingle Bells",
        summary: "Una cançó sencera, amb el seu ritme",
        minutes: 8,
        steps: [
            .look(text: "Amb el que saps ja pots tocar una cançó amb el seu ritme: Jingle Bells. Té notes d'un cop, de dos, de quatre i de mig cop. La farem a trossos.",
                  picture: .keyboard(fiveFingerKeyboard)),
            .listen(text: "Escolta-la sencera.", tones: jingleWhole, bpm: 104, keyboard: fiveFingerKeyboard, pulse: true),
            .listen(text: "Primer tros. Tot són mis: curt, curt, llarg.", tones: jingleA, bpm: 80, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Toca el primer tros.", tones: jingleA, bpm: 80, rounds: 2, keyboard: fiveFingerKeyboard),
            .listen(text: "Segon tros. Acaba amb un mi de quatre cops.", tones: jingleB, bpm: 80, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Toca el segon tros.", tones: jingleB, bpm: 80, rounds: 2, keyboard: fiveFingerKeyboard),
            .listen(text: "Tercer tros. Comença amb el fa, el dit 4, i al final hi ha dos mis de mig cop.", tones: jingleC, bpm: 80, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Toca el tercer tros.", tones: jingleC, bpm: 80, rounds: 2, keyboard: fiveFingerKeyboard),
            .listen(text: "Quart tros. Acaba amb un re i un sol llargs.", tones: jingleD, bpm: 80, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Toca el quart tros.", tones: jingleD, bpm: 80, rounds: 2, keyboard: fiveFingerKeyboard),
            .look(text: "La segona meitat és igual que la primera fins a l'últim tros, que canvia per acabar en el do.",
                  picture: .keyboard(fiveFingerKeyboard)),
            .listen(text: "L'últim tros.", tones: jingleE, bpm: 80, keyboard: fiveFingerKeyboard, pulse: true),
            .rhythm(text: "Toca l'últim tros.", tones: jingleE, bpm: 80, rounds: 2, keyboard: fiveFingerKeyboard),
            .rhythm(text: "Ara els dos primers trossos seguits.", tones: jingleA + jingleB, bpm: 80, rounds: 1, keyboard: fiveFingerKeyboard),
            .rhythm(text: "I el tercer i el quart seguits.", tones: jingleC + jingleD, bpm: 80, rounds: 1, keyboard: fiveFingerKeyboard),
            .rhythm(text: "Ara la primera meitat seguida: els quatre primers trossos.", tones: jingleA + jingleB + jingleC + jingleD, bpm: 80, rounds: 1, keyboard: fiveFingerKeyboard),
            .rhythm(text: "El tercer tros i l'últim seguits.", tones: jingleC + jingleE, bpm: 80, rounds: 1, keyboard: fiveFingerKeyboard),
            .rhythm(text: "I la segona meitat, que acaba en el do.", tones: jingleA + jingleB + jingleC + jingleE, bpm: 80, rounds: 1, keyboard: fiveFingerKeyboard),
            .rhythm(text: "Ara tota sencera, sense pressa. Es perdona alguna nota.", tones: jingleWhole, bpm: 80, rounds: 1, keyboard: fiveFingerKeyboard),
        ],
        isPiece: true
    )

    // MARK: Etapa 3 · Llegir

    private static let A = 69, B = 71

    /// Els cinc dits col·locats, sense el nom de les tecles: aquí es llegeix.
    private static let readingKeyboard = Keyboard(marked: [C, D, E, F, G], fingers: [C: 1, D: 2, E: 3, F: 4, G: 5])

    private static func keyboard(_ score: Score) -> Keyboard {
        var keyboard = score.names ? fiveFingerKeyboard : readingKeyboard
        keyboard.score = score
        return keyboard
    }

    /// Tocar llegint, sense pols. No hi pot haver silencis.
    private static func read(_ text: String, _ tones: [Tone], rounds: Int = 2, names: Bool = false, clef: Bool = true, bars: Bool = false, ends: Bool = true) -> Step {
        let score = Score(tones: tones, clef: clef, names: names, bars: bars, ends: ends)
        let goals = tones.map { Goal(accept: .named(Music.pitchClass($0.midi)), label: $0.name, key: names ? $0.midi : nil) }
        return .play(text: text, goals: goals, rounds: rounds, keyboard: keyboard(score), distinct: false)
    }

    static let stage3 = Stage(
        id: 3,
        title: "Llegir",
        summary: "El pentagrama, la clau de sol i les cinc notes escrites",
        lessons: [cincRatlles, clauDeSol, doReMiEscrits, faSolEscrits, dibuix, figures, compas, melodiaNova, lluna]
    )

    // 16
    static let cincRatlles = Lesson(
        id: "3-ratlles", number: 16,
        title: "Les cinc ratlles",
        summary: "On s'escriu la música",
        minutes: 3,
        steps: [
            .look(text: "La música s'escriu sobre cinc ratlles. Es compten de baix a dalt: la primera és la de sota i la cinquena, la de dalt.",
                  picture: .staff(Score(clef: false, numbered: true))),
            .look(text: "Les notes són boletes. Una pot anar sobre una ratlla, que la travessa pel mig, o en un espai, entre dues ratlles.",
                  picture: .staff(Score(tones: tones([E, F, G, A, B]), clef: false))),
            .look(text: "Com més amunt està escrita una nota, més aguda sona. Com més avall, més greu.",
                  picture: .staff(Score(tones: tones([C, D, E, F, G]), clef: false))),
            .listen(text: "Escolta com puja: cada nota, un graó més amunt.", tones: tones([C, D, E, F, G]), bpm: 66,
                    keyboard: keyboard(Score(tones: tones([C, D, E, F, G]), clef: false, names: true))),
            read("Toca-les tu, de do a sol. A sota hi ha el nom de cada una.", tones([C, D, E, F, G]), names: true, clef: false),
        ]
    )

    // 17
    static let clauDeSol = Lesson(
        id: "3-clau", number: 17,
        title: "La clau de sol",
        summary: "El dibuix que diu on és el sol",
        minutes: 3,
        steps: [
            .look(text: "El dibuix que hi ha al començament de les ratlles és la clau de sol. Diu quina nota va a cada ratlla.",
                  picture: .staff(Score())),
            .look(text: "El cargol de la clau envolta la segona ratlla. La nota que s'escriu sobre aquesta ratlla és el sol: per això es diu clau de sol.",
                  picture: .staff(Score(tones: tones([G]), names: true))),
            .listen(text: "Així sona el sol. El toques amb el dit 5.", tones: [long(G, 2)], bpm: 60,
                    keyboard: keyboard(Score(tones: tones([G]), names: true))),
            read("Toca el sol escrit. Tres vegades.", tones([G, G, G]), rounds: 1, names: true),
            .look(text: "Des del sol es troben les altres. Cada pas cap avall, de ratlla a espai o d'espai a ratlla, és una tecla blanca cap a l'esquerra: el fa i després el mi.",
                  picture: .staff(Score(tones: tones([G, F, E]), names: true))),
            read("Baixa del sol al mi i torna a pujar.", tones([G, F, E, F, G]), names: true),
        ]
    )

    // 18
    static let doReMiEscrits = Lesson(
        id: "3-doremi", number: 18,
        title: "Do, re i mi escrits",
        summary: "Les tres notes de més avall",
        minutes: 4,
        steps: [
            .look(text: "El do del mig queda per sota de les cinc ratlles i porta una ratlleta pròpia. El re penja de la primera ratlla. El mi és sobre la primera ratlla.",
                  picture: .staff(Score(tones: tones([C, D, E]), names: true))),
            .listen(text: "Do, re, mi. Mira com pugen a mesura que sonen.", tones: tones([C, D, E]), bpm: 66,
                    keyboard: keyboard(Score(tones: tones([C, D, E]), names: true))),
            read("Toca do, re, mi mirant les notes escrites.", tones([C, D, E]), names: true),
            read("Ara sense els noms. Mira on és cada nota.", tones([C, D, E, D, C])),
            read("I desordenades.", tones([E, C, D, E, C])),
        ]
    )

    // 19
    static let faSolEscrits = Lesson(
        id: "3-fasol", number: 19,
        title: "Fa i sol escrits",
        summary: "Les cinc notes, de do a sol",
        minutes: 4,
        steps: [
            .look(text: "El fa s'escriu al primer espai, entre la primera ratlla i la segona. El sol, ja ho saps, sobre la segona ratlla.",
                  picture: .staff(Score(tones: tones([F, G]), names: true))),
            .listen(text: "Les cinc notes, escrites i tocades.", tones: tones([C, D, E, F, G]), bpm: 72,
                    keyboard: keyboard(Score(tones: tones([C, D, E, F, G]), names: true))),
            read("Mi, fa, sol, fa, mi.", tones([E, F, G, F, E]), names: true),
            read("Sense noms: de do a sol.", tones([C, D, E, F, G])),
            read("I barrejades. No corris.", tones([G, E, F, D, C])),
        ]
    )

    // 20
    static let dibuix = Lesson(
        id: "3-dibuix", number: 20,
        title: "Pujar, baixar i repetir",
        summary: "Llegir el dibuix, no els noms",
        minutes: 5,
        steps: [
            .look(text: "No cal dir el nom de cada nota. Mira el dibuix: si la següent és un graó més amunt, toca el dit següent; si és un graó més avall, l'anterior; si és a la mateixa altura, repeteix.",
                  picture: .staff(Score(tones: tones([E, E, F, G])))),
            read("Comença en el mi, amb el dit 3, i segueix el dibuix. La reconeixeràs.", odaA, rounds: 1),
            .look(text: "De vegades la nota salta: de ratlla a ratlla, o d'espai a espai. Llavors et saltes una tecla i un dit.",
                  picture: .staff(Score(tones: tones([C, E, G])))),
            read("De ratlla en ratlla: dits 1, 3 i 5.", tones([C, E, G, E, C])),
            read("D'espai en espai, i acaba en el mi.", tones([D, F, D, F, E])),
            read("Passos i salts barrejats.", tones([C, D, E, C, E, G, F, D, C]), rounds: 1),
        ]
    )

    // 21
    private static let figuresExemple: [Tone] = tones([E, E]) + [long(E, 2), long(E, 4)]
    private static let figuresBarreja: [Tone] = tones([C, C]) + pair(D, D) + tones([E]) + [Tone(midi: E), .rest(), long(C, 2)]

    static let figures = Lesson(
        id: "3-figures", number: 21,
        title: "Llargues i curtes, escrites",
        summary: "La forma de la nota diu quant dura",
        minutes: 5,
        steps: [
            .look(text: "La forma de la nota diu quant dura. Negra i amb pal, un cop: és la negra. Blanca i amb pal, dos cops: la blanca. Blanca i sense pal, quatre cops: la rodona.",
                  picture: .staff(Score(tones: [Tone(midi: E), long(E, 2), long(E, 4)], counts: true))),
            .listen(text: "Dues negres, una blanca i una rodona.", tones: figuresExemple, bpm: 63,
                    keyboard: keyboard(Score(tones: figuresExemple, counts: true)), pulse: true),
            .rhythm(text: "Toca-ho llegint. Sota cada nota, un punt per cop: s'encenen amb el pols.", tones: figuresExemple, bpm: 63, rounds: 2,
                    keyboard: keyboard(Score(tones: figuresExemple, counts: true))),
            .look(text: "La que porta un ganxo al pal dura mig cop: és la corxera. Dues corxeres fan un cop.",
                  picture: .staff(Score(tones: pair(E, E) + tones([E]), counts: true))),
            .look(text: "I el silenci d'un cop s'escriu amb aquest senyal.",
                  picture: .staff(Score(tones: [Tone(midi: E), .rest(), Tone(midi: E), .rest()], counts: true))),
            .rhythm(text: "Tot junt, i sense els punts.", tones: figuresBarreja, bpm: 63, rounds: 2,
                    keyboard: keyboard(Score(tones: figuresBarreja))),
        ]
    )

    // 22
    private static let compasA: [Tone] = tones([C, D, E, F]) + [long(G, 2), long(E, 2)] + tones([F, F, E, E]) + [long(D, 2), long(C, 2)]
    /// El ritme de `compasA`, tot amb el do: per escoltar el clic sense haver de llegir.
    /// Els dos primers compassos, tot amb el do: només el ritme, quatre negres i dues blanques.
    private static let compasRitme: [Tone] = compasA.prefix(6).map { Tone(midi: C, beats: $0.beats) }
    private static let compasB: [Tone] = [long(E, 2), long(G, 2)] + tones([F, E]) + [long(D, 2)] + tones([C, D, E, F]) + [long(E, 4)]

    static let compas = Lesson(
        id: "3-compas", number: 22,
        title: "El compàs",
        summary: "Les ratlles verticals i els dos quatres",
        minutes: 7,
        steps: [
            .look(text: "Les ratlles verticals parteixen la música en compassos. Al començament hi ha dos quatres: el de dalt diu que a cada compàs hi caben quatre cops, i el de baix, que cada cop és una negra.",
                  picture: .staff(Score(tones: Array(compasA.prefix(6)), bars: true, ends: false))),
            .look(text: "Per comptar, torna a començar a cada ratlla vertical: u, dos, tres, quatre. La ratlla doble del final vol dir que s'ha acabat.",
                  picture: .staff(Score(tones: compasA, bars: true))),
            .listen(text: "Segueix-la amb la vista mentre sona.", tones: compasA, bpm: 69,
                    keyboard: keyboard(Score(tones: compasA, bars: true)), pulse: true),
            read("Abans del pols, només les notes, sense pressa.", compasA, rounds: 1, bars: true),
            .rhythm(text: "Ara només el ritme, tot amb el do. No pensis en les notes: fes que cada do caigui just amb el pols. Les blanques duren dos cops.",
                    tones: compasRitme, bpm: 66, rounds: 1,
                    keyboard: keyboard(Score(tones: compasRitme, counts: true, bars: true, ends: false))),
            .rhythm(text: "El mateix ritme, ara amb les notes. Sota cada nota s'encén un punt a cada cop: canvia de nota quan s'encén el primer punt de la següent.",
                    tones: Array(compasA.prefix(6)), bpm: 66, rounds: 1,
                    keyboard: keyboard(Score(tones: Array(compasA.prefix(6)), counts: true, bars: true, ends: false))),
            .rhythm(text: "Ara sencera. Les blanques s'aguanten fins que s'han encès els dos punts.", tones: compasA, bpm: 66, rounds: 1,
                    keyboard: keyboard(Score(tones: compasA, counts: true, bars: true))),
            read("Aquesta no l'has sentida. Primer només les notes.", compasB, rounds: 1, bars: true),
            .rhythm(text: "Ara amb el pols.", tones: compasB, bpm: 66, rounds: 1,
                    keyboard: keyboard(Score(tones: compasB, counts: true, bars: true))),
        ]
    )

    // 23
    private static let novaA: [Tone] = tones([E, F, G, E]) + [long(F, 2), long(D, 2)] + tones([E, D, C, D]) + [long(E, 2), long(C, 2)]
    private static let novaB: [Tone] = tones([G, E, F, D]) + tones([E, C]) + [long(D, 2)] + tones([G, E, F, D]) + tones([E, D]) + [long(C, 2)]

    static let melodiaNova = Lesson(
        id: "3-nova", number: 23,
        title: "Una melodia que no has sentit mai",
        summary: "Llegir sense escoltar abans",
        minutes: 6,
        steps: [
            .look(text: "Ara una melodia que no has sentit mai. Abans de tocar, mira-la: on comença, on puja, on baixa i on hi ha notes llargues.",
                  picture: .staff(Score(tones: novaA, bars: true))),
            read("Primer només les notes, sense pols. Comença en el mi.", novaA, rounds: 1, bars: true),
            .rhythm(text: "Ara amb el pols, comptant.", tones: novaA, bpm: 63, rounds: 1,
                    keyboard: keyboard(Score(tones: novaA, counts: true, bars: true))),
            .listen(text: "Escolta-la: era així?", tones: novaA, bpm: 76,
                    keyboard: keyboard(Score(tones: novaA, bars: true)), pulse: true),
            .look(text: "Una altra. Mira-la sencera abans de començar: comença en el sol, amb el dit 5.",
                  picture: .staff(Score(tones: novaB, bars: true))),
            .rhythm(text: "Directament amb el pols.", tones: novaB, bpm: 63, rounds: 1,
                    keyboard: keyboard(Score(tones: novaB, bars: true))),
        ]
    )

    // 24
    private static let llunaA: [Tone] = tones([C, C, C, D]) + [long(E, 2), long(D, 2)]
    private static let llunaB: [Tone] = tones([C, E, D, D]) + [long(C, 4)]
    private static let llunaTota: [Tone] = llunaA + llunaB

    static let lluna = Lesson(
        id: "3-lluna", number: 24,
        title: "Au clair de la lune",
        summary: "Una peça llegida, sense sentir-la abans",
        minutes: 8,
        steps: [
            .look(text: "La peça d'aquesta etapa no l'escoltaràs abans: la llegiràs. És el començament d'Au clair de la lune, una cançó francesa molt antiga.",
                  picture: .staff(Score(tones: llunaTota, bars: true))),
            read("Els dos primers compassos, només les notes.", llunaA, bars: true, ends: false),
            read("Els dos últims.", llunaB, bars: true),
            .rhythm(text: "Ara sencera, amb el pols.", tones: llunaTota, bpm: 66, rounds: 2,
                    keyboard: keyboard(Score(tones: llunaTota, counts: true, bars: true))),
            .listen(text: "Escolta-la. Ho has llegit bé?", tones: llunaTota, bpm: 84,
                    keyboard: keyboard(Score(tones: llunaTota, bars: true)), pulse: true),
            .rhythm(text: "On es torna a començar: el final i, tot seguit, el principi. Aguanta el do llarg els quatre cops.", tones: llunaB + llunaA, bpm: 66, rounds: 2,
                    keyboard: keyboard(Score(tones: llunaB + llunaA, counts: true, bars: true, ends: false))),
            .rhythm(text: "Per acabar, dues vegades seguides i una mica més de pressa. Els dos punts del final volen dir que es torna a començar.", tones: llunaTota + llunaTota, bpm: 76, rounds: 1,
                    keyboard: keyboard(Score(tones: llunaTota, bars: true, repeats: true))),
        ],
        isPiece: true
    )

    // MARK: Etapa 4 · La mà esquerra

    private static let lC = 48, lD = 50, lE = 52, lF = 53, lG = 55

    /// Els dits de la mà esquerra: el petit al do greu i el polze al sol, al revés que la dreta.
    private static let leftFingers: [Int: Int] = [lC: 5, lD: 4, lE: 3, lF: 2, lG: 1]
    private static let leftNames: [Int: String] = [lC: "do", lD: "re", lE: "mi", lF: "fa", lG: "sol"]
    private static let leftNamed = Keyboard(low: 48, high: 59, marked: [lC, lD, lE, lF, lG], names: leftNames, fingers: leftFingers)
    private static let leftPlain = Keyboard(low: 48, high: 59, marked: [lC, lD, lE, lF, lG], fingers: leftFingers)
    /// Les dues mans col·locades: la dreta sobre el do del mig i l'esquerra una octava més avall.
    private static let bothHands = Keyboard(
        low: 48, high: 67,
        marked: [lC, lD, lE, lF, lG, C, D, E, F, G],
        fingers: leftFingers.merging([C: 1, D: 2, E: 3, F: 4, G: 5]) { $1 }
    )

    private static func leftKeyboard(_ score: Score) -> Keyboard {
        var keyboard = score.names ? leftNamed : leftPlain
        keyboard.score = score
        return keyboard
    }

    private static func handsKeyboard(_ score: Score) -> Keyboard {
        var keyboard = bothHands
        keyboard.score = score
        return keyboard
    }

    /// La mateixa melodia, una octava més greu.
    private static func down(_ tones: [Tone]) -> [Tone] {
        tones.map { Tone(midi: $0.midi - 12, beats: $0.beats, rest: $0.rest) }
    }

    /// Notes amb el seu lloc exacte: a la mà esquerra importa quina octava, no només quina nota.
    private static func exactGoals(_ midis: [Int], keys: Bool = true) -> [Goal] {
        midis.map { Goal(accept: .exact($0), label: Music.name($0), key: keys ? $0 : nil) }
    }

    /// Tocar llegint, sense pols, amb la mà esquerra (clau de fa) o amb les dues (els dos pentagrames).
    private static func readHands(_ text: String, _ tones: [Tone], rounds: Int = 2, names: Bool = false,
                                  bars: Bool = false, both: Bool = false) -> Step {
        let score = Score(tones: tones, clef: true, names: names, bars: bars, bass: !both, grand: both)
        let keyboard = both ? handsKeyboard(score) : leftKeyboard(score)
        let goals = exactGoals(tones.map(\.midi), keys: names)
        return .play(text: text, goals: goals, rounds: rounds, keyboard: keyboard, distinct: false)
    }

    static let stage4 = Stage(
        id: 4,
        title: "La mà esquerra",
        summary: "Els mateixos dits al revés, la clau de fa i passar d'una mà a l'altra",
        lessons: [esquerra, esquerraDosSol, clauDeFa, esquerraLlargues, esquerraMelodia, canviarDeMa, duesClaus, odaDuesMans]
    )

    // 25
    static let esquerra = Lesson(
        id: "4-esquerra", number: 25,
        title: "La mà esquerra",
        summary: "Els mateixos dits, però al revés",
        minutes: 3,
        steps: [
            .look(text: "La mà esquerra té els mateixos dits numerats: el polze és l'1 i el petit el 5. Però sobre el teclat van al revés: el petit queda a l'esquerra i el polze a la dreta.",
                  picture: .symbol("hand.raised.fingers.spread.fill")),
            .look(text: "Posa el petit (dit 5) de la mà esquerra sobre el do anterior al do del mig. De l'un a l'altre hi ha vuit tecles blanques, comptant-hi tots dos: aquest camí fins a la nota del mateix nom es diu una octava. Després, un dit a cada tecla blanca. El polze (dit 1) queda sobre el sol.",
                  picture: .keyboard(leftNamed)),
            .listen(text: "Aquestes són les cinc notes de la mà esquerra. Són les mateixes que a la dreta, però més greus.",
                    tones: tones([lC, lD, lE, lF, lG]), bpm: 72, keyboard: leftNamed),
            .play("Sense moure la mà de lloc, toca amb el dit que et demano.",
                  [Goal(accept: .exact(lC), label: "dit 5", key: lC), Goal(accept: .exact(lE), label: "dit 3", key: lE), Goal(accept: .exact(lG), label: "dit 1", key: lG)],
                  rounds: 2, keyboard: Keyboard(low: 48, high: 59, fingers: leftFingers)),
            .play("Ara els dos que falten.",
                  [Goal(accept: .exact(lD), label: "dit 4", key: lD), Goal(accept: .exact(lF), label: "dit 2", key: lF)],
                  rounds: 2, keyboard: Keyboard(low: 48, high: 59, fingers: leftFingers)),
        ]
    )

    // 26
    static let esquerraDosSol = Lesson(
        id: "4-dosol", number: 26,
        title: "Do a sol amb l'esquerra",
        summary: "Pujar i baixar amb els dits 5, 4, 3, 2 i 1",
        minutes: 4,
        steps: [
            .look(text: "Amb la mà esquerra pugem igual que amb la dreta, però comptant els dits al revés: 5, 4, 3, 2, 1. Les notes són les mateixes, una octava més greu.",
                  picture: .keyboard(leftNamed)),
            .listen(text: "Do, re, mi, fa, sol.", tones: tones([lC, lD, lE, lF, lG]), bpm: 72, keyboard: leftNamed),
            .play("Puja de do a sol: dits 5, 4, 3, 2 i 1.", exactGoals([lC, lD, lE, lF, lG]), rounds: 2, keyboard: leftNamed),
            .play("Baixa de sol a do: dits 1, 2, 3, 4 i 5.", exactGoals([lG, lF, lE, lD, lC]), rounds: 2, keyboard: leftNamed),
            .listen(text: "Pujar i baixar d'una tirada.", tones: tones([lC, lD, lE, lF, lG, lF, lE, lD, lC]), bpm: 80, keyboard: leftNamed),
            .play("Puja i baixa sense aturar-te.", exactGoals([lC, lD, lE, lF, lG, lF, lE, lD, lC]), rounds: 2, keyboard: leftNamed),
        ]
    )

    // 27
    static let clauDeFa = Lesson(
        id: "4-clau-fa", number: 27,
        title: "La clau de fa",
        summary: "La clau de la mà esquerra",
        minutes: 4,
        steps: [
            .look(text: "La música de la mà esquerra s'escriu sovint amb una altra clau: la clau de fa. Els dos punts envolten la quarta ratlla, i aquesta és la ratlla del fa.",
                  picture: .staff(Score(tones: tones([lF]), names: true, bass: true))),
            .look(text: "Aquí les ratlles tenen uns altres noms que en clau de sol, però les notes pugen igual: com més amunt, més aguda. Aquestes són les cinc notes de la mà esquerra.",
                  picture: .staff(Score(tones: tones([lC, lD, lE, lF, lG]), names: true, bass: true))),
            .listen(text: "Mira-les mentre sonen.", tones: tones([lC, lD, lE, lF, lG]), bpm: 66,
                    keyboard: leftKeyboard(Score(tones: tones([lC, lD, lE, lF, lG]), names: true, bass: true))),
            readHands("Toca-les mirant la partitura. A sota hi ha el nom de cada una.", [lC, lD, lE, lF, lG].map { Tone(midi: $0) }, names: true),
            readHands("Ara sense els noms: del sol cap avall.", [lG, lF, lE, lD, lC].map { Tone(midi: $0) }),
            readHands("I desordenades. Mira on és cada nota.", [lE, lC, lD, lG, lF].map { Tone(midi: $0) }),
        ]
    )

    // 28
    private static let baseA: [Tone] = [long(lC, 4), long(lG, 4)]
    private static let baseBlanques: [Tone] = [long(lC, 2), long(lG, 2)]
    private static let baseB: [Tone] = [long(lC, 2), long(lG, 2), long(lC, 2), Tone(midi: lF), Tone(midi: lE)]

    static let esquerraLlargues = Lesson(
        id: "4-llargues", number: 28,
        title: "Notes llargues a l'esquerra",
        summary: "La mà esquerra fa de base",
        minutes: 5,
        steps: [
            .look(text: "Sovint la mà esquerra toca notes llargues, que fan de base mentre la dreta fa la melodia. S'aguanten la tecla i es compta fins que els punts de sota s'han encès tots.",
                  picture: .staff(Score(tones: baseA, counts: true, bass: true))),
            .listen(text: "Dues rodones: un do de quatre cops i un sol de quatre cops.", tones: baseA, bpm: 66,
                    keyboard: leftKeyboard(Score(tones: baseA, counts: true, bass: true)), pulse: true),
            .rhythm(text: "Toca el do i aguanta'l quatre cops. Després, el sol.", tones: baseA, bpm: 66, rounds: 2,
                    keyboard: leftKeyboard(Score(tones: baseA, counts: true, bass: true))),
            .listen(text: "Ara amb tres blanques i dues negres que baixen al final.", tones: baseB, bpm: 66,
                    keyboard: leftKeyboard(Score(tones: baseB, counts: true, bass: true)), pulse: true),
            .rhythm(text: "Primer, només un do i un sol de dos cops cadascun.", tones: baseBlanques, bpm: 66, rounds: 2,
                    keyboard: leftKeyboard(Score(tones: baseBlanques, counts: true, bass: true))),
            .rhythm(text: "Ara tot: do i sol, de dos cops cadascun; un altre do; i després fa i mi d'un cop.", tones: baseB, bpm: 66, rounds: 2,
                    keyboard: leftKeyboard(Score(tones: baseB, counts: true, bass: true))),
            .rhythm(text: "Ara sense els punts: només amb el que veus escrit.", tones: baseB, bpm: 66, rounds: 1,
                    keyboard: leftKeyboard(Score(tones: baseB, bass: true))),
        ]
    )

    // 29
    private static let odaLowA = down(odaA), odaLowB = down(odaB), odaLowD = down(odaD)

    static let esquerraMelodia = Lesson(
        id: "4-melodia", number: 29,
        title: "Una melodia amb l'esquerra",
        summary: "L'Oda a l'alegria, una octava més greu",
        minutes: 6,
        steps: [
            .look(text: "Ja coneixes l'Oda a l'alegria. Aquesta vegada la toques amb la mà esquerra, una octava més greu. Comença pel mi, amb el dit 3.",
                  picture: .staff(Score(tones: odaLowA, bass: true))),
            .listen(text: "Primer tros.", tones: odaLowA, bpm: 80, keyboard: leftKeyboard(Score(tones: odaLowA, bass: true))),
            readHands("Toca el primer tros.", odaLowA, rounds: 2),
            .look(text: "Al segon tros hi ha una nota amb un punt al costat. El punt allarga la nota la meitat: aquesta dura un cop i mig, i la de després, que porta una cua, només mig. Aquí només es toquen les notes, sense pols.",
                  picture: .staff(Score(tones: odaLowB, counts: true, bass: true))),
            .listen(text: "Segon tros. Comença en el do, amb el dit 5.", tones: odaLowB, bpm: 80, keyboard: leftKeyboard(Score(tones: odaLowB, bass: true))),
            readHands("Toca el segon tros.", odaLowB, rounds: 2),
            readHands("Els dos trossos seguits, sense pressa.", odaLowA + odaLowB, rounds: 1),
        ]
    )

    // 30
    private static let changeA: [Int] = [E, D, C, lG, lF, lE]
    private static let changeB: [Int] = [lE, lF, lG, C, D, E]
    private static let changeC: [Int] = [C, lC, D, lD, E, lE]

    static let canviarDeMa = Lesson(
        id: "4-canviar", number: 30,
        title: "Canviar de mà",
        summary: "Una nota amb la dreta, la següent amb l'esquerra",
        minutes: 6,
        steps: [
            .look(text: "Quan la música té dues claus, la dreta toca les notes del pentagrama de dalt (clau de sol) i l'esquerra les del de sota (clau de fa). Els dos pentagrames es llegeixen alhora.",
                  picture: .staff(Score(tones: tones(changeA), grand: true))),
            .look(text: "Posa les dues mans: la dreta amb el polze sobre el do del mig i l'esquerra amb el petit sobre el do que queda una octava més avall.",
                  picture: .keyboard(bothHands)),
            .listen(text: "Baixa de mi a mi: la dreta fa les tres primeres i l'esquerra continua.", tones: tones(changeA), bpm: 66,
                    keyboard: handsKeyboard(Score(tones: tones(changeA), grand: true))),
            readHands("Toca-les. Les tres primeres amb la dreta i les altres tres amb l'esquerra.", tones(changeA), rounds: 2, both: true),
            readHands("Ara a l'inrevés: primer l'esquerra, després la dreta.", tones(changeB), rounds: 2, both: true),
            readHands("Una nota a cada mà, alternant.", tones(changeC), rounds: 2, both: true),
        ]
    )

    // 31
    private static let claus1: [Int] = [lC, lE, lG, C, E, G]
    private static let claus2: [Int] = [G, E, C, lG, lE, lC]
    private static let claus3: [Int] = [E, lG, D, lF, C, lE]
    private static let claus4: [Int] = [C, E, G, E, lG, lE, lC, lE]

    static let duesClaus = Lesson(
        id: "4-claus", number: 31,
        title: "Llegir les dues claus",
        summary: "El pentagrama de dalt i el de sota",
        minutes: 6,
        steps: [
            .look(text: "Com més amunt s'escriu una nota, més aguda sona, passi o no d'un pentagrama a l'altre. Les notes del pentagrama de sota són més greus que les del de dalt.",
                  picture: .staff(Score(tones: tones(claus1), grand: true))),
            .look(text: "El do del mig és el pont entre les dues claus. S'escriu amb una ratlleta pròpia, just sota el pentagrama de dalt, i normalment el toca la dreta.",
                  picture: .staff(Score(tones: tones([lG, C]), names: true, grand: true))),
            readHands("Toca-les mirant on són escrites. A sota hi ha el nom.", tones(claus1), rounds: 2, names: true, both: true),
            readHands("Ara a l'inrevés, i sense els noms.", tones(claus2), rounds: 2, both: true),
            readHands("Barrejades: mira a quin pentagrama és cada nota.", tones(claus3), rounds: 2, both: true),
            readHands("Una de més llarga.", tones(claus4), rounds: 1, both: true),
        ]
    )

    // 32
    private static let odaMix: [Tone] = odaA + odaLowB + odaA + odaLowD

    static let odaDuesMans = Lesson(
        id: "4-oda", number: 32,
        title: "Oda a l'alegria, mà amb mà",
        summary: "Una frase amb cada mà",
        minutes: 8,
        steps: [
            .look(text: "L'Oda a l'alegria, un cop més. Ara passa d'una mà a l'altra: la dreta fa la primera frase i la tercera, i l'esquerra, la segona i la quarta, que acaba en el do. Mira on és escrita cada una.",
                  picture: .staff(Score(tones: odaMix, bars: true, grand: true))),
            .listen(text: "Escolta-la sencera.", tones: odaMix, bpm: 92,
                    keyboard: handsKeyboard(Score(tones: odaMix, bars: true, grand: true))),
            readHands("Primer tros: la dreta, a dalt.", odaA, rounds: 2, both: true),
            readHands("Segon tros: ara l'esquerra, a sota.", odaLowB, rounds: 2, both: true),
            readHands("El tercer tros és igual que el primer: torna-hi amb la dreta.", odaA, rounds: 1, both: true),
            readHands("El quart, amb l'esquerra. S'assembla al segon, però acaba en el do.", odaLowD, rounds: 2, both: true),
            readHands("Ara tota sencera, passant d'una mà a l'altra.", odaMix, rounds: 1, bars: true, both: true),
        ],
        isPiece: true
    )

    // MARK: Etapa 5 · Les dues mans

    static let stage5 = Stage(
        id: 5,
        title: "Les dues mans",
        summary: "Baix i melodia, mans juntes",
        lessons: [notaDeSota, canviarSota, mansAlhora, contrari, odaAcompanyada]
    )

    /// Una nota de l'esquerra que dura un compàs sencer i sona sola el primer cop; la dreta toca als cops 2, 3 i 4.
    private static func underneath(_ bass: Int, _ melody: [Int]) -> [Tone] {
        [Tone(midi: bass, beats: 1, hold: 4)] + tones(melody)
    }

    private static func handsRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, counts: Bool = true) -> Step {
        .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds,
                keyboard: handsKeyboard(Score(tones: tones, counts: counts, bars: true, grand: true)))
    }

    // 33
    private static let sotaA = underneath(lC, [E, F, G])
    private static let sotaB = underneath(lG, [F, E, D])
    private static let sotaC = underneath(lC, [E, D, C])
    private static let sota = sotaA + sotaB + sotaC

    static let notaDeSota = Lesson(
        id: "5-sota", number: 33,
        title: "Una nota llarga a sota",
        summary: "L'esquerra aguanta, la dreta canta",
        minutes: 7,
        steps: [
            .look(text: "Fins ara, les mans tocaven per torns. Ara toquen juntes: l'esquerra fa una nota llarga i l'aguanta, i a sobre la dreta fa la melodia.",
                  picture: .staff(Score(tones: sotaA, bars: true, grand: true))),
            .look(text: "La nota de sota sona sola al primer cop. Mentre l'aguantes, la dreta toca als cops 2, 3 i 4. Per això a dalt, al primer cop, hi ha un silenci.",
                  picture: .staff(Score(tones: sotaA, counts: true, bars: true, grand: true))),
            .look(text: "Posa les dues mans: la dreta amb el polze sobre el do del mig i l'esquerra amb el petit sobre el do greu.",
                  picture: .keyboard(bothHands)),
            .listen(text: "Escolta: el do de sota i, mentre encara sona, mi, fa i sol a dalt.", tones: sotaA, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: sotaA, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el do amb el dit 5 de l'esquerra i no l'aixequis. Als cops 2, 3 i 4, la dreta: mi, fa i sol.", sotaA),
            .listen(text: "Ara la nota de sota és el sol, amb el polze de l'esquerra. A dalt, fa, mi i re.", tones: sotaB, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: sotaB, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el sol amb el polze de l'esquerra i aguanta'l. La dreta: fa, mi i re.", sotaB),
            .listen(text: "Tres compassos seguits. L'últim torna al do i la melodia baixa fins al do del mig.", tones: sota, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: sota, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca els tres compassos. A cada un, primer la nota de sota i després les tres de dalt.", sota),
            handsRhythm("Ara sense els punts: només amb el que veus escrit.", sota, rounds: 1, counts: false),
        ]
    )

    // 34
    /// Una nota de l'esquerra de dos cops, sola al seu primer cop, i una nota de la dreta al segon.
    private static func half(_ bass: Int, _ melody: Int) -> [Tone] {
        [Tone(midi: bass, beats: 1, hold: 2), Tone(midi: melody)]
    }

    private static let canviA = half(lC, E) + half(lG, D)
    private static let canviB = half(lE, G) + half(lD, F)
    private static let canvi = canviA + canviB + sotaC

    static let canviarSota = Lesson(
        id: "5-canviar-sota", number: 34,
        title: "Canviar la nota de sota",
        summary: "L'esquerra canvia a mig compàs",
        minutes: 7,
        steps: [
            .look(text: "Ara la nota de sota dura dos cops en lloc de quatre: és una blanca. A cada compàs n'hi caben dues, i l'esquerra canvia de nota a mig compàs.",
                  picture: .staff(Score(tones: canviA, bars: true, grand: true))),
            .look(text: "L'esquerra toca als cops 1 i 3 i la dreta, als cops 2 i 4. Les mans es van alternant, però cada nota de sota s'aguanta mentre sona la de dalt.",
                  picture: .staff(Score(tones: canviA, counts: true, bars: true, grand: true))),
            .listen(text: "Escolta: do a sota i mi a dalt; després sol a sota i re a dalt.", tones: canviA, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: canviA, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el do amb el dit 5 i aguanta'l mentre la dreta fa el mi. Al cop 3, canvia al sol amb el polze, i la dreta fa el re.", canviA),
            .listen(text: "Ara l'esquerra fa mi i re, amb els dits 3 i 4. A dalt, sol i fa.", tones: canviB, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: canviB, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el mi de sota amb el dit 3 i, al cop 3, el re amb el dit 4. La dreta: sol i fa.", canviB),
            handsRhythm("Els dos compassos seguits. No aixequis la nota de sota fins que toqui la següent.", canviA + canviB),
            .listen(text: "Tot sencer. Acaba amb un compàs que ja coneixes: el do llarg a sota i mi, re i do a dalt.", tones: canvi, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: canvi, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca els tres compassos. L'esquerra canvia quatre vegades i a l'últim compàs s'hi queda.", canvi),
            handsRhythm("Ara sense els punts: només amb el que veus escrit.", canvi, rounds: 1, counts: false),
        ]
    )

    // 35
    /// La mateixa nota amb les dues mans alhora: la dreta al seu lloc i l'esquerra una octava més avall.
    private static func both(_ midi: Int, _ beats: Double = 1) -> Tone {
        Tone(midi: midi, beats: beats, also: midi - 12)
    }

    private static let juntsDo = [both(C), both(C), both(C), both(C)]
    private static let juntsTres = [both(C), both(D), both(E, 2)]
    private static let juntsPuja = [both(C), both(D), both(E), both(F), both(G, 4)]
    private static let juntsTot = [both(C), both(D), both(E), both(F), both(G), both(F), both(E), both(D), both(C, 4)]

    static let mansAlhora = Lesson(
        id: "5-alhora", number: 35,
        title: "Les dues mans alhora",
        summary: "La mateixa nota, al mateix moment",
        minutes: 8,
        steps: [
            .look(text: "Fins ara les mans no començaven mai al mateix moment. Ara sí: les dues toquen la mateixa nota alhora, cada una a la seva altura. S'escriuen una sobre l'altra.",
                  picture: .staff(Score(tones: [both(C, 4)], names: true, bars: true, grand: true))),
            .look(text: "Les mans, com sempre: la dreta amb el polze sobre el do del mig i l'esquerra amb el petit sobre el do greu.",
                  picture: .keyboard(bothHands)),
            .listen(text: "Escolta quatre dos. A cada cop sonen el do greu i el do del mig junts, com una sola nota més plena.", tones: juntsDo, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: juntsDo, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el do amb les dues mans alhora: el polze de la dreta i el petit de l'esquerra. Quatre vegades, una a cada cop.", juntsDo),
            .look(text: "Quan les dues mans pugen juntes, els dits no són els mateixos. La dreta fa do, re i mi amb els dits 1, 2 i 3; l'esquerra, amb el 5, el 4 i el 3.",
                  picture: .keyboard(bothHands)),
            .listen(text: "Do, re i mi amb les dues mans. El mi dura dos cops.", tones: juntsTres, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: juntsTres, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca do, re i mi amb les dues mans. Mira que els dos dits baixin al mateix moment.", juntsTres),
            .listen(text: "Ara les cinc notes pujant. El sol dura tot un compàs.", tones: juntsPuja, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: juntsPuja, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca de do a sol amb les dues mans. A dalt de tot, aguanta el sol quatre cops.", juntsPuja),
            .listen(text: "Pujar i tornar a baixar: tres compassos seguits.", tones: juntsTot, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: juntsTot, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca els tres compassos: puja fins al sol i torna al do, sempre amb les dues mans.", juntsTot),
            handsRhythm("Ara sense els punts: només amb el que veus escrit.", juntsTot, rounds: 1, counts: false),
        ]
    )

    // 36
    /// Una nota a cada mà, al mateix moment: la dreta a dalt i l'esquerra, a la seva altura.
    private static func mirror(_ right: Int, _ left: Int, _ beats: Double = 1) -> Tone {
        Tone(midi: right, beats: beats, also: left)
    }

    private static let polzes = [mirror(C, lG), mirror(C, lG), mirror(C, lG), mirror(C, lG)]
    private static let contrariTres = [mirror(C, lG), mirror(D, lF), mirror(E, lE, 2)]
    private static let contrariObre = [mirror(C, lG), mirror(D, lF), mirror(E, lE), mirror(F, lD), mirror(G, lC, 4)]
    private static let contrariTot = [mirror(C, lG), mirror(D, lF), mirror(E, lE), mirror(F, lD), mirror(G, lC),
                                      mirror(F, lD), mirror(E, lE), mirror(D, lF), mirror(C, lG, 4)]

    static let contrari = Lesson(
        id: "5-contrari", number: 36,
        title: "Moviment contrari",
        summary: "Una mà puja i l'altra baixa",
        minutes: 8,
        steps: [
            .look(text: "A la lliçó anterior les dues mans pujaven juntes. Ara cada una va cap al seu costat: la dreta puja i l'esquerra baixa. Se'n diu moviment contrari.",
                  picture: .staff(Score(tones: contrariTres, bars: true, grand: true))),
            .look(text: "El secret és als dits: les dues mans fan servir el mateix dit al mateix moment. Comencen els dos polzes, la dreta al do del mig i l'esquerra al sol.",
                  picture: .keyboard(bothHands)),
            .listen(text: "Escolta els dos polzes junts, quatre vegades: el do a dalt i el sol a sota.", tones: polzes, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: polzes, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el do i el sol alhora amb els dos polzes. Quatre vegades, una a cada cop.", polzes),
            .listen(text: "Ara dit 1, dit 2 i dit 3 a les dues mans. La dreta fa do, re i mi; l'esquerra, sol, fa i mi. Al final les dues arriben al mi.", tones: contrariTres, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: contrariTres, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca les tres notes amb les dues mans. Mira que baixin els dos dits iguals: 1 i 1, 2 i 2, 3 i 3.", contrariTres),
            .listen(text: "Les cinc notes: les mans s'obren fins que la dreta arriba al sol i l'esquerra al do greu. L'última dura tot un compàs.", tones: contrariObre, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: contrariObre, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca les cinc notes obrint les mans, fins al dit 5 de cada mà. Aguanta l'última quatre cops.", contrariObre),
            .listen(text: "Obrir i tornar a tancar: tres compassos que acaben als dos polzes, com han començat.", tones: contrariTot, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: contrariTot, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca els tres compassos: les mans s'obren fins als dits 5 i tornen als polzes.", contrariTot),
            handsRhythm("Ara sense els punts: només amb el que veus escrit.", contrariTot, rounds: 1, counts: false),
        ]
    )

    // 37
    /// Un compàs de melodia amb una nota de sota que comença alhora amb la primera i s'aguanta tot el compàs.
    private static func withBass(_ bass: Int, _ bar: [Tone], _ beats: Double = 4) -> [Tone] {
        var tones = bar
        tones[0].also = bass
        tones[0].alsoHold = beats
        return tones
    }

    private static let odaBaix1 = withBass(lC, Array(odaA.prefix(4))) + withBass(lG, Array(odaA.suffix(4)))
    private static let odaBaix2 = withBass(lC, Array(odaB.prefix(4))) + withBass(lG, Array(odaB.suffix(3)))
    /// L'últim compàs canvia a mig camí: sol a sota mentre el re, i do per acabar.
    private static let odaBaix4: [Tone] = withBass(lC, Array(odaD.prefix(4))) + [
        Tone(midi: D, beats: 1.5, also: lG, alsoHold: 2), Tone(midi: C, beats: 0.5), Tone(midi: C, beats: 2, also: lC),
    ]
    private static let odaBaixos: [Tone] = [long(lC, 4), long(lG, 4)]
    private static let odaAcompanyadaTota = odaBaix1 + odaBaix2 + odaBaix1 + odaBaix4

    static let odaAcompanyada = Lesson(
        id: "5-oda", number: 37,
        title: "L'Oda amb acompanyament",
        summary: "La melodia a dalt, do i sol a sota",
        minutes: 10,
        steps: [
            .look(text: "La peça de l'etapa és una vella coneguda: l'Oda a l'alegria. La dreta fa la melodia de sempre i l'esquerra l'acompanya amb una nota llarga a cada compàs.",
                  picture: .staff(Score(tones: odaBaix1, bars: true, grand: true))),
            .look(text: "A sota només hi ha dues notes: el do greu, amb el dit 5, i el sol, amb el polze. Al primer cop de cada compàs les dues mans toquen alhora; després l'esquerra aguanta i la dreta continua.",
                  picture: .keyboard(bothHands)),
            .listen(text: "Primer, només l'acompanyament del primer tros: do i sol. Cada nota dura un compàs sencer.", tones: odaBaixos, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: odaBaixos, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca només l'esquerra: do amb el dit 5 i sol amb el polze, i aguanta cada nota els quatre cops.", odaBaixos),
            .listen(text: "Ara el primer tros amb les dues mans: mi, mi, fa, sol a dalt sobre el do, i sol, fa, mi, re sobre el sol.", tones: odaBaix1, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: odaBaix1, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el primer tros. Les dues mans comencen juntes i l'esquerra no s'aixeca fins al compàs següent.", odaBaix1),
            .listen(text: "El segon tros: comença en el do, a dalt i a sota alhora, i acaba amb el re llarg sobre el sol.", tones: odaBaix2, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: odaBaix2, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el segon tros. Compte amb el mi amb punt: dura un cop i mig.", odaBaix2),
            .listen(text: "El final. A l'últim compàs l'esquerra canvia a mig camí: sol mentre sona el re, i do per acabar, amb les dues mans juntes.", tones: odaBaix4, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: odaBaix4, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca el final. L'últim do, amb les dues mans alhora, aguanta'l dos cops.", odaBaix4),
            .listen(text: "Tota sencera: el primer tros, el segon, el primer un altre cop i el final.", tones: odaAcompanyadaTota, bpm: 60,
                    keyboard: handsKeyboard(Score(tones: odaAcompanyadaTota, counts: true, bars: true, grand: true)), pulse: true),
            handsRhythm("Toca-la sencera, amb les dues mans.", odaAcompanyadaTota, rounds: 1),
            handsRhythm("Ara sense els punts: només amb el que veus escrit.", odaAcompanyadaTota, rounds: 1, counts: false),
        ],
        isPiece: true
    )

    // MARK: Etapa 6 · Tres cops i tecles negres

    static let stage6 = Stage(
        id: 6,
        title: "Tres cops i tecles negres",
        summary: "El compàs de tres per quatre, sostinguts i bemolls",
        lessons: [tresPerQuatre, sostingut, bemoll, becaire, valsNegre]
    )

    /// Una partitura en tres per quatre.
    private static func waltz(_ tones: [Tone], counts: Bool = true, names: Bool = false) -> Score {
        Score(tones: tones, names: names, counts: counts, bars: true, meter: 3)
    }

    // 38
    private static let tresDos: [Tone] = tones([C, C, C, C, C, C])
    private static let tresExemple: [Tone] = tones([C, E, G]) + [long(C, 3)]
    private static let tresPunt: [Tone] = [long(C, 2), Tone(midi: E), long(G, 3)]
    private static let valsA: [Tone] = tones([C, D, E]) + [long(F, 2), Tone(midi: E)] + tones([D, E, D]) + [long(C, 3)]
    private static let valsB: [Tone] = tones([E, F, G]) + [long(G, 2), Tone(midi: F)] + tones([E, D, E]) + [long(C, 3)]
    private static let vals = valsA + valsB

    static let tresPerQuatre = Lesson(
        id: "6-tres", number: 38,
        title: "Comptar de tres en tres",
        summary: "El compàs de tres per quatre",
        minutes: 7,
        steps: [
            .look(text: "Fins ara, a cada compàs hi cabien quatre cops. N'hi ha que només en tenen tres: el número de dalt és un 3. Es compta u, dos, tres; u, dos, tres. És el compàs dels valsos.",
                  picture: .staff(waltz(tresExemple, counts: false))),
            .listen(text: "Escolta el pols de tres. El primer cop de cada compàs sona més fort: u, dos, tres.", tones: tresDos, bpm: 66,
                    keyboard: keyboard(waltz(tresDos)), pulse: true),
            .rhythm(text: "Toca el do a cada cop. Abans, l'app compta tres cops, no quatre.", tones: tresDos, bpm: 66, rounds: 2,
                    keyboard: keyboard(waltz(tresDos, names: true))),
            .look(text: "Una blanca amb un punt al costat dura tres cops: els dos de la blanca i un més pel punt. Omple tot un compàs de tres.",
                  picture: .staff(waltz(tresPunt))),
            .listen(text: "Do de dos cops i mi d'un; després el sol amb punt, que s'aguanta tot el compàs.", tones: tresPunt, bpm: 66,
                    keyboard: keyboard(waltz(tresPunt, names: true)), pulse: true),
            .rhythm(text: "Toca-ho. El sol amb punt no l'aixequis fins que s'hagin encès els tres punts.", tones: tresPunt, bpm: 66, rounds: 2,
                    keyboard: keyboard(waltz(tresPunt, names: true))),
            .listen(text: "Un vals petit. Escolta el primer tros: puja de do a fa i torna a baixar fins al do.", tones: valsA, bpm: 66,
                    keyboard: keyboard(waltz(valsA)), pulse: true),
            .rhythm(text: "Toca el primer tros. A cada compàs, el primer cop és el fort.", tones: valsA, bpm: 66, rounds: 2,
                    keyboard: keyboard(waltz(valsA))),
            .listen(text: "El vals sencer. El segon tros comença al mi i puja fins al sol.", tones: vals, bpm: 66,
                    keyboard: keyboard(waltz(vals)), pulse: true),
            .rhythm(text: "Toca el vals sencer.", tones: vals, bpm: 66, rounds: 1, keyboard: keyboard(waltz(vals))),
            .rhythm(text: "Ara sense els punts: només amb el que veus escrit.", tones: vals, bpm: 66, rounds: 1,
                    keyboard: keyboard(waltz(vals, counts: false))),
        ]
    )

    // 39–41: les tecles negres a la partitura
    private static let Fs = 66, Eb = 63
    private static let mib = Tone(midi: Eb, flat: true)
    private static func mib(_ beats: Double) -> Tone { Tone(midi: Eb, beats: beats, flat: true) }

    /// La mà de sempre, amb un dit que va a una tecla negra.
    /// `neighbour`: la blanca del costat de la negra (el fa del fa♯), amb el nom escrit encara que no es toqui.
    private static func blackKeys(_ score: Score?, marked: [Int], fingers: [Int: Int], neighbour: Int? = nil, flats: Set<Int> = []) -> Keyboard {
        var names: [Int: String] = [:]
        for key in marked + (neighbour.map { [$0] } ?? []) where !Music.isBlack(key) { names[key] = Music.name(key) }
        var keyboard = Keyboard(marked: marked, names: score == nil || score?.names == true ? names : [:], fingers: fingers, flats: flats)
        keyboard.score = score
        return keyboard
    }

    private static let sharpMarked = [C, D, E, Fs, G]
    private static let sharpFingers = [C: 1, D: 2, E: 3, Fs: 4, G: 5]
    private static func sharpKeys(_ score: Score? = nil) -> Keyboard { blackKeys(score, marked: sharpMarked, fingers: sharpFingers, neighbour: F) }

    private static let flatMarked = [C, D, Eb, F, G]
    private static let flatFingers = [C: 1, D: 2, Eb: 3, F: 4, G: 5]
    private static func flatKeys(_ score: Score? = nil) -> Keyboard { blackKeys(score, marked: flatMarked, fingers: flatFingers, neighbour: E, flats: [3]) }

    private static let bothMarked = [C, D, Eb, E, F, Fs, G]
    private static let bothFingers = [C: 1, D: 2, Eb: 3, E: 3, F: 4, Fs: 4, G: 5]
    private static func bothKeys(_ score: Score? = nil) -> Keyboard { blackKeys(score, marked: bothMarked, fingers: bothFingers, flats: [3]) }

    private static func bars(_ tones: [Tone], counts: Bool = true, names: Bool = false) -> Score {
        Score(tones: tones, names: names, counts: counts, bars: true)
    }

    // 39
    private static let faFaSost: [Tone] = [Tone(midi: F), Tone(midi: Fs), Tone(midi: F), Tone(midi: Fs)]
    private static let sostA: [Tone] = tones([D, E, Fs, G]) + tones([Fs, G, Fs, E])
    private static let sostB: [Tone] = tones([D, E, Fs, D]) + [long(G, 4)]
    private static let sost = sostA + sostB

    static let sostingut = Lesson(
        id: "6-sostingut", number: 39,
        title: "El sostingut",
        summary: "La tecla negra de la dreta",
        minutes: 7,
        steps: [
            .look(text: "Les tecles negres també són notes, i prenen el nom d'una blanca del costat. La negra que hi ha just a la dreta del fa és el fa sostingut. Un sostingut puja la nota fins a la tecla més propera de la dreta.",
                  picture: .keyboard(sharpKeys())),
            .look(text: "A la partitura, el fa sostingut va al mateix lloc que el fa, amb aquest signe al davant: ♯.",
                  picture: .staff(Score(tones: [long(F, 2), long(Fs, 2)], names: true, bars: true))),
            .listen(text: "Escolta fa i fa sostingut, dues vegades. Són tan a prop que gairebé es toquen.", tones: faFaSost, bpm: 66,
                    keyboard: sharpKeys(bars(faFaSost, names: true)), pulse: true),
            .play("Toca el fa sostingut amb el dit 4. El dit s'avança una mica i puja a la tecla negra.",
                  [Goal(accept: .named(6), label: "fa♯", key: Fs)], rounds: 3, keyboard: sharpKeys()),
            .listen(text: "Re, mi, fa sostingut i sol. Amb el sostingut, el sol sona com si arribessis a casa.", tones: Array(sostA.prefix(4)), bpm: 66,
                    keyboard: sharpKeys(bars(Array(sostA.prefix(4)), names: true)), pulse: true),
            .rhythm(text: "Toca re, mi, fa sostingut i sol: dits 2, 3, 4 i 5.", tones: Array(sostA.prefix(4)), bpm: 66, rounds: 2,
                    keyboard: sharpKeys(bars(Array(sostA.prefix(4)), names: true))),
            .look(text: "Un sostingut val per tot el compàs: si el fa torna a sortir abans de la ratlla, també és sostingut, encara que no porti el signe.",
                  picture: .staff(Score(tones: sostA, names: true, bars: true))),
            .rhythm(text: "Els dos primers compassos. Al segon hi ha dos fa, i tots dos són sostinguts.", tones: sostA, bpm: 66, rounds: 2,
                    keyboard: sharpKeys(bars(sostA))),
            .listen(text: "Tota la melodia: quatre compassos que acaben al sol.", tones: sost, bpm: 66,
                    keyboard: sharpKeys(bars(sost)), pulse: true),
            .rhythm(text: "Toca-la sencera. Compta quins fa són sostinguts: tots.", tones: sost, bpm: 66, rounds: 1, keyboard: sharpKeys(bars(sost))),
            .rhythm(text: "Ara sense els punts: només amb el que veus escrit.", tones: sost, bpm: 66, rounds: 1, keyboard: sharpKeys(bars(sost, counts: false))),
        ]
    )

    // 40
    private static let majorMenor: [Tone] = tones([C, D]) + [long(E, 2)] + tones([C, D]) + [mib(2)]
    private static let bemA: [Tone] = tones([C, D]) + [mib(2), Tone(midi: D), long(C, 3)]
    private static let bemB: [Tone] = tones([C, D]) + [mib, Tone(midi: F)] + [long(G, 2), mib(2)]
    private static let bemC: [Tone] = [Tone(midi: F), mib, Tone(midi: D), mib, long(C, 4)]
    private static let bem = bemB + bemC

    static let bemoll = Lesson(
        id: "6-bemoll", number: 40,
        title: "El bemoll",
        summary: "La tecla negra de l'esquerra",
        minutes: 7,
        steps: [
            .look(text: "El bemoll fa el contrari: baixa la nota fins a la tecla més propera de l'esquerra. La negra que hi ha just a l'esquerra del mi és el mi bemoll.",
                  picture: .keyboard(flatKeys())),
            .look(text: "S'escriu al lloc del mi, amb aquest signe al davant: ♭. És la mateixa tecla que el re sostingut: una tecla negra té dos noms, i la partitura tria el que li va millor.",
                  picture: .staff(Score(tones: [long(E, 2), mib(2)], names: true, bars: true))),
            .listen(text: "Escolta do, re, mi i després do, re, mi bemoll. Amb el bemoll, la mateixa melodia sona més trista.", tones: majorMenor, bpm: 66,
                    keyboard: flatKeys(bars(majorMenor, names: true)), pulse: true),
            .play("Toca el mi bemoll amb el dit 3. El dit s'avança i puja a la tecla negra.",
                  [Goal(accept: .named(3), label: "mi♭", key: Eb)], rounds: 3, keyboard: flatKeys()),
            .listen(text: "Do, re, mi bemoll llarg, i tornar a baixar fins al do.", tones: bemA, bpm: 66,
                    keyboard: flatKeys(bars(bemA, names: true)), pulse: true),
            .rhythm(text: "Toca-ho: dits 1, 2 i 3, i tornar. El do del final dura tres cops.", tones: bemA, bpm: 66, rounds: 2,
                    keyboard: flatKeys(bars(bemA, names: true))),
            .listen(text: "Una melodia trista, en dos trossos. El primer puja fins al sol.", tones: bemB, bpm: 66,
                    keyboard: flatKeys(bars(bemB)), pulse: true),
            .rhythm(text: "Toca el primer tros. Tots els mi són bemolls: al segon compàs el signe es torna a escriure.", tones: bemB, bpm: 66, rounds: 2,
                    keyboard: flatKeys(bars(bemB))),
            .listen(text: "Sencera: el segon tros baixa a poc a poc fins al do.", tones: bem, bpm: 66,
                    keyboard: flatKeys(bars(bem)), pulse: true),
            .rhythm(text: "Toca-la sencera.", tones: bem, bpm: 66, rounds: 1, keyboard: flatKeys(bars(bem))),
            .rhythm(text: "Ara sense els punts: només amb el que veus escrit.", tones: bem, bpm: 66, rounds: 1, keyboard: flatKeys(bars(bem, counts: false))),
        ]
    )

    // 41
    /// Sense becaire: el bemoll val pels dos mi del primer compàs i s'acaba a la ratlla.
    private static let becRatlla: [Tone] = [mib, Tone(midi: D), mib, Tone(midi: C)] + [long(E, 2), long(C, 2)]
    private static let becA: [Tone] = [Tone(midi: C), Tone(midi: D), mib, Tone(midi: E)] + [long(F, 2), long(E, 2)]
    private static let becB: [Tone] = tones([G, Fs, F, E]) + [long(D, 2), long(C, 2)]
    private static let bec = becA + becB

    static let becaire = Lesson(
        id: "6-becaire", number: 41,
        title: "El becaire",
        summary: "Anul·lar un sostingut o un bemoll",
        minutes: 7,
        steps: [
            .look(text: "Un bemoll o un sostingut val fins a la ratlla de compàs. Si vols anul·lar-lo abans, dins del mateix compàs, la nota porta aquest signe: el becaire, ♮. Aquí, el primer mi és bemoll i el segon torna a ser el mi de sempre.",
                  picture: .staff(Score(tones: Array(becA.prefix(4)), names: true, bars: true, ends: false))),
            .look(text: "I si no hi ha cap becaire? Llavors el bemoll s'acaba tot sol a la ratlla. Els dos mi del primer compàs són bemolls; el del segon torna a ser el mi de sempre, encara que no porti cap signe.",
                  picture: .staff(Score(tones: becRatlla, names: true, bars: true))),
            .listen(text: "Escolta: do, re, mi bemoll, mi. El becaire anul·la el bemoll.", tones: becA, bpm: 66,
                    keyboard: bothKeys(bars(becA, names: true)), pulse: true),
            .rhythm(text: "Toca-ho. El dit 3 toca primer el mi bemoll i després el mi.", tones: becA, bpm: 66, rounds: 2,
                    keyboard: bothKeys(bars(becA, names: true))),
            .listen(text: "Ara amb el sostingut: sol, fa sostingut, fa i mi. El becaire anul·la el sostingut.", tones: becB, bpm: 66,
                    keyboard: bothKeys(bars(becB, names: true)), pulse: true),
            .rhythm(text: "Toca-ho. El dit 4 fa el fa sostingut i després el fa.", tones: becB, bpm: 66, rounds: 2,
                    keyboard: bothKeys(bars(becB, names: true))),
            .listen(text: "Tot seguit: puja amb el bemoll i baixa amb el sostingut.", tones: bec, bpm: 66,
                    keyboard: bothKeys(bars(bec)), pulse: true),
            .rhythm(text: "Toca els quatre compassos. Mira bé cada signe.", tones: bec, bpm: 66, rounds: 1, keyboard: bothKeys(bars(bec))),
            .rhythm(text: "Ara sense els punts: només amb el que veus escrit.", tones: bec, bpm: 66, rounds: 1, keyboard: bothKeys(bars(bec, counts: false))),
        ]
    )

    // 42
    /// Les dues mans sobre el teclat, amb els dits que van a les tecles negres.
    private static let valsHands: Keyboard = {
        var keyboard = bothHands
        keyboard.marked += [Eb, Fs]
        keyboard.fingers[Eb] = 3
        keyboard.fingers[Fs] = 4
        return keyboard
    }()

    private static func valsScore(_ tones: [Tone], counts: Bool = true) -> Score {
        Score(tones: tones, counts: counts, bars: true, grand: true, meter: 3)
    }

    private static func valsKeyboard(_ score: Score) -> Keyboard {
        var keyboard = valsHands
        keyboard.names = [:]
        keyboard.score = score
        return keyboard
    }

    private static func valsListen(_ text: String, _ tones: [Tone]) -> Step {
        .listen(text: text, tones: tones, bpm: 60, keyboard: valsKeyboard(valsScore(tones)), pulse: true)
    }

    private static func valsRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, counts: Bool = true) -> Step {
        .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds, keyboard: valsKeyboard(valsScore(tones, counts: counts)))
    }

    private static let negreDreta1: [Tone] = [Tone(midi: C), Tone(midi: D), mib, long(G, 2), mib]
    private static let negreBaixos: [Tone] = [long(lC, 3), long(lG, 3)]
    private static let negre1 = withBass(lC, [Tone(midi: C), Tone(midi: D), mib], 3) + withBass(lC, [long(G, 2), mib], 3)
    private static let negre2 = withBass(lG, [Tone(midi: F), mib, Tone(midi: D)], 3) + withBass(lC, [long(C, 3)], 3)
    private static let negreDreta3 = tones([E, F, Fs, G, Fs, F])
    private static let negre3 = withBass(lC, tones([E, F, Fs]), 3) + withBass(lG, tones([G, Fs, F]), 3)
    private static let negre4 = withBass(lG, [Tone(midi: E), mib, Tone(midi: D)], 3) + withBass(lC, [long(C, 3)], 3)
    private static let negreA = negre1 + negre2
    private static let negreB = negre3 + negre4
    private static let negreTot = negreA + negreB

    static let valsNegre = Lesson(
        id: "6-vals", number: 42,
        title: "Vals de les tecles negres",
        summary: "La peça de l'etapa, amb les dues mans",
        minutes: 10,
        steps: [
            .look(text: "La peça de l'etapa és un vals, i ho ajunta tot: els compassos de tres, el bemoll, el sostingut i el becaire. La dreta fa la melodia i l'esquerra, una nota llarga a cada compàs.",
                  picture: .staff(valsScore(negre1, counts: false))),
            .look(text: "Les mans van on sempre. A la dreta, el dit 3 fa el mi i el mi bemoll; el dit 4, el fa i el fa sostingut.",
                  picture: .keyboard(valsHands)),
            valsListen("Primer, només l'esquerra: el do greu i el sol. Cada nota omple tot un compàs de tres.", negreBaixos),
            valsRhythm("Toca l'esquerra: do amb el dit 5 i sol amb el polze. Aguanta cada nota els tres cops.", negreBaixos),
            valsListen("Ara la dreta sola: do, re, mi bemoll; sol i mi bemoll.", negreDreta1),
            valsRhythm("Toca la dreta. Els dos mi són bemolls: el dit 3 va a la tecla negra.", negreDreta1),
            valsListen("El mateix amb les dues mans. L'esquerra fa dos cops el do, un a cada compàs.", negre1),
            valsRhythm("Toca els dos compassos. Les mans comencen juntes; l'esquerra aguanta i la dreta continua.", negre1),
            valsListen("Els dos compassos següents: fa, mi bemoll, re sobre el sol, i el do llarg amb les dues mans.", negre2),
            valsRhythm("Toca'ls. Al segon compàs, els dos do s'aguanten tres cops.", negre2),
            valsRhythm("El primer tros sencer: quatre compassos.", negreA, rounds: 1),
            valsListen("El segon tros comença més clar, amb el mi sense bemoll. Primer la dreta sola: mi, fa, fa sostingut; i tornar, sol, fa sostingut, fa.", negreDreta3),
            valsRhythm("Toca la dreta. El dit 4 passa del fa a la tecla negra i, al segon compàs, torna a la blanca: hi ha un becaire.", negreDreta3),
            valsRhythm("Ara amb les dues mans: do a sota al primer compàs i sol al segon.", negre3),
            valsListen("El final: mi, mi bemoll, re, i el do llarg. A sota, sol i do.", negre4),
            valsRhythm("Toca el final. El primer mi és a la tecla blanca, i el segon és bemoll.", negre4),
            valsRhythm("El segon tros sencer.", negreB, rounds: 1),
            valsListen("El vals sencer: el primer tros, trist, i el segon, que puja i baixa per les tecles negres.", negreTot),
            valsRhythm("Toca'l sencer, amb les dues mans.", negreTot, rounds: 1),
            valsRhythm("Ara sense els punts: només amb el que veus escrit.", negreTot, rounds: 1, counts: false),
        ],
        isPiece: true
    )

    // MARK: Etapa 7 · Sortir dels cinc dits

    static let stage7 = Stage(
        id: 7,
        title: "Sortir dels cinc dits",
        summary: "El pas del polze i l'escala de do",
        lessons: [pasDelPolze, escalaPuja, escalaBaixa, escalaEsquerra, cim]
    )

    /// El do agut, una octava per sobre del do del mig.
    private static let highC = 72

    /// Els dits de l'escala de do amb la dreta: 1, 2, 3 i, després del pas del polze, 1, 2, 3, 4, 5.
    private static let scaleFingers = [C: 1, D: 2, E: 3, F: 1, G: 2, A: 3, B: 4, highC: 5]

    private static func scaleKeys(_ marked: [Int], _ score: Score? = nil) -> Keyboard {
        var keyboard = Keyboard(low: C, high: marked.contains(highC) ? highC : B, marked: marked,
                                fingers: scaleFingers.filter { marked.contains($0.key) })
        if score == nil || score?.names == true {
            for key in marked { keyboard.names[key] = Music.name(key) }
        }
        keyboard.score = score
        return keyboard
    }

    private static let passing = [C, D, E, F]
    private static let sixKeys = [C, D, E, F, G, A]
    private static let topKeys = [F, G, A, B, highC]
    private static let scaleNotes = [C, D, E, F, G, A, B, highC]

    private static func scaleListen(_ text: String, _ notes: [Tone], _ keys: [Int], names: Bool = false) -> Step {
        .listen(text: text, tones: notes, bpm: 60, keyboard: scaleKeys(keys, bars(notes, names: names)), pulse: true)
    }

    private static func scaleRhythm(_ text: String, _ notes: [Tone], _ keys: [Int], names: Bool = false, rounds: Int = 2, counts: Bool = true) -> Step {
        .rhythm(text: text, tones: notes, bpm: 60, rounds: rounds, keyboard: scaleKeys(keys, bars(notes, counts: counts, names: names)))
    }

    // 43
    private static let polzePuja = tones([C, D, E, F])
    private static let polzeBaixa = tones([F, E, D, C])
    private static let polzeVa = tones([C, D, E, F, E, F, E, F])
    private static let polzeSis = tones([C, D, E, F, G, A, G, F])
    private static let polzeTorna = tones([E, F, E, D]) + [long(C, 4)]
    private static let polzeTot = polzeSis + polzeTorna

    static let pasDelPolze = Lesson(
        id: "7-polze", number: 43,
        title: "El pas del polze",
        summary: "Anar més enllà del cinquè dit",
        minutes: 7,
        steps: [
            .look(text: "Amb els cinc dits quiets només arribes de do a sol. Per anar més amunt, el polze passa per sota: do, re i mi amb els dits 1, 2 i 3, i el fa, un altre cop amb el polze.",
                  picture: .keyboard(scaleKeys(passing))),
            .look(text: "Mentre el dit 3 encara toca el mi, el polze ja va per sota de la mà cap al fa. El colze i el canell no fan cap salt. L'app sent les notes, però no veu els dits: mira-te'ls tu.",
                  picture: .keyboard(scaleKeys([E, F]))),
            .play("Sense pols: mi amb el dit 3 i fa amb el polze, que passa per sota.",
                  [Goal(accept: .exact(E), label: "mi", key: E), Goal(accept: .exact(F), label: "fa", key: F)],
                  rounds: 3, keyboard: scaleKeys([E, F])),
            scaleListen("Escolta: do, re, mi, fa. No s'ha de sentir on passa el polze.", polzePuja, passing, names: true),
            scaleRhythm("Toca-ho amb els dits 1, 2, 3 i 1.", polzePuja, passing, names: true),
            .look(text: "Per tornar es fa al revés: amb el polze al fa, el dit 3 passa per sobre i va al mi. Després, el 2 i l'1.",
                  picture: .keyboard(scaleKeys(passing))),
            scaleRhythm("De baixada: fa, mi, re, do. Dits 1, 3, 2 i 1.", polzeBaixa, passing, names: true),
            scaleRhythm("Anar i tornar: al segon compàs, el polze i el dit 3 es creuen a cada nota.", polzeVa, passing),
            scaleListen("Ara, des del fa, la mà continua: sol amb el dit 2 i la amb el dit 3.", polzeSis, sixKeys, names: true),
            scaleRhythm("Toca-ho. Del la tornes al fa: dits 3, 2 i 1.", polzeSis, sixKeys, names: true),
            scaleListen("Tota sencera: puja fins al la i torna fins al do.", polzeTot, sixKeys),
            scaleRhythm("Toca-la sencera. Al tercer compàs els dits es creuen tres vegades abans de baixar.", polzeTot, sixKeys, rounds: 1),
            scaleRhythm("Ara sense els punts: només amb el que veus escrit.", polzeTot, sixKeys, rounds: 1, counts: false),
        ]
    )

    // 44
    private static let escalaDalt = tones([F, G, A, B]) + [long(highC, 4)]
    private static let escalaAmunt = tones(scaleNotes)
    private static let escalaAmuntLlarga = escalaAmunt + tones([B, highC, B, highC])

    static let escalaPuja = Lesson(
        id: "7-escala-puja", number: 44,
        title: "L'escala de do, pujant",
        summary: "Vuit notes, de do a do",
        minutes: 7,
        steps: [
            .look(text: "Una escala és una filera de notes veïnes. La de do va de do a do per totes les blanques: do, re, mi, fa, sol, la, si, do. L'últim do és el mateix nom, una octava més amunt.",
                  picture: .keyboard(scaleKeys(scaleNotes))),
            .look(text: "Al pentagrama, després del sol l'escala continua pujant: la, si i do agut. Cada nota va un lloc més amunt, un cop en un espai i un cop en una ratlla.",
                  picture: .staff(Score(tones: escalaDalt, names: true, bars: true))),
            .listen(text: "Escolta l'escala sencera. Cada nota és una mica més aguda que l'anterior.", tones: escalaAmunt, bpm: 60,
                    keyboard: scaleKeys(scaleNotes, bars(escalaAmunt, names: true)), pulse: true),
            .play("Sense pols: busca el do agut amb el dit 5. Ha de ser aquest, no el do del mig.",
                  [Goal(accept: .exact(highC), label: "do agut", key: highC)], rounds: 3, keyboard: scaleKeys(topKeys)),
            scaleRhythm("La primera meitat, amb el pas del polze: do, re, mi, fa.", polzePuja, passing, names: true),
            scaleListen("La segona meitat: del fa al do agut, els cinc dits seguits.", escalaDalt, topKeys, names: true),
            scaleRhythm("Toca-ho: fa amb el polze i el do agut amb el dit 5. Aguanta'l quatre cops.", escalaDalt, topKeys, names: true),
            scaleRhythm("L'escala sencera: 1, 2, 3, el polze per sota, i 1, 2, 3, 4, 5.", escalaAmunt, scaleNotes, names: true),
            scaleListen("L'escala i, a dalt de tot, si i do agut dues vegades.", escalaAmuntLlarga, scaleNotes),
            scaleRhythm("Toca-ho. Al final, els dits 4 i 5 fan si i do, si i do.", escalaAmuntLlarga, scaleNotes, rounds: 1),
            scaleRhythm("Ara sense els punts: només amb el que veus escrit.", escalaAmuntLlarga, scaleNotes, rounds: 1, counts: false),
        ]
    )

    // 45
    private static let baixaDalt = tones([highC, B, A, G]) + [long(F, 4)]
    private static let baixaPas = tones([G, F, E, D]) + [long(C, 4)]
    private static let escalaAvall = tones(scaleNotes.reversed())
    private static let escalaAnarITornar = escalaAmunt + escalaAvall

    static let escalaBaixa = Lesson(
        id: "7-escala-baixa", number: 45,
        title: "L'escala de do, baixant",
        summary: "Anar i tornar",
        minutes: 8,
        steps: [
            .look(text: "L'escala també baixa, i els dits van al revés: 5, 4, 3, 2, 1 del do agut al fa. Llavors el dit 3 passa per sobre del polze i fa el mi, i després el 2 i l'1.",
                  picture: .keyboard(scaleKeys(scaleNotes))),
            scaleListen("La primera meitat de la baixada: del do agut al fa, els cinc dits seguits.", baixaDalt, topKeys, names: true),
            scaleRhythm("Toca-ho: 5, 4, 3, 2, 1. El fa, amb el polze, dura quatre cops.", baixaDalt, topKeys, names: true),
            scaleListen("Ara el pas: sol, fa, i el dit 3 per sobre fins al mi.", baixaPas, [C, D, E, F, G], names: true),
            scaleRhythm("Toca-ho: 2, 1, el 3 per sobre, 2 i 1. El do dura quatre cops.", baixaPas, [C, D, E, F, G], names: true),
            scaleListen("La baixada sencera, de do agut a do.", escalaAvall, scaleNotes, names: true),
            scaleRhythm("Toca la baixada sencera. Que no s'ajunti ni s'aturi res quan el dit 3 passa per sobre.", escalaAvall, scaleNotes, names: true),
            scaleListen("Anar i tornar. El do agut es toca dues vegades: acaba la pujada i comença la baixada.", escalaAnarITornar, scaleNotes),
            scaleRhythm("Toca-la d'anada i tornada.", escalaAnarITornar, scaleNotes, rounds: 1),
            scaleRhythm("Ara sense els punts: només amb el que veus escrit.", escalaAnarITornar, scaleNotes, rounds: 1, counts: false),
        ]
    )

    // 46
    private static let lA = 57, lB = 59
    private static let leftScale = [lC, lD, lE, lF, lG, lA, lB, C]
    /// Els dits de l'escala amb l'esquerra: 5, 4, 3, 2, 1 i, quan el dit 3 ha passat per sobre, 3, 2, 1.
    private static let leftScaleFingers = [lC: 5, lD: 4, lE: 3, lF: 2, lG: 1, lA: 3, lB: 2, C: 1]

    private static func leftScaleKeys(_ marked: [Int], _ score: Score? = nil) -> Keyboard {
        var keyboard = Keyboard(low: lC, high: C, marked: marked, fingers: leftScaleFingers.filter { marked.contains($0.key) })
        if score == nil || score?.names == true {
            for key in marked { keyboard.names[key] = Music.name(key) }
        }
        keyboard.score = score
        return keyboard
    }

    private static func leftBars(_ tones: [Tone], counts: Bool = true, names: Bool = false) -> Score {
        Score(tones: tones, names: names, counts: counts, bars: true, bass: true)
    }

    private static func leftListen(_ text: String, _ notes: [Tone], _ keys: [Int], names: Bool = false) -> Step {
        .listen(text: text, tones: notes, bpm: 60, keyboard: leftScaleKeys(keys, leftBars(notes, names: names)), pulse: true)
    }

    private static func leftRhythm(_ text: String, _ notes: [Tone], _ keys: [Int], names: Bool = false, rounds: Int = 2, counts: Bool = true) -> Step {
        .rhythm(text: text, tones: notes, bpm: 60, rounds: rounds, keyboard: leftScaleKeys(keys, leftBars(notes, counts: counts, names: names)))
    }

    private static let leftPassKeys = [lG, lA, lB, C]
    private static let esqCinc = tones([lC, lD, lE, lF]) + [long(lG, 4)]
    private static let esqPas = tones([lG, lA, lB, C])
    private static let esqPasBaixa = tones([C, lB, lA, lG])
    private static let esqPuja = tones(leftScale)
    private static let esqBaixa = tones(leftScale.reversed())
    private static let esqTot = esqPuja + esqBaixa

    static let escalaEsquerra = Lesson(
        id: "7-escala-esquerra", number: 46,
        title: "L'escala amb l'esquerra",
        summary: "El mateix camí, amb els dits al revés",
        minutes: 8,
        steps: [
            .look(text: "L'esquerra fa la mateixa escala, però els dits van al revés. Pujant comença pel petit: 5, 4, 3, 2, 1. Quan el polze és al sol, el dit 3 passa per sobre i va al la; després, el 2 i l'1.",
                  picture: .keyboard(leftScaleKeys(leftScale))),
            .look(text: "En clau de fa, després del sol venen el la, a la ratlla de dalt; el si, just a sobre, i el do del mig, en una ratlleta pròpia.",
                  picture: .staff(leftBars(esqPas, counts: false, names: true))),
            leftListen("Primer, els cinc dits de sempre: de do a sol.", esqCinc, [lC, lD, lE, lF, lG], names: true),
            leftRhythm("Toca-ho amb l'esquerra: 5, 4, 3, 2, 1. El sol, amb el polze, dura quatre cops.", esqCinc, [lC, lD, lE, lF, lG], names: true),
            .play("Sense pols: sol amb el polze i la amb el dit 3, que passa per sobre.",
                  [Goal(accept: .exact(lG), label: "sol", key: lG), Goal(accept: .exact(lA), label: "la", key: lA)],
                  rounds: 3, keyboard: leftScaleKeys([lG, lA])),
            leftListen("Escolta el pas: sol, la, si, do.", esqPas, leftPassKeys, names: true),
            leftRhythm("Toca-ho: 1, el 3 per sobre, 2 i 1.", esqPas, leftPassKeys, names: true),
            leftRhythm("De baixada: do, si, la, sol. Dits 1, 2, 3, i el polze passa per sota fins al sol.", esqPasBaixa, leftPassKeys, names: true),
            leftListen("L'escala sencera, pujant fins al do del mig.", esqPuja, leftScale, names: true),
            leftRhythm("Toca-la: 5, 4, 3, 2, 1, el 3 per sobre, 2 i 1.", esqPuja, leftScale, names: true),
            leftListen("I baixant. Fins al la, dits 1, 2 i 3; el polze passa per sota, i cap avall.", esqBaixa, leftScale, names: true),
            leftRhythm("Toca la baixada: 1, 2, 3, el polze per sota, 2, 3, 4 i 5.", esqBaixa, leftScale, names: true),
            leftListen("Anar i tornar, amb l'esquerra.", esqTot, leftScale),
            leftRhythm("Toca-la d'anada i tornada.", esqTot, leftScale, rounds: 1),
            leftRhythm("Ara sense els punts: només amb el que veus escrit.", esqTot, leftScale, rounds: 1, counts: false),
        ]
    )

    // 47
    private static let cimDreta1 = tones([C, D, E, F, G, A, G, F])
    private static let cimDreta2 = tones([E, F, G, A, B, highC, B, G])
    private static let cimDreta3 = tones([highC, B, A, G, F, A, G, F])
    private static let cimDreta4 = tones([E, F, E, D]) + [long(C, 4)]
    private static let cimDreta = cimDreta1 + cimDreta2 + cimDreta3 + cimDreta4

    /// Dos compassos de melodia, amb una nota de sota a cada un.
    private static func cimMans(_ melody: [Tone], _ first: Int, _ second: Int) -> [Tone] {
        withBass(first, Array(melody.prefix(4))) + withBass(second, Array(melody.dropFirst(4)))
    }

    private static let cim1 = cimMans(cimDreta1, lC, lF)
    private static let cim2 = cimMans(cimDreta2, lC, lG)
    private static let cim3 = cimMans(cimDreta3, lC, lF)
    private static let cim4 = cimMans(cimDreta4, lG, lC)
    private static let cimTot = cim1 + cim2 + cim3 + cim4
    private static let cimBaixos = tones([lC, lF, lG, lC])

    /// Les dues mans: l'esquerra a baix, amb tres notes, i la dreta a tota l'escala.
    private static func cimKeys(_ score: Score? = nil) -> Keyboard {
        var keyboard = Keyboard(low: lC, high: highC, marked: [lC, lF, lG] + scaleNotes,
                                fingers: [lC: 5, lF: 2, lG: 1].merging(scaleFingers) { $1 })
        keyboard.score = score
        return keyboard
    }

    private static func cimScore(_ tones: [Tone], counts: Bool = true) -> Score {
        Score(tones: tones, counts: counts, bars: true, grand: true)
    }

    private static func cimListen(_ text: String, _ tones: [Tone]) -> Step {
        .listen(text: text, tones: tones, bpm: 60, keyboard: cimKeys(cimScore(tones)), pulse: true)
    }

    private static func cimRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, counts: Bool = true) -> Step {
        .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds, keyboard: cimKeys(cimScore(tones, counts: counts)))
    }

    static let cim = Lesson(
        id: "7-cim", number: 47,
        title: "Muntanya amunt",
        summary: "La peça de l'etapa: pujar al cim i tornar",
        minutes: 12,
        steps: [
            .look(text: "La peça de l'etapa és una excursió: la dreta puja per l'escala, arriba al do agut i torna a baixar fins al do del mig. El polze hi passa moltes vegades.",
                  picture: .staff(bars(cimDreta1, counts: false))),
            scaleListen("Escolta la melodia sencera.", cimDreta, scaleNotes),
            scaleRhythm("El primer tros: de do a la, i tornar al fa. Dits 1, 2, 3, 1, 2, 3, 2 i 1.", cimDreta1, scaleNotes),
            scaleRhythm("El segon: el dit 3 passa per sobre fins al mi, el polze per sota fins al fa, i amunt fins al cim.", cimDreta2, scaleNotes),
            scaleRhythm("El tercer: del cim cap avall, amb els cinc dits; després fa, la, sol i fa.", cimDreta3, scaleNotes),
            scaleRhythm("L'últim: mi, fa, mi, re, i el do llarg. Dits 3, 1, 3, 2 i 1.", cimDreta4, scaleNotes),
            .look(text: "L'esquerra l'acompanya amb tres notes: do amb el dit 5, fa amb el 2 i sol amb el polze. Ara calen dues octaves: si toques a la pantalla del telèfon, posa'l de costat.",
                  picture: .keyboard(cimKeys())),
            cimRhythm("L'esquerra sola, una nota a cada cop: do, fa, sol, do.", cimBaixos),
            cimListen("El primer tros amb les dues mans. L'esquerra aguanta una nota a cada compàs: do i fa.", cim1),
            cimRhythm("Toca'l. Les mans comencen juntes a cada compàs; l'esquerra aguanta i la dreta continua.", cim1),
            cimListen("El segon tros: do i sol a sota.", cim2),
            cimRhythm("Toca'l. Quan la dreta arriba al si, l'esquerra va al sol, amb el polze.", cim2),
            cimListen("El tercer: do i fa, com al primer.", cim3),
            cimRhythm("Toca'l. El do agut i el do greu comencen junts, amb els dits 5 de totes dues mans.", cim3),
            cimListen("L'últim: sol, i els dos do per acabar.", cim4),
            cimRhythm("Toca'l. L'últim do, amb les dues mans, dura quatre cops.", cim4),
            cimListen("Sencera, amb les dues mans.", cimTot),
            cimRhythm("Toca-la sencera.", cimTot, rounds: 1),
            cimRhythm("Ara sense els punts: només amb el que veus escrit.", cimTot, rounds: 1, counts: false),
        ],
        isPiece: true
    )

    // MARK: Etapa 8 · Acords

    static let stage8 = Stage(
        id: 8,
        title: "Acords",
        summary: "Tres notes alhora, i acompanyar una melodia",
        lessons: [acordDo, acordsFaSol, acordMenor, acompanyar, nuvols]
    )

    /// Un acord: la nota de més avall i les altres.
    private static func chord(_ keys: [Int], _ beats: Double = 1, flat: Bool = false) -> Tone {
        Tone(midi: keys[0], beats: beats, chord: Array(keys.dropFirst()), flat: flat)
    }

    private static let rightC = [C, E, G], rightCm = [C, Eb, G]
    /// Els acords de l'esquerra, sense moure gaire la mà: el sol i el fa no comencen per la seva nota.
    private static let leftC = [lC, lE, lG], leftF = [lC, lF, lA], leftG = [47, lD, lG]
    private static let leftChordFingers = [47: 5, lC: 5, lD: 3, 51: 3, lE: 3, lF: 2, lG: 1, lA: 1]

    /// `flat`: les tecles negres es diuen pel bemoll (mi♭); si no, pel sostingut (el fa♯ del re major).
    /// `fingers`: els dits, si no són els dels acords de sempre.
    private static func chordKeys(_ keys: [Int], right: Bool, _ score: Score? = nil, flat: Bool = true, fingers: [Int: Int]? = nil) -> Keyboard {
        let fingers = fingers ?? (right ? [C: 1, Eb: 3, E: 3, G: 5] : leftChordFingers)
        var keyboard = Keyboard(low: right ? C : 47, high: right ? B : lB, marked: keys, fingers: fingers.filter { keys.contains($0.key) },
                                flats: flat ? Set(keys.filter(Music.isBlack).map(Music.pitchClass)) : [])
        if score == nil {
            for key in keys { keyboard.names[key] = Music.name(key, flat: flat) }
        }
        keyboard.score = score
        return keyboard
    }

    private static func chordListen(_ text: String, _ tones: [Tone], _ keys: [Int], right: Bool = false, fingers: [Int: Int]? = nil) -> Step {
        .listen(text: text, tones: tones, bpm: 60,
                keyboard: chordKeys(keys, right: right, Score(tones: tones, counts: true, bars: true, bass: !right), fingers: fingers), pulse: true)
    }

    private static func chordRhythm(_ text: String, _ tones: [Tone], _ keys: [Int], right: Bool = false, rounds: Int = 2, counts: Bool = true,
                                    fingers: [Int: Int]? = nil) -> Step {
        .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds,
                keyboard: chordKeys(keys, right: right, Score(tones: tones, counts: counts, bars: true, bass: !right), fingers: fingers))
    }

    /// Una per una, sense pols.
    private static func chordNotes(_ text: String, _ keys: [Int], right: Bool = false, flat: Bool = true, fingers: [Int: Int]? = nil) -> Step {
        .play(text, keys.map { Goal(accept: .exact($0), label: Music.name($0, flat: flat), key: $0) }, rounds: 2,
              keyboard: chordKeys(keys, right: right, flat: flat, fingers: fingers))
    }

    // 48
    private static let trencatDo = tones([C, E, G, E])
    private static let quatreDo = [chord(rightC), chord(rightC), chord(rightC), chord(rightC)]
    private static let trencatIPle = tones([C, E, G, E]) + [chord(rightC), chord(rightC), chord(rightC), chord(rightC)]
    private static let trencatEsq = tones([lC, lE, lG, lE])
    private static let trencatIPleEsq = tones([lC, lE, lG, lE]) + [chord(leftC), chord(leftC), chord(leftC), chord(leftC)]

    static let acordDo = Lesson(
        id: "8-acord-do", number: 48,
        title: "L'acord de do",
        summary: "Tres notes alhora",
        minutes: 8,
        steps: [
            .look(text: "Un acord són tres notes o més que sonen alhora. El de do es fa amb do, mi i sol: del do, en saltes una i en toques una, dues vegades. Dits 1, 3 i 5.",
                  picture: .keyboard(chordKeys(rightC, right: true))),
            .look(text: "A la partitura, les tres notes s'escriuen una sobre l'altra, amb un sol pal. Es llegeixen de baix a dalt: do, mi, sol.",
                  picture: .staff(Score(tones: [chord(rightC, 2), chord(rightC, 2)], bars: true))),
            chordNotes("Primer, trencat: les notes d'una en una. Do, mi i sol.", rightC, right: true),
            chordListen("L'acord trencat, amb el pols: do, mi, sol i mi.", trencatDo, rightC, right: true),
            chordRhythm("Toca'l trencat: dits 1, 3, 5 i 3.", trencatDo, rightC, right: true),
            chordListen("Ara ple: les tres notes alhora, quatre vegades.", quatreDo, rightC, right: true),
            chordRhythm("Toca l'acord ple a cada cop. Els tres dits baixen junts; el 2 i el 4 no toquen res.", quatreDo, rightC, right: true),
            chordRhythm("Un compàs trencat i un de ple.", trencatIPle, rightC, right: true),
            .look(text: "Amb l'esquerra és el mateix acord, una octava més avall. Els dits van al revés: 5, 3 i 1.",
                  picture: .keyboard(chordKeys(leftC, right: false))),
            chordRhythm("Trencat, amb l'esquerra: do, mi, sol i mi. Dits 5, 3, 1 i 3.", trencatEsq, leftC),
            chordListen("Trencat i ple, amb l'esquerra.", trencatIPleEsq, leftC),
            chordRhythm("Toca-ho. Al segon compàs, els tres dits baixen junts.", trencatIPleEsq, leftC),
            chordRhythm("Ara sense els punts: només amb el que veus escrit.", trencatIPleEsq, leftC, rounds: 1, counts: false),
        ]
    )

    // 49
    private static func four(_ keys: [Int]) -> [Tone] { [chord(keys), chord(keys), chord(keys), chord(keys)] }
    private static let doFa = [chord(leftC), chord(leftC), chord(leftF), chord(leftF)]
    private static let doSol = [chord(leftC), chord(leftC), chord(leftG), chord(leftG)]
    private static let doFaDo = doFa + four(leftC)
    private static let doSolDo = doSol + four(leftC)
    private static let tresAcords = four(leftC) + four(leftF) + four(leftG) + four(leftC)
    private static let faKeys = [lC, lE, lF, lG, lA], solKeys = [47, lC, lD, lE, lG], allChordKeys = [47, lC, lD, lE, lF, lG, lA]

    static let acordsFaSol = Lesson(
        id: "8-fa-sol", number: 49,
        title: "Els acords de fa i de sol",
        summary: "Canviar d'acord movent poc la mà",
        minutes: 9,
        steps: [
            .look(text: "Amb tres acords, do, fa i sol, s'acompanyen moltíssimes cançons. El de fa es fa amb fa, la i do. Si deixes el do a sota, la mà gairebé no es mou: do, fa i la, amb els dits 5, 2 i 1.",
                  picture: .keyboard(chordKeys(leftF, right: false))),
            chordNotes("Toca'n les notes, d'una en una: do, fa i la.", leftF),
            chordRhythm("L'acord de fa, ple, quatre vegades.", four(leftF), leftF),
            chordListen("De do a fa: el dit 5 es queda al do; els altres dos pugen.", doFaDo, faKeys),
            chordRhythm("Toca-ho: dos de do, dos de fa, i quatre de do.", doFaDo, faKeys),
            .look(text: "El de sol es fa amb sol, si i re. El sol ja el tens amb el polze: el si és just a sota del do, amb el dit 5, i el re, amb el 3.",
                  picture: .keyboard(chordKeys(leftG, right: false))),
            chordNotes("Toca'n les notes, d'una en una: si, re i sol.", leftG),
            chordRhythm("L'acord de sol, ple, quatre vegades.", four(leftG), leftG),
            chordListen("De do a sol: el polze es queda al sol; els altres dos baixen.", doSolDo, solKeys),
            chordRhythm("Toca-ho: dos de do, dos de sol, i quatre de do.", doSolDo, solKeys),
            chordListen("Els tres acords, un compàs cada un: do, fa, sol i do.", tresAcords, allChordKeys),
            chordRhythm("Toca'ls. Prepara cada canvi mentre encara sona l'últim acord del compàs.", tresAcords, allChordKeys, rounds: 1),
            chordRhythm("Ara sense els punts: només amb el que veus escrit.", tresAcords, allChordKeys, rounds: 1, counts: false),
        ]
    )

    // 50
    private static let menorPle = chord(rightCm, flat: true)
    private static let trencatMenor = [Tone(midi: C), mib, Tone(midi: G), mib]
    private static let quatreMenor = [menorPle, menorPle, menorPle, menorPle]
    private static let majorIMenor = four(rightC) + quatreMenor
    private static let menorAlternat = [chord(rightC), chord(rightC), menorPle, menorPle] + four(rightC)
    private static let bothThirds = [C, Eb, E, G]

    static let acordMenor = Lesson(
        id: "8-menor", number: 50,
        title: "L'acord menor",
        summary: "Només canvia la nota del mig",
        minutes: 7,
        steps: [
            .look(text: "L'acord de do que coneixes és major. Si baixes la nota del mig, del mi al mi bemoll, es torna menor. El do i el sol no canvien.",
                  picture: .keyboard(chordKeys(rightCm, right: true))),
            .look(text: "A la partitura només hi ha una diferència: el bemoll davant del mi.",
                  picture: .staff(Score(tones: [chord(rightC, 4), chord(rightCm, 4, flat: true)], bars: true))),
            chordListen("Escolta: quatre acords majors i quatre de menors. El menor sona més fosc.", majorIMenor, bothThirds, right: true),
            chordNotes("Les notes del menor, d'una en una: do, mi bemoll i sol. El dit 3 s'avança fins a la tecla negra.", rightCm, right: true),
            chordRhythm("Trencat: do, mi bemoll, sol, mi bemoll. El bemoll val fins al final del compàs.", trencatMenor, rightCm, right: true),
            chordRhythm("Ple: do menor, quatre vegades.", quatreMenor, rightCm, right: true),
            chordRhythm("Un compàs de major i un de menor. Només es mou el dit 3.", majorIMenor, bothThirds, right: true),
            chordListen("Dos de majors i dos de menors. Al segon compàs tornen a ser majors: el bemoll s'ha acabat a la ratlla.", menorAlternat, bothThirds, right: true),
            chordRhythm("Toca-ho.", menorAlternat, bothThirds, right: true),
            chordRhythm("Ara sense els punts: només amb el que veus escrit.", menorAlternat, bothThirds, right: true, rounds: 1, counts: false),
        ]
    )

    // 51
    /// Un compàs de melodia amb un acord sencer a sota, que comença amb la primera nota.
    private static func withChord(_ keys: [Int], _ bar: [Tone], flat: Bool = false, beats: Double = 4) -> [Tone] {
        var tones = withBass(keys[0], bar, beats)
        tones[0].chord = Array(keys.dropFirst())
        tones[0].flat = flat
        return tones
    }

    private static let leftCm = [lC, 51, lG]

    /// Les dues mans: l'esquerra amb els acords i la dreta amb els cinc dits de sempre.
    /// `fingers`: els dits de la dreta, si no són els de sempre (a «Oh, Susanna», el dit 5 va al la).
    /// Buit, cap número: a les peces del nivell 3 els dits els tria l'alumne.
    private static func bothKeys(_ left: [Int], _ right: [Int], _ score: Score? = nil, fingers: [Int: Int]? = nil) -> Keyboard {
        // Fins al sol (o fins a la nota més aguda, si passa del sol): així les tecles són més amples.
        let all = left + right
        let shown = fingers?.isEmpty == true ? [:] : leftChordFingers.merging(fingers ?? [51: 3, C: 1, D: 2, Eb: 3, E: 3, F: 4, G: 5]) { $1 }
        // Amb partitura, el teclat ja sap quines negres s'escriuen amb bemoll; sense, les d'aquests passos ho són totes (el mi♭).
        var keyboard = Keyboard(low: min(47, left.min() ?? 47), high: max(G, right.max() ?? G), marked: all,
                                fingers: shown.filter { all.contains($0.key) },
                                flats: score == nil ? Set(all.filter(Music.isBlack).map(Music.pitchClass)) : [])
        keyboard.score = score
        return keyboard
    }

    /// Les tecles d'un tros, separades per mans.
    private static func handKeys(_ tones: [Tone]) -> (left: [Int], right: [Int]) {
        let all = Set(tones.filter { !$0.rest }.flatMap { [$0.midi] + $0.others.map(\.midi) })
        return (all.filter { $0 < C }.sorted(), all.filter { $0 >= C }.sorted())
    }

    /// Amb bemolls, dos compassos per rengle: amb quatre, els signes toquen els pals. Amb corxeres (alguna cosa comença a mig cop),
    /// també: amb quatre compassos les notes queden tan juntes que es trepitgen.
    private static func bothScore(_ tones: [Tone], counts: Bool = true, meter: Int = 4) -> Score {
        let dense = tones.contains { $0.beats < 1 }
        return Score(tones: tones, counts: counts, bars: true, grand: true, meter: meter,
                     rowBeats: dense ? 2 * meter : tones.contains(where: \.flat) ? 8 : nil)
    }

    private static func bothListen(_ text: String, _ tones: [Tone], fingers: [Int: Int]? = nil, meter: Int = 4, bpm: Double = 60) -> Step {
        let keys = handKeys(tones)
        return .listen(text: text, tones: tones, bpm: bpm,
                       keyboard: bothKeys(keys.left, keys.right, bothScore(tones, meter: meter), fingers: fingers), pulse: true)
    }

    private static func bothRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, counts: Bool = true, fingers: [Int: Int]? = nil,
                                   meter: Int = 4, bpm: Double = 60) -> Step {
        let keys = handKeys(tones)
        return .rhythm(text: text, tones: tones, bpm: bpm, rounds: rounds,
                       keyboard: bothKeys(keys.left, keys.right, bothScore(tones, counts: counts, meter: meter), fingers: fingers))
    }

    private static func handRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, fingers: [Int: Int]? = nil, meter: Int = 4,
                                   bpm: Double = 60) -> Step {
        let keys = handKeys(tones).right
        return .rhythm(text: text, tones: tones, bpm: bpm, rounds: rounds,
                       keyboard: bothKeys([], keys, Score(tones: tones, counts: true, bars: true, meter: meter), fingers: fingers).rightHandOnly)
    }

    private static func handListen(_ text: String, _ tones: [Tone]) -> Step {
        let keys = handKeys(tones).right
        return .listen(text: text, tones: tones, bpm: 60,
                       keyboard: bothKeys([], keys, Score(tones: tones, counts: true, bars: true)).rightHandOnly, pulse: true)
    }

    private static let acomp1 = tones([E, G, E, C]), acomp2 = tones([F, E, F, G])
    private static let acomp3 = tones([D, F, E, D]), acomp4 = [long(C, 4)]
    private static let acompDreta = acomp1 + acomp2 + acomp3 + acomp4
    private static let acompCompas = withChord(leftC, acomp1)
    private static let acompA = withChord(leftC, acomp1) + withChord(leftF, acomp2)
    private static let acompB = withChord(leftG, acomp3) + withChord(leftC, acomp4)
    private static let acompBaixos = withBass(lC, acomp1) + withBass(lF, acomp2) + withBass(lG, acomp3) + withBass(lC, acomp4)

    static let acompanyar = Lesson(
        id: "8-acompanyar", number: 51,
        title: "Acompanyar una melodia",
        summary: "La dreta canta, l'esquerra fa els acords",
        minutes: 11,
        steps: [
            .look(text: "Si toques a la pantalla del telèfon, posa'l de costat. Acompanyar és posar acords sota una melodia. L'esquerra en toca un a cada compàs i l'aguanta; la dreta continua cantant a sobre.",
                  picture: .staff(Score(tones: acompCompas, bars: true, ends: false, grand: true))),
            handListen("La melodia sola: va de do a sol, amb els cinc dits de la dreta.", acompDreta),
            handRhythm("Toca-la amb la dreta.", acompDreta),
            .look(text: "Quin acord hi posem? Un que tingui la nota que comença el compàs. El mi és a l'acord de do; el fa, al de fa; el re, al de sol. De vegades n'hi va bé més d'un: llavors tria l'orella.",
                  picture: .staff(bars(acompDreta, counts: false, names: true))),
            chordListen("Els acords sols, quatre de cada: do, fa, sol i do.", tresAcords, allChordKeys),
            chordRhythm("Toca'ls amb l'esquerra. Aquí cada acord es repeteix a cada cop; amb la melodia, només en tocaràs un per compàs i l'aguantaràs.", tresAcords, allChordKeys),
            bothListen("Abans, amb una sola nota a l'esquerra: do, fa, sol i do.", acompBaixos),
            bothRhythm("Toca-ho amb les dues mans. Així, més endavant, només caldrà afegir-hi dits.", acompBaixos),
            bothListen("Ara, un compàs amb l'acord de do. Les dues mans comencen juntes.", acompCompas),
            bothRhythm("Toca-ho. L'esquerra es queda quieta; la dreta continua.", acompCompas),
            bothListen("Els dos primers compassos: do i fa.", acompA),
            bothRhythm("Toca'ls. Al canvi, el dit 5 de l'esquerra no es mou de lloc: torna a tocar el do.", acompA),
            bothListen("Els dos últims: sol i do.", acompB),
            bothRhythm("Toca'ls. Al canvi, el polze torna a tocar el sol.", acompB),
            bothListen("Tot seguit.", acompA + acompB),
            bothRhythm("Toca-ho sencer. Si et perds, atura't i torna-ho a fer més lent: els acords arriben a poc a poc.", acompA + acompB, rounds: 1),
            bothRhythm("Ara sense els punts: només amb el que veus escrit.", acompA + acompB, rounds: 1, counts: false),
        ]
    )

    // 52
    private static let sol1 = tones([C, E, G, E]), sol2 = tones([F, G, F, E])
    private static let sol3 = tones([D, E, F, D]), sol4 = tones([E, D]) + [long(C, 2)]
    private static let nuvol1 = [Tone(midi: C), mib, Tone(midi: G), mib], nuvol2 = tones([D, F, G, F])
    private static let nuvol3 = [mib, Tone(midi: D), Tone(midi: C), mib], nuvol4 = tones([D, C, D, G])
    private static let claror4 = [long(C, 4)]

    private static let solDreta = sol1 + sol2 + sol3 + sol4
    private static let nuvolDreta = nuvol1 + nuvol2 + nuvol3 + nuvol4
    private static let sol12 = withChord(leftC, sol1) + withChord(leftF, sol2)
    private static let sol34 = withChord(leftG, sol3) + withChord(leftC, sol4)
    private static let nuvol12 = withChord(leftCm, nuvol1, flat: true) + withChord(leftG, nuvol2)
    private static let nuvol34 = withChord(leftCm, nuvol3, flat: true) + withChord(leftG, nuvol4)
    private static let claror34 = withChord(leftG, sol3) + withChord(leftC, claror4)
    private static let fourCm = Array(repeating: chord(leftCm, flat: true), count: 4)
    private static let nuvolAcords = fourCm + four(leftG) + fourCm + four(leftG)
    private static let nuvolsTot = sol12 + sol34 + nuvol12 + nuvol34 + sol12 + claror34

    static let nuvols = Lesson(
        id: "8-nuvols", number: 52,
        title: "Núvols i claror",
        summary: "La peça de l'etapa: una melodia amb acords",
        minutes: 15,
        steps: [
            .look(text: "Si toques a la pantalla del telèfon, posa'l de costat. L'última peça té tres parts de quatre compassos. La primera és clara, amb acords majors; a la segona arriben els núvols, amb l'acord de do menor; a la tercera, torna la claror.",
                  picture: .symbol("cloud.sun.fill")),
            bothListen("Escolta-la sencera.", nuvolsTot),
            handRhythm("La part clara, amb la dreta: els cinc dits de sempre.", solDreta),
            chordRhythm("Els acords de la part clara, amb l'esquerra: do, fa, sol i do, quatre de cada.", tresAcords, allChordKeys),
            bothListen("Els dos primers compassos, amb les dues mans: do i fa.", sol12),
            bothRhythm("Toca'ls.", sol12),
            bothListen("Els dos següents: sol i do.", sol34),
            bothRhythm("Toca'ls. L'últim do de la dreta dura dos cops.", sol34),
            bothRhythm("La part clara, sencera.", sol12 + sol34),
            .look(text: "Ara, els núvols. L'esquerra ja sap el do major; per fer-lo menor, el dit 3 baixa del mi al mi bemoll. La dreta fa el mateix: el dit 3 va a la tecla negra.",
                  picture: .keyboard(bothKeys(leftCm, [C, D, Eb, F, G]))),
            handRhythm("Els núvols, amb la dreta. El bemoll val fins al final del compàs.", nuvolDreta),
            chordNotes("Les notes del do menor amb l'esquerra, d'una en una: do, mi bemoll i sol.", leftCm),
            chordRhythm("Els acords dels núvols: do menor, sol, do menor i sol, quatre de cada. El polze sempre fa la mateixa nota: el sol.", nuvolAcords, [47, lC, lD, 51, lG]),
            bothListen("Els dos primers compassos dels núvols: do menor i sol.", nuvol12),
            bothRhythm("Toca'ls.", nuvol12),
            bothListen("Els dos següents, amb els mateixos acords.", nuvol34),
            bothRhythm("Toca'ls. L'última nota queda a l'aire: sembla que esperi que els núvols marxin.", nuvol34),
            bothRhythm("La part dels núvols, sencera.", nuvol12 + nuvol34),
            bothListen("El final. El mi torna a ser natural, i l'últim do dura quatre cops.", sol12 + claror34),
            bothRhythm("Toca la tercera part.", sol12 + claror34),
            bothListen("Sencera: claror, núvols i claror.", nuvolsTot),
            bothRhythm("Toca-la sencera.", nuvolsTot, rounds: 1),
            bothRhythm("Ara sense els punts: només amb el que veus escrit.", nuvolsTot, rounds: 1, counts: false),
        ],
        isPiece: true
    )

    // MARK: Cançons: melodia i acompanyament

    /// Una melodia escrita en text: "e4 d4 c4:2 r:0.5 f#4:1.5 eb4". La nota, l'alteració (# o b), l'octava (4 és la del
    /// do del mig) i, després dels dos punts, els cops que dura (1 si no hi és). «r» és un silenci. «|» només ajuda a llegir.
    private static func mel(_ text: String) -> [Tone] {
        let steps: [Character: Int] = ["c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11]
        return text.split(whereSeparator: { $0 == " " || $0 == "|" || $0 == "\n" }).map { word in
            let parts = word.split(separator: ":", maxSplits: 1)
            let beats = parts.count > 1 ? Double(String(parts[1])) ?? 1 : 1
            let name = Array(parts[0])
            if name[0] == "r" { return Tone.rest(beats) }
            var pitch = steps[name[0]] ?? 0
            var flat = false
            var digits = 1
            if name.count > 2, name[1] == "#" { pitch += 1; digits = 2 }
            if name.count > 2, name[1] == "b" { pitch -= 1; flat = true; digits = 2 }
            let octave = Int(String(name[digits...])) ?? 4
            return Tone(midi: (octave + 1) * 12 + pitch, beats: beats, flat: flat)
        }
    }

    /// Com toca l'esquerra l'acord d'un compàs. Les tecles van de greu a agut.
    private enum Comp {
        /// L'acord sencer, aguantat tot el compàs.
        case held
        /// Dues notes soles, mig compàs cada una: do i sol, com un rellotge.
        case alternate
        /// El baix sol a l'u i al tres; la resta de l'acord, al dos i al quatre.
        case oomPah
        /// Greu, mig, agut, mig: una nota a cada cop.
        case arpeggio
        /// El baix aguantat tot el compàs, i les altres dues notes, als cops 2, 3 i 4: per a les balades.
        case rolling
        /// L'acord a l'u, a l'«i» del dos i a l'«i» del tres, que s'aguanta: el ritme del pop.
        case pop
        /// L'acord a cada cop.
        case beats
        /// El baix a l'u i, al dos, la resta de l'acord, aguantats fins al final del compàs.
        case bassFirst
        /// Tres per quatre: el baix a l'u, la resta de l'acord al dos i al tres.
        case waltz
        /// El baix d'Alberti: les notes de l'acord d'una en una, de mig en mig cop: la de baix, la de dalt, la del mig i la de dalt.
        case alberti

        /// Les notes de l'esquerra d'un compàs: on comencen, quines tecles i quant duren.
        func hits(_ keys: [Int], meter: Double) -> [(at: Double, keys: [Int], length: Double)] {
            let low = [keys[0]], upper = Array(keys.dropFirst())
            if upper.isEmpty, self != .alternate { return [(0, keys, meter)] }
            switch self {
            case .held: return [(0, keys, meter)]
            case .alternate:
                guard keys.count == 2 else { return [(0, keys, meter)] }
                return [(0, [keys[0]], meter / 2), (meter / 2, [keys[1]], meter / 2)]
            case .oomPah: return [(0, low, 1), (1, upper, 1), (2, low, 1), (3, upper, 1)]
            case .arpeggio: return [(0, low, 1), (1, [keys[1]], 1), (2, [keys.last!], 1), (3, [keys[1]], 1)]
            case .rolling: return [(0, low, meter), (1, [keys[1]], 1), (2, [keys.last!], 1), (3, [keys[1]], 1)]
            case .pop: return [(0, keys, 1.5), (1.5, keys, 1), (2.5, keys, 1.5)]
            case .beats: return (0..<Int(meter)).map { (Double($0), keys, 1) }
            case .bassFirst: return [(0, low, meter), (1, upper, meter - 1)]
            case .waltz: return [(0, low, 1), (1, upper, 1), (2, upper, 1)]
            case .alberti:
                let order = [keys[0], keys.last!, keys[1], keys.last!]
                return (0..<Int(meter * 2)).map { (Double($0) / 2, [order[$0 % 4]], 0.5) }
            }
        }
    }

    /// L'acord de cada compàs, i com el toca l'esquerra.
    private typealias Harmony = (keys: [Int], comp: Comp)

    private static func play(_ chords: [[Int]], _ comp: Comp) -> [Harmony] { chords.map { ($0, comp) } }

    /// Ajunta la melodia de la dreta amb l'esquerra, compàs per compàs. Quan una mà aguanta una nota mentre l'altra
    /// toca, la nota aguantada porta `hold`: sona i s'escriu llarga, però la següent comença abans.
    private static func song(_ melody: [Tone], _ harmony: [Harmony], meter: Double = 4) -> [Tone] {
        var left: [Double: (keys: [Int], length: Double)] = [:]
        var end = 0.0
        for (bar, chord) in harmony.enumerated() {
            for hit in chord.comp.hits(chord.keys, meter: meter) {
                let at = Double(bar) * meter + hit.at
                left[at] = (hit.keys, hit.length)
                end = max(end, at + hit.length)
            }
        }
        return together(melody, left, end: end)
    }

    /// Dues veus: la dreta i l'esquerra, cadascuna amb les seves notes i els seus silencis. A l'esquerra, `hold` fa que una
    /// nota s'aguanti mentre comença la següent.
    private static func duet(_ melody: [Tone], _ bass: [Tone]) -> [Tone] {
        var left: [Double: (keys: [Int], length: Double)] = [:]
        var at = 0.0
        for tone in bass {
            if !tone.rest { left[at] = ([tone.midi], tone.hold ?? tone.beats) }
            at += tone.beats
        }
        return together(melody, left, end: at)
    }

    /// La dreta, nota a nota, i el que toca l'esquerra a cada moment, en una sola línia de notes.
    private static func together(_ melody: [Tone], _ left: [Double: (keys: [Int], length: Double)], end leftEnd: Double) -> [Tone] {
        var right: [Double: Tone] = [:], rests: Set<Double> = []
        var end = 0.0
        for tone in melody {
            if tone.rest { rests.insert(end) } else { right[end] = tone }
            end += tone.beats
        }
        end = max(end, leftEnd)
        let starts = Set(right.keys).union(left.keys).union(rests).union([0]).sorted()
        var tones: [Tone] = []
        for (index, start) in starts.enumerated() {
            let beats = (index + 1 < starts.count ? starts[index + 1] : end) - start
            func longer(_ length: Double) -> Double? { abs(length - beats) > 0.001 ? length : nil }
            if let note = right[start] {
                var tone = Tone(midi: note.midi, beats: beats, hold: longer(note.beats), flat: note.flat)
                if let hit = left[start] {
                    tone.also = hit.keys[0]
                    tone.alsoHold = hit.length
                    tone.chord = Array(hit.keys.dropFirst())
                }
                tones.append(tone)
            } else if let hit = left[start] {
                tones.append(Tone(midi: hit.keys[0], beats: beats, hold: longer(hit.length), chord: Array(hit.keys.dropFirst())))
            } else {
                tones.append(.rest(beats))
            }
        }
        return tones
    }

    /// Els compassos `range` d'un tros (comptats des de 0), de `meter` cops cada un.
    private static func measures(_ tones: [Tone], _ range: Range<Int>, meter: Double = 4) -> [Tone] {
        var at = 0.0
        var result: [Tone] = []
        for tone in tones {
            if at >= Double(range.lowerBound) * meter - 0.001, at < Double(range.upperBound) * meter - 0.001 { result.append(tone) }
            at += tone.beats
        }
        return result
    }

    /// Cap número de dit: l'alumne els tria.
    private static let noFingers: [Int: Int] = [:]
    /// Els cinc dits de cada mà, l'esquerra des del do greu: per a les cançons amb una nota sola a sota.
    private static let fiveBoth = [lC: 5, lD: 4, lE: 3, lF: 2, lG: 1, C: 1, D: 2, E: 3, F: 4, G: 5]
    /// Do i sol, o sol i re, a l'esquerra: mig compàs cada una.
    private static let baixDo = [lC, lG], baixSol = [lG, lD]

    // MARK: Etapa 9 · Cançons per practicar

    static let stage9 = Stage(
        id: 9,
        title: "Cançons per practicar",
        summary: "Cançons conegudes amb les dues mans",
        lessons: [xai, clarDeLluna, joanet, campanetes]
    )

    // 53 · El xai de la Maria (popular)
    private static let xaiMel = mel("e4 d4 c4 d4 | e4 e4 e4:2 | d4 d4 d4:2 | e4 g4 g4:2 | e4 d4 c4 d4 | e4 e4 e4 e4 | d4 d4 e4 d4 | c4:4")
    private static let xaiBaixos = play([baixDo, baixDo, baixSol, baixDo, baixDo, baixDo, baixSol, baixDo], .alternate)
    private static let xaiTot = song(xaiMel, xaiBaixos)
    private static let xaiA = measures(xaiTot, 0..<4), xaiB = measures(xaiTot, 4..<8)

    static let xai = Lesson(
        id: "9-xai", number: 53,
        title: "El xai de la Maria",
        summary: "Una cançó popular, amb do i sol a sota",
        minutes: 8,
        steps: [
            .look(text: "Si toques a la pantalla del telèfon, posa'l de costat. Ara toca gaudir: cançons conegudes, amb les dues mans. La primera és molt antiga. La dreta fa la melodia amb els cinc dits de sempre i l'esquerra no s'està quieta: do i sol, dos cops cada una, com el tic-tac d'un rellotge.",
                  picture: .symbol("music.note")),
            bothListen("Escolta-la a la seva velocitat.", xaiTot, fingers: fiveBoth, bpm: 100),
            handRhythm("La melodia sola, amb la dreta.", xaiMel, rounds: 1, fingers: fiveBoth, bpm: 76),
            bothRhythm("Només l'esquerra: do i sol, de dos cops cada una. I al compàs del costat, sol i re.", song([], play([baixDo, baixSol], .alternate)), fingers: fiveBoth, bpm: 76),
            bothListen("La primera meitat, amb les dues mans.", xaiA, fingers: fiveBoth, bpm: 76),
            bothRhythm("Toca-la. Quan la dreta aguanta una nota llarga, l'esquerra continua.", xaiA, fingers: fiveBoth, bpm: 76),
            bothListen("La segona meitat. Acaba amb un do llarg.", xaiB, fingers: fiveBoth, bpm: 76),
            bothRhythm("Toca-la.", xaiB, fingers: fiveBoth, bpm: 76),
            bothRhythm("Tota sencera.", xaiTot, rounds: 1, fingers: fiveBoth, bpm: 76),
            bothRhythm("I ara a la seva velocitat. Si va massa de pressa, tria «Lent».", xaiTot, rounds: 1, fingers: fiveBoth, bpm: 100),
        ],
        isPiece: true
    )

    // 54 · Al clar de la lluna (popular francesa)
    private static let llunaFraseMel = mel("c4 c4 c4 d4 | e4:2 d4:2 | c4 e4 d4 d4 | c4:4")
    private static let llunaFrase = song(llunaFraseMel, play([baixDo, baixDo, baixDo, [lC]], .alternate))
    /// La segona vegada, l'esquerra fa l'acord de do trencat: do, mi, sol, mi.
    private static let llunaFrase2 = song(llunaFraseMel, play([leftC, leftC, leftC], .arpeggio) + [(leftC, .held)])
    private static let llunaTot = llunaFrase + llunaFrase2

    static let clarDeLluna = Lesson(
        id: "9-lluna", number: 54,
        title: "Al clar de la lluna",
        summary: "Una cançó popular francesa",
        minutes: 8,
        steps: [
            .look(text: "Una cançó popular francesa: «Au clair de la lune». Aquí en toques la frase del començament, que es canta dues vegades. La primera, l'esquerra fa do i sol; la segona, l'acord de do trencat: do, mi, sol, mi, una nota a cada cop.",
                  picture: .symbol("moon.stars.fill")),
            bothListen("Escolta-la: la mateixa frase, dues vegades, amb un acompanyament diferent.", llunaTot, fingers: fiveBoth, bpm: 88),
            handRhythm("La melodia sola, amb la dreta.", llunaFraseMel, fingers: fiveBoth, bpm: 72),
            bothRhythm("Només l'esquerra: do i sol, de dos cops cada una.", song([], play([baixDo, baixDo], .alternate)), fingers: fiveBoth, bpm: 72),
            bothRhythm("Toca la primera vegada.", llunaFrase, fingers: fiveBoth, bpm: 72),
            bothRhythm("L'acord trencat sol, amb l'esquerra: do, mi, sol, mi.", song([], play([leftC, leftC], .arpeggio)), fingers: fiveBoth, bpm: 72),
            bothListen("La segona vegada: l'esquerra no para mai.", llunaFrase2, fingers: fiveBoth, bpm: 72),
            bothRhythm("Toca-la. Al segon compàs, mentre la dreta aguanta el mi i el re, l'esquerra continua.", llunaFrase2, fingers: fiveBoth, bpm: 72),
            bothRhythm("Totes dues seguides.", llunaTot, rounds: 1, fingers: fiveBoth, bpm: 72),
            bothRhythm("I ara a la seva velocitat.", llunaTot, rounds: 1, fingers: fiveBoth, bpm: 88),
        ],
        isPiece: true
    )

    // 55 · En Joanet (popular alemanya, «Hänschen klein»)
    private static let joanetAMel = mel("g4 e4 e4:2 | f4 d4 d4:2 | c4 d4 e4 f4 | g4 g4 g4:2")
    private static let joanetBMel = mel("g4 e4 e4:2 | f4 d4 d4:2 | c4 e4 g4 g4 | c4:4")
    private static let joanetCMel = mel("d4 d4 d4 d4 | d4 e4 f4:2 | e4 e4 e4 e4 | e4 f4 g4:2")
    private static let joanetA = song(joanetAMel, play([leftC, leftG, leftC, leftC], .oomPah))
    private static let joanetB = song(joanetBMel, play([leftC, leftG, leftC, leftC], .oomPah))
    private static let joanetC = song(joanetCMel, play([leftG, leftG, leftC, leftC], .oomPah))
    private static let joanetFi = song(joanetBMel, play([leftC, leftG, leftC], .oomPah) + [(leftC, .held)])
    private static let joanetTot = joanetA + joanetB + joanetC + joanetFi

    static let joanet = Lesson(
        id: "9-joanet", number: 55,
        title: "En Joanet",
        summary: "Una cançó alemanya, amb l'esquerra a «um-pa»",
        minutes: 12,
        steps: [
            .look(text: "Una cançó infantil alemanya: un nen que se'n va pel món i torna a casa. L'esquerra fa «um-pa»: la nota de baix sola al primer cop i al tercer, i les altres dues notes de l'acord al segon i al quart. Com una banda que marxa. Té tres parts: la primera, una de nova i la segona un altre cop.",
                  picture: .symbol("figure.walk")),
            bothListen("Escolta-la a la seva velocitat.", joanetTot, bpm: 104),
            handRhythm("La melodia de la primera part i de la segona, amb la dreta.", joanetAMel + joanetBMel, rounds: 1, bpm: 80),
            handRhythm("La part del mig, amb la dreta. Comença amb quatre res.", joanetCMel, rounds: 1, bpm: 80),
            bothRhythm("L'«um-pa» sol, amb l'esquerra: dos compassos de do i dos de sol.", song([], play([leftC, leftC, leftG, leftG], .oomPah)), bpm: 80),
            bothListen("La primera part, amb les dues mans.", joanetA, bpm: 80),
            bothRhythm("Toca-la. A cada cop toca una mà o totes dues.", joanetA, bpm: 80),
            bothListen("La segona part: comença igual i acaba al do.", joanetB, bpm: 80),
            bothRhythm("Toca-la.", joanetB, bpm: 80),
            bothListen("La part del mig: dos compassos de sol i dos de do.", joanetC, bpm: 80),
            bothRhythm("Toca-la.", joanetC, bpm: 80),
            bothRhythm("Tota sencera.", joanetTot, rounds: 1, bpm: 80),
            bothRhythm("I ara a la seva velocitat. Si va massa de pressa, tria «Lent».", joanetTot, rounds: 1, bpm: 104),
        ],
        isPiece: true
    )

    // 56 · Les campanetes («Jingle Bells», la tornada)
    private static let campanesAMel = mel("e4 e4 e4:2 | e4 e4 e4:2 | e4 g4 c4:1.5 d4:0.5 | e4:4")
    private static let campanesA = song(campanesAMel, play([leftC, leftC, leftC, leftC], .oomPah))
    private static let campanesBMel = mel("f4 f4 f4:1.5 f4:0.5 | f4 e4 e4 e4:0.5 e4:0.5 | e4 d4 d4 e4 | d4:2 g4:2")
    private static let campanesCMel = mel("f4 f4 f4:1.5 f4:0.5 | f4 e4 e4 e4:0.5 e4:0.5 | g4 g4 f4 d4 | c4:4")
    private static let campanesB = song(campanesBMel, play([leftF, leftC, leftG, leftG], .oomPah))
    private static let campanesC = song(campanesCMel, play([leftF, leftC, leftG], .oomPah) + [(leftC, .held)])
    private static let campanesTot = campanesA + campanesB + campanesA + campanesC

    static let campanetes = Lesson(
        id: "9-campanetes", number: 56,
        title: "Les campanetes",
        summary: "La tornada de «Jingle Bells», amb do, fa i sol",
        minutes: 14,
        steps: [
            .look(text: "La tornada de «Jingle Bells», la cançó de les campanetes, amb el seu ritme de debò: «jin-gle bells», i el trot del cavall a l'esquerra, a «um-pa». L'esquerra fa els tres acords que coneixes: do, fa i sol.",
                  picture: .symbol("bell.fill")),
            bothListen("Escolta-la a la seva velocitat.", campanesTot, bpm: 116),
            handRhythm("La melodia de la primera part, amb la dreta. El do dura un cop i mig i el re, mig.", campanesAMel, bpm: 88),
            handRhythm("La de la segona i l'última part, amb la dreta.", campanesBMel + campanesCMel, rounds: 1, bpm: 88),
            bothRhythm("L'«um-pa» sol, amb l'esquerra: fa, do, sol i sol.", song([], play([leftF, leftC, leftG, leftG], .oomPah)), bpm: 88),
            bothListen("La primera part, amb les dues mans: tot amb l'acord de do.", campanesA, bpm: 88),
            bothRhythm("Toca-la.", campanesA, bpm: 88),
            bothListen("La segona part: fa, do, sol i sol.", campanesB, bpm: 88),
            bothRhythm("Toca-la.", campanesB, bpm: 88),
            bothListen("L'última part: comença com la segona i acaba al do.", campanesC, bpm: 88),
            bothRhythm("Toca-la.", campanesC, bpm: 88),
            bothRhythm("Tota sencera.", campanesTot, rounds: 1, bpm: 88),
            bothRhythm("I ara la primera meitat més de pressa, com quan corre el trineu. Si va massa de pressa, tria «Lent».", campanesA + campanesB, rounds: 1, bpm: 104),
        ],
        isPiece: true
    )

    // MARK: Etapa 10 · Cançons d'un pas més

    static let stage10 = Stage(
        id: 10,
        title: "Cançons d'un pas més",
        summary: "El la menor, més notes i cançons amb aire de pop",
        lessons: [acordLaMenor, susanna, sants, quatreAcords, plujaEstiu]
    )

    /// El la menor amb l'esquerra, sense moure gaire la mà: do, mi i la. Del do al la menor, només el polze es mou (del sol al la).
    private static let leftAm = [lC, lE, lA]

    // 57
    private static let doLaMenor = four(leftC) + four(leftAm)
    private static let quatreDelPop = four(leftC) + four(leftG) + four(leftAm) + four(leftF)

    static let acordLaMenor = Lesson(
        id: "10-la-menor", number: 57,
        title: "L'acord de la menor",
        summary: "El quart acord: el que fa les cançons més tristes",
        minutes: 8,
        steps: [
            .look(text: "Moltes cançons de pop es fan amb només quatre acords: do, sol, la menor i fa. Ja en saps tres. El que falta, el la menor, es fa amb la, do i mi. Amb l'esquerra, com el do: el dit 5 al do i el 3 al mi. Només el polze es mou: del sol puja al la.",
                  picture: .keyboard(chordKeys(leftAm, right: false))),
            chordNotes("Toca'n les notes, d'una en una: do, mi i la.", leftAm),
            chordRhythm("El la menor, ple, quatre vegades.", four(leftAm), leftAm),
            chordListen("Del do al la menor: només es mou el polze. Escolta com s'enfosqueix.", doLaMenor, [lC, lE, lG, lA]),
            chordRhythm("Toca-ho: quatre de do i quatre de la menor.", doLaMenor, [lC, lE, lG, lA]),
            chordListen("Els quatre acords del pop, un compàs cada un: do, sol, la menor i fa.", quatreDelPop, allChordKeys),
            chordRhythm("Toca'ls. Del la menor al fa, el polze es queda al la i el dit 3 passa a ser el 2, al fa.", quatreDelPop, allChordKeys, rounds: 1),
            chordRhythm("Ara sense els punts: només amb el que veus escrit.", quatreDelPop, allChordKeys, rounds: 1, counts: false),
        ]
    )

    // 58 · Oh, Susanna (Stephen Foster, 1848)
    /// La dreta, del do al la: el fa no hi surt, i el dit 4 va al sol i el 5 al la.
    private static let susannaFingers = [C: 1, D: 2, E: 3, G: 4, A: 5]
    private static let susannaChords = [leftC, leftC, leftC, leftG, leftC, leftC, leftG, leftC]
    private static let susannaMel = mel("e4 g4 g4:1.5 a4:0.5 | g4 e4 c4:1.5 d4:0.5 | e4 e4 d4 c4 | d4:2 c4 d4 | e4 g4 g4:1.5 a4:0.5 | g4 e4 c4:1.5 d4:0.5 | e4 e4 d4 d4")
    private static let susannaInici = song(mel("r:2 c4 d4"), [(leftC, .held)])
    /// Una estrofa: la primera frase acaba al re i la segona, al do. Si no és l'última, l'últim compàs ja torna a començar.
    private static func susannaEstrofa(_ comp: Comp, last: Bool) -> [Tone] {
        song(susannaMel + mel(last ? "c4:4" : "c4:2 c4 d4"), play(Array(susannaChords.prefix(7)), comp) + [(leftC, last ? .held : comp)])
    }
    private static let susanna1 = susannaInici + susannaEstrofa(.oomPah, last: false)
    private static let susanna2 = susannaEstrofa(.arpeggio, last: false)
    private static let susannaPrimera = susanna1 + susanna2
    private static let susannaTota = susannaPrimera + susannaEstrofa(.oomPah, last: false) + susannaEstrofa(.arpeggio, last: true)

    static let susanna = Lesson(
        id: "10-susanna", number: 58,
        title: "Oh, Susanna",
        summary: "Una cançó americana, alegre i amb banjo",
        minutes: 15,
        steps: [
            .look(text: "Si toques a la pantalla del telèfon, posa'l de costat. Una cançó americana de fa més de cent cinquanta anys, de les que es cantaven amb banjo. Té quatre estrofes. Comença a mig compàs: l'esquerra toca l'acord sola i la dreta entra al tercer cop. La dreta arriba fins al la: el dit 4 va al sol i el 5 s'estira fins al la. L'esquerra fa «um-pa» i, a la segona estrofa, l'acord trencat.",
                  picture: .keyboard(bothKeys([], [C, D, E, G, A], fingers: susannaFingers).rightHandOnly)),
            bothListen("Escolta-la a la seva velocitat: quatre estrofes.", susannaTota, fingers: susannaFingers, bpm: 120),
            handRhythm("La melodia d'una estrofa, amb la dreta. «A-la-ba-ma»: el segon sol dura un cop i mig i el la, mig.", mel("r:2 c4 d4") + susannaMel + mel("c4:4"), rounds: 1, fingers: susannaFingers, bpm: 88),
            bothRhythm("L'«um-pa» sol, amb l'esquerra: tres compassos de do i un de sol.", song([], play([leftC, leftC, leftC, leftG], .oomPah)), fingers: susannaFingers, bpm: 88),
            bothListen("La primera estrofa, amb les dues mans.", susanna1, fingers: susannaFingers, bpm: 88),
            bothRhythm("Toca-la.", susanna1, rounds: 1, fingers: susannaFingers, bpm: 88),
            bothRhythm("L'acord trencat sol, amb l'esquerra: greu, mig, agut, mig. Dos de do i dos de sol.", song([], play([leftC, leftC, leftG, leftG], .arpeggio)), fingers: susannaFingers, bpm: 88),
            bothListen("La segona estrofa, amb l'acord trencat.", susanna2, fingers: susannaFingers, bpm: 88),
            bothRhythm("Toca-la. Les dues mans toquen a cada cop.", susanna2, rounds: 1, fingers: susannaFingers, bpm: 88),
            bothRhythm("Les dues primeres estrofes seguides.", susannaPrimera, rounds: 1, fingers: susannaFingers, bpm: 88),
            bothRhythm("Tota sencera, quatre estrofes. Si s'encalla, no passa res: ja la saps a trossos.", susannaTota, rounds: 1, fingers: susannaFingers, bpm: 88),
            bothRhythm("I ara la primera estrofa més de pressa, alegre. Si va massa de pressa, tria «Lent».", susanna1, rounds: 1, fingers: susannaFingers, bpm: 104),
        ],
        isPiece: true
    )

    // 59 · Quan els sants («When the Saints Go Marching In», popular)
    private static let sants1Mel = mel("r c4 e4 f4 | g4:4 | r c4 e4 f4 | g4:4")
    private static let sants2Mel = mel("r c4 e4 f4 | g4:2 e4:2 | c4:2 e4:2 | d4:4")
    private static let sants3Mel = mel("r e4 e4 d4 | c4:3 c4 | e4:2 g4:2 | g4 f4:3")
    private static let sants4Mel = mel("r e4 f4 g4 | e4:2 c4:2 | d4:4 | c4:4")
    private static let santsChords = [leftC, leftC, leftC, leftC, leftC, leftC, leftC, leftG, leftC, leftC, leftF, leftF, leftC, leftC, leftG, leftC]
    private static let santsMel = sants1Mel + sants2Mel + sants3Mel + sants4Mel
    /// La primera vegada, «um-pa»; la segona, l'acord trencat, i l'últim do aguantat.
    private static let santsUna = song(santsMel, play(santsChords, .oomPah))
    private static let santsDues = song(santsMel, play(Array(santsChords.prefix(15)), .arpeggio) + [(leftC, .held)])
    private static let santsTot = santsUna + santsDues

    static let sants = Lesson(
        id: "10-sants", number: 59,
        title: "Quan els sants",
        summary: "«When the Saints»: la cançó de les bandes de New Orleans",
        minutes: 15,
        steps: [
            .look(text: "Una cançó de New Orleans, de les que toquen les bandes pel carrer. Gairebé cada frase comença igual: al primer cop l'esquerra toca sola, i la dreta entra al segon amb tres notes que porten cap a una de llarga. Mentre la dreta aguanta, l'esquerra no para: la primera vegada, «um-pa»; la segona, l'acord trencat. Trenta-dos compassos.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-la a la seva velocitat, dues vegades.", santsTot, bpm: 112),
            handRhythm("La melodia de les dues primeres frases, amb la dreta. Cada frase comença amb un silenci.", sants1Mel + sants2Mel, rounds: 1, bpm: 84),
            handRhythm("La de les dues últimes.", sants3Mel + sants4Mel, rounds: 1, bpm: 84),
            bothRhythm("L'«um-pa» sol, amb l'esquerra: dos compassos de do i dos de fa.", song([], play([leftC, leftC, leftF, leftF], .oomPah)), bpm: 84),
            bothListen("La primera frase, amb les dues mans. Mentre el sol llarg sona, l'esquerra continua.", measures(santsUna, 0..<4), bpm: 84),
            bothRhythm("Toca-la. Aguanta el sol els quatre cops.", measures(santsUna, 0..<4), bpm: 84),
            bothListen("La segona: acaba al re, amb l'acord de sol.", measures(santsUna, 4..<8), bpm: 84),
            bothRhythm("Toca-la.", measures(santsUna, 4..<8), bpm: 84),
            bothListen("La tercera: l'acord de fa arriba a mitja frase.", measures(santsUna, 8..<12), bpm: 84),
            bothRhythm("Toca-la.", measures(santsUna, 8..<12), bpm: 84),
            bothListen("L'última: acaba al do.", measures(santsUna, 12..<16), bpm: 84),
            bothRhythm("Toca-la.", measures(santsUna, 12..<16), bpm: 84),
            bothRhythm("Una vegada sencera, amb «um-pa».", santsUna, rounds: 1, bpm: 84),
            bothRhythm("L'acord trencat sol, amb l'esquerra: do, mi, sol, mi.", song([], play([leftC, leftC, leftG, leftC], .arpeggio)), bpm: 84),
            bothRhythm("La segona vegada, amb l'acord trencat.", santsDues, rounds: 1, bpm: 84),
            bothRhythm("Com les bandes: les dues vegades seguides, a la seva velocitat. Si va massa de pressa, tria «Lent».", santsTot, rounds: 1, bpm: 112),
        ],
        isPiece: true
    )

    // 60 · Quatre acords (peça pròpia)
    private static let quatreFingers = [C: 1, D: 2, E: 3, F: 4, G: 5]
    private static let quatreEstrofaMel = mel("""
        e4:0.5 e4:0.5 e4 g4:1.5 e4:0.5 | d4:0.5 d4:0.5 d4 g4:2 | c4:0.5 c4:0.5 c4 e4:1.5 c4:0.5 | a4:1.5 g4:0.5 f4 e4 |
        e4:0.5 e4:0.5 e4 g4:1.5 e4:0.5 | d4:0.5 d4:0.5 d4 g4 a4 | a4:1.5 g4:0.5 e4 c4 | f4:2 e4 d4
        """)
    private static let quatreTornadaMel = mel("""
        a4:2 a4 g4 | g4:1.5 e4:0.5 e4:2 | g4 f4 e4 d4 | e4:2 c4:2 |
        a4:2 a4 g4 | g4:1.5 e4:0.5 e4 c4 | d4:0.5 e4:0.5 f4 e4 d4 | c4:4
        """)
    private static let quatreEstrofa = song(quatreEstrofaMel, play([leftC, leftG, leftAm, leftF, leftC, leftG, leftAm, leftF], .arpeggio))
    private static let quatreTornada = song(quatreTornadaMel, play([leftF, leftC, leftG, leftAm, leftF, leftC, leftG, leftC], .pop))
    private static let quatreFinal = song(mel("a4:2 g4:2 | f4:2 d4:2 | e4:4 | c4:4"), play([leftF, leftG], .pop) + [(leftC, .arpeggio), (leftC, .held)])
    private static let quatreMeitat = quatreEstrofa + quatreTornada
    private static let quatreTot = quatreMeitat + quatreMeitat + quatreFinal

    static let quatreAcords = Lesson(
        id: "10-quatre", number: 60,
        title: "Quatre acords",
        summary: "Una cançó amb aire de pop: do, sol, la menor i fa",
        minutes: 16,
        steps: [
            .look(text: "Una cançó feta per a Clau, amb els quatre acords del pop. Té estrofa i tornada, les dues un altre cop, i un final: trenta-sis compassos. A l'estrofa, la dreta repeteix notes ràpides («ta-ta-taa») i l'esquerra fa l'acord trencat. A la tornada, la melodia puja fins al la, i l'esquerra fa el ritme del pop: l'acord a l'u, a l'«i» del dos i a l'«i» del tres.",
                  picture: .symbol("music.mic")),
            bothListen("Escolta-la a la seva velocitat.", quatreTot, fingers: quatreFingers, bpm: 96),
            handRhythm("La melodia de l'estrofa, amb la dreta. Dues de ràpides i una de llarga: «ta-ta-taa».", quatreEstrofaMel, rounds: 1, fingers: quatreFingers, bpm: 76),
            handRhythm("La de la tornada. El la, amb el dit 5: la mà s'estira una tecla amunt.", quatreTornadaMel, rounds: 1, fingers: quatreFingers, bpm: 76),
            bothRhythm("L'acord trencat sol, amb l'esquerra: do, sol, la menor i fa.", song([], play([leftC, leftG, leftAm, leftF], .arpeggio)), fingers: quatreFingers, bpm: 76),
            bothListen("La primera meitat de l'estrofa, amb les dues mans.", measures(quatreEstrofa, 0..<4), fingers: quatreFingers, bpm: 76),
            bothRhythm("Toca-la.", measures(quatreEstrofa, 0..<4), fingers: quatreFingers, bpm: 76),
            bothListen("La segona meitat de l'estrofa.", measures(quatreEstrofa, 4..<8), fingers: quatreFingers, bpm: 76),
            bothRhythm("Toca-la.", measures(quatreEstrofa, 4..<8), fingers: quatreFingers, bpm: 76),
            bothRhythm("El ritme del pop sol, amb l'esquerra: fa, do, sol i la menor. «Taa, ta-taa».", song([], play([leftF, leftC, leftG, leftAm], .pop)), fingers: quatreFingers, bpm: 76),
            bothListen("La primera meitat de la tornada.", measures(quatreTornada, 0..<4), fingers: quatreFingers, bpm: 76),
            bothRhythm("Toca-la. L'esquerra toca entre cops mentre la dreta aguanta.", measures(quatreTornada, 0..<4), fingers: quatreFingers, bpm: 76),
            bothListen("La segona meitat de la tornada.", measures(quatreTornada, 4..<8), fingers: quatreFingers, bpm: 76),
            bothRhythm("Toca-la.", measures(quatreTornada, 4..<8), fingers: quatreFingers, bpm: 76),
            bothRhythm("L'estrofa i la tornada seguides.", quatreMeitat, rounds: 1, fingers: quatreFingers, bpm: 76),
            bothRhythm("Tota sencera, amb el final. Si s'encalla, no passa res: ja la saps a trossos.", quatreTot, rounds: 1, fingers: quatreFingers, bpm: 76),
            bothRhythm("I ara a la seva velocitat. Si va massa de pressa, tria «Lent».", quatreTot, rounds: 1, fingers: quatreFingers, bpm: 96),
        ],
        isPiece: true
    )

    // 61 · Pluja d'estiu (peça pròpia)
    private static let plujaEstrofaMel = mel("""
        e4 a4:1.5 g4:0.5 e4 | f4:1.5 e4:0.5 d4 c4 | e4:0.5 d4:0.5 e4 g4:2 | d4:4 |
        e4 a4:1.5 g4:0.5 e4 | f4:1.5 g4:0.5 a4 f4 | g4:1.5 f4:0.5 e4 d4 | c4:4
        """)
    private static let plujaTornadaMel = mel("""
        c5:1.5 a4:0.5 a4:2 | g4:1.5 e4:0.5 e4:2 | d4 e4 f4 g4 | a4:3 e4 |
        c5:1.5 a4:0.5 a4 f4 | g4:1.5 e4:0.5 e4 c4 | d4:0.5 e4:0.5 f4 g4 d4 | c4:4
        """)
    private static let plujaEstrofa = song(plujaEstrofaMel, play([leftAm, leftF, leftC, leftG, leftAm, leftF, leftG, leftC], .rolling))
    private static let plujaTornada = song(plujaTornadaMel, play([leftF, leftC, leftG, leftAm, leftF, leftC, leftG, leftC], .rolling))
    private static let plujaTornadaFi = song(plujaTornadaMel, play([leftF, leftC, leftG, leftAm, leftF, leftC, leftG], .rolling) + [(leftC, .held)])
    private static let plujaMeitat = plujaEstrofa + plujaTornada
    private static let plujaTota = plujaMeitat + plujaEstrofa + plujaTornadaFi

    static let plujaEstiu = Lesson(
        id: "10-pluja", number: 61,
        title: "Pluja d'estiu",
        summary: "Una balada que comença pel la menor",
        minutes: 15,
        steps: [
            .look(text: "Una balada feta per a Clau: lenta, i una mica trista al començament. L'estrofa comença pel la menor; la tornada s'enfila fins al do de dalt, com quan surt el sol després de la pluja. L'esquerra aguanta la nota de baix i les altres dues notes de l'acord van pujant i baixant, una a cada cop. Els dits de la dreta els tries tu.",
                  picture: .symbol("cloud.sun.rain.fill")),
            bothListen("Escolta-la a la seva velocitat.", plujaTota, fingers: noFingers, bpm: 72),
            handRhythm("La melodia de l'estrofa, amb la dreta.", plujaEstrofaMel, rounds: 1, fingers: noFingers, bpm: 63),
            handRhythm("La de la tornada. Comença al do de dalt: la mà s'obre.", plujaTornadaMel, rounds: 1, fingers: noFingers, bpm: 63),
            bothRhythm("L'esquerra sola: aguanta la nota de baix, i les altres dues pugen i baixen. La menor, fa, do i sol.", song([], play([leftAm, leftF, leftC, leftG], .rolling)), fingers: noFingers, bpm: 63),
            bothListen("La primera meitat de l'estrofa, amb les dues mans.", measures(plujaEstrofa, 0..<4), fingers: noFingers, bpm: 63),
            bothRhythm("Toca-la. Al tercer compàs, el sol dura dos cops: l'esquerra continua.", measures(plujaEstrofa, 0..<4), fingers: noFingers, bpm: 63),
            bothListen("La segona meitat: acaba al do.", measures(plujaEstrofa, 4..<8), fingers: noFingers, bpm: 63),
            bothRhythm("Toca-la.", measures(plujaEstrofa, 4..<8), fingers: noFingers, bpm: 63),
            bothListen("La primera meitat de la tornada: fa, do, sol i la menor.", measures(plujaTornada, 0..<4), fingers: noFingers, bpm: 63),
            bothRhythm("Toca-la.", measures(plujaTornada, 0..<4), fingers: noFingers, bpm: 63),
            bothListen("La segona meitat de la tornada.", measures(plujaTornada, 4..<8), fingers: noFingers, bpm: 63),
            bothRhythm("Toca-la.", measures(plujaTornada, 4..<8), fingers: noFingers, bpm: 63),
            bothRhythm("L'estrofa i la tornada seguides.", plujaMeitat, rounds: 1, fingers: noFingers, bpm: 63),
            bothRhythm("Tota sencera: estrofa i tornada, dues vegades. Si s'encalla, no passa res: ja la saps a trossos.", plujaTota, rounds: 1, fingers: noFingers, bpm: 72),
        ],
        isPiece: true
    )

    // MARK: Etapa 11 · Nivell 3

    static let stage11 = Stage(
        id: 11,
        title: "Bach, Beethoven i síncopes",
        summary: "Peces de debò: els dits els tries tu",
        lessons: [acordRe, minuet, elisa, ciutatDeNit]
    )

    // 62
    /// El re major amb l'esquerra: re, fa♯ i la, amb els dits 5, 3 i 1.
    private static let leftD = [lD, 54, lA]
    private static let reFingers = [lD: 5, 54: 3, lA: 1]
    private static let solRe = four(leftG) + four(leftD)
    private static let solDoReSol = four(leftG) + four(leftC) + four(leftD) + four(leftG)

    static let acordRe = Lesson(
        id: "11-re", number: 62,
        title: "L'acord de re major",
        summary: "Un acord amb una tecla negra, per tocar en sol",
        minutes: 7,
        steps: [
            .look(text: "Al nivell 3 tocaràs peces de Bach i de Beethoven. Totes dues demanen acords o notes amb sostingut. El primer, el re major: re, fa sostingut i la. Amb l'esquerra: el dit 5 al re, el 3 a la tecla negra del fa♯ i el polze al la.",
                  picture: .keyboard(chordKeys(leftD, right: false, flat: false, fingers: reFingers))),
            chordNotes("Toca'n les notes, d'una en una: re, fa sostingut i la.", leftD, flat: false, fingers: reFingers),
            chordRhythm("El re major, ple, quatre vegades.", four(leftD), leftD, fingers: reFingers),
            chordListen("Del sol al re: tota la mà es mou. El dit 5 passa del si al re.", solRe, [47, lD, 54, lG, lA], fingers: [:]),
            chordRhythm("Toca-ho: quatre de sol i quatre de re.", solRe, [47, lD, 54, lG, lA], fingers: [:]),
            chordListen("Sol, do, re i sol: els acords del minuet que ve.", solDoReSol, [47, lC, lD, lE, 54, lG, lA], fingers: [:]),
            chordRhythm("Toca'ls. Ara ja no hi ha números: els dits els tries tu, com t'hagin anat bé.", solDoReSol, [47, lC, lD, lE, 54, lG, lA], rounds: 1, fingers: [:]),
        ]
    )

    // 63 · Minuet en sol (de l'àlbum d'Anna Magdalena Bach, de Christian Petzold)
    private static let minuetMel = mel("""
        d5 g4:0.5 a4:0.5 b4:0.5 c5:0.5 | d5 g4 g4 | e5 c5:0.5 d5:0.5 e5:0.5 f#5:0.5 | g5 g4 g4 |
        c5 d5:0.5 c5:0.5 b4:0.5 a4:0.5 | b4 c5:0.5 b4:0.5 a4:0.5 g4:0.5 | f#4 g4:0.5 a4:0.5 b4:0.5 g4:0.5 | a4:3 |
        d5 g4:0.5 a4:0.5 b4:0.5 c5:0.5 | d5 g4 g4 | e5 c5:0.5 d5:0.5 e5:0.5 f#5:0.5 | g5 g4 g4 |
        c5 d5:0.5 c5:0.5 b4:0.5 a4:0.5 | b4 c5:0.5 b4:0.5 a4:0.5 g4:0.5 | a4 b4:0.5 a4:0.5 g4:0.5 f#4:0.5 | g4:3
        """)
    private static let minuetChords = [leftG, leftG, leftC, leftG, leftAm, leftG, leftD, leftD, leftG, leftG, leftC, leftG, leftAm, leftG, leftD, leftG]
    /// La segona part: comença dalt de tot, al si, passa pel la major (amb do sostingut) i torna a baixar cap al sol.
    private static let minuetMelB = mel("""
        b5 g5:0.5 a5:0.5 b5:0.5 g5:0.5 | a5 d5:0.5 e5:0.5 f#5:0.5 d5:0.5 | g5 e5:0.5 f#5:0.5 g5:0.5 d5:0.5 | c#5 b4:0.5 c#5:0.5 a4 |
        a4:0.5 b4:0.5 c#5:0.5 d5:0.5 e5:0.5 f#5:0.5 | g5 f#5 e5 | f#5 a4 c#5 | d5:3 |
        d5 g4:0.5 f#4:0.5 g4 | e5 g4:0.5 f#4:0.5 g4 | d5 c5 b4 | a4:0.5 g4:0.5 f#4:0.5 g4:0.5 a4 |
        d4:0.5 e4:0.5 f#4:0.5 g4:0.5 a4:0.5 b4:0.5 | c5 b4 a4 | b4:0.5 d5:0.5 g4 f#4 | g4:3
        """)
    /// Mi menor i la major (amb el do sostingut a sota), només a la segona part.
    private static let leftEm = [lE, lG, 59], leftA = [49, lE, lA]
    private static let minuetChordsB = [leftG, leftD, leftEm, leftA, leftA, leftEm, leftA, leftD, leftG, leftC, leftG, leftD, leftD, leftAm, leftD, leftG]
    private static let minuetSegona = song(minuetMelB, play(minuetChordsB, .bassFirst), meter: 3)
    /// La primera vegada, el baix a l'u i l'acord al dos; la segona, de vals: «um-pa-pa».
    private static let minuetPrimera = song(minuetMel, play(minuetChords, .bassFirst), meter: 3)
    private static let minuetVals = song(minuetMel, play(Array(minuetChords.prefix(15)), .waltz) + [(leftG, .held)], meter: 3)
    /// La peça sencera: la primera part i la segona, una vegada cada una.
    private static let minuetTot = minuetPrimera + minuetSegona

    static let minuet = Lesson(
        id: "11-minuet", number: 63,
        title: "Minuet en sol",
        summary: "Bach: una dansa de tres per quatre",
        minutes: 25,
        steps: [
            .look(text: "Un minuet és una dansa de tres cops. Aquest és dels més tocats del món: és a l'àlbum que Bach va fer per a la seva dona, Anna Magdalena. Té dues parts de setze compassos. Està en sol: cada fa és fa sostingut. La dreta puja i baixa i la mà s'ha de moure. L'esquerra fa el baix a l'u i l'acord al dos; a la primera part també aprendràs a fer-la de vals. Al teclat ja no hi ha números de dit. Toca'l de costat.",
                  picture: .symbol("music.note.list")),
            bothListen("Escolta'l a la seva velocitat: la primera part i la segona.", minuetTot, fingers: noFingers, meter: 3, bpm: 116),
            handRhythm("La primera frase de la dreta. Les corxeres, dues a cada cop.", measures(minuetMel, 0..<4, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            handRhythm("La segona frase. Al final, el fa sostingut i un la de tres cops.", measures(minuetMel, 4..<8, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            handRhythm("Tota la primera part, amb la dreta: setze compassos.", minuetMel, rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("L'esquerra sola: el baix a l'u i l'acord al dos. Sol, sol, do i sol.", song([], play([leftG, leftG, leftC, leftG], .bassFirst), meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothListen("Els quatre primers compassos, amb les dues mans.", measures(minuetPrimera, 0..<4, meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("Toca'ls.", measures(minuetPrimera, 0..<4, meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothListen("Els quatre següents: la menor, sol i re.", measures(minuetPrimera, 4..<8, meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("Toca'ls. Mentre la dreta aguanta el la, l'esquerra toca l'acord.", measures(minuetPrimera, 4..<8, meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("La primera vegada sencera.", minuetPrimera, rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("El vals sol, amb l'esquerra: «um-pa-pa». Sol, sol, do i sol.", song([], play([leftG, leftG, leftC, leftG], .waltz), meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothListen("Els quatre primers compassos, en vals.", measures(minuetVals, 0..<4, meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("Toca'ls. Les dues mans toquen a cada cop.", measures(minuetVals, 0..<4, meter: 3), fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("La segona vegada sencera, en vals.", minuetVals, rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("I ara la primera meitat del vals, més de pressa, com es balla. Si va massa de pressa, tria «Lent».", measures(minuetVals, 0..<8, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 100),
            handRhythm("La segona part, amb la dreta. Comença dalt de tot, al si, i baixa. Al compàs 4 surt el do sostingut.", measures(minuetMelB, 0..<4, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            handRhythm("Els quatre següents: una escala que puja fins al sol i acaba al re.", measures(minuetMelB, 4..<8, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            handRhythm("La segona meitat: torna a baixar cap al sol. Al compàs 13, una escala que puja des del re.", measures(minuetMelB, 8..<16, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            bothListen("La segona part, amb les dues mans. L'esquerra, com a la primera: el baix a l'u i l'acord al dos.", minuetSegona, fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("Toca'n la primera meitat. Hi ha dos acords nous: mi menor i la major, amb el do sostingut a sota.", measures(minuetSegona, 0..<8, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("I la segona meitat.", measures(minuetSegona, 8..<16, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
            bothRhythm("El minuet sencer: la primera part i la segona.", minuetTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 80),
        ],
        isPiece: true
    )

    // 64 · Per a Elisa (Beethoven): el tema, la segona part i el tema
    /// L'esquerra de «Per a Elisa»: tres notes cap amunt, de mig en mig cop. La del la (la, mi, la) i la del mi (mi, sol♯, si).
    private static let elisaLa = [45, 52, 57], elisaMi = [52, 56, 59]
    /// Un compàs del tema: la dreta comença amb l'esquerra i, quan l'esquerra ha pujat, en continua tres més.
    private static func elisaBar(_ left: [Int], _ right: String) -> [Tone] {
        let first = mel(right)
        let upper = Array(first.dropFirst())
        return [Tone(midi: first[0].midi, beats: 0.5, also: left[0])] + left.dropFirst().map { Tone(midi: $0, beats: 0.5) } + upper
    }
    private static let elisaGir = mel("e5:0.5 d#5:0.5 e5:0.5 b4:0.5 d5:0.5 c5:0.5")
    private static let elisaFrase = elisaGir + elisaBar(elisaLa, "a4:0.5 c4:0.5 e4:0.5 a4:0.5") + elisaBar(elisaMi, "b4:0.5 e4:0.5 g#4:0.5 b4:0.5")
        + elisaBar(elisaLa, "c5:0.5 e4:0.5 e5:0.5 d#5:0.5") + elisaGir + elisaBar(elisaLa, "a4:0.5 c4:0.5 e4:0.5 a4:0.5")
        + elisaBar(elisaMi, "b4:0.5 e4:0.5 c5:0.5 b4:0.5")
    private static let elisaTorna = elisaBar(elisaLa, "a4:0.5 r:0.5 e5:0.5 d#5:0.5")
    private static let elisaFi = elisaBar(elisaLa, "a4:0.5 r:1.5")
    private static let elisaInici = mel("r:2 e5:0.5 d#5:0.5")
    private static let elisaPrimera = elisaInici + elisaFrase + elisaTorna
    /// La segona vegada, el tema acaba pujant (la, si, do, re) cap a la segona part.
    private static let elisaVolta = elisaBar(elisaLa, "a4:0.5 b4:0.5 c5:0.5 d5:0.5")
    /// El tema dues vegades, acabat al la, per practicar-lo sol.
    private static let elisaTema = elisaPrimera + elisaFrase + elisaFi
    /// Un compàs de la segona part: la dreta aguanta una nota mentre l'esquerra puja, i després en fa tres més, baixant.
    private static func elisaAguanta(_ left: [Int], _ held: Int, _ right: String) -> [Tone] {
        [Tone(midi: held, beats: 0.5, hold: 1.5, also: left[0], alsoHold: 0.5)] + left.dropFirst().map { Tone(midi: $0, beats: 0.5) } + mel(right)
    }
    /// La segona part, en do major: do, sol i la menor. L'esquerra del do va do, mi, sol perquè quedi tota a la clau de fa.
    private static let elisaSegona = elisaAguanta([48, 52, 55], 76, "g4:0.5 f5:0.5 e5:0.5") + elisaAguanta([43, 55, 59], 74, "f4:0.5 e5:0.5 d5:0.5")
        + elisaAguanta([45, 52, 57], 72, "e4:0.5 d5:0.5 c5:0.5")
    /// Torna cap al tema: l'acord de mi i el balanceig.
    private static let elisaPont = elisaBar(elisaMi, "b4:0.5 r:0.5 e5:0.5 d#5:0.5")
    /// Per practicar la segona part sola: amb la pujada del davant, i acaba al si.
    private static let elisaSegonaSola = elisaVolta + elisaSegona + elisaBar(elisaMi, "b4:0.5 r:1.5")
    private static let elisaTot = elisaPrimera + elisaFrase + elisaVolta + elisaSegona + elisaPont + elisaFrase + elisaFi

    static let elisa = Lesson(
        id: "11-elisa", number: 64,
        title: "Per a Elisa",
        summary: "Beethoven: les dues mans s'alternen",
        minutes: 20,
        steps: [
            .look(text: "Potser la melodia de piano més coneguda del món, de Beethoven. Comença balancejant-se entre el mi i el re sostingut, la tecla negra just a sota. Després les dues mans s'alternen: l'esquerra fa tres notes cap amunt i la dreta en continua tres més, com si fos una sola mà. Aquí s'escriu més lenta que l'original, perquè cada nota duri mig cop. Toca-la de costat.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-la a la seva velocitat: el tema dues vegades, la segona part i el tema un altre cop, com sona a la peça.", elisaTot, fingers: noFingers, meter: 3, bpm: 104),
            handRhythm("El balanceig, amb la dreta: mi, re sostingut, mi, re sostingut, mi, si, re i do.", elisaInici + elisaGir + mel("a4:3"), fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("L'esquerra sola, cap amunt: la, mi, la. I després mi, sol sostingut, si.", mel("a2:0.5 e3:0.5 a3:0.5 r:1.5 e3:0.5 g#3:0.5 b3:0.5 r:1.5"), fingers: noFingers, meter: 3, bpm: 72),
            bothListen("Les dues mans s'alternen: l'esquerra puja tres notes i la dreta en fa tres més.", Array(measures(elisaFrase, 1..<4, meter: 3)), fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-ho. Cada nota, mig cop: sense parar entre una mà i l'altra.", Array(measures(elisaFrase, 1..<4, meter: 3)), fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La primera frase sencera, amb el balanceig al començament.", elisaPrimera, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la.", elisaPrimera, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("El tema dues vegades, com a la partitura de Beethoven.", elisaTema, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La segona part, més tranquil·la: la dreta aguanta una nota mentre l'esquerra puja, i després baixa a poc a poc.", elisaSegonaSola, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la. Comença amb la pujada que la lliga al tema: la, si, do, re.", elisaSegonaSola, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Tot sencer: el tema dues vegades, la segona part i el tema un cop més, i acaba al la. Si s'encalla, no passa res: ja la saps a trossos.", elisaTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("I ara a la seva velocitat. Si va massa de pressa, tria «Lent».", elisaTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 104),
        ],
        isPiece: true
    )

    // 65 · Ciutat de nit (peça pròpia)
    private static let ciutatEstrofaMel = mel("""
        r:0.5 e4:0.5 e4:0.5 e4:0.5 d4 c4 | r:0.5 f4:0.5 f4:0.5 f4:0.5 e4 d4 | r:0.5 e4:0.5 g4 e4:0.5 d4:1.5 | d4:3 r |
        r:0.5 e4:0.5 e4:0.5 e4:0.5 d4 c4 | r:0.5 f4:0.5 f4:0.5 f4:0.5 e4 d4 | r:0.5 d4:0.5 e4:0.5 f4:0.5 g4:1.5 f4:0.5 | e4:4
        """)
    private static let ciutatTornadaMel = mel("""
        g4:1.5 g4:0.5 r:0.5 a4:0.5 g4 | g4:1.5 f4:0.5 r:0.5 e4:0.5 d4 | e4:1.5 e4:0.5 r:0.5 g4:0.5 e4 | f4:1.5 e4:0.5 c4:2 |
        g4:1.5 g4:0.5 r:0.5 a4:0.5 g4 | g4:1.5 a4:0.5 r:0.5 g4:0.5 f4 | e4:0.5 f4:0.5 e4:0.5 d4:0.5 c4 d4 | c4:4
        """)
    private static let ciutatEstrofa = song(ciutatEstrofaMel, play([leftAm, leftF, leftC, leftG, leftAm, leftF, leftG, leftC], .pop))
    private static let ciutatTornada = song(ciutatTornadaMel, play([leftC, leftG, leftAm, leftF, leftC, leftG, leftF, leftC], .beats))
    private static let ciutatTornadaFi = song(ciutatTornadaMel, play([leftC, leftG, leftAm, leftF, leftC, leftG, leftF], .beats) + [(leftC, .held)])
    private static let ciutatMeitat = ciutatEstrofa + ciutatTornada
    private static let ciutatTota = ciutatMeitat + ciutatEstrofa + ciutatTornadaFi

    static let ciutatDeNit = Lesson(
        id: "11-ciutat", number: 65,
        title: "Ciutat de nit",
        summary: "Pop amb síncopes: notes que cauen entre cops",
        minutes: 16,
        steps: [
.look(text: "L'última del nivell 3, feta per a Clau, sona com una cançó de ràdio de nit. Té síncopes: notes que no cauen sobre el cop, sinó entremig. A l'estrofa, la dreta entra sempre mig cop tard, amb tres notes repetides, mentre l'esquerra fa el ritme del pop. A la tornada, l'esquerra marca els quatre cops i la dreta fa un silenci curt abans de cada salt. Trenta-dos compassos.",
                  picture: .symbol("moon.haze.fill")),
            bothListen("Escolta-la a la seva velocitat.", ciutatTota, fingers: noFingers, bpm: 100),
            handRhythm("L'entrada de l'estrofa, amb la dreta: silenci de mig cop i tres notes repetides. Dos compassos.", measures(ciutatEstrofaMel, 0..<2), fingers: noFingers, bpm: 80),
            handRhythm("La melodia de l'estrofa, amb la dreta.", ciutatEstrofaMel, rounds: 1, fingers: noFingers, bpm: 80),
            handRhythm("La de la tornada. Atent als silencis de mig cop abans del la i del mi.", ciutatTornadaMel, rounds: 1, fingers: noFingers, bpm: 80),
            bothRhythm("El ritme del pop sol, amb l'esquerra: la menor, fa, do i sol.", song([], play([leftAm, leftF, leftC, leftG], .pop)), fingers: noFingers, bpm: 80),
            bothListen("La primera meitat de l'estrofa, amb les dues mans.", measures(ciutatEstrofa, 0..<4), fingers: noFingers, bpm: 80),
            bothRhythm("Toca-la. L'esquerra comença; la dreta entra mig cop després.", measures(ciutatEstrofa, 0..<4), fingers: noFingers, bpm: 80),
            bothListen("La segona meitat de l'estrofa.", measures(ciutatEstrofa, 4..<8), fingers: noFingers, bpm: 80),
            bothRhythm("Toca-la.", measures(ciutatEstrofa, 4..<8), fingers: noFingers, bpm: 80),
            bothListen("La primera meitat de la tornada: l'esquerra, a cada cop.", measures(ciutatTornada, 0..<4), fingers: noFingers, bpm: 80),
            bothRhythm("Toca-la.", measures(ciutatTornada, 0..<4), fingers: noFingers, bpm: 80),
            bothListen("La segona meitat de la tornada: acaba al do.", measures(ciutatTornada, 4..<8), fingers: noFingers, bpm: 80),
            bothRhythm("Toca-la.", measures(ciutatTornada, 4..<8), fingers: noFingers, bpm: 80),
            bothRhythm("L'estrofa i la tornada seguides.", ciutatMeitat, rounds: 1, fingers: noFingers, bpm: 80),
            bothRhythm("Tota sencera. Si s'encalla, no passa res: ja la saps a trossos.", ciutatTota, rounds: 1, fingers: noFingers, bpm: 80),
            bothRhythm("I ara l'estrofa més de pressa. Si va massa de pressa, tria «Lent».", ciutatEstrofa, rounds: 1, fingers: noFingers, bpm: 92),
        ],
        isPiece: true
    )

    // MARK: Etapa 12 · Nivell 4

    static let stage12 = Stage(
        id: 12,
        title: "El baix d'Alberti",
        summary: "L'esquerra desplega l'acord, nota a nota",
        lessons: [alberti, vousDiraiJe, sonatina]
    )

    // 66
    /// Els dits de l'esquerra per als tres acords desplegats: el 5 a baix, el polze a dalt; al de fa, el 2 al fa.
    private static let albertiFingers = [lC: 5, lE: 3, lG: 1, lF: 2, lA: 1, 47: 5, lD: 3, C: 1, D: 2, E: 3, F: 4, G: 5]
    private static let albertiDo = song([], play([leftC, leftC], .alberti) + [(leftC, .held)])
    private static let albertiFa = song([], play([leftF, leftF], .alberti) + [(leftF, .held)])
    private static let albertiSol = song([], play([leftG, leftG], .alberti) + [(leftG, .held)])
    private static let albertiTres = song([], play([leftC, leftF, leftG], .alberti) + [(leftC, .held)])
    private static let albertiLlargues = song(mel("e4:4 f4:4 d4:4 c4:4"), play([leftC, leftF, leftG], .alberti) + [(leftC, .held)])
    private static let albertiBlanques = song(mel("e4:2 g4:2 f4:2 a4:2 d4:2 f4:2 e4:4"), play([leftC, leftF, leftG], .alberti) + [(leftC, .held)])

    static let alberti = Lesson(
        id: "12-alberti", number: 66,
        title: "El baix d'Alberti",
        summary: "Un acord, nota a nota: baix, dalt, mig, dalt",
        minutes: 10,
        steps: [
            .look(text: "Al nivell 4, l'esquerra ja no toca els acords plens: els desplega. El baix d'Alberti en toca les notes d'una en una, de mig en mig cop: la de baix, la de dalt, la del mig i la de dalt. Amb el do: do, sol, mi, sol. Porta el nom de Domenico Alberti, un músic italià; Mozart i Haydn el feien servir molt. Toca-ho de costat.",
                  picture: .keyboard(chordKeys(leftC, right: false, flat: false, fingers: [lC: 5, lE: 3, lG: 1]))),
            bothListen("Escolta'l amb l'acord de do: do, sol, mi, sol, dues vegades a cada compàs. Al final, l'acord sencer.", albertiDo, fingers: albertiFingers),
            bothRhythm("Toca'l. Dit 5, polze, dit 3, polze: la mà no es mou, només els dits.", albertiDo, fingers: albertiFingers),
            bothListen("Amb l'acord de fa, el dit 5 no es mou del do: do, la, fa, la.", albertiFa, fingers: albertiFingers),
            bothRhythm("Toca'l.", albertiFa, fingers: albertiFingers),
            bothListen("Amb el de sol, el dit 5 baixa al si: si, sol, re, sol.", albertiSol, fingers: albertiFingers),
            bothRhythm("Toca'l.", albertiSol, fingers: albertiFingers),
            bothListen("Do, fa i sol, un compàs de cada, i acaba a l'acord de do.", albertiTres, fingers: albertiFingers),
            bothRhythm("Toca-ho. Als canvis, el polze és el que menys es mou.", albertiTres, fingers: albertiFingers),
            bothListen("Ara amb la dreta: una nota llarga a cada compàs, mi, fa, re i do, mentre l'esquerra desplega.", albertiLlargues, fingers: albertiFingers),
            bothRhythm("Toca-ho. La dreta entra amb el primer do de l'esquerra i s'aguanta.", albertiLlargues, fingers: albertiFingers),
            bothListen("I ara dues notes a cada compàs, a la dreta.", albertiBlanques, fingers: albertiFingers),
            bothRhythm("Toca-ho.", albertiBlanques, rounds: 1, fingers: albertiFingers),
        ]
    )

    // 67 · «Ah! vous dirai-je, maman» (cançó popular francesa; Mozart en va fer dotze variacions)
    private static let vousMel = mel("""
        c4 c4 g4 g4 | a4 a4 g4:2 | f4 f4 e4 e4 | d4 d4 c4:2 |
        g4 g4 f4 f4 | e4 e4 d4:2 | g4 g4 f4 f4 | e4 e4 d4:2 |
        c4 c4 g4 g4 | a4 a4 g4:2 | f4 f4 e4 e4 | d4 d4 c4:2
        """)
    /// Un acord a cada mig compàs: el baix d'Alberti en fa quatre notes.
    private static let vousAcords = [leftC, leftC, leftF, leftC, leftF, leftC, leftG, leftC,
                                     leftC, leftF, leftC, leftG, leftC, leftF, leftC, leftG,
                                     leftC, leftC, leftF, leftC, leftF, leftC, leftG]
    private static let vousTot = song(vousMel, play(vousAcords, .alberti) + [(leftC, .held)], meter: 2)
    private static let vousA = measures(vousTot, 0..<4)
    private static let vousB = measures(vousTot, 4..<8)

    static let vousDiraiJe = Lesson(
        id: "12-vous", number: 67,
        title: "Ah, vous dirai-je, maman",
        summary: "La cançó de Mozart, amb el baix d'Alberti",
        minutes: 15,
        steps: [
            .look(text: "Una cançó francesa de fa més de dos-cents cinquanta anys, la mateixa melodia que «Estrelleta». Mozart en va fer dotze variacions per a piano. L'esquerra hi fa el baix d'Alberti i canvia d'acord a cada mig compàs: do, fa i sol, els de la lliçó d'abans. La dreta va del do al la. Dotze compassos. Toca-la de costat.",
                  picture: .symbol("sparkles")),
            bothListen("Escolta-la sencera.", vousTot, fingers: noFingers, bpm: 72),
            handRhythm("La melodia, amb la dreta: la primera part, quatre compassos.", measures(vousMel, 0..<4), fingers: noFingers),
            handRhythm("La del mig: dues frases iguals, que baixen del sol al re.", measures(vousMel, 4..<8), fingers: noFingers),
            bothRhythm("L'esquerra sola, la primera part: do, do, fa, do, fa, do, sol i do. Cada acord, quatre notes.", song([], play(Array(vousAcords.prefix(8)), .alberti), meter: 2), fingers: noFingers),
            bothListen("Els dos primers compassos, amb les dues mans.", measures(vousTot, 0..<2), fingers: noFingers),
            bothRhythm("Toca'ls. La dreta toca amb la primera i la tercera nota de l'esquerra.", measures(vousTot, 0..<2), fingers: noFingers),
            bothListen("Els dos següents: acaba al do.", measures(vousTot, 2..<4), fingers: noFingers),
            bothRhythm("Toca'ls.", measures(vousTot, 2..<4), fingers: noFingers),
            bothRhythm("La primera part sencera.", vousA, rounds: 1, fingers: noFingers),
            bothRhythm("L'esquerra sola, la part del mig: do, fa, do i sol, dues vegades.", song([], play(Array(vousAcords[8..<16]), .alberti), meter: 2), fingers: noFingers),
            bothListen("La part del mig, amb les dues mans.", vousB, fingers: noFingers),
            bothRhythm("Toca-la. Les dues frases són iguals.", vousB, rounds: 1, fingers: noFingers),
            bothRhythm("Tota sencera: la tercera part és com la primera. Si s'encalla, no passa res: ja la saps a trossos.", vousTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", vousTot, rounds: 1, fingers: noFingers, bpm: 80),
        ],
        isPiece: true
    )

    // 68 · Sonatina en do (peça pròpia)
    private static let sonatinaMelA = mel("""
        e4 g4 c5 g4 | f4:0.5 e4:0.5 d4 g4:2 | e4 g4 c5 e5 | d5:0.5 c5:0.5 b4 c5:2
        """)
    private static let sonatinaMelB = mel("""
        a4 c5 f5 c5 | g4 c5 e5 c5 | f4 a4 d5 b4 | b4:2 g4:2
        """)
    private static let sonatinaAcordsA = [leftC, leftC, leftG, leftG, leftC, leftC, leftG, leftC]
    private static let sonatinaAcordsB = [leftF, leftF, leftC, leftC, leftF, leftG, leftG, leftG]
    private static let sonatinaA = song(sonatinaMelA, play(sonatinaAcordsA, .alberti), meter: 2)
    private static let sonatinaB = song(sonatinaMelB, play(sonatinaAcordsB, .alberti), meter: 2)
    private static let sonatinaFi = song(sonatinaMelA, play(Array(sonatinaAcordsA.prefix(7)), .alberti) + [(leftC, .held)], meter: 2)
    private static let sonatinaTota = sonatinaA + sonatinaB + sonatinaFi

    static let sonatina = Lesson(
        id: "12-sonatina", number: 68,
        title: "Sonatina en do",
        summary: "La peça de l'etapa: la dreta canta, l'esquerra desplega",
        minutes: 15,
        steps: [
            .look(text: "Una sonatina és una sonata petita, la mena de peça que Mozart i Clementi escrivien per als alumnes. Aquesta, feta per a Clau, té tres parts de quatre compassos: la primera, la del mig, que va cap al fa i acaba esperant al sol, i la primera un altre cop. L'esquerra fa el baix d'Alberti. Toca-la de costat.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-la sencera.", sonatinaTota, fingers: noFingers, bpm: 72),
            handRhythm("La primera part, amb la dreta. Comença desplegant l'acord de do, com l'esquerra.", sonatinaMelA, fingers: noFingers),
            bothRhythm("L'esquerra sola, la primera part: do, sol, do, i sol i do al final.", song([], play(sonatinaAcordsA, .alberti), meter: 2), fingers: noFingers),
            bothListen("La primera part, amb les dues mans.", sonatinaA, fingers: noFingers),
            bothRhythm("Toca els dos primers compassos.", measures(sonatinaA, 0..<2), fingers: noFingers),
            bothRhythm("Els dos següents. Al final, el si i el do: la dreta torna a casa.", measures(sonatinaA, 2..<4), fingers: noFingers),
            bothRhythm("La primera part sencera.", sonatinaA, rounds: 1, fingers: noFingers),
            handRhythm("La part del mig, amb la dreta: puja al fa i al mi, i acaba al sol.", sonatinaMelB, fingers: noFingers),
            bothRhythm("L'esquerra sola: fa, do, fa i sol, i el sol s'allarga fins al final.", song([], play(sonatinaAcordsB, .alberti), meter: 2), fingers: noFingers),
            bothListen("La part del mig, amb les dues mans.", sonatinaB, fingers: noFingers),
            bothRhythm("Toca-la.", sonatinaB, rounds: 1, fingers: noFingers),
            bothRhythm("Tota sencera: la primera part, la del mig i la primera un altre cop, que acaba a l'acord de do. Si s'encalla, no passa res: ja la saps a trossos.", sonatinaTota, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", sonatinaTota, rounds: 1, fingers: noFingers, bpm: 80),
        ],
        isPiece: true
    )


    // MARK: Etapa 13 · Nivell 4

    static let stage13 = Stage(
        id: 13,
        title: "Tonalitats noves",
        summary: "Les escales de re i de fa, amb tecles negres",
        lessons: [escalaRe, canon, frereJacques]
    )

    /// Un teclat per a les escales noves: les tecles marcades, amb el nom i el dit. Amb `flat`, les negres es diuen pel bemoll.
    private static func keyKeys(_ marked: [Int], fingers: [Int: Int], flat: Bool = false, low: Int, high: Int, _ score: Score? = nil) -> Keyboard {
        var keyboard = Keyboard(low: low, high: high, marked: marked, fingers: fingers.filter { marked.contains($0.key) })
        if flat { keyboard.flats = Set(marked.filter(Music.isBlack).map(Music.pitchClass)) }
        if score == nil || score?.names == true {
            for key in marked { keyboard.names[key] = Music.name(key, flat: flat) }
        }
        keyboard.score = score
        return keyboard
    }

    // 69
    /// L'escala de re major amb la dreta: 1, 2, 3, el polze per sota al sol, i 1, 2, 3, 4, 5.
    private static let reScale = [62, 64, 66, 67, 69, 71, 73, 74]
    private static let reFingersRight = [62: 1, 64: 2, 66: 3, 67: 1, 69: 2, 71: 3, 73: 4, 74: 5]
    private static let reBaix = mel("d4 e4 f#4 g4")
    private static let reDalt = mel("g4 a4 b4 c#5 d5:4")
    private static let reAmunt = mel("d4 e4 f#4 g4 a4 b4 c#5 d5")
    private static let reAnarTornar = reAmunt + mel("c#5 b4 a4 g4 f#4 e4 d4:2")
    private static func reKeys(_ marked: [Int], _ score: Score? = nil) -> Keyboard {
        keyKeys(marked, fingers: reFingersRight, low: 62, high: 74, score)
    }
    private static func reRhythm(_ text: String, _ notes: [Tone], _ marked: [Int], names: Bool = false, rounds: Int = 2) -> Step {
        .rhythm(text: text, tones: notes, bpm: 60, rounds: rounds, keyboard: reKeys(marked, bars(notes, names: names)))
    }
    private static func reListen(_ text: String, _ notes: [Tone], _ marked: [Int], names: Bool = false) -> Step {
        .listen(text: text, tones: notes, bpm: 60, keyboard: reKeys(marked, bars(notes, names: names)), pulse: true)
    }
    /// Del re al la, el polze no es mou: re, fa♯ i la passen a do♯, mi i la.
    private static let laFingers = [49: 5, lE: 3, lA: 1]
    private static let reLa = four(leftD) + four(leftA) + four(leftD) + four(leftA)
    private static let reCancoMel = mel("d4 e4 f#4 g4 | a4:2 f#4:2 | g4 e4 c#5 e4 | d4:4")
    private static let reCanco = song(reCancoMel, play([leftD, leftD, leftA], .alberti) + [(leftD, .held)])

    static let escalaRe = Lesson(
        id: "13-escala-re", number: 69,
        title: "L'escala de re major",
        summary: "Una escala amb dues tecles negres",
        minutes: 9,
        steps: [
            .look(text: "Fins ara, les escales anaven de do a do per les blanques. Si comences al re, perquè soni igual de contenta calen dues tecles negres: el fa sostingut i el do sostingut. És l'escala de re major, la de moltes peces de violí. Els dits, com la de do: 1, 2, 3, el polze per sota, i 1, 2, 3, 4, 5.",
                  picture: .keyboard(reKeys(reScale))),
            .play("Sense pols: busca les dues tecles negres, el fa sostingut amb el dit 3 i el do sostingut amb el 4.",
                  [Goal(accept: .exact(66), label: "fa♯", key: 66), Goal(accept: .exact(73), label: "do♯", key: 73)],
                  rounds: 3, keyboard: reKeys([66, 73])),
            reRhythm("La primera meitat: re, mi, fa sostingut, i el polze passa per sota cap al sol.", reBaix, [62, 64, 66, 67], names: true),
            reRhythm("La segona: del sol al re de dalt. El dit 4 toca el do sostingut i el 5 aguanta el re.", reDalt, [67, 69, 71, 73, 74], names: true),
            reListen("L'escala sencera, pujant.", reAmunt, reScale, names: true),
            reRhythm("Toca-la.", reAmunt, reScale, names: true),
            reRhythm("Anar i tornar. De baixada, el dit 3 passa per sobre del polze, del sol al fa sostingut.", reAnarTornar, reScale, rounds: 1),
            chordNotes("L'acord de re amb l'esquerra, d'una en una: re, fa sostingut i la.", leftD, flat: false, fingers: reFingers),
            chordNotes("I el de la major: do sostingut, mi i la. El polze no es mou: és el mateix la.", leftA, flat: false, fingers: laFingers),
            chordRhythm("Re i la, quatre de cada, dues vegades. Al canvi, només baixen el dit 5 i el 3.", reLa, [49, lD, lE, 54, lA], fingers: reFingers.merging(laFingers) { first, _ in first }),
            bothListen("Una melodia curta en re, amb el baix d'Alberti a l'esquerra: re, re, la i re.", reCanco, fingers: noFingers),
            bothRhythm("Toca-la.", reCanco, fingers: noFingers),
        ]
    )

    // 70 · Cànon en re (Johann Pachelbel, cap al 1680)
    /// El baix del cànon: vuit notes que es repeteixen sempre. El sisè re va amunt i no avall, perquè l'esquerra no baixi tant.
    private static let canonBaix = [50, 45, 47, 42, 43, 50, 43, 45]
    private static let canonA = mel("f#5:2 e5:2 d5:2 c#5:2 b4:2 a4:2 b4:2 c#5:2")
    private static let canonB = mel("d5:2 c#5:2 b4:2 a4:2 g4:2 f#4:2 g4:2 e4:2")
    /// L'esquerra toca cada nota del baix dues vegades, a cada cop: així el pols no es perd mentre la dreta aguanta.
    private static let canonCops = play(canonBaix.flatMap { [[$0], [$0]] }, .held)
    private static let canonBaixSol = song([], canonCops, meter: 1)
    private static let canonPrimera = song(canonA, canonCops, meter: 1)
    private static let canonSegona = song(canonB, canonCops, meter: 1)
    /// Les notes d'una frase, sense pols: per trobar-les abans de tocar-les a temps.
    private static func canonNotes(_ text: String, _ line: [Tone]) -> Step {
        .play(text, line.map { Goal(accept: .exact($0.midi), label: Music.name($0.midi), key: $0.midi) }, rounds: 2,
              keyboard: Keyboard(low: 62, high: 79, marked: Array(Set(line.map(\.midi))).sorted()))
    }
    private static let canonFi = song(mel("d5:4"), [([50, 54, 57], .held)])
    private static let canonTot = canonPrimera + canonSegona + canonFi

    static let canon = Lesson(
        id: "13-canon", number: 70,
        title: "El cànon de Pachelbel",
        summary: "Un baix de vuit notes que no para mai",
        minutes: 12,
        steps: [
            .look(text: "Johann Pachelbel el va escriure fa més de tres-cents anys, i encara sona a moltes bodes. Tot el cànon és a sobre d'un baix de vuit notes que es repeteix sempre: re, la, si, fa sostingut, sol, re, sol, la. Al de debò, tres violins hi toquen la mateixa melodia, cadascun una mica més tard que l'anterior. Aquí, l'esquerra fa el baix, a cada cop, i la dreta les dues primeres frases. Està en re: els fa i els do són sostinguts. Toca-ho de costat.",
                  picture: .symbol("music.note.list")),
            bothListen("Escolta-ho.", canonTot, fingers: noFingers, bpm: 60),
            bothRhythm("L'esquerra sola: el baix, cada nota dues vegades, una a cada cop.", canonBaixSol, fingers: noFingers),
            canonNotes("Sense pols: les vuit notes de la primera frase, amb la dreta. Baixa des del fa sostingut.", canonA),
            bothListen("La primera frase, amb les dues mans. L'esquerra toca a cada cop; la dreta, un cop sí i un no.", canonPrimera, fingers: noFingers),
            bothRhythm("Toca-la.", canonPrimera, rounds: 1, fingers: noFingers),
            canonNotes("Sense pols: les de la segona frase, començant al re.", canonB),
            bothListen("La segona frase, amb les dues mans. El baix és el mateix.", canonSegona, fingers: noFingers),
            bothRhythm("Toca-la.", canonSegona, rounds: 1, fingers: noFingers),
            bothRhythm("Les dues frases seguides, i l'acord de re per acabar.", canonTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", canonTot, rounds: 1, fingers: noFingers, bpm: 72),
        ],
        isPiece: true
    )

    // 71 · «Frère Jacques» (cançó popular francesa), en fa major
    /// L'escala de fa major amb la dreta: 1, 2, 3, 4 (el si bemoll) i el polze per sota al do, i 1, 2, 3, 4.
    private static let faScale = [65, 67, 69, 70, 72, 74, 76, 77]
    private static let faFingers = [65: 1, 67: 2, 69: 3, 70: 4, 72: 1, 74: 2, 76: 3, 77: 4]
    private static let faBaix = mel("f4 g4 a4 bb4 c5:4")
    private static let faAmunt = mel("f4 g4 a4 bb4 c5 d5 e5 f5")
    private static let faAnarTornar = faAmunt + mel("e5 d5 c5 bb4 a4 g4 f4:2")
    private static func faKeys(_ marked: [Int], _ score: Score? = nil) -> Keyboard {
        keyKeys(marked, fingers: faFingers, flat: true, low: 60, high: 77, score)
    }
    private static func faRhythm(_ text: String, _ notes: [Tone], _ marked: [Int], names: Bool = false, rounds: Int = 2) -> Step {
        .rhythm(text: text, tones: notes, bpm: 60, rounds: rounds, keyboard: faKeys(marked, bars(notes, names: names)))
    }
    private static let jacquesMel = mel("""
        f4 g4 a4 f4 | f4 g4 a4 f4 | a4 bb4 c5:2 | a4 bb4 c5:2 |
        c5:0.5 d5:0.5 c5:0.5 bb4:0.5 a4 f4 | c5:0.5 d5:0.5 c5:0.5 bb4:0.5 a4 f4 | f4 c4 f4:2 | f4 c4 f4:2
        """)
    /// L'acord de fa amb l'esquerra, des del fa greu: fa, la, do. El baix a l'u i al tres, la resta al dos i al quatre.
    private static let leftFRoot = [41, 45, 48]
    private static let jacquesTot = song(jacquesMel, play(Array(repeating: leftFRoot, count: 7), .oomPah) + [(leftFRoot, .held)])
    private static let jacquesEsquerra = song([], play(Array(repeating: leftFRoot, count: 2), .oomPah))

    static let frereJacques = Lesson(
        id: "13-jacques", number: 71,
        title: "Frère Jacques",
        summary: "L'escala de fa i una cançó francesa",
        minutes: 12,
        steps: [
            .look(text: "L'escala de fa major també té una tecla negra, però aquesta es diu pel bemoll: el si bemoll. Els dits canvien: 1, 2, 3 i 4, i el polze passa per sota després del dit 4, cap al do. Després, 1, 2, 3 i 4 fins al fa de dalt.",
                  picture: .keyboard(faKeys(faScale))),
            .play("Sense pols: busca el si bemoll amb el dit 4.",
                  [Goal(accept: .exact(70), label: "si♭", key: 70)], rounds: 3, keyboard: faKeys([69, 70, 72])),
            faRhythm("La primera meitat: fa, sol, la, si bemoll, i el polze passa per sota cap al do.", faBaix, [65, 67, 69, 70, 72], names: true),
            faRhythm("L'escala sencera, pujant.", faAmunt, faScale, names: true),
            faRhythm("Anar i tornar. De baixada, el dit 4 passa per sobre del polze, del do al si bemoll.", faAnarTornar, faScale, rounds: 1),
            .look(text: "«Frère Jacques» és una cançó francesa que es canta en cànon, com el de Pachelbel: cada veu entra dos compassos més tard. Aquí la toques sola, en fa major, amb el si bemoll. L'esquerra fa l'acord de fa tota l'estona, en «um-pa»: el fa greu a l'u i al tres, i el la i el do al dos i al quatre. Toca-la de costat.",
                  picture: .symbol("bell.fill")),
            bothListen("Escolta-la.", jacquesTot, fingers: noFingers, bpm: 72),
            handRhythm("La primera meitat, amb la dreta. Cada frase surt dues vegades.", measures(jacquesMel, 0..<4), fingers: noFingers),
            handRhythm("La segona meitat. Les corxeres, dues a cada cop; al final, el do de sota.", measures(jacquesMel, 4..<8), fingers: noFingers),
            bothRhythm("L'esquerra sola: fa a l'u i al tres, la i do al dos i al quatre.", jacquesEsquerra, fingers: [41: 5, 45: 3, 48: 1]),
            bothListen("La primera meitat, amb les dues mans.", measures(jacquesTot, 0..<4), fingers: noFingers),
            bothRhythm("Toca-la.", measures(jacquesTot, 0..<4), fingers: noFingers),
            bothListen("La segona meitat.", measures(jacquesTot, 4..<8), fingers: noFingers),
            bothRhythm("Toca-la.", measures(jacquesTot, 4..<8), fingers: noFingers),
            bothRhythm("Tota sencera. Si s'encalla, no passa res: ja la saps a trossos.", jacquesTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", jacquesTot, rounds: 1, fingers: noFingers, bpm: 80),
        ],
        isPiece: true
    )


    // MARK: Etapa 14 · Nivell 4

    static let stage14 = Stage(
        id: 14,
        title: "En menor",
        summary: "L'escala de la menor, el sol sostingut i peces tristes",
        lessons: [escalaLa, greensleeves, romansa]
    )

    // 72
    /// L'escala de la menor amb la dreta, com la de do: 1, 2, 3, el polze per sota al re, i 1, 2, 3, 4, 5. A l'harmònica, el sol puja.
    private static let laScale = [69, 71, 72, 74, 76, 77, 79, 81]
    private static let laHarm = [69, 71, 72, 74, 76, 77, 80, 81]
    private static let laFingersRight = [69: 1, 71: 2, 72: 3, 74: 1, 76: 2, 77: 3, 79: 4, 80: 4, 81: 5]
    private static let laBaix = mel("a4 b4 c5 d5")
    private static let laDalt = mel("d5 e5 f5 g5 a5:4")
    private static let laAmunt = mel("a4 b4 c5 d5 e5 f5 g5 a5")
    private static let laAnarTornar = laAmunt + mel("g5 f5 e5 d5 c5 b4 a4:2")
    private static let laHarmonica = mel("a4 b4 c5 d5 e5 f5 g#5 a5 g#5 f5 e5 d5 c5 b4 a4:2")
    private static func laKeys(_ marked: [Int], _ score: Score? = nil) -> Keyboard {
        keyKeys(marked, fingers: laFingersRight, low: 69, high: 81, score)
    }
    private static func laRhythm(_ text: String, _ notes: [Tone], _ marked: [Int], names: Bool = false, rounds: Int = 2) -> Step {
        .rhythm(text: text, tones: notes, bpm: 60, rounds: rounds, keyboard: laKeys(marked, bars(notes, names: names)))
    }
    private static func laListen(_ text: String, _ notes: [Tone], _ marked: [Int], names: Bool = false) -> Step {
        .listen(text: text, tones: notes, bpm: 60, keyboard: laKeys(marked, bars(notes, names: names)), pulse: true)
    }
    /// El mi major amb l'esquerra, al costat del la menor: si, mi i sol♯. Del la menor, el dit 3 no es mou del mi.
    private static let leftE = [47, lE, 56]
    private static let laMiFingers = [47: 5, lC: 5, lE: 3, 56: 1, lA: 1]
    private static let laMi = four(leftAm) + four(leftE) + four(leftAm) + four(leftE)
    private static let laCancoMel = mel("e5 d5 c5 b4 | b4:2 g#4:2 | a4 c5 e5 c5 | a4:4")
    private static let laCanco = song(laCancoMel, play([leftAm, leftE, leftAm], .alberti) + [(leftAm, .held)])

    static let escalaLa = Lesson(
        id: "14-escala-la", number: 72,
        title: "L'escala de la menor",
        summary: "Les tecles blanques, començant pel la",
        minutes: 10,
        steps: [
            .look(text: "Una escala menor sona trista. La de la menor fa servir les mateixes tecles que la de do, totes blanques, però comença i acaba al la. Els dits, com a la de do: 1, 2, 3, el polze per sota cap al re, i 1, 2, 3, 4, 5.",
                  picture: .keyboard(laKeys(laScale))),
            laRhythm("La primera meitat: la, si, do, i el polze passa per sota cap al re.", laBaix, [69, 71, 72, 74], names: true),
            laRhythm("La segona: del re al la de dalt. El dit 5 aguanta el la.", laDalt, [74, 76, 77, 79, 81], names: true),
            laListen("L'escala sencera, pujant. Escolta com sona de trista, amb les mateixes tecles que la de do.", laAmunt, laScale, names: true),
            laRhythm("Toca-la.", laAmunt, laScale, names: true),
            laRhythm("Anar i tornar. De baixada, el dit 3 passa per sobre del polze, del re al do.", laAnarTornar, laScale, rounds: 1),
            .look(text: "Moltes peces en menor pugen una nota: el sol es fa sol sostingut, la tecla negra just abans del la. Així l'escala té més ganes d'arribar a dalt. Es diu la menor harmònica, i sona d'un país llunyà.",
                  picture: .keyboard(laKeys(laHarm))),
            .play("Sense pols: busca el sol sostingut amb el dit 4, i després el la amb el 5.",
                  [Goal(accept: .exact(80), label: "sol♯", key: 80), Goal(accept: .exact(81), label: "la", key: 81)],
                  rounds: 3, keyboard: laKeys([77, 80, 81])),
            laListen("La menor harmònica, anar i tornar.", laHarmonica, laHarm, names: true),
            laRhythm("Toca-la. Del fa al sol sostingut hi ha un salt més gran: el dit 4 s'estira.", laHarmonica, laHarm, rounds: 1),
            chordNotes("L'acord de mi major amb l'esquerra, d'una en una: si, mi i sol sostingut. És el que va amb el sol sostingut.", leftE, flat: false, fingers: laMiFingers),
            chordRhythm("La menor i mi, quatre de cada, dues vegades. Al canvi, el dit 5 baixa del do al si i el polze del la al sol sostingut; el dit 3 no es mou.", laMi, [47, lC, lE, 56, lA], fingers: laMiFingers),
            bothListen("Una melodia curta en la menor, amb el baix d'Alberti: la menor, mi i la menor.", laCanco, fingers: noFingers),
            bothRhythm("Toca-la.", laCanco, fingers: noFingers),
        ]
    )

    // 73 · «Greensleeves» (cançó popular anglesa, segle XVI)
    /// L'esquerra, de vals: el baix a l'u, la resta al dos i al tres. La menor i mi amb el baix de debò, a sota.
    private static let gAm = [45, 52, 57], gC = [48, 52, 55], gG = [43, 50, 55], gEm = [52, 55, 59], gE = [52, 56, 59]
    /// La nota d'abans del primer compàs: dos cops de silenci i el la.
    private static let greenAnacrusi = mel("r:2 a4")
    private static let greenMelA = mel("""
        c5:2 d5 | e5:1.5 f5:0.5 e5 | d5:2 b4 | g4:1.5 a4:0.5 b4 |
        c5:2 a4 | a4:1.5 g#4:0.5 a4 | b4:2 g#4 | e4:2 a4
        """)
    private static let greenMelB = mel("""
        c5:2 d5 | e5:1.5 f5:0.5 e5 | d5:2 b4 | g4:1.5 a4:0.5 b4 |
        c5:1.5 b4:0.5 a4 | g#4:1.5 f#4:0.5 g#4 | a4:3
        """)
    private static let greenAcordsA = [gAm, gC, gG, gEm, gAm, gAm, gE, gE]
    private static let greenAcordsB = [gAm, gC, gG, gEm, gAm, gE]
    private static let greenA = greenAnacrusi + song(greenMelA, play(greenAcordsA, .waltz), meter: 3)
    private static let greenB = song(greenMelB, play(greenAcordsB, .waltz) + [(gAm, .held)], meter: 3)
    private static let greenTot = greenA + greenB
    private static let greenPunt = mel("e5:1.5 f5:0.5 e5 | d5:2 b4 | g4:1.5 a4:0.5 b4 | c5:3")

    static let greensleeves = Lesson(
        id: "14-greensleeves", number: 73,
        title: "Greensleeves",
        summary: "Una cançó anglesa de fa quatre-cents anys",
        minutes: 18,
        steps: [
            .look(text: "Una cançó anglesa de fa més de quatre-cents anys, en la menor i de tres per quatre. Comença amb una nota sola abans del primer compàs: el la, al tercer cop. Té notes amb punt: la negra amb punt dura un cop i mig, i la corxera que la segueix, mig cop. Hi surten el sol i el sol sostingut. L'esquerra fa de vals. Toca-la de costat.",
                  picture: .symbol("leaf.fill")),
            bothListen("Escolta-la sencera.", greenTot, fingers: noFingers, meter: 3, bpm: 80),
            handRhythm("La negra amb punt, amb la dreta: un cop i mig, i la corxera, mig cop. Compta «u, dos-i, tres».", greenPunt, fingers: noFingers, meter: 3),
            handRhythm("La primera frase, amb la dreta. Comença al tercer cop, amb el la.", greenAnacrusi + measures(greenMelA, 0..<4, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            handRhythm("La segona frase: hi surt el sol sostingut, i acaba al mi de sota.", measures(greenMelA, 4..<8, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("L'esquerra sola, de vals: la menor, do, sol i mi menor.", song([], play([gAm, gC, gG, gEm], .waltz), meter: 3), fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La primera frase, amb les dues mans.", measures(greenA, 0..<5, meter: 3), fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la. L'esquerra entra amb el do de la dreta.", measures(greenA, 0..<5, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La segona: la menor, i el mi amb el sol sostingut.", measures(greenA, 5..<9, meter: 3), fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la.", measures(greenA, 5..<9, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("La primera meitat sencera.", greenA, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            handRhythm("La segona meitat, amb la dreta: comença igual, i al final baixa pel fa sostingut fins al la.", greenMelB, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La segona meitat, amb les dues mans.", greenB, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la.", greenB, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Tota sencera. Si s'encalla, no passa res: ja la saps a trossos.", greenTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", greenTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 88),
        ],
        isPiece: true
    )

    // 74 · Romança en la menor (peça pròpia)
    /// Re menor amb l'esquerra: re, fa i la, dits 5, 3 i 1.
    private static let leftDm = [lD, lF, lA]
    private static let romansaMelA = mel("a4 c5 e5 c5 | d5 f5:0.5 e5:0.5 d5:2 | b4 g#4 b4 d5 | c5:0.5 b4:0.5 a4:3")
    private static let romansaMelB = mel("g4 c5 e5 c5 | d5 b4 g4 b4 | a4 c5 f5:2 | e5:2 d5:0.5 c5:0.5 b4")
    private static let romansaAcordsA = [leftAm, leftDm, leftE, leftAm]
    private static let romansaAcordsB = [leftC, leftG, leftF, leftE]
    private static let romansaA = song(romansaMelA, play(romansaAcordsA, .alberti))
    private static let romansaB = song(romansaMelB, play(romansaAcordsB, .alberti))
    private static let romansaFi = song(romansaMelA, play(Array(romansaAcordsA.prefix(3)), .alberti) + [(leftAm, .held)])
    private static let romansaTota = romansaA + romansaB + romansaFi

    static let romansa = Lesson(
        id: "14-romansa", number: 74,
        title: "Romança en la menor",
        summary: "La peça de l'etapa: una cançó sense paraules",
        minutes: 16,
        steps: [
            .look(text: "Una romança és una cançó sense paraules, lenta i tranquil·la. Aquesta, feta per a Clau, té tres parts de quatre compassos. La primera, en la menor, és trista. La del mig s'aclareix: passa per do, sol i fa, i s'atura al mi. La tercera torna a ser la primera. L'esquerra fa el baix d'Alberti. Toca-la de costat.",
                  picture: .symbol("cloud.sun.rain.fill")),
            bothListen("Escolta-la sencera.", romansaTota, fingers: noFingers, bpm: 66),
            chordNotes("Un acord nou per a l'esquerra, el re menor: re, fa i la, d'una en una.", leftDm, flat: false, fingers: [lD: 5, lF: 3, lA: 1]),
            bothRhythm("L'esquerra sola, la primera part: la menor, re menor, mi i la menor.", song([], play(romansaAcordsA, .alberti)), fingers: noFingers),
            handRhythm("La melodia de la primera part, amb la dreta.", romansaMelA, fingers: noFingers),
            bothListen("La primera part, amb les dues mans.", romansaA, fingers: noFingers),
            bothRhythm("Toca els dos primers compassos.", measures(romansaA, 0..<2), fingers: noFingers),
            bothRhythm("Els dos següents: el sol sostingut, i acaba al la.", measures(romansaA, 2..<4), fingers: noFingers),
            bothRhythm("La primera part sencera.", romansaA, rounds: 1, fingers: noFingers),
            handRhythm("La part del mig, amb la dreta: puja fins al fa i baixa cap al si.", romansaMelB, fingers: noFingers),
            bothRhythm("L'esquerra sola: do, sol, fa i mi.", song([], play(romansaAcordsB, .alberti)), fingers: noFingers),
            bothListen("La part del mig, amb les dues mans.", romansaB, fingers: noFingers),
            bothRhythm("Toca-la.", romansaB, rounds: 1, fingers: noFingers),
            bothRhythm("Tota sencera: la primera part, la del mig i la primera un altre cop, que acaba a l'acord de la menor. Si s'encalla, no passa res: ja la saps a trossos.", romansaTota, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", romansaTota, rounds: 1, fingers: noFingers, bpm: 76),
        ],
        isPiece: true
    )


    // MARK: Etapa 15 · Nivell 4

    static let stage15 = Stage(
        id: 15,
        title: "Dues veus",
        summary: "Cada mà, la seva melodia: un cànon i Bach",
        lessons: [duesVeus, canonDuesVeus, preludi]
    )

    // 75
    private static let veusCamina = duet(mel("c5:4 | d5:4 | e5:4 | c5:4"), mel("c3 d3 e3 f3 | g3 f3 e3 d3 | c3 d3 e3 g3 | c3:4"))
    private static let veusDalt = duet(mel("e4 f4 g4 a4 | g4 f4 e4 d4 | e4 d4 c4 d4 | c4:4"), mel("c3:4 | g2:4 | a2:4 | c3:4"))
    private static let veusUnaDues = duet(mel("c5 d5 e5 c5 | d5 e5 f5 d5 | e5 d5 c5 b4 | c5:4"), mel("c3:2 e3:2 | b2:2 g2:2 | c3:2 g2:2 | c3:4"))
    private static let veusContrari = duet(mel("c5 d5 e5 d5 | e5 f5 g5 e5 | d5 c5 b4 d5 | c5:4"), mel("c3 b2 a2 b2 | c3 a2 g2 c3 | b2 c3 d3 g2 | c3:4"))

    static let duesVeus = Lesson(
        id: "15-veus", number: 75,
        title: "Dues veus",
        summary: "La dreta i l'esquerra, cadascuna pel seu compte",
        minutes: 10,
        steps: [
            .look(text: "Fins ara, l'esquerra acompanyava: acords, plens o desplegats. Ara les dues mans fan cadascuna una melodia, com dos cantants: són dues veus. La gràcia és que no es moguin igual: quan l'una s'aguanta, l'altra camina. Toca-ho de costat.",
                  picture: .symbol("hand.raised.fingers.spread.fill")),
            bothListen("La dreta aguanta notes llargues i l'esquerra camina, una nota a cada cop.", veusCamina, fingers: noFingers),
            bothRhythm("Toca-ho. La dreta toca només a l'u; l'esquerra, a cada cop.", veusCamina, fingers: noFingers),
            bothListen("Al revés: ara l'esquerra aguanta i la dreta camina.", veusDalt, fingers: noFingers),
            bothRhythm("Toca-ho.", veusDalt, fingers: noFingers),
            bothListen("La dreta a cada cop i l'esquerra cada dos cops.", veusUnaDues, fingers: noFingers),
            bothRhythm("Toca-ho. Al cop dos i al quatre, només toca la dreta.", veusUnaDues, fingers: noFingers),
            bothListen("Les dues mans es mouen al revés: quan la dreta puja, l'esquerra baixa, i quan la dreta baixa, l'esquerra puja.", veusContrari, fingers: noFingers),
            bothRhythm("Toca-ho.", veusContrari, rounds: 1, fingers: noFingers),
        ]
    )

    // 76 · Cànon a dues veus (peça pròpia)
    /// Quatre trossos de dos compassos, tots sobre l'acord de do i el de sol: per això sonen bé l'un sobre l'altre.
    private static let canonTrossos = ["c5 e5 c5 g4 | b4 d5 b4 g4", "g4 e4 g4 c5 | b4 d5 g4:2", "e5 g5 e5 c5 | d5 b4 g4 b4", "e5 c5 g4 c5 | b4 g4 d5:2"]
    /// L'esquerra toca el mateix, dues octaves més avall.
    private static func baixat(_ tones: [Tone]) -> [Tone] { tones.map { $0.rest ? $0 : Tone(midi: $0.midi - 24, beats: $0.beats) } }
    private static let canonVeu = canonTrossos.flatMap { mel($0) }
    private static let canonDreta = canonVeu + mel("e5:4 | d5:4 | c5:4")
    private static let canonEsquerra = mel("r:8") + baixat(canonVeu) + mel("c3:4")
    private static let canonDos = duet(canonDreta, canonEsquerra)

    static let canonDuesVeus = Lesson(
        id: "15-canon", number: 76,
        title: "Cànon a dues veus",
        summary: "L'esquerra repeteix la dreta, dos compassos més tard",
        minutes: 14,
        steps: [
            .look(text: "Un cànon és una melodia que es persegueix a ella mateixa, com «Frère Jacques». En aquest, fet per a Clau, la dreta comença sola; dos compassos més tard, l'esquerra toca exactament el mateix, dues octaves més avall. Quan la dreta acaba, fa tres notes llargues mentre l'esquerra acaba. Toca-ho de costat.",
                  picture: .symbol("music.note.list")),
            bothListen("Escolta'l sencer.", canonDos, fingers: noFingers, bpm: 72),
            handRhythm("La melodia, amb la dreta: la primera meitat.", Array(canonVeu.prefix(8)), fingers: noFingers),
            handRhythm("La segona meitat. Puja fins al sol de dalt i torna.", Array(canonVeu.dropFirst(8)), fingers: noFingers),
            bothRhythm("La mateixa melodia amb l'esquerra, dues octaves més avall.", baixat(canonVeu) + mel("c3:4"), rounds: 1, fingers: noFingers),
            bothListen("Els quatre primers compassos: la dreta sola, i després entra l'esquerra.", measures(canonDos, 0..<4), fingers: noFingers),
            bothRhythm("Toca'ls. Quan entra l'esquerra, fa el que la dreta acaba de fer.", measures(canonDos, 0..<4), fingers: noFingers),
            bothListen("Els quatre següents.", measures(canonDos, 4..<8), fingers: noFingers),
            bothRhythm("Toca'ls.", measures(canonDos, 4..<8), fingers: noFingers),
            bothRhythm("El final: la dreta aguanta i l'esquerra acaba la melodia.", measures(canonDos, 8..<11), fingers: noFingers),
            bothRhythm("Tot sencer. Si s'encalla, no passa res: ja el saps a trossos.", canonDos, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", canonDos, rounds: 1, fingers: noFingers, bpm: 80),
        ],
        isPiece: true
    )

    // 77 · Preludi en do (Johann Sebastian Bach, «El clavecí ben temperat», 1722): els onze primers compassos
    /// Cada compàs, un acord desplegat: l'esquerra toca dues notes i les aguanta, i la dreta en fa tres, dues vegades.
    /// L'esquerra va una octava més avall que a l'original perquè quedi a la clau de fa; als compassos 10 i 11 ja hi és.
    private static func preludiCompas(_ left: [Int], _ right: [Int]) -> (right: [Tone], left: [Tone]) {
        let up = right.map { Tone(midi: $0, beats: 0.5) }
        return ([.rest(1)] + up + up, [Tone(midi: left[0], beats: 0.5, hold: 4), Tone(midi: left[1], beats: 3.5)])
    }
    private static let preludiAcords: [([Int], [Int])] = [
        ([48, 52], [67, 72, 76]), ([48, 50], [69, 74, 77]), ([47, 50], [67, 74, 77]), ([48, 52], [67, 72, 76]),
        ([48, 52], [69, 76, 81]), ([48, 50], [66, 69, 74]), ([47, 50], [67, 74, 79]), ([47, 48], [64, 67, 72]),
        ([45, 48], [64, 67, 72]), ([50, 57], [62, 66, 72]), ([55, 59], [62, 67, 71]), ([48, 52], [67, 72, 76]),
    ]
    private static func preludiTros(_ range: Range<Int>) -> [Tone] {
        let bars = preludiAcords[range].map { preludiCompas($0.0, $0.1) }
        return duet(bars.flatMap(\.right), bars.flatMap(\.left))
    }
    private static let preludiFi = song(mel("c5:4"), [(leftC, .held)])
    private static let preludiTot = preludiTros(0..<12) + preludiFi
    private static let preludiDreta = preludiAcords[0..<4].flatMap { preludiCompas($0.0, $0.1).right }
    private static let preludiEsquerra = duet([], preludiAcords[0..<4].flatMap { preludiCompas($0.0, $0.1).left })

    static let preludi = Lesson(
        id: "15-preludi", number: 77,
        title: "Preludi en do",
        summary: "Bach: un acord desplegat a cada compàs",
        minutes: 18,
        steps: [
            .look(text: "L'última del nivell 4. Bach el va escriure el 1722, i és la primera peça d'un llibre famós, «El clavecí ben temperat». No té melodia: cada compàs és un acord desplegat, nota a nota. L'esquerra en toca dues i les aguanta; la dreta en fa tres, i les repeteix. Aquí en toques els onze primers compassos, més lents que l'original, i un final en do; la peça sencera en té trenta-cinc. Toca-ho de costat.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-ho.", preludiTot, fingers: noFingers, bpm: 72),
            bothRhythm("L'esquerra sola, els quatre primers compassos: una nota a l'u, una altra mig cop després, i totes dues s'aguanten.", preludiEsquerra, fingers: noFingers),
            handRhythm("La dreta sola: tres notes cap amunt, dues vegades. Comença al cop dos.", preludiDreta, fingers: noFingers),
            bothListen("Els dos primers compassos, amb les dues mans: do, i re menor sobre el do.", preludiTros(0..<2), fingers: noFingers),
            bothRhythm("Toca'ls. Les notes de l'esquerra no s'aixequen fins al compàs següent.", preludiTros(0..<2), fingers: noFingers),
            bothRhythm("Els quatre primers compassos.", preludiTros(0..<4), rounds: 1, fingers: noFingers),
            bothListen("Del compàs cinc al vuit. Al sisè hi ha un fa sostingut.", preludiTros(4..<8), fingers: noFingers),
            bothRhythm("Toca'ls.", preludiTros(4..<8), rounds: 1, fingers: noFingers),
            bothListen("Del nou a l'onze, i el do per acabar. L'esquerra puja cap al re i el sol.", preludiTros(8..<12) + preludiFi, fingers: noFingers),
            bothRhythm("Toca'ls.", preludiTros(8..<12) + preludiFi, rounds: 1, fingers: noFingers),
            bothRhythm("Tot seguit. Si s'encalla, no passa res: ja el saps a trossos.", preludiTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", preludiTot, rounds: 1, fingers: noFingers, bpm: 84),
        ],
        isPiece: true
    )


    // MARK: Etapa 16 · Nivell 5

    static let stage16 = Stage(
        id: 16,
        title: "Acords girats",
        summary: "Acords a la dreta, un himne i un coral",
        lessons: [acordsGirats, amazingGrace, coralPeca]
    )

    // 78
    /// El do de sempre, girat (mi, sol, do) i girat dues vegades (sol, do, mi). El fa i el sol, a tocar del do girat.
    private static let doRoot = [60, 64, 67], doGirat = [64, 67, 72], doGirat2 = [67, 72, 76]
    private static let faDalt = [65, 69, 72], solGirat = [62, 67, 71]
    private static let doRootF = [60: 1, 64: 3, 67: 5], doGiratF = [64: 1, 67: 2, 72: 5], doGirat2F = [67: 1, 72: 3, 76: 5]
    private static func giratKeys(_ marked: [Int], _ fingers: [Int: Int], _ score: Score? = nil) -> Keyboard {
        keyKeys(marked, fingers: fingers, low: 60, high: 77, score)
    }
    private static func giratRhythm(_ text: String, _ tones: [Tone], _ marked: [Int], _ fingers: [Int: Int] = [:], rounds: Int = 2) -> Step {
        .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds, keyboard: giratKeys(marked, fingers, Score(tones: tones, counts: true, bars: true)))
    }
    private static func giratListen(_ text: String, _ tones: [Tone], _ marked: [Int], _ fingers: [Int: Int] = [:]) -> Step {
        .listen(text: text, tones: tones, bpm: 60, keyboard: giratKeys(marked, fingers, Score(tones: tones, counts: true, bars: true)), pulse: true)
    }
    private static func giratNotes(_ text: String, _ keys: [Int], _ fingers: [Int: Int]) -> Step {
        .play(text, keys.map { Goal(accept: .exact($0), label: Music.name($0), key: $0) }, rounds: 2, keyboard: giratKeys(keys, fingers))
    }
    /// Un coral: a cada moment, un acord a la dreta i el baix a l'esquerra, que comencen i acaben junts.
    /// Sense baix, només la dreta; sense acord, només l'esquerra.
    private static func coral(_ parts: [(right: [Int]?, bass: Int?, beats: Double)]) -> [Tone] {
        parts.map { part in
            switch (part.right, part.bass) {
            case let (right?, bass?): return Tone(midi: bass, beats: part.beats, also: right[0], chord: Array(right.dropFirst()))
            case let (right?, nil): return Tone(midi: right[0], beats: part.beats, chord: Array(right.dropFirst()))
            case let (nil, bass?): return Tone(midi: bass, beats: part.beats)
            default: return .rest(part.beats)
            }
        }
    }
    private static let giratPujant = [chord(doRoot), chord(doRoot), chord(doGirat), chord(doGirat),
                                      chord(doGirat2), chord(doGirat2), chord(doGirat), chord(doGirat), chord(doRoot, 4)]
    private static let giratTres = four(doGirat) + four(faDalt) + four(doGirat) + four(solGirat)
    private static let giratAmbBaix = coral(Array(repeating: (doGirat, 48, 1), count: 4) + Array(repeating: (faDalt, 53, 1), count: 4)
        + [(solGirat, 43, 1), (solGirat, 43, 1), (doGirat, 48, 2)])

    static let acordsGirats = Lesson(
        id: "16-girats", number: 78,
        title: "Acords girats",
        summary: "Les mateixes notes, amb una altra a baix",
        minutes: 10,
        steps: [
            .look(text: "Un acord es pot girar: les mateixes tres notes, però amb una altra a baix. Do, mi i sol; mi, sol i do; sol, do i mi. Sempre és l'acord de do, però cada cop més amunt. Al nivell 5, la dreta també fa acords.",
                  picture: .keyboard(giratKeys(doRoot, doRootF))),
            giratRhythm("L'acord de do, com sempre: do, mi i sol, amb els dits 1, 3 i 5. Quatre vegades.", four(doRoot), doRoot, doRootF),
            giratNotes("Sense pols: el do girat. El do passa a dalt: mi, sol i do, amb els dits 1, 2 i 5.", doGirat, doGiratF),
            giratRhythm("Quatre de do i quatre de girat. El polze passa del do al mi, i el dit 5 del sol al do.", four(doRoot) + four(doGirat), [60, 64, 67, 72]),
            giratNotes("Sense pols: girat dues vegades. Ara el mi passa a dalt: sol, do i mi, amb els dits 1, 3 i 5.", doGirat2, doGirat2F),
            giratListen("Pujant i baixant per l'acord de do: do, girat, girat dues vegades, girat, i do.", giratPujant, [60, 64, 67, 72, 76]),
            giratRhythm("Toca-ho.", giratPujant, [60, 64, 67, 72, 76]),
            .look(text: "Per a què serveix girar-los? Per passar d'un acord a l'altre sense saltar. Des del do girat (mi, sol, do), el fa és a tocar: fa, la, do; el do de dalt no es mou. I el sol: re, sol, si; el sol no es mou. Els acords de l'esquerra que fas des del nivell 2 ja eren girats.",
                  picture: .keyboard(giratKeys([62, 64, 65, 67, 69, 71, 72], [:]))),
            giratListen("Do girat, fa, do girat i sol, quatre de cada. La mà gairebé no es mou.", giratTres, [62, 64, 65, 67, 69, 71, 72]),
            giratRhythm("Toca-ho. Del do al fa, pugen dos dits; del do al sol, en baixen dos.", giratTres, [62, 64, 65, 67, 69, 71, 72]),
            bothListen("Ara amb l'esquerra: el baix de cada acord, a cada cop. Do, fa, sol i do.", giratAmbBaix, fingers: noFingers),
            bothRhythm("Toca-ho. Les dues mans toquen juntes, a cada cop.", giratAmbBaix, rounds: 1, fingers: noFingers),
        ]
    )

    // 79 · «Amazing Grace» (himne; la melodia, «New Britain», és americana, del 1829), en sol major
    private static let graceAnacrusi = mel("r:2 d4")
    private static let graceMelA = mel("""
        g4:2 b4:0.5 g4:0.5 | b4:2 a4 | g4:2 e4 | d4:2 d4 |
        g4:2 b4:0.5 g4:0.5 | b4:2 a4 | d5:3 | d5:2 b4
        """)
    private static let graceMelB = mel("""
        d5:2 b4:0.5 g4:0.5 | b4:2 a4 | g4:2 e4 | d4:2 d4 |
        g4:2 b4:0.5 g4:0.5 | b4:2 a4 | g4:3
        """)
    private static let graceAcordsA = [gG, gG, gC, gG, gG, gG, leftD, gG]
    private static let graceA = graceAnacrusi + song(graceMelA, play(graceAcordsA, .waltz), meter: 3)
    private static let graceB = song(graceMelB, play([gG, gG, gC, gG, gG, leftD], .waltz) + [(gG, .held)], meter: 3)
    private static let graceTot = graceA + graceB

    static let amazingGrace = Lesson(
        id: "16-grace", number: 79,
        title: "Amazing Grace",
        summary: "Un himne americà, de tres per quatre",
        minutes: 15,
        steps: [
            .look(text: "Un dels himnes més cantats del món. La lletra és d'un capellà anglès, John Newton; la melodia, americana, de fa dos-cents anys. Va de tres per quatre i comença amb una nota sola, el re, al tercer cop. Està en sol, però la melodia no passa mai pel fa. L'esquerra fa de vals: sol, do i re. Toca-la de costat.",
                  picture: .symbol("music.mic")),
            bothListen("Escolta-la sencera.", graceTot, fingers: noFingers, meter: 3, bpm: 84),
            canonNotes("Sense pols: les notes de la primera frase, amb la dreta. Comença al re.", mel("d4") + measures(graceMelA, 0..<4, meter: 3)),
            bothRhythm("L'esquerra sola, de vals: sol, sol, do i sol.", song([], play([gG, gG, gC, gG], .waltz), meter: 3), fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La primera frase, amb les dues mans.", measures(graceA, 0..<5, meter: 3), fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la. L'esquerra entra amb el sol de la dreta.", measures(graceA, 0..<5, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothListen("La segona: puja fins al re de dalt, amb l'acord de re.", measures(graceA, 5..<9, meter: 3), fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la.", measures(graceA, 5..<9, meter: 3), rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("La primera meitat sencera.", graceA, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            canonNotes("Sense pols: les notes de la segona meitat, amb la dreta. Comença dalt, al re, i acaba al sol.", graceMelB),
            bothListen("La segona meitat, amb les dues mans.", graceB, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Toca-la.", graceB, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("Tota sencera. Si s'encalla, no passa res: ja la saps a trossos.", graceTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", graceTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 88),
        ],
        isPiece: true
    )

    // 80 · Coral (peça pròpia)
    /// Els acords de la dreta, tots a prop: el do girat, el fa, el sol girat, el la menor, el re menor i el mi.
    private static let laMenorDalt = [64, 69, 72], reMenorDalt = [65, 69, 74], miDalt = [64, 68, 71]
    private static let coralPartA: [([Int], Int, Double)] = [
        (doGirat, 48, 1), (faDalt, 53, 1), (doGirat, 52, 1), (solGirat, 55, 1),
        (doGirat, 48, 1), (laMenorDalt, 45, 1), (solGirat, 43, 2),
        (doGirat, 52, 1), (faDalt, 53, 1), (solGirat, 55, 1), (laMenorDalt, 57, 1),
        (faDalt, 53, 1), (solGirat, 55, 1), (doGirat, 48, 2),
    ]
    private static let coralPartB: [([Int], Int, Double)] = [
        (laMenorDalt, 45, 1), (reMenorDalt, 50, 1), (miDalt, 52, 1), (laMenorDalt, 45, 1),
        (faDalt, 53, 1), (reMenorDalt, 50, 1), (miDalt, 52, 2),
        (doGirat, 48, 1), (faDalt, 53, 1), (doGirat, 52, 1), (solGirat, 55, 1),
        (faDalt, 53, 1), (solGirat, 43, 1), (doGirat, 48, 2),
    ]
    private static func coralDues(_ part: [([Int], Int, Double)]) -> [Tone] { coral(part.map { ($0.0, $0.1, $0.2) }) }
    private static func coralDreta(_ part: [([Int], Int, Double)]) -> [Tone] { coral(part.map { ($0.0, nil, $0.2) }) }
    private static func coralBaix(_ part: [([Int], Int, Double)]) -> [Tone] { coral(part.map { (nil, $0.1, $0.2) }) }
    private static let coralA = coralDues(coralPartA), coralB = coralDues(coralPartB)
    private static let coralTot = coralA + coralB

    static let coralPeca = Lesson(
        id: "16-coral", number: 80,
        title: "Coral",
        summary: "La peça de l'etapa: quatre veus, com un cor",
        minutes: 15,
        steps: [
            .look(text: "Un coral és una cançó per a cor: quatre veus que canten alhora, una nota cada una. Aquí, la dreta en fa tres, amb els acords girats, i l'esquerra fa la de baix. Aquest, fet per a Clau, té dues frases. La primera és en do; la segona passa pel la menor i el mi, que sonen més foscos, i torna al do. Toca-ho de costat.",
                  picture: .symbol("music.note.list")),
            bothListen("Escolta'l sencer.", coralTot, fingers: noFingers, bpm: 66),
            bothRhythm("La primera frase, només la dreta: els acords, d'un en un. La mà gairebé no es mou.", coralDreta(coralPartA), rounds: 1, fingers: noFingers),
            bothRhythm("El baix sol, amb l'esquerra.", coralBaix(coralPartA), fingers: noFingers),
            bothListen("Els dos primers compassos, amb les dues mans.", measures(coralA, 0..<2), fingers: noFingers),
            bothRhythm("Toca'ls. Quatre notes alhora, a cada cop.", measures(coralA, 0..<2), fingers: noFingers),
            bothRhythm("Els dos següents.", measures(coralA, 2..<4), fingers: noFingers),
            bothRhythm("La primera frase sencera.", coralA, rounds: 1, fingers: noFingers),
            bothRhythm("La segona frase, només la dreta. Hi ha un acord nou, el mi, amb el sol sostingut.", coralDreta(coralPartB), rounds: 1, fingers: noFingers),
            bothRhythm("El baix de la segona frase.", coralBaix(coralPartB), fingers: noFingers),
            bothListen("La segona frase, amb les dues mans.", coralB, fingers: noFingers),
            bothRhythm("Toca-la.", coralB, rounds: 1, fingers: noFingers),
            bothRhythm("Tot sencer. Si s'encalla, no passa res: ja el saps a trossos.", coralTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", coralTot, rounds: 1, fingers: noFingers, bpm: 76),
        ],
        isPiece: true
    )


    // MARK: Etapa 17 · Nivell 5

    static let stage17 = Stage(
        id: 17,
        title: "Escales i arpegis",
        summary: "Les dues mans alhora, i acords que pugen per tot el teclat",
        lessons: [escalaDuesMans, arpegis, estudi]
    )

    // 81
    /// L'escala de do amb les dues mans, a dues octaves: la dreta passa el polze al fa; l'esquerra, el dit 3 per sobre al la.
    /// A una sola octava, el do de dalt de l'esquerra quedaria escrit a la clau de sol.
    private static let duesEscalaDits = [36: 5, 38: 4, 40: 3, 41: 2, 43: 1, 45: 3, 47: 2, 48: 1, 60: 1, 62: 2, 64: 3, 65: 1, 67: 2, 69: 3, 71: 4, 72: 5]
    private static func ambDuesMans(_ right: String) -> [Tone] {
        let notes = mel(right)
        return duet(notes, notes.map { $0.rest ? $0 : Tone(midi: $0.midi - 24, beats: $0.beats) })
    }
    private static let duesBaix = ambDuesMans("c4 d4 e4 f4 | g4:4")
    private static let duesDalt = ambDuesMans("g4 a4 b4 c5 | b4 a4 g4:2")
    private static let duesAmunt = ambDuesMans("c4 d4 e4 f4 | g4 a4 b4 c5 | c5:4")
    private static let duesAnarTornar = ambDuesMans("c4 d4 e4 f4 | g4 a4 b4 c5 | b4 a4 g4 f4 | e4 d4 c4:2")

    static let escalaDuesMans = Lesson(
        id: "17-escala", number: 81,
        title: "L'escala amb les dues mans",
        summary: "La mateixa escala, a les dues mans alhora",
        minutes: 10,
        steps: [
            .look(text: "Al nivell 5 comença la tècnica dels pianistes: escales i arpegis. L'escala de do ja la saps amb cada mà. Ara, amb les dues alhora, a dues octaves de distància. El difícil és que els dits no fan el mateix: la dreta passa el polze per sota al fa, i l'esquerra passa el dit 3 per sobre al la. Toca-ho de costat.",
                  picture: .keyboard(bothKeys([36, 38, 40, 41, 43, 45, 47, 48], [60, 62, 64, 65, 67, 69, 71, 72], fingers: duesEscalaDits))),
            bothListen("La primera meitat, pujant: do, re, mi, fa i sol. Al fa, el polze de la dreta passa per sota; l'esquerra arriba al polze, al sol.", duesBaix, fingers: duesEscalaDits),
            bothRhythm("Toca-ho.", duesBaix, fingers: duesEscalaDits),
            bothRhythm("La segona meitat: sol, la, si i do, i torna al sol. Ara és l'esquerra la que es mou: el dit 3 passa per sobre del polze, al la.", duesDalt, fingers: duesEscalaDits),
            bothListen("L'escala sencera, pujant.", duesAmunt, fingers: duesEscalaDits),
            bothRhythm("Toca-la. Les dues mans han de sonar com una de sola.", duesAmunt, fingers: duesEscalaDits),
            bothRhythm("Anar i tornar. De baixada, cada mà fa el pas a l'altre lloc: la dreta, del fa al mi; l'esquerra, del la al sol.", duesAnarTornar, rounds: 1, fingers: duesEscalaDits),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", duesAnarTornar, rounds: 1, fingers: duesEscalaDits, bpm: 80),
        ]
    )

    // 82
    /// L'arpegi de do amb la dreta, dues octaves: 1, 2, 3, el polze per sota, 1, 2, 3 i el 5 a dalt.
    private static let arpDreta = [60, 64, 67, 72, 76, 79, 84]
    private static let arpDretaDits = [60: 1, 64: 2, 67: 3, 72: 1, 76: 2, 79: 3, 84: 5]
    /// I amb l'esquerra, des del do greu: 5, 4, 2, el polze, i el 4 passa per sobre.
    private static let arpEsquerra = [36, 40, 43, 48, 52, 55]
    private static let arpEsquerraDits = [36: 5, 40: 4, 43: 2, 48: 1, 52: 4, 55: 2]
    private static func arpKeys(_ marked: [Int], _ fingers: [Int: Int], left: Bool = false, _ score: Score? = nil) -> Keyboard {
        keyKeys(marked, fingers: fingers, low: left ? 36 : 60, high: left ? 59 : 84, score)
    }
    private static func arpRhythm(_ text: String, _ notes: [Tone], _ marked: [Int], _ fingers: [Int: Int], left: Bool = false, rounds: Int = 2) -> Step {
        .rhythm(text: text, tones: notes, bpm: 60, rounds: rounds,
                keyboard: arpKeys(marked, fingers, left: left, Score(tones: notes, counts: true, bars: true, bass: left)))
    }
    private static func arpListen(_ text: String, _ notes: [Tone], _ marked: [Int], _ fingers: [Int: Int]) -> Step {
        .listen(text: text, tones: notes, bpm: 60, keyboard: arpKeys(marked, fingers, Score(tones: notes, counts: true, bars: true)), pulse: true)
    }
    private static let arpUna = mel("c4 e4 g4 c5 | g4 e4 c4:2")
    private static let arpDues = mel("c4 e4 g4 c5 | e5 g5 c6 g5 | e5 c5 g4 e4 | c4:4")
    private static let arpGreu = mel("c2 e2 g2 c3 | e3 g3 e3 c3 | g2 e2 c2:2")
    private static let arpAcords = duet(mel("c4 e4 g4 c5 | c4 f4 a4 c5 | d4 g4 b4 d5 | c4 e4 g4 c5"), mel("c3:4 | f3:4 | g3:4 | c3:4"))

    static let arpegis = Lesson(
        id: "17-arpegis", number: 82,
        title: "Arpegis",
        summary: "L'acord desplegat, de baix a dalt del teclat",
        minutes: 10,
        steps: [
            .look(text: "Un arpegi és un acord desplegat que no s'atura: puja per tot el teclat. El de do: do, mi i sol, i el polze passa per sota cap al do següent, i torna a començar. Dits 1, 2, 3; 1, 2, 3; i el 5 al do de dalt de tot.",
                  picture: .keyboard(arpKeys(arpDreta, arpDretaDits))),
            .play("Sense pols: la primera octava. Do, mi, sol, i el polze passa per sota cap al do.",
                  arpDreta.prefix(4).map { Goal(accept: .exact($0), label: Music.name($0), key: $0) }, rounds: 3, keyboard: arpKeys(Array(arpDreta.prefix(4)), arpDretaDits)),
            arpRhythm("Una octava, anar i tornar. De baixada, el dit 3 passa per sobre del polze.", arpUna, Array(arpDreta.prefix(4)), arpDretaDits),
            arpListen("Dues octaves, fins al do de dalt de tot, i tornar.", arpDues, arpDreta, arpDretaDits),
            arpRhythm("Toca-ho. El braç acompanya la mà: no estiris els dits.", arpDues, arpDreta, arpDretaDits),
            arpRhythm("Amb l'esquerra, des del do greu: dits 5, 4, 2 i el polze, i després el 4 passa per sobre del polze.", arpGreu, arpEsquerra, arpEsquerraDits, left: true),
            bothListen("Arpegis de do, fa, sol i do amb la dreta, sobre el baix de l'esquerra.", arpAcords, fingers: noFingers),
            bothRhythm("Toca-ho. Cada arpegi comença amb el polze; al de sol, el polze és al re.", arpAcords, fingers: noFingers),
        ]
    )

    // 83 · Estudi en do (peça pròpia)
    private static let estudiMelA = mel("""
        c4:0.5 d4:0.5 e4:0.5 f4:0.5 g4:0.5 a4:0.5 b4:0.5 c5:0.5 | d5:0.5 c5:0.5 b4:0.5 a4:0.5 g4:2 |
        a4:0.5 g4:0.5 f4:0.5 e4:0.5 f4 a4 | g4:0.5 f4:0.5 e4:0.5 d4:0.5 c4:2
        """)
    private static let estudiMelB = mel("""
        c4:0.5 e4:0.5 g4:0.5 c5:0.5 e5:0.5 c5:0.5 g4:0.5 e4:0.5 | c4:0.5 f4:0.5 a4:0.5 c5:0.5 f5:0.5 c5:0.5 a4:0.5 f4:0.5 |
        d4:0.5 g4:0.5 b4:0.5 d5:0.5 g5:0.5 d5:0.5 b4:0.5 g4:0.5 | b4:0.5 d5:0.5 f5:0.5 d5:0.5 b4 g4
        """)
    private static let estudiA = song(estudiMelA, play([leftC, leftG, leftF, leftC], .held))
    private static let estudiB = song(estudiMelB, play([leftC, leftF, leftG, leftG], .held))
    private static let estudiTot = estudiA + estudiB + estudiA

    static let estudi = Lesson(
        id: "17-estudi", number: 83,
        title: "Estudi en do",
        summary: "La peça de l'etapa: escales i arpegis seguits",
        minutes: 15,
        steps: [
            .look(text: "Un estudi és una peça per practicar una cosa de la tècnica, com els que escrivia Czerny per als seus alumnes. Aquest, fet per a Clau, té tres parts de quatre compassos. A la primera, la dreta corre per l'escala; a la del mig, fa arpegis; i la tercera és com la primera. L'esquerra aguanta un acord a cada compàs. Toca-ho de costat.",
                  picture: .symbol("metronome.fill")),
            bothListen("Escolta'l sencer.", estudiTot, fingers: noFingers, bpm: 72),
            handRhythm("La primera part, amb la dreta: una escala de corxeres, i baixa a poc a poc.", estudiMelA, fingers: noFingers),
            bothRhythm("L'esquerra sola, un acord a cada cop: do, sol, fa i do. A la peça, cada acord s'aguanta tot el compàs.", song([], play([leftC, leftG, leftF, leftC], .beats)), fingers: noFingers),
            bothListen("Els dos primers compassos, amb les dues mans.", measures(estudiA, 0..<2), fingers: noFingers),
            bothRhythm("Toca'ls. L'acord de l'esquerra entra amb el primer do de la dreta.", measures(estudiA, 0..<2), fingers: noFingers),
            bothRhythm("Els dos següents.", measures(estudiA, 2..<4), fingers: noFingers),
            bothRhythm("La primera part sencera.", estudiA, rounds: 1, fingers: noFingers),
            handRhythm("La part del mig, amb la dreta: arpegis de do, fa i sol, que pugen i tornen.", estudiMelB, fingers: noFingers),
            bothListen("La part del mig, amb les dues mans.", estudiB, fingers: noFingers),
            bothRhythm("Toca-la.", estudiB, rounds: 1, fingers: noFingers),
            bothRhythm("Tot sencer: escala, arpegis i escala. Si s'encalla, no passa res: ja el saps a trossos.", estudiTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", estudiTot, rounds: 1, fingers: noFingers, bpm: 76),
        ],
        isPiece: true
    )


    // MARK: Etapa 18 · Nivell 5

    static let stage18 = Stage(
        id: 18,
        title: "Clàssics famosos",
        summary: "Mozart i Grieg: melodies que tothom coneix",
        lessons: [serenata, reiMuntanya, marxaTurca]
    )

    // 84 · «Eine kleine Nachtmusik» (Wolfgang Amadeus Mozart, 1787): els quatre primers compassos, en sol
    private static let serenataMel = mel("""
        g4 r:0.5 d4:0.5 g4 r:0.5 d4:0.5 | g4:0.5 d4:0.5 g4:0.5 b4:0.5 d5:2 |
        c5 r:0.5 a4:0.5 c5 r:0.5 a4:0.5 | c5:0.5 a4:0.5 f#4:0.5 a4:0.5 d4:2
        """)
    /// A l'original, tota l'orquestra toca el mateix: aquí, l'esquerra dues octaves més avall.
    private static let serenataOctaves = duet(serenataMel, serenataMel.map { $0.rest ? $0 : Tone(midi: $0.midi - 24, beats: $0.beats) })
    private static let serenataAcords = song(serenataMel, play([gG, gG, leftD, leftD], .held))

    static let serenata = Lesson(
        id: "18-serenata", number: 84,
        title: "Petita serenata nocturna",
        summary: "Mozart: el començament més conegut",
        minutes: 10,
        steps: [
            .look(text: "Mozart la va escriure el 1787 per a una orquestra de corda, i es diu «Eine kleine Nachtmusik»: una petita serenata nocturna. Comença amb tota l'orquestra tocant el mateix: una nota, un silenci curt, una nota. Està en sol: el fa és sostingut. Aquí en toques els quatre primers compassos. Toca-ho de costat.",
                  picture: .symbol("moon.stars.fill")),
            bothListen("Escolta-ho, amb les dues mans en octaves, com l'orquestra.", serenataOctaves, fingers: noFingers, bpm: 80),
            handRhythm("Els dos primers compassos, amb la dreta. Després de cada sol, un silenci de mig cop.", measures(serenataMel, 0..<2), fingers: noFingers),
            handRhythm("Els dos següents: el mateix dibuix, amb do i la, i acaba al re de sota.", measures(serenataMel, 2..<4), fingers: noFingers),
            handRhythm("Els quatre seguits.", serenataMel, rounds: 1, fingers: noFingers),
            bothListen("Ara les dues mans fan el mateix, a dues octaves de distància.", serenataOctaves, fingers: noFingers),
            bothRhythm("Toca-ho. Els silencis, les dues mans alhora.", serenataOctaves, rounds: 1, fingers: noFingers),
            bothListen("I ara amb acords a l'esquerra: sol, i re.", serenataAcords, fingers: noFingers),
            bothRhythm("Toca-ho. L'acord s'aguanta mentre la dreta fa els silencis.", serenataAcords, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa, com a l'original. Si va massa de pressa, tria «Lent».", serenataOctaves, rounds: 1, fingers: noFingers, bpm: 88),
        ],
        isPiece: true
    )

    // 85 · «A la cova del rei de la muntanya» (Edvard Grieg, «Peer Gynt», 1875), en la menor
    private static let reiMel = mel("""
        a4:0.5 b4:0.5 c5:0.5 d5:0.5 e5:0.5 c5:0.5 e5 | d#5:0.5 b4:0.5 d#5 d5:0.5 bb4:0.5 d5 |
        a4:0.5 b4:0.5 c5:0.5 d5:0.5 e5:0.5 c5:0.5 e5:0.5 a5:0.5 | g5:0.5 e5:0.5 c5:0.5 e5:0.5 g5:2 |
        a4:0.5 b4:0.5 c5:0.5 d5:0.5 e5:0.5 c5:0.5 e5 | d#5:0.5 b4:0.5 d#5 d5:0.5 bb4:0.5 d5 |
        a4:0.5 b4:0.5 c5:0.5 d5:0.5 e5:0.5 c5:0.5 e5:0.5 a5:0.5 | a5:0.5 e5:0.5 c5:0.5 e5:0.5 a4:2
        """)
    /// L'esquerra, a cada cop: la i mi; si, i si bemoll; la i mi; do i sol.
    private static let reiBaix = mel("""
        a2 e3 a2 e3 | b2 b2 bb2 bb2 | a2 e3 a2 e3 | c3 g3 c3 g3 |
        a2 e3 a2 e3 | b2 b2 bb2 bb2 | a2 e3 a2 e3 | a2 e3 a2:2
        """)
    private static let reiTot = duet(reiMel, reiBaix)

    static let reiMuntanya = Lesson(
        id: "18-rei", number: 85,
        title: "A la cova del rei de la muntanya",
        summary: "Grieg: cada vegada més de pressa",
        minutes: 14,
        steps: [
            .look(text: "Edvard Grieg, un músic noruec, la va escriure el 1875 per a una obra de teatre, «Peer Gynt». Un noi entra a la cova dels trolls, que el persegueixen: la música comença baixet i lenta, i cada vegada va més de pressa. Està en la menor, amb dues tecles negres: el re sostingut i el si bemoll. Toca-ho de costat.",
                  picture: .symbol("figure.walk")),
            bothListen("Escolta-la: dues vegades la mateixa frase, i la segona acaba al la.", reiTot, fingers: noFingers, bpm: 72),
            handRhythm("El primer compàs, amb la dreta: puja del la al mi, i torna al do i al mi.", measures(reiMel, 0..<1), fingers: noFingers),
            handRhythm("El segon: re sostingut, si, re sostingut; i re, si bemoll, re. El dit no es mou gaire: només de tecla negra a blanca.", measures(reiMel, 1..<2), fingers: noFingers),
            handRhythm("Els quatre primers compassos, amb la dreta.", measures(reiMel, 0..<4), rounds: 1, fingers: noFingers),
            bothRhythm("L'esquerra sola, a cada cop: la i mi; si, i si bemoll; la i mi; do i sol.", measures(reiBaix, 0..<4), fingers: noFingers),
            bothListen("Els dos primers compassos, amb les dues mans.", measures(reiTot, 0..<2), fingers: noFingers),
            bothRhythm("Toca'ls.", measures(reiTot, 0..<2), fingers: noFingers),
            bothRhythm("Els dos següents.", measures(reiTot, 2..<4), fingers: noFingers),
            bothRhythm("La frase dues vegades, sencera.", reiTot, rounds: 1, fingers: noFingers),
            bothRhythm("Com a l'original, més de pressa.", reiTot, rounds: 1, fingers: noFingers, bpm: 76),
            bothRhythm("I encara més de pressa: els trolls t'empaiten. Si va massa de pressa, tria «Lent».", reiTot, rounds: 1, fingers: noFingers, bpm: 92),
        ],
        isPiece: true
    )

    // 86 · «Marxa turca» (Mozart, Sonata per a piano en la, 1783): la primera frase, a la meitat de velocitat
    /// Les semicorxeres de l'original, aquí corxeres: cada compàs de dos per quatre fa un compàs de quatre.
    private static let turcaAnacrusi = mel("r:2 b4:0.5 a4:0.5 g#4:0.5 a4:0.5")
    private static let turcaMel = mel("""
        c5 r d5:0.5 c5:0.5 b4:0.5 c5:0.5 | e5 r f5:0.5 e5:0.5 d#5:0.5 e5:0.5 |
        b5:0.5 a5:0.5 g#5:0.5 a5:0.5 b5:0.5 a5:0.5 g#5:0.5 a5:0.5 | c6:2 a5 c6 |
        b5 a5 g5 a5 | b5 a5 g5 a5 | b5 a5 g5 f#5 | e5:4
        """)
    /// La menor, mi, sol i si (amb el re sostingut i el fa sostingut), al registre greu.
    private static let tAm = [45, 48, 52], tE = [40, 44, 47], tG = [43, 47, 50], tB = [47, 51, 54]
    private static let turcaAcords = [tAm, tAm, tE, tAm, tG, tG, tB]
    private static let turcaTot = turcaAnacrusi + song(turcaMel, play(turcaAcords, .oomPah) + [(tE, .held)])

    static let marxaTurca = Lesson(
        id: "18-turca", number: 86,
        title: "Marxa turca",
        summary: "La peça de l'etapa: Mozart, en la menor",
        minutes: 16,
        steps: [
            .look(text: "Mozart va acabar una sonata per a piano amb aquesta marxa, el 1783. A Viena estaven de moda les bandes militars turques, amb tambors i plats. Aquí en toques la primera frase, a la meitat de la velocitat de l'original. Comença amb quatre notes que giren al voltant del la, amb el sol sostingut, abans del primer compàs. L'esquerra fa «um-pa». Toca-ho de costat.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-la.", turcaTot, fingers: noFingers, bpm: 72),
            handRhythm("El començament, amb la dreta: si, la, sol sostingut, la, i do. Després, el mateix gir una nota més amunt, i un altre més.", turcaAnacrusi + measures(turcaMel, 0..<2), fingers: noFingers),
            handRhythm("El gir de dalt dues vegades, i el do de dalt de tot.", measures(turcaMel, 2..<4), fingers: noFingers),
            handRhythm("La baixada: si, la, sol, la, dues vegades, i si, la, sol, fa sostingut, mi.", measures(turcaMel, 4..<8), rounds: 1, fingers: noFingers),
            bothRhythm("L'esquerra sola, «um-pa»: la menor, la menor, mi i la menor.", song([], play([tAm, tAm, tE, tAm], .oomPah)), fingers: noFingers),
            bothListen("El començament, amb les dues mans. L'esquerra entra amb el do.", measures(turcaTot, 0..<3), fingers: noFingers),
            bothRhythm("Toca'l.", measures(turcaTot, 0..<3), fingers: noFingers),
            bothRhythm("Els dos següents: el gir de dalt i el do.", measures(turcaTot, 3..<5), fingers: noFingers),
            bothRhythm("L'esquerra sola, la segona meitat: sol, sol, si i mi.", song([], play([tG, tG, tB], .oomPah) + [(tE, .held)]), fingers: noFingers),
            bothListen("La segona meitat, amb les dues mans.", measures(turcaTot, 5..<9), fingers: noFingers),
            bothRhythm("Toca-la.", measures(turcaTot, 5..<9), rounds: 1, fingers: noFingers),
            bothRhythm("Tota la frase. Si s'encalla, no passa res: ja la saps a trossos.", turcaTot, rounds: 1, fingers: noFingers),
            bothRhythm("I ara més de pressa. Si va massa de pressa, tria «Lent».", turcaTot, rounds: 1, fingers: noFingers, bpm: 84),
        ],
        isPiece: true
    )

    // MARK: Etapa 19 · Nivell 5

    static let stage19 = Stage(
        id: 19,
        title: "Música tranquil·la",
        summary: "Brahms, Satie i un vals amb terceres a la dreta",
        lessons: [bressol, gimnopedia, valsTerceres]
    )

    // 87 · «Cançó de bressol» (Johannes Brahms, «Wiegenlied», 1868): la primera meitat, en do
    private static let bressolAnacrusi = mel("r:2 e4:0.5 e4:0.5")
    private static let bressolMel = mel("""
        g4:2 e4:0.5 e4:0.5 | g4:2 e4:0.5 g4:0.5 | c5 b4:1.5 a4:0.5 | a4 g4 d4:0.5 e4:0.5 |
        f4 d4 d4:0.5 e4:0.5 | f4:2 d4:0.5 f4:0.5 | b4:0.5 a4:0.5 g4 b4 | c5:3
        """)
    /// L'acord de sol amb el fa: sol greu, fa i si.
    private static let gG7 = [43, 53, 59]
    private static let bressolTot = bressolAnacrusi
        + song(bressolMel, play([gC, gC, gG7, gG7, gG7, gG7, gG7], .waltz) + [(gC, .held)], meter: 3)

    static let bressol = Lesson(
        id: "19-bressol", number: 87,
        title: "Cançó de bressol",
        summary: "Brahms: per adormir un nen",
        minutes: 12,
        steps: [
            .look(text: "Johannes Brahms la va escriure el 1868 per al fill d'una amiga, i des de llavors s'ha cantat a tots els bressols. Va de tres per quatre i comença amb dues notes curtes, dos mis, abans del primer compàs. L'esquerra fa de vals: l'acord de do i l'acord de sol amb el fa. Aquí en toques la primera meitat. Toca-ho de costat.",
                  picture: .symbol("moon.haze.fill")),
            bothListen("Escolta-la.", bressolTot, fingers: noFingers, meter: 3, bpm: 72),
            handRhythm("La primera frase, amb la dreta: mi, mi, sol; mi, mi, sol; i puja fins al do.", bressolAnacrusi + measures(bressolMel, 0..<4, meter: 3), fingers: noFingers, meter: 3),
            handRhythm("La segona: fa, re, re, mi, i torna a pujar fins al do.", measures(bressolMel, 4..<8, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("L'esquerra sola, de vals: do, do, sol i sol. A l'acord de sol hi ha el fa: sol, fa i si.", song([], play([gC, gC, gG7, gG7], .waltz), meter: 3), fingers: noFingers, meter: 3),
            bothListen("La primera frase, amb les dues mans.", measures(bressolTot, 0..<5, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("Toca-la. L'esquerra entra amb el sol de la dreta.", measures(bressolTot, 0..<5, meter: 3), rounds: 1, fingers: noFingers, meter: 3),
            bothListen("La segona frase, sempre amb l'acord de sol fins al do del final.", measures(bressolTot, 5..<9, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("Toca-la.", measures(bressolTot, 5..<9, meter: 3), rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("Tota sencera. Si s'encalla, no passa res: ja la saps a trossos.", bressolTot, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("I ara a la seva velocitat, ben suau. Si va massa de pressa, tria «Lent».", bressolTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 72),
        ],
        isPiece: true
    )

    // 88 · «Gimnopèdia número 1» (Erik Satie, 1888): el començament
    /// Sol i re, amb la setena major: el baix greu, i a sobre re, fa sostingut i si; do sostingut, fa sostingut i la.
    private static let gymnoSol = [43, 50, 54, 59], gymnoRe = [38, 49, 54, 57]
    private static let gymnoMel = mel("""
        r:3 | r:3 | r:3 | r:3 | r f#5 a5 | g5 f#5 c#5 | b4 c#5 d5 | a4:3 | f#4:3 | r:3
        """)
    private static let gymnoAcords = (0..<5).flatMap { _ in [gymnoSol, gymnoRe] }
    private static let gymnoTot = song(gymnoMel, play(gymnoAcords, .bassFirst), meter: 3)

    static let gimnopedia = Lesson(
        id: "19-gimnopedia", number: 88,
        title: "Gimnopèdia",
        summary: "Satie: lenta i tranquil·la",
        minutes: 12,
        steps: [
            .look(text: "Erik Satie la va escriure a París el 1888, i és de les peces de piano més tranquil·les que hi ha. L'esquerra fa tota l'estona el mateix: un baix greu a l'u i, al dos, un acord que s'aguanta; primer sobre el sol i després sobre el re. Comença amb quatre compassos de l'esquerra sola, i la dreta hi canta per sobre. Està en re: el fa i el do són sostinguts. Toca-ho de costat.",
                  picture: .symbol("leaf.fill")),
            bothListen("Escolta-la.", gymnoTot, fingers: noFingers, meter: 3, bpm: 66),
            bothRhythm("L'esquerra sola. El sol greu a l'u i, al dos, re, fa sostingut i si. Després, el re greu, i do sostingut, fa sostingut i la. La mà salta: no corris.", song([], play([gymnoSol, gymnoRe, gymnoSol, gymnoRe], .bassFirst), meter: 3), fingers: noFingers, meter: 3),
            handRhythm("La melodia, amb la dreta. Comença al segon cop, dalt de tot: fa sostingut, la; sol, fa sostingut, do sostingut; si, do sostingut, re.", measures(gymnoMel, 4..<7, meter: 3), fingers: noFingers, meter: 3),
            handRhythm("Tota la melodia: després del re, un la i un fa sostingut llargs.", measures(gymnoMel, 4..<9, meter: 3), rounds: 1, fingers: noFingers, meter: 3),
            bothListen("Les dues mans: dos compassos de l'esquerra sola, i entra la melodia.", measures(gymnoTot, 2..<7, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("Toca-ho. La dreta entra al segon cop, alhora que l'acord de l'esquerra.", measures(gymnoTot, 2..<7, meter: 3), rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("El final: el la i el fa sostingut s'aguanten tot el compàs, i l'esquerra continua.", measures(gymnoTot, 6..<10, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("Tota sencera, amb els quatre compassos de l'esquerra sola al començament.", gymnoTot, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("I ara a la seva velocitat. Lenta, però sense aturar-se.", gymnoTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 66),
        ],
        isPiece: true
    )

    // 89 · Vals de les terceres (peça pròpia)
    /// Un compàs de vals: la dreta toca terceres (dues notes juntes, que comencen a un cop i duren `beats`), i
    /// l'esquerra, una nota a cada cop. Sense esquerra, només la dreta; sense terceres, només l'esquerra.
    private static func valsCompas(_ right: [(low: Int, high: Int, beats: Double)]?, _ left: [Int]?) -> [Tone] {
        var starts: [Int: (low: Int, high: Int, beats: Double)] = [:]
        var at = 0.0
        for third in right ?? [] { starts[Int(at)] = third; at += third.beats }
        guard let left else { return (right ?? []).map { Tone(midi: $0.low, beats: $0.beats, chord: [$0.high]) } }
        return (0..<3).map { beat in
            guard right != nil, let third = starts[beat] else { return Tone(midi: left[beat]) }
            return Tone(midi: left[beat], beats: 1, also: third.low, alsoHold: third.beats == 1 ? nil : third.beats, chord: [third.high])
        }
    }
    private static let tercA: [([(low: Int, high: Int, beats: Double)], [Int])] = [
        ([(72, 76, 2), (76, 79, 1)], [48, 52, 55]),
        ([(74, 77, 2), (71, 74, 1)], [43, 50, 53]),
        ([(67, 71, 1), (71, 74, 1), (74, 77, 1)], [43, 50, 53]),
        ([(72, 76, 3)], [48, 52, 55]),
    ]
    private static let tercB: [([(low: Int, high: Int, beats: Double)], [Int])] = [
        ([(69, 72, 2), (65, 69, 1)], [41, 45, 48]),
        ([(64, 67, 3)], [48, 52, 55]),
        ([(62, 65, 1), (67, 71, 1), (71, 74, 1)], [43, 50, 53]),
        ([(72, 76, 3)], [48, 52, 55]),
    ]
    private static func valsDues(_ part: [([(low: Int, high: Int, beats: Double)], [Int])]) -> [Tone] { part.flatMap { valsCompas($0.0, $0.1) } }
    private static func valsDreta(_ part: [([(low: Int, high: Int, beats: Double)], [Int])]) -> [Tone] { part.flatMap { valsCompas($0.0, nil) } }
    private static func valsEsquerra(_ part: [([(low: Int, high: Int, beats: Double)], [Int])]) -> [Tone] { part.flatMap { valsCompas(nil, $0.1) } }
    private static let valsPrimera = valsDues(tercA), valsSegona = valsDues(tercB)
    private static let valsTot = valsPrimera + valsSegona + valsPrimera

    static let valsTerceres = Lesson(
        id: "19-terceres", number: 89,
        title: "Vals de les terceres",
        summary: "La peça de l'etapa: dues notes juntes a la dreta",
        minutes: 15,
        steps: [
            .look(text: "Una tercera són dues notes amb una tecla blanca entremig: do i mi, re i fa, mi i sol. Sonen bé juntes, i molts valsos porten la melodia en terceres. En aquest, fet per a Clau, la dreta toca sempre dues notes alhora, amb els dits 1 i 3 o 2 i 4. L'esquerra fa una nota a cada cop: el baix i dues més de l'acord. Té dues frases, i la primera torna al final. Toca-ho de costat.",
                  picture: .keyboard(giratKeys([72, 76], [72: 1, 76: 3]))),
            bothListen("Escolta'l sencer.", valsTot, fingers: noFingers, meter: 3, bpm: 80),
            handRhythm("Les terceres de la primera frase, amb la dreta sola. Les dues notes, sempre juntes.", valsDreta(tercA), fingers: noFingers, meter: 3),
            bothRhythm("L'esquerra de la primera frase, una nota a cada cop: do, mi, sol; sol, re, fa, dues vegades; i do, mi, sol.", valsEsquerra(tercA), fingers: noFingers, meter: 3),
            bothListen("Els dos primers compassos, amb les dues mans.", measures(valsPrimera, 0..<2, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("Toca'ls. Al primer cop sonen tres notes alhora: el baix i la tercera.", measures(valsPrimera, 0..<2, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("Els dos següents: les terceres pugen, i tornen al do.", measures(valsPrimera, 2..<4, meter: 3), fingers: noFingers, meter: 3),
            bothRhythm("La primera frase sencera.", valsPrimera, rounds: 1, fingers: noFingers, meter: 3),
            handRhythm("La segona frase, amb la dreta: les terceres baixen fins al mi i al sol, i tornen a pujar cap al do.", valsDreta(tercB), fingers: noFingers, meter: 3),
            bothRhythm("L'esquerra de la segona frase: fa, la, do; do, mi, sol; sol, re, fa; i do, mi, sol.", valsEsquerra(tercB), fingers: noFingers, meter: 3),
            bothListen("La segona frase, amb les dues mans.", valsSegona, fingers: noFingers, meter: 3),
            bothRhythm("Toca-la.", valsSegona, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("Tot sencer: la primera frase, la segona i la primera un altre cop. Si s'encalla, no passa res: ja el saps a trossos.", valsTot, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("I ara més de pressa, com un vals que es balla. Si va massa de pressa, tria «Lent».", valsTot, rounds: 1, fingers: noFingers, meter: 3, bpm: 84),
        ],
        isPiece: true
    )

}

private extension Keyboard {
    /// Només la mitja part de la dreta.
    var rightHandOnly: Keyboard {
        var keyboard = self
        keyboard.low = 60
        return keyboard
    }
}
