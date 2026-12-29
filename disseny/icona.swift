import SwiftUI
import AppKit

/// La icona: el personatge rient, damunt d'un tros de teclat.
struct Icon: View {
    var top = Color(red: 0.22, green: 0.24, blue: 0.50)
    var bottom = Color(red: 0.10, green: 0.11, blue: 0.29)
    /// Alt del teclat, mida i lloc del personatge. A l'Android la icona es retalla: tot ha d'anar més al centre.
    var keys: CGFloat = 210
    var guide: CGFloat = 440
    var lift: CGFloat = -85
    var zoom: CGFloat = 1
    var body: some View {
        ZStack {
            LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
            // El teclat, a baix: tecles blanques sobre una base grisa i les negres de dues en dues i de tres en tres.
            // Continua pels costats i per sota, perquè a l'Android, que ho encongeix tot, no se'n vegi el final.
            Canvas { c, size in
                let w: CGFloat = 1024 / 7, top = 1024 - keys
                c.fill(Path(CGRect(x: -2048, y: top, width: 5120, height: 1024)), with: .color(Color(red: 0.80, green: 0.78, blue: 0.76)))
                for n in -14..<21 {
                    let x = CGFloat(n) * w
                    c.fill(Path(roundedRect: CGRect(x: x + 3, y: top, width: w - 6, height: 1024), cornerRadius: 18), with: .color(.white))
                }
                for n in -14..<21 where [0, 1, 3, 4, 5].contains(((n % 7) + 7) % 7) {
                    let x = CGFloat(n + 1) * w - 40
                    c.fill(Path(roundedRect: CGRect(x: x, y: top - 20, width: 80, height: keys * 0.61 + 20), cornerRadius: 12),
                           with: .color(Color(red: 0.169, green: 0.149, blue: 0.133)))
                }
            }
            .frame(width: 1024, height: 1024)
            Canvas { c, size in
                GuideDrawing.draw(GuidePose(laughing: true, mouthOpen: true), in: &c, size: size)
            }
            .frame(width: guide, height: guide * 1.5)
            .rotationEffect(.degrees(-5))
            .shadow(color: .black.opacity(0.18), radius: 18, y: 12)
            .offset(y: lift)
        }
        .frame(width: 1024, height: 1024)
        .scaleEffect(zoom)
        .frame(width: 1024, height: 1024)
        .background(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom))
        .clipped()
    }
}

@main
struct Render {
    @MainActor static func main() {
        let icons: [(String, Icon)] = [
            ("iphone", Icon()),
            // A l'Android només es veu el quadrat del mig (683 de 1024) i, segur, el cercle de 626: el teclat comença més amunt
            // i el personatge és més petit.
            ("android", Icon(zoom: 0.70)),
        ]
        for (name, icon) in icons {
            let renderer = ImageRenderer(content: icon)
            renderer.scale = 1
            guard let image = renderer.cgImage else { fatalError() }
            let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
            try! png.write(to: URL(fileURLWithPath: "build/icona/\(name).png"))
        }
    }
}
