//
//  ScoresheetViewModel.swift
//  CheerCenter
//
//  Created by Gemini on 1/18/26.
//

import Combine
import CoreData
import Foundation
import SwiftUI

/// Represents difficulty tier breakdown for a category
struct DifficultyBreakdown {
    var eliteCount: Int = 0
    var advancedCount: Int = 0
    var levelCount: Int = 0

    var total: Int { eliteCount + advancedCount + levelCount }

    var eliteSkills: [Skill] = []
    var advancedSkills: [Skill] = []
    var levelSkills: [Skill] = []

    /// Count of Advanced or Elite skills (for DOD calculations)
    var advancedOrEliteCount: Int { eliteCount + advancedCount }
}

/// Represents a group of skills in a scoring category with requirement info
struct ScoresheetCategoryData: Identifiable {
    let id = UUID()
    let type: RoutineDifficultyCategoryType
    let skills: [Skill]
    let difficultyBreakdown: DifficultyBreakdown
    /// Requirement status from scoring engine (uses QuantityStatus)
    var requirementStatuses: [QuantityStatus]

    var skillCount: Int { skills.count }

    var groupCount: Int {
        skills.reduce(0) { $0 + ($1.stuntGroups?.count ?? 0) }
    }

    var athleteCount: Int {
        skills.reduce(0) { $0 + ($1.athletes?.count ?? 0) }
    }

    /// Returns the appropriate participation label based on category type
    var participationLabel: String {
        switch type {
        case .stunts, .pyramid, .tosses:
            return groupCount == 1 ? "\(groupCount) group" : "\(groupCount) groups"
        case .standingTumbling, .runningTumbling, .jumps:
            return athleteCount == 1 ? "\(athleteCount) athlete" : "\(athleteCount) athletes"
        }
    }

    /// Indicates if this category uses stunt groups for participation
    var usesGroups: Bool {
        switch type {
        case .stunts, .pyramid, .tosses:
            return true
        case .standingTumbling, .runningTumbling, .jumps:
            return false
        }
    }

    /// Check if all requirements are complete
    var allRequirementsMet: Bool {
        requirementStatuses.allSatisfy { $0.isComplete }
    }

    /// Primary requirement status (first one)
    var primaryRequirement: QuantityStatus? {
        requirementStatuses.first
    }
}

@MainActor
final class ScoresheetViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published private(set) var categories: [ScoresheetCategoryData] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasRoutine = false
    @Published private(set) var scoringReadiness: ScoringReadiness?

    // MARK: - Dependencies
    private weak var team: Team?
    private let scoringEngine = RoutineScoringEngine()
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization
    init() {
        setupObservers()
    }

    private func setupObservers() {
        // Observe scoring readiness changes from the engine
        scoringEngine.$scoringReadiness
            .receive(on: RunLoop.main)
            .sink { [weak self] readiness in
                guard let self = self, let readiness = readiness else { return }
                self.scoringReadiness = readiness
                self.updateCategoriesWithReadiness(readiness)
            }
            .store(in: &cancellables)
    }

    // MARK: - Public Methods

    func setTeam(_ team: Team?) {
        self.team = team
        refreshData()
    }

    func refreshData() {
        guard let team = team else {
            categories = []
            hasRoutine = false
            scoringReadiness = nil
            return
        }

        hasRoutine = team.routine != nil

        // Trigger scoring engine - it will publish scoringReadiness which we observe
        scoringEngine.scoreRoutine(for: team)

        guard let routine = team.routine,
            let skillsSet = routine.skills
        else {
            categories = []
            return
        }

        let skills = skillsSet.allObjects as? [Skill] ?? []

        // Group skills by their derived category type
        var categoryMap: [RoutineDifficultyCategoryType: [Skill]] = [:]

        for skill in skills {
            if let categoryType = skill.derivedCategoryType {
                categoryMap[categoryType, default: []].append(skill)
            }
        }

        // Build category data in display order (without readiness initially)
        categories = RoutineDifficultyCategoryType.allCases.compactMap { type in
            guard let categorySkills = categoryMap[type], !categorySkills.isEmpty else {
                return nil
            }

            // Sort skills by section order
            let sortedSkills = categorySkills.sorted { ($0.sectionOrder) < ($1.sectionOrder) }

            // Calculate difficulty breakdown
            let breakdown = calculateDifficultyBreakdown(skills: sortedSkills)

            return ScoresheetCategoryData(
                type: type,
                skills: sortedSkills,
                difficultyBreakdown: breakdown,
                requirementStatuses: []
            )
        }

        // If we already have readiness, apply it
        if let readiness = scoringReadiness {
            updateCategoriesWithReadiness(readiness)
        }
    }

    // MARK: - Private Methods

    /// Updates categories with requirement statuses from ScoringReadiness
    private func updateCategoriesWithReadiness(_ readiness: ScoringReadiness) {
        categories = categories.map { category in
            var updated = category
            updated.requirementStatuses = getRequirementStatuses(
                for: category.type, from: readiness)
            return updated
        }
    }

    /// Get requirement statuses for a category type directly from ScoringReadiness
    private func getRequirementStatuses(
        for type: RoutineDifficultyCategoryType,
        from readiness: ScoringReadiness
    ) -> [QuantityStatus] {
        switch type {
        case .stunts:
            // Stunts have multiple requirements from the engine
            return [
                readiness.stuntQuantity,
                readiness.stuntDifficultySkillsByMost,
                readiness.stuntDegreeOfDifficulty,
            ]
        case .pyramid:
            return [
                readiness.pyramidSkillsCount,
                readiness.pyramidStructuresCount,
            ]
        case .tosses:
            return [readiness.tossQuantity]
        case .standingTumbling:
            return [
                readiness.standingTumblingMajoritySync,
                readiness.standingTumblingMost,
            ]
        case .runningTumbling:
            return [
                readiness.runningTumblingCumulative,
                readiness.runningTumblingMostSync,
            ]
        case .jumps:
            return [readiness.jumpQuantity]
        }
    }

    private func calculateDifficultyBreakdown(skills: [Skill]) -> DifficultyBreakdown {
        var breakdown = DifficultyBreakdown()

        for skill in skills {
            let tier = SkillTier.from(difficulty: skill.difficulty ?? "")
            switch tier {
            case .elite:
                breakdown.eliteCount += 1
                breakdown.eliteSkills.append(skill)
            case .advanced:
                breakdown.advancedCount += 1
                breakdown.advancedSkills.append(skill)
            case .level:
                breakdown.levelCount += 1
                breakdown.levelSkills.append(skill)
            }
        }

        return breakdown
    }

    /// Returns all categories (including empty ones) for display purposes
    func allCategoriesWithCounts() -> [(type: RoutineDifficultyCategoryType, count: Int)] {
        let skillsByType = Dictionary(grouping: categories) { $0.type }

        return RoutineDifficultyCategoryType.allCases.map { type in
            let count = skillsByType[type]?.first?.skillCount ?? 0
            return (type: type, count: count)
        }
    }
}
