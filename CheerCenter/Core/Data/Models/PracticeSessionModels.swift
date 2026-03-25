import CheerRulesKit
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

// SkillType enum is now provided by CheerRulesKit.
// This extension adds Core Data-aware classification.
extension SkillType {
    static func type(for skill: Skill) -> SkillType {
        let sectionName = (skill.sectionName ?? "").lowercased()
        let skillName = (skill.name ?? "").lowercased()

        if sectionName.contains("tumbling")
            || sectionName.contains("tumble")
            || skillName.contains("tumbling")
            || skillName.contains("tumble")
            || skillName.contains("roundoff")
            || skillName.contains("handspring")
            || skillName.contains("tuck")
            || skillName.contains("walkover")
            || skillName.contains("cartwheel")
            || skillName.contains("aerial")
            || skillName.contains("standing")
            || skillName.contains("running") {
            return .tumbling
        } else if sectionName.contains("stunt")
            || sectionName.contains("pyramid") {
            return .stunting
        } else if sectionName.contains("jump")
            || sectionName.contains("leap") {
            return .jumping
        } else if sectionName.contains("dance")
            || sectionName.contains("motion") {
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
