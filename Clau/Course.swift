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
}

struct Stage: Identifiable, Equatable {
    let id: Int
    let title: String
    let summary: String
    let lessons: [Lesson]
}

// MARK: - Contingut

enum Course {
    static let stages: [Stage] = [stage1, stage2, stage3, stage4, stage5, stage6, stage7, stage8, stage9, stage10, stage11]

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

    /// Amb bemolls, dos compassos per rengle: amb quatre, els signes toquen els pals.
    private static func bothScore(_ tones: [Tone], counts: Bool = true, meter: Int = 4) -> Score {
        Score(tones: tones, counts: counts, bars: true, grand: true, meter: meter, rowBeats: tones.contains(where: \.flat) ? 8 : nil)
    }

    private static func bothListen(_ text: String, _ tones: [Tone], fingers: [Int: Int]? = nil, meter: Int = 4) -> Step {
        let keys = handKeys(tones)
        return .listen(text: text, tones: tones, bpm: 60,
                       keyboard: bothKeys(keys.left, keys.right, bothScore(tones, meter: meter), fingers: fingers), pulse: true)
    }

    private static func bothRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, counts: Bool = true, fingers: [Int: Int]? = nil,
                                   meter: Int = 4) -> Step {
        let keys = handKeys(tones)
        return .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds,
                       keyboard: bothKeys(keys.left, keys.right, bothScore(tones, counts: counts, meter: meter), fingers: fingers))
    }

    private static func handRhythm(_ text: String, _ tones: [Tone], rounds: Int = 2, fingers: [Int: Int]? = nil, meter: Int = 4) -> Step {
        let keys = handKeys(tones).right
        return .rhythm(text: text, tones: tones, bpm: 60, rounds: rounds,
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
            .look(text: "Acompanyar és posar acords sota una melodia. L'esquerra en toca un a cada compàs i l'aguanta; la dreta continua cantant a sobre. Si toques a la pantalla del telèfon, posa'l de costat.",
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
            .look(text: "L'última peça té tres parts de quatre compassos. La primera és clara, amb acords majors; a la segona arriben els núvols, amb l'acord de do menor; a la tercera, torna la claror. Si toques a la pantalla del telèfon, posa'l de costat.",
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

    // MARK: Etapa 9 · Cançons per practicar

    static let stage9 = Stage(
        id: 9,
        title: "Cançons per practicar",
        summary: "Cançons conegudes amb les dues mans",
        lessons: [xai, clarDeLluna, joanet, campanetes]
    )

    /// Una cançó amb una nota de sota a cada compàs: do o sol, com a l'Oda de la L37.
    private static func bassSong(_ bars: [(bass: Int, bar: [Tone])]) -> [Tone] { bars.flatMap { withBass($0.bass, $0.bar) } }
    /// Una cançó amb un acord a cada compàs, com a la L51.
    private static func chordSong(_ bars: [(chord: [Int], bar: [Tone])]) -> [Tone] { bars.flatMap { withChord($0.chord, $0.bar) } }
    /// Només l'esquerra: la nota de cada compàs, aguantada quatre cops; o l'acord, quatre vegades
    /// (sols, els acords es toquen en negres: en rodones costen massa, vegeu la L51).
    private static func leftOnly(_ tones: [Tone]) -> [Tone] {
        tones.compactMap { tone in tone.also.map { (bass: $0, chord: tone.chord, beats: tone.alsoWritten) } }.flatMap { bar in
            bar.chord.isEmpty ? [long(bar.bass, bar.beats)] : four([bar.bass] + bar.chord)
        }
    }

    // 53 · El xai de la Maria (popular)
    private static let xaiA = bassSong([(lC, tones([E, D, C, D])), (lC, tones([E, E]) + [long(E, 2)]),
                                        (lG, tones([D, D]) + [long(D, 2)]), (lC, tones([E, G]) + [long(G, 2)])])
    private static let xaiB = bassSong([(lC, tones([E, D, C, D])), (lC, tones([E, E, E, E])),
                                        (lG, tones([D, D, E, D])), (lC, [long(C, 4)])])
    private static let xaiTot = xaiA + xaiB

    static let xai = Lesson(
        id: "9-xai", number: 53,
        title: "El xai de la Maria",
        summary: "Una cançó popular, amb do i sol a sota",
        minutes: 8,
        steps: [
            .look(text: "Ara toca gaudir: cançons conegudes, amb les dues mans. La primera és molt antiga i se n'han cantat moltes lletres. La dreta fa la melodia amb els cinc dits de sempre i l'esquerra posa una nota llarga a cada compàs: do o sol. Si toques a la pantalla del telèfon, posa'l de costat.",
                  picture: .symbol("music.note")),
            bothListen("Escolta-la sencera.", xaiTot),
            handRhythm("La melodia sola, amb la dreta.", xaiA.map(\.withoutBass) + xaiB.map(\.withoutBass), rounds: 1),
            bothRhythm("Només l'esquerra: do amb el dit 5 i sol amb el polze. Aguanta cada nota els quatre cops.", odaBaixos),
            bothListen("La primera meitat, amb les dues mans.", xaiA),
            bothRhythm("Toca-la. Les mans comencen juntes a cada compàs.", xaiA),
            bothListen("La segona meitat. Acaba amb un do llarg.", xaiB),
            bothRhythm("Toca-la.", xaiB),
            bothRhythm("Tota sencera.", xaiTot, rounds: 1),
            bothRhythm("Ara sense els punts: només amb el que veus escrit.", xaiTot, rounds: 1, counts: false),
        ],
        isPiece: true
    )

    // 54 · Al clar de la lluna (popular francesa)
    private static let llunaFrase = bassSong([(lC, tones([C, C, C, D])), (lG, [long(E, 2), long(D, 2)]),
                                              (lG, tones([C, E, D, D])), (lC, [long(C, 4)])])
    private static let llunaTot = llunaFrase + llunaFrase

    static let clarDeLluna = Lesson(
        id: "9-lluna", number: 54,
        title: "Al clar de la lluna",
        summary: "Una cançó popular francesa",
        minutes: 7,
        steps: [
            .look(text: "Una cançó popular francesa: «Au clair de la lune». Aquí en toques la frase del començament, que es canta dues vegades. Té notes de dos cops i de quatre: compta-les bé.",
                  picture: .symbol("moon.stars.fill")),
            bothListen("Escolta-la: la mateixa frase, dues vegades.", llunaTot),
            handRhythm("La melodia sola, amb la dreta.", llunaFrase.map(\.withoutBass)),
            bothRhythm("Només l'esquerra: do i sol, de quatre cops cada un. A la cançó, el sol s'hi està dos compassos.", odaBaixos),
            bothListen("Amb les dues mans. Al segon compàs, el mi i el re duren dos cops cada un.", llunaFrase),
            bothRhythm("Toca la frase, dues vegades bé: com a la cançó.", llunaFrase),
            bothRhythm("Ara sense els punts: només amb el que veus escrit.", llunaFrase, counts: false),
        ],
        isPiece: true
    )

    // 55 · En Joanet (popular alemanya, «Hänschen klein»)
    private static let joanetA = chordSong([(leftC, tones([G, E]) + [long(E, 2)]), (leftG, tones([F, D]) + [long(D, 2)]),
                                            (leftC, tones([C, D, E, F])), (leftC, tones([G, G]) + [long(G, 2)])])
    private static let joanetB = chordSong([(leftC, tones([G, E]) + [long(E, 2)]), (leftG, tones([F, D]) + [long(D, 2)]),
                                            (leftC, tones([C, E, G, G])), (leftC, [long(C, 4)])])
    private static let joanetC = chordSong([(leftG, tones([D, D, D, D])), (leftG, tones([D, E]) + [long(F, 2)]),
                                            (leftC, tones([E, E, E, E])), (leftC, tones([E, F]) + [long(G, 2)])])
    private static let joanetTot = joanetA + joanetB + joanetC + joanetB

    static let joanet = Lesson(
        id: "9-joanet", number: 55,
        title: "En Joanet",
        summary: "Una cançó alemanya, amb els acords de do i de sol",
        minutes: 12,
        steps: [
            .look(text: "Una cançó infantil alemanya: un nen que se'n va pel món i torna a casa. Ara l'esquerra ja no fa una nota sola: fa els acords de do i de sol, un a cada compàs. Té tres parts: la primera, una de nova i la segona un altre cop.",
                  picture: .symbol("figure.walk")),
            bothListen("Escolta-la sencera.", joanetTot),
            handRhythm("La melodia de la primera part i de la segona, amb la dreta.", (joanetA + joanetB).map(\.withoutBass), rounds: 1),
            handRhythm("La part del mig, amb la dreta. Comença amb quatre res.", joanetC.map(\.withoutBass), rounds: 1),
            bothRhythm("Els acords sols, amb l'esquerra: do, sol, do i do, quatre de cada. Al canvi, el polze es queda al sol.", leftOnly(joanetA)),
            bothListen("La primera part, amb les dues mans.", joanetA),
            bothRhythm("Toca-la.", joanetA),
            bothListen("La segona part: comença igual i acaba al do.", joanetB),
            bothRhythm("Toca-la.", joanetB),
            bothListen("La part del mig: dos compassos de sol i dos de do.", joanetC),
            bothRhythm("Toca-la.", joanetC),
            bothRhythm("La primera meitat seguida: la primera part i la segona.", joanetA + joanetB, rounds: 1),
            bothRhythm("La segona meitat seguida: la part del mig i la segona un altre cop.", joanetC + joanetB, rounds: 1),
            bothRhythm("Tota sencera, d'una tirada. Si s'encalla, no passa res: ja la saps a trossos.", joanetTot, rounds: 1),
        ],
        isPiece: true
    )

    // 56 · Les campanetes («Jingle Bells», la tornada)
    private static let campanesA = chordSong([(leftC, tones([E, E]) + [long(E, 2)]), (leftC, tones([E, E]) + [long(E, 2)]),
                                              (leftC, tones([E, G, C, D])), (leftC, [long(E, 4)])])
    private static let campanesB = chordSong([(leftF, tones([F, F, F, F])), (leftC, tones([F, E, E, E])),
                                              (leftG, tones([E, D, D, E])), (leftG, [long(D, 2), long(G, 2)])])
    private static let campanesC = chordSong([(leftF, tones([F, F, F, F])), (leftC, tones([F, E, E, E])),
                                              (leftG, tones([G, G, F, D])), (leftC, [long(C, 4)])])
    private static let campanesTot = campanesA + campanesB + campanesA + campanesC

    static let campanetes = Lesson(
        id: "9-campanetes", number: 56,
        title: "Les campanetes",
        summary: "La tornada de «Jingle Bells», amb do, fa i sol",
        minutes: 14,
        steps: [
            .look(text: "La tornada de «Jingle Bells», la cançó de les campanetes. L'esquerra fa els tres acords que coneixes: do, fa i sol. La dreta toca molts mis seguits: no corris.",
                  picture: .symbol("bell.fill")),
            bothListen("Escolta-la sencera.", campanesTot),
            handRhythm("La melodia de la primera part, amb la dreta: la que es repeteix.", campanesA.map(\.withoutBass)),
            handRhythm("La de la segona i l'última part, amb la dreta.", (campanesB + campanesC).map(\.withoutBass), rounds: 1),
            bothRhythm("Els acords sols, amb l'esquerra: fa, do, sol i sol, quatre de cada. De fa a do, el dit 5 es queda al do.", leftOnly(campanesB)),
            bothListen("La primera part, amb les dues mans: tot amb l'acord de do.", campanesA),
            bothRhythm("Toca-la.", campanesA),
            bothListen("La segona part: fa, do, sol i sol.", campanesB),
            bothRhythm("Toca-la.", campanesB),
            bothListen("L'última part: comença com la segona i acaba al do.", campanesC),
            bothRhythm("Toca-la.", campanesC),
            bothRhythm("La primera meitat seguida: la primera part i la segona.", campanesA + campanesB, rounds: 1),
            bothRhythm("La segona meitat seguida: la primera part un altre cop i l'última.", campanesA + campanesC, rounds: 1),
            bothRhythm("Tota sencera, d'una tirada. Si s'encalla, no passa res: ja la saps a trossos.", campanesTot, rounds: 1),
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

    /// Una nota escrita que dura `beats`.
    private static func note(_ midi: Int, _ beats: Double = 1) -> Tone { Tone(midi: midi, beats: beats) }

    /// L'esquerra toca sola l'acord (la dreta calla) i la dreta entra després: el compàs comença amb l'acord.
    private static func leftFirst(_ keys: [Int], _ beats: Double, _ right: [Tone]) -> [Tone] { [chord(keys, beats)] + right }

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

    /// L'esquerra a «um-pa»: la nota de baix sola al primer cop i al tercer, i la resta de l'acord al segon i al quart.
    /// Només en un compàs de quatre negres; si no, l'acord sencer al primer cop.
    private static func oomPah(_ keys: [Int], _ bar: [Tone]) -> [Tone] {
        guard bar.count == 4, bar.allSatisfy({ $0.beats == 1 }) else { return withChord(keys, bar) }
        var tones = bar
        for index in [0, 2] { tones[index].also = keys[0] }
        for index in [1, 3] {
            tones[index].also = keys[1]
            tones[index].chord = Array(keys.dropFirst(2))
        }
        return tones
    }

    /// «Um-pa» amb l'esquerra sola: baix, acord, baix, acord.
    private static func oomPahLeft(_ keys: [Int]) -> [Tone] {
        let upper = Array(keys.dropFirst())
        return [note(keys[0]), chord(upper), note(keys[0]), chord(upper)]
    }

    private static let susannaInici = leftFirst(leftC, 2, tones([C, D]))
    /// Una estrofa: la primera frase acaba al re i la segona, al do. `last`: és l'última i no torna a començar.
    private static func susannaEstrofa(pah: Bool, last: Bool) -> [Tone] {
        let bar: ([Int], [Tone]) -> [Tone] = pah ? oomPah : { withChord($0, $1) }
        return bar(leftC, tones([E, G, G, A])) + bar(leftC, tones([G, E, C, D]))
            + bar(leftC, tones([E, E, D, C])) + bar(leftG, [note(D, 2)] + tones([C, D]))
            + bar(leftC, tones([E, G, G, A])) + bar(leftC, tones([G, E, C, D]))
            + bar(leftG, tones([E, E, D, D])) + bar(leftC, last ? [note(C, 4)] : [note(C, 2)] + tones([C, D]))
    }
    private static let susanna1 = susannaInici + susannaEstrofa(pah: false, last: false)
    private static let susanna2 = susannaEstrofa(pah: true, last: false)
    private static let susannaPrimera = susanna1 + susanna2
    private static let susannaTota = susannaPrimera + susannaEstrofa(pah: false, last: false) + susannaEstrofa(pah: true, last: true)

    static let susanna = Lesson(
        id: "10-susanna", number: 58,
        title: "Oh, Susanna",
        summary: "Una cançó americana, amb l'esquerra a «um-pa»",
        minutes: 15,
        steps: [
            .look(text: "Una cançó americana de fa més de cent cinquanta anys, amb quatre estrofes. Comença a mig compàs: al primer cop l'esquerra toca sola l'acord, i la dreta entra al tercer. La dreta arriba fins al la: el fa no hi surt, així que el dit 4 va al sol i el 5 s'estira fins al la. Si toques a la pantalla del telèfon, posa'l de costat.",
                  picture: .keyboard(bothKeys([], [C, D, E, G, A], fingers: susannaFingers).rightHandOnly)),
            bothListen("Escolta-la sencera: quatre estrofes.", susannaTota, fingers: susannaFingers),
            handRhythm("La melodia d'una estrofa, amb la dreta. Els dos primers cops són silenci: comences al tercer.", susanna1.map(\.rightPart), rounds: 1, fingers: susannaFingers),
            bothRhythm("Els acords de l'estrofa, amb l'esquerra: do, do, do, sol, do, do, sol i do, quatre de cada.", [leftC, leftC, leftC, leftG, leftC, leftC, leftG, leftC].flatMap(four), rounds: 1),
            bothListen("La primera estrofa, amb les dues mans. L'esquerra toca l'acord i l'aguanta.", susanna1, fingers: susannaFingers),
            bothRhythm("Toca-la.", susanna1, rounds: 1, fingers: susannaFingers),
            .look(text: "A la segona estrofa l'esquerra canvia: fa «um-pa». Al primer cop i al tercer, només la nota de baix, amb el dit 5; al segon i al quart, les altres dues notes de l'acord. Així l'acompanyament camina.",
                  picture: .staff(Score(tones: oomPahLeft(leftC) + oomPahLeft(leftG), bars: true, bass: true))),
            bothRhythm("L'«um-pa» sol, amb l'esquerra: dos compassos de do i dos de sol.", oomPahLeft(leftC) + oomPahLeft(leftC) + oomPahLeft(leftG) + oomPahLeft(leftG)),
            bothListen("La segona estrofa, amb l'«um-pa».", susanna2, fingers: susannaFingers),
            bothRhythm("Toca-la. Les dues mans toquen a cada cop.", susanna2, rounds: 1, fingers: susannaFingers),
            bothRhythm("Les dues primeres estrofes seguides.", susannaPrimera, rounds: 1, fingers: susannaFingers),
            bothRhythm("Tota sencera: quatre estrofes, una amb acords llargs i una amb «um-pa». Si s'encalla, no passa res: ja la saps a trossos.", susannaTota, rounds: 1, fingers: susannaFingers),
        ],
        isPiece: true
    )

    // 59 · Quan els sants («When the Saints Go Marching In», popular)
    /// Els tres cops de la dreta després de l'acord sol de l'esquerra: «oh, when the».
    private static func santsEntrada(_ keys: [Int], _ right: [Int]) -> [Tone] { leftFirst(keys, 1, tones(right)) }
    private static let sants1 = santsEntrada(leftC, [C, E, F]) + withChord(leftC, [note(G, 4)])
        + santsEntrada(leftC, [C, E, F]) + withChord(leftC, [note(G, 4)])
    private static let sants2 = santsEntrada(leftC, [C, E, F]) + withChord(leftC, [note(G, 2), note(E, 2)])
        + withChord(leftC, [note(C, 2), note(E, 2)]) + withChord(leftG, [note(D, 4)])
    private static let sants3 = santsEntrada(leftC, [E, E, D]) + withChord(leftC, [note(C, 3), note(C)])
        + withChord(leftF, [note(E, 2), note(G, 2)]) + withChord(leftF, [note(G), note(F, 3)])
    private static let sants4 = santsEntrada(leftC, [E, F, G]) + withChord(leftC, [note(E, 2), note(C, 2)])
        + withChord(leftG, [note(D, 4)]) + withChord(leftC, [note(C, 4)])
    private static let santsUna = sants1 + sants2 + sants3 + sants4
    private static let santsTot = santsUna + santsUna

    static let sants = Lesson(
        id: "10-sants", number: 59,
        title: "Quan els sants",
        summary: "«When the Saints»: la dreta entra després d'un silenci",
        minutes: 15,
        steps: [
            .look(text: "Una cançó de New Orleans, de les que toquen les bandes pel carrer. Gairebé cada frase comença igual: al primer cop l'esquerra toca l'acord sola, i la dreta entra al segon amb tres notes que porten cap a una de llarga. Té quatre frases, i les bandes la toquen dues vegades seguides: trenta-dos compassos.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-la sencera, dues vegades.", santsTot),
            handRhythm("La melodia de les dues primeres frases, amb la dreta. Cada frase comença amb un silenci.", (sants1 + sants2).map(\.rightPart), rounds: 1),
            handRhythm("La de les dues últimes.", (sants3 + sants4).map(\.rightPart), rounds: 1),
            bothRhythm("Els acords de la tercera frase, amb l'esquerra: do, do, fa i fa, quatre de cada.", four(leftC) + four(leftC) + four(leftF) + four(leftF), rounds: 1),
            bothListen("La primera frase, amb les dues mans: dues vegades «oh, when the saints».", sants1),
            bothRhythm("Toca-la. Aguanta el sol llarg els quatre cops.", sants1),
            bothListen("La segona: acaba al re, amb l'acord de sol.", sants2),
            bothRhythm("Toca-la.", sants2),
            bothListen("La tercera: l'acord de fa arriba a mitja frase.", sants3),
            bothRhythm("Toca-la.", sants3),
            bothListen("L'última: torna a començar com la primera i acaba al do.", sants4),
            bothRhythm("Toca-la.", sants4),
            bothRhythm("La primera meitat seguida.", sants1 + sants2, rounds: 1),
            bothRhythm("La segona meitat seguida.", sants3 + sants4, rounds: 1),
            bothRhythm("Una vegada sencera: setze compassos.", santsUna, rounds: 1),
            bothRhythm("Com les bandes: dues vegades seguides, sense aturar-te entre l'una i l'altra.", santsTot, rounds: 1),
        ],
        isPiece: true
    )

    // 60 · Quatre acords (peça pròpia)
    private static let quatreA = withChord(leftC, [note(G, 1.5), note(E, 0.5), note(E), note(D)])
        + withChord(leftG, [note(D, 1.5), note(D, 0.5), note(E), note(D)])
        + withChord(leftAm, [note(C, 1.5), note(E, 0.5), note(E), note(C)])
        + withChord(leftF, [note(F), note(E), note(C, 2)])
    private static let quatreA2 = withChord(leftC, [note(E, 1.5), note(G, 0.5), note(G), note(E)])
        + withChord(leftG, [note(D, 1.5), note(E, 0.5), note(D, 2)])
        + withChord(leftAm, tones([C, E, E, D]))
        + withChord(leftF, [note(C, 1.5), note(D, 0.5), note(C, 2)])
    private static let quatreB = withChord(leftAm, tones([C, C, E, E]))
        + withChord(leftF, [note(F, 2), note(E), note(D)])
        + withChord(leftC, [note(E), note(E), note(D, 0.5), note(C, 0.5), note(D)])
        + withChord(leftG, [note(D, 4)])
    private static let quatreB2 = withChord(leftAm, tones([E, E, E, D]))
        + withChord(leftF, [note(C), note(D), note(F, 2)])
        + withChord(leftC, tones([E, E, G, E]))
        + withChord(leftG, [note(D, 2), note(E), note(F)])
    private static let quatreFinal = withChord(leftC, [note(G, 1.5), note(E, 0.5), note(E), note(D)])
        + withChord(leftG, [note(D, 1.5), note(D, 0.5), note(G), note(F)])
        + withChord(leftF, [note(F, 1.5), note(E, 0.5), note(D, 2)])
        + withChord(leftC, [note(C, 4)])
    private static let quatreEstrofa = quatreA + quatreA2
    private static let quatreTornada = quatreB + quatreB2
    private static let quatreMeitat = quatreEstrofa + quatreTornada
    private static let quatreTot = quatreMeitat + quatreMeitat + quatreFinal

    static let quatreAcords = Lesson(
        id: "10-quatre", number: 60,
        title: "Quatre acords",
        summary: "Una cançó amb aire de pop: do, sol, la menor i fa",
        minutes: 15,
        steps: [
            .look(text: "Una cançó feta per a Clau, amb els quatre acords del pop. Com les cançons de la ràdio, té estrofa i tornada, les dues un altre cop, i un final: trenta-sis compassos. La dreta porta notes amb punt: la primera dura un cop i mig i la segona, mig cop.",
                  picture: .symbol("music.mic")),
            bothListen("Escolta-la sencera.", quatreTot),
            handRhythm("La melodia de l'estrofa, amb la dreta. Nota llarga i curta: «taaa-ta».", quatreEstrofa.map(\.withoutBass), rounds: 1),
            handRhythm("La de la tornada, que comença pel la menor.", quatreTornada.map(\.withoutBass), rounds: 1),
            bothRhythm("Els acords de l'estrofa, amb l'esquerra: do, sol, la menor i fa, quatre de cada.", quatreDelPop),
            bothListen("La primera meitat de l'estrofa, amb les dues mans.", quatreA),
            bothRhythm("Toca-la.", quatreA),
            bothListen("La segona meitat: els mateixos acords, la melodia canvia.", quatreA2),
            bothRhythm("Toca-la.", quatreA2),
            bothListen("La primera meitat de la tornada: la menor, fa, do i sol.", quatreB),
            bothRhythm("Toca-la. Al tercer compàs, el re i el do duren mig cop cada un.", quatreB),
            bothListen("La segona meitat de la tornada.", quatreB2),
            bothRhythm("Toca-la.", quatreB2),
            bothListen("El final: do, sol, fa i do.", quatreFinal),
            bothRhythm("Toca'l.", quatreFinal),
            bothRhythm("L'estrofa sencera.", quatreEstrofa, rounds: 1),
            bothRhythm("La tornada sencera.", quatreTornada, rounds: 1),
            bothRhythm("Tota sencera: estrofa, tornada, estrofa, tornada i final. Si s'encalla, no passa res: ja la saps a trossos.", quatreTot, rounds: 1),
        ],
        isPiece: true
    )

    // 61 · Pluja d'estiu (peça pròpia)
    private static let plujaObertura = withChord(leftAm, [note(E, 1.5), note(D, 0.5), note(C), note(E)])
    private static let plujaA = plujaObertura
        + withChord(leftF, [note(F, 1.5), note(E, 0.5), note(D), note(C)])
        + withChord(leftC, [note(E), note(G, 1.5), note(E, 0.5), note(C)])
        + withChord(leftG, [note(D, 2), note(E), note(D)])
    private static let plujaB = plujaObertura
        + withChord(leftF, tones([F, F, E, D]))
        + withChord(leftG, tones([D, E, F, D]))
        + withChord(leftC, [note(C, 4)])
    private static let plujaC = withChord(leftF, tones([C, F, F, E]))
        + withChord(leftC, [note(E), note(G, 2), note(E)])
        + withChord(leftG, tones([D, E, F, G]))
        + withChord(leftAm, [note(E, 2), note(C, 2)])
    private static let plujaD = withChord(leftF, tones([C, F, F, E]))
        + withChord(leftC, [note(E, 1.5), note(D, 0.5), note(C, 2)])
        + withChord(leftG, tones([D, E, F, D]))
        + withChord(leftC, [note(C, 4)])
    private static let plujaEstrofa = plujaA + plujaB
    private static let plujaTornada = plujaC + plujaD
    private static let plujaMeitat = plujaEstrofa + plujaTornada
    private static let plujaTota = plujaMeitat + plujaMeitat

    static let plujaEstiu = Lesson(
        id: "10-pluja", number: 61,
        title: "Pluja d'estiu",
        summary: "Una balada que comença pel la menor",
        minutes: 14,
        steps: [
            .look(text: "L'última cançó, també feta per a Clau, és una balada: lenta i una mica trista al començament. L'estrofa comença pel la menor; la tornada, pel fa, i s'obre com quan surt el sol després de la pluja. Estrofa i tornada, dues vegades: trenta-dos compassos. Toca-la a poc a poc i deixa sonar els acords.",
                  picture: .symbol("cloud.sun.rain.fill")),
            bothListen("Escolta-la sencera.", plujaTota),
            handRhythm("La melodia de l'estrofa, amb la dreta.", plujaEstrofa.map(\.withoutBass), rounds: 1),
            handRhythm("La de la tornada.", plujaTornada.map(\.withoutBass), rounds: 1),
            bothRhythm("Els acords de l'estrofa, amb l'esquerra: la menor, fa, do i sol, quatre de cada.", four(leftAm) + four(leftF) + four(leftC) + four(leftG)),
            bothListen("La primera meitat de l'estrofa, amb les dues mans.", plujaA),
            bothRhythm("Toca-la. Al tercer compàs, el sol dura un cop i mig.", plujaA),
            bothListen("La segona meitat: comença igual i acaba al do.", plujaB),
            bothRhythm("Toca-la.", plujaB),
            bothListen("La primera meitat de la tornada: fa, do, sol i la menor.", plujaC),
            bothRhythm("Toca-la.", plujaC),
            bothListen("La segona meitat de la tornada: acaba al do.", plujaD),
            bothRhythm("Toca-la.", plujaD),
            bothRhythm("L'estrofa sencera.", plujaEstrofa, rounds: 1),
            bothRhythm("La tornada sencera.", plujaTornada, rounds: 1),
            bothRhythm("Tota sencera: estrofa i tornada, dues vegades. Si s'encalla, no passa res: ja la saps a trossos.", plujaTota, rounds: 1),
        ],
        isPiece: true
    )

    // MARK: Etapa 11 · Nivell 3

    static let stage11 = Stage(
        id: 11,
        title: "Nivell 3",
        summary: "Bach, Beethoven i síncopes: els dits els tries tu",
        lessons: [acordRe, minuet, elisa, ciutatDeNit]
    )

    /// Cap número de dit: a les peces del nivell 3, l'alumne els tria.
    private static let noFingers: [Int: Int] = [:]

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
    private static let G4 = 67, A4 = 69, B4 = 71, C5 = 72, D5 = 74, E5 = 76, Fs5 = 78, G5 = 79, Fs4 = 66
    /// Un compàs de tres per quatre amb l'acord a sota, aguantat els tres cops.
    private static func bar3(_ keys: [Int], _ bar: [Tone]) -> [Tone] { withChord(keys, bar, beats: 3) }
    /// Un compàs de vals: la nota de baix al primer cop i la resta de l'acord al segon i al tercer, si la dreta hi toca.
    private static func waltz(_ keys: [Int], _ bar: [Tone]) -> [Tone] {
        var starts: [Double] = []
        var at = 0.0
        for tone in bar { starts.append(at); at += tone.beats }
        guard let second = starts.firstIndex(of: 1), let third = starts.firstIndex(of: 2) else { return bar3(keys, bar) }
        var tones = bar
        tones[0].also = keys[0]
        for index in [second, third] {
            tones[index].also = keys[1]
            tones[index].chord = Array(keys.dropFirst(2))
        }
        return tones
    }
    private static func minuetPart(_ bar: ([Int], [Tone]) -> [Tone]) -> [Tone] {
        let m1 = bar(leftG, [note(D5), note(G4, 0.5), note(A4, 0.5), note(B4, 0.5), note(C5, 0.5)])
        let m2 = bar(leftG, [note(D5), note(G4), note(G4)])
        let m3 = bar(leftC, [note(E5), note(C5, 0.5), note(D5, 0.5), note(E5, 0.5), note(Fs5, 0.5)])
        let m4 = bar(leftG, [note(G5), note(G4), note(G4)])
        let m5 = bar(leftAm, [note(C5), note(D5, 0.5), note(C5, 0.5), note(B4, 0.5), note(A4, 0.5)])
        let m6 = bar(leftG, [note(B4), note(C5, 0.5), note(B4, 0.5), note(A4, 0.5), note(G4, 0.5)])
        let m7 = bar(leftD, [note(Fs4), note(G4, 0.5), note(A4, 0.5), note(B4, 0.5), note(G4, 0.5)])
        let m8 = bar(leftD, [note(A4, 3)])
        let m15 = bar(leftD, [note(A4), note(B4, 0.5), note(A4, 0.5), note(G4, 0.5), note(Fs4, 0.5)])
        let m16 = bar(leftG, [note(G4, 3)])
        return m1 + m2 + m3 + m4 + m5 + m6 + m7 + m8 + m1 + m2 + m3 + m4 + m5 + m6 + m15 + m16
    }
    /// Els compassos `range` d'un tros (comptats des de 0), de `meter` cops cada un.
    private static func measures(_ tones: [Tone], _ range: Range<Int>, meter: Double = 3) -> [Tone] {
        var at = 0.0
        var result: [Tone] = []
        for tone in tones {
            if at >= Double(range.lowerBound) * meter - 0.001, at < Double(range.upperBound) * meter - 0.001 { result.append(tone) }
            at += tone.beats
        }
        return result
    }
    private static let minuetAcords = minuetPart(bar3)
    private static let minuetVals = minuetPart(waltz)
    private static let minuetDreta = minuetAcords.map(\.withoutBass)
    private static let minuetTot = minuetAcords + minuetVals

    static let minuet = Lesson(
        id: "11-minuet", number: 63,
        title: "Minuet en sol",
        summary: "Bach: una dansa de tres per quatre",
        minutes: 18,
        steps: [
            .look(text: "Un minuet és una dansa de tres cops. Aquest és dels més tocats del món: és a l'àlbum que Bach va fer per a la seva dona, Anna Magdalena. Està en sol: cada fa és fa sostingut. La dreta ja no es queda quieta: puja i baixa, i la mà s'ha de moure. Al teclat ja no hi ha números de dit. Toca-la de costat.",
                  picture: .symbol("music.note.list")),
            bothListen("Escolta'l sencer: la primera vegada, l'esquerra aguanta els acords; la segona, fa de vals.", minuetTot, fingers: noFingers, meter: 3),
            handRhythm("La primera frase de la dreta. Les corxeres, dues a cada cop.", measures(minuetDreta, 0..<4), rounds: 1, fingers: noFingers, meter: 3),
            handRhythm("La segona frase. Al final, el fa sostingut i un la de tres cops.", measures(minuetDreta, 4..<8), rounds: 1, fingers: noFingers, meter: 3),
            handRhythm("Tota la melodia, amb la dreta: setze compassos.", minuetDreta, rounds: 1, fingers: noFingers, meter: 3),
            bothListen("Els quatre primers compassos, amb l'acord aguantat a l'esquerra.", measures(minuetAcords, 0..<4), fingers: noFingers, meter: 3),
            bothRhythm("Toca'ls.", measures(minuetAcords, 0..<4), fingers: noFingers, meter: 3),
            bothListen("Els quatre següents: la menor, sol i re.", measures(minuetAcords, 4..<8), fingers: noFingers, meter: 3),
            bothRhythm("Toca'ls.", measures(minuetAcords, 4..<8), fingers: noFingers, meter: 3),
            bothRhythm("La primera vegada sencera, amb els acords aguantats.", minuetAcords, rounds: 1, fingers: noFingers, meter: 3),
            .look(text: "La segona vegada, l'esquerra fa de vals: la nota de baix al primer cop, i les altres dues notes de l'acord al segon i al tercer. «Um-pa-pa». Als compassos on la dreta fa una nota de tres cops, l'esquerra aguanta l'acord.",
                  picture: .staff(Score(tones: [note(47), chord([lD, lG]), chord([lD, lG])], bars: true, bass: true, meter: 3))),
            bothListen("Els quatre primers compassos, en vals.", measures(minuetVals, 0..<4), fingers: noFingers, meter: 3),
            bothRhythm("Toca'ls. Les dues mans toquen a cada cop.", measures(minuetVals, 0..<4), fingers: noFingers, meter: 3),
            bothRhythm("La segona vegada sencera, en vals.", minuetVals, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("Tot el minuet: trenta-dos compassos. Si s'encalla, no passa res: ja el saps a trossos.", minuetTot, rounds: 1, fingers: noFingers, meter: 3),
        ],
        isPiece: true
    )

    // 64 · Per a Elisa (Beethoven), el tema
    private static let Ds5 = 75, Gs4 = 68, Gs3 = 56, A2 = 45, E3 = 52, A3 = 57, B3 = 59
    /// Mig cop. A «Per a Elisa» tot va de mig en mig cop (l'original, en semicorxeres de tres per vuit).
    private static func half(_ midi: Int) -> Tone { Tone(midi: midi, beats: 0.5) }
    private static func withLow(_ bass: Int, _ midi: Int) -> Tone { Tone(midi: midi, beats: 0.5, also: bass) }
    private static let elisaGir = [E5, Ds5, E5, B4, D5, C5].map(half)
    private static let elisaLa = [withLow(A2, A4), half(E3), half(A3), half(C), half(E), half(A4)]
    private static let elisaSi = [withLow(E3, B4), half(Gs3), half(B3), half(E), half(Gs4), half(B4)]
    private static let elisaDo = [withLow(A2, C5), half(E3), half(A3), half(E), half(E5), half(Ds5)]
    private static let elisaSi2 = [withLow(E3, B4), half(Gs3), half(B3), half(E), half(C5), half(B4)]
    private static let elisaTorna = [withLow(A2, A4), half(E3), half(A3), .rest(0.5), half(E5), half(Ds5)]
    private static let elisaFi = [withLow(A2, A4), half(E3), half(A3), .rest(1.5)]
    private static let elisaInici: [Tone] = [.rest(2), half(E5), half(Ds5)]
    private static let elisaFrase = elisaGir + elisaLa + elisaSi + elisaDo + elisaGir + elisaLa + elisaSi2
    private static let elisaPrimera = elisaInici + elisaFrase + elisaTorna
    private static let elisaTema = elisaPrimera + elisaFrase + elisaTorna
    private static let elisaTot = elisaTema + elisaFrase + elisaTorna + elisaFrase + elisaFi

    static let elisa = Lesson(
        id: "11-elisa", number: 64,
        title: "Per a Elisa",
        summary: "Beethoven: les dues mans s'alternen",
        minutes: 18,
        steps: [
            .look(text: "Potser la melodia de piano més coneguda del món, de Beethoven. Comença balancejant-se entre el mi i el re sostingut, la tecla negra just a sota. Després les dues mans s'alternen: l'esquerra fa tres notes cap amunt i la dreta en continua tres més. Aquí s'escriu més lenta que l'original, perquè cada nota duri mig cop. Toca-la de costat.",
                  picture: .symbol("music.quarternote.3")),
            bothListen("Escolta-la: el tema quatre vegades, com sona a la peça.", elisaTot, fingers: noFingers, meter: 3),
            handRhythm("El balanceig, amb la dreta: mi, re sostingut, mi, re sostingut, mi, si, re i do.", elisaInici + elisaGir + [Tone(midi: A4, beats: 3)], fingers: noFingers, meter: 3),
            bothRhythm("L'esquerra sola, cap amunt: la, mi, la. I després si, sol sostingut, si.", [half(A2), half(E3), half(A3), .rest(1.5), half(E3), half(Gs3), half(B3), .rest(1.5)], fingers: noFingers, meter: 3),
            bothListen("Les dues mans s'alternen: l'esquerra puja tres notes i la dreta en fa tres més. Com si fos una sola mà.", elisaLa + elisaSi + elisaDo, fingers: noFingers, meter: 3),
            bothRhythm("Toca-ho. Cada nota, mig cop: sense parar entre una mà i l'altra.", elisaLa + elisaSi + elisaDo, fingers: noFingers, meter: 3),
            bothListen("La primera frase sencera, amb el balanceig al començament.", elisaPrimera, fingers: noFingers, meter: 3),
            bothRhythm("Toca-la.", elisaPrimera, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("El tema dues vegades, com a la partitura de Beethoven.", elisaTema, rounds: 1, fingers: noFingers, meter: 3),
            bothRhythm("Tot sencer: el tema quatre vegades, i acaba al la. Si s'encalla, no passa res: ja el saps a trossos.", elisaTot, rounds: 1, fingers: noFingers, meter: 3),
        ],
        isPiece: true
    )

    // 65 · Ciutat de nit (peça pròpia)
    /// L'acord de l'esquerra comença sol, mig cop abans que la dreta, i sona tot el compàs.
    private static func leftAhead(_ keys: [Int]) -> Tone { Tone(midi: keys[0], beats: 0.5, hold: 4, chord: Array(keys.dropFirst())) }
    /// Síncopa: llarga, curta, llarga, curta, llarga (1, ½, 1, ½, 1). La tercera i la quarta cauen entre cops.
    private static func sync(_ a: Int, _ b: Int, _ c: Int, _ d: Int, _ e: Int) -> [Tone] {
        [note(a), note(b, 0.5), note(c), note(d, 0.5), note(e)]
    }
    private static let ciutatA = withChord(leftC, sync(E, E, D, C, D)) + withChord(leftG, sync(D, D, E, F, D))
        + withChord(leftAm, sync(C, E, E, D, C)) + withChord(leftF, [note(F, 1.5), note(E, 0.5), note(C, 2)])
    private static let ciutatA2 = withChord(leftC, sync(E, E, D, C, D)) + withChord(leftG, sync(D, D, E, F, D))
        + withChord(leftAm, sync(C, E, E, D, C)) + withChord(leftF, sync(F, F, E, D, C))
    private static let ciutatB = [leftAhead(leftAm)] + [note(E), note(E, 0.5), note(E), note(D)]
        + [leftAhead(leftF)] + [note(F), note(F, 0.5), note(E), note(D)]
        + withChord(leftC, [note(E), note(G, 1.5), note(E, 0.5), note(C)])
        + withChord(leftG, [note(D, 2), note(E), note(D)])
    private static let ciutatB2 = [leftAhead(leftAm)] + [note(E), note(E, 0.5), note(E), note(D)]
        + [leftAhead(leftF)] + [note(F), note(F, 0.5), note(E), note(D)]
        + withChord(leftG, sync(D, D, E, F, D))
        + withChord(leftC, [note(C, 4)])
    private static let ciutatEstrofa = ciutatA + ciutatA2
    private static let ciutatTornada = ciutatB + ciutatB2
    private static let ciutatMeitat = ciutatEstrofa + ciutatTornada
    private static let ciutatTota = ciutatMeitat + ciutatMeitat

    static let ciutatDeNit = Lesson(
        id: "11-ciutat", number: 65,
        title: "Ciutat de nit",
        summary: "Pop amb síncopes: notes que cauen entre cops",
        minutes: 16,
        steps: [
            .look(text: "L'última, feta per a Clau, sona com una cançó de ràdio de nit. Té síncopes: notes que no cauen sobre el cop, sinó entremig. Llarga, curta, llarga, curta, llarga: «taa-ta-taa-ta-taa». A la tornada, l'esquerra comença sola i la dreta entra mig cop després. Trenta-dos compassos.",
                  picture: .symbol("moon.haze.fill")),
            bothListen("Escolta-la sencera.", ciutatTota),
            handRhythm("La síncopa sola, amb la dreta: un compàs de do i un de re.", sync(E, E, D, C, D) + sync(D, D, E, F, D)),
            handRhythm("La melodia de l'estrofa, amb la dreta.", ciutatEstrofa.map(\.withoutBass), rounds: 1),
            handRhythm("La de la tornada. Comença mig cop tard: espera'l.", ciutatTornada.map(\.rightPart), rounds: 1),
            bothListen("La primera meitat de l'estrofa, amb les dues mans.", ciutatA),
            bothRhythm("Toca-la. L'acord, sobre el cop; la dreta, de vegades entremig.", ciutatA),
            bothListen("La segona meitat de l'estrofa.", ciutatA2),
            bothRhythm("Toca-la.", ciutatA2),
            bothListen("La tornada: l'esquerra toca l'acord sola i la dreta entra mig cop després.", ciutatB),
            bothRhythm("Toca-la.", ciutatB),
            bothListen("La segona meitat de la tornada: acaba al do.", ciutatB2),
            bothRhythm("Toca-la.", ciutatB2),
            bothRhythm("L'estrofa sencera.", ciutatEstrofa, rounds: 1),
            bothRhythm("La tornada sencera.", ciutatTornada, rounds: 1),
            bothRhythm("Tota sencera: estrofa i tornada, dues vegades. Si s'encalla, no passa res: ja la saps a trossos.", ciutatTota, rounds: 1),
        ],
        isPiece: true
    )
}

private extension Tone {
    /// La mateixa nota sense l'altra mà: per tocar la melodia sola.
    var withoutBass: Tone {
        var tone = self
        tone.also = nil
        tone.alsoHold = nil
        tone.chord = []
        return tone
    }

    /// Només el que fa la dreta: on l'esquerra toca sola (un acord mentre la dreta calla), un silenci.
    var rightPart: Tone {
        guard !rest, midi < 60 else { return withoutBass }
        return Tone.rest(beats)
    }
}

private extension Keyboard {
    /// Només la mitja part de la dreta.
    var rightHandOnly: Keyboard {
        var keyboard = self
        keyboard.low = 60
        return keyboard
    }
}
