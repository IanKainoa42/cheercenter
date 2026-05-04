//
//  SkillViewModel+Performance.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CheerRulesKit
import CoreData
import Foundation

extension SkillViewModel {
    // MARK: - Aggregated Performance (All Athletes + Team)

    /// Returns aggregated performance stats for a skill across all athletes and team-level records
    /// Use this for heat maps and overview displays where you want the full picture
    func aggregatedPerformanceSummary(for skill: Skill) -> TeamSkillPerformanceSummary {
        guard let team = skill.routine?.team else { return .empty }
        guard let rawPerformances = skill.performances as? Set<SkillPerformance>,
              !rawPerformances.isEmpty else { return .empty }

        // Include ALL performances for this skill from the team's sessions
        let allPerformances = rawPerformances.filter { performance in
            guard let sessionTeam = performance.session?.team else { return false }
            return CoreDataSafetyUtils.safeObjectComparison(sessionTeam, team)
        }
        guard !allPerformances.isEmpty else { return .empty }

        // ⚡ Bolt: Use Schwartzian transform to prevent O(N log N) core data faults during sort
        let sortedPerformances = allPerformances
            .map { ($0, $0.session?.date) }
            .sorted { ($0.1 ?? .distantPast) > ($1.1 ?? .distantPast) }
            .map { $0.0 }

        let records = sortedPerformances.map { $0.toRecord() }
        let totals = PracticeAnalytics.totals(for: records)
        let hitCount = records.reduce(into: 0) { partial, record in
            if record.status.isHit { partial += 1 }
        }

        let history = sortedPerformances.map { performance in
            TeamSkillPerformanceHistoryEntry(
                id: performance.objectID,
                date: performance.session?.date,
                sessionFocus: performance.session?.focus,
                status: performance.statusValue,
                deduction: performance.deductionValue,
                notes: performance.notes
            )
        }

        return TeamSkillPerformanceSummary(
            totals: totals,
            history: history,
            hitCount: hitCount,
            lastUpdated: sortedPerformances.first?.session?.date
        )
    }

    // MARK: - Team Performance Analytics (Team-level only, no individual athletes)
    func teamPerformanceSummary(for skill: Skill) -> TeamSkillPerformanceSummary {
        guard let team = skill.section?.routine?.team else { return .empty }
        guard let rawPerformances = skill.performances as? Set<SkillPerformance>, !rawPerformances.isEmpty else { return .empty }

        let teamPerformances = rawPerformances.filter { performance in
            guard let sessionTeam = performance.session?.team else { return false }
            return CoreDataSafetyUtils.safeObjectComparison(sessionTeam, team) && performance.athlete == nil
        }
        guard !teamPerformances.isEmpty else { return .empty }

        // ⚡ Bolt: Use Schwartzian transform to prevent O(N log N) core data faults during sort
        let sortedPerformances = teamPerformances
            .map { ($0, $0.session?.date) }
            .sorted { ($0.1 ?? .distantPast) > ($1.1 ?? .distantPast) }
            .map { $0.0 }

        let records = sortedPerformances.map { $0.toRecord() }
        let totals = PracticeAnalytics.totals(for: records)
        let hitCount = records.reduce(into: 0) { partial, record in if record.status.isHit { partial += 1 } }

        let history = sortedPerformances.map { performance in
            TeamSkillPerformanceHistoryEntry(
                id: performance.objectID,
                date: performance.session?.date,
                sessionFocus: performance.session?.focus,
                status: performance.statusValue,
                deduction: performance.deductionValue,
                notes: performance.notes
            )
        }

        return TeamSkillPerformanceSummary(
            totals: totals,
            history: history,
            hitCount: hitCount,
            lastUpdated: sortedPerformances.first?.session?.date
        )
    }
    
    func athletePerformanceSummary(for skill: Skill, athlete: Athlete) -> AthleteSkillPerformanceSummary {
        guard let rawPerformances = skill.performances as? Set<SkillPerformance>, !rawPerformances.isEmpty else { return .empty }
        
        let athletePerformances = rawPerformances.filter { performance in
            CoreDataSafetyUtils.safeObjectComparison(performance.athlete, athlete)
        }
        guard !athletePerformances.isEmpty else { return .empty }
        
        // ⚡ Bolt: Use Schwartzian transform to prevent O(N log N) core data faults during sort
        let sortedPerformances = athletePerformances
            .map { ($0, $0.session?.date) }
            .sorted { ($0.1 ?? .distantPast) > ($1.1 ?? .distantPast) }
            .map { $0.0 }
        
        let records = sortedPerformances.map { $0.toRecord() }
        let totals = PracticeAnalytics.totals(for: records)
        let hitCount = records.reduce(into: 0) { partial, record in if record.status.isHit { partial += 1 } }
        
        let history = sortedPerformances.map { performance in
            AthleteSkillPerformanceHistoryEntry(
                id: performance.objectID,
                date: performance.session?.date,
                sessionFocus: performance.session?.focus,
                status: performance.statusValue,
                deduction: performance.deductionValue,
                notes: performance.notes
            )
        }
        
        return AthleteSkillPerformanceSummary(
            totals: totals,
            history: history,
            hitCount: hitCount,
            lastUpdated: sortedPerformances.first?.session?.date
        )
    }
}

struct TeamSkillPerformanceSummary {
    let totals: PracticeAnalytics.Totals
    let history: [TeamSkillPerformanceHistoryEntry]
    let hitCount: Int
    let lastUpdated: Date?

    var missCount: Int { max(totals.attempts - hitCount, 0) }
    var hitRate: Double { totals.hitRate }
    var hasData: Bool { totals.attempts > 0 }
    var latestStatus: PerformanceStatus? { history.first?.status }

    static let empty = TeamSkillPerformanceSummary(
        totals: PracticeAnalytics.totals(for: []),
        history: [],
        hitCount: 0,
        lastUpdated: nil as Date?
    )
}

struct AthleteSkillPerformanceSummary {
    let totals: PracticeAnalytics.Totals
    let history: [AthleteSkillPerformanceHistoryEntry]
    let hitCount: Int
    let lastUpdated: Date?

    var missCount: Int { max(totals.attempts - hitCount, 0) }
    var hitRate: Double { totals.hitRate }
    var hasData: Bool { totals.attempts > 0 }
    var latestStatus: PerformanceStatus? { history.first?.status }

    static let empty = AthleteSkillPerformanceSummary(
        totals: PracticeAnalytics.totals(for: []),
        history: [],
        hitCount: 0,
        lastUpdated: nil as Date?
    )
}

struct TeamSkillPerformanceHistoryEntry: Identifiable {
    // swiftlint:disable:next nsmanagedobjectid
    let id: NSManagedObjectID
    let date: Date?
    let sessionFocus: String?
    let status: PerformanceStatus
    let deduction: Double
    let notes: String?

    var displayFocus: String {
        guard let sessionFocus, !sessionFocus.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Practice Session"
        }
        return sessionFocus
    }

    var hasNotes: Bool {
        guard let notes else { return false }
        return !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct AthleteSkillPerformanceHistoryEntry: Identifiable {
    // swiftlint:disable:next nsmanagedobjectid
    let id: NSManagedObjectID
    let date: Date?
    let sessionFocus: String?
    let status: PerformanceStatus
    let deduction: Double
    let notes: String?

    var displayFocus: String {
        guard let sessionFocus, !sessionFocus.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Practice Session"
        }
        return sessionFocus
    }

    var hasNotes: Bool {
        guard let notes else { return false }
        return !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
