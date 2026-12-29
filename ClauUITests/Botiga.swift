import XCTest

/// Les captures per a la fitxa de l'App Store, a l'iPhone de debò (1320 × 2868, la mida de 6,9 polzades que demana
/// Apple). Es passa amb `proves/botiga.sh`. Mai en simulador.
final class Botiga: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        executionTimeAllowance = 900
        XCUIDevice.shared.orientation = .portrait
    }

    /// Amb sis lliçons fetes, perquè el mapa i «Continua» ensenyin el camí fet.
    private func launch() {
        app.launchArguments = ["-prova", "-botiga", "-instrument", "screen", "-fetes", "6"]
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

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No trobo el botó «\(label)»")
        button.tap()
    }

    private func press(_ midis: [Int]) {
        for midi in midis {
            let key = app.buttons["tecla-\(midi)"].firstMatch
            XCTAssertTrue(key.waitForExistence(timeout: 5), "No trobo la tecla \(midi)")
            key.tap()
        }
    }

    private func open(lesson number: Int) {
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lliçó \(number),")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        for _ in 0..<30 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        XCTAssertTrue(app.staticTexts["Lliçó \(number)"].waitForExistence(timeout: 5), "No s'ha obert la lliçó \(number)")
    }

    func testCaptures() {
        launch()
        sleep(1)
        capture("botiga-1-curs")

        // El mapa de l'etapa 1, des de l'índex.
        let stage = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Etapa 1,")).firstMatch
        XCTAssertTrue(stage.waitForExistence(timeout: 5))
        stage.tap()
        sleep(2)
        capture("botiga-2-mapa")

        // Tocar: do, re, mi amb el pentagrama i el teclat.
        open(lesson: 6)
        tap("Continua")
        tap("Ara jo")
        press([62, 64, 60, 62])
        capture("botiga-3-toca")
        tap("Tanca la lliçó")

        // Escoltar una melodia amb la partitura (el bemoll).
        open(lesson: 40)
        tap("Continua"); tap("Continua")
        sleep(1)
        capture("botiga-4-escolta")
        tap("Tanca la lliçó")

        // La lliçó acabada: el personatge balla, amb confeti.
        open(lesson: 1)
        tap("Continua"); tap("Continua"); tap("Continua")
        press([64, 61, 67])
        XCTAssertTrue(app.staticTexts["Lliçó acabada."].waitForExistence(timeout: 6))
        usleep(600_000)
        capture("botiga-5-final")
    }
}
