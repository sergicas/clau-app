import SwiftUI

/// Un pentagrama (o dos, per a les dues mans) amb clau i notes, dibuixat a mà perquè es vegi igual a tot arreu.
struct StaffView: View {
    let score: Score
    /// Nota que toca ara (posició dins de `score.tones`).
    var current: Int?
    /// Les notes d'abans d'aquesta posició ja s'han tocat bé.
    var done = 0
    /// Com ha anat cada nota en un ritme.
    var marks: [RhythmJudge.Mark] = []
    /// Quants cops del ritme han passat. Amb `score.counts`, encén els punts de sota les notes.
    var beat: Double?
    /// Distància entre dues ratlles.
    var spacing: CGFloat = 9.5
    /// Telèfon apaïsat: el rengle és més ample, i els rengles curts de `score.rowBeats` hi queden massa buits.
    var wide = false

    /// Cops (o notes, si no hi ha compassos) que caben en un rengle. Amb dues mans, més, perquè cada rengle ocupa el doble d'alçada.
    private var capacity: Double {
        if let beats = score.rowBeats, !wide { return Double(beats) }
        let single: Double = score.meter == 3 ? 6 : 8
        // Amb dues mans, un tros curt (que cap en un rengle d'una mà) no s'estreny en un racó: fa servir el rengle d'una mà.
        // Un sol compàs ocupa tot l'ample: si no, hi queda mig pentagrama buit darrere la ratlla final.
        let whole = score.tones.reduce(0, { $0 + $1.beats })
        if score.grand, score.bars, whole <= single + 0.001 { return max(meter, (whole / meter).rounded(.up) * meter) }
        return score.grand ? 2 * single : single
    }
    /// Cops a cada compàs.
    private var meter: Double { Double(score.meter) }

    private struct Placed {
        let index: Int
        let tone: Tone
        /// On comença dins del rengle, en cops o en notes.
        let start: Double
        let size: Double
    }

    /// Una corxera d'un grup unit amb barra: la nota del rengle i, si és la de l'altra mà (`also`), quina.
    private struct Beamed {
        let note: Placed
        let tone: Tone
    }

    private struct BeamKey: Hashable {
        let index: Int
        let midi: Int
    }

    private struct System {
        var notes: [Placed] = []
        var total = 0.0
        var isFirst = false
        var isLast = false
    }

    /// Un pentagrama dins d'un rengle: quina clau porta i on és la seva ratlla de sota.
    private struct Staff {
        let bass: Bool
        let bottom: CGFloat
    }

    private var s: CGFloat { spacing }
    private var topPad: CGFloat { 2.0 * s }
    private var bottomPad: CGFloat { (score.names || score.counts ? 3.9 : 2.8) * s }
    /// Espai entre els dos pentagrames de les dues mans.
    private var gap: CGFloat { 4.2 * s }
    /// Ratlla de sota del pentagrama de més avall.
    private var bottomLine: CGFloat { topPad + 4 * s + (score.grand ? gap + 4 * s : 0) }
    private var systemHeight: CGFloat { bottomLine + bottomPad }

    private var staves: [Staff] {
        if score.grand {
            return [Staff(bass: false, bottom: topPad + 4 * s), Staff(bass: true, bottom: bottomLine)]
        }
        return [Staff(bass: score.bass, bottom: bottomLine)]
    }

    /// Amb dues mans, del do del mig cap amunt va la dreta (clau de sol) i cap avall l'esquerra (clau de fa).
    private func staff(for tone: Tone) -> Staff {
        guard score.grand, !tone.rest else { return staves[0] }
        return tone.midi >= 60 ? staves[0] : staves[1]
    }

    /// Les notes que comencen alhora (l'altra mà o la resta d'un acord), com a notes soltes.
    private func others(of tone: Tone) -> [Tone] {
        tone.others.map { Tone(midi: $0.midi, beats: tone.beats, hold: $0.written == tone.beats ? nil : $0.written, flat: tone.flat) }
    }

    /// Cap on va el pal d'una nota: el d'un acord, tot igual, segons la nota més allunyada de la ratlla del mig.
    private func stemDown(_ tone: Tone, in staff: Staff, with all: [Tone]) -> Bool {
        let steps = all.filter { self.staff(for: $0).bass == staff.bass }.map { step(of: $0.midi, flat: $0.flat, bass: staff.bass) }
        guard steps.count > 1, let low = steps.min(), let high = steps.max() else { return step(of: tone.midi, flat: tone.flat, bass: staff.bass) >= 4 }
        return high - 4 >= 4 - low
    }

    /// Amb compassos o amb punts de cop, cada nota ocupa el que dura; si no, totes igual.
    private func size(of tone: Tone) -> Double { score.bars || score.counts ? tone.beats : 1 }

    /// Fins on s'omple un rengle. Sense compassos, els rengles es reparteixen iguals: millor 5 i 4 que 8 i 1.
    private var rowLimit: Double {
        if score.bars { return capacity }
        let whole = score.tones.reduce(0) { $0 + size(of: $1) }
        let rows = max(1, (whole / capacity).rounded(.up))
        return (whole / rows).rounded(.up)
    }

    private var systems: [System] {
        var result: [System] = []
        var system = System(isFirst: true)
        let limit = rowLimit
        for (index, tone) in score.tones.enumerated() {
            let size = size(of: tone)
            if system.total + size > limit + 0.001, !system.notes.isEmpty {
                result.append(system)
                system = System()
            }
            system.notes.append(Placed(index: index, tone: tone, start: system.total, size: size))
            system.total += size
        }
        system.isLast = true
        result.append(system)
        return result
    }

    /// El nom d'un rengle, per poder-hi desplaçar la pantalla.
    static func rowID(_ row: Int) -> String { "rengle-\(row)" }
    var rowCount: Int { systems.count }
    /// En quin rengle cau una nota.
    func row(of index: Int) -> Int { systems.firstIndex { $0.notes.contains { $0.index == index } } ?? 0 }

    var body: some View {
        VStack(spacing: 2) {
            ForEach(Array(systems.enumerated()), id: \.offset) { row, system in
                Canvas { context, size in
                    draw(system, in: &context, width: size.width)
                }
                .frame(height: systemHeight)
                .id(Self.rowID(row))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier("pentagrama")
    }

    private var accessibilityText: String {
        let notes = score.tones.map { $0.rest ? "silenci" : $0.name }
        let name = score.grand ? "Pentagrama de les dues mans" : (score.bass ? "Pentagrama en clau de fa" : "Pentagrama")
        return notes.isEmpty ? name : name + ": " + notes.joined(separator: ", ")
    }

    // MARK: Colors

    private func color(for index: Int) -> Color {
        if index < marks.count {
            switch marks[index] {
            case .hit: return Theme.sage
            case .wrong, .missed: return Theme.terra
            case .pending: break
            }
        }
        if index == current { return Theme.brass }
        if index < done { return Theme.sage }
        return Theme.ink
    }

    // MARK: Dibuix

    /// Graó de la nota comptant des de la ratlla de sota: 0 és la ratlla, 1 l'espai de sobre…
    /// En clau de sol la ratlla de sota és el mi; en clau de fa, el sol greu.
    /// Una tecla negra amb sostingut va al lloc de la blanca de l'esquerra (do♯, al do); amb bemoll, al de la de la dreta (mi♭, al mi).
    private func step(of midi: Int, flat: Bool = false, bass: Bool) -> Int {
        let letters = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
        let octave = midi / 12 - 1
        let letter = letters[Music.pitchClass(midi)] + (flat && Music.isBlack(midi) ? 1 : 0)
        return bass ? (octave - 2) * 7 + letter - 4 : (octave - 4) * 7 + letter - 2
    }

    /// Quines notes porten un signe al davant: ♯ o ♭ la primera vegada que una nota s'altera dins d'un compàs, i ♮
    /// quan torna a ser blanca dins del mateix compàs. Una alteració dura fins a la ratlla de compàs; sense compassos,
    /// cada nota alterada porta el seu signe. La clau és la posició de la nota i el pentagrama; A dins, la tecla de cada nota que porta signe.
    private func accidentals(in system: System) -> [Int: [Int: String]] {
        var result: [Int: [Int: String]] = [:]
        var state: [String: Int] = [:]
        var bar = -1
        func sign(for tone: Tone) -> String? {
            let bass = staff(for: tone).bass
            let key = "\(bass)-\(step(of: tone.midi, flat: tone.flat, bass: bass))"
            let alteration = Music.isBlack(tone.midi) ? (tone.flat ? -1 : 1) : 0
            let before = score.bars ? (state[key] ?? 0) : 0
            state[key] = alteration
            guard alteration != before else { return nil }
            return alteration == 1 ? "♯" : alteration == -1 ? "♭" : "♮"
        }
        for note in system.notes where !note.tone.rest {
            let thisBar = Int(((note.start + 0.001) / meter).rounded(.down))
            if thisBar != bar { state = [:]; bar = thisBar }
            for tone in [note.tone] + others(of: note.tone) { if let sign = sign(for: tone) { result[note.index, default: [:]][tone.midi] = sign } }
        }
        return result
    }

    private func y(ofStep step: Int, in staff: Staff) -> CGFloat { staff.bottom - CGFloat(step) * s / 2 }

    private func draw(_ system: System, in context: inout GraphicsContext, width: CGFloat) {
        let lineColor = Theme.soft
        // Primer, on va cada cosa del començament del rengle; es dibuixa quan ja se sap fins on arriben les ratlles.
        var left: CGFloat = score.numbered ? 2.2 * s : 0.4 * s
        let lineStart = left
        let clefX = left + 0.3 * s
        left += score.clef ? 3.8 * s : 0.8 * s
        let meterX = left + 0.6 * s
        if score.bars, system.isFirst { left += 2.0 * s }

        let right = width - 1.0 * s
        let room = max(right - left, 1)
        let total = score.bars ? capacity : max(rowLimit, 5)

        // Amb compassos, cada nota té un mínim d'espai a més del que li toca pel que dura, i abans de cada ratlla de compàs
        // hi ha un marge: si no, en un rengle ple les notes curtes i les ratlles es toquen. El que falta per omplir el rengle
        // compta com si fossin negres. Sense compassos, el repartiment de sempre.
        // L'espai de més de cada nota va segons el que dura, fins a un cop: una negra en té tant com dues corxeres. Si no,
        // un cop amb una sola nota (la mà que canvia d'acord mentre l'altra aguanta) queda més estret que un de partit.
        let perNote: CGFloat = score.bars ? 0.8 * s : 0
        var weights: [Int: Double] = [:]
        var weightSum = 0.0
        for note in system.notes {
            let weight = score.bars ? 2 * min(max(note.size, 0.5), 1) : 1
            weights[note.index] = weight
            weightSum += weight
        }
        let quarterWeight = score.bars ? 2.0 : 1.0
        let barPad: CGFloat = score.bars ? 0.9 * s : 0
        let quarters = max(0, total - system.total)
        let bars = score.bars ? max(0, Int((total / meter).rounded(.up)) - 1) : 0
        // Una nota amb ♯, ♭ o ♮ necessita lloc per al signe, abans del cap.
        let signs = accidentals(in: system)
        let signPad: CGFloat = 1.3 * s
        let signed = Set(signs.keys)
        let signedCount = system.notes.filter { signed.contains($0.index) }.count
        // Una corxera solta porta banderola a la dreta del pal: necessita lloc darrere, o toca la nota o la ratlla de després.
        // També si la corxera és la de l'altra mà (`also`), mentre la de dalt s'aguanta. Just abans d'una ratlla, més.
        // El punt d'una nota amb punt, just abans d'una ratlla, també en necessita.
        // Dues corxeres seguides de la mateixa mà dins d'un mateix cop van unides amb una barra, i no porten banderola.
        // Es mira cada pentagrama per separat: una corxera de l'esquerra que comença alhora amb una nota de la dreta
        // (`also`) també s'uneix amb les de l'esquerra que la segueixen.
        var beams: [[Beamed]] = []
        if score.bars {
            for bass in Set(staves.map(\.bass)) {
                var pending: [Beamed] = []
                for note in system.notes {
                    var mine: [Tone] = []
                    if !note.tone.rest {
                        for tone in [note.tone] + others(of: note.tone) where staff(for: tone).bass == bass { mine.append(tone) }
                    }
                    // Només una nota en aquest pentagrama (un acord no s'uneix), de mig cop, i fins a la nota següent.
                    var entry: Beamed?
                    if mine.count == 1, abs(mine[0].written - 0.5) < 0.001, abs(note.tone.beats - 0.5) < 0.001 {
                        entry = Beamed(note: note, tone: mine[0])
                    }
                    if let entry, let last = pending.last,
                       (last.note.start + 0.001).rounded(.down) == (note.start + 0.001).rounded(.down),
                       abs(last.note.start + 0.5 - note.start) < 0.001 {
                        pending.append(entry)
                        continue
                    }
                    if pending.count > 1 { beams.append(pending) }
                    pending = entry.map { [$0] } ?? []
                }
                if pending.count > 1 { beams.append(pending) }
            }
        }
        var beamed: Set<BeamKey> = []
        for group in beams { for entry in group { beamed.insert(BeamKey(index: entry.note.index, midi: entry.tone.midi)) } }
        func flagged(_ note: Placed) -> Bool {
            guard !note.tone.rest else { return false }
            if note.tone.written < 1, !beamed.contains(BeamKey(index: note.index, midi: note.tone.midi)) { return true }
            for other in note.tone.others where other.written < 1 {
                if !beamed.contains(BeamKey(index: note.index, midi: other.midi)) { return true }
            }
            return false
        }
        func dotted(_ note: Placed) -> Bool {
            if note.tone.rest { return [0.75, 1.5, 3].contains(note.tone.beats) }
            return ([note.tone.written] + note.tone.others.map(\.written)).contains { $0 == 1.5 || $0 == 3 }
        }
        func endsBar(_ note: Placed) -> Bool {
            guard score.bars else { return false }
            let end = (note.start + note.size) / meter
            return abs(end - end.rounded()) < 0.001
        }
        var tailPads: [Int: CGFloat] = [:]
        for note in system.notes {
            var pad: CGFloat = 0
            if flagged(note) { pad += (endsBar(note) ? 1.4 : 0.8) * s }
            if dotted(note), endsBar(note) { pad += 0.5 * s }
            // La barra d'un grup arriba fins al pal de l'última: just abans d'una ratlla, una mica d'aire.
            if endsBar(note), beamed.contains(where: { $0.index == note.index }) { pad += 0.5 * s }
            tailPads[note.index] = pad
        }
        func tailPad(_ note: Placed) -> CGFloat { tailPads[note.index] ?? 0 }
        let tails = tailPads.values.reduce(0, +)
        var beatWidth = max(room - CGFloat(weightSum + quarters * quarterWeight) * perNote - CGFloat(bars) * barPad - CGFloat(signedCount) * signPad
                            - tails, room * 0.3) / CGFloat(total)
        /// On comença el cop `beat` dins del rengle. Si hi cau una ratlla de compàs, ja és després del seu marge.
        func xAt(_ beat: Double) -> CGFloat {
            let notesBefore = system.notes.filter { $0.start < beat - 0.001 }
            let past = max(0, beat - system.total)
            let crossed = score.bars ? min(Int(((beat + 0.001) / meter).rounded(.down)), bars) : 0
            let signedBefore = notesBefore.filter { signed.contains($0.index) }.count
            var tailsBefore: CGFloat = 0
            for note in notesBefore { tailsBefore += tailPads[note.index] ?? 0 }
            var weightBefore = past * quarterWeight
            for note in notesBefore { weightBefore += weights[note.index] ?? 1 }
            return left + CGFloat(beat) * beatWidth + CGFloat(weightBefore) * perNote + CGFloat(crossed) * barPad
                + CGFloat(signedBefore) * signPad + tailsBefore
        }

        /// On va el cap d'una nota: una mica endins de l'espai que li toca.
        func headX(_ note: Placed) -> CGFloat {
            let slot = CGFloat(note.size) * beatWidth + CGFloat(weights[note.index] ?? 1) * perNote
            // Amb compassos, el cap sempre a la mateixa distància del començament del seu espai: si no, una nota llarga
            // s'acosta a la de després.
            let offset = score.bars ? 1.0 * s : min(slot * 0.42, 1.7 * s)
            let sign = signed.contains(note.index) ? signPad : 0
            return xAt(note.start) + (score.bars ? max(offset, 0.85 * s) : offset) + sign
        }

        // Si el rengle és ple i l'última nota quedaria sobre la ratlla del final, totes s'estrenyen una mica.
        let clearance = (system.isLast && (score.ends || score.repeats) ? 1.9 : 1.2) * s
        if score.bars, let last = system.notes.last {
            let over = headX(last) + clearance + tailPad(last) - right
            if over > 0, last.start > 0 { beatWidth = max(beatWidth - over / CGFloat(last.start), beatWidth * 0.6) }
        }

        // On va la ratlla del final del rengle. Al darrer rengle, les ratlles del pentagrama s'hi acaben: si no, darrere
        // la doble barra hi queda pentagrama buit, com si faltés un compàs.
        var end: CGFloat?
        if score.bars, !system.notes.isEmpty {
            // Al final d'un rengle curt no hi ha ratlla de compàs entremig: el marge sobra.
            let onBar = system.total < total - 0.001 && system.total.truncatingRemainder(dividingBy: meter) < 0.001
            // L'última nota no ha de tocar la ratlla, per curta que sigui.
            let clear = system.notes.last.map { headX($0) + clearance + tailPad($0) } ?? 0
            end = max(xAt(system.total) - (onBar ? barPad : 0), min(clear, right))
        }
        let finalBar = system.isLast && (score.ends || score.repeats)
        let lineEnd = system.isLast ? end.map { $0 + (finalBar ? 0.19 * s : 0.06 * s) } ?? width - 0.2 * s : width - 0.2 * s

        // El número de cada ratlla, a la primera lliçó.
        if score.numbered, let only = staves.first {
            for line in 0..<5 {
                let text = Text("\(line + 1)").font(.system(size: 0.95 * s, weight: .bold)).foregroundColor(Theme.brass)
                context.draw(text, at: CGPoint(x: 0.9 * s, y: only.bottom - CGFloat(line) * s))
            }
        }
        for staff in staves {
            for line in 0..<5 {
                let lineY = staff.bottom - CGFloat(line) * s
                var path = Path()
                path.move(to: CGPoint(x: lineStart, y: lineY))
                path.addLine(to: CGPoint(x: lineEnd, y: lineY))
                context.stroke(path, with: .color(lineColor), lineWidth: max(1, s * 0.09))
            }
        }
        if score.grand {
            // La ratlla del començament lliga els dos pentagrames.
            var join = Path()
            join.move(to: CGPoint(x: lineStart, y: topPad))
            join.addLine(to: CGPoint(x: lineStart, y: bottomLine))
            context.stroke(join, with: .color(Theme.ink), lineWidth: max(1.5, s * 0.14))
        }
        if score.clef {
            for staff in staves { drawClef(for: staff, in: &context, x: clefX) }
        }
        if score.bars, system.isFirst {
            for staff in staves {
                for (line, digit) in [(3, score.meter), (1, 4)] {
                    let text = Text("\(digit)").font(.system(size: 2.5 * s, weight: .bold, design: .serif)).foregroundColor(Theme.ink)
                    context.draw(text, at: CGPoint(x: meterX, y: staff.bottom - CGFloat(line) * s))
                }
            }
        }

        // Cada grup: tots els pals cap al mateix costat (el de la nota més allunyada de la ratlla del mig) i fins a la barra.
        var beamTips: [BeamKey: (down: Bool, tip: CGFloat)] = [:]
        var beamLines: [(from: CGFloat, to: CGFloat, y: CGFloat, down: Bool, color: Color)] = []
        for group in beams {
            let home = staff(for: group[0].tone)
            var steps: [Int] = []
            for entry in group { steps.append(step(of: entry.tone.midi, flat: entry.tone.flat, bass: home.bass)) }
            let down = (steps.max() ?? 4) - 4 >= 4 - (steps.min() ?? 4)
            var centers: [CGFloat] = []
            for value in steps { centers.append(y(ofStep: value, in: home)) }
            let tip = down ? (centers.max() ?? 0) + 3.2 * s : (centers.min() ?? 0) - 3.2 * s
            let rx = 0.64 * s
            var xs: [CGFloat] = []
            for entry in group { xs.append(headX(entry.note) + (down ? -rx * 0.93 : rx * 0.93)) }
            for entry in group { beamTips[BeamKey(index: entry.note.index, midi: entry.tone.midi)] = (down, tip) }
            let tint = color(for: group[0].note.index)
            var same = true
            for entry in group where color(for: entry.note.index) != tint { same = false }
            beamLines.append((xs.first ?? 0, xs.last ?? 0, tip, down, same ? tint : Theme.ink))
        }

        // Fins quan sona l'última nota de cada pentagrama (clau de fa o no): si una mà calla mentre l'altra toca, hi va un silenci.
        var soundingUntil: [Bool: Double] = [:]
        for (position, note) in system.notes.enumerated() {
            let start = xAt(note.start)
            let slot = CGFloat(note.size) * beatWidth + CGFloat(weights[note.index] ?? 1) * perNote
            let x = headX(note)
            // Fins on arriben els punts de pols d'aquesta nota: el cap de la següent o, a final de rengle, tant com ocupa la nota.
            let nextX = position + 1 < system.notes.count ? headX(system.notes[position + 1]) : x + slot
            let tint = color(for: note.index)
            let home = staff(for: note.tone)

            if score.bars, note.start > 0, note.start.truncatingRemainder(dividingBy: meter) == 0 {
                barline(in: &context, x: start - barPad / 2 - 0.1 * s, width: max(1, s * 0.11))
            }

            if note.tone.rest {
                // Amb les dues mans, el silenci va al pentagrama de la mà que calla: ho decideix el bloc de sota.
                if !score.grand { drawRest(note.tone.beats, in: &context, x: x, color: tint, staff: home) }
            } else {
                if note.index == current {
                    let center = y(ofStep: step(of: note.tone.midi, flat: note.tone.flat, bass: home.bass), in: home)
                    let halo = CGRect(x: x - 1.5 * s, y: center - 1.5 * s, width: 3 * s, height: 3 * s)
                    context.fill(Path(ellipseIn: halo), with: .color(Theme.brass.opacity(0.22)))
                }
                let together = [note.tone] + others(of: note.tone)
                let beam = beamTips[BeamKey(index: note.index, midi: note.tone.midi)]
                drawNote(note.tone, in: &context, x: x, color: tint, staff: home, down: beam?.down ?? stemDown(note.tone, in: home, with: together),
                         sign: signs[note.index]?[note.tone.midi], stemTip: beam?.tip)
                // Les altres notes que comencen alhora: al mateix lloc, cada una al seu pentagrama.
                for twin in together.dropFirst() {
                    let other = staff(for: twin)
                    if note.index == current {
                        let center = y(ofStep: step(of: twin.midi, flat: twin.flat, bass: other.bass), in: other)
                        let halo = CGRect(x: x - 1.5 * s, y: center - 1.5 * s, width: 3 * s, height: 3 * s)
                        context.fill(Path(ellipseIn: halo), with: .color(Theme.brass.opacity(0.22)))
                    }
                    let twinBeam = beamTips[BeamKey(index: note.index, midi: twin.midi)]
                    drawNote(twin, in: &context, x: x, color: tint, staff: other, down: twinBeam?.down ?? stemDown(twin, in: other, with: together),
                             sign: signs[note.index]?[twin.midi], stemTip: twinBeam?.tip)
                }
            }
            // Si una mà calla mentre l'altra toca (i no aguanta cap nota d'abans), el seu pentagrama porta un silenci.
            // Si no toca en tot el compàs, ja hi va el silenci sencer de més avall.
            if score.grand {
                let together: [Tone] = note.tone.rest ? [] : [note.tone] + others(of: note.tone)
                let playing: Set<Bool> = Set(together.map { staff(for: $0).bass })
                let barStart = (note.start / meter).rounded(.down) * meter
                for other in staves where !playing.contains(other.bass) && (soundingUntil[other.bass] ?? 0) <= note.start + 0.001 {
                    let playsInBar = system.notes.contains { placed in
                        placed.start >= barStart - 0.001 && placed.start < barStart + meter - 0.001 && !placed.tone.rest
                            && ([placed.tone] + others(of: placed.tone)).contains { staff(for: $0).bass == other.bass }
                    }
                    if playsInBar { drawRest(note.tone.beats, in: &context, x: x, color: note.tone.rest ? tint : Theme.ink, staff: other) }
                }
                for twin in together {
                    let bass = staff(for: twin).bass
                    soundingUntil[bass] = max(soundingUntil[bass] ?? 0, note.start + twin.written)
                }
            }

            var caption: String?
            if score.names, !note.tone.rest { caption = note.tone.name }
            if score.counts {
                drawPips(for: note.index, in: &context, x: x, until: nextX)
            } else if let caption {
                let text = Text(caption).font(.system(size: 1.3 * s, weight: .semibold)).foregroundColor(tint == Theme.ink ? Theme.soft : tint)
                context.draw(text, at: CGPoint(x: x, y: bottomLine + 2.9 * s))
            }
        }

        for line in beamLines {
            // La barra, de la vora d'un pal a la de l'altre, cap a dins (cap als caps de les notes).
            let thick = 0.45 * s
            let stem = max(1, s * 0.13)
            let top = line.down ? line.y - thick : line.y
            context.fill(Path(CGRect(x: line.from - stem / 2, y: top, width: line.to - line.from + stem, height: thick)), with: .color(line.color))
        }

        if score.grand, score.bars {
            // Els compassos on una mà no toca porten un silenci sencer.
            var bar = 0.0
            while bar < system.total - 0.001 {
                let inBar = system.notes.filter { $0.start >= bar - 0.001 && $0.start < bar + meter - 0.001 && !$0.tone.rest }
                for staff in staves where !inBar.contains(where: { note in
                    self.staff(for: note.tone).bass == staff.bass || others(of: note.tone).contains { self.staff(for: $0).bass == staff.bass }
                }) {
                    drawRest(4, in: &context, x: (xAt(bar) + xAt(min(bar + meter, total)) - barPad) / 2, color: Theme.ink, staff: staff)
                }
                bar += meter
            }
        }

        if let end {
            if finalBar {
                barline(in: &context, x: end - 0.55 * s, width: max(1, s * 0.11))
                barline(in: &context, x: end, width: s * 0.38)
                if score.repeats {
                    // Els dos punts de la repetició, als dos espais del mig de cada pentagrama.
                    for staff in staves {
                        for step in [3, 5] {
                            let dot = CGRect(x: end - 1.25 * s, y: y(ofStep: step, in: staff) - 0.22 * s, width: 0.44 * s, height: 0.44 * s)
                            context.fill(Path(ellipseIn: dot), with: .color(Theme.ink))
                        }
                    }
                }
            } else {
                barline(in: &context, x: end, width: max(1, s * 0.11))
            }
        }
    }

    /// Un punt gran per cada cop sencer que dura la nota, i un de petit per al mig cop
    /// (la negra amb punt: un de gran i un de petit). S'omplen a mesura que passa el pols.
    /// Els punts es reparteixen des del cap de la nota cap al de la següent: el primer, sota el cap. Abans del grup
    /// següent queda un buit, i una ratlleta uneix els punts d'una mateixa nota, perquè es vegi quins són de cadascuna.
    private func drawPips(for index: Int, in context: inout GraphicsContext, x: CGFloat, until nextX: CGFloat) {
        let tone = score.tones[index]
        let start = score.tones.prefix(index).reduce(0) { $0 + $1.beats }
        let whole = Int(tone.beats + 0.001)
        let pips = tone.beats - Double(whole) > 0.01 ? whole + 1 : max(whole, 1)
        let gap = max((nextX - x) / (CGFloat(pips) + 0.6), 0.85 * s)
        let y = bottomLine + 2.9 * s
        let first = x
        let total = score.tones.reduce(0) { $0 + $1.beats }
        // Si el ritme repeteix la partitura, es torna a començar.
        let now = beat.map { total > 0 ? $0.truncatingRemainder(dividingBy: total) : $0 }

        func radius(_ pip: Int) -> CGFloat { (pip < whole ? 0.3 : 0.2) * s }
        for pip in 1..<max(pips, 1) {
            // De la vora d'un punt a la del següent, sense entrar dins dels cercles.
            var tie = Path()
            tie.move(to: CGPoint(x: first + CGFloat(pip - 1) * gap + radius(pip - 1), y: y))
            tie.addLine(to: CGPoint(x: first + CGFloat(pip) * gap - radius(pip), y: y))
            context.stroke(tie, with: .color(Theme.soft.opacity(0.6)), lineWidth: max(1, s * 0.08))
        }

        for pip in 0..<pips {
            let radius = radius(pip)
            let rect = CGRect(x: first + CGFloat(pip) * gap - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
            let path = Path(ellipseIn: rect)
            if let now, now >= start + Double(pip), now < start + tone.beats {
                // El cop que sona ara, i els que ja han passat dins d'aquesta nota.
                context.fill(path, with: .color(Theme.brass))
            } else if let now, now >= start + tone.beats {
                context.fill(path, with: .color(Theme.soft))
            } else {
                context.stroke(path, with: .color(Theme.soft), lineWidth: max(1, s * 0.11))
            }
        }
    }

    private func barline(in context: inout GraphicsContext, x: CGFloat, width: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x, y: topPad))
        path.addLine(to: CGPoint(x: x, y: bottomLine))
        context.stroke(path, with: .color(Theme.ink), lineWidth: width)
    }

    /// Les claus surten de la lletra «Apple Symbols» del sistema, centrades sobre la seva ratlla:
    /// la clau de sol envolta la segona ratlla (el sol) i la de fa, la quarta (el fa).
    private func drawClef(for staff: Staff, in context: inout GraphicsContext, x: CGFloat) {
        let fontSize = s * (staff.bass ? 5.2 : 9.1)
        let symbol = staff.bass ? "\u{1D122}" : "\u{1D11E}"
        let text = context.resolve(Text(symbol).font(.custom("Apple Symbols", size: fontSize)).foregroundColor(Theme.ink))
        let box = CGSize(width: fontSize * 2, height: fontSize * 3)
        let baseline = text.firstBaseline(in: box)
        // Alçada, sobre la línia de base de la lletra, del centre de la ratlla que envolta la clau.
        let centerLine = staff.bass ? staff.bottom - 3 * s : staff.bottom - s
        let rise = (staff.bass ? 0.454 : 0.19) * fontSize
        context.draw(text, at: CGPoint(x: x, y: centerLine + rise - baseline), anchor: .topLeading)
    }

    /// Amb `stemTip`, la nota va unida amb una barra a la del costat: el pal arriba fins a la barra i no porta banderola.
    private func drawNote(_ tone: Tone, in context: inout GraphicsContext, x: CGFloat, color: Color, staff: Staff, down: Bool, sign: String? = nil,
                          stemTip: CGFloat? = nil) {
        let position = step(of: tone.midi, flat: tone.flat, bass: staff.bass)
        let centerY = y(ofStep: position, in: staff)
        let rx = 0.64 * s, ry = 0.44 * s

        // El sostingut, el bemoll o el becaire, just a l'esquerra del cap, a l'altura de la nota.
        if let sign {
            let text = Text(sign).font(.system(size: 2.3 * s, weight: .regular, design: .serif)).foregroundColor(color)
            let lift: CGFloat = sign == "♭" ? 0.3 * s : sign == "♯" ? 0.15 * s : 0
            context.draw(text, at: CGPoint(x: x - 1.55 * s, y: centerY - lift))
        }

        // Fora de les cinc ratlles, la nota porta ratlletes pròpies.
        var ledgers: [Int] = []
        if position <= -2 { ledgers = Array(stride(from: -2, through: position, by: -2)) }
        if position >= 10 { ledgers = Array(stride(from: 10, through: position, by: 2)) }
        for ledger in ledgers {
            var path = Path()
            let ledgerY = y(ofStep: ledger, in: staff)
            path.move(to: CGPoint(x: x - 0.95 * s, y: ledgerY))
            path.addLine(to: CGPoint(x: x + 0.95 * s, y: ledgerY))
            context.stroke(path, with: .color(Theme.soft), lineWidth: max(1, s * 0.09))
        }

        let transform = CGAffineTransform(translationX: x, y: centerY).rotated(by: -0.38)
        let head = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: 2 * rx, height: 2 * ry)).applying(transform)
        if tone.written >= 2 {
            let inner = Path(ellipseIn: CGRect(x: -rx * 0.74, y: -ry * 0.52, width: 2 * rx * 0.74, height: 2 * ry * 0.52)).applying(transform)
            context.fill(head.subtracting(inner), with: .color(color))
        } else {
            context.fill(head, with: .color(color))
        }

        if tone.written < 4 {
            // De la ratlla del mig cap amunt, el pal va avall i a l'esquerra, com s'escriu.
            let direction: CGFloat = down ? 1 : -1
            let stemX = down ? x - rx * 0.93 : x + rx * 0.93
            let tip = stemTip ?? centerY + direction * 3.2 * s
            var stem = Path()
            stem.move(to: CGPoint(x: stemX, y: centerY + direction * 0.12 * s))
            stem.addLine(to: CGPoint(x: stemX, y: tip))
            context.stroke(stem, with: .color(color), lineWidth: max(1, s * 0.13))

            if tone.written < 1, stemTip == nil {
                var flag = Path()
                flag.move(to: CGPoint(x: stemX, y: tip))
                flag.addCurve(to: CGPoint(x: stemX + 0.75 * s, y: tip - direction * 2.0 * s),
                              control1: CGPoint(x: stemX + 0.1 * s, y: tip - direction * 0.9 * s),
                              control2: CGPoint(x: stemX + 1.25 * s, y: tip - direction * 1.0 * s))
                context.stroke(flag, with: .color(color), style: StrokeStyle(lineWidth: s * 0.22, lineCap: .round))
            }
        }

        if tone.written == 1.5 || tone.written == 3 {
            let onLine = position % 2 == 0
            let dot = CGRect(x: x + rx + 0.35 * s, y: centerY - 0.17 * s - (onLine ? 0.25 * s : 0), width: 0.34 * s, height: 0.34 * s)
            context.fill(Path(ellipseIn: dot), with: .color(color))
        }
    }

    private func drawRest(_ beats: Double, in context: inout GraphicsContext, x: CGFloat, color: Color, staff: Staff) {
        let middle = staff.bottom - 2 * s
        if beats >= 4 {
            context.fill(Path(CGRect(x: x - 0.65 * s, y: middle - s, width: 1.3 * s, height: 0.5 * s)), with: .color(color))
        } else if beats >= 2 {
            context.fill(Path(CGRect(x: x - 0.65 * s, y: middle - 0.5 * s, width: 1.3 * s, height: 0.5 * s)), with: .color(color))
        } else if beats < 1 {
            // El silenci de mig cop: un punt amb una ratlla inclinada.
            context.fill(Path(ellipseIn: CGRect(x: x - 0.2 * s, y: middle - 0.95 * s, width: 0.55 * s, height: 0.55 * s)), with: .color(color))
            var path = Path()
            path.move(to: CGPoint(x: x + 0.35 * s, y: middle - 0.75 * s))
            path.addLine(to: CGPoint(x: x - 0.15 * s, y: middle + 0.95 * s))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: s * 0.2, lineCap: .round))
        } else {
            // El silenci d'un cop: una ziga-zaga amb una cua.
            var path = Path()
            path.move(to: CGPoint(x: x - 0.25 * s, y: middle - 1.35 * s))
            path.addLine(to: CGPoint(x: x + 0.32 * s, y: middle - 0.55 * s))
            path.addLine(to: CGPoint(x: x - 0.22 * s, y: middle + 0.05 * s))
            path.addLine(to: CGPoint(x: x + 0.35 * s, y: middle + 0.7 * s))
            path.addQuadCurve(to: CGPoint(x: x + 0.05 * s, y: middle + 1.4 * s), control: CGPoint(x: x - 0.75 * s, y: middle + 0.55 * s))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: s * 0.3, lineCap: .round, lineJoin: .round))
        }
        // Un cop i mig (o tres): el silenci de negra (o de blanca) amb un punt, que allarga la meitat. Si no, el compàs no quadra.
        if abs(beats - 1.5) < 0.001 || abs(beats - 3) < 0.001 || abs(beats - 0.75) < 0.001 {
            context.fill(Path(ellipseIn: CGRect(x: x + 0.75 * s, y: middle - 0.72 * s, width: 0.44 * s, height: 0.44 * s)), with: .color(color))
        }
    }
}
