import CoreData
import Foundation
import SwiftUI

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
        Dictionary(uniqueKeysWithValues: allCases.enumerated().map { ($1, $0) })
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

struct SkillPerformanceRecord {
    let skillName: String
    let athleteName: String?
    let status: PerformanceStatus
    let deduction: Double
}

struct PracticeAnalytics {
    struct Totals {
        // Attempted excludes .notAttempted entries
        let attempts: Int
        let totalDeduction: Double
        let majorFaults: Int
        let hitRate: Double
        let averageDeduction: Double
        // Count of records explicitly marked Not Attempted
        let notAttempted: Int
    }

    struct SkillSummary: Identifiable {
        var id: String { skillName }
        let skillName: String
        let attempts: Int
        let totalDeduction: Double
        let majorFaults: Int
        let averageDeduction: Double
        let hitRate: Double
        let severity: Double
    }

    struct AthleteSummary: Identifiable {
        var id: String { athleteName }
        let athleteName: String
        let attempts: Int
        let totalDeduction: Double
        let majorFaults: Int
    }

    static func totals(for records: [SkillPerformanceRecord]) -> Totals {
        guard !records.isEmpty else {
            return Totals(
                attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0,
                notAttempted: 0)
        }

        // Single pass through records to calculate all metrics at once
        // This reduces memory allocations and improves performance
        var totalDeduction: Double = 0
        var majorFaults: Int = 0
        var hitCount: Int = 0
        var attemptedCount: Int = 0
        var notAttemptedCount: Int = 0

        for record in records {
            if record.status == .notAttempted {
                notAttemptedCount += 1
                continue
            }
            attemptedCount += 1
            totalDeduction += max(record.deduction, 0)
            if record.status.isMajorFault { majorFaults += 1 }
            if record.status.isHit { hitCount += 1 }
        }

        let attempts = attemptedCount
        let hitRate = attempts > 0 ? Double(hitCount) / Double(attempts) : 0
        let averageDeduction = attempts > 0 ? totalDeduction / Double(attempts) : 0

        return Totals(
            attempts: attempts,
            totalDeduction: totalDeduction,
            majorFaults: majorFaults,
            hitRate: hitRate,
            averageDeduction: averageDeduction,
            notAttempted: notAttemptedCount
        )
    }

    static func summariesBySkill(for records: [SkillPerformanceRecord]) -> [SkillSummary] {
        guard !records.isEmpty else { return [] }

        // Use a more efficient data structure with pre-allocated capacity
        var storage:
            [String: (attempts: Int, deduction: Double, majors: Int, hits: Int, severity: Double)] =
                [:]
        storage.reserveCapacity(min(records.count / 4, 50))  // Estimate capacity

        for record in records {
            // Skip non-attempts for analytics rollups
            if record.status == .notAttempted { continue }
            let key = normalizedSkillName(record.skillName)
            var entry = storage[key] ?? (0, 0, 0, 0, 0)
            entry.attempts += 1
            entry.deduction += max(record.deduction, 0)
            if record.status.isMajorFault { entry.majors += 1 }
            if record.status.isHit { entry.hits += 1 }
            entry.severity += record.status.severityScore
            storage[key] = entry
        }

        // Pre-allocate result array with known capacity
        var results: [SkillSummary] = []
        results.reserveCapacity(storage.count)

        for (key, value) in storage {
            let attempts = value.attempts
            let totalDeduction = value.deduction
            let averageDeduction = attempts > 0 ? totalDeduction / Double(attempts) : 0
            let hitRate = attempts > 0 ? Double(value.hits) / Double(attempts) : 0
            let severity = attempts > 0 ? value.severity / Double(attempts) : 0

            results.append(
                SkillSummary(
                    skillName: key,
                    attempts: attempts,
                    totalDeduction: totalDeduction,
                    majorFaults: value.majors,
                    averageDeduction: averageDeduction,
                    hitRate: hitRate,
                    severity: severity
                ))
        }

        // Sort in place for better performance
        results.sort { lhs, rhs in
            if lhs.severity == rhs.severity {
                if lhs.averageDeduction == rhs.averageDeduction {
                    return lhs.skillName < rhs.skillName
                }
                return lhs.averageDeduction > rhs.averageDeduction
            }
            return lhs.severity > rhs.severity
        }

        return results
    }

    static func summariesByAthlete(for records: [SkillPerformanceRecord]) -> [AthleteSummary] {
        guard !records.isEmpty else { return [] }

        // Pre-allocate storage with estimated capacity
        var storage: [String: (attempts: Int, deduction: Double, majors: Int)] = [:]
        storage.reserveCapacity(min(records.count / 8, 20))  // Estimate capacity

        for record in records {
            // Skip non-attempts
            if record.status == .notAttempted { continue }
            let key = normalizedAthleteName(record.athleteName)
            var entry = storage[key] ?? (0, 0, 0)
            entry.attempts += 1
            entry.deduction += max(record.deduction, 0)
            if record.status.isMajorFault { entry.majors += 1 }
            storage[key] = entry
        }

        // Pre-allocate result array with known capacity
        var results: [AthleteSummary] = []
        results.reserveCapacity(storage.count)

        for (key, value) in storage {
            results.append(
                AthleteSummary(
                    athleteName: key,
                    attempts: value.attempts,
                    totalDeduction: value.deduction,
                    majorFaults: value.majors
                ))
        }

        // Sort in place for better performance
        results.sort { lhs, rhs in
            if lhs.totalDeduction == rhs.totalDeduction {
                if lhs.attempts == rhs.attempts {
                    return lhs.athleteName < rhs.athleteName
                }
                return lhs.attempts > rhs.attempts
            }
            return lhs.totalDeduction > rhs.totalDeduction
        }

        return results
    }

    private static func normalizedSkillName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unassigned Skill" : trimmed
    }

    private static func normalizedAthleteName(_ name: String?) -> String {
        guard let raw = name?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return "Team"
        }
        return raw
    }

    /// Optimized calculation for PracticeSessionRow to avoid N+1 fetches
    static func calculateRowMetrics(for session: PracticeSession) -> (Totals, SkillSummary?) {
        guard let performances = session.performances as? Set<SkillPerformance>, !performances.isEmpty else {
            return (
                Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0, notAttempted: 0),
                nil
            )
        }

        var totalDeduction: Double = 0
        var majorFaults: Int = 0
        var hitCount: Int = 0
        var attemptedCount: Int = 0
        var notAttemptedCount: Int = 0

        // For Worst Skill Calculation
        struct SkillStats {
            var attempts: Int = 0
            var deduction: Double = 0
            var majors: Int = 0
            var hits: Int = 0
            var severity: Double = 0
        }

        enum SkillKey: Hashable {
            case skill(Skill)
            case snapshot(String)
        }

        var skillStorage: [SkillKey: SkillStats] = [:]
        skillStorage.reserveCapacity(min(performances.count / 4, 50))

        for performance in performances {
            let status = performance.statusValue

            if status == .notAttempted {
                notAttemptedCount += 1
                continue
            }

            attemptedCount += 1
            let deduction = max(performance.deductionValue, 0)
            totalDeduction += deduction

            if status.isMajorFault { majorFaults += 1 }
            if status.isHit { hitCount += 1 }

            // Group for worst skill
            // Use Skill object directly if available (avoids name fetch), otherwise snapshot
            let key: SkillKey
            if let skill = performance.skill {
                key = .skill(skill)
            } else {
                let snapshot = performance.skillNameSnapshot?.trimmingCharacters(in: .whitespacesAndNewlines)
                key = .snapshot((snapshot?.isEmpty ?? true) ? "Unassigned Skill" : (snapshot ?? "Unassigned Skill"))
            }

            var stats = skillStorage[key] ?? SkillStats()
            stats.attempts += 1
            stats.deduction += deduction
            if status.isMajorFault { stats.majors += 1 }
            if status.isHit { stats.hits += 1 }
            stats.severity += status.severityScore
            skillStorage[key] = stats
        }

        let attempts = attemptedCount
        let hitRate = attempts > 0 ? Double(hitCount) / Double(attempts) : 0
        let averageDeduction = attempts > 0 ? totalDeduction / Double(attempts) : 0

        let totals = Totals(
            attempts: attempts,
            totalDeduction: totalDeduction,
            majorFaults: majorFaults,
            hitRate: hitRate,
            averageDeduction: averageDeduction,
            notAttempted: notAttemptedCount
        )

        // Find worst skill
        var worstSummary: SkillSummary?
        var maxSeverity: Double = -1
        var maxAvgDeduction: Double = -1
        var worstKey: SkillKey?
        var worstStats: SkillStats?

        for (key, stats) in skillStorage {
            let avgDeduction = stats.attempts > 0 ? stats.deduction / Double(stats.attempts) : 0
            let severityAvg = stats.attempts > 0 ? stats.severity / Double(stats.attempts) : 0

            // Comparison logic matching summariesBySkill sorting:
            // severity DESC, then averageDeduction DESC

            var isBetterCandidate = false
            if severityAvg > maxSeverity {
                isBetterCandidate = true
            } else if abs(severityAvg - maxSeverity) < 0.0001 { // Double equality check
                if avgDeduction > maxAvgDeduction {
                    isBetterCandidate = true
                }
            }

            if isBetterCandidate || worstKey == nil {
                maxSeverity = severityAvg
                maxAvgDeduction = avgDeduction
                worstKey = key
                worstStats = stats
            }
        }

        if let key = worstKey, let stats = worstStats {
            // Only resolve name now (defer to avoid unnecessary faults)
            let skillName: String
            switch key {
            case .skill(let skill):
                skillName = normalizedSkillName(skill.name ?? "")
            case .snapshot(let name):
                skillName = name
            }

            worstSummary = SkillSummary(
                skillName: skillName,
                attempts: stats.attempts,
                totalDeduction: stats.deduction,
                majorFaults: stats.majors,
                averageDeduction: maxAvgDeduction,
                hitRate: stats.attempts > 0 ? Double(stats.hits) / Double(stats.attempts) : 0,
                severity: maxSeverity
            )
        }

        return (totals, worstSummary)
    }
}

extension SkillPerformance {
    var statusValue: PerformanceStatus {
        PerformanceStatus(rawValue: status ?? "") ?? .hit
    }

    var displaySkillName: String {
        let liveName = skill?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let liveName, !liveName.isEmpty {
            return liveName
        }
        let snapshot = skillNameSnapshot?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (snapshot?.isEmpty ?? true) ? "Unassigned Skill" : (snapshot ?? "Unassigned Skill")
    }

    var displayAthleteName: String {
        let liveName = athlete?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let liveName, !liveName.isEmpty {
            return liveName
        }
        let snapshot = athleteNameSnapshot?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (snapshot?.isEmpty ?? true) ? "Team" : (snapshot ?? "Team")
    }

    func toRecord() -> SkillPerformanceRecord {
        SkillPerformanceRecord(
            skillName: displaySkillName,
            athleteName: {
                let name = displayAthleteName
                return name == "Team" ? nil : name
            }(),
            status: statusValue,
            deduction: deductionValue
        )
    }
}

extension PracticeSession {
    func performanceRecords() -> [SkillPerformanceRecord] {
        guard let raw = performances as? Set<SkillPerformance> else { return [] }
        return raw.map { $0.toRecord() }
    }
}
