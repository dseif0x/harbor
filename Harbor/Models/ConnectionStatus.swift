import SwiftUI

/// Lifecycle of a live SSH session, surfaced in the UI and the Live Activity.
enum ConnectionStatus: Equatable {
    case idle
    case connecting
    case authenticating
    case connected
    case reconnecting(attempt: Int)
    case disconnected(reason: String?)
    case failed(String)

    var label: String {
        switch self {
        case .idle: return "Idle"
        case .connecting: return "Connecting…"
        case .authenticating: return "Authenticating…"
        case .connected: return "Connected"
        case .reconnecting(let n): return "Reconnecting (\(n))…"
        case .disconnected(let r): return r.map { "Disconnected: \($0)" } ?? "Disconnected"
        case .failed(let m): return "Failed: \(m)"
        }
    }

    /// A one- or two-word label for tight spots (toolbar, chips); the full
    /// reason stays in `label`.
    var shortLabel: String {
        switch self {
        case .idle: return "Idle"
        case .connecting: return "Connecting"
        case .authenticating: return "Authenticating"
        case .connected: return "Connected"
        case .reconnecting: return "Reconnecting"
        case .disconnected: return "Disconnected"
        case .failed: return "Failed"
        }
    }

    /// `true` while a connection attempt is in flight.
    var isTransitional: Bool {
        switch self {
        case .connecting, .authenticating, .reconnecting: return true
        default: return false
        }
    }

    var isActive: Bool {
        switch self {
        case .connecting, .authenticating, .connected, .reconnecting: return true
        default: return false
        }
    }

    var tint: Color {
        switch self {
        case .connected: return Theme.success
        case .connecting, .authenticating, .reconnecting: return Theme.warning
        case .failed, .disconnected: return Theme.danger
        case .idle: return Theme.textTertiary
        }
    }
}
