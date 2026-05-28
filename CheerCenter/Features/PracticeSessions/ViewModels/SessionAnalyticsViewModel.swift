//
//  SessionAnalyticsViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import Combine
import CoreData
import Foundation
import SwiftUI

/// Data model for the practice tracker overview section
struct PracticeTrackerOverviewData {
    let isCalculating: Bool
    let totals: PracticeAnalytics.Totals
    let sessionCount: Int
    let topSkillIssues: [PracticeAnalytics.SkillSummary]
    let athleteLoads: [PracticeAnalytics.AthleteSummary]
}

/// Encapsulates all state related to analytics to simplify management.
struct AnalyticsCache {
    var records: [SkillPerformanceRecord] = []
    var totals: PracticeAnalytics.Totals?
    var skillSummaries: [PracticeAnalytics.SkillSummary] = []
    var isLoading = false
}

/// Data model for the grouped skills section in the detail view.
struct GroupedSkillsData {
    let name: String
    let skills: [Skill]
}

/// Manages analytics calculations and data processing for practice sessions
@MainActor
final class SessionAnalyticsViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var isCalculating = false
    @Published var overviewData: PracticeTrackerOverviewData?
    @Published var detailAnalyticsCache = AnalyticsCache()
    @Published var detailGroupedSkills: [GroupedSkillsData] = []

    // MARK: - Private State

    private var analyticsTask: Task<Void, Never>?
    private var cachedPerformancesBySkillID: [NSManagedObjectID: [SkillPerformance]] = [:]
    private var cachedArchivedPerformances: [SkillPerformance] = []
    var selectedSession: PracticeSession?

    // MARK: - Computed Properties

    /// The calculated totals for the selected session's analytics.
    var detailTotals: PracticeAnalytics.Totals {
        detailAnalyticsCache.totals
            ?? PracticeAnalytics.Totals(
                attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0,
                notAttempted: 0
            )
    }

    /// The calculated skill summaries for the selected session's analytics.
    var detailSkillSummaries: [PracticeAnalytics.SkillSummary] {
        detailAnalyticsCache.skillSummaries
    }

    // MARK: - Public Methods

    /// Loads all necessary data for the `PracticeSessionDetailView`.
    /// - Parameter seedIfEmpty: If true, seeds default 'hit' performances if the session has none.
    func loadDataForDetailView(
        session: PracticeSession,
        seedIfEmpty: Bool = false,
        seedPerformancesHandler: ((PracticeSession) async -> Void)? = nil
    ) async {
        self.selectedSession = session

        if seedIfEmpty
            && (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self))?
                .isEmpty ?? true,
            let seedHandler = seedPerformancesHandler {
            await seedHandler(session)
        }

        // Build grouped skills synchronously as it's fast.
        self.detailGroupedSkills = buildGroupedSkills(for: session)

        // Refresh performance cache synchronously
        self.refreshPerformanceCache(for: session)

        // Load analytics asynchronously.
        await loadAnalyticsForDetailView(session: session)
    }

    /// Returns the performance records for a specific skill, sorted by athlete name.
    func performances(for skill: Skill) -> [SkillPerformance] {
        cachedPerformancesBySkillID[skill.objectID] ?? []
    }

    /// Returns performances that are no longer linked to a skill (archived).
    var archivedPerformances: [SkillPerformance] {
        cachedArchivedPerformances
    }

    /// Get performance data by category for a session
    func getPerformanceDataByCategory(for session: PracticeSession) -> [String: [SkillPerformance]] {
        guard let performances = session.performances?.allObjects as? [SkillPerformance] else {
            return [:]
        }

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var grouped: [String: [SkillPerformance]] = [:]
        for performance in performances {
            let key = performance.skill?.category?.name ?? "Unknown"
            var list = grouped[key] ?? []
            list.append(performance)
            grouped[key] = list
        }
        return grouped
    }

    /// Get hit rate by category for a session
    func getHitRateByCategory(for session: PracticeSession) -> [String: Double] {
        // Optimized to avoid intermediate dictionary allocations [String: [SkillPerformance]]
        // O(N) single pass vs O(N) grouping + O(N) filtering
        guard let performances = session.performances?.allObjects as? [SkillPerformance] else {
            return [:]
        }

        var stats: [String: (hits: Int, total: Int)] = [:]
        for performance in performances {
            let categoryName = performance.skill?.category?.name ?? "Unknown"
            var current = stats[categoryName] ?? (hits: 0, total: 0)

            current.total += 1
            if performance.statusValue.isHit {
                current.hits += 1
            }
            stats[categoryName] = current
        }

        return stats.mapValues { stats in
            stats.total > 0 ? Double(stats.hits) / Double(stats.total) : 0.0
        }
    }

    // MARK: - Private Methods

    private func refreshPerformanceCache(for session: PracticeSession) {
        guard
            let rawPerformances = CoreDataSafetyUtils.safeGetObjects(
                session.performances, as: SkillPerformance.self)
        else {
            cachedPerformancesBySkillID = [:]
            cachedArchivedPerformances = []
            return
        }

        // Group performances by skill objectID
        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var grouped: [NSManagedObjectID?: [SkillPerformance]] = [:]
        for perf in rawPerformances {
            let key = perf.skill?.objectID
            var list = grouped[key] ?? []
            list.append(perf)
            grouped[key] = list
        }

        // Process assigned performances
        var newMap: [NSManagedObjectID: [SkillPerformance]] = [:]
        for (key, value) in grouped {
            if let key = key {
                newMap[key] = value.sorted { $0.displayAthleteName < $1.displayAthleteName }
            }
        }
        self.cachedPerformancesBySkillID = newMap

        // Process archived (unassigned) performances
        if let unassigned = grouped[nil] {
            self.cachedArchivedPerformances = unassigned.sorted {
                $0.displaySkillName < $1.displaySkillName
            }
        } else {
            self.cachedArchivedPerformances = []
        }
    }

    private func loadAnalyticsForDetailView(session: PracticeSession) async {
        guard !detailAnalyticsCache.isLoading else { return }
        detailAnalyticsCache.isLoading = true

        // Fetch records on MainActor to avoid threading issues with Core Data
        let flattenedRecords = session.performanceRecords()

        // Offload heavy calculation to background task
        // Also fixes bug where chunking caused fragmented analytics summaries
        let (totals, summaries) = await Task.detached(priority: .userInitiated) {
            let totals = PracticeAnalytics.totals(for: flattenedRecords)
            let summaries = PracticeAnalytics.summariesBySkill(for: flattenedRecords)
            return (totals, summaries)
        }.value

        guard !Task.isCancelled else { return }

        self.detailAnalyticsCache.records = flattenedRecords
        self.detailAnalyticsCache.totals = totals
        self.detailAnalyticsCache.skillSummaries = summaries
        self.detailAnalyticsCache.isLoading = false
    }

    private func buildGroupedSkills(for session: PracticeSession) -> [GroupedSkillsData] {
        guard let routine = session.routine ?? session.team?.routine,
            let rawSkills = CoreDataSafetyUtils.safeGetObjects(routine.skills, as: Skill.self)
        else {
            return []
        }

        let sorted = rawSkills.sorted { lhs, rhs in
            if lhs.sectionOrder != rhs.sectionOrder {
                return lhs.sectionOrder < rhs.sectionOrder
            }
            let leftName = (lhs.sectionName ?? lhs.name ?? "")
            let rightName = (rhs.sectionName ?? rhs.name ?? "")
            // ⚡ Bolt: Use caseInsensitiveCompare to prevent expensive string allocations during sorting
            let comparison = leftName.caseInsensitiveCompare(rightName)

            if comparison == .orderedSame {
                return (lhs.name ?? "") < (rhs.name ?? "")
            }
            return comparison == .orderedAscending
        }

        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:)
        var groups: [String: [Skill]] = [:]
        for skill in sorted {
            let key = skill.sectionName ?? "Unassigned"
            var list = groups[key] ?? []
            list.append(skill)
            groups[key] = list
        }

        return groups.map { key, value in
            GroupedSkillsData(name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }.sorted { lhs, rhs in
            (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0)
                || (lhs.skills.first?.sectionOrder == rhs.skills.first?.sectionOrder
                    && lhs.name < rhs.name)
        }
    }
}
