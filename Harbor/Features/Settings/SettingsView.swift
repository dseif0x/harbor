import SwiftUI

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @AppStorage("terminalFontSize") private var fontSize: Double = 13
    @AppStorage("keepaliveEnabled") private var keepalive = true
    @AppStorage(TerminalTheme.storageKey) private var themeID = TerminalTheme.harbor.id
    @AppStorage(TerminalCursorShape.storageKey) private var cursor: TerminalCursorShape = .block
    @AppStorage(TerminalCursorShape.blinkStorageKey) private var cursorBlink = true

    var body: some View {
        NavigationStack {
            Form {
              Group {
                Section {
                    TerminalPreview(theme: .named(themeID), fontSize: CGFloat(fontSize), cursor: cursor)
                        .frame(height: 132, alignment: .topLeading)
                        .background(TerminalTheme.named(themeID).backgroundColor)
                        .clipped()
                        .listRowInsets(EdgeInsets())
                    themePicker
                        .listRowInsets(EdgeInsets())
                } header: {
                    Text("Terminal")
                }

                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "textformat.size.smaller").foregroundStyle(Theme.textSecondary)
                        Slider(value: $fontSize, in: 9...22, step: 1)
                        Image(systemName: "textformat.size.larger").foregroundStyle(Theme.textSecondary)
                        Text("\(Int(fontSize))")
                            .font(Theme.mono(.subheadline))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: 26, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Font size")
                    Picker("Cursor", selection: $cursor) {
                        ForEach(TerminalCursorShape.allCases) { Text($0.title).tag($0) }
                    }
                    Toggle("Blinking cursor", isOn: $cursorBlink)
                }

                Section {
                    Toggle("Keepalive & auto-reconnect", isOn: $keepalive)
                } header: {
                    Text("Connections")
                } footer: {
                    Text("Harbor sends keepalive probes and automatically reconnects dropped sessions. A Live Activity keeps a session visible while the app is in the background — iOS still limits how long a connection can run when the app is closed.")
                }

                Section("Security") {
                    NavigationLink {
                        KnownHostsView()
                    } label: {
                        LabeledContent {
                            Text("\(store.knownHosts.count)")
                        } label: {
                            Label("Known hosts", systemImage: "checkmark.shield")
                        }
                    }
                }

                Section {
                    LabeledContent("Hosts", value: "\(store.hosts.count)")
                    LabeledContent("Keys", value: "\(store.keys.count)")
                    LabeledContent("Snippets", value: "\(store.snippets.count)")
                } header: { Text("Library") }

                Section {
                    Link(destination: URL(string: "https://github.com/dseif0x/harbor")!) {
                        LabeledContent {
                            Image(systemName: "arrow.up.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.textTertiary)
                        } label: {
                            Label("Source on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                        }
                    }
                } footer: {
                    Text("Harbor \(appVersion) · open source, no accounts, no telemetry.")
                }
              }
              .harborRow()
            }
            .tint(Theme.accent)
            .harborList()
            .harborBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// A horizontally scrolling row of theme swatches.
    private var themePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(TerminalTheme.all) { theme in
                    let selected = theme.id == themeID
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { themeID = theme.id }
                    } label: {
                        VStack(spacing: 6) {
                            ThemeSwatch(theme: theme)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selected ? Theme.accent : Theme.hairline, lineWidth: selected ? 2 : 1)
                                )
                            Text(theme.name)
                                .font(.caption2.weight(selected ? .semibold : .regular))
                                .foregroundStyle(selected ? Color.primary : Theme.textSecondary)
                        }
                    }
                    .buttonStyle(PressScaleStyle(scale: 0.95))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(v) (\(b))"
    }
}

/// A small tile summarising a terminal theme: its background, a line of text
/// in the foreground colour and a strip of its accent colours.
struct ThemeSwatch: View {
    let theme: TerminalTheme
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("~ $").font(.custom("FiraCode-Regular", fixedSize: 11)).foregroundStyle(theme.foregroundColor)
            HStack(spacing: 4) {
                ForEach(1..<7, id: \.self) { i in
                    Circle().fill(theme.ansiColor(i)).frame(width: 7, height: 7)
                }
            }
        }
        .padding(10)
        .frame(width: 92, height: 58, alignment: .topLeading)
        .background(theme.backgroundColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct KnownHostsView: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        List {
            ForEach(store.knownHosts) { host in
                HStack(spacing: 12) {
                    IconTile(systemImage: "checkmark.shield.fill", tint: Theme.success)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(host.hostname):\(host.port)").fontWeight(.medium)
                        Text(host.fingerprintSHA256)
                            .font(Theme.mono(.caption2)).foregroundStyle(Theme.textSecondary)
                            .lineLimit(1).truncationMode(.middle)
                            .textSelection(.enabled)
                    }
                }
                .padding(.vertical, 3)
                .harborRow()
            }
            .onDelete { idx in
                idx.map { store.knownHosts[$0] }.forEach { h in
                    store.knownHosts.removeAll { $0.id == h.id }
                }
                store.save()
            }
        }
        .overlay { if store.knownHosts.isEmpty {
            EmptyState(icon: "checkmark.shield", title: "No trusted hosts", message: "Host keys you trust on first connect appear here.")
        } }
        .harborList()
        .navigationTitle("Known Hosts")
        .navigationBarTitleDisplayMode(.inline)
    }
}
