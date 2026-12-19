import SwiftUI

/// The Terminal tab: a chip bar across open sessions (like Termius), the active
/// session's terminal below, and per-session actions in the nav bar.
struct TerminalTab: View {
    @Environment(SessionManager.self) private var sessions
    @Environment(AppStore.self) private var store

    @State private var showPicker = false
    @State private var showSFTP = false
    @State private var showSnippets = false
    @State private var showLog = false
    @AppStorage("terminalFontSize") private var fontSize: Double = 13
    @AppStorage(TerminalTheme.storageKey) private var themeID = TerminalTheme.harbor.id

    private var theme: TerminalTheme { .named(themeID) }

    private var active: SSHSession? {
        guard let a = sessions.active, sessions.sessions.contains(where: { $0.id == a.id }) else {
            return sessions.sessions.last
        }
        return a
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Behind an open terminal the whole screen takes the terminal
                // theme's background, so the bars blend into it.
                (sessions.sessions.isEmpty ? Theme.bg : theme.backgroundColor).ignoresSafeArea()

                if sessions.sessions.isEmpty {
                    EmptyState(icon: "terminal", title: "No open sessions",
                               message: "Connect to a host to open a terminal. Open sessions appear as tabs along the top.",
                               actionTitle: "Open a host", actionIcon: "bolt.horizontal.fill") { showPicker = true }
                } else {
                    ForEach(sessions.sessions) { s in
                        SessionPane(session: s, active: s.id == active?.id, fontSize: CGFloat(fontSize), theme: theme)
                            .opacity(s.id == active?.id ? 1 : 0)
                            .allowsHitTesting(s.id == active?.id)
                    }
                }
            }
            .animation(.easeInOut(duration: 0.16), value: active?.id)
            .safeAreaInset(edge: .top, spacing: 0) {
                // Only show the switcher when there's more than one session, so a
                // single session doesn't stack two bars.
                if sessions.sessions.count > 1 { sessionBar }
            }
            .navigationTitle(active?.host.displayName ?? "Terminal")
            .navigationSubtitle(subtitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showPicker) {
                HostPickerView { host in sessions.open(host); showPicker = false }
            }
            .sheet(isPresented: $showSFTP) {
                if let active { NavigationStack { SFTPBrowserView(session: active) } }
            }
            .sheet(isPresented: $showSnippets) {
                SnippetPickerView { snippet in active?.runSnippet(snippet); showSnippets = false }
            }
            .sheet(isPresented: $showLog) {
                if let active { ConnectionLogView(session: active) }
            }
        }
    }

    /// The remote shell's window title (e.g. `user@host: ~/src`), when it sets
    /// one that adds something beyond the host name.
    private var subtitle: String {
        guard let active, let title = active.terminalTitle, title != active.host.displayName else { return "" }
        return title
    }

    // MARK: Session chip bar

    private var sessionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(sessions.sessions) { s in
                    sessionChip(s)
                }
                Button { showPicker = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 34, height: 34)
                        .background(Theme.surfaceRaised.opacity(0.7), in: Circle())
                        .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: 1))
                }
                .buttonStyle(PressScaleStyle(scale: 0.92))
                .accessibilityLabel("New session")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    }

    /// Disambiguates duplicate sessions to the same host (e.g. "brute 2").
    private func chipLabel(_ s: SSHSession) -> String {
        let same = sessions.sessions.filter { $0.host.id == s.host.id }
        guard same.count > 1, let idx = same.firstIndex(where: { $0.id == s.id }) else {
            return s.host.displayName
        }
        return "\(s.host.displayName) \(idx + 1)"
    }

    private func sessionChip(_ s: SSHSession) -> some View {
        let isActive = s.id == active?.id
        let tint = s.host.color.color
        return HStack(spacing: 8) {
            StatusDot(status: s.status, size: 7)
            Text(chipLabel(s))
                .font(.subheadline.weight(isActive ? .semibold : .regular))
                .foregroundStyle(isActive ? Color.primary : Theme.textSecondary)
                .lineLimit(1)
            Button { withAnimation(.snappy) { sessions.close(s) } } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close \(chipLabel(s))")
        }
        .padding(.leading, 12).padding(.trailing, 5)
        .frame(height: 34)
        .background(isActive ? AnyShapeStyle(tint.opacity(0.16)) : AnyShapeStyle(Theme.surfaceRaised.opacity(0.7)), in: Capsule())
        .overlay(Capsule().strokeBorder(isActive ? tint.opacity(0.5) : Theme.hairline, lineWidth: 1))
        .contentShape(Capsule())
        .onTapGesture { sessions.active = s }
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    @ToolbarContentBuilder private var toolbarContent: some ToolbarContent {
        if let active {
            ToolbarItem(placement: .topBarLeading) {
                Button { showLog = true } label: { StatusPill(status: active.status) }
                    .tint(.primary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ControlGroup {
                        Button { fontSize = max(9, fontSize - 1) } label: { Label("Smaller", systemImage: "textformat.size.smaller") }
                            .disabled(fontSize <= 9)
                        Button { fontSize = min(22, fontSize + 1) } label: { Label("Larger", systemImage: "textformat.size.larger") }
                            .disabled(fontSize >= 22)
                    }
                    Picker(selection: $themeID) {
                        ForEach(TerminalTheme.all) { Text($0.name).tag($0.id) }
                    } label: { Label("Theme", systemImage: "paintpalette") }
                    .pickerStyle(.menu)
                    Divider()
                    Button { showPicker = true } label: { Label("New session", systemImage: "plus") }
                    Button { sessions.open(active.host) } label: { Label("Duplicate session", systemImage: "plus.square.on.square") }
                    Divider()
                    Button { showSnippets = true } label: { Label("Snippets", systemImage: "chevron.left.forwardslash.chevron.right") }
                    Button { showSFTP = true } label: { Label("Files (SFTP)", systemImage: "folder") }
                    Button { showLog = true } label: { Label("Connection log", systemImage: "doc.text.magnifyingglass") }
                    Divider()
                    Button(role: .destructive) { sessions.close(active) } label: { Label("Disconnect", systemImage: "xmark.circle") }
                } label: { Image(systemName: "ellipsis") }
            }
        }
    }
}

/// A compact host list for opening a new session from the Terminal tab.
struct HostPickerView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let onPick: (Host) -> Void

    var body: some View {
        NavigationStack {
            List(store.hosts) { host in
                Button { onPick(host) } label: {
                    HStack(spacing: 12) {
                        HostAvatar(host: host, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(host.displayName).fontWeight(.medium).foregroundStyle(.primary)
                            Text(host.address).font(Theme.mono(.caption)).foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "bolt.horizontal.fill").font(.caption).foregroundStyle(Theme.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .harborRow()
            }
            .harborList()
            .overlay { if store.hosts.isEmpty {
                EmptyState(icon: "server.rack", title: "No hosts", message: "Add a host in the Hosts tab first.")
            } }
            .navigationTitle("Open host")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
