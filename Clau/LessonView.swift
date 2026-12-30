import SwiftUI
import UIKit

struct LessonView: View {
    let lesson: Lesson
    let onClose: () -> Void
    let onNext: (Lesson) -> Void
    @EnvironmentObject private var store: Store

    @EnvironmentObject private var audio: AudioEngine
    @EnvironmentObject private var midi: MIDIInput
    @EnvironmentObject private var progress: LessonProgress
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @StateObject private var runner: LessonRunner
    /// Abans del primer pas surt una pantalla amb l'objectiu i l'esforç: la lliçó no sona ni escolta fins a «Comença».
    /// Les proves la salten.
    @State private var started = ClauApp.isTest

    init(lesson: Lesson, instrument: Instrument, onClose: @escaping () -> Void, onNext: @escaping (Lesson) -> Void) {
        self.lesson = lesson
        self.onClose = onClose
        self.onNext = onNext
        _runner = StateObject(wrappedValue: LessonRunner(lesson: lesson, instrument: instrument))
    }

    private func start() {
        started = true
        listenForStars()
        runner.begin(audio: audio, midi: midi)
    }

    /// Cada pas acabat desa les seves estrelles, si són més que les d'abans.
    private func listenForStars() {
        let progress = progress, lesson = lesson, instrument = runner.instrument
        runner.onStars = { step, stars in progress.record(lesson, instrument, step: step, stars: stars) }
    }

    /// Telèfon apaïsat: hi ha poca alçada.
    private var compact: Bool { verticalSizeClass == .compact }
    private var onScreen: Bool { runner.instrument == .screen }

    var body: some View {
        VStack(spacing: 0) {
            if !started {
                introView
            } else {
                if !headerInColumn { header }
                if runner.finished {
                    finishedView
                } else if onScreen {
                    screenLayout
                } else {
                    realLayout
                }
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        .environment(\.levelTint, Theme.level(lesson.level))
        .overlay(alignment: .bottomTrailing) {
            // Només a les proves: quantes vegades ha comptat una tecla. A baix, perquè no tapi el número del pas.
            // Les captures per a la botiga («-botiga») no l'ensenyen.
            if ClauApp.isTest && !ProcessInfo.processInfo.arguments.contains("-botiga") {
                Text("premudes \(runner.pressCount)")
                    .font(.caption2)
                    .foregroundStyle(Theme.soft)
                    .padding(.trailing, 8)
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("premudes")
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            if started {
                listenForStars()
                runner.begin(audio: audio, midi: midi)
            }
            #if DEBUG
            // Les captures d'iPad al Mac obren la lliçó directament en un pas: «-pas 4».
            let args = ProcessInfo.processInfo.arguments
            if ClauApp.isTest, let i = args.firstIndex(of: "-pas"), i + 1 < args.count, let n = Int(args[i + 1]) {
                runner.go(to: n - 1)
            }
            #endif
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            runner.end()
        }
        .onChange(of: runner.finished) { _, finished in
            if finished { progress.complete(lesson) }
        }
    }

    // MARK: Capçalera

    private var header: some View {
        // Els guionets tenen 6 punts tocables a dalt i a baix: l'espai entre files i el marge de sota ho compensen.
        let layout = compact ? AnyLayout(HStackLayout(spacing: 10)) : AnyLayout(VStackLayout(spacing: 6))
        return layout {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: compact ? 36 : 44)
                }
                .accessibilityLabel("Tanca la lliçó")
                if !compact { Spacer() }
                Text("Lliçó \(lesson.number)")
                    .font(Theme.serif(.headline, weight: .semibold))
                    .foregroundStyle(Theme.soft)
                    .fixedSize()
                stepMenu
                if !compact {
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            // Tocant un guionet, es va a aquell pas, endavant o enrere.
            HStack(spacing: 0) {
                ForEach(runner.steps.indices, id: \.self) { index in
                    Capsule()
                        .fill(index < runner.stepIndex || runner.finished ? Theme.ink : (index == runner.stepIndex ? Theme.level(lesson.level) : Theme.line))
                        .frame(height: 5)
                        .padding(.horizontal, 2.5)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                        .onTapGesture { runner.go(to: index) }
                }
            }
            .padding(.horizontal, -2.5)
            .accessibilityElement()
            .accessibilityLabel("Pas \(min(runner.stepIndex + 1, runner.steps.count)) de \(runner.steps.count)")
            .accessibilityHint("Llisca amunt o avall per canviar de pas")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: runner.go(to: runner.stepIndex + 1)
                case .decrement: runner.go(to: runner.stepIndex - 1)
                @unknown default: break
                }
            }
        }
        .padding(.horizontal, headerInColumn ? 0 : 14)
        .padding(.bottom, compact ? 0 : 4)
    }

    /// De costat, tocant a la pantalla, la capçalera només va damunt de la partitura: la columna dels botons comença
    /// a dalt de tot, i així hi cap el text del pas.
    private var headerInColumn: Bool { compact && onScreen && !runner.finished }

    /// El número del pas. Si es toca, surt la llista de tots els passos per anar-hi directament.
    private var stepMenu: some View {
        Menu {
            ForEach(Array(runner.steps.enumerated()), id: \.offset) { index, step in
                Button {
                    runner.go(to: index)
                } label: {
                    if index == runner.stepIndex && !runner.finished {
                        Label("\(index + 1). \(Self.shortText(of: step))", systemImage: "checkmark")
                    } else {
                        Text("\(index + 1). \(Self.shortText(of: step))")
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text("· Pas \(min(runner.stepIndex + 1, runner.steps.count)) de \(runner.steps.count)")
                    .font(Theme.serif(.headline, weight: .semibold))
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(Theme.soft)
            .fixedSize()
            .frame(minHeight: 44)
        }
        .accessibilityLabel("Pas \(min(runner.stepIndex + 1, runner.steps.count)) de \(runner.steps.count). Tria un pas")
        .accessibilityIdentifier("passos")
    }

    /// El començament del text d'un pas, per a la llista de passos.
    private static func shortText(of step: Step) -> String {
        let text = Self.text(of: step)
        let first = text.split(separator: ".", maxSplits: 1).first.map(String.init) ?? text
        return first.count > 48 ? String(first.prefix(46)) + "…" : first
    }

    private static func text(of step: Step) -> String {
        switch step {
        case .look(let text, _): return text
        case .listen(let text, _, _, _, _): return text
        case .play(let text, _, _, _, _): return text
        case .rhythm(let text, _, _, _, _): return text
        }
    }

    // MARK: Tocant en un piano de debò

    private var realLayout: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    realContent
                        .padding(.horizontal, 22)
                        .padding(.top, 18)
                        .padding(.bottom, 24)
                        .frame(maxWidth: compact ? 900 : 640)
                        .frame(maxWidth: .infinity)
                }
                .moreBelow(scoreRow == nil)
                .onChange(of: scoreRow) { _, row in follow(row, proxy) }
            }
            footer
        }
    }

    /// Apaïsat al faristol: el text va a un costat i el teclat a l'altre.
    @ViewBuilder
    private var realContent: some View {
        if compact {
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 14) {
                    stepWords
                    stepStatus
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                stepPicture
                    .frame(maxWidth: .infinity)
            }
        } else {
            VStack(alignment: .leading, spacing: 20) {
                if isPlayStep {
                    stepWords
                    stepPicture
                    stepStatus
                } else {
                    stepHeading
                    stepPicture
                    stepText
                    stepChips
                    stepStatus
                }
            }
        }
    }

    // MARK: Tocant a la pantalla

    /// El teclat va a baix i ocupa tota l'amplada, perquè les tecles siguin tan grans com es pugui.
    @ViewBuilder
    private var screenLayout: some View {
        if compact {
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 0) {
                    header
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading) {
                                if sideText {
                                    stepHeading
                                    stepChips
                                } else {
                                    stepWords
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("dalt")
                        }
                        .scrollIndicatorsFlash(trigger: runner.stepIndex)
                        .moreBelow(scoreRow == nil)
                        .onChange(of: runner.stepIndex) { proxy.scrollTo("dalt", anchor: .top) }
                        .onChange(of: scoreRow) { _, row in follow(row, proxy) }
                    }
                }
                // El pols, la velocitat i el que diu l'app, sempre a la vista al costat dels botons.
                // Amb partitura, el text també va aquí: a l'esquerra, a sobre, deixava el pentagrama de l'esquerra tallat.
                VStack(alignment: .leading, spacing: 8) {
                    if sideText {
                        ScrollViewReader { proxy in
                            ScrollView {
                                sideWords
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .id("text")
                            }
                            .scrollIndicatorsFlash(trigger: runner.stepIndex)
                            .moreBelow(true, small: true)
                            .onChange(of: runner.stepIndex) { proxy.scrollTo("text", anchor: .top) }
                        }
                        // Sempre hi ha d'haver lloc per a tres ratlles del text: la resta, desplaçant.
                        .frame(minHeight: 58)
                        .layoutPriority(1)
                    }
                    stepStatus
                    sideButtons
                }
                .controlSize(.small)
                .padding(.top, 6)
                .frame(width: 250)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .padding(.horizontal, 22)
            .padding(.top, 2)
            if showsKeyboard {
                touchKeyboard
                    .frame(height: 178)
            } else if case .look(_, .symbol(let name)) = runner.step {
                // Al lloc del teclat buit, el dibuix del pas, que de costat no surt enlloc més.
                symbolPicture(name)
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)
            }
        } else {
            // Si el text és llarg, la partitura queda mig amagada a sota: quan comença a sonar, s'hi va sola.
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        stepHeading
                            .id("dalt")
                        if case .look(_, .symbol(let name)) = runner.step { symbolPicture(name) }
                        stepText
                        stepChips
                            .id("partitura")
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 18)
                    .padding(.bottom, 12)
                    .frame(maxWidth: 640, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicatorsFlash(trigger: runner.stepIndex)
                .moreBelow(scoreRow == nil)
                .onChange(of: runner.stepIndex) { proxy.scrollTo("dalt", anchor: .top) }
                .onChange(of: scoreRow) { _, row in follow(row, proxy) }
                .onChange(of: runner.rhythmPhase) { _, phase in
                    if phase != .idle { showScore(proxy) }
                }
                .onChange(of: runner.isPlaying) { _, playing in
                    // Quan s'escolta, el text va primer: no es fuig de sota l'alumne mentre el llegeix.
                    if playing, !isListenStep { showScore(proxy) }
                }
                .onChange(of: runner.goalIndex) { _, index in
                    if index > 0 { showScore(proxy) }
                }
            }
            // El pols, la velocitat i el que diu l'app queden fixos sobre el teclat: no es poden quedar tapats.
            VStack(alignment: .leading, spacing: 8) { stepStatus }
                .padding(.horizontal, 22)
                .padding(.vertical, 6)
                .frame(maxWidth: 640, alignment: .leading)
                .frame(maxWidth: .infinity)
                .background(Theme.paper)
            if showsKeyboard {
                touchKeyboard
                    .frame(height: 240)
            }
            footer
        }
    }

    /// De costat, amb partitura, el text del pas va a la columna dels botons i la partitura queda sola a l'esquerra.
    private var sideText: Bool { stepScore != nil }

    /// El text del pas a la columna estreta: una mica més petit, perquè hi càpiga sense haver de desplaçar.
    private var sideWords: some View {
        Text(stepString)
            .font(Theme.serif(.callout))
            .foregroundStyle(Theme.ink)
            .lineSpacing(1)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var stepString: String { Self.text(of: runner.step) }

    /// Els botons de la columna de costat: escoltar i continuar, l'un al costat de l'altre, perquè hi càpiga el text.
    @ViewBuilder
    private var sideButtons: some View {
        switch runner.step {
        case .listen:
            HStack(spacing: 8) { footerButtons }
        case .rhythm where !runner.awaitingVerdict && !(runner.selfChecked && runner.rhythmPhase == .idle):
            // «Comença» i «Salta aquest pas» en una sola fila.
            HStack(spacing: 10) { footerButtons }
        default:
            footerButtons
        }
    }

    /// Quan només es mira una partitura, el teclat no hi diu res i li pren el lloc: no surt.
    /// Quan es mira un dibuix (un símbol), un teclat buit sota no diu res: tampoc surt.
    private var showsKeyboard: Bool {
        if case .look(_, .staff) = runner.step { return false }
        if case .look(_, .symbol) = runner.step { return false }
        return true
    }

    /// El rengle que s'ha de veure mentre sona o es toca: el de la nota següent, perquè es pugui llegir abans de tocar-la.
    /// Nil si no sona res o si la partitura només té un rengle (apaïsat, també s'hi va: el text la deixa mig tapada).
    private var scoreRow: Int? {
        guard let score = stepScore else { return nil }
        let view = StaffView(score: score, wide: compact)
        guard view.rowCount > 1 || (compact && onScreen) else { return nil }
        let count = max(score.tones.count, 1)
        switch runner.step {
        case .look:
            return nil
        case .listen:
            // Durant el compte enrere i mentre sona el primer rengle, la pantalla no es mou: el text del pas, que explica
            // què s'ha d'escoltar, encara s'està llegint.
            guard runner.isPlaying, let sounding = runner.soundingIndex else { return nil }
            let row = view.row(of: min(sounding % count + 1, count - 1))
            return row == 0 ? nil : row
        case .play:
            return runner.goalIndex > 0 ? view.row(of: min(runner.goalIndex, count - 1)) : nil
        case .rhythm:
            guard runner.rhythmPhase != .idle else { return nil }
            // `rhythmIndex` ja és la nota que ve. Quan l'alumne s'escolta, no hi és: es mira el cop.
            if let index = runner.rhythmIndex { return view.row(of: index % count) }
            let length = score.tones.reduce(0) { $0 + $1.beats }
            let next = ((runner.rhythmBeat ?? -1) + 1).truncatingRemainder(dividingBy: max(length, 1))
            var start = 0.0
            for (index, tone) in score.tones.enumerated() {
                start += tone.beats
                if next < start - 0.001 { return view.row(of: index) }
            }
            return nil
        }
    }

    private func follow(_ row: Int?, _ proxy: ScrollViewProxy) {
        guard let row else { return }
        // El rengle a baix de tot: al primer, així el text del pas continua a la vista.
        withAnimation(.easeOut(duration: 0.3)) { proxy.scrollTo(StaffView.rowID(row), anchor: .bottom) }
    }

    private func showScore(_ proxy: ScrollViewProxy) {
        // Amb més d'un rengle, ja se'n cuida `follow`.
        guard scoreRow == nil else { return }
        withAnimation(.easeOut(duration: 0.3)) { proxy.scrollTo("partitura", anchor: .bottom) }
    }

    private var touchKeyboard: some View {
        KeyboardView(
            keyboard: stepKeyboard,
            target: stepTarget,
            sounding: runner.sounding,
            alsoTarget: stepTargetAlso,
            alsoSounding: runner.soundingAlso,
            fingerKeys: stepFingerKeys,
            onPress: { runner.keyPressed($0, at: $1) },
            onRelease: { runner.keyReleased($0) },
            fills: true,
            pages: isPlayStep,
            flash: runner.flash
        )
        .id(runner.stepIndex)
        .padding(.horizontal, 6)
        .padding(.top, 6)
    }

    // MARK: Peces d'un pas

    private var isListenStep: Bool {
        if case .listen = runner.step { return true }
        return false
    }

    /// Un pas en què toca l'alumne, amb pols o sense.
    private var isPlayStep: Bool {
        switch runner.step {
        case .play, .rhythm: return true
        default: return false
        }
    }

    private var stepKeyboard: Keyboard {
        switch runner.step {
        case .look(_, .keyboard(let keyboard)): return keyboard
        case .look: return .oneOctave
        case .listen(_, _, _, let keyboard, _): return keyboard
        case .play(_, _, _, let keyboard, _): return keyboard
        case .rhythm(_, _, _, _, let keyboard): return keyboard
        }
    }

    /// La partitura del pas, si n'hi ha.
    private var stepScore: Score? {
        if case .look(_, .staff(let score)) = runner.step { return score }
        return stepKeyboard.score
    }

    private var stepTarget: Int? {
        // Quan es llegeix sense noms, el teclat no diu quina tecla toca.
        if let score = stepScore, !score.names { return nil }
        if case .rhythm = runner.step { return runner.rhythmTarget }
        guard case .play(_, let goals, _, _, _) = runner.step, !runner.stepComplete else { return nil }
        return goals[min(runner.goalIndex, goals.count - 1)].key
    }

    /// La tecla de l'altra mà, quan cal tocar-ne dues alhora.
    private var stepTargetAlso: [Int] {
        if let score = stepScore, !score.names { return [] }
        if case .rhythm = runner.step { return runner.rhythmTargetAlso }
        return []
    }

    /// Les tecles on cal veure el dit: les que sonen, les que s'han de tocar ara o, abans de començar, les de la primera nota.
    /// Encara que el pas es llegeixi sense noms: el número diu el dit, no quina tecla toca.
    private var stepFingerKeys: Set<Int>? {
        guard let score = stepScore else { return nil }
        var keys = [runner.sounding, runner.rhythmTarget, stepTarget].compactMap { $0 } + runner.soundingAlso + runner.rhythmTargetAlso
        if keys.isEmpty, let first = score.tones.first(where: { !$0.rest }) {
            keys = [first.midi] + first.others.map(\.midi)
        }
        return Set(keys)
    }

    private var stepHeading: some View {
        HStack(spacing: 12) {
            switch runner.step {
            case .look: stepLabel("Mira", "eye")
            case .listen: stepLabel("Escolta", "ear")
            case .play: stepLabel("Toca", "pianokeys")
            case .rhythm: stepLabel("Toca a temps", "metronome")
            }
            stepStars
            Spacer(minLength: 0)
            GuideView(mood: guideMood, trigger: runner.flash?.serial ?? 0, beat: runner.count.map { _ in runner.countSerial }, size: compact ? 26 : 32)
        }
    }

    /// El personatge s'alegra amb cada tecla bona i fa «gairebé!» amb cada errada.
    private var guideMood: GuideMood {
        guard let flash = runner.flash else { return .idle }
        return flash.good ? .happy : .almost
    }

    /// Les estrelles del pas: les que s'acaben de guanyar, o si no, les millors d'abans.
    @ViewBuilder
    private var stepStars: some View {
        if let stars = runner.stars {
            FallingStars(stars: stars, size: 24)
                .accessibilityLabel("\(stars) estrelles")
                .accessibilityIdentifier("estrelles")
        } else if runner.step.scored {
            let best = progress.stars(lesson, runner.instrument, step: runner.stepIndex)
            if best > 0 {
                StarRow(stars: best, size: 15)
                    .accessibilityLabel("El teu millor: \(best) estrelles")
            }
        }
    }

    private var stepText: some View { bodyText(stepString) }

    /// Tot el que es llegeix d'un pas.
    @ViewBuilder
    private var stepWords: some View {
        stepHeading
        stepText
        stepChips
    }

    /// Les notes que cal tocar, una fitxa per a cadascuna.
    @ViewBuilder
    private var stepChips: some View {
        if let score = stepScore {
            staff(score)
        } else {
            noteChips
        }
    }

    /// La partitura, amb la nota que toca ara marcada.
    private func staff(_ score: Score) -> some View {
        let count = max(score.tones.count, 1)
        var current: Int?
        var done = 0
        var marks: [RhythmJudge.Mark] = []
        switch runner.step {
        case .look:
            break
        case .listen:
            current = runner.soundingIndex.map { $0 % count }
        case .play:
            done = runner.stepComplete ? count : runner.goalIndex
            current = runner.stepComplete ? nil : runner.goalIndex
        case .rhythm:
            // Si el ritme repeteix la partitura, s'ensenya la volta en què s'està.
            let position = runner.rhythmIndex ?? max(runner.marks.count - 1, 0)
            let lap = position / count
            marks = Array(runner.marks.dropFirst(lap * count).prefix(count))
            current = runner.rhythmPhase == .idle ? nil : runner.rhythmIndex.map { $0 % count }
        }
        var beat: Double?
        switch runner.step {
        case .rhythm, .listen: beat = runner.rhythmBeat
        default: break
        }
        return StaffView(score: score, current: current, done: done, marks: marks, beat: beat, spacing: score.grand ? (compact ? 6.5 : 9) : (compact ? 9 : 13), wide: compact)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var noteChips: some View {
        switch runner.step {
        case .play(_, let goals, _, _, _):
            if showsChips(goals) { goalChips(goals) }
        case .rhythm(_, let tones, _, _, _):
            rhythmChips(tones)
        default:
            EmptyView()
        }
    }

    private func showsChips(_ goals: [Goal]) -> Bool {
        goals.count > 1 || goals.first?.accept != .any
    }

    /// Quantes vegades falten i què ha sentit l'app.
    @ViewBuilder
    private var stepStatus: some View {
        switch runner.step {
        case .play(_, _, let rounds, _, _):
            if rounds > 1 { roundDots(rounds) }
            if onScreen { screenStatus } else { listeningRow }
        case .rhythm(_, _, _, let rounds, _):
            if compact && onScreen {
                // Apaïsat hi ha poca alçada: tot en una ratlla, i el missatge en lloc del rètol del pols.
                HStack(spacing: 14) {
                    pulseDots
                    if rounds > 1 { roundDots(rounds) }
                }
                speedPicker
                if runner.message.isEmpty {
                    Text(pulseText.isEmpty ? " " : pulseText)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.soft)
                } else {
                    screenStatus
                }
            } else if onScreen {
                // Dret, el rètol del pols va a sota: al costat de la velocitat no hi cap.
                if rounds > 1 { roundDots(rounds) }
                HStack {
                    pulseDots
                    Spacer(minLength: 8)
                    speedPicker
                }
                if runner.message.isEmpty {
                    pulseLine
                } else {
                    screenStatus
                }
            } else {
                if rounds > 1 { roundDots(rounds) }
                HStack {
                    pulseRow
                    Spacer(minLength: 8)
                    speedPicker
                }
                listeningRow
            }
        case .listen(_, _, _, _, let pulse):
            if onScreen && !compact {
                HStack {
                    if pulse { pulseDots }
                    Spacer(minLength: 8)
                    speedPicker
                }
                if pulse { pulseLine }
            } else if onScreen {
                // Apaïsat, en una sola ratlla no hi cap: la columna es desborda i tapa la partitura.
                if pulse { pulseDots }
                speedPicker
            } else {
                HStack {
                    if pulse { pulseRow }
                    Spacer(minLength: 8)
                    speedPicker
                }
            }
        case .look:
            EmptyView()
        }
    }

    /// Tria de velocitat: el pols i els exemples poden anar més a poc a poc.
    private var speedPicker: some View {
        let busy = runner.rhythmPhase != .idle || runner.isPlaying
        return HStack(spacing: 6) {
            ForEach(LessonRunner.Speed.allCases) { speed in
                let chosen = runner.speed == speed
                Button {
                    runner.speed = speed
                } label: {
                    Text(speed.label)
                        .font(.subheadline.weight(chosen ? .bold : .medium))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(chosen ? Theme.card : Theme.ink)
                        .padding(.horizontal, compact ? 8 : 11)
                        .padding(.vertical, compact ? 4 : 6)
                        .background(chosen ? Theme.ink : Theme.card, in: Capsule())
                        .overlay(Capsule().stroke(Theme.line, lineWidth: chosen ? 0 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
                .accessibilityIdentifier("velocitat-\(speed.label)")
            }
        }
        .disabled(busy)
        .opacity(busy ? 0.5 : 1)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Velocitat")
    }

    /// Els cops del compàs (quatre o tres); s'encén el que sona.
    private var pulseRow: some View {
        HStack(spacing: 10) {
            pulseDots
            Text(pulseText)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.soft)
                .padding(.leading, 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pulseText.isEmpty ? "Pols" : pulseText)
        .accessibilityIdentifier("pols")
    }

    /// El rètol del pols en una ratlla a part; buit, guarda el lloc perquè res no salti.
    private var pulseLine: some View {
        Text(pulseText.isEmpty ? " " : pulseText)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.soft)
            .accessibilityLabel(pulseText.isEmpty ? "Pols" : pulseText)
            .accessibilityIdentifier("pols")
    }

    private var pulseDots: some View {
        HStack(spacing: 10) {
            ForEach(1...runner.meter, id: \.self) { beat in
                Circle()
                    .fill(runner.count == beat ? (beat == 1 ? Theme.terra : Theme.brass) : Theme.line)
                    .frame(width: compact ? 16 : 22, height: compact ? 16 : 22)
                    .scaleEffect(runner.count == beat ? 1.25 : 1)
                    .animation(.easeOut(duration: 0.12), value: runner.count)
            }
        }
        .accessibilityHidden(true)
    }

    private var pulseText: String {
        switch runner.rhythmPhase {
        case .countIn: return runner.meter == 3 ? "Escolta els tres cops" : "Escolta els quatre cops"
        case .playing: return "Ara tu"
        case .idle: return runner.isPlaying && runner.sounding == nil && runner.count != nil ? (runner.meter == 3 ? "Tres cops abans" : "Quatre cops abans") : ""
        }
    }

    /// Cada nota amb el seu nom i, a sota, quants cops dura.
    private func rhythmChips(_ tones: [Tone]) -> some View {
        let small = compact && onScreen
        return Flow(spacing: 6) {
            ForEach(Array(tones.enumerated()), id: \.offset) { index, tone in
                let mark = index < runner.marks.count ? runner.marks[index] : .pending
                let start = tones.prefix(index).reduce(0) { $0 + $1.beats }
                let now = runner.rhythmBeat.map { $0 >= start && $0 < start + tone.written } ?? false
                VStack(spacing: 1) {
                    Text(tone.rest ? "–" : tone.name)
                        .font(Theme.serif(small ? .body : .title3, weight: .semibold))
                    Text(beatsLabel(tone.written))
                        .font(.caption2.weight(.semibold))
                        .opacity(0.75)
                }
                .frame(minWidth: (small ? 30 : 38) * max(0.75, min(CGFloat(tone.written), 2.6)))
                .padding(.horizontal, small ? 5 : 7)
                .padding(.vertical, small ? 3 : 6)
                .foregroundStyle(mark == .pending ? (tone.rest ? Theme.soft : Theme.ink) : Theme.card)
                .background(chipFill(mark), in: RoundedRectangle(cornerRadius: 12))
                // La vora gruixuda diu per on va el pols: mentre hi és, aquesta nota encara dura.
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(now ? Theme.brass : Theme.line, lineWidth: now ? 3 : (mark == .pending ? 1 : 0)))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ritme: " + tones.map { ($0.rest ? "silenci" : $0.name) + " " + beatsLabel($0.written) }.joined(separator: ", "))
    }

    private func chipFill(_ mark: RhythmJudge.Mark) -> Color {
        switch mark {
        case .pending: return Theme.card
        case .hit: return Theme.sage
        case .wrong, .missed: return Theme.terra
        }
    }

    private func beatsLabel(_ beats: Double) -> String {
        if beats == 0.5 { return "½" }
        if beats == 1.5 { return "1½" }
        return String(Int(beats))
    }

    @ViewBuilder
    private var stepPicture: some View {
        switch runner.step {
        case .look(_, .symbol(let name)):
            symbolPicture(name)
        case .look(_, .staff):
            // La partitura ja surt amb el text. Apaïsat, al costat hi va el teclat.
            if compact { KeyboardView(keyboard: .oneOctave) }
        default:
            KeyboardView(keyboard: stepKeyboard, target: stepTarget, sounding: runner.sounding, alsoTarget: stepTargetAlso, alsoSounding: runner.soundingAlso, fingerKeys: stepFingerKeys, flash: runner.flash)
        }
    }

    private func stepLabel(_ title: String, _ symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.bold))
            .textCase(.uppercase)
            .kerning(1.2)
            .foregroundStyle(Theme.level(lesson.level))
    }

    private func bodyText(_ text: String) -> some View {
        Text(text)
            .font(Theme.serif(compact && onScreen ? .title3 : .title2))
            .foregroundStyle(Theme.ink)
            .lineSpacing(compact && onScreen ? 3 : 5)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func symbolPicture(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 92))
            .foregroundStyle(Theme.level(lesson.level))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 26)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .accessibilityHidden(true)
    }

    private func goalChips(_ goals: [Goal]) -> some View {
        Flow(spacing: 7) {
            ForEach(Array(goals.enumerated()), id: \.offset) { index, goal in
                let done = index < runner.goalIndex || runner.stepComplete
                let current = index == runner.goalIndex && !runner.stepComplete
                Text(goal.label)
                    .font(Theme.serif(compact && onScreen ? .body : .title3, weight: .semibold))
                    .padding(.horizontal, compact && onScreen ? 10 : 13)
                    .padding(.vertical, compact && onScreen ? 5 : 8)
                    .foregroundStyle(done ? Theme.card : Theme.ink)
                    .background(done ? Theme.sage : (current ? Theme.brass.opacity(0.35) : Theme.card), in: Capsule())
                    .overlay(Capsule().stroke(current ? Theme.brass : Theme.line, lineWidth: current ? 2 : 1))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Notes: " + goals.map(\.label).joined(separator: ", "))
    }

    private func roundDots(_ rounds: Int) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<rounds, id: \.self) { index in
                Circle()
                    .fill(index < runner.round ? Theme.sage : Theme.line)
                    .frame(width: 14, height: 14)
            }
            Text("\(runner.round) de \(rounds)")
                .font(.subheadline)
                .foregroundStyle(Theme.soft)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(runner.round) de \(rounds) vegades")
    }

    /// A la pantalla no cal micròfon: només es diu com va.
    @ViewBuilder
    private var screenStatus: some View {
        if !runner.message.isEmpty {
            Label(runner.message, systemImage: runner.mood == .wrong ? "arrow.uturn.backward" : "checkmark")
                .font(.body.weight(.medium))
                .foregroundStyle(runner.mood == .wrong ? Theme.terra : Theme.sage)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("estat")
        }
    }

    @ViewBuilder
    private var listeningRow: some View {
        if runner.usesMicrophone, audio.micState == .denied {
            VStack(alignment: .leading, spacing: 12) {
                Text("Clau no té permís per fer servir el micròfon i no et pot sentir. L'hi pots donar a Configuració, o continuar sense que t'escolti.")
                    .font(.body)
                    .foregroundStyle(Theme.ink)
                Button("Obre Configuració") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.terra)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        } else {
            HStack(spacing: 14) {
                Image(systemName: runner.stepComplete ? "checkmark.circle.fill" : (runner.cable ? "cable.connector" : (runner.selfChecked ? "ear" : "mic.fill")))
                    .font(.title2)
                    .foregroundStyle(runner.stepComplete ? Theme.sage : Theme.ink)
                VStack(alignment: .leading, spacing: 7) {
                    Text(listeningText)
                        .font(.body.weight(.medium))
                        .foregroundStyle(runner.mood == .wrong ? Theme.terra : Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    // El mesurador del micròfon només hi és quan el micròfon escolta.
                    if runner.usesMicrophone, !runner.selfChecked {
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.line)
                                Capsule().fill(Theme.sage)
                                    .frame(width: geometry.size.width * CGFloat(audio.level))
                            }
                        }
                        .frame(height: 6)
                        .animation(.linear(duration: 0.08), value: audio.level)
                        .accessibilityHidden(true)
                    }
                }
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var listeningText: String {
        if !runner.message.isEmpty { return runner.message }
        if runner.selfChecked {
            let together = runner.startsTogether
            if runner.awaitingVerdict {
                return together ? "Ha sonat com l'exemple, amb les dues mans alhora i a temps?"
                    : "Ha sonat com l'exemple, a temps i amb la nota de sota aguantada?"
            }
            switch runner.rhythmPhase {
            case .idle:
                return together ? "Amb més d'una nota alhora el micròfon no et pot corregir. Toca amb el pols, escolta't i digues-me tu com ha anat."
                    : "Mentre la nota de sota encara sona, el micròfon no et pot corregir. Toca amb el pols, escolta't i digues-me tu com ha anat."
            case .countIn: return runner.meter == 3 ? "Encara no. Escolta els tres cops." : "Encara no. Escolta els quatre cops."
            case .playing: return "Toca i escolta't."
            }
        }
        let hearing = runner.cable ? "Piano connectat per cable." : "T'escolto."
        if case .rhythm = runner.step {
            switch runner.rhythmPhase {
            case .idle: return runner.cable ? "Piano connectat per cable. Prem «Comença» quan estiguis a punt." : "Prem «Comença» quan estiguis a punt."
            case .countIn: return runner.meter == 3 ? "Encara no. Escolta els tres cops." : "Encara no. Escolta els quatre cops."
            case .playing: return hearing
            }
        }
        return runner.goalIndex == 0 && runner.round == 0 ? hearing + " Quan vulguis." : hearing
    }

    // MARK: Peu

    @ViewBuilder
    private var footerButtons: some View {
        switch runner.step {
        case .look:
            Button("Continua") { runner.advance() }
                .buttonStyle(PrimaryButton())
        case .listen:
            Button {
                runner.playExample()
            } label: {
                Label(runner.isPlaying ? "Sonant…" : "Torna-ho a escoltar", systemImage: "play.fill")
                    .labelStyle(headerInColumn ? AnyLabelStyle(.iconOnly) : AnyLabelStyle(.titleAndIcon))
            }
            .buttonStyle(SecondaryButton())
            .frame(maxWidth: headerInColumn ? 64 : .infinity)
            .disabled(runner.isPlaying)
            Button(nextIsPlay ? "Ara jo" : "Continua") { runner.advance() }
                .buttonStyle(PrimaryButton())
        case .play:
            if !runner.stepComplete {
                Button(onScreen ? "Salta aquest pas" : "Continua sense comprovar") { runner.skip() }
                    .font(headerInColumn ? .subheadline : .body)
                    .foregroundStyle(Theme.soft)
                    .frame(minHeight: headerInColumn ? 32 : 44)
            }
        case .rhythm:
            if runner.awaitingVerdict {
                // L'app no ha pogut comprovar-ho: ho diu l'alumne.
                Button("Sí, ha sortit bé") { runner.selfVerdict(true) }
                    .buttonStyle(PrimaryButton())
                    .disabled(runner.isPlaying)
                    .accessibilityIdentifier("ha-sortit-be")
                Button("Encara no") { runner.selfVerdict(false) }
                    .buttonStyle(SecondaryButton())
                    .disabled(runner.isPlaying)
                Button {
                    runner.playExample()
                } label: {
                    Label(runner.isPlaying ? "Sonant…" : "Escolta l'exemple", systemImage: "play.fill")
                }
                .font(.body)
                .foregroundStyle(Theme.soft)
                .frame(minHeight: 44)
                .disabled(runner.isPlaying)
            } else if !runner.stepComplete {
                Button {
                    runner.startRhythm()
                } label: {
                    Label(rhythmButtonText, systemImage: "metronome")
                }
                .buttonStyle(PrimaryButton())
                .disabled(runner.rhythmPhase != .idle || runner.isPlaying)
                if runner.selfChecked, runner.rhythmPhase == .idle {
                    Button {
                        runner.playExample()
                    } label: {
                        Label(runner.isPlaying ? "Sonant…" : "Escolta l'exemple", systemImage: "play.fill")
                    }
                    .buttonStyle(SecondaryButton())
                    .disabled(runner.isPlaying)
                }
                // De costat, al costat de «Comença», només «Salta»: si no, el botó gran queda tallat.
                Button(headerInColumn ? "Salta" : (onScreen ? "Salta aquest pas" : "Continua sense comprovar")) { runner.skip() }
                    .font(headerInColumn ? .subheadline : .body)
                    .foregroundStyle(Theme.soft)
                    .frame(minHeight: headerInColumn ? 32 : 44)
                    .fixedSize()
                    .accessibilityLabel(onScreen ? "Salta aquest pas" : "Continua sense comprovar")
            }
        }
    }

    private var rhythmButtonText: String {
        if runner.rhythmPhase != .idle || runner.isPlaying { return "Sonant…" }
        return runner.mood == .wrong ? "Torna-hi" : "Comença"
    }

    private var footer: some View {
        let layout = compact ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 10))
        return layout { footerButtons }
            .padding(.horizontal, 22)
            .padding(.top, compact ? 4 : 10)
            .padding(.bottom, compact ? 6 : 14)
            .frame(maxWidth: compact ? 900 : 640)
            .frame(maxWidth: .infinity)
            .background(Theme.paper)
    }

    private var nextIsPlay: Bool {
        let next = runner.stepIndex + 1
        guard next < runner.steps.count else { return false }
        switch runner.steps[next] {
        case .play, .rhythm: return true
        default: return false
        }
    }

    // MARK: Final

    /// Només es diu que s'ha tocat la peça si no s'ha saltat cap pas.
    private var finishedTitle: String {
        guard lesson.isPiece, runner.skipped == 0 else { return runner.skipped > 0 ? "Lliçó recorreguda." : "Lliçó acabada." }
        return lesson.number == 8 ? "Has tocat la teva primera peça." : "Has tocat la peça sencera."
    }

    private var finishedView: some View {
        let next = Course.lesson(after: lesson)
        return VStack(spacing: compact ? 10 : 22) {
            Spacer()
            // Apaïsat, la lliçó que ve va al costat: a sota no hi cabria.
            let parts = compact ? AnyLayout(HStackLayout(spacing: 28)) : AnyLayout(VStackLayout(spacing: 22))
            parts {
                VStack(spacing: compact ? 8 : 22) {
                    // El personatge balla.
                    GuideView(mood: .dance, size: compact ? 34 : 64)
                    Text(finishedTitle)
                        .font(Theme.serif(compact ? .title2 : .largeTitle, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    Text(lesson.title)
                        .font(Theme.serif(.title3))
                        .foregroundStyle(Theme.soft)
                        .multilineTextAlignment(.center)
                    lessonStars(lesson)
                    if runner.skipped > 0 {
                        Text(runner.skipped == 1
                             ? "Un pas l'has saltat sense comprovar. Quan puguis, torna-hi."
                             : "\(runner.skipped) passos els has saltat sense comprovar. Quan puguis, torna-hi.")
                            .font(compact ? .subheadline : .body)
                            .foregroundStyle(Theme.soft)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                if let next { nextCard(next) }
            }
            Spacer()
            let layout = compact ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 10))
            layout {
                if let next {
                    Button("Torna al curs", action: onClose)
                        .buttonStyle(SecondaryButton())
                    Button(store.isUnlocked(next) ? "Comença la següent" : "Desbloqueja el nivell \(next.level)") { onNext(next) }
                        .buttonStyle(PrimaryButton())
                } else {
                    Button("Torna al curs", action: onClose)
                        .buttonStyle(PrimaryButton())
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 14)
        .frame(maxWidth: compact ? 900 : 640)
        .frame(maxWidth: .infinity)
        .overlay { Confetti(colors: (1...5).map(Theme.level) + [Theme.brass]) }
    }

    /// Les estrelles de tota una lliçó: «★ 12 de 30».
    @ViewBuilder
    private func lessonStars(_ l: Lesson) -> some View {
        let stars = progress.stars(l, runner.instrument)
        if stars.max > 0 {
            HStack(spacing: 6) {
                Image(systemName: "star.fill").foregroundStyle(Theme.brass)
                Text("\(stars.got) de \(stars.max)").foregroundStyle(Theme.ink)
            }
            .font((compact ? Font.title3 : .title2).weight(.semibold))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(stars.got) estrelles de \(stars.max)")
            .accessibilityIdentifier("estrelles-llico")
        }
    }

    /// La lliçó que ve: què s'hi aprèn i quant costarà, perquè se sàpiga abans de començar-la.
    private func nextCard(_ next: Lesson) -> some View {
        goalCard(next, heading: "LA SEGÜENT · LLIÇÓ \(next.number)")
            .accessibilityIdentifier("seguent")
    }

    /// L'objectiu, l'esforç i la durada d'una lliçó: a l'inici d'aquesta i, de la següent, al final.
    private func goalCard(_ l: Lesson, heading: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 6) {
            if let heading {
                Text(heading)
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(Theme.brassDark)
                Text(l.title)
                    .font(Theme.serif(.title3, weight: .semibold))
                    .foregroundStyle(Theme.ink)
            }
            (Text("Objectiu: ").fontWeight(.semibold).foregroundColor(Theme.ink) + Text(l.goal).foregroundColor(Theme.soft))
            HStack(spacing: 8) {
                Text("Esforç:")
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.ink)
                EffortDots(effort: l.effort)
                Text(l.effort.word)
                    .foregroundStyle(Theme.soft)
            }
            (Text("Durada: ").fontWeight(.semibold).foregroundColor(Theme.ink)
             + Text("\(l.steps(for: runner.instrument).count) passos · uns \(l.minutes) minuts").foregroundColor(Theme.soft))
            let stars = progress.stars(l, runner.instrument)
            if stars.max > 0 {
                HStack(spacing: 6) {
                    Text("Estrelles:")
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.ink)
                    Image(systemName: stars.got > 0 ? "star.fill" : "star")
                        .foregroundStyle(Theme.brass)
                    Text("\(stars.got) de \(stars.max)")
                        .foregroundStyle(Theme.soft)
                }
            }
        }
        .font(compact ? .subheadline : .body)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(compact ? 14 : 18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    // MARK: Inici

    /// Abans del primer pas: què s'hi aprèn i quant costarà, perquè se sàpiga a què s'enfronta des del principi.
    private var introView: some View {
        let stage = Course.stages.first { $0.lessons.contains { $0.id == lesson.id } }
        return VStack(spacing: 0) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: compact ? 36 : 44)
                }
                .accessibilityLabel("Tanca la lliçó")
                Spacer()
            }
            .padding(.horizontal, 14)
            VStack(spacing: compact ? 10 : 22) {
                Spacer()
                // Apaïsat, l'objectiu i l'esforç van al costat.
                let parts = compact ? AnyLayout(HStackLayout(spacing: 28)) : AnyLayout(VStackLayout(spacing: 22))
                parts {
                    VStack(spacing: compact ? 6 : 10) {
                        // El personatge saluda.
                        GuideView(mood: .hello, size: compact ? 30 : 52)
                        Text(lesson.isPiece ? "LLIÇÓ \(lesson.number) · PEÇA" : "LLIÇÓ \(lesson.number)")
                            .font(.footnote.weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(Theme.brassDark)
                        Text(lesson.title)
                            .font(Theme.serif(compact ? .title : .largeTitle, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                        if let stage {
                            Text("Etapa \(stage.id) · \(stage.title)")
                                .font(Theme.serif(.title3))
                                .foregroundStyle(Theme.soft)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    goalCard(lesson)
                        .accessibilityIdentifier("inici")
                }
                Spacer()
                let layout = compact ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 10))
                layout {
                    Button("Torna al curs", action: onClose)
                        .buttonStyle(SecondaryButton())
                    Button("Comença", action: start)
                        .buttonStyle(PrimaryButton())
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 14)
            .frame(maxWidth: compact ? 900 : 640)
            .frame(maxWidth: .infinity)
        }
    }
}

/// Quant costa una lliçó, amb tres punts: un, dos o tres de plens.
/// Les estrelles que s'acaben de guanyar: cauen d'una en una i reboten. Amb «Reduir el moviment», només apareixen.
struct FallingStars: View {
    let stars: Int
    var size: CGFloat = 24
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: size * 0.2) {
            ForEach(1...3, id: \.self) { star in
                let full = star <= stars
                Image(systemName: full ? "star.fill" : "star")
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(full ? Theme.brass : Theme.line)
                    .scaleEffect(shown || !full || reduceMotion ? 1 : 0.2)
                    .offset(y: shown || !full || reduceMotion ? 0 : -size * 1.3)
                    .rotationEffect(.degrees(shown || !full || reduceMotion ? 0 : -60))
                    .opacity(shown || !full ? 1 : 0)
                    .animation(reduceMotion ? .easeIn(duration: 0.2).delay(Double(star - 1) * 0.15)
                               : .spring(response: 0.38, dampingFraction: 0.5).delay(Double(star - 1) * 0.2), value: shown)
            }
        }
        .onAppear { shown = true }
    }
}

/// Confeti que cau dels colors dels nivells quan s'acaba una lliçó. No es pot tocar, i amb «Reduir el moviment» no hi és.
struct Confetti: View {
    let colors: [Color]
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Piece {
        let x: Double, delay: Double, speed: Double, sway: Double, spin: Double, size: Double, color: Int, round: Bool
    }
    private let pieces: [Piece] = (0..<70).map { _ in
        Piece(x: .random(in: 0...1), delay: .random(in: 0...0.6), speed: .random(in: 0.35...0.6), sway: .random(in: 8...26),
              spin: .random(in: 2...7), size: .random(in: 6...11), color: .random(in: 0..<6), round: .random())
    }
    private let duration = 3.2

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                Canvas { context, size in
                    guard t < duration + 0.8 else { return }
                    for piece in pieces {
                        let age = t - piece.delay
                        guard age > 0 else { continue }
                        let y = -20 + age * piece.speed * size.height
                        guard y < size.height + 20 else { continue }
                        let x = piece.x * size.width + sin(age * 3 + piece.x * 10) * piece.sway
                        let fade = max(0, min(1, (duration - age) / 0.6))
                        var c = context
                        c.opacity = fade
                        c.translateBy(x: x, y: y)
                        c.rotate(by: .radians(age * piece.spin))
                        let rect = CGRect(x: -piece.size / 2, y: -piece.size / 4, width: piece.size, height: piece.round ? piece.size : piece.size / 2)
                        let path = piece.round ? Path(ellipseIn: rect) : Path(rect)
                        c.fill(path, with: .color(colors[piece.color % colors.count]))
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { start = Date() }
        }
    }
}

/// Tres estrelles, plenes les guanyades.
struct StarRow: View {
    let stars: Int
    var size: CGFloat = 15

    var body: some View {
        HStack(spacing: size * 0.2) {
            ForEach(1...3, id: \.self) { star in
                Image(systemName: star <= stars ? "star.fill" : "star")
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(star <= stars ? Theme.brass : Theme.line)
            }
        }
    }
}

struct EffortDots: View {
    let effort: Effort

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...3, id: \.self) { dot in
                Circle()
                    .fill(dot <= effort.rawValue ? Theme.brass : Theme.line)
                    .frame(width: 9, height: 9)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Quan el que hi ha dins d'un `ScrollView` no hi cap, una ombra i una fletxa a baix diuen que n'hi ha més:
/// si no, un rengle tallat sembla un error de dibuix. Mentre la pantalla segueix la partitura, no surt.
private struct MoreBelow: ViewModifier {
    let active: Bool
    /// En una capsa petita (el text de costat), l'ombra és baixa: si no, tapa el poc text que s'hi veu.
    var small = false
    @State private var more = false

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    let end = geometry.contentSize.height + geometry.contentInsets.bottom - geometry.containerSize.height
                    return end - geometry.contentOffset.y > 12
                } action: { _, now in
                    withAnimation(.easeOut(duration: 0.2)) { more = now }
                }
                .overlay(alignment: .bottom) {
                    if more && active {
                        ZStack(alignment: .bottom) {
                            LinearGradient(colors: [Theme.paper.opacity(0), Theme.paper], startPoint: .top, endPoint: .bottom)
                                .frame(height: small ? 14 : 34)
                            // A la capsa petita, la fletxa tapava una ratlla: només l'ombra.
                            if !small {
                                Image(systemName: "chevron.compact.down")
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(Theme.soft)
                                    .padding(.bottom, 2)
                            }
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                    }
                }
        } else {
            content
        }
    }
}

private extension View {
    func moreBelow(_ active: Bool, small: Bool = false) -> some View { modifier(MoreBelow(active: active, small: small)) }
}

/// Una manera de mostrar una etiqueta triada mentre s'executa: amb el text o només la icona.
private struct AnyLabelStyle: LabelStyle {
    private let make: (Configuration) -> AnyView
    init<Style: LabelStyle>(_ style: Style) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}
