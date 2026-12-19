import SwiftUI

/// A terminal colour scheme: default colours, cursor, selection and the 16 ANSI
/// colours. Stored as hex so both the UIKit terminal and SwiftUI previews can
/// read it.
struct TerminalTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let background: UInt
    let foreground: UInt
    let cursor: UInt
    let selection: UInt
    /// The 16 ANSI colours: black, red, green, yellow, blue, magenta, cyan,
    /// white, then their bright variants.
    let ansi: [UInt]

    var backgroundColor: Color { Color(hex: background) }
    var foregroundColor: Color { Color(hex: foreground) }
    var cursorColor: Color { Color(hex: cursor) }
    func ansiColor(_ index: Int) -> Color { Color(hex: ansi[index]) }

    static let storageKey = "terminalTheme"

    static func named(_ id: String) -> TerminalTheme {
        all.first { $0.id == id } ?? .harbor
    }

    /// The default: tuned to the app's slate so the terminal and its chrome
    /// read as one surface, with a soft pastel palette and a teal cursor.
    static let harbor = TerminalTheme(
        id: "harbor", name: "Harbor",
        background: 0x15171C, foreground: 0xD5DAE3, cursor: 0x22CCD9, selection: 0x2B4A5C,
        ansi: [0x2A2E37, 0xF07983, 0x7FD99A, 0xF0C674, 0x6CA8F5, 0xC397F0, 0x4FCFD9, 0xC3C9D4,
               0x596070, 0xFF949C, 0x9BE8B0, 0xFFD98F, 0x8FBEFF, 0xD7B3FF, 0x7FE2EA, 0xF2F4F8]
    )

    /// True black for OLED screens, with the Harbor palette.
    static let midnight = TerminalTheme(
        id: "midnight", name: "Midnight",
        background: 0x000000, foreground: 0xDCE0E8, cursor: 0x22CCD9, selection: 0x1F3A4A,
        ansi: [0x1E2128, 0xF07983, 0x7FD99A, 0xF0C674, 0x6CA8F5, 0xC397F0, 0x4FCFD9, 0xC3C9D4,
               0x596070, 0xFF949C, 0x9BE8B0, 0xFFD98F, 0x8FBEFF, 0xD7B3FF, 0x7FE2EA, 0xFFFFFF]
    )

    static let tokyoNight = TerminalTheme(
        id: "tokyo-night", name: "Tokyo Night",
        background: 0x1A1B26, foreground: 0xC0CAF5, cursor: 0xC0CAF5, selection: 0x283457,
        ansi: [0x15161E, 0xF7768E, 0x9ECE6A, 0xE0AF68, 0x7AA2F7, 0xBB9AF7, 0x7DCFFF, 0xA9B1D6,
               0x414868, 0xF7768E, 0x9ECE6A, 0xE0AF68, 0x7AA2F7, 0xBB9AF7, 0x7DCFFF, 0xC0CAF5]
    )

    static let dracula = TerminalTheme(
        id: "dracula", name: "Dracula",
        background: 0x282A36, foreground: 0xF8F8F2, cursor: 0xF8F8F2, selection: 0x44475A,
        ansi: [0x21222C, 0xFF5555, 0x50FA7B, 0xF1FA8C, 0xBD93F9, 0xFF79C6, 0x8BE9FD, 0xF8F8F2,
               0x6272A4, 0xFF6E6E, 0x69FF94, 0xFFFFA5, 0xD6ACFF, 0xFF92DF, 0xA4FFFF, 0xFFFFFF]
    )

    static let nord = TerminalTheme(
        id: "nord", name: "Nord",
        background: 0x2E3440, foreground: 0xD8DEE9, cursor: 0xD8DEE9, selection: 0x434C5E,
        ansi: [0x3B4252, 0xBF616A, 0xA3BE8C, 0xEBCB8B, 0x81A1C1, 0xB48EAD, 0x88C0D0, 0xE5E9F0,
               0x4C566A, 0xBF616A, 0xA3BE8C, 0xEBCB8B, 0x81A1C1, 0xB48EAD, 0x8FBCBB, 0xECEFF4]
    )

    static let gruvbox = TerminalTheme(
        id: "gruvbox", name: "Gruvbox",
        background: 0x282828, foreground: 0xEBDBB2, cursor: 0xEBDBB2, selection: 0x504945,
        ansi: [0x282828, 0xCC241D, 0x98971A, 0xD79921, 0x458588, 0xB16286, 0x689D6A, 0xA89984,
               0x928374, 0xFB4934, 0xB8BB26, 0xFABD2F, 0x83A598, 0xD3869B, 0x8EC07C, 0xEBDBB2]
    )

    static let solarized = TerminalTheme(
        id: "solarized-dark", name: "Solarized Dark",
        background: 0x002B36, foreground: 0x93A1A1, cursor: 0x93A1A1, selection: 0x0A4352,
        ansi: [0x073642, 0xDC322F, 0x859900, 0xB58900, 0x268BD2, 0xD33682, 0x2AA198, 0xEEE8D5,
               0x002B36, 0xCB4B16, 0x586E75, 0x657B83, 0x839496, 0x6C71C4, 0x93A1A1, 0xFDF6E3]
    )

    static let all: [TerminalTheme] = [harbor, midnight, tokyoNight, dracula, nord, gruvbox, solarized]
}

/// The cursor shape, persisted in settings.
enum TerminalCursorShape: String, CaseIterable, Identifiable {
    case block, bar, underline
    var id: String { rawValue }
    var title: String {
        switch self {
        case .block: return "Block"
        case .bar: return "Bar"
        case .underline: return "Underline"
        }
    }

    static let storageKey = "terminalCursor"
    static let blinkStorageKey = "terminalCursorBlink"
}

/// A miniature, static terminal rendered in a theme — used to preview themes
/// and font size in Settings.
struct TerminalPreview: View {
    let theme: TerminalTheme
    var fontSize: CGFloat = 12
    var cursor: TerminalCursorShape = .block
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: fontSize * 0.35) {
            line([("harbor", 2), ("@", 8), ("brig", 4), (" ~ ", 6), ("ls -la", -1)])
            if !compact {
                line([("drwxr-xr-x ", 8), ("src", 4)])
                line([("-rw-r--r-- ", 8), ("README.md", -1)])
                line([("-rwxr-xr-x ", 8), ("deploy.sh", 2)])
            }
            HStack(spacing: 0) {
                line([("harbor", 2), ("@", 8), ("brig", 4), (" ~ ", 6)])
                caret
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(compact ? 10 : 14)
        .background(theme.backgroundColor)
    }

    private var caret: some View {
        let w = fontSize * 0.6, h = fontSize * 1.2
        return Group {
            switch cursor {
            case .block: Rectangle().frame(width: w, height: h)
            case .bar: Rectangle().frame(width: 2, height: h).frame(width: w, alignment: .leading)
            case .underline: Rectangle().frame(width: w, height: 2).frame(height: h, alignment: .bottom)
            }
        }
        .foregroundStyle(theme.cursorColor)
    }

    /// Renders coloured segments; index -1 is the default foreground.
    private func line(_ parts: [(String, Int)]) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                Text(part.0).foregroundStyle(part.1 < 0 ? theme.foregroundColor : theme.ansiColor(part.1))
            }
        }
        .font(.custom("FiraCode-Regular", fixedSize: fontSize))
        .lineLimit(1)
        .fixedSize()
    }
}
