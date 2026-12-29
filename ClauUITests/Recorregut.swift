import XCTest

/// Recorre l'app al telèfon i en desa captures, per poder-la veure des del Mac.
/// Amb «-prova» l'app no engega el micròfon ni desa el progrés.
final class Recorregut: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
        executionTimeAllowance = 3600
    }

    /// Obre l'app triant amb què es toca: "real" (un piano) o "screen" (la pantalla).
    private func launch(instrument: String) {
        // «-tot-obert»: les proves de les lliçons recorren també els nivells de pagament (només a les compilacions de proves).
        app.launchArguments = ["-prova", "-tot-obert", "-instrument", instrument]
        app.launch()
        // Si hi havia una altra app al davant, el primer toc només serviria per tornar a portar Clau al davant.
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "Clau no ha quedat al davant")
    }

    private func press(_ midis: [Int]) {
        for midi in midis {
            let key = app.buttons["tecla-\(midi)"].firstMatch
            XCTAssertTrue(key.waitForExistence(timeout: 5), "No trobo la tecla \(midi)")
            key.tap()
        }
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No trobo el botó «\(label)»")
        button.tap()
    }

    private func open(lesson number: Int) {
        // Amb el telèfon pla damunt la taula, la llista es pot moure mentre es toca i obrir-se'n una altra:
        // es comprova que s'ha obert la bona i, si no, es torna enrere i es prova de nou.
        for _ in 0..<3 {
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lliçó \(number),")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5), "No trobo la lliçó \(number)")
            // La llista és llarga: es busca cap avall i, si no hi és, cap amunt.
            for _ in 0..<16 where !row.isHittable { app.swipeUp(velocity: .slow) }
            for _ in 0..<20 where !row.isHittable { app.swipeDown(velocity: .slow) }
            row.tap()
            if app.staticTexts["Lliçó \(number)"].waitForExistence(timeout: 5) { return }
            let close = app.buttons["Tanca la lliçó"].firstMatch
            if close.exists { close.tap() }
        }
        XCTFail("No s'ha obert la lliçó \(number)")
    }

    func testAmbPiano() {
        launch(instrument: "real")
        capture("01-curs")
        app.swipeUp()
        capture("02-curs-avall")
        app.swipeDown()

        open(lesson: 1)
        capture("03-l1-mira-seure")
        tap("Continua"); capture("04-l1-mira-ma")
        tap("Continua"); capture("05-l1-mira-teclat")
        tap("Continua"); capture("06-l1-toca")
        tap("Continua sense comprovar"); capture("07-l1-final")
        tap("Torna al curs")

        open(lesson: 2)
        capture("08-l2-negres")
        tap("Continua"); capture("09-l2-toca-negres")
        tap("Tanca la lliçó")

        open(lesson: 4)
        capture("10-l4-tots-els-dos")
        tap("Tanca la lliçó")

        open(lesson: 5)
        tap("Continua"); capture("11-l5-dits")
        tap("Continua"); capture("12-l5-toca-dits")
        tap("Tanca la lliçó")

        open(lesson: 8)
        tap("Continua"); capture("13-l8-escolta")
        tap("Continua"); capture("14-l8-escolta-tros")
        tap("Ara jo"); capture("15-l8-toca-tros")
        tap("Tanca la lliçó")

        XCUIDevice.shared.orientation = .landscapeLeft
        open(lesson: 7)
        capture("16-l7-apaisat-mira")
        tap("Continua"); capture("17-l7-apaisat-escolta")
        tap("Ara jo"); capture("18-l7-apaisat-toca")
        XCUIDevice.shared.orientation = .portrait
    }

    func testAlaPantalla() {
        XCUIDevice.shared.orientation = .portrait
        launch(instrument: "screen")
        capture("p01-curs")

        open(lesson: 1)
        capture("p02-l1-mira")
        tap("Continua"); tap("Continua"); tap("Continua")
        capture("p03-l1-toca")
        press([64, 61, 67])
        XCTAssertTrue(app.staticTexts["Lliçó acabada."].waitForExistence(timeout: 6), "La lliçó 1 no s'ha acabat tocant tres tecles")
        capture("p04-l1-final")
        tap("Torna al curs")

        // Una nota equivocada no compta, i la bona sí.
        open(lesson: 6)
        tap("Continua"); tap("Ara jo")
        press([60, 65])
        capture("p05-l6-nota-equivocada")
        press([62, 64, 60, 62, 64, 60, 62, 64])
        XCTAssertTrue(app.buttons["Ara jo"].waitForExistence(timeout: 6), "Do, re, mi tres vegades no ha fet avançar el pas")
        capture("p06-l6-escolta")
        tap("Tanca la lliçó")

        // Teclat de tres octaves: en vertical s'ha de poder passar d'octava.
        open(lesson: 4)
        tap("Continua"); tap("Ara jo")
        capture("p07-l4-tres-dos")
        press([48])
        tap("Més agut"); press([60])
        tap("Més agut"); press([72])
        XCTAssertTrue(app.buttons["Continua"].waitForExistence(timeout: 6), "Tres dos diferents no han fet avançar el pas")
        capture("p08-l4-do-del-mig")
        tap("Tanca la lliçó")

        XCUIDevice.shared.orientation = .landscapeLeft
        open(lesson: 8)
        capture("p09-l8-apaisat-mira")
        tap("Continua"); tap("Continua"); tap("Ara jo")
        capture("p10-l8-apaisat-toca")
        press([64, 64, 65, 67])
        capture("p11-l8-apaisat-a-mig-tros")
        tap("Tanca la lliçó")
        open(lesson: 4)
        capture("p12-l4-apaisat-tres-octaves")
        XCUIDevice.shared.orientation = .portrait
    }

    /// Etapa 2: captures de les pantalles del pols. Els tocs d'una prova no són prou puntuals per jutjar-hi el ritme.
    func testElPols() {
        XCUIDevice.shared.orientation = .portrait
        launch(instrument: "screen")
        app.swipeUp()
        capture("r01-curs-etapa2")

        open(lesson: 9)
        capture("r02-l9-mira")
        tap("Continua"); capture("r03-l9-escolta-pols")
        tap("Continua"); tap("Continua")
        capture("r04-l9-ritme-a-punt")
        tap("Comença")
        capture("r05-l9-comptant")
        XCTAssertTrue(app.buttons["Torna-hi"].waitForExistence(timeout: 15), "Sense tocar res, el ritme hauria d'acabar demanant de tornar-hi")
        capture("r06-l9-no-ha-sortit")
        XCUIDevice.shared.orientation = .landscapeLeft
        capture("r06b-l9-apaisat-no-ha-sortit")
        XCUIDevice.shared.orientation = .portrait
        tap("Tanca la lliçó")

        open(lesson: 13)
        tap("Continua"); tap("Ara jo")
        capture("r07-l13-mig-cop")
        tap("Tanca la lliçó")

        XCUIDevice.shared.orientation = .landscapeLeft
        open(lesson: 15)
        tap("Continua"); tap("Continua"); tap("Ara jo")
        capture("r08-l15-apaisat-ritme")
        XCUIDevice.shared.orientation = .portrait
    }

    /// Etapa 3: captures de les partitures.
    func testLlegir() {
        XCUIDevice.shared.orientation = .portrait
        launch(instrument: "screen")

        open(lesson: 16)
        capture("g01-l16-cinc-ratlles")
        tap("Continua"); capture("g02-l16-ratlla-i-espai")
        tap("Continua"); tap("Continua"); capture("g03-l16-escolta")
        tap("Ara jo"); capture("g04-l16-toca-llegint")
        press([60, 62])
        capture("g05-l16-a-mig-llegir")
        tap("Tanca la lliçó")

        open(lesson: 17)
        capture("g06-l17-clau-de-sol")
        tap("Continua"); capture("g07-l17-el-sol")
        tap("Tanca la lliçó")

        open(lesson: 18)
        tap("Continua"); tap("Ara jo")
        press([60, 62, 64, 60, 62, 64])
        XCTAssertTrue(app.staticTexts["Ara sense els noms. Mira on és cada nota."].waitForExistence(timeout: 6), "Llegir do, re, mi dues vegades no ha fet avançar el pas")
        capture("g08-l18-sense-noms")
        tap("Tanca la lliçó")

        open(lesson: 21)
        capture("g09-l21-figures")
        tap("Continua"); tap("Ara jo"); capture("g10-l21-ritme-llegit")
        tap("Comença"); sleep(3); capture("g10b-l21-sonant")
        tap("Tanca la lliçó")

        open(lesson: 22)
        tap("Continua"); capture("g11-l22-compassos")
        tap("Continua"); tap("Ara jo"); tap("Salta aquest pas")
        capture("g11b-l22-nomes-ritme")
        // En començar, la partitura ha de quedar sencera a la vista encara que el text sigui llarg.
        tap("Comença"); sleep(3); capture("g11c-l22-sonant")
        tap("Tanca la lliçó")

        XCUIDevice.shared.orientation = .landscapeLeft
        open(lesson: 24)
        capture("g12-l24-apaisat-mira")
        tap("Continua"); capture("g13-l24-apaisat-llegeix")
        XCUIDevice.shared.orientation = .portrait
    }

    /// Una tecla aguantada molta estona, mentre la pantalla es va redibuixant amb el pols, ha de comptar una sola vegada.
    func testNotaLlarga() {
        XCUIDevice.shared.orientation = .portrait
        launch(instrument: "screen")
        open(lesson: 21)
        tap("Continua"); tap("Ara jo")
        tap("Comença")
        let key = app.buttons["tecla-64"].firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 5))
        key.press(forDuration: 5)
        capture("n01-l21-nota-aguantada")
        XCTAssertTrue(app.staticTexts["premudes 1"].waitForExistence(timeout: 3), "Un sol dit aguantat ha comptat més d'una vegada, o cap")
        key.tap(); key.tap()
        XCTAssertTrue(app.staticTexts["premudes 3"].waitForExistence(timeout: 3), "Dos tocs més haurien de fer tres premudes")
        XCTAssertTrue(app.buttons["Torna-hi"].waitForExistence(timeout: 20))
        capture("n02-l21-resultat")
    }

    /// Etapa 4: captures de la clau de fa i de les dues mans.
    func testEsquerra() {
        XCUIDevice.shared.orientation = .portrait
        launch(instrument: "screen")

        open(lesson: 25)
        tap("Continua"); capture("e01-l25-mans")
        tap("Continua"); tap("Ara jo"); capture("e02-l25-toca-dits")
        tap("Tanca la lliçó")

        open(lesson: 27)
        capture("e03-l27-clau-de-fa")
        tap("Continua"); capture("e04-l27-cinc-notes")
        tap("Tanca la lliçó")

        open(lesson: 28)
        tap("Continua"); tap("Ara jo"); capture("e05-l28-notes-llargues")
        tap("Tanca la lliçó")

        open(lesson: 29)
        tap("Continua"); tap("Ara jo"); tap("Salta aquest pas")
        capture("e05b-l29-negra-amb-punt")
        tap("Tanca la lliçó")

        open(lesson: 30)
        capture("e06-l30-dues-mans")
        tap("Continua"); tap("Continua"); tap("Ara jo")
        capture("e07-l30-toca-dues-mans")
        press([64, 62, 60, 55, 53, 52])
        XCTAssertTrue(app.staticTexts["Molt bé."].waitForExistence(timeout: 3) || app.staticTexts["Bé. Una vegada més."].waitForExistence(timeout: 3), "Tocar mi, re, do, sol, fa, mi no ha comptat a la lliçó 30")
        tap("Tanca la lliçó")

        open(lesson: 32)
        capture("e08-l32-peca")
        tap("Continua"); tap("Ara jo")
        capture("e09-l32-primer-tros")
        tap("Tanca la lliçó")
    }

    /// Passa al pas següent, sigui quin sigui el botó que hi ha.
    private func advance() {
        for label in ["Continua", "Ara jo", "Salta aquest pas"] {
            let button = app.buttons[label].firstMatch
            if button.exists, button.isHittable { button.tap(); return }
        }
        XCTFail("No trobo com passar de pas")
    }

    /// Recorre lliçons senceres, pas a pas, dret i de costat: una captura de cada pas i, sense que ningú ho miri,
    /// les comprovacions que es poden fer amb els marcs de la pantalla. Per a l'agent provador-iphone.
    /// Quines lliçons: TEST_RUNNER_CLAU_LLICONS="48,52" a xcodebuild (per defecte, les dues últimes).
    /// TEST_RUNNER_CLAU_ORIENTACIONS="dret" o "costat" per fer-ne només una; TEST_RUNNER_CLAU_INSTRUMENT="real" per al micròfon.
    func testLlicons() {
        let env = ProcessInfo.processInfo.environment
        let total = 65
        let lessons = (env["CLAU_LLICONS"] ?? "").split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        let chosen = lessons.isEmpty ? [total - 1, total] : lessons
        let orientations: [(String, UIDeviceOrientation)] = [("dret", .portrait), ("costat", .landscapeLeft)]
            .filter { option in env["CLAU_ORIENTACIONS"].map { $0.contains(option.0) } ?? true }
        var report: [String] = []
        func note(_ text: String) { report.append(text); print("INFORME \(text)") }

        for (name, orientation) in orientations {
            XCUIDevice.shared.orientation = .portrait
            launch(instrument: env["CLAU_INSTRUMENT"] ?? "screen")
            for lesson in chosen {
                XCUIDevice.shared.orientation = .portrait
                open(lesson: lesson)
                XCUIDevice.shared.orientation = orientation
                sleep(2)
                let started = Date()
                defer { print("INFORME temps: lliçó \(lesson) \(name), \(Int(Date().timeIntervalSince(started))) s") }
                var step = 1
                while step <= 60 {
                    let tag = String(format: "l%02d-pas%02d-%@", lesson, step, name)
                    if app.staticTexts["Lliçó acabada."].exists || app.buttons["Torna al curs"].exists {
                        capture(String(format: "l%02d-final-%@", lesson, name))
                        break
                    }
                    // Un pas d'escoltar sona sol: es mira a mig exemple, quan la partitura ha de seguir la nota que sona.
                    let sounding = app.buttons["Sonant…"].exists
                    capture(tag)
                    check(tag, note)
                    if sounding {
                        sleep(6)
                        capture(tag + "-sonant")
                        check(tag + "-sonant", note)
                    }
                    if app.buttons["Comença"].exists, env["CLAU_TOCA"] == "1" {
                        tap("Comença")
                        sleep(7)
                        capture(tag + "-comptant")
                        check(tag + "-comptant", note)
                    }
                    let before = screenText()
                    if !advanceIfPossible() { note("\(tag): no trobo com passar de pas"); break }
                    usleep(700_000)
                    if screenText() == before { usleep(1_500_000) }
                    step += 1
                }
                XCUIDevice.shared.orientation = .portrait
                sleep(1)
                if app.buttons["Torna al curs"].exists { tap("Torna al curs") } else if app.buttons["Tanca la lliçó"].exists { tap("Tanca la lliçó") }
            }
        }
        XCUIDevice.shared.orientation = .portrait
        if report.isEmpty { note("cap problema als marcs de la pantalla") }
        let attachment = XCTAttachment(string: report.joined(separator: "\n"))
        attachment.name = "informe"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Tots els elements de la pantalla en una sola lectura: preguntar-los un per un triga una eternitat.
    private func flatten() -> [XCUIElementSnapshot] {
        guard let root = try? app.snapshot() else { return [] }
        var result: [XCUIElementSnapshot] = []
        var queue: [XCUIElementSnapshot] = [root]
        while let next = queue.popLast() {
            result.append(next)
            queue.append(contentsOf: next.children)
        }
        return result
    }

    /// Els textos de la pantalla, per saber si s'ha canviat de pas.
    private func screenText() -> String {
        flatten().filter { $0.elementType == .staticText }.map(\.label).joined(separator: "|")
    }

    /// El que es pot comprovar sense ulls: res fora de la pantalla, cap botó damunt de la partitura ni del teclat,
    /// tecles prou amples per a un dit, i els botons principals visibles.
    private func check(_ tag: String, _ note: (String) -> Void) {
        let all = flatten()
        guard let screen = all.first(where: { $0.elementType == .window })?.frame ?? all.first?.frame else { return }
        let keys = all.filter { $0.elementType == .button && $0.identifier.hasPrefix("tecla-") }.map(\.frame)
        if let tallest = keys.map(\.height).max() {
            let white = keys.filter { $0.height > tallest * 0.9 }
            if let narrow = white.map(\.width).min(), narrow < 30 { note("\(tag): tecla blanca de \(Int(narrow)) punts d'ample (menys de 30, massa estreta per a un dit)") }
            if keys.contains(where: { $0.minX < screen.minX - 1 || $0.maxX > screen.maxX + 1 }) { note("\(tag): hi ha tecles fora de la pantalla") }
        }
        let names: Set<String> = ["Continua", "Ara jo", "Comença", "Torna-hi", "Salta aquest pas", "Continua sense comprovar", "Sonant…",
                                  "Torna-ho a escoltar", "Escolta l'exemple"]
        let buttons = all.filter { $0.elementType == .button && names.contains($0.label) }
        let staff = all.first { $0.identifier == "pentagrama" }?.frame
        for button in buttons {
            let frame = button.frame
            if frame.maxY > screen.maxY + 1 || frame.minX < screen.minX - 1 || frame.maxX > screen.maxX + 1 { note("\(tag): el botó «\(button.label)» surt de la pantalla") }
            if let staff, !staff.isEmpty {
                // La partitura pot ser més alta que la pantalla i desplaçar-se: només compta la part visible.
                // També la retalla el ScrollView que la conté.
                var visible = staff.intersection(screen)
                for scroll in all where scroll.elementType == .scrollView && scroll.frame.intersects(staff) { visible = visible.intersection(scroll.frame) }
                let overlap = frame.intersection(visible)
                if !overlap.isNull, overlap.height > 4, overlap.width > 4 { note("\(tag): el botó «\(button.label)» tapa la partitura") }
            }
            if keys.contains(where: { let o = frame.intersection($0); return !o.isNull && o.height > 4 && o.width > 4 }) { note("\(tag): el botó «\(button.label)» tapa el teclat") }
        }
        if !buttons.isEmpty, !buttons.contains(where: { screen.contains($0.frame) }) { note("\(tag): cap botó per continuar dins de la pantalla") }
        if let text = all.first(where: { $0.elementType == .staticText && $0.frame.width > 0 && ($0.frame.maxX > screen.maxX + 1 || $0.frame.minX < screen.minX - 1) }) {
            note("\(tag): un text surt per un costat: «\(text.label.prefix(40))»")
        }
    }

    /// Com `advance`, però sense fallar la prova: diu si ha pogut passar de pas.
    private func advanceIfPossible() -> Bool {
        for label in ["Continua", "Ara jo", "Salta aquest pas", "Continua sense comprovar"] {
            let button = app.buttons[label].firstMatch
            if button.exists, button.isHittable { button.tap(); return true }
        }
        // De costat, el botó pot quedar a sota: es baixa una mica i es torna a provar.
        app.swipeUp(velocity: .slow)
        for label in ["Continua", "Ara jo", "Salta aquest pas", "Continua sense comprovar"] {
            let button = app.buttons[label].firstMatch
            if button.exists, button.isHittable { button.tap(); return true }
        }
        return false
    }

    /// Etapes 6 i 7: captures de les peces, dret i de costat, i les tecles del pas de les dues mans.
    func testEtapesSisISet() {
        for (name, orientation) in [("dret", UIDeviceOrientation.portrait), ("costat", .landscapeLeft)] {
            XCUIDevice.shared.orientation = .portrait
            launch(instrument: "screen")
            for (lesson, wanted, whole) in [(42, [1, 2, 8], 18), (47, [1, 7, 8, 10], 17)] {
                XCUIDevice.shared.orientation = .portrait
                open(lesson: lesson)
                XCUIDevice.shared.orientation = orientation
                sleep(2)
                for step in 1...whole + 1 {
                    if step > 1 { advance(); usleep(600_000) }
                    if wanted.contains(step) {
                        capture("s-l\(lesson)-pas\(step)-\(name)")
                        let keys = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tecla-'")).allElementsBoundByIndex
                        print("TECLES l\(lesson) pas \(step) \(name): \(keys.count); blanca \(keys.first.map { $0.frame.width } ?? 0)")
                    }
                    if step == (lesson == 42 ? 7 : 9) { sleep(5); capture("s-l\(lesson)-sona-\(name)") }
                    // La peça sencera: es mira el començament i el segon rengle mentre sona i mentre es toca.
                    if step >= whole {
                        if step > whole { tap("Comença") }
                        sleep(6); capture("s-l\(lesson)-pas\(step)a-\(name)")
                        sleep(24); capture("s-l\(lesson)-pas\(step)b-\(name)")
                    }
                }
                XCUIDevice.shared.orientation = .portrait
                sleep(1)
                tap("Tanca la lliçó")
            }
        }
        XCUIDevice.shared.orientation = .portrait
    }
}
