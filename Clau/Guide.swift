import SwiftUI

/// Com està el personatge guia: una clau de sol amb ulls.
enum GuideMood: Equatable {
    /// Quiet: respira i parpelleja.
    case idle
    /// Saluda a l'inici de la lliçó.
    case hello
    /// Content: fa un bot amb els ulls tancats de riure.
    case happy
    /// «Gairebé!»: mou el cap i mira de reüll, sense posar-se trist.
    case almost
    /// Balla quan s'acaba la lliçó.
    case dance
}

/// El personatge guia. `trigger` canvia cada vegada que ha de reaccionar de nou (cada tecla bona, per exemple),
/// i `beat` a cada cop del metrònom, perquè mogui el cap al pols.
/// Amb «Reduir el moviment» no es mou de lloc: només li canvia la cara.
struct GuideView: View {
    var mood: GuideMood = .idle
    var trigger: Int = 0
    var beat: Int? = nil
    var size: CGFloat = 60

    @State private var moodStart = Date()
    @State private var beatStart: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let now = timeline.date
            let pose = GuidePose.at(mood: mood, since: now.timeIntervalSince(moodStart),
                                    sinceBeat: beatStart.map { now.timeIntervalSince($0) },
                                    clock: now.timeIntervalSinceReferenceDate, still: reduceMotion)
            Canvas { context, canvas in
                GuideDrawing.draw(pose, in: &context, size: canvas)
            }
        }
        .frame(width: size, height: size * 1.5)
        .accessibilityHidden(true)
        .onChange(of: mood) { moodStart = Date() }
        .onChange(of: trigger) { moodStart = Date() }
        .onChange(of: beat) { if beat != nil { beatStart = Date() } }
    }
}

/// On és cada part del personatge en un moment donat.
struct GuidePose {
    var hop: CGFloat = 0
    var tilt: Double = 0
    var squash: CGFloat = 1
    /// 0 obert, 1 tancat.
    var blink: CGFloat = 0
    var laughing = false
    var mouthOpen = false
    var oh = false
    var look: CGFloat = 0

    static func at(mood: GuideMood, since t: TimeInterval, sinceBeat: TimeInterval?, clock: TimeInterval, still: Bool) -> GuidePose {
        var pose = GuidePose()
        // Parpelleja cada tres segons i mig, una mica.
        let blinkPhase = clock.truncatingRemainder(dividingBy: 3.6)
        if blinkPhase < 0.14 { pose.blink = CGFloat(sin(blinkPhase / 0.14 * .pi)) }
        // Respira.
        pose.squash = 1 + 0.015 * CGFloat(sin(clock * 2.4))
        switch mood {
        case .idle:
            break
        case .hello:
            if t < 1.4 {
                pose.tilt = 9 * sin(t * 2 * .pi * 1.4) * (1 - t / 1.4)
                pose.hop = -6 * CGFloat(abs(sin(t * .pi * 2.8))) * CGFloat(1 - t / 1.4)
                pose.mouthOpen = true
            }
        case .happy:
            if t < 0.8 {
                pose.laughing = true
                pose.mouthOpen = true
                let p = min(t / 0.42, 1)
                pose.hop = -11 * CGFloat(sin(p * .pi))
                if t < 0.08 { pose.squash = 0.93 } else if p >= 1 { pose.squash = 1 }
            }
        case .almost:
            if t < 1.2 {
                pose.oh = true
                pose.look = -2.6
                if t < 0.6 { pose.tilt = 8 * sin(t * 4 * .pi) * (1 - t / 0.6) }
            }
        case .dance:
            pose.laughing = true
            pose.mouthOpen = true
            pose.tilt = 11 * sin(clock * 2 * .pi * 0.9)
            pose.hop = -7 * CGFloat(abs(sin(clock * 2 * .pi * 0.9)))
        }
        // Mou el cap al pols.
        if let b = sinceBeat, b < 0.28 { pose.tilt += -7 * sin(b / 0.28 * .pi) }
        if still { pose.hop = 0; pose.tilt = 0; pose.squash = 1 }
        return pose
    }
}

/// El dibuix, en una caixa de 100 × 150 que s'escala a la mida que toqui.
enum GuideDrawing {
    /// L'arc de Sant Martí del rínxol i de la cua: quatre franges a dalt (de 4 a 70) i dues a baix (de 126 a 147).
    /// El tros que queda darrere la panxa no es veu.
    static let rainbow: [Color] = [Color(red: 0.89, green: 0.01, blue: 0.01), Color(red: 1, green: 0.55, blue: 0),
                                   Color(red: 1, green: 0.93, blue: 0), Color(red: 0, green: 0.50, blue: 0.15),
                                   Color(red: 0, green: 0.30, blue: 1), Color(red: 0.46, green: 0.03, blue: 0.53)]
    static let bands: [(CGFloat, CGFloat)] = [(4, 20.5), (20.5, 37), (37, 53.5), (53.5, 70), (126, 138), (138, 147)]
    static var rainbowGradient: Gradient {
        Gradient(stops: rainbow.indices.flatMap { i in
            [Gradient.Stop(color: rainbow[i], location: (bands[i].0 - 4) / 143), Gradient.Stop(color: rainbow[i], location: (bands[i].1 - 4) / 143)]
        })
    }
    /// La cara, taronja daurat com les estrelles, amb una vora més fosca perquè es vegi sobre el paper.
    static let body = Color(red: 0.976, green: 0.659, blue: 0.145)
    static let edge = Color(red: 0.788, green: 0.455, blue: 0.039)
    static let ink = Color(red: 0.169, green: 0.149, blue: 0.133)
    static let light = Color.white
    static let cheek = Color(red: 0.93, green: 0.36, blue: 0.42)
    static let mouth = Color(red: 0.85, green: 0.25, blue: 0.30)

    static func draw(_ pose: GuidePose, in context: inout GraphicsContext, size: CGSize) {
        let k = min(size.width / 100, size.height / 150)
        var c = context
        c.translateBy(x: (size.width - 100 * k) / 2, y: (size.height - 150 * k) / 2)
        c.scaleBy(x: k, y: k)
        // Gira i bota des dels peus.
        c.translateBy(x: 50, y: 146 + pose.hop)
        c.rotate(by: .degrees(pose.tilt))
        c.scaleBy(x: 2 - pose.squash, y: pose.squash)
        c.translateBy(x: -50, y: -146)

        // La línia de la clau: el rínxol de dalt, el pal i la cua, darrere del cos.
        var line = Path()
        line.move(to: CGPoint(x: 40, y: 82))
        line.addCurve(to: CGPoint(x: 57, y: 16), control1: CGPoint(x: 44, y: 56), control2: CGPoint(x: 60, y: 38))
        line.addCurve(to: CGPoint(x: 44, y: 22), control1: CGPoint(x: 55, y: 2), control2: CGPoint(x: 42, y: 8))
        line.addCurve(to: CGPoint(x: 62, y: 74), control1: CGPoint(x: 46, y: 40), control2: CGPoint(x: 60, y: 54))
        line.move(to: CGPoint(x: 56, y: 118))
        line.addCurve(to: CGPoint(x: 42, y: 140), control1: CGPoint(x: 60, y: 130), control2: CGPoint(x: 54, y: 142))
        let tail = Path(ellipseIn: CGRect(x: 30, y: 132, width: 15, height: 15))
        let belly = Path(ellipseIn: CGRect(x: 17, y: 66, width: 66, height: 62))
        // Primer la vora fosca, i a sobre el color.
        c.stroke(line, with: .color(edge), style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
        c.stroke(tail, with: .color(edge), lineWidth: 3)
        c.stroke(belly, with: .color(edge), lineWidth: 3)
        c.stroke(line, with: .linearGradient(rainbowGradient, startPoint: CGPoint(x: 0, y: 4), endPoint: CGPoint(x: 0, y: 147)),
                 style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
        // La bola de la cua.
        c.fill(tail, with: .color(rainbow[5]))
        // El cos: la panxa rodona de la clau, on hi ha la cara.
        c.fill(belly, with: .color(body))

        // Galtes.
        for x in [24.0, 64.0] {
            c.fill(Path(ellipseIn: CGRect(x: x, y: 103, width: 12, height: 7)), with: .color(cheek.opacity(0.55)))
        }
        // Ulls.
        for x in [39.0, 61.0] {
            if pose.laughing {
                // Ulls de riure: ^ ^
                var arc = Path()
                arc.move(to: CGPoint(x: x - 6.5, y: 95))
                arc.addQuadCurve(to: CGPoint(x: x + 6.5, y: 95), control: CGPoint(x: x, y: 84))
                c.stroke(arc, with: .color(ink), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
            } else {
                let open = max(1 - pose.blink, 0.08)
                let h = 19 * open
                let eye = Path(ellipseIn: CGRect(x: x - 8, y: 92 - h / 2, width: 16, height: h))
                c.fill(eye, with: .color(light))
                c.stroke(eye, with: .color(edge), lineWidth: 1.5)
                if open > 0.3 {
                    let px = x + 1.2 + pose.look, py = 93.0
                    c.fill(Path(ellipseIn: CGRect(x: px - 4.4, y: py - 4.4 * open, width: 8.8, height: 8.8 * open)), with: .color(ink))
                    c.fill(Path(ellipseIn: CGRect(x: px - 2.8, y: py - 3.2 * open, width: 2.6, height: 2.6 * open)), with: .color(light))
                }
            }
        }
        // Boca.
        if pose.oh {
            c.fill(Path(ellipseIn: CGRect(x: 46.5, y: 106, width: 7, height: 8)), with: .color(mouth))
            c.stroke(Path(ellipseIn: CGRect(x: 46.5, y: 106, width: 7, height: 8)), with: .color(ink), lineWidth: 2)
        } else if pose.mouthOpen {
            var open = Path()
            open.move(to: CGPoint(x: 41, y: 106))
            open.addQuadCurve(to: CGPoint(x: 59, y: 106), control: CGPoint(x: 50, y: 122))
            open.closeSubpath()
            c.fill(open, with: .color(mouth))
            c.stroke(open, with: .color(ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        } else {
            var smile = Path()
            smile.move(to: CGPoint(x: 42, y: 107))
            smile.addQuadCurve(to: CGPoint(x: 58, y: 107), control: CGPoint(x: 50, y: 115))
            c.stroke(smile, with: .color(ink), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        }
    }
}
