import SwiftUI

/// Harbor's visual language: a deep "harbor at night" slate with a teal accent,
/// quiet surfaces separated by hairlines rather than heavy fills, and one
/// spacing/radius scale. Centralized so the whole app reads as one system.
enum Theme {
    // MARK: Shape & spacing

    static let corner: CGFloat = 18
    static let smallCorner: CGFloat = 12
    static let tileCorner: CGFloat = 9
    static let spacing: CGFloat = 16

    // MARK: Surfaces

    // App background: a dark slate gray (not pure black), which reads better
    // under Liquid Glass and matches the agents-operator look.
    static let bg = Color(hex: 0x15171C)
    static let bgUI = UIColor(hex: 0x15171C)
    /// Rows and cards that sit on the background.
    static let surface = Color(hex: 0x1D2027)
    /// Controls that sit on a surface (keys, chips, fields).
    static let surfaceRaised = Color(hex: 0x272B34)
    /// 1pt separators and card outlines.
    static let hairline = Color.white.opacity(0.07)

    // MARK: Text

    static let textSecondary = Color(hex: 0x9AA3B2)
    static let textTertiary = Color(hex: 0x6B7382)

    // MARK: Accent & status

    static let accent = Color("AccentColor")
    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x22CCD9), Color(hex: 0x2E8DF6)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    // Slightly desaturated status colours: legible on slate without the neon
    // of the system green/yellow/red.
    static let success = Color(hex: 0x3DD68C)
    static let warning = Color(hex: 0xF2B84B)
    static let danger = Color(hex: 0xF2637A)

    // MARK: Type

    /// Monospaced UI text (addresses, fingerprints, commands).
    static func mono(_ style: Font.TextStyle = .footnote, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .monospaced).weight(weight)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: alpha
        )
    }
}

extension UIColor {
    convenience init(hex: UInt, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xff) / 255,
            green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255,
            alpha: alpha
        )
    }
}

extension HostColor {
    var color: Color {
        switch self {
        case .teal: return Color(hex: 0x22C7D4)
        case .blue: return Color(hex: 0x4C8DF6)
        case .purple: return Color(hex: 0x9A7BF5)
        case .pink: return Color(hex: 0xEC6AA8)
        case .orange: return Color(hex: 0xF2A13C)
        case .green: return Color(hex: 0x3DCB7C)
        case .red: return Color(hex: 0xF0616D)
        case .gray: return Color(hex: 0x8792A2)
        }
    }
}

/// A rounded surface with a hairline outline, used for cards throughout the app.
struct CardBackground: ViewModifier {
    var corner: CGFloat = Theme.corner
    func body(content: Content) -> some View {
        content
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
            )
    }
}

extension View {
    func card(corner: CGFloat = Theme.corner) -> some View { modifier(CardBackground(corner: corner)) }

    /// Fills the entire screen (under the status bar and tab bar) with the app
    /// background, placing the view on top. Use on each tab's root so short or
    /// empty screens aren't black outside their content.
    func harborBackground() -> some View {
        ZStack { Theme.bg.ignoresSafeArea(); self }
    }

    /// Styles a `List`/`Form` to sit on the app background instead of the
    /// system grouped gray. Pair with `harborRow()` on its rows or sections.
    func harborList() -> some View {
        scrollContentBackground(.hidden).background(Theme.bg.ignoresSafeArea())
    }

    /// The app's row surface for `List`/`Form` content.
    func harborRow() -> some View {
        listRowBackground(Theme.surface).listRowSeparatorTint(Theme.hairline)
    }

    /// Small-caps style section title used above card groups.
    func sectionTitle() -> some View {
        font(.caption.weight(.semibold))
            .tracking(0.6)
            .foregroundStyle(Theme.textTertiary)
    }
}
