import SwiftUI

enum AttendanceStatus: String, CaseIterable, Identifiable {
    case present = "Present"
    case missing = "Missing"
    case injured = "Injured"

    var id: String { rawValue }

    var isAvailableForAttempt: Bool {
        switch self {
        case .present: return true
        case .missing, .injured: return false
        }
    }

    var tint: Color {
        switch self {
        case .present: return .green
        case .missing: return .orange
        case .injured: return .red
        }
    }
}
