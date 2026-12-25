import SwiftUI

/// Paper crema, tinta fosca i llautó: l'aspecte de quadern que ja tenia la web de Clau.
enum Theme {
    static let paper = Color(red: 0.965, green: 0.941, blue: 0.894)
    static let card = Color(red: 0.992, green: 0.980, blue: 0.953)
    static let ink = Color(red: 0.169, green: 0.149, blue: 0.133)
    static let soft = Color(red: 0.169, green: 0.149, blue: 0.133).opacity(0.62)
    static let line = Color(red: 0.169, green: 0.149, blue: 0.133).opacity(0.14)
    static let brass = Color(red: 0.737, green: 0.506, blue: 0.157)
    /// El daurat barrejat amb la tinta: una tecla negra marcada.
    static let brassDark = Color(red: 0.510, green: 0.364, blue: 0.147)
    static let sage = Color(red: 0.420, green: 0.540, blue: 0.380)
    static let terra = Color(red: 0.710, green: 0.333, blue: 0.227)

    /// El color viu de cada nivell (l'estil per a nens, PLA-METODE-I-JOC.md): verd, taronja, blau, lila i vermell.
    /// Prou foscos perquè la lletra blanca dels botons es llegeixi bé.
    static func level(_ number: Int) -> Color {
        switch number {
        case 1: return Color(red: 0.180, green: 0.545, blue: 0.341)
        case 2: return Color(red: 0.851, green: 0.400, blue: 0.098)
        case 3: return Color(red: 0.137, green: 0.420, blue: 0.761)
        case 4: return Color(red: 0.490, green: 0.302, blue: 0.722)
        default: return Color(red: 0.800, green: 0.208, blue: 0.247)
        }
    }

    /// La lletra dels títols. Abans era de llibre (serif); ara és arrodonida, més amable per als nens.
    static func serif(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .rounded).weight(weight == .regular ? .medium : weight)
    }
}

/// El color del nivell de la lliçó oberta: els botons principals i els rètols el fan servir.
private struct LevelTintKey: EnvironmentKey {
    static let defaultValue = Theme.ink
}

extension EnvironmentValues {
    var levelTint: Color {
        get { self[LevelTintKey.self] }
        set { self[LevelTintKey.self] = newValue }
    }
}

/// Botó principal, gran i fàcil de tocar amb una mà al piano.
/// Amb `.controlSize(.small)` (la columna estreta de costat), els botons són més baixos.
struct PrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var size
    @Environment(\.levelTint) private var tint

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(size == .small ? .headline : .title3.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: size == .small ? 44 : 56)
            .foregroundStyle(Theme.card)
            .background(isEnabled ? tint : tint.opacity(0.25), in: RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct SecondaryButton: ButtonStyle {
    @Environment(\.controlSize) private var size

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(size == .small ? .headline : .title3.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: size == .small ? 44 : 56)
            .foregroundStyle(Theme.ink)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.ink.opacity(0.35), lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Col·loca fitxes una al costat de l'altra i salta de ratlla quan no hi caben.
struct Flow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(width: bounds.width, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (origins: [CGPoint], width: CGFloat, height: CGFloat) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (origins, widest, y + rowHeight)
    }
}
