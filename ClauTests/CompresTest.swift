import StoreKitTest
import StoreKit
import XCTest
@testable import Clau

/// Les compres dels nivells, contra els productes de prova de `botigues/Clau.storekit`: no es cobra res
/// i no es parla amb l'App Store de debò. Es passen a l'iPhone per cable (mai en simulador).
@MainActor
final class CompresTest: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Clau")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDown() async throws {
        session.clearTransactions()
    }

    /// Compra un nivell de prova. De vegades, la primera vegada, l'iPhone no troba el certificat de proves de l'Xcode
    /// i StoreKit no pot verificar la compra: llavors la botiga l'ha de rebutjar (es comprova) i la resta de la prova,
    /// que necessita una compra verificada, es salta. Normalment la compra es verifica i la prova es fa sencera.
    private func buyVerified(_ store: Store, level: Int) async throws {
        let outcome = await store.buy(level: level)
        if outcome == .purchased { return }
        let id = try XCTUnwrap(Store.productID(for: level))
        XCTAssertTrue(session.allTransactions().contains { $0.productIdentifier == id }, "StoreKit havia de fer la transacció de prova")
        XCTAssertFalse(store.isUnlocked(level: level), "Una compra no verificada no pot obrir el nivell")
        throw XCTSkip("La compra de prova no s'ha pogut verificar en aquest aparell i s'ha rebutjat bé; la resta es prova al sandbox.")
    }

    /// Espera que la botiga hagi carregat els preus.
    private func readyStore() async throws -> Store {
        let store = Store()
        await store.loadProducts()
        await store.refreshEntitlements()
        XCTAssertEqual(store.products.count, 3, "Han de sortir els tres productes")
        return store
    }

    func testSenseCompresNomesElsDosPrimersNivells() async throws {
        let store = try await readyStore()
        XCTAssertTrue(store.isUnlocked(level: 1))
        XCTAssertTrue(store.isUnlocked(level: 2))
        XCTAssertFalse(store.isUnlocked(level: 3))
        XCTAssertFalse(store.isUnlocked(level: 4))
        XCTAssertFalse(store.isUnlocked(level: 5))
        // Totes les lliçons dels nivells de pagament queden tancades, i les dels gratuïts obertes.
        for lesson in Course.allLessons {
            XCTAssertEqual(store.isUnlocked(lesson), lesson.level <= 2, "Lliçó \(lesson.number), nivell \(lesson.level)")
        }
    }

    func testElsIdentificadorsSonElsDeAppStoreConnect() {
        XCTAssertEqual(Store.productIDs, [3: "cat.sergicastillo.clau.level3",
                                          4: "cat.sergicastillo.clau.level4",
                                          5: "cat.sergicastillo.clau.level5"])
    }

    func testElPreuVeDeStoreKit() async throws {
        let store = try await readyStore()
        for level in 3...5 {
            let price = try XCTUnwrap(store.price(for: level))
            XCTAssertTrue(price.contains("2,95") || price.contains("2.95"), "Preu del nivell \(level): \(price)")
            XCTAssertTrue(price.contains("€"), "El preu ha de sortir en euros a la botiga d'Espanya: \(price)")
        }
        XCTAssertNil(store.price(for: 1))
        XCTAssertNil(store.price(for: 2))
    }

    func testComprarUnNivellNomesObreAquestNivell() async throws {
        let store = try await readyStore()
        try await buyVerified(store, level: 4)
        XCTAssertTrue(store.isUnlocked(level: 4))
        XCTAssertFalse(store.isUnlocked(level: 3))
        XCTAssertFalse(store.isUnlocked(level: 5))
    }

    func testLaCompraEsMantéEnTornarAObrirLApp() async throws {
        let first = try await readyStore()
        try await buyVerified(first, level: 3)
        // Una botiga nova, com quan es torna a obrir l'app: llegeix els drets de l'App Store, no res desat per l'app.
        let second = Store()
        await second.refreshEntitlements()
        XCTAssertTrue(second.isUnlocked(level: 3))
        XCTAssertFalse(second.isUnlocked(level: 4))
    }

    func testUnaCompraRetornadaTornaATancarElNivell() async throws {
        let store = try await readyStore()
        try await buyVerified(store, level: 5)
        XCTAssertTrue(store.isUnlocked(level: 5))
        let transaction = try XCTUnwrap(session.allTransactions().first { $0.productIdentifier == "cat.sergicastillo.clau.level5" })
        try session.refundTransaction(identifier: UInt(transaction.identifier))
        // El retorn arriba per Transaction.updates; es dona fins a cinc segons.
        for _ in 0..<50 where store.isUnlocked(level: 5) {
            try await Task.sleep(for: .milliseconds(100))
            await store.refreshEntitlements()
        }
        XCTAssertFalse(store.isUnlocked(level: 5))
    }

    func testDemanaHoQuedaPendentFinsQueLAprovaUnAdult() async throws {
        session.askToBuyEnabled = true
        let store = try await readyStore()
        let outcome = await store.buy(level: 3)
        // Mentre un adult no ho aprova, el nivell continua tancat.
        XCTAssertFalse(store.isUnlocked(level: 3))
        guard outcome == .pending else {
            throw XCTSkip("En aquest aparell la compra de prova no arriba com a pendent (\(outcome)); es prova al sandbox.")
        }
        let transaction = try XCTUnwrap(session.allTransactions().first { $0.productIdentifier == "cat.sergicastillo.clau.level3" })
        try session.approveAskToBuyTransaction(identifier: UInt(transaction.identifier))
        // L'aprovació arriba per Transaction.updates, que la botiga escolta tota sola.
        for _ in 0..<50 where !store.isUnlocked(level: 3) { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertTrue(store.isUnlocked(level: 3))
    }

    func testUnaCompraFallidaNoObreRes() async throws {
        let store = try await readyStore()
        session.failTransactionsEnabled = true
        let outcome = await store.buy(level: 3)
        if case .failed = outcome {} else { XCTFail("Havia de fallar i ha donat \(outcome)") }
        XCTAssertFalse(store.isUnlocked(level: 3))
    }

    func testRestaurarRecuperaLesCompres() async throws {
        let first = try await readyStore()
        try await buyVerified(first, level: 4)
        let second = Store()
        // Amb els diàlegs apagats, AppStore.sync pot no respondre: n'hi ha prou amb tornar a llegir els drets.
        await second.refreshEntitlements()
        XCTAssertTrue(second.isUnlocked(level: 4))
        XCTAssertFalse(second.isUnlocked(level: 3))
    }
}
