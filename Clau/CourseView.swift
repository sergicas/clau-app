import SwiftUI

struct CourseView: View {
    @EnvironmentObject private var progress: LessonProgress
    @State private var open: Lesson?
    @EnvironmentObject private var midi: MIDIInput
    @AppStorage(Instrument.storageKey) private var instrumentName = Instrument.screen.rawValue
    /// La llista ja ha baixat més enllà de l'índex: surt el botó per tornar-hi.
    @State private var belowIndex = false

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
                    privacyNote
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .scrolledPast(600, into: $belowIndex)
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
        // Qui endolla un piano el vol tocar: es tria sol.
        .onChange(of: midi.connected) { _, on in
            if on { instrumentName = Instrument.real.rawValue }
        }
        .fullScreenCover(item: $open) { lesson in
            LessonView(lesson: lesson, instrument: instrument, onClose: { open = nil }, onNext: { open = $0 })
                .id(lesson.id)
        }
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
        Button {
            open = lesson
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(progress.done.isEmpty ? "Comença" : "Continua")
                        .font(.subheadline.weight(.bold))
                        .textCase(.uppercase)
                        .kerning(1.2)
                        .opacity(0.75)
                    Text("\(lesson.number). \(lesson.title)")
                        .font(Theme.serif(.title2, weight: .semibold))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "play.fill").font(.title2)
            }
            .foregroundStyle(Theme.card)
            .padding(20)
            .background(Theme.ink, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private static let indexID = "index"

    /// El color de cada nivell: verd el fàcil, daurat el del mig, terra el difícil, negre el de concert i bronze el de mestre.
    private func color(of level: Level) -> Color {
        switch level.number {
        case 1: return Theme.sage
        case 2: return Theme.brass
        case 3: return Theme.terra
        case 4: return Theme.ink
        default: return Theme.brassDark
        }
    }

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
            VStack(spacing: 0) {
                ForEach(Array(stage.lessons.enumerated()), id: \.element.id) { index, lesson in
                    if index > 0 { Divider().overlay(Theme.line).padding(.leading, 58) }
                    lessonRow(lesson)
                }
            }
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func lessonRow(_ lesson: Lesson) -> some View {
        let done = progress.isDone(lesson)
        let stars = progress.stars(lesson, instrument)
        return Button {
            open = lesson
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(done ? Theme.sage : (lesson.isPiece ? Theme.brass.opacity(0.3) : Theme.paper))
                        .frame(width: 34, height: 34)
                    if done {
                        Image(systemName: "checkmark").font(.subheadline.weight(.bold)).foregroundStyle(Theme.card)
                    } else if lesson.isPiece {
                        Image(systemName: "music.note").font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                    } else {
                        Text("\(lesson.number)").font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                    }
                }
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
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Lliçó \(lesson.number), \(lesson.title)\(done ? ", feta" : ""). Objectiu: \(lesson.goal) Esforç \(lesson.effort.word), \(lesson.minutes) minuts\(stars.got > 0 ? ". \(stars.got) estrelles de \(stars.max)" : "")")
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
