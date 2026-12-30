import SwiftUI

struct CourseView: View {
    @EnvironmentObject private var progress: LessonProgress
    @State private var open: Lesson?
    @EnvironmentObject private var store: Store
    /// La finestra de compra (amb la barrera per a adults al davant).
    @State private var purchase: PurchaseRequest?
    /// Una compra que s'ha d'obrir quan s'acabi de tancar la lliçó (en acabar l'última lliçó gratuïta).
    @State private var purchaseAfterLesson: PurchaseRequest?
    @EnvironmentObject private var midi: MIDIInput
    @AppStorage(Instrument.storageKey) private var instrumentName = Instrument.screen.rawValue
    /// La llista ja ha baixat més enllà de l'índex: surt el botó per tornar-hi.
    @State private var belowIndex = false
    /// Una etapa on s'ha de baixar en obrir (només a les captures).
    @State private var pendingStage: Int?

    private var instrument: Instrument { Instrument(rawValue: instrumentName) ?? .screen }

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    title
                    if let next = progress.next { continueCard(next) }
                    index(scroller).id(Self.indexID)
                    instrumentPicker
                    ForEach(Course.levels) { level in
                        levelHeader(level)
                        ForEach(Course.stages.filter { level.stages.contains($0.id) }) { stage in
                            stageSection(stage, scroller).id(stage.id)
                        }
                    }
                    if !Course.upcoming.isEmpty { upcomingSection }
                    restoreLink
                    privacyNote
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .scrolledPast(600, into: $belowIndex)
            .task(id: pendingStage) {
                guard let stage = pendingStage else { return }
                try? await Task.sleep(for: .milliseconds(500))
                scroller.scrollTo(stage, anchor: .top)
            }
            // Un botó fix per tornar a l'índex des de qualsevol lloc de la llista.
            .overlay(alignment: .bottomTrailing) {
                if belowIndex {
                    Button {
                        withAnimation { scroller.scrollTo(Self.indexID, anchor: .top) }
                    } label: {
                        Label("Índex", systemImage: "arrow.up")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.card)
                            .padding(.horizontal, 18)
                            .frame(minHeight: 48)
                            .background(Theme.ink, in: Capsule())
                            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 20)
                    .padding(.bottom, 16)
                    .transition(.opacity)
                    .accessibilityLabel("Torna a l'índex")
                }
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        #if DEBUG
        // Les captures d'iPad al Mac, sense proves automàtiques: «-obre 24» obre aquesta lliçó, i «-etapa 1» baixa fins
        // al mapa d'aquesta etapa.
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            func value(_ name: String) -> Int? {
                guard ClauApp.isTest, let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
                return Int(args[i + 1])
            }
            if let n = value("-obre"), let lesson = Course.allLessons.first(where: { $0.number == n }) { start(lesson) }
            if let stage = value("-etapa") { pendingStage = stage }
        }
        #endif
        // Qui endolla un piano el vol tocar: es tria sol.
        .onChange(of: midi.connected) { _, on in
            if on { instrumentName = Instrument.real.rawValue }
        }
        .fullScreenCover(item: $open, onDismiss: {
            if let request = purchaseAfterLesson {
                purchaseAfterLesson = nil
                purchase = request
            }
        }) { lesson in
            // Una lliçó d'un nivell que no s'ha desbloquejat no s'obre mai, vingui d'on vingui.
            if store.isUnlocked(lesson) {
                LessonView(lesson: lesson, instrument: instrument, onClose: { open = nil }, onNext: { next in
                    if store.isUnlocked(next) {
                        open = next
                    } else {
                        purchaseAfterLesson = .level(next.level)
                        open = nil
                    }
                })
                .id(lesson.id)
                .environmentObject(store)
            } else {
                Color.clear.onAppear { open = nil }
            }
        }
        .sheet(item: $purchase) { request in
            PurchaseView(request: request, onDone: { purchase = nil })
                .environmentObject(store)
        }
    }

    /// L'única porta per obrir una lliçó: si el seu nivell no està desbloquejat, obre la finestra de compra.
    private func start(_ lesson: Lesson) {
        if store.isUnlocked(lesson) {
            open = lesson
        } else {
            purchase = .level(lesson.level)
        }
    }

    /// Restaurar compres, a baix de tot del curs (amb la barrera per a adults).
    private var restoreLink: some View {
        Button {
            purchase = .restore
        } label: {
            Label("Restaura les compres", systemImage: "arrow.clockwise")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("restaura-compres-curs")
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Clau")
                .font(.system(size: 52, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.ink)
            Text("Piano des de zero, una cosa cada vegada.")
                .font(Theme.serif(.title3))
                .foregroundStyle(Theme.soft)
        }
    }

    /// Amb què es toca: el teclat de la pantalla o un piano de debò.
    private var instrumentPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Amb què toques?")
                .font(Theme.serif(.title3, weight: .semibold))
                .foregroundStyle(Theme.ink)
            HStack(spacing: 10) {
                instrumentOption(.screen, title: "La pantalla", symbol: "iphone")
                instrumentOption(.real, title: "Un piano", symbol: "pianokeys")
            }
            if midi.connected {
                // Es veu triï el que triï: així se sap si el cable funciona.
                Label("Piano connectat per cable" + (midi.name.map { ": \($0)" } ?? ""), systemImage: "cable.connector")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.sage)
                    .accessibilityIdentifier("piano-connectat")
            }
            Text(instrument == .screen
                 ? (midi.connected
                    ? "Ara toques al teclat dibuixat. Per tocar amb el piano, tria «Un piano»."
                    : "Toques al teclat dibuixat. Amb el telèfon de costat, les tecles són gairebé tan amples com les d'un piano.")
                 : (midi.connected
                    ? "Clau sap exactament quines tecles toques, també quan en toques dues alhora."
                    : "Posa el telèfon al faristol, amb el volum alt. Clau t'escolta amb el micròfon mentre toques. Si tens un piano digital, el pots connectar amb un cable."))
                .font(.body)
                .lineSpacing(3)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private func instrumentOption(_ option: Instrument, title: String, symbol: String) -> some View {
        let selected = instrument == option
        return Button {
            instrumentName = option.rawValue
        } label: {
            Label(title, systemImage: symbol)
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(selected ? Theme.card : Theme.ink)
                .background(selected ? Theme.ink : Theme.paper, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(selected ? 0 : 0.3), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func continueCard(_ lesson: Lesson) -> some View {
        let locked = !store.isUnlocked(lesson)
        return Button {
            start(lesson)
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(locked ? "Desbloqueja el nivell \(lesson.level)" : progress.done.isEmpty ? "Comença" : "Continua")
                        .font(.subheadline.weight(.bold))
                        .textCase(.uppercase)
                        .kerning(1.2)
                        .opacity(0.75)
                    Text("\(lesson.number). \(lesson.title)")
                        .font(Theme.serif(.title2, weight: .semibold))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: locked ? "lock.fill" : "play.fill").font(.title2)
            }
            .foregroundStyle(Theme.card)
            .padding(20)
            .background(Theme.level(lesson.level), in: RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("continua")
    }

    private static let indexID = "index"

    /// El color de cada nivell: verd, taronja, blau, lila i vermell (Theme.level).
    private func color(of level: Level) -> Color { Theme.level(level.number) }

    private func levelIcon(_ level: Level, size: CGFloat) -> some View {
        Image(systemName: level.symbol)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(Theme.card)
            .frame(width: size, height: size)
            .background(color(of: level), in: Circle())
            .accessibilityHidden(true)
    }

    /// L'índex: les etapes agrupades per nivell de dificultat. Tocant-ne una, la llista hi baixa.
    private func index(_ scroller: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Índex")
                    .font(Theme.serif(.title3, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("Lliçons").font(.subheadline).foregroundStyle(Theme.soft)
            }
            // Els nivells l'un al costat de l'altre: es passa d'un a l'altre lliscant de costat.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(Course.levels) { level in
                        levelCard(level, scroller)
                            .containerRelativeFrame(.horizontal) { width, _ in min(width * 0.84, 290) }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }

    /// Un nivell de l'índex: el títol i les seves etapes, en una targeta.
    private func levelCard(_ level: Level, _ scroller: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                levelIcon(level, size: 30)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Nivell \(level.number)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.soft)
                    Text(level.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                }
            }
            .padding(.bottom, 6)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(Course.stages.filter { level.stages.contains($0.id) }) { stage in
                indexRow(stage, scroller)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(color(of: level).opacity(0.5), lineWidth: 1.5))
    }

    private func indexRow(_ stage: Stage, _ scroller: ScrollViewProxy) -> some View {
        let done = stage.lessons.filter(progress.isDone).count
        let first = stage.lessons.first?.number ?? 0, last = stage.lessons.last?.number ?? 0
        return Button {
            withAnimation { scroller.scrollTo(stage.id, anchor: .top) }
        } label: {
            // Una sola ratlla per etapa, perquè l'índex sencer càpiga gairebé en una pantalla.
            HStack(spacing: 8) {
                Text(stage.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if done == stage.lessons.count {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.sage)
                } else if done > 0 {
                    Text("\(done)/\(stage.lessons.count)").font(.subheadline).foregroundStyle(Theme.soft)
                }
                Text("\(first)–\(last)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.soft)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.soft)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Etapa \(stage.id), \(stage.title), lliçons \(first) a \(last)\(done == stage.lessons.count ? ", feta" : done > 0 ? ", \(done) de \(stage.lessons.count) fetes" : "")")
    }

    /// El títol de cada nivell, damunt de les seves etapes.
    @ViewBuilder
    private func levelHeader(_ level: Level) -> some View {
        HStack(spacing: 12) {
            levelIcon(level, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Nivell \(level.number) · \(level.title)")
                    .font(Theme.serif(.title, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(level.summary)
                    .font(.subheadline)
                    .foregroundStyle(Theme.soft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 10)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        if !store.isUnlocked(level: level.number) { unlockBanner(level) }
    }

    /// Damunt de cada nivell de pagament que encara no s'ha comprat: què és i el botó per desbloquejar-lo.
    private func unlockBanner(_ level: Level) -> some View {
        Button {
            purchase = .level(level.number)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock.fill").font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Desbloqueja el nivell \(level.number)")
                        .font(.headline)
                    Text("Compra única" + (store.price(for: level.number).map { " · \($0)" } ?? "") + ". Les lliçons es veuen, però s'obren quan el desbloqueges.")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
            }
            .foregroundStyle(Theme.card)
            .padding(16)
            .background(Theme.level(level.number), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("desbloqueja-nivell-\(level.number)")
    }

    private func stageSection(_ stage: Stage, _ scroller: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Etapa \(stage.id) · \(stage.title)")
                        .font(Theme.serif(.title2, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(stage.summary)
                        .font(.body)
                        .foregroundStyle(Theme.soft)
                }
                Spacer(minLength: 8)
                // Tornar a l'índex sense haver de pujar a mà.
                Button {
                    withAnimation { scroller.scrollTo(Self.indexID, anchor: .top) }
                } label: {
                    Label("Índex", systemImage: "arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .overlay(Capsule().stroke(Theme.ink.opacity(0.3), lineWidth: 1.5))
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Torna a l'índex")
            }
            // El mapa de l'etapa: un camí que va de lliçó en lliçó.
            VStack(spacing: 0) {
                ForEach(Array(stage.lessons.enumerated()), id: \.element.id) { index, lesson in
                    lessonRow(lesson, at: index, in: stage)
                }
            }
            .padding(.vertical, 8)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    // MARK: El mapa

    /// On cau cada parada del camí, d'esquerra a dreta: fa una ziga-zaga suau.
    private static let wiggle: [CGFloat] = [26, 42, 54, 42]
    private static func stop(_ index: Int) -> CGFloat { wiggle[index % wiggle.count] }
    /// L'alçada del centre de cada parada, des de dalt de la fila.
    private static let stopY: CGFloat = 32

    /// El tros de camí d'una fila: arriba de la parada d'abans i surt cap a la de després.
    /// El camí ja fet és del color del nivell; el que falta, de puntets.
    private func road(at index: Int, in stage: Stage, color: Color) -> some View {
        let lessons = stage.lessons
        let x = Self.stop(index)
        let walkedIn = index > 0 && progress.isDone(lessons[index - 1])
        let walkedOut = progress.isDone(lessons[index])
        return Canvas { context, size in
            func draw(_ path: Path, walked: Bool) {
                context.stroke(path, with: .color(walked ? color : Theme.ink.opacity(0.22)),
                               style: StrokeStyle(lineWidth: walked ? 7 : 5, lineCap: .round, dash: walked ? [] : [0.1, 11]))
            }
            if index > 0 {
                let from = CGPoint(x: (Self.stop(index - 1) + x) / 2, y: 0)
                var path = Path()
                path.move(to: from)
                path.addQuadCurve(to: CGPoint(x: x, y: Self.stopY), control: CGPoint(x: x, y: Self.stopY * 0.4))
                draw(path, walked: walkedIn)
            }
            if index < lessons.count - 1 {
                let to = CGPoint(x: (x + Self.stop(index + 1)) / 2, y: size.height)
                var path = Path()
                path.move(to: CGPoint(x: x, y: Self.stopY))
                path.addQuadCurve(to: to, control: CGPoint(x: x, y: size.height - 6))
                draw(path, walked: walkedOut)
            }
        }
    }

    /// Una parada del mapa. Feta: plena del color del nivell. On et toca: el personatge t'hi espera.
    /// Les peces, que tanquen l'etapa, són fites daurades.
    @ViewBuilder
    private func stopMark(_ lesson: Lesson, color: Color) -> some View {
        let done = progress.isDone(lesson)
        let here = !done && progress.next?.id == lesson.id
        if !store.isUnlocked(lesson) {
            ZStack {
                Circle().fill(Theme.paper).frame(width: 40, height: 40)
                Circle().stroke(Theme.ink.opacity(0.22), lineWidth: 2).frame(width: 40, height: 40)
                Image(systemName: "lock.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.soft)
            }
        } else if here {
            ZStack {
                Circle().fill(Theme.card).frame(width: 50, height: 50)
                Circle().stroke(color, lineWidth: 4).frame(width: 50, height: 50)
                GuideView(mood: .idle, size: 26).offset(y: -1)
            }
        } else if lesson.isPiece {
            ZStack {
                Circle().fill(Theme.card).frame(width: 46, height: 46)
                Circle().fill(done ? Theme.brass : Theme.brass.opacity(0.28)).frame(width: 46, height: 46)
                Circle().stroke(Theme.brassDark.opacity(done ? 0 : 0.5), lineWidth: 2).frame(width: 46, height: 46)
                Image(systemName: done ? "trophy.fill" : "music.note")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(done ? Theme.card : Theme.brassDark)
            }
        } else if done {
            ZStack {
                Circle().fill(color).frame(width: 40, height: 40)
                Image(systemName: "checkmark").font(.system(size: 17, weight: .heavy)).foregroundStyle(.white)
            }
        } else {
            ZStack {
                Circle().fill(Theme.paper).frame(width: 40, height: 40)
                Circle().stroke(Theme.ink.opacity(0.22), lineWidth: 2).frame(width: 40, height: 40)
                Text("\(lesson.number)").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            }
        }
    }

    private func lessonRow(_ lesson: Lesson, at index: Int, in stage: Stage) -> some View {
        let done = progress.isDone(lesson)
        let here = !done && progress.next?.id == lesson.id
        let stars = progress.stars(lesson, instrument)
        let color = Theme.level(lesson.level)
        let locked = !store.isUnlocked(lesson)
        return Button {
            start(lesson)
        } label: {
            HStack(alignment: .top, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    road(at: index, in: stage, color: color)
                    stopMark(lesson, color: color)
                        .position(x: Self.stop(index), y: Self.stopY)
                }
                .frame(width: 82)
                .frame(maxHeight: .infinity)
                VStack(alignment: .leading, spacing: 2) {
                    Text(lesson.title)
                        .font(Theme.serif(.title3, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                    (Text("Objectiu: ").fontWeight(.semibold).foregroundColor(Theme.ink) + Text(lesson.goal).foregroundColor(Theme.soft))
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        Text("Esforç:").fontWeight(.semibold).foregroundStyle(Theme.ink)
                        EffortDots(effort: lesson.effort)
                        Text("\(lesson.effort.word) · \(lesson.minutes) min").foregroundStyle(Theme.soft)
                        if stars.got > 0 {
                            Image(systemName: "star.fill").foregroundStyle(Theme.brass).padding(.leading, 4)
                            Text("\(stars.got)/\(stars.max)").foregroundStyle(Theme.soft)
                        }
                    }
                    .font(.subheadline)
                }
                .padding(.vertical, 12)
                Spacer(minLength: 0)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.trailing, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Lliçó \(lesson.number), \(lesson.title)\(done ? ", feta" : "")\(here ? ", et toca ara" : "")\(locked ? ", cal desbloquejar el nivell \(lesson.level)" : ""). Objectiu: \(lesson.goal) Esforç \(lesson.effort.word), \(lesson.minutes) minuts\(stars.got > 0 ? ". \(stars.got) estrelles de \(stars.max)" : "")")
    }

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Més endavant")
                .font(Theme.serif(.title2, weight: .semibold))
                .foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(Course.upcoming.enumerated()), id: \.offset) { index, stage in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Etapa \(index + Course.stages.count + 1) · \(stage.title)")
                            .font(Theme.serif(.headline, weight: .semibold))
                        Text(stage.summary).font(.subheadline)
                    }
                    .foregroundStyle(Theme.soft)
                }
            }
        }
    }

    private var privacyNote: some View {
        Text("Si toques amb un piano de debò, Clau fa servir el micròfon només per saber quina nota toques. No grava res i no envia res enlloc.")
            .font(.footnote)
            .foregroundStyle(Theme.soft)
            .padding(.top, 4)
    }
}

private extension View {
    /// Diu si la llista ha baixat més de `distance` punts. Abans de l'iOS 18 no es pot saber: diu que sí sempre.
    @ViewBuilder
    func scrolledPast(_ distance: CGFloat, into flag: Binding<Bool>) -> some View {
        if #available(iOS 18.0, *) {
            onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > distance } action: { _, past in
                withAnimation(.easeOut(duration: 0.2)) { flag.wrappedValue = past }
            }
        } else {
            onAppear { flag.wrappedValue = true }
        }
    }
}
