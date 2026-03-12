import SwiftUI
import Foundation

public enum PerformanceStatus: String, CaseIterable, Identifiable {
    case hit = "Hit"
    case athleteFall = "Athlete Fall"
    case majorAthleteFall = "Major Athlete Fall"
    case buildingBobble = "Building Bobble"
    case buildingFall = "Building Fall"
    case majorBuildingFall = "Major Building Fall"

    // Rule Violations
    case boundaryViolation = "Boundary Violation"
    case timeLimitViolation = "Time Limit Violation"
    case divisionViolation = "Division Violation"

    // Legality Infractions
    case imagePolicyUniform = "Image Policy - Uniform"
    case imagePolicyAPS = "Image Policy - APS"
    case usasfGeneralRules = "USASF General Rules"
    case usasfBuildingOutOfLevel = "USASF Building Out of Level"
    case usasfAllLevelRules = "USASF All Level Rules"

    // Special Status
    case missedSkill = "Missed Skill"
    case notAttempted = "Not Attempted"
    case multipleIssues = "Multiple Issues"

    public var id: String { rawValue }

    var recommendedDeduction: Double {
        switch self {
        case .hit:
            return 0
        case .athleteFall:
            return 0.15
        case .majorAthleteFall:
            return 0.25
        case .buildingBobble:
            return 0.25
        case .buildingFall:
            return 0.75
        case .majorBuildingFall:
            return 1.25

        // Rule Violations
        case .boundaryViolation:
            return 0.05
        case .timeLimitViolation:
            return 0.05
        case .divisionViolation:
            return 5.0

        // Legality Infractions
        case .imagePolicyUniform:
            return 0.01
        case .imagePolicyAPS:
            return 0.25
        case .usasfGeneralRules:
            return 0.05
        case .usasfBuildingOutOfLevel:
            return 0.10
        case .usasfAllLevelRules:
            return 0.50

        // Special Status
        case .missedSkill:
            return 0
        case .notAttempted:
            return 0
        case .multipleIssues:
            return 0
        }
    }

    var severityScore: Double {
        switch self {
        case .hit:
            return 0
        case .athleteFall:
            return 0.3
        case .majorAthleteFall:
            return 0.5
        case .buildingBobble:
            return 0.5
        case .buildingFall:
            return 0.8
        case .majorBuildingFall:
            return 1.0

        // Rule Violations
        case .boundaryViolation:
            return 0.1
        case .timeLimitViolation:
            return 0.1
        case .divisionViolation:
            return 1.0

        // Legality Infractions
        case .imagePolicyUniform:
            return 0.05
        case .imagePolicyAPS:
            return 0.3
        case .usasfGeneralRules:
            return 0.1
        case .usasfBuildingOutOfLevel:
            return 0.2
        case .usasfAllLevelRules:
            return 0.6

        // Special Status
        case .missedSkill:
            return 0
        case .notAttempted:
            return 0
        case .multipleIssues:
            return 0.7
        }
    }

    var isMajorFault: Bool {
        switch self {
        case .buildingFall, .majorBuildingFall:
            return true
        default:
            return false
        }
    }

    var color: Color {
        switch self {
        case .hit: return .green
        case .athleteFall: return .yellow
        case .majorAthleteFall: return .orange
        case .buildingBobble: return .yellow
        case .buildingFall: return .red
        case .majorBuildingFall: return .purple

        // Rule Violations
        case .boundaryViolation: return .blue
        case .timeLimitViolation: return .blue
        case .divisionViolation: return .purple

        // Legality Infractions
        case .imagePolicyUniform: return .cyan
        case .imagePolicyAPS: return .cyan
        case .usasfGeneralRules: return .cyan
        case .usasfBuildingOutOfLevel: return .cyan
        case .usasfAllLevelRules: return .purple

        // Special Status
        case .missedSkill: return .gray
        case .notAttempted: return .gray
        case .multipleIssues: return .orange
        }
    }

    var isHit: Bool {
        self == .hit
    }

    var iconName: String {
        switch self {
        case .hit: return "checkmark.seal.fill"
        case .athleteFall: return "figure.fall"
        case .majorAthleteFall: return "figure.fall.circle.fill"
        case .buildingBobble: return "arrow.up.and.down"
        case .buildingFall: return "exclamationmark.triangle"
        case .majorBuildingFall: return "exclamationmark.triangle.fill"
        case .boundaryViolation: return "rectangle.slash"
        case .timeLimitViolation: return "clock.badge.exclamationmark"
        case .divisionViolation: return "person.2.slash"
        case .imagePolicyUniform: return "tshirt"
        case .imagePolicyAPS: return "eye.slash"
        case .usasfGeneralRules: return "book.closed"
        case .usasfBuildingOutOfLevel: return "scale.3d"
        case .usasfAllLevelRules: return "book.fill"
        case .missedSkill: return "nosign"
        case .notAttempted: return "minus.circle"
        case .multipleIssues: return "exclamationmark.3"
        }
    }

    /// Returns true if this is a missed skill (attempted but not thrown)
    /// Missed skills count as attempts but don't count as hits and don't affect difficulty scoring
    var isMissedSkill: Bool {
        self == .missedSkill
    }

    /// Returns the set of skill types this mistake type can apply to
    var applicableSkillTypes: Set<SkillType> {
        switch self {
        // Athlete falls only apply to tumbling skills
        case .athleteFall, .majorAthleteFall:
            return [.tumbling]

        // Building mistakes only apply to stunting skills (stunts, pyramids, tosses)
        case .buildingBobble, .buildingFall, .majorBuildingFall:
            return [.stunting]

        // Rule violations and legality infractions apply to all skill types
        case .boundaryViolation, .timeLimitViolation, .divisionViolation,
            .imagePolicyUniform, .imagePolicyAPS, .usasfGeneralRules,
            .usasfBuildingOutOfLevel, .usasfAllLevelRules:
            return [.tumbling, .stunting, .jumping, .dancing, .other]

        // Special statuses apply to all skill types
        case .hit, .missedSkill, .notAttempted, .multipleIssues:
            return [.tumbling, .stunting, .jumping, .dancing, .other]
        }
    }

    private static let deductionMatchTolerance = 0.005
    private static let statusOrderLookup: [PerformanceStatus: Int] = {
        // ⚡ Bolt: Use .lazy.map to avoid intermediate array allocation
        Dictionary(uniqueKeysWithValues: allCases.enumerated().lazy.map { ($1, $0) })
    }()

    static func status(forDeduction deduction: Double, skillType: SkillType? = nil)
        -> PerformanceStatus {
        let normalized = max(0, deduction)
        if normalized <= deductionMatchTolerance {
            return .hit
        }

        let candidates = applicableStatuses(for: skillType).filter { $0.recommendedDeduction > 0 }
        guard !candidates.isEmpty else {
            return .multipleIssues
        }

        if let exact = candidates.first(where: {
            abs($0.recommendedDeduction - normalized) <= deductionMatchTolerance
        }) {
            return exact
        }

        let sortedByDistance = candidates.sorted { lhs, rhs in
            let lhsDistance = abs(lhs.recommendedDeduction - normalized)
            let rhsDistance = abs(rhs.recommendedDeduction - normalized)
            if lhsDistance != rhsDistance {
                return lhsDistance < rhsDistance
            }
            return (statusOrderLookup[lhs] ?? 0) < (statusOrderLookup[rhs] ?? 0)
        }

        return sortedByDistance.first ?? .multipleIssues
    }

    private static func applicableStatuses(for skillType: SkillType?) -> [PerformanceStatus] {
        guard let skillType else {
            return allCases
        }
        return allCases.filter { $0.applicableSkillTypes.contains(skillType) }
    }
}
