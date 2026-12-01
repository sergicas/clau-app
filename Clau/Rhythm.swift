import Foundation

/// Mira si un ritme s'ha tocat a temps. Càlcul pur (només Foundation), perquè es pugui
/// provar al Mac: `proves/prova.sh`. Els temps són segons des del primer cop del ritme.
struct RhythmJudge {
    enum Mark: Equatable { case pending, hit, wrong, missed }

    private struct Note {
        let time: Double
        let beats: Double
        /// El que dura escrita: una nota de sota (`hold`) dura més que el que falta per a la següent.
        let written: Double
        let midi: Int
        let pitchClass: Int
        /// Posició dins la llista de `tones`, comptant-hi els silencis.
        let toneIndex: Int
    }

    /// Fins a quants segons abans o després del moment just encara compta.
    let tolerance: Double
    /// Si cal la tecla exacta (també l'octava) o n'hi ha prou amb el nom de la nota. El micròfon de vegades salta d'octava;
    /// la pantalla i el cable saben quina tecla és.
    let exact: Bool
    /// Cops de l'entrada, abans de la primera nota: un compàs (quatre, o tres en tres per quatre). Només per als missatges.
    var countIn = 4
    /// Les tecles negres que en aquest ritme s'escriuen amb bemoll: els missatges les anomenen així (mi♭ i no re♯).
    let flats: Set<Int>
    /// Quant dura tot el ritme, amb l'última nota sencera.
    let length: Double

    private let notes: [Note]
    private let beat: Double
    private let toneCount: Int
    private let hasChords: Bool
    /// On són els silencis, en segons des del primer cop.
    private let rests: [Range<Double>]
    private var marks: [Mark]

    private var extras = 0
    private var early = 0
    private var late = 0
    private var strays = 0
    /// Tocs de més que han caigut dins d'un silenci.
    private var restStrays = 0
    private var firstWrong: (heard: Int, wanted: Int)?
    /// De quina nota parlen `firstWrong` i `firstOctave`.
    private var firstWrongNote: Int?
    private var firstOctaveNote: Int?
    /// Tot el que s'ha tocat, per poder explicar què ha passat.
    private var presses: [(midi: Int, time: Double, result: String)] = []
    /// La primera nota llarga que no s'ha esperat prou: quina és i quants cops dura.
    private var cutShort: (note: Int, beats: Double, number: Int)?
    /// Notes que s'han tocat amb la tecla bona però a deshora.
    private var offTime: Set<Int> = []
    /// D'aquestes, les que s'han tocat abans d'hora: encara es poden tocar bé al seu moment.
    private var earlyClaims: Set<Int> = []
    /// Tecles equivocades seguides que són la de la nota de després (o la d'abans): qui s'ha perdut a la partitura.
    private var aheadRun = 0
    private var behindRun = 0
    private var lostAhead = false
    private var lostBehind = false
    /// On ha començat la tira que ha fet dir que anava per davant: si abans ja havia escurçat una nota llarga, és això el que cal dir.
    private var lostAheadFrom: Int?
    private var lostBehindFrom: Int?
    /// Quantes tecles equivocades s'expliquen per cada causa. Qui té la mà desplaçada una tecla toca, en una melodia que puja
    /// per graus, la tecla de la nota següent sense haver-se perdut: només es diu «per davant» si ho explica més que la mà.
    private var aheadKeys = 0
    private var behindKeys = 0
    private var upKeys = 0
    private var downKeys = 0
    /// La primera tecla desplaçada de cada cantó, per poder-la dir: (la que s'ha tocat, la que tocava).
    private var firstUp: (heard: Int, wanted: Int)?
    private var firstDown: (heard: Int, wanted: Int)?
    /// La primera nota bona però d'una altra octava: (la tecla que s'ha tocat, la que tocava).
    private var firstOctave: (heard: Int, wanted: Int)?
    /// Quina nota ha encertat cada tecla que encara està apretada, per saber quant s'aguanta.
    private var down: [Int: Int] = [:]
    /// Notes llargues que s'han deixat anar abans d'hora (només se sap amb la pantalla o amb el cable).
    private var letGo: Set<Int> = []

    /// `slack` afegeix marge, per quan les notes arriben pel micròfon. `exact` demana la tecla exacta, amb l'octava.
    init(tones: [Tone], beat: Double, slack: Double = 0, exact: Bool = false) {
        flats = Set(tones.filter { $0.flat && !$0.rest }.map { Music.pitchClass($0.midi) } + tones.filter { $0.flat }.flatMap { $0.others.map { Music.pitchClass($0.midi) } })
        var time = 0.0
        var notes: [Note] = []
        var rests: [Range<Double>] = []
        for (index, tone) in tones.enumerated() {
            if tone.rest { rests.append(time..<(time + tone.beats * beat)) }
            if !tone.rest {
                notes.append(Note(time: time, beats: tone.beats, written: tone.written, midi: tone.midi, pitchClass: Music.pitchClass(tone.midi), toneIndex: index))
                // Les que comencen alhora (l'altra mà o un acord): una nota més cada una, al mateix moment.
                for other in tone.others {
                    notes.append(Note(time: time, beats: tone.beats, written: other.written, midi: other.midi, pitchClass: Music.pitchClass(other.midi), toneIndex: index))
                }
            }
            time += tone.beats * beat
        }
        var gap = beat
        // Les notes que comencen alhora no compten: entre elles no hi ha cap espai per confondre.
        for (current, next) in zip(notes, notes.dropFirst()) where next.time - current.time > 0.001 { gap = min(gap, next.time - current.time) }

        self.notes = notes
        self.beat = beat
        length = time
        toneCount = tones.count
        hasChords = tones.contains { !$0.rest && !$0.chord.isEmpty }
        self.rests = rests
        self.exact = exact
        // Ample per a qui comença, però mai tant que dues notes seguides es confonguin.
        tolerance = max(0.12, min(0.30 * beat, 0.45 * gap)) + slack
        marks = Array(repeating: .pending, count: notes.count)
    }

    /// S'ha tocat una nota. Retorna si ha comptat per a alguna de les que s'esperaven.
    @discardableResult
    mutating func heard(midi: Int, at time: Double) -> Mark? {
        close(upTo: time)
        let pitchClass = Music.pitchClass(midi)
        // Amb què es compara cada nota: la tecla exacta o només el nom.
        let key = exact ? midi : pitchClass

        // Una nota que s'havia tocat massa aviat i ara es toca al seu moment: compta bé, i el toc d'abans queda com a toc de més.
        if let index = earlyClaims.first(where: { abs(time - notes[$0].time) <= tolerance && self.key(of: $0) == key }) {
            earlyClaims.remove(index)
            offTime.remove(index)
            marks[index] = .hit
            down[midi] = index
            early -= 1
            extras += 1
            presses.append((midi, time, "nota \(index + 1)"))
            return .hit
        }

        // Una tecla equivocada ha ocupat el lloc d'una nota que comença alhora amb altres, i ara arriba la bona: l'error passa
        // a una germana que encara espera. Si no, una sola tecla dolenta faria fallar totes les que venen després.
        if let index = notes.indices.first(where: { marks[$0] == .wrong && self.key(of: $0) == key && abs(time - notes[$0].time) <= tolerance }),
           !notes.indices.contains(where: { marks[$0] == .pending && self.key(of: $0) == key && abs(time - notes[$0].time) <= tolerance }),
           let sibling = notes.indices.last(where: { marks[$0] == .pending && abs(notes[$0].time - notes[index].time) < 0.001 }) {
            marks[index] = .hit
            marks[sibling] = .wrong
            if firstWrongNote == index, let first = firstWrong {
                firstWrongNote = sibling
                firstWrong = (first.heard, notes[sibling].pitchClass)
            }
            if firstOctaveNote == index, let first = firstOctave {
                firstOctaveNote = nil
                firstOctave = nil
                if firstWrong == nil { firstWrongNote = sibling; firstWrong = (first.heard, notes[sibling].pitchClass) }
            }
            down[midi] = index
            presses.append((midi, time, "nota \(index + 1)"))
            return .hit
        }

        // La nota esperada més propera que encara no s'ha tocat.
        var nearest: Int?
        var distance = Double.infinity
        for index in notes.indices where isOpen(index) {
            let gap = abs(time - notes[index].time)
            // De dues notes que comencen alhora, la que és d'aquesta tecla.
            let twin = nearest.map { abs(gap - distance) < 0.0001 && self.key(of: index) == key && self.key(of: $0) != key } ?? false
            if gap < distance - 0.0001 || twin {
                nearest = index
                distance = gap
            }
        }

        guard let index = nearest else {
            extras += 1
            stray(at: time)
            presses.append((midi, time, "de més"))
            return nil
        }

        if marks[index] == .pending, distance <= tolerance {
            if key == self.key(of: index) {
                marks[index] = .hit
                down[midi] = index
                aheadRun = 0
                behindRun = 0
                presses.append((midi, time, "nota \(index + 1)"))
                return .hit
            }
            // És la tecla d'una nota d'abans que encara no ha sonat: va endarrerit, no s'ha equivocat de tecla.
            // La de la nota següent no compta així: quan cau just al cop, el més normal és haver relliscat a la tecla del costat.
            if let neighbour = neighbour(of: index, key: key, at: time, behindOnly: true) {
                playedOffTime(neighbour, midi: midi, at: time)
                return nil
            }
            marks[index] = .wrong
            // El nom és bo però l'octava no: és una altra tecla, i cal dir-ho així.
            if pitchClass == notes[index].pitchClass {
                if firstOctave == nil { firstOctave = (midi, notes[index].midi); firstOctaveNote = index }
            } else if firstWrong == nil {
                firstWrongNote = index
                firstWrong = (midi, notes[index].pitchClass)
            }
            // Tres o més seguides amb la tecla de la nota següent (o de l'anterior): no és una relliscada, és que s'ha perdut.
            let next = index + 1 < notes.count && self.key(of: index + 1) == key
            let previous = index > 0 && self.key(of: index - 1) == key
            aheadRun = next ? aheadRun + 1 : 0
            behindRun = previous ? behindRun + 1 : 0
            if next { aheadKeys += 1 }
            if previous { behindKeys += 1 }
            if pitchClass == Self.whiteKey(from: notes[index].pitchClass, step: 1) {
                upKeys += 1
                if firstUp == nil { firstUp = (pitchClass, notes[index].pitchClass) }
            }
            if pitchClass == Self.whiteKey(from: notes[index].pitchClass, step: -1) {
                downKeys += 1
                if firstDown == nil { firstDown = (pitchClass, notes[index].pitchClass) }
            }
            if aheadRun >= 3, !lostAhead { lostAhead = true; lostAheadFrom = index - 2 }
            if behindRun >= 3, !lostBehind { lostBehind = true; lostBehindFrom = index - 2 }
            presses.append((midi, time, "nota \(index + 1), tecla equivocada"))
            return .wrong
        }

        // Fora del marge. Si és la tecla d'aquesta nota (o de la del costat) i no queda lluny, és aquella nota tocada a deshora:
        // compta com un sol error, no com una nota perduda més un toc de més.
        if distance < beat, key == self.key(of: index) {
            playedOffTime(index, midi: midi, at: time)
            return nil
        }
        if let neighbour = neighbour(of: index, key: key, at: time) {
            playedOffTime(neighbour, midi: midi, at: time)
            return nil
        }

        presses.append((midi, time, "fora de temps, a prop de la nota \(index + 1)"))
        // Si la nota d'abans era llarga i s'ha tocat la següent abans d'hora, és que no s'ha esperat.
        if cutShort == nil, time < notes[index].time, let before = previous(of: index), notes[before].beats >= 2,
           marks[before] == .hit || offTime.contains(before) {
            cutShort = (index, notes[before].beats, ordinal(of: before))
        }
        extras += 1
        if distance < 0.5 * beat {
            if time < notes[index].time { early += 1 } else { late += 1 }
        } else {
            stray(at: time)
        }
        return nil
    }

    /// La tecla que s'ha d'encertar per a aquesta nota: exacta, o només el nom.
    private func key(of index: Int) -> Int {
        exact ? notes[index].midi : notes[index].pitchClass
    }

    /// S'ha deixat anar una tecla. Una nota de dos cops o més s'ha d'aguantar gairebé fins al final:
    /// es dona mig cop de marge, per poder aixecar el dit just abans de la nota següent.
    mutating func released(midi: Int, at time: Double) {
        guard let index = down.removeValue(forKey: midi), marks[index] == .hit else { return }
        let note = notes[index]
        guard note.written >= 2, time < note.time + (note.written - 0.5) * beat else { return }
        letGo.insert(index)
        presses.append((midi, time, "nota \(index + 1) deixada anar a \(String(format: "%.1f", (time - note.time) / beat)) de \(Int(note.written)) cops"))
    }

    /// Un toc lluny de tota nota. Només es diu que és «durant un silenci» si cau de debò dins d'un silenci.
    private mutating func stray(at time: Double) {
        strays += 1
        if rests.contains(where: { $0.contains(time) }) { restStrays += 1 }
    }

    /// La nota llarga escurçada explica que després vagi desplaçat només si no ha tornat a tocar bé cap nota entremig:
    /// si s'ha refet i s'ha perdut més tard, el que cal dir és que s'ha perdut.
    private func shortened(_ cut: Int, before lost: Int) -> Bool {
        cut <= lost && !(cut..<max(cut, lost)).contains { marks[$0] == .hit }
    }

    /// La tecla blanca del costat (amunt o avall) d'una nota blanca; nil si la nota és negra.
    private static func whiteKey(from pitchClass: Int, step: Int) -> Int? {
        let white = [0, 2, 4, 5, 7, 9, 11]
        guard let position = white.firstIndex(of: pitchClass) else { return nil }
        return white[(position + step + white.count) % white.count]
    }

    /// Una nota que encara es pot tocar: no ha sonat, o s'ha donat per perduda però ningú l'ha tocat a deshora.
    private func isOpen(_ index: Int) -> Bool {
        marks[index] == .pending || (marks[index] == .missed && !offTime.contains(index))
    }

    /// Una nota de prop (fins a dues abans o després), si és d'aquesta tecla i encara es pot tocar: qui va avançat o endarrerit
    /// dins de la melodia. Com a molt, a la distància que hi ha entre les dues notes, i mai més de dos cops (més el marge):
    /// una nota tocada quatre cops tard no és aquella nota. Primer les més properes.
    private func neighbour(of index: Int, key: Int, at time: Double, behindOnly: Bool = false) -> Int? {
        (behindOnly ? [index - 1, index - 2] : [index - 1, index + 1, index - 2, index + 2]).first { other in
            notes.indices.contains(other) && isOpen(other) && self.key(of: other) == key
                && abs(time - notes[other].time) <= min(abs(notes[other].time - notes[index].time), 2 * beat) + tolerance
        }
    }

    /// La tecla bona, però a deshora: la nota queda fallada i es recorda si anava avançat o endarrerit.
    private mutating func playedOffTime(_ index: Int, midi: Int, at time: Double) {
        marks[index] = .missed
        offTime.insert(index)
        let ahead = time < notes[index].time
        if ahead { early += 1; earlyClaims.insert(index) } else { late += 1 }
        presses.append((midi, time, "nota \(index + 1), \(ahead ? "abans" : "després") d'hora"))
        // Si la nota d'abans era llarga i aquesta ha arribat abans d'hora, és que no s'ha esperat.
        if cutShort == nil, ahead, let before = previous(of: index), notes[before].beats >= 2,
           marks[before] == .hit || offTime.contains(before) {
            cutShort = (index, notes[before].beats, ordinal(of: before))
        }
    }

    /// La nota d'abans: l'última que comença abans que aquesta (les que comencen alhora no ho són).
    private func previous(of index: Int) -> Int? {
        notes.indices.last { $0 < index && notes[$0].time < notes[index].time - 0.001 }
    }

    /// Quina nota és, comptant com la compta qui llegeix: dues que comencen alhora són una de sola.
    private func ordinal(of index: Int) -> Int {
        Set(notes.filter { $0.time <= notes[index].time + 0.001 }.map(\.toneIndex)).count
    }

    /// Dona per perdudes les notes que ja haurien d'haver sonat.
    mutating func close(upTo time: Double) {
        for index in notes.indices where marks[index] == .pending && notes[index].time + tolerance < time {
            marks[index] = .missed
        }
    }

    /// Una marca per cada element de `tones`; els silencis queden sempre pendents.
    var toneMarks: [Mark] {
        var result = Array(repeating: Mark.pending, count: toneCount)
        var seen: Set<Int> = []
        for (index, note) in notes.enumerated() {
            // Dues notes alhora fan una sola marca: només és bona si ho són totes dues.
            let mark = letGo.contains(index) ? .wrong : marks[index]
            if seen.insert(note.toneIndex).inserted {
                result[note.toneIndex] = mark
            } else if mark != .hit, result[note.toneIndex] == .hit || mark == .wrong || (mark == .missed && result[note.toneIndex] == .pending) {
                result[note.toneIndex] = mark
            }
        }
        return result
    }

    /// Posició, dins de `tones`, de la propera nota que cal tocar.
    var nextToneIndex: Int? {
        marks.firstIndex(of: .pending).map { notes[$0].toneIndex }
    }

    private var missed: Int { marks.filter { $0 == .missed }.count }
    private var wrong: Int { marks.filter { $0 == .wrong }.count }

    /// Aixecar un acord és un sol gest: amb acords, els dits que es deixen anar a la mateixa posició són un error.
    private var lifted: Int { hasChords ? Set(letGo.map { notes[$0].toneIndex }).count : letGo.count }

    var errors: Int { missed + wrong + extras + lifted }

    /// En un ritme curt han de sortir totes; en un de llarg es perdona una nota de cada vuit.
    /// Amb acords de tres notes es compten acords, no notes: si no, n'hi hauria prou d'encertar-ne dues de cada tres.
    var passed: Bool { errors <= (hasChords ? Set(notes.map(\.toneIndex)).count : notes.count) / 8 }

    /// Si s'han tocat totes les notes amb el ritme bo però totes desplaçades igual, quant (en cops).
    private var wholeShift: Double? {
        guard presses.count == notes.count, notes.count > 1 else { return nil }
        let shifts = zip(presses, notes).map { $0.time - $1.time }
        let mean = shifts.reduce(0, +) / Double(shifts.count)
        guard abs(mean) > 0.5 * beat, shifts.allSatisfy({ abs($0 - mean) <= tolerance }) else { return nil }
        return mean / beat
    }

    /// Si s'han tocat les notes seguides, però a un tempo propi diferent del pols: quant més llarg és cada cop (1,1 = un 10 % més lent).
    /// Ha de passar a gairebé tots els intervals: escurçar una sola blanca no és portar un altre tempo.
    var ownTempo: Double? {
        let count = min(presses.count, notes.count)
        guard count >= 5, abs(presses.count - notes.count) <= 1 else { return nil }
        var ratios: [Double] = []
        for i in 1..<count {
            let wanted = notes[i].time - notes[i - 1].time
            let played = presses[i].time - presses[i - 1].time
            if wanted > 0 { ratios.append(played / wanted) }
        }
        guard ratios.count >= 4 else { return nil }
        let median = ratios.sorted()[ratios.count / 2]
        guard abs(median - 1) > 0.08 else { return nil }
        let sameSide = ratios.filter { median > 1 ? $0 > 1.04 : $0 < 0.96 }.count
        guard Double(sameSide) >= 0.7 * Double(ratios.count) else { return nil }
        return median
    }

    /// El nom d'una nota, amb bemoll si aquest ritme l'escriu així.
    private func named(_ pitchClass: Int) -> String { (flats.contains(pitchClass) ? Music.flatNames : Music.names)[pitchClass] }

    private var countInWord: String { countIn == 3 ? "tres" : "quatre" }

    /// Per al registre: què s'esperava i què s'ha tocat, amb els temps en segons.
    var report: String {
        let wanted = notes.enumerated().map { "\($0 + 1):\(named($1.pitchClass))@\(String(format: "%.2f", $1.time))" }.joined(separator: " ")
        let played = presses.map { "\(named(Music.pitchClass($0.midi)))@\(String(format: "%.2f", $0.time)) (\($0.result))" }.joined(separator: "; ")
        return "cop=\(String(format: "%.3f", beat)) marge=\(String(format: "%.3f", tolerance))\n  esperat: \(wanted)\n  tocat: \(played.isEmpty ? "res" : played)\n  \(passed ? "BÉ" : "MAL: " + verdict)"
    }

    /// Què ha fallat, dit en una frase.
    var verdict: String {
        if missed == notes.count, extras == 0, wrong == 0, offTime.isEmpty {
            return "No he sentit cap nota. Entra just després dels \(countInWord) cops."
        }
        if let shift = wholeShift {
            return shift < 0
                ? "El ritme és bo, però has entrat abans d'hora. Espera que acabin els \(countInWord) cops."
                : "El ritme és bo, però has entrat tard. La primera nota va just després dels \(countInWord) cops."
        }
        if let ratio = ownTempo {
            return ratio < 1
                ? "Vas més de pressa que el pols. Segueix el pols: cada nota just quan toca el cop."
                : "Vas més a poc a poc que el pols. Segueix el pols: cada nota just quan toca el cop."
        }
        // La mà desplaçada fa equivocar gairebé totes les notes, i sempre per la tecla del costat cap al mateix cantó.
        let handKeys = max(upKeys, downKeys)
        // Amb una sola nota repetida, «has tocat re on anava do» diu més: quina és la tecla bona.
        let melody = Set(notes.map(\.pitchClass)).count >= 3
        if melody, handKeys >= 3, 2 * handKeys > notes.count, handKeys > aheadKeys, handKeys > behindKeys,
           let first = upKeys > downKeys ? firstUp : firstDown {
            return "Toques les notes una tecla més \(upKeys > downKeys ? "amunt" : "avall"): on anava \(named(first.wanted)), has tocat \(named(first.heard))."
        }
        // Si abans de perdre's ja havia escurçat una nota llarga, el que cal corregir és la nota llarga.
        let cutFirst = cutShort.map { cut in lostAheadFrom.map { shortened(cut.note, before: $0) } ?? false } ?? false
        if lostAhead, !cutFirst {
            return "Vas una nota per davant de la partitura. Toca la nota que s'encén, just amb el cop."
        }
        let cutBeforeBehind = cutShort.map { cut in lostBehindFrom.map { shortened(cut.note, before: $0) } ?? false } ?? false
        if lostBehind, !cutBeforeBehind {
            return "Vas una nota endarrerit. Toca la nota que s'encén, just amb el cop."
        }
        if let cutShort {
            let beats = Int(cutShort.beats)
            return "La nota \(cutShort.number) dura \(beats) cops. Aguanta-la fins que hagin passat tots \(beats) i llavors toca la següent."
        }
        if let first = letGo.min() {
            let beats = Int(notes[first].written)
            return "La nota \(ordinal(of: first)) dura \(beats) cops. Mantén la tecla apretada fins que hagin passat tots \(beats)."
        }
        if let firstOctave {
            let name = named(Music.pitchClass(firstOctave.wanted))
            return "Aquí anava un \(name) més \(firstOctave.wanted < firstOctave.heard ? "avall" : "amunt"). Mira quina tecla s'encén."
        }
        if let firstWrong {
            return "Has tocat \(named(Music.pitchClass(firstWrong.heard))) on anava \(named(firstWrong.wanted))."
        }
        if early > 0, early >= late { return "Vas avançat. Espera el cop abans de tocar." }
        if late > 0 { return "Vas tard. Toca just quan sona el cop." }
        if restStrays > 0 { return "Has tocat durant un silenci. Allà no es toca." }
        if missed > 0 { return "T'has deixat alguna nota." }
        return "Hi ha hagut notes de més."
    }
}
