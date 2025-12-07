import CoreData
import Foundation
import SwiftUI

// MARK: - Shared Types

struct SkillPerformanceData: Identifiable {
    let id = UUID()
    let skill: Skill
    var athlete: Athlete?
    var stuntGroup: StuntGroup?
    var status: PerformanceStatus
    var notes: String
    var deduction: Double

    init(
        skill: Skill, athlete: Athlete? = nil, stuntGroup: StuntGroup? = nil,
        status: PerformanceStatus = .hit, deduction: Double = 0.0, notes: String = ""
    ) {
        self.skill = skill
        self.athlete = athlete
        self.stuntGroup = stuntGroup
        self.status = status
        self.deduction = deduction
        self.notes = notes
    }
}

struct MistakeReport: Identifiable {
    let id = UUID()
    let skill: Skill
    let mistakeType: PerformanceStatus
    let athlete: Athlete?
    let stuntGroup: StuntGroup?
    let deduction: Double
    let timestamp: Date

    init(
        skill: Skill, mistakeType: PerformanceStatus, athlete: Athlete?,
        stuntGroup: StuntGroup? = nil
    ) {
        self.skill = skill
        self.mistakeType = mistakeType
        self.athlete = athlete
        self.stuntGroup = stuntGroup
        self.deduction = mistakeType.recommendedDeduction
        self.timestamp = Date()
    }
}

extension MistakeReport {
    var attemptKey: AttemptKey {
        if let group = stuntGroup {
            return .group(skill, group)
        }
        if let athlete = athlete {
            return .athlete(skill, athlete)
        }
        return .team(skill)
    }
}

enum SkillType {
    case tumbling, stunting, jumping, dancing, other

    static func type(for skill: Skill) -> SkillType {
        let sectionName = skill.sectionName ?? ""
        let skillName = skill.name ?? ""

        if sectionName.lowercased().contains("tumbling")
            || sectionName.lowercased().contains("tumble")
            || skillName.lowercased().contains("tumbling")
            || skillName.lowercased().contains("tumble")
            || skillName.lowercased().contains("roundoff")
            || skillName.lowercased().contains("handspring")
            || skillName.lowercased().contains("tuck")
            || skillName.lowercased().contains("walkover")
            || skillName.lowercased().contains("cartwheel")
            || skillName.lowercased().contains("aerial")
            || skillName.lowercased().contains("standing")
            || skillName.lowercased().contains("running")
        {
            return .tumbling
        } else if sectionName.lowercased().contains("stunt")
            || sectionName.lowercased().contains("pyramid")
        {
            return .stunting
        } else if sectionName.lowercased().contains("jump")
            || sectionName.lowercased().contains("leap")
        {
            return .jumping
        } else if sectionName.lowercased().contains("dance")
            || sectionName.lowercased().contains("motion")
        {
            return .dancing
        } else {
            return .other
        }
    }
}

enum RunThruType: String, CaseIterable, Identifiable {
    case fullOut = "Full Out"
    case tumblingOnly = "All Tumbling Passes"
    case stuntsOnly = "All Stunts/Tosses/Pyramids"
    case sectionsSelect = "Sections Select"
    var id: String { rawValue }
}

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

    var tint: SwiftUI.Color {
        switch self {
        case .present: return .green
        case .missing: return .orange
        case .injured: return .red
        }
    }
}
