import SwiftUI

struct SnippetsView: View {
    @Environment(AppStore.self) private var store
    @State private var editing: Snippet?
    @State private var showingNew = false

    var body: some View {
        NavigationStack {
            Group {
                if store.snippets.isEmpty {
                    EmptyState(icon: "chevron.left.forwardslash.chevron.right", title: "No snippets",
                               message: "Save commands you run often and fire them into any session with a tap.",
                               actionTitle: "New snippet", actionIcon: "plus") { showingNew = true }
                } else {
                    List {
                        ForEach(store.snippets) { snippet in
                            Button { editing = snippet } label: { SnippetRow(snippet: snippet) }
                                .harborRow()
                                .swipeActions {
                                    Button(role: .destructive) { store.delete(snippet) } label: { Label("Delete", systemImage: "trash") }
                                }
                        }
                    }
                }
            }
            .harborList()
            .harborBackground()
            .navigationTitle("Snippets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingNew = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingNew) { SnippetEditView(snippet: Snippet()) }
            .sheet(item: $editing) { SnippetEditView(snippet: $0) }
        }
    }

}

/// A snippet's name over a one-line, prompt-prefixed preview of its command.
struct SnippetRow: View {
    let snippet: Snippet
    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemImage: "chevron.right", tint: Theme.accent)
            VStack(alignment: .leading, spacing: 3) {
                Text(snippet.name).fontWeight(.medium).foregroundStyle(.primary)
                HStack(spacing: 6) {
                    Text(snippet.preview).lineLimit(1)
                    if snippet.isMultiline {
                        Text("+\(snippet.command.split(separator: "\n").count - 1)")
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
                .font(Theme.mono(.caption))
                .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }
}

struct SnippetEditView: View {
    @State var snippet: Snippet
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
              Group {
                Section("Name") { TextField("e.g. Tail logs", text: $snippet.name) }
                Section("Command") {
                    TextEditor(text: $snippet.command)
                        .font(.system(.callout, design: .monospaced))
                        .frame(minHeight: 120)
                        .scrollContentBackground(.hidden)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
              }
              .harborRow()
            }
            .harborList()
            .navigationTitle(snippet.name.isEmpty ? "New Snippet" : snippet.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.upsert(snippet); dismiss() }
                        .fontWeight(.semibold)
                        .disabled(snippet.name.isEmpty || snippet.command.isEmpty)
                }
            }
        }
    }
}

/// A compact picker shown inside a session to run a snippet.
struct SnippetPickerView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let onPick: (Snippet) -> Void

    var body: some View {
        NavigationStack {
            List(store.snippets) { snippet in
                Button { onPick(snippet) } label: { SnippetRow(snippet: snippet) }
                    .harborRow()
            }
            .harborList()
            .overlay { if store.snippets.isEmpty {
                EmptyState(icon: "chevron.left.forwardslash.chevron.right", title: "No snippets", message: "Create snippets in the Snippets tab.")
            } }
            .navigationTitle("Run snippet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
