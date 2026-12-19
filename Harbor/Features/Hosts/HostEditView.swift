import SwiftUI

struct HostEditView: View {
    @State var host: Host
    let onSave: (Host) -> Void

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""

    var body: some View {
        NavigationStack {
            Form {
              Group {
                Section("Connection") {
                    TextField("Label (optional)", text: $host.label)
                    TextField("Hostname or IP", text: $host.hostname)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .keyboardType(.URL)
                    HStack {
                        TextField("Username", text: $host.username)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        Divider()
                        TextField("Port", value: $host.port, format: .number)
                            .keyboardType(.numberPad).frame(width: 64)
                    }
                }

                Section("Authentication") {
                    Picker("Method", selection: $host.auth) {
                        ForEach(Host.AuthMethod.allCases) { Text($0.title).tag($0) }
                    }
                    if host.auth != .key {
                        SecureField("Password", text: $password)
                    }
                    if host.auth != .password {
                        Picker("Key", selection: $host.keyID) {
                            Text("None").tag(UUID?.none)
                            ForEach(store.keys) { key in
                                Text(key.name.isEmpty ? key.type.rawValue : key.name).tag(UUID?.some(key.id))
                            }
                        }
                    }
                }

                Section("Appearance") {
                    TextField("Group", text: $host.group)
                    colorPicker
                }

                Section("Port forwarding") {
                    NavigationLink {
                        PortForwardEditView(forwards: $host.forwards)
                    } label: {
                        LabeledContent("Forwards", value: host.forwards.isEmpty ? "None" : "\(host.forwards.count)")
                    }
                }

                Section("On connect") {
                    Picker("Run snippet", selection: $host.onConnectSnippetID) {
                        Text("None").tag(UUID?.none)
                        ForEach(store.snippets) { s in
                            Text(s.name).tag(UUID?.some(s.id))
                        }
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $host.notes, axis: .vertical).lineLimit(2...5)
                }
              }
              .harborRow()
            }
            .harborList()
            .navigationTitle(host.label.isEmpty ? "New Host" : host.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!host.isValid).fontWeight(.semibold)
                }
            }
            .onAppear {
                password = Keychain.string(for: "host.password.\(host.id.uuidString)") ?? ""
            }
        }
    }

    private var colorPicker: some View {
        HStack(spacing: 0) {
            ForEach(HostColor.allCases) { c in
                let selected = host.color == c
                Circle()
                    .fill(c.color)
                    .frame(width: 24, height: 24)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.black.opacity(0.7))
                            .opacity(selected ? 1 : 0)
                    )
                    .padding(4)
                    .overlay(Circle().strokeBorder(c.color.opacity(selected ? 0.9 : 0), lineWidth: 2))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(.snappy(duration: 0.2)) { host.color = c } }
                    .accessibilityLabel(c.rawValue.capitalized)
                    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, 2)
    }

    private func save() {
        if host.auth != .key {
            if password.isEmpty { Keychain.remove("host.password.\(host.id.uuidString)") }
            else { try? Keychain.set(password, for: "host.password.\(host.id.uuidString)") }
        }
        onSave(host)
        dismiss()
    }
}
