import SwiftUI

/// A prominent, gradient-filled primary button.
struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage).font(.subheadline.weight(.semibold)) }
                Text(title).font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 20)
            .foregroundStyle(.white)
            .background(Theme.accentGradient, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Dims and slightly shrinks its label while pressed — the tactile response
/// used by cards and custom buttons.
struct PressScaleStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

/// A status dot that softly pulses while a connection is in progress.
struct StatusDot: View {
    let status: ConnectionStatus
    var size: CGFloat = 8
    @State private var pulsing = false

    var body: some View {
        Circle()
            .fill(status.tint)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(status.tint.opacity(0.35))
                    .scaleEffect(pulsing ? 2.2 : 1)
                    .opacity(pulsing ? 0 : 1)
            )
            .onAppear { updatePulse() }
            .onChange(of: status.isTransitional) { updatePulse() }
    }

    private func updatePulse() {
        if status.isTransitional {
            pulsing = false
            withAnimation(.easeOut(duration: 1.1).repeatForever(autoreverses: false)) { pulsing = true }
        } else {
            withAnimation(.default) { pulsing = false }
        }
    }
}

/// A compact status indicator: dot plus a short label.
struct StatusPill: View {
    let status: ConnectionStatus
    var body: some View {
        HStack(spacing: 7) {
            StatusDot(status: status, size: 7)
            Text(status.shortLabel)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary.opacity(0.85))
                .lineLimit(1)
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(status.label)
    }
}

/// A rounded monogram avatar for a host, tinted by its color.
struct HostAvatar: View {
    let host: Host
    var size: CGFloat = 44
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        shape
            .fill(host.color.color.opacity(0.16))
            .frame(width: size, height: size)
            .overlay(shape.strokeBorder(host.color.color.opacity(0.28), lineWidth: 1))
            .overlay(
                Text(initials)
                    .font(.system(size: size * 0.36, weight: .semibold, design: .rounded))
                    .foregroundStyle(host.color.color)
            )
    }
    private var initials: String {
        let base = host.label.isEmpty ? host.hostname : host.label
        let parts = base.split(whereSeparator: { " .-_@".contains($0) })
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }
}

/// A small tinted square holding an SF Symbol, used as a row's leading icon.
struct IconTile: View {
    let systemImage: String
    var tint: Color = Theme.accent
    var size: CGFloat = 34
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(tint.opacity(0.15))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.44, weight: .semibold))
                    .foregroundStyle(tint)
            )
    }
}

/// An empty-state placeholder with an optional call to action.
struct EmptyState: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String?
    var actionIcon: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            Circle()
                .fill(Theme.accent.opacity(0.1))
                .frame(width: 84, height: 84)
                .overlay(Circle().strokeBorder(Theme.accent.opacity(0.18), lineWidth: 1))
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 32, weight: .medium))
                        .foregroundStyle(Theme.accentGradient)
                )
                .padding(.bottom, 20)
            Text(title).font(.title3.weight(.semibold))
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.top, 6)
            if let actionTitle, let action {
                PrimaryButton(title: actionTitle, systemImage: actionIcon, action: action)
                    .fixedSize()
                    .padding(.top, 24)
            }
        }
        .frame(maxWidth: 320)
        .padding(32)
    }
}

/// Byte and rate formatting helpers.
enum Format {
    static func bytes(_ n: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: n, countStyle: .file)
    }
    static func rate(_ bytesPerSec: Double) -> String {
        bytes(Int64(bytesPerSec)) + "/s"
    }
    static func eta(_ seconds: Double) -> String {
        if seconds < 1 { return "–" }
        if seconds < 60 { return "\(Int(seconds))s" }
        let m = Int(seconds) / 60, s = Int(seconds) % 60
        return "\(m)m \(s)s"
    }
}
