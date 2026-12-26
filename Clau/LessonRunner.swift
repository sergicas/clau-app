import Combine
import Foundation
import QuartzCore
import os

/// Una tecla que l'app acaba de jutjar: bota si és bona i tremola si no ho és.
struct KeyFlash: Equatable {
    let midi: Int
    let good: Bool
    /// Canvia a cada toc, perquè la mateixa tecla dues vegades també es mogui.
    let serial: Int
}

/// Porta l'alumne pas a pas per una lliçó.
@MainActor
final class LessonRunner: ObservableObject {
    enum Mood { case neutral, good, wrong }

    let lesson: Lesson
    let instrument: Instrument
    let steps: [Step]

    @Published private(set) var stepIndex = 0
    @Published private(set) var finished = false

    // Pas d'escoltar.
    @Published private(set) var sounding: Int?
    /// Posició, dins l'exemple, de la nota que sona: per seguir-la a la partitura.
    @Published private(set) var soundingIndex: Int?
    /// La nota de l'altra mà, quan en sonen dues alhora.
    @Published private(set) var soundingAlso: [Int] = []
    @Published private(set) var isPlaying = false
    @Published private(set) var hasListened = false

    // Pas de tocar.
    @Published private(set) var goalIndex = 0
    @Published private(set) var round = 0
    @Published private(set) var stepComplete = false
    @Published private(set) var message = ""
    @Published private(set) var mood: Mood = .neutral

    // Pols: exemples amb cops i passos de tocar a temps.
    enum RhythmPhase { case idle, countIn, playing }
    @Published private(set) var rhythmPhase: RhythmPhase = .idle
    /// Quin cop del compàs sona ara, de l'1 al 4.
    @Published private(set) var count: Int?
    /// Canvia a cada cop del metrònom, perquè el personatge mogui el cap al pols.
    @Published private(set) var countSerial = 0
    /// Com ha anat cada nota del ritme.
    @Published private(set) var marks: [RhythmJudge.Mark] = []
    /// Tecla que toca ara en un ritme.
    @Published private(set) var rhythmTarget: Int?
    /// Quants cops del ritme o de l'exemple que sona han passat (0 al primer). Serveix per ensenyar per on va el pols.
    @Published private(set) var rhythmBeat: Double?
    /// La tecla de l'altra mà, quan toca tocar-ne dues alhora.
    @Published private(set) var rhythmTargetAlso: [Int] = []
    /// Posició de la nota que toca ara en un ritme.
    @Published private(set) var rhythmIndex: Int?

    /// Hi ha un piano connectat per cable: diu totes les tecles que es toquen, i el micròfon no cal.
    @Published private(set) var cable = false
    /// L'alumne ha acabat de tocar un pas que l'app no pot comprovar i ha de dir com ha anat.
    @Published private(set) var awaitingVerdict = false

    /// Les notes arriben pel micròfon, que només en sent una cada vegada.
    var usesMicrophone: Bool { instrument == .real && !cable }

    /// Un pas amb dues notes que sonen alhora, tocat amb un piano que només se sent pel micròfon: l'app no el pot corregir.
    /// Pot ser que comencin alhora (`also`) o que la nota de sota encara soni quan entra la de dalt (`hold`): el micròfon
    /// només sent una nota i pot sentir la de sota. Marca el pols, l'alumne toca, s'escolta i diu ell si ha sortit bé.
    var selfChecked: Bool {
        guard usesMicrophone, case .rhythm(_, let tones, _, _, _) = step else { return false }
        return tones.contains { !$0.others.isEmpty || $0.written > $0.beats + 0.001 }
    }

    /// Al pas de tocar a temps, dues notes comencen alhora (i no només s'aguanta la de sota).
    var startsTogether: Bool {
        guard case .rhythm(_, let tones, _, _, _) = step else { return false }
        return tones.contains { !$0.others.isEmpty }
    }

    /// A quina velocitat van el pols i els exemples. Es recorda d'una lliçó a l'altra.
    enum Speed: Double, CaseIterable, Identifiable {
        case slowest = 0.6, slow = 0.8, normal = 1
        var id: Double { rawValue }
        var label: String {
            switch self {
            case .slowest: return "Molt lent"
            case .slow: return "Lent"
            case .normal: return "Normal"
            }
        }
        static let storageKey = "velocitat"
    }

    @Published var speed: Speed = Speed(rawValue: UserDefaults.standard.double(forKey: Speed.storageKey)) ?? .normal {
        didSet { if !ClauApp.isTest { UserDefaults.standard.set(speed.rawValue, forKey: Speed.storageKey) } }
    }

    /// Durada d'un cop, en segons, a la velocitat triada.
    private func beatLength(_ bpm: Double) -> Double { 60 / (bpm * speed.rawValue) }

    private var judge: RhythmJudge?
    private var patternStart: CFTimeInterval = 0
    private var rhythmTask: Task<Void, Never>?
    /// El micròfon triga una mica a reconèixer una nota.
    private let microphoneDelay = 0.12

    /// Vegades que s'ha tocat una tecla de la pantalla. Les proves hi miren que un dit compti una sola vegada.
    @Published private(set) var pressCount = 0
    /// Notes que sonen perquè s'aguanta la tecla.
    private var heldVoices: [Int: Int] = [:]

    private var used: Set<Int> = []
    private var playback: Task<Void, Never>?
    private var advancing: Task<Void, Never>?
    private weak var audio: AudioEngine?
    private weak var midi: MIDIInput?
    private var cableWatch: AnyCancellable?

    init(lesson: Lesson, instrument: Instrument) {
        self.lesson = lesson
        self.instrument = instrument
        steps = lesson.steps(for: instrument)
    }

    var step: Step { steps[min(stepIndex, steps.count - 1)] }

    func begin(audio: AudioEngine, midi: MIDIInput) {
        self.audio = audio
        self.midi = midi
        if !ClauApp.isTest { midi.start() }
        cable = midi.connected
        midi.onNote = { [weak self] note, time in self?.cableNote(note, at: time) }
        midi.onRelease = { [weak self] note, time in self?.releasedInRhythm(note, at: time) }
        cableWatch = midi.$connected.receive(on: DispatchQueue.main).sink { [weak self] on in self?.cableChanged(on) }
        if !ClauApp.isTest { audio.start(microphone: usesMicrophone) }
        audio.onNote = { [weak self] midi in
            guard let self, self.usesMicrophone else { return }
            self.heard(midi)
        }
        enterStep()
    }

    /// S'ha endollat o desendollat el piano a mitja lliçó: es canvia de manera d'escoltar.
    private func cableChanged(_ on: Bool) {
        guard on != cable else { return }
        cable = on
        if !ClauApp.isTest { audio?.start(microphone: usesMicrophone) }
        if on {
            audio?.setListening(false)
        } else if usesMicrophone, case .play = step, !stepComplete {
            audio?.setListening(true)
        }
    }

    /// Una tecla del piano connectat per cable. El piano ja sona sol: l'app només en pren nota.
    private func cableNote(_ note: Int, at time: TimeInterval) {
        guard !isPlaying else { return }
        heard(note, at: time)
    }

    func end() {
        playback?.cancel()
        advancing?.cancel()
        rhythmTask?.cancel()
        heldVoices = [:]
        audio?.stopPlaying()
        audio?.setListening(false)
        audio?.onNote = nil
        midi?.onNote = nil
        midi?.onRelease = nil
        cableWatch = nil
    }

    // MARK: Avançar

    /// Passos que l'alumne ha saltat sense que l'app els hagi pogut comprovar.
    @Published private(set) var skipped = 0

    // MARK: Estrelles

    /// Errors del pas d'ara: notes falses i, a temps, cada nota fallada (una volta que no passa en val dues).
    private var slips = 0
    /// Les estrelles que s'acaben de guanyar en aquest pas (de 1 a 3), mentre es diu «Molt bé».
    @Published private(set) var stars: Int?
    /// Es crida quan un pas s'acaba bé, amb el número del pas i les estrelles: la lliçó les desa.
    var onStars: ((Int, Int) -> Void)?

    /// L'última tecla jutjada, perquè el teclat la faci botar (bé) o tremolar (malament).
    @Published private(set) var flash: KeyFlash?
    private var flashSerial = 0
    private func flash(_ midi: Int, good: Bool) {
        flashSerial += 1
        flash = KeyFlash(midi: midi, good: good, serial: flashSerial)
    }


    /// Salta el pas sense comprovar-lo: la lliçó continua, però al final no es dirà que s'ha tocat tot.
    func skip() {
        skipped += 1
        advance()
    }

    func advance() {
        stopStep()
        if stepIndex + 1 < steps.count {
            stepIndex += 1
            enterStep()
        } else {
            finished = true
        }
    }

    /// Anar directament a un pas de la lliçó, endavant o enrere.
    func go(to index: Int) {
        guard steps.indices.contains(index), index != stepIndex || finished else { return }
        stopStep()
        finished = false
        stepIndex = index
        enterStep()
    }

    /// Para tot el que sona o s'escolta del pas d'ara.
    private func stopStep() {
        playback?.cancel()
        advancing?.cancel()
        rhythmTask?.cancel()
        heldVoices = [:]
        audio?.stopPlaying()
        audio?.setListening(false)
        sounding = nil
        soundingAlso = []
        soundingIndex = nil
        rhythmBeat = nil
        isPlaying = false
    }

    private func enterStep() {
        goalIndex = 0
        round = 0
        used = []
        stepComplete = false
        message = ""
        mood = .neutral
        hasListened = false
        rhythmPhase = .idle
        count = nil
        judge = nil
        rhythmTarget = nil
        rhythmTargetAlso = []
        rhythmIndex = nil
        rhythmBeat = nil
        awaitingVerdict = false
        marks = []
        slips = 0
        stars = nil

        switch step {
        case .look:
            break
        case .listen:
            playExample(after: 0.6)
        case .play:
            if usesMicrophone { audio?.setListening(true) }
        case .rhythm(_, let tones, _, _, _):
            marks = Array(repeating: .pending, count: tones.count)
        }
    }

    // MARK: Teclat de la pantalla

    /// L'alumne ha tocat una tecla del teclat dibuixat: sona i, si és un pas de tocar, compta.
    /// `time` és l'instant en què el dit ha tocat la pantalla.
    func keyPressed(_ midi: Int, at time: TimeInterval? = nil) {
        if let previous = heldVoices.removeValue(forKey: midi) { audio?.noteOff(previous) }
        if let audio { heldVoices[midi] = audio.noteOn(midi: midi, gain: keyGain) }
        pressCount += 1
        guard instrument == .screen, !isPlaying else { return }
        heard(midi, at: time)
    }

    /// Als passos amb acords, cada tecla sona més fluixa, com als exemples: quatre dits alhora a 0,32 saturen i se sent brut.
    private var keyGain: Float {
        if case .rhythm(_, let tones, _, _, _) = step, tones.contains(where: { !$0.chord.isEmpty }) { return 0.2 }
        return 0.32
    }

    func keyReleased(_ midi: Int) {
        if let voice = heldVoices.removeValue(forKey: midi) { audio?.noteOff(voice) }
        guard instrument == .screen else { return }
        releasedInRhythm(midi, at: nil)
    }

    // MARK: Escoltar

    /// L'exemple del pas. En un pas de tocar a temps també es pot tornar a sentir, mentre no s'hi estigui tocant.
    /// Cops a cada compàs del pas: el compte d'entrada és un compàs i el cop fort és el primer.
    var meter: Int {
        switch step {
        case .listen(_, _, _, let keyboard, _), .rhythm(_, _, _, _, let keyboard): return keyboard.score?.meter ?? 4
        default: return 4
        }
    }

    private var example: (tones: [Tone], bpm: Double, pulse: Bool)? {
        switch step {
        case .listen(_, let tones, let bpm, _, let pulse): return (tones, bpm, pulse)
        case .rhythm(_, let tones, let bpm, _, _): return rhythmPhase == .idle && !stepComplete ? (tones, bpm, true) : nil
        default: return nil
        }
    }

    func playExample(after delay: Double = 0) {
        guard let (tones, bpm, pulse) = example else { return }
        advancing?.cancel()
        playback?.cancel()
        audio?.stopPlaying()
        isPlaying = true
        count = nil
        rhythmBeat = nil
        let beat = beatLength(bpm)
        let meter = self.meter
        let lead = pulse ? meter : 0
        let total = tones.reduce(0) { $0 + $1.beats }
        let ticks = pulse ? lead + Int(total.rounded(.up)) : 0
        let origin = CACurrentMediaTime() + delay + 0.05
        let first = origin + Double(lead) * beat

        // Cops i notes, ordenats pel moment en què han de sonar. A part, per on va la peça (`rhythmBeat`),
        // perquè els punts de sota les notes s'encenguin com quan toca l'alumne, amb pols o sense.
        var events: [(time: Double, tick: Int?, piece: Double?, tone: Tone?, index: Int)] = []
        for tick in 0..<ticks { events.append((origin + Double(tick) * beat, tick, nil, nil, 0)) }
        // De mig cop en mig cop, perquè també s'encenguin les corxeres que cauen entre dos cops.
        for half in 0..<Int((2 * total).rounded(.up)) {
            let piece = Double(half) / 2
            events.append((first + piece * beat, nil, piece, nil, 0))
        }
        var at = first
        for (index, tone) in tones.enumerated() {
            events.append((at, nil, nil, tone, index))
            at += tone.beats * beat
        }
        events.sort { $0.time < $1.time }
        let end = at

        playback = Task { [weak self] in
            // Les notes de l'altra mà o d'un acord que s'aguanten: les seves tecles continuen enceses fins que s'acaben.
            var held: [(midi: Int, until: Double)] = []
            for event in events {
                await LessonRunner.sleep(until: event.time)
                guard !Task.isCancelled, let self else { return }
                if let tick = event.tick {
                    self.audio?.click(accent: tick % meter == 0)
                    self.count = tick % meter + 1
                    self.countSerial += 1
                }
                if let piece = event.piece { self.rhythmBeat = piece }
                if let tone = event.tone {
                    self.sounding = tone.rest ? nil : tone.midi
                    held = held.filter { $0.until > event.time + 0.001 }
                        + (tone.rest ? [] : tone.others.map { ($0.midi, event.time + $0.written * beat) })
                    self.soundingAlso = held.map(\.midi).filter { $0 != tone.midi || tone.rest }
                    self.soundingIndex = event.index
                    if !tone.rest {
                        // Un acord són moltes notes: cada una una mica més fluixa, perquè juntes no saturin.
                        let gain: Float = tone.chord.isEmpty ? 0.32 : 0.2
                        self.audio?.play(midi: tone.midi, seconds: tone.written * beat * 0.92, gain: gain)
                        for other in tone.others { self.audio?.play(midi: other.midi, seconds: other.written * beat * 0.92, gain: gain) }
                    }
                }
            }
            await LessonRunner.sleep(until: end)
            guard !Task.isCancelled, let self else { return }
            self.sounding = nil
            self.soundingAlso = []
            self.soundingIndex = nil
            self.count = nil
            self.rhythmBeat = nil
            self.isPlaying = false
            self.hasListened = true
        }
    }

    private static func sleep(until time: CFTimeInterval) async {
        let wait = time - CACurrentMediaTime()
        // Sense marge: el pols ha de sonar al seu moment, no «més o menys».
        if wait > 0 { try? await Task.sleep(for: .seconds(wait), tolerance: .zero) }
    }

    // MARK: Tocar a temps

    /// Compta un compàs (quatre cops, o tres) i després escolta el ritme sencer.
    func startRhythm() {
        guard case .rhythm(_, let tones, let bpm, _, _) = step, !stepComplete, rhythmPhase == .idle, !isPlaying else { return }
        rhythmTask?.cancel()
        advancing?.cancel()
        let beat = beatLength(bpm)
        let microphone = usesMicrophone
        // Dues notes alhora pel micròfon: no es jutja res. Només es marca el pols i després l'alumne diu com ha anat.
        let own = selfChecked
        // La pantalla i el cable saben quina tecla és: quan hi ha notes de la mà esquerra, l'octava també compta.
        // Pel micròfon, no: de vegades salta d'octava, i n'hi ha prou amb el nom.
        let leftHand = tones.contains { !$0.rest && ($0.midi < 60 || $0.others.contains { $0.midi < 60 }) }
        // També quan s'arriba al do agut: si no, el do del mig hi passaria.
        let high = tones.contains { !$0.rest && $0.midi >= 72 }
        var judge = RhythmJudge(tones: tones, beat: beat, slack: microphone ? 0.06 : 0, exact: !microphone && (leftHand || high))
        judge.countIn = meter
        self.judge = own ? nil : judge
        marks = own ? Array(repeating: .pending, count: tones.count) : judge.toneMarks
        awaitingVerdict = false
        rhythmTarget = nil
        rhythmTargetAlso = []
        say("", .neutral)
        rhythmBeat = nil
        rhythmPhase = .countIn

        let origin = CACurrentMediaTime() + 0.5
        let meter = self.meter
        let lead = Double(meter)
        let start = origin + lead * beat
        patternStart = start
        let ticks = meter + Int((judge.length / beat).rounded(.up))
        let lag = inputDelay

        rhythmTask = Task { [weak self] in
            for half in 0..<(2 * ticks) {
                await LessonRunner.sleep(until: origin + Double(half) / 2 * beat)
                guard !Task.isCancelled, let self else { return }
                // Al mig del cop només avança per on va la peça, perquè s'encenguin les corxeres que hi cauen.
                if half % 2 == 1 {
                    if half > 2 * meter { self.rhythmBeat = Double(half) / 2 - lead }
                    continue
                }
                let tick = half / 2
                let counting = tick < meter
                // Amb un piano de debò el pols calla mentre toques, perquè el micròfon no el confongui amb una nota.
                if counting || !microphone || own { self.audio?.click(accent: tick % meter == 0) }
                self.count = tick % meter + 1
                if tick == meter - 1 {
                    if microphone, !own { self.audio?.setListening(true) }
                    self.showRhythmTarget()
                }
                if !counting {
                    self.rhythmBeat = Double(tick - meter)
                    self.rhythmPhase = .playing
                    // Amb el mateix rellotge que els tocs: un toc que arriba tard pel retard del so o del micròfon
                    // encara pot entrar dins del marge, i la nota no s'ha de donar per perduda abans d'hora.
                    self.judge?.close(upTo: CACurrentMediaTime() - start - lag)
                    self.refreshRhythm()
                }
            }
            await LessonRunner.sleep(until: start + judge.length + (own ? 0 : judge.tolerance + lag))
            guard !Task.isCancelled, let self else { return }
            if own { self.askVerdict() } else { self.finishRhythm() }
        }
    }

    /// S'ha acabat el pols d'un pas que l'app no pot comprovar: ara li toca dir-ho a l'alumne.
    private func askVerdict() {
        rhythmPhase = .idle
        rhythmBeat = nil
        count = nil
        awaitingVerdict = true
        say("", .neutral)
    }

    /// L'alumne diu si el que ha tocat ha sonat com l'exemple.
    func selfVerdict(_ good: Bool) {
        guard awaitingVerdict, case .rhythm(_, _, _, let rounds, _) = step else { return }
        awaitingVerdict = false
        guard good else {
            slips += 2
            say("Cap problema. Si vols, escolta l'exemple i torna-hi.", .wrong)
            return
        }
        LessonRunner.log("lliçó \(lesson.number), pas \(stepIndex + 1), piano, l'alumne s'escolta: diu que ha sortit bé")
        round += 1
        if round >= rounds {
            completeStep()
            return
        }
        say(rounds - round == 1 ? "Bé. Una vegada més." : "Bé. Torna-hi.", .good)
        advancing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            self?.startRhythm()
        }
    }

    private static let diary = Logger(subsystem: "cat.sergicastillo.clau", category: "ritme")

    /// Registre dels ritmes tocats, per poder mirar què ha passat quan alguna cosa no quadra.
    /// Es queda a l'aparell (Documents/ritme.txt) i no s'envia enlloc.
    private static func log(_ text: String) {
        // Fora de l'app (les proves al Mac) no s'escriu res enlloc.
        guard Bundle.main.bundleIdentifier != nil else { return }
        // També al registre del sistema, que al Mac es pot llegir amb l'eina `log`.
        for line in text.split(separator: "\n") { diary.notice("\(String(line), privacy: .public)") }
        guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let file = folder.appendingPathComponent("ritme.txt")
        var all = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        if all.count > 60_000 { all = String(all.suffix(30_000)) }
        all += "\(Date().formatted(date: .numeric, time: .standard)) \(text)\n"
        try? all.write(to: file, atomically: true, encoding: .utf8)
    }

    /// El màxim que es resta a un toc per comparar-lo amb el pols: el retard del so i, amb micròfon, el de sentir-lo.
    private var inputDelay: Double {
        (audio?.outputDelay ?? 0) + (usesMicrophone ? microphoneDelay : 0)
    }

    private func heardInRhythm(_ midi: Int, at moment: TimeInterval?) {
        guard rhythmPhase != .idle, var judge else { return }
        let beatLength: Double
        if case .rhythm(_, _, let bpm, _, _) = step { beatLength = self.beatLength(bpm) } else { return }
        // El dit es compara amb el pols tal com se sent, que surt una mica més tard del que s'ha demanat.
        var time = (moment ?? CACurrentMediaTime()) - patternStart - (audio?.outputDelay ?? 0)
        if usesMicrophone, moment == nil { time -= microphoneDelay }
        // Mentre es compta no es jutja res, tret de qui entra massa aviat: l'últim cop d'entrada ja compta.
        guard time > -1.5 * beatLength else { return }
        let before = judge.toneMarks
        judge.heard(midi: midi, at: time)
        self.judge = judge
        let after = judge.toneMarks
        let changed = zip(before, after).filter { $0 != $1 }.map(\.1)
        if changed.contains(.wrong) { flash(midi, good: false) } else if changed.contains(.hit) { flash(midi, good: true) }
        refreshRhythm()
    }

    /// S'ha deixat anar una tecla (pantalla o cable) mentre es toca a temps: el jutge mira si s'ha aguantat prou la nota.
    private func releasedInRhythm(_ midi: Int, at moment: TimeInterval?) {
        guard rhythmPhase != .idle, !usesMicrophone, var judge else { return }
        judge.released(midi: midi, at: (moment ?? CACurrentMediaTime()) - patternStart - (audio?.outputDelay ?? 0))
        self.judge = judge
        refreshRhythm()
    }

    private func refreshRhythm() {
        guard let judge else { return }
        marks = judge.toneMarks
        showRhythmTarget()
    }

    private func showRhythmTarget() {
        guard case .rhythm(_, let tones, _, _, _) = step, let index = judge?.nextToneIndex else {
            rhythmTarget = nil
            rhythmTargetAlso = []
            rhythmIndex = nil
            return
        }
        rhythmTarget = tones[index].midi
        rhythmTargetAlso = tones[index].others.map(\.midi)
        rhythmIndex = index
    }

    private func finishRhythm() {
        guard case .rhythm(_, _, _, let rounds, _) = step, var judge else { return }
        judge.close(upTo: .infinity)
        self.judge = judge
        marks = judge.toneMarks
        rhythmTarget = nil
        rhythmTargetAlso = []
        rhythmIndex = nil
        rhythmBeat = nil
        rhythmPhase = .idle
        count = nil
        audio?.setListening(false)

        LessonRunner.log("lliçó \(lesson.number), pas \(stepIndex + 1), \(instrument == .screen ? "pantalla" : (cable ? "piano per cable" : "piano")), velocitat \(speed.label), sortida de so \(String(format: "%.3f", audio?.outputDelay ?? 0)) s\n  \(judge.report)")

        slips += judge.passed ? marks.filter { $0 == .wrong || $0 == .missed }.count : 2
        guard judge.passed else {
            say(judge.verdict, .wrong)
            return
        }
        round += 1
        if round >= rounds {
            completeStep()
            return
        }
        say(rounds - round == 1 ? "Bé. Una vegada més." : "Bé. Torna-hi.", .good)
        advancing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            self?.startRhythm()
        }
    }

    // MARK: Tocar

    private func heard(_ midi: Int, at moment: TimeInterval? = nil) {
        if case .rhythm = step {
            heardInRhythm(midi, at: moment)
            return
        }
        guard case .play(_, let goals, let rounds, _, let distinct) = step, !stepComplete, !finished else { return }
        let goal = goals[goalIndex]

        if distinct, goal.accept.matches(midi), used.contains(midi) {
            slips += 1
            flash(midi, good: false)
            say("Aquest ja l'has tocat. Busca'n un altre.", .wrong)
            return
        }

        guard goal.accept.matches(midi) else {
            slips += 1
            flash(midi, good: false)
            say(wrongMessage(for: midi, goal: goal), .wrong)
            return
        }

        used.insert(midi)
        flash(midi, good: true)
        goalIndex += 1
        say("", .good)

        guard goalIndex == goals.count else { return }
        round += 1
        if round >= rounds {
            completeStep()
        } else {
            goalIndex = 0
            used = []
            say(rounds - round == 1 ? "Bé. Una vegada més." : "Bé. Torna-hi.", .good)
        }
    }

    private func wrongMessage(for midi: Int, goal: Goal) -> String {
        if case .exact(let wanted) = goal.accept, Music.pitchClass(wanted) == Music.pitchClass(midi) {
            return midi < wanted
                ? "Aquest \(Music.name(midi)) és més greu. Busca'l més a la dreta."
                : "Aquest \(Music.name(midi)) és més agut. Busca'l més a l'esquerra."
        }
        // A les dues primeres lliçons encara no se sap el nom de cap tecla.
        if lesson.number < 3 {
            return Music.isBlack(midi) ? "Has tocat una negra, però no és aquesta." : "Has tocat una tecla blanca. Busca la negra."
        }
        if Music.isBlack(midi) { return "Has tocat una tecla negra. Busca la blanca." }
        return "Has tocat \(Music.name(midi)). No és aquesta."
    }

    private func completeStep() {
        stepComplete = true
        audio?.setListening(false)
        var rhythm = false
        if case .rhythm = step { rhythm = true }
        let earned = Stars.earned(slips: slips, rhythm: rhythm, normalSpeed: speed == .normal)
        stars = earned
        onStars?(stepIndex, earned)
        say(["", "Fet.", "Molt bé.", "Perfecte!"][earned], .good)
        advancing = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.3))
            guard !Task.isCancelled else { return }
            self?.advance()
        }
    }

    private func say(_ text: String, _ mood: Mood) {
        message = text
        self.mood = mood
    }
}
