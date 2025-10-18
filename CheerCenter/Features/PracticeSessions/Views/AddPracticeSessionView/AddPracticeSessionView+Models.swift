import CoreData
import SwiftUI

// MARK: - Supporting Models

/// Represents the performance data for a skill during a practice session
struct SkillPerformanceData: Identifiable {
    let id = UUID()
    let skill: Skill
    var athlete: Athlete?
    var stuntGroup: StuntGroup?
    var status: PerformanceStatus
    var notes: String
    var deduction: Double
    
    init(skill: Skill, athlete: Athlete? = nil, stuntGroup: StuntGroup? = nil, status: PerformanceStatus = .hit, deduction: Double = 0.0, notes: String = "") {
        self.skill = skill
        self.athlete = athlete
        self.stuntGroup = stuntGroup
        self.status = status
        self.deduction = deduction
        self.notes = notes
    }
}

/// Represents the attendance status of an athlete for a practice session
enum AttendanceStatus: String, CaseIterable, Identifiable {
    case present = "Present"
    case missing = "Missing"
    case injured = "Injured"

    var id: String { rawValue }

    var isAvailableForAttempt: Bool {
        switch self {
        case .present:
            return true
        case .missing, .injured:
            return false
        }
    }

    var tint: Color {
        switch self {
        case .present:
            return .green
        case .missing:
            return .orange
        case .injured:
            return .red
        }
    }
}

/// Represents a mistake reported during a practice session
struct MistakeReport: Identifiable {
    let id = UUID()
    let skill: Skill
    let mistakeType: PerformanceStatus
    let athlete: Athlete?
    let stuntGroup: StuntGroup?
    let deduction: Double
    let timestamp: Date
    
    init(skill: Skill, mistakeType: PerformanceStatus, athlete: Athlete?, stuntGroup: StuntGroup? = nil) {
        self.skill = skill
        self.mistakeType = mistakeType
        self.athlete = athlete
        self.stuntGroup = stuntGroup
        self.deduction = mistakeType.recommendedDeduction
        self.timestamp = Date()
    }
}

/// Alias for MistakeReport to match expected naming
typealias ReportedMistake = MistakeReport

/// Alias for RoutineScoringEngine to match expected naming
typealias ScoringEngine = RoutineScoringEngine

// MARK: - Run‑thru Type

enum RunThruType: String, CaseIterable, Identifiable {
    case fullOut = "Full Out"
    case tumblingOnly = "All Tumbling Passes"
    case stuntsOnly = "All Stunts/Tosses/Pyramids"
    case sectionsSelect = "Sections Select"

    var id: String { rawValue }
}

// MARK: - Preview

#Preview("Models Compile Check") {
    Text("Models OK")
}
