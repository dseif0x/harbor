import SwiftUI

/// Editor for a host's port-forwarding rules. (Starting/stopping tunnels at
/// runtime is wired through `SSHTransport`; this manages the saved rules.)
struct PortForwardEditView: View {
    @Binding var forwards: [PortForward]
    @State private var draft = PortForward()
    @State private var showDraft = false

    var body: some View {
        List {
            ForEach(forwards) { f in
                HStack(spacing: 12) {
                    IconTile(systemImage: f.kind.symbol)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.kind.rawValue).fontWeight(.medium)
                        Text(f.summary).font(Theme.mono(.caption)).foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.vertical, 3)
                .harborRow()
            }
            .onDelete { forwards.remove(atOffsets: $0) }
        }
        .harborList()
        .overlay {
            if forwards.isEmpty {
                EmptyState(icon: "arrow.left.arrow.right", title: "No forwards",
                           message: "Tunnel a local, remote or SOCKS port through this host.",
                           actionTitle: "Add forward", actionIcon: "plus") { draft = PortForward(); showDraft = true }
            }
        }
        .navigationTitle("Port Forwarding")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { draft = PortForward(); showDraft = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showDraft) {
            draftEditor
        }
    }

    private var draftEditor: some View {
        NavigationStack {
            Form {
              Group {
                Picker("Type", selection: $draft.kind) {
                    ForEach(PortForward.Kind.allCases) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)

                Section("Listen") {
                    TextField("Bind host", text: $draft.bindHost).autocorrectionDisabled()
                    TextField("Bind port", value: $draft.bindPort, format: .number).keyboardType(.numberPad)
                }
                if draft.kind != .dynamic {
                    Section("Destination") {
                        TextField("Host", text: $draft.destHost).autocorrectionDisabled()
                        TextField("Port", value: $draft.destPort, format: .number).keyboardType(.numberPad)
                    }
                }
                Toggle("Start with session", isOn: $draft.autoStart)
              }
              .harborRow()
            }
            .harborList()
            .navigationTitle("New Forward")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showDraft = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { forwards.append(draft); showDraft = false }.fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
