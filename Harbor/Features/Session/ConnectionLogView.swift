import SwiftUI

/// Shows the session's connection log with copy/share, so failures are
/// diagnosable on-device.
struct ConnectionLogView: View {
    let session: SSHSession
    @Environment(\.dismiss) private var dismiss

    private var text: String {
        session.log.map { "\($0.time.formatted(date: .omitted, time: .standard))  \($0.text)" }
            .joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(session.log) { e in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(e.time.formatted(date: .omitted, time: .standard))
                                    .font(Theme.mono(.caption2))
                                    .foregroundStyle(Theme.textTertiary)
                                Circle().fill(color(e.kind)).frame(width: 6, height: 6)
                                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 2 }
                                Text(e.text)
                                    .font(Theme.mono(.footnote))
                                    .textSelection(.enabled)
                                    .foregroundStyle(e.kind == .error ? Theme.danger : Color.primary.opacity(0.9))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .id(e.id)
                        }
                        if session.log.isEmpty {
                            Text("No log entries yet.").foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .padding(16)
                }
                .background(Theme.bg.ignoresSafeArea())
                .onChange(of: session.log.count) {
                    if let last = session.log.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
            }
            .navigationTitle("Connection log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: text) { Image(systemName: "square.and.arrow.up") }
                }
            }
        }
    }

    private func color(_ k: SSHSession.LogEntry.Kind) -> Color {
        switch k {
        case .info: return Theme.textTertiary
        case .success: return Theme.success
        case .error: return Theme.danger
        }
    }
}
