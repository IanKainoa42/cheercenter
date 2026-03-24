import CheerRulesKit
import CoreData
import Foundation
import SwiftUI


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
            // Optimization: Assume record.skillName is already trimmed/normalized from toRecord()
            let key = record.skillName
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
            // Optimization: Assume record.athleteName is already trimmed or nil from toRecord()
            let key = record.athleteName ?? "Team"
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
