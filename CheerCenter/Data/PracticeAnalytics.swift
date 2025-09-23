import CoreData
import Foundation
import SwiftUI

enum PerformanceStatus: String, CaseIterable, Identifiable {
    case hit = "Hit"
    case athleteFall = "Athlete Fall"
    case majorAthleteFall = "Major Athlete Fall"
    case buildingBobble = "Building Bobble"
    case buildingFall = "Building Fall"
    case majorBuildingFall = "Major Building Fall"

    var id: String { rawValue }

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
        }
    }

    var isHit: Bool {
        self == .hit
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
        let attempts: Int
        let totalDeduction: Double
        let majorFaults: Int
        let hitRate: Double
        let averageDeduction: Double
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
            return Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0)
        }

        let attempts = records.count
        let totalDeduction = records.reduce(into: 0.0) { partialResult, record in
            partialResult += max(record.deduction, 0)
        }
        let majorFaults = records.reduce(into: 0) { partialResult, record in
            if record.status.isMajorFault {
                partialResult += 1
            }
        }
        let hitCount = records.reduce(into: 0) { partialResult, record in
            if record.status.isHit {
                partialResult += 1
            }
        }

        let hitRate = attempts > 0 ? Double(hitCount) / Double(attempts) : 0
        let averageDeduction = attempts > 0 ? totalDeduction / Double(attempts) : 0

        return Totals(
            attempts: attempts,
            totalDeduction: totalDeduction,
            majorFaults: majorFaults,
            hitRate: hitRate,
            averageDeduction: averageDeduction
        )
    }

    static func summariesBySkill(for records: [SkillPerformanceRecord]) -> [SkillSummary] {
        guard !records.isEmpty else { return [] }

        var storage: [String: (attempts: Int, deduction: Double, majors: Int, hits: Int, severity: Double)] = [:]

        for record in records {
            let key = normalizedSkillName(record.skillName)
            var entry = storage[key] ?? (0, 0, 0, 0, 0)
            entry.attempts += 1
            entry.deduction += max(record.deduction, 0)
            if record.status.isMajorFault { entry.majors += 1 }
            if record.status.isHit { entry.hits += 1 }
            entry.severity += record.status.severityScore
            storage[key] = entry
        }

        return storage.map { key, value in
            let attempts = value.attempts
            let totalDeduction = value.deduction
            let averageDeduction = attempts > 0 ? totalDeduction / Double(attempts) : 0
            let hitRate = attempts > 0 ? Double(value.hits) / Double(attempts) : 0
            let severity = attempts > 0 ? value.severity / Double(attempts) : 0

            return SkillSummary(
                skillName: key,
                attempts: attempts,
                totalDeduction: totalDeduction,
                majorFaults: value.majors,
                averageDeduction: averageDeduction,
                hitRate: hitRate,
                severity: severity
            )
        }
        .sorted { lhs, rhs in
            if lhs.severity == rhs.severity {
                if lhs.averageDeduction == rhs.averageDeduction {
                    return lhs.skillName < rhs.skillName
                }
                return lhs.averageDeduction > rhs.averageDeduction
            }
            return lhs.severity > rhs.severity
        }
    }

    static func summariesByAthlete(for records: [SkillPerformanceRecord]) -> [AthleteSummary] {
        guard !records.isEmpty else { return [] }

        var storage: [String: (attempts: Int, deduction: Double, majors: Int)] = [:]

        for record in records {
            let key = normalizedAthleteName(record.athleteName)
            var entry = storage[key] ?? (0, 0, 0)
            entry.attempts += 1
            entry.deduction += max(record.deduction, 0)
            if record.status.isMajorFault { entry.majors += 1 }
            storage[key] = entry
        }

        return storage.map { key, value in
            AthleteSummary(
                athleteName: key,
                attempts: value.attempts,
                totalDeduction: value.deduction,
                majorFaults: value.majors
            )
        }
        .sorted { lhs, rhs in
            if lhs.totalDeduction == rhs.totalDeduction {
                if lhs.attempts == rhs.attempts {
                    return lhs.athleteName < rhs.athleteName
                }
                return lhs.attempts > rhs.attempts
            }
            return lhs.totalDeduction > rhs.totalDeduction
        }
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
