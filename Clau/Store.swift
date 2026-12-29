import StoreKit
import SwiftUI

/// Les compres de Clau. L'app és gratuïta i els nivells 1 (Inicial) i 2 (Mitjà) també. Els nivells 3, 4 i 5
/// es desbloquegen cadascun per sempre amb una compra única (un producte no consumible de l'App Store).
///
/// Qui diu què s'ha comprat és sempre l'App Store: `Transaction.currentEntitlements`, només amb transaccions
/// verificades per StoreKit i no retornades. L'app no desa enlloc cap «comprat» propi que es pugui falsejar.
@MainActor
final class Store: ObservableObject {
    /// Els identificadors exactes dels productes creats a App Store Connect, per nivell.
    static let productIDs: [Int: String] = [
        3: "cat.sergicastillo.clau.level3",
        4: "cat.sergicastillo.clau.level4",
        5: "cat.sergicastillo.clau.level5",
    ]
    /// Els nivells que no s'han de comprar.
    static let freeLevels: Set<Int> = [1, 2]

    static func productID(for level: Int) -> String? { productIDs[level] }
    static func level(for productID: String) -> Int? { productIDs.first { $0.value == productID }?.key }

    enum Outcome: Equatable {
        case purchased, pending, cancelled, failed(String)
    }

    /// Els productes, tal com els dona l'App Store (amb el preu del país de qui compra).
    @Published private(set) var products: [String: Product] = [:]
    /// Els productes comprats, segons les transaccions verificades.
    @Published private(set) var owned: Set<String> = []
    /// Encara no s'ha pogut parlar amb l'App Store per saber els preus.
    @Published private(set) var loading = true
    @Published private(set) var loadFailed = false

    /// Les proves automàtiques de les lliçons (només a les compilacions de proves, mai a la de la botiga)
    /// obren l'app amb «-tot-obert» per poder recórrer els cinc nivells.
    private let everythingOpen: Bool

    private var updates: Task<Void, Never>?

    init() {
        #if DEBUG
        everythingOpen = ProcessInfo.processInfo.arguments.contains("-tot-obert")
        #else
        everythingOpen = false
        #endif
        // Compres que arriben fora de la pantalla de compra: aprovades per un pare o mare («Demana-ho»),
        // fetes en un altre aparell, retornades o cancel·lades.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = result { await transaction.finish() }
                await self.refreshEntitlements()
            }
        }
        Task {
            await refreshEntitlements()
            await loadProducts()
        }
    }

    deinit { updates?.cancel() }

    // MARK: Què es pot obrir

    func isUnlocked(level: Int) -> Bool {
        if everythingOpen || Self.freeLevels.contains(level) { return true }
        guard let id = Self.productID(for: level) else { return false }
        return owned.contains(id)
    }

    func isUnlocked(_ lesson: Lesson) -> Bool { isUnlocked(level: lesson.level) }

    /// El preu, en la moneda i el format del país de qui compra (StoreKit). Nil si encara no se sap.
    func price(for level: Int) -> String? {
        guard let id = Self.productID(for: level) else { return nil }
        return products[id]?.displayPrice
    }

    // MARK: App Store

    func loadProducts() async {
        loading = true
        defer { loading = false }
        do {
            let found = try await Product.products(for: Array(Self.productIDs.values))
            products = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
            loadFailed = found.count != Self.productIDs.count
        } catch {
            loadFailed = true
        }
    }

    func refreshEntitlements() async {
        var ids: Set<String> = []
        for await result in Transaction.currentEntitlements {
            // Només les transaccions que StoreKit ha verificat, d'aquests productes i no retornades.
            guard case .verified(let transaction) = result,
                  Self.level(for: transaction.productID) != nil,
                  transaction.revocationDate == nil else { continue }
            ids.insert(transaction.productID)
        }
        owned = ids
    }

    func buy(level: Int) async -> Outcome {
        guard let id = Self.productID(for: level) else { return .failed("Aquest nivell no es compra.") }
        if products[id] == nil { await loadProducts() }
        guard let product = products[id] else {
            return .failed("Ara no es pot connectar amb l'App Store. Torna-ho a provar d'aquí a una estona.")
        }
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result else {
                    return .failed("L'App Store no ha pogut confirmar la compra.")
                }
                await transaction.finish()
                await refreshEntitlements()
                return .purchased
            case .pending:
                // Cal el permís d'un adult («Demana-ho») o una altra comprovació: arribarà per `Transaction.updates`.
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .cancelled
            }
        } catch {
            return .failed("No s'ha pogut fer la compra. Torna-ho a provar d'aquí a una estona.")
        }
    }

    /// Restaura les compres: torna a demanar a l'App Store què s'ha comprat amb aquest compte.
    func restore() async -> Bool {
        do {
            try await AppStore.sync()
        } catch {
            await refreshEntitlements()
            return false
        }
        await refreshEntitlements()
        return true
    }
}
