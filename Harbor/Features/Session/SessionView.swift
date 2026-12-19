import SwiftUI

/// One session's terminal + key bar, embedded in the Terminal tab. Several of
/// these are kept alive at once (one per open session) and only the active one
/// is shown, so switching sessions preserves scrollback.
struct SessionPane: View {
    let session: SSHSession
    let active: Bool
    var fontSize: CGFloat = 13
    var theme: TerminalTheme = .harbor

    @Environment(SessionManager.self) private var sessions
    @AppStorage(TerminalCursorShape.storageKey) private var cursor: TerminalCursorShape = .block
    @AppStorage(TerminalCursorShape.blinkStorageKey) private var cursorBlink = true

    @State private var terminal = TerminalController()
    @State private var showLog = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                // A small gutter keeps glyphs off the screen edge and the
                // rounded display corners.
                TerminalScreen(session: session, controller: terminal, fontSize: fontSize,
                               theme: theme, cursor: cursor, cursorBlink: cursorBlink)
                    .padding(.horizontal, 8)
                    .padding(.top, 6)

                if session.status.isTransitional {
                    ConnectingBanner(status: session.status)
                        .padding(.top, 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                if let ended {
                    theme.backgroundColor.opacity(0.72)
                        .transition(.opacity)
                    ended
                        .frame(maxHeight: .infinity)
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundColor)
            .animation(.snappy(duration: 0.28), value: session.status)

            KeyBar(session: session, terminal: terminal)
        }
        .sheet(isPresented: $showLog) { ConnectionLogView(session: session) }
    }

    /// The card shown over the terminal once a session has failed or ended.
    private var ended: SessionEndedCard? {
        switch session.status {
        case .failed(let message):
            return SessionEndedCard(
                icon: "exclamationmark.triangle.fill", tint: Theme.warning,
                title: "Couldn't connect", message: message,
                secondary: .init(title: "View log", systemImage: "doc.text.magnifyingglass") { showLog = true },
                primary: .init(title: "Retry", systemImage: "arrow.clockwise") { Task { await session.connect() } })
        case .disconnected(let reason):
            return SessionEndedCard(
                icon: "bolt.horizontal.circle.fill", tint: Theme.textSecondary,
                title: "Disconnected", message: reason ?? "This session has ended.",
                secondary: .init(title: "Close", systemImage: "xmark") { sessions.close(session) },
                primary: .init(title: "Reconnect", systemImage: "arrow.clockwise") { Task { await session.connect() } })
        default:
            return nil
        }
    }
}

/// A floating capsule shown while a session is connecting or reconnecting.
struct ConnectingBanner: View {
    let status: ConnectionStatus
    var body: some View {
        HStack(spacing: 9) {
            ProgressView().controlSize(.small).tint(Theme.warning)
            Text(status.label)
                .font(.footnote.weight(.medium))
                .contentTransition(.opacity)
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .harborGlass(Capsule())
    }
}

/// Shown over the terminal when a connection fails or ends.
struct SessionEndedCard: View {
    struct Action {
        let title: String
        let systemImage: String
        let run: () -> Void
    }

    let icon: String
    let tint: Color
    let title: String
    let message: String
    let secondary: Action
    let primary: Action

    var body: some View {
        VStack(spacing: 0) {
            Circle()
                .fill(tint.opacity(0.14))
                .frame(width: 56, height: 56)
                .overlay(Image(systemName: icon).font(.system(size: 24, weight: .medium)).foregroundStyle(tint))
            Text(title).font(.headline).padding(.top, 14)
            Text(message)
                .font(.footnote).foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center).lineSpacing(2)
                .textSelection(.enabled)
                .padding(.top, 6)
            HStack(spacing: 10) {
                Button(action: secondary.run) {
                    Label(secondary.title, systemImage: secondary.systemImage).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Theme.textSecondary)
                Button(action: primary.run) {
                    Label(primary.title, systemImage: primary.systemImage).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .font(.subheadline.weight(.semibold))
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(.top, 20)
        }
        .padding(22)
        .frame(maxWidth: 360)
        .card(corner: 24)
        .shadow(color: .black.opacity(0.35), radius: 30, y: 12)
        .padding(20)
    }
}

/// The key cap look used by the accessory key row.
struct KeyCapStyle: ButtonStyle {
    var active = false
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        configuration.label
            .font(.system(size: 14, weight: .medium, design: .monospaced))
            .foregroundStyle(active ? Color.black.opacity(0.85) : Color.primary.opacity(0.9))
            .padding(.horizontal, 6)
            .frame(minWidth: 38, minHeight: 34)
            .background(
                active ? AnyShapeStyle(Theme.accent)
                    : AnyShapeStyle(configuration.isPressed ? Color.white.opacity(0.2) : Theme.surfaceRaised),
                in: shape
            )
            .overlay(shape.strokeBorder(Color.white.opacity(active ? 0 : 0.06), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .animation(.snappy(duration: 0.18), value: active)
            .contentShape(Rectangle())
    }
}

/// The accessory key row with a pinned keyboard show/hide button.
struct KeyBar: View {
    let session: SSHSession
    @Bindable var terminal: TerminalController

    @State private var keyboardUp = false
    @State private var taps = 0

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    key("esc") { send("\u{1b}") }
                    key("tab") { send("\t") }
                    Button { terminal.ctrlArmed.toggle(); taps += 1 } label: { Text("ctrl") }
                        .buttonStyle(KeyCapStyle(active: terminal.ctrlArmed))
                        .accessibilityAddTraits(terminal.ctrlArmed ? .isSelected : [])
                    separator
                    Group {
                        key(systemImage: "arrow.left", label: "Left") { send("\u{1b}[D") }
                        key(systemImage: "arrow.up", label: "Up") { send("\u{1b}[A") }
                        key(systemImage: "arrow.down", label: "Down") { send("\u{1b}[B") }
                        key(systemImage: "arrow.right", label: "Right") { send("\u{1b}[C") }
                    }
                    // Holding an arrow repeats it, like a hardware keyboard.
                    .buttonRepeatBehavior(.enabled)
                    separator
                    key("~") { send("~") }
                    key("/") { send("/") }
                    key("-") { send("-") }
                    key("|") { send("|") }
                    separator
                    key("^C") { send("\u{03}") }
                    key("^D") { send("\u{04}") }
                    key("^Z") { send("\u{1a}") }
                }
                .padding(.leading, 10)
                .padding(.trailing, 22)
                .padding(.vertical, 7)
            }
            // Fade keys out under the pinned button instead of clipping them.
            .mask(
                HStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 22)
                }
            )

            Button {
                if keyboardUp { terminal.dismissKeyboard() } else { terminal.focus() }
            } label: {
                Image(systemName: keyboardUp ? "keyboard.chevron.compact.down" : "keyboard")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(keyboardUp ? "Hide keyboard" : "Show keyboard")
        }
        .background(Theme.surface)
        .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: taps)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardUp = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardUp = false
        }
    }

    private var separator: some View {
        Capsule().fill(Theme.hairline).frame(width: 1, height: 18).padding(.horizontal, 3)
    }

    private func key(_ label: String, _ action: @escaping () -> Void) -> some View {
        Button { action(); taps += 1 } label: { Text(label) }
            .buttonStyle(KeyCapStyle())
    }

    private func key(systemImage: String, label: String, _ action: @escaping () -> Void) -> some View {
        Button { action(); taps += 1 } label: {
            Image(systemName: systemImage).font(.system(size: 13, weight: .semibold))
        }
        .buttonStyle(KeyCapStyle())
        .accessibilityLabel(label)
    }

    private func send(_ s: String) {
        var text = s
        if terminal.ctrlArmed, let scalar = s.unicodeScalars.first, scalar.value >= 0x40 {
            text = String(UnicodeScalar(scalar.value & 0x1f) ?? scalar)
            terminal.ctrlArmed = false
        }
        session.sendToShell(Data(text.utf8))
    }
}
