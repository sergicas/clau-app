import XCTest

/// Les entrades a les lliçons de pagament, la barrera per a adults i les captures per a la revisió d'Apple
/// de cada compra. Es passa a l'iPhone per cable (mai en simulador): `proves/compres.sh`.
final class Compres: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
        executionTimeAllowance = 900
    }

    /// Sense «-tot-obert»: els nivells 3, 4 i 5 tancats, com a la botiga.
    private func launch(done: Int = 0) {
        app.launchArguments = ["-prova", "-instrument", "screen", "-fetes", "\(done)"]
        app.launch()
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private static let numbers = ["tres": 3, "quatre": 4, "cinc": 5, "sis": 6, "set": 7, "vuit": 8, "nou": 9]

    /// Llegeix la pregunta de la barrera («Quant fa sis per vuit?») i en diu la resposta.
    private func gateAnswer() -> Int? {
        let question = app.staticTexts["barrera-pregunta"]
        guard question.waitForExistence(timeout: 5) else { return nil }
        let words = question.label.lowercased().replacingOccurrences(of: "?", with: "").split(separator: " ").map(String.init)
        let factors = words.compactMap { Self.numbers[$0] }
        return factors.count == 2 ? factors[0] * factors[1] : nil
    }

    private func answerGate(_ value: Int) {
        let field = app.textFields["barrera-resposta"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("\(value)")
        app.buttons["barrera-continua"].tap()
    }

    /// Baixa (o puja) la llista fins que l'element és dins la pantalla.
    private func scroll(to element: XCUIElement, up: Bool = false) {
        let screen = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 80)
        for _ in 0..<60 {
            if element.exists, screen.contains(element.frame) { return }
            if up { app.swipeDown(velocity: .fast) } else { app.swipeUp(velocity: .fast) }
        }
    }

    /// Una lliçó de pagament, tocada a la llista, no s'obre: surt la barrera per a adults, sense preu ni botó de comprar.
    /// Una resposta dolenta no deixa passar; la bona ensenya què inclou el nivell i el preu.
    func testLliconsDePagamentDemananLaBarrera() {
        launch()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lliçó 53,")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains("cal desbloquejar el nivell 3"), row.label)
        scroll(to: row)
        row.tap()
        XCTAssertFalse(app.staticTexts["Lliçó 53"].waitForExistence(timeout: 2), "La lliçó 53 no s'havia d'obrir")
        XCTAssertNotNil(gateAnswer(), "Havia de sortir la barrera per a adults")
        XCTAssertFalse(app.buttons["compra-nivell-3"].exists, "Abans de la barrera no hi ha d'haver cap botó de comprar")
        capture("barrera")
        answerGate(1)
        XCTAssertTrue(app.staticTexts["barrera-error"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["compra-nivell-3"].exists)
        answerGate(gateAnswer() ?? 0)
        XCTAssertTrue(app.buttons["compra-nivell-3"].waitForExistence(timeout: 10))
        app.buttons["tanca-compra"].tap()
        // Les lliçons gratuïtes s'obren com sempre.
        let free = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lliçó 52,")).firstMatch
        scroll(to: free, up: true)
        free.tap()
        XCTAssertTrue(app.staticTexts["Lliçó 52"].waitForExistence(timeout: 5), "La lliçó 52 és gratuïta i s'havia d'obrir")
    }

    /// Amb tot el nivell 2 fet, «Continua» no obre la lliçó 53: diu «Desbloqueja el nivell 3» i porta a la barrera.
    func testContinuaNoObreUnNivellTancat() {
        launch(done: 52)
        let card = app.buttons["continua"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Desbloqueja el nivell 3"), "La targeta de continuar havia de dir «Desbloqueja el nivell 3»: \(card.label)")
        card.tap()
        XCTAssertFalse(app.staticTexts["Lliçó 53"].waitForExistence(timeout: 2))
        XCTAssertNotNil(gateAnswer())
        capture("continua-tancat")
    }

    /// Restaurar les compres també passa per la barrera.
    func testRestaurarPassaPerLaBarrera() {
        launch()
        let restore = app.buttons["restaura-compres-curs"]
        XCTAssertTrue(restore.waitForExistence(timeout: 5))
        scroll(to: restore)
        restore.tap()
        XCTAssertNotNil(gateAnswer())
        XCTAssertFalse(app.buttons["restaura-compres"].exists)
        answerGate(gateAnswer() ?? 0)
        XCTAssertTrue(app.buttons["restaura-compres"].waitForExistence(timeout: 5))
        capture("restaura")
    }

    /// Les captures per a la revisió d'Apple: la pantalla de compra de cada nivell, amb el preu de l'App Store.
    func testCapturesPerALaRevisio() {
        launch()
        for level in 3...5 {
            let banner = app.buttons["desbloqueja-nivell-\(level)"]
            XCTAssertTrue(banner.waitForExistence(timeout: 5))
            scroll(to: banner)
            banner.tap()
            answerGate(gateAnswer() ?? 0)
            let buy = app.buttons["compra-nivell-\(level)"]
            XCTAssertTrue(buy.waitForExistence(timeout: 10))
            // Espera que arribi el preu de l'App Store.
            let priced = NSPredicate(format: "label CONTAINS %@", "€")
            expectation(for: priced, evaluatedWith: buy)
            waitForExpectations(timeout: 20)
            print("INFORME nivell \(level): \(buy.label)")
            capture("revisio-nivell-\(level)")
            app.buttons["tanca-compra"].tap()
            XCTAssertTrue(banner.waitForExistence(timeout: 5))
        }
    }
}
