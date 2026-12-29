import SwiftUI

/// Què vol fer qui obre la finestra de compra.
enum PurchaseRequest: Identifiable, Equatable {
    /// Desbloquejar un nivell (3, 4 o 5).
    case level(Int)
    /// Restaurar les compres fetes abans.
    case restore

    var id: String {
        switch self {
        case .level(let n): return "nivell-\(n)"
        case .restore: return "restaura"
        }
    }
}

/// La finestra de compra. Abans de res, la barrera per a adults: Clau és per a nens, i comprar o restaurar
/// compres ho ha de fer un adult. Després, què inclou el nivell, el preu de l'App Store i el botó de comprar.
struct PurchaseView: View {
    let request: PurchaseRequest
    let onDone: () -> Void

    @EnvironmentObject private var store: Store
    @State private var adultChecked = false
    @State private var busy = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if adultChecked {
                        switch request {
                        case .level(let n): levelOffer(n)
                        case .restore: restoreOffer
                        }
                    } else {
                        ParentalGate { adultChecked = true }
                    }
                }
                .padding(24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Tanca") { onDone() }
                        .accessibilityIdentifier("tanca-compra")
                }
            }
        }
        // Si es compra (també des d'un altre aparell, o un pare o mare ho aprova), la finestra es tanca sola.
        .onChange(of: store.owned) {
            if case .level(let n) = request, store.isUnlocked(level: n) { onDone() }
        }
    }

    // MARK: Desbloquejar un nivell

    @ViewBuilder
    private func levelOffer(_ number: Int) -> some View {
        let level = Course.levels.first { $0.number == number }
        let stages = Course.stages.filter { level?.stages.contains($0.id) ?? false }
        let lessons = stages.flatMap(\.lessons)
        let pieces = lessons.filter(\.isPiece).map(\.title)

        HStack(spacing: 14) {
            Image(systemName: level?.symbol ?? "lock.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.card)
                .frame(width: 56, height: 56)
                .background(Theme.level(number), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Nivell \(number)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.soft)
                Text(level?.title ?? "")
                    .font(Theme.serif(.largeTitle, weight: .semibold))
                    .foregroundStyle(Theme.ink)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)

        Text(level?.summary ?? "")
            .font(.title3)
            .foregroundStyle(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)

        VStack(alignment: .leading, spacing: 10) {
            Label("\(lessons.count) lliçons en \(stages.count) etapes", systemImage: "map")
            ForEach(stages) { stage in
                Text("• Etapa \(stage.id): \(stage.title)")
                    .foregroundStyle(Theme.soft)
            }
            if !pieces.isEmpty {
                Label("Peces: " + pieces.joined(separator: ", "), systemImage: "music.note")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.body)
        .foregroundStyle(Theme.ink)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))

        if store.isUnlocked(level: number) {
            Label("Ja el tens desbloquejat.", systemImage: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(Theme.sage)
        } else {
            Button {
                Task {
                    busy = true
                    message = nil
                    switch await store.buy(level: number) {
                    case .purchased: onDone()
                    case .pending: message = "La compra està pendent d'aprovació. Quan s'aprovi, el nivell s'obrirà sol."
                    case .cancelled: break
                    case .failed(let text): message = text
                    }
                    busy = false
                }
            } label: {
                HStack {
                    if busy { ProgressView().tint(Theme.card) }
                    Text(store.price(for: number).map { "Desbloqueja per \($0)" } ?? "Desbloqueja")
                }
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.card)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Theme.level(number), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(busy || store.price(for: number) == nil)
            .opacity(store.price(for: number) == nil ? 0.5 : 1)
            .accessibilityIdentifier("compra-nivell-\(number)")

            if store.price(for: number) == nil {
                Text(store.loading ? "Connectant amb l'App Store…" : "Ara no es pot connectar amb l'App Store. Torna-ho a provar d'aquí a una estona.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.soft)
                    .task { if !store.loading { await store.loadProducts() } }
            }

            Text("Compra única: el nivell queda desbloquejat per sempre en tots els aparells amb el mateix compte de l'App Store. No és cap subscripció.")
                .font(.footnote)
                .foregroundStyle(Theme.soft)
                .fixedSize(horizontal: false, vertical: true)

            restoreButton
        }

        if let message {
            Text(message)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("missatge-compra")
        }
    }

    // MARK: Restaurar

    @ViewBuilder
    private var restoreOffer: some View {
        Text("Restaura les compres")
            .font(Theme.serif(.largeTitle, weight: .semibold))
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
        Text("Si ja havies desbloquejat algun nivell amb aquest compte de l'App Store, en aquest aparell o en un altre, es tornarà a obrir.")
            .font(.body)
            .foregroundStyle(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
        restoreButton
        if let message {
            Text(message)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("missatge-compra")
        }
    }

    private var restoreButton: some View {
        Button {
            Task {
                busy = true
                message = nil
                let ok = await store.restore()
                let levels = Store.productIDs.keys.sorted().filter { store.isUnlocked(level: $0) }
                if !ok {
                    message = "No s'ha pogut connectar amb l'App Store. Torna-ho a provar d'aquí a una estona."
                } else if levels.isEmpty {
                    message = "No hi ha cap compra per restaurar amb aquest compte."
                } else {
                    message = "Fet. Tens desbloquejat: " + levels.map { "nivell \($0)" }.joined(separator: ", ") + "."
                }
                busy = false
            }
        } label: {
            Text("Restaura les compres")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.ink.opacity(0.3), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .accessibilityIdentifier("restaura-compres")
    }
}

/// La barrera per a adults: una multiplicació escrita amb lletres, que un nen petit no sap llegir ni fer
/// i que canvia cada vegada. Fins que no es respon bé, no es veu ni el preu ni cap botó de comprar.
struct ParentalGate: View {
    let onPass: () -> Void

    private static let words = [3: "tres", 4: "quatre", 5: "cinc", 6: "sis", 7: "set", 8: "vuit", 9: "nou"]

    @State private var a = Int.random(in: 3...9)
    @State private var b = Int.random(in: 3...9)
    @State private var answer = ""
    @State private var wrong = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Per a adults", systemImage: "person.badge.key.fill")
                .font(.subheadline.weight(.bold))
                .textCase(.uppercase)
                .kerning(1.2)
                .foregroundStyle(Theme.soft)
            Text("Demana-ho a un adult")
                .font(Theme.serif(.largeTitle, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text("Per continuar, un adult ha de respondre aquesta pregunta.")
                .font(.body)
                .foregroundStyle(Theme.ink)
            Text("Quant fa \(Self.words[a]!) per \(Self.words[b]!)?")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier("barrera-pregunta")
            TextField("Resposta", text: $answer)
                .keyboardType(.numberPad)
                .font(.title2.monospacedDigit())
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(0.3), lineWidth: 1.5))
                .focused($focused)
                .accessibilityIdentifier("barrera-resposta")
            if wrong {
                Text("No és correcte. Aquí en tens una altra.")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("barrera-error")
            }
            Button {
                check()
            } label: {
                Text("Continua")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.card)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Theme.ink, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(answer.isEmpty)
            .accessibilityIdentifier("barrera-continua")
        }
        .onAppear { focused = true }
    }

    private func check() {
        if Int(answer.trimmingCharacters(in: .whitespaces)) == a * b {
            onPass()
        } else {
            // Una pregunta nova cada vegada que es falla: no es pot endevinar provant números.
            wrong = true
            answer = ""
            let old = (a, b)
            repeat { a = Int.random(in: 3...9); b = Int.random(in: 3...9) } while (a, b) == old
        }
    }
}
