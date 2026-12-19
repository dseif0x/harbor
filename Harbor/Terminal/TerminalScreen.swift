import SwiftUI
import SwiftTerm
import Observation

/// Lets SwiftUI reach into the UIKit terminal (dismiss the keyboard) and shares
/// the "ctrl armed" state so a following keystroke becomes a control code.
@Observable
final class TerminalController {
    @ObservationIgnored weak var view: TerminalView?
    var ctrlArmed = false
    func dismissKeyboard() { _ = view?.resignFirstResponder() }
    func focus() { _ = view?.becomeFirstResponder() }
}

/// The terminal font. Fira Code gives a clean, modern monospace; we fall back
/// to the system monospace if it fails to load. (SwiftTerm renders per cell, so
/// Fira Code's programming ligatures are not combined — glyphs only.)
enum TerminalFont {
    static func mono(_ size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        let name = weight == .bold ? "FiraCode-Bold" : (weight == .light ? "FiraCode-Light" : "FiraCode-Regular")
        return UIFont(name: name, size: size) ?? .monospacedSystemFont(ofSize: size, weight: weight)
    }
}

/// Bridges SwiftTerm's UIKit `TerminalView` into SwiftUI and wires it to an
/// `SSHSession`: server bytes are fed in, keystrokes and resizes go back out.
struct TerminalScreen: UIViewRepresentable {
    let session: SSHSession
    let controller: TerminalController
    var fontSize: CGFloat = 13
    var theme: TerminalTheme = .harbor
    var cursor: TerminalCursorShape = .block
    var cursorBlink = true

    func makeCoordinator() -> Coordinator { Coordinator(session: session, controller: controller) }

    func makeUIView(context: Context) -> TerminalView {
        let view = TerminalView()
        view.terminalDelegate = context.coordinator
        // Suppress SwiftTerm's built-in keyboard accessory; Harbor shows its own
        // key bar, so we don't want two stacked rows.
        view.inputAccessoryView = nil
        view.keyboardAppearance = .dark
        view.indicatorStyle = .white
        apply(to: view, coordinator: context.coordinator)
        // SwiftTerm's setupOptions() (run during init/layout) copies the native
        // background into layer.backgroundColor and then resets the native color
        // to clear — stomping a value we set synchronously here. Re-apply after
        // the current runloop, once the terminal is fully initialized, so the
        // setter takes the layer-updating path.
        DispatchQueue.main.async { [self] in
            applyColors(view)
            applyCursor(view)
        }
        controller.view = view

        // Server → terminal.
        session.onShellData = { [weak view] data in
            guard let view else { return }
            view.feed(byteArray: ArraySlice(Array(data)))
        }
        context.coordinator.terminalView = view
        return view
    }

    func updateUIView(_ uiView: TerminalView, context: Context) {
        apply(to: uiView, coordinator: context.coordinator)
    }

    /// Pushes font, colours and cursor into the terminal, touching only what
    /// changed so an unrelated SwiftUI update doesn't re-layout the grid.
    private func apply(to view: TerminalView, coordinator: Coordinator) {
        if coordinator.appliedFontSize != fontSize {
            coordinator.appliedFontSize = fontSize
            let regular = TerminalFont.mono(fontSize)
            let bold = TerminalFont.mono(fontSize, weight: .bold)
            view.setFonts(normal: regular, bold: bold, italic: regular, boldItalic: bold)
        }
        if coordinator.appliedTheme != theme {
            coordinator.appliedTheme = theme
            applyColors(view)
        }
        keepTransparent(view)
        let style = cursorStyle
        if coordinator.appliedCursor != style {
            coordinator.appliedCursor = style
            applyCursor(view)
        }
    }

    private var cursorStyle: CursorStyle {
        switch cursor {
        case .block: return cursorBlink ? .blinkBlock : .steadyBlock
        case .bar: return cursorBlink ? .blinkBar : .steadyBar
        case .underline: return cursorBlink ? .blinkUnderline : .steadyUnderline
        }
    }

    /// SwiftTerm never fills default-background cells: `draw` clears them to
    /// transparent and relies on `layer.backgroundColor` showing through. That
    /// only works while the view is non-opaque — an opaque view gets a graphics
    /// context without alpha, where the clear comes out black. So we must not
    /// set `UIView.backgroundColor` (which can flip the view opaque), and we
    /// re-assert non-opaque here.
    private func keepTransparent(_ view: TerminalView) {
        guard view.isOpaque || view.layer.isOpaque else { return }
        view.isOpaque = false
        view.layer.isOpaque = false
        view.setNeedsDisplay()
    }

    private func applyCursor(_ view: TerminalView) {
        view.setCursorStyle(cursorStyle)
    }

    /// Paints the terminal in the selected theme: the ANSI palette, default
    /// colours, cursor and selection. The background is carried by the layer
    /// colour (see `keepTransparent`).
    private func applyColors(_ view: TerminalView) {
        let bg = UIColor(hex: theme.background)
        let fg = UIColor(hex: theme.foreground)
        view.installColors(theme.ansi.map {
            SwiftTerm.Color(red8: UInt16(($0 >> 16) & 0xff), green8: UInt16(($0 >> 8) & 0xff), blue8: UInt16($0 & 0xff))
        })
        view.nativeForegroundColor = fg
        view.nativeBackgroundColor = bg
        view.layer.backgroundColor = bg.cgColor
        keepTransparent(view)
        view.caretColor = UIColor(hex: theme.cursor)
        view.caretTextColor = bg
        view.selectedTextBackgroundColor = UIColor(hex: theme.selection)
        view.selectedTextForegroundColor = fg
        view.selectionHandleColor = UIColor(hex: theme.cursor)
    }

    final class Coordinator: NSObject, TerminalViewDelegate {
        let session: SSHSession
        let controller: TerminalController
        weak var terminalView: TerminalView?
        // What has been pushed into the view, so updates only apply changes.
        var appliedFontSize: CGFloat?
        var appliedTheme: TerminalTheme?
        var appliedCursor: CursorStyle?
        init(session: SSHSession, controller: TerminalController) {
            self.session = session
            self.controller = controller
        }

        // SwiftTerm invokes these on the main thread.
        func send(source: TerminalView, data: ArraySlice<UInt8>) {
            MainActor.assumeIsolated {
                var bytes = Array(data)
                // If ctrl is armed, turn the next single character into its
                // control code (e.g. ctrl + d -> 0x04), then disarm.
                if controller.ctrlArmed {
                    controller.ctrlArmed = false
                    if bytes.count == 1 { bytes[0] = Self.controlByte(bytes[0]) }
                }
                session.sendToShell(Data(bytes))
            }
        }

        /// Maps a printable byte to its control code the way a keyboard ctrl does.
        static func controlByte(_ b: UInt8) -> UInt8 {
            switch b {
            case 0x61...0x7a: return b - 0x60   // a-z -> 0x01-0x1a
            case 0x41...0x5f: return b - 0x40   // @A-Z[\]^_ -> 0x00-0x1f
            default: return b
            }
        }

        func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) {
            MainActor.assumeIsolated { session.resizeTerminal(cols: newCols, rows: newRows) }
        }

        func setTerminalTitle(source: TerminalView, title: String) {
            MainActor.assumeIsolated { session.terminalTitle = title.isEmpty ? nil : title }
        }
        func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
        func scrolled(source: TerminalView, position: Double) {}
        func requestOpenLink(source: TerminalView, link: String, params: [String : String]) {
            if let url = URL(string: link) { MainActor.assumeIsolated { UIApplication.shared.open(url) } }
        }
        func bell(source: TerminalView) {
            MainActor.assumeIsolated { UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.7) }
        }
        func clipboardCopy(source: TerminalView, content: Data) {
            if let s = String(data: content, encoding: .utf8) { UIPasteboard.general.string = s }
        }
        func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
    }
}
