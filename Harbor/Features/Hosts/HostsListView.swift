import SwiftUI

struct HostsListView: View {
    @Environment(AppStore.self) private var store
    @Environment(SessionManager.self) private var sessions
    @Environment(Navigator.self) private var nav

    @State private var search = ""
    @State private var editing: Host?
    @State private var showingNew = false
    @State private var deleting: Host?

    var body: some View {
        NavigationStack {
            Group {
                if store.hosts.isEmpty {
                    EmptyState(icon: "server.rack", title: "No hosts yet",
                               message: "Add your first server to connect over SSH and browse files over SFTP.",
                               actionTitle: "Add host", actionIcon: "plus") { showingNew = true }
                } else {
                    content
                }
            }
            .harborBackground()
            .navigationTitle("Harbor")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: "Search hosts")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingNew = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingNew) { HostEditView(host: Host()) { store.upsert($0) } }
            .sheet(item: $editing) { host in HostEditView(host: host) { store.upsert($0) } }
            .confirmationDialog(
                "Delete \(deleting?.displayName ?? "host")?",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible, presenting: deleting
            ) { host in
                Button("Delete host", role: .destructive) { withAnimation(.snappy) { store.delete(host) } }
            } message: { _ in
                Text("Its saved password is removed from the Keychain too.")
            }
        }
    }

    private var filtered: [Host] {
        guard !search.isEmpty else { return store.hosts }
        return store.hosts.filter {
            $0.displayName.localizedCaseInsensitiveContains(search)
            || $0.hostname.localizedCaseInsensitiveContains(search)
            || $0.group.localizedCaseInsensitiveContains(search)
        }
    }

    private var grouped: [(String, [Host])] {
        let groups = Dictionary(grouping: filtered) { $0.group.isEmpty ? "Hosts" : $0.group }
        return groups.map { ($0.key, $0.value.sorted { $0.displayName < $1.displayName }) }
            .sorted { $0.0 < $1.0 }
    }

    private var content: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 26) {
                if !store.recentHosts.isEmpty && search.isEmpty {
                    section("Recent") {
                        ForEach(store.recentHosts.prefix(3)) { card($0) }
                    }
                }
                ForEach(grouped, id: \.0) { group, hosts in
                    section(group) { ForEach(hosts) { card($0) } }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .overlay {
            if filtered.isEmpty { ContentUnavailableView.search(text: search) }
        }
    }

    @ViewBuilder private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .sectionTitle()
                .padding(.leading, 6)
            content()
        }
    }

    private func connect(_ host: Host) {
        sessions.open(host)
        nav.tab = .terminal
    }

    private func card(_ host: Host) -> some View {
        let live = sessions.sessionCount(for: host)
        return Button { connect(host) } label: {
            HStack(spacing: 14) {
                HostAvatar(host: host, size: 46)
                VStack(alignment: .leading, spacing: 3) {
                    Text(host.displayName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(host.address)
                        .font(Theme.mono(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if live > 0 {
                        HStack(spacing: 5) {
                            Circle().fill(Theme.success).frame(width: 6, height: 6)
                            Text(live == 1 ? "Connected" : "\(live) sessions")
                        }
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Theme.success)
                        .padding(.top, 1)
                    } else if let last = host.lastConnected {
                        Text(last.formatted(.relative(presentation: .named)))
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                            .padding(.top, 1)
                    }
                }
                Spacer(minLength: 8)
                Menu {
                    Button { connect(host) } label: { Label("Connect", systemImage: "bolt.horizontal") }
                    Button { editing = host } label: { Label("Edit", systemImage: "pencil") }
                    Divider()
                    Button(role: .destructive) { deleting = host } label: { Label("Delete", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("More")
            }
            .padding(.leading, 14).padding(.trailing, 6).padding(.vertical, 13)
            .card()
            .contentShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .contextMenu {
            Button { connect(host) } label: { Label("Connect", systemImage: "bolt.horizontal") }
            Button { editing = host } label: { Label("Edit", systemImage: "pencil") }
            Button(role: .destructive) { deleting = host } label: { Label("Delete", systemImage: "trash") }
        }
    }
}
