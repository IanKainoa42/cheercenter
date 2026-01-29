//
//  OfficialSkillPickerViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import Foundation
import SwiftUI

/// Filter options for skill selection
public struct SkillFilterOptions {
    public var difficultyLevel: DifficultyFilter = .all
    public var category: CategoryFilter = .all
    public var style: StyleFilter = .all
    public var tumblingStyle: TumblingStyle = .all

    public init() {}

    public enum DifficultyFilter: String, CaseIterable {
        case all = "All"
        case levelAppropriate = "Level Appropriate"
        case advanced = "Advanced"
        case elite = "Elite"
    }

    public enum CategoryFilter: String, CaseIterable {
        case all = "All"
        case stunt = "Stunt"
        case pyramid = "Pyramid"
        case toss = "Toss"
        case standingTumbling = "Standing Tumbling"
        case runningTumbling = "Running Tumbling"
        case jump = "Jump"
    }

    public enum StyleFilter: String, CaseIterable {
        case all = "All"
        case inversion = "Inversions"
        case release = "Release"
        case twisting = "Twisting"
        case combination = "Combination"
    }

    public enum TumblingStyle: String, CaseIterable {
        case all = "All"
        case handspring = "Handsprings"
        case tuck = "Tucks"
        case layout = "Layouts"
        case whip = "Whips"
        case twist = "Twisting"
    }
}

/// Shared ViewModel for skill picker views to eliminate code duplication
/// Handles loading, filtering, and grouping of official skills for a given team level
@MainActor
public final class OfficialSkillPickerViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()
    @Published public var allSkills: [OfficialSkill] = []
    @Published public var searchText = ""  // Kept for backwards compatibility
    @Published public var filterOptions = SkillFilterOptions()

    // Selection State (for Unified Picker)
    @Published public var selectedSkills: Set<String> = []

    // Configuration
    public var isStuntOnlyMode = false

    // Grouping & Locking
    public enum GroupingStrategy {
        case category
        case tier
    }

    @Published public var groupingStrategy: GroupingStrategy = .category
    public var lockedCategory: SkillFilterOptions.CategoryFilter?
    public var lockedDifficulty: SkillFilterOptions.DifficultyFilter?

    /// Convenience accessor for loading state
    public var isLoading: Bool {
        viewState.isLoading
    }

    public let teamLevel: Int

    // Skills already in the routine (for prioritizing new skills)
    public var routineSkillNames: Set<String> = []

    public init(teamLevel: Int) {
        self.teamLevel = teamLevel
    }

    /// Update routine skill names to prioritize skills not already in routine
    public func updateRoutineSkills(_ skillNames: Set<String>) {
        routineSkillNames = skillNames
    }

    /// Filtered skills based on filter options
    public var filteredSkills: [OfficialSkill] {
        var skills = allSkills

        // Apply Stunt Only Mode (Pre-filter)
        if isStuntOnlyMode {
            skills = skills.filter { skill in
                let name = skill.name.lowercased()
                return name.contains("stunt") || name.contains("toss") || name.contains("lib")
                    || name.contains("extension") || skill.category.lowercased().contains("stunt")
            }
        }

        // Apply difficulty filter (respect lockedDifficulty)
        let effectiveDifficulty = lockedDifficulty ?? filterOptions.difficultyLevel
        switch effectiveDifficulty {
        case .all:
            break
        case .levelAppropriate:
            // Match "Level Appropriate" but exclude "Advanced" and "Elite" variations
            skills = skills.filter {
                let diff = $0.difficulty.lowercased()
                return diff == "level appropriate"
                    || (diff.contains("level appropriate") && !diff.contains("advanced")
                        && !diff.contains("elite"))
            }
        case .advanced:
            // Match skills containing "Advanced" but not "Elite"
            skills = skills.filter {
                let diff = $0.difficulty.lowercased()
                return diff.contains("advanced") && !diff.contains("elite")
            }
        case .elite:
            // Match skills containing "Elite"
            skills = skills.filter {
                $0.difficulty.localizedCaseInsensitiveContains("Elite")
            }
        }

        // Apply category filter (respect lockedCategory)
        let effectiveCategory = lockedCategory ?? filterOptions.category
        switch effectiveCategory {
        case .all:
            break
        case .stunt:
            skills = skills.filter {
                $0.tags.contains(SkillTag.stunt)
                    || $0.category.localizedCaseInsensitiveContains("stunt")
                    || $0.category.localizedCaseInsensitiveContains("partner")
            }
        case .toss:
            skills = skills.filter {
                $0.tags.contains(SkillTag.toss)
                    || $0.category.localizedCaseInsensitiveContains("toss")
            }
        case .pyramid:
            skills = skills.filter {
                $0.tags.contains(SkillTag.pyramid)
                    || $0.category.localizedCaseInsensitiveContains("pyramid")
            }
        case .standingTumbling:
            skills = skills.filter {
                $0.tags.contains(SkillTag.standing)
                    || $0.category.localizedCaseInsensitiveContains("standing")
            }
        case .runningTumbling:
            skills = skills.filter {
                $0.tags.contains(SkillTag.running)
                    || $0.category.localizedCaseInsensitiveContains("running")
            }
        case .jump:
            skills = skills.filter {
                $0.tags.contains(SkillTag.jump)
                    || $0.category.localizedCaseInsensitiveContains("jump")
            }
        }

        // Apply style filter
        switch filterOptions.style {
        case .all:
            break
        case .inversion:
            skills = skills.filter { $0.tags.contains(SkillTag.inversion) }
        case .release:
            skills = skills.filter { $0.tags.contains(SkillTag.release) }
        case .twisting:
            skills = skills.filter { skill in
                skill.tags.contains { tag in
                    if case .twist = tag { return true }
                    return false
                }
            }
        case .combination:
            skills = skills.filter { $0.isSequence }
        }

        // Apply tumbling style filter
        switch filterOptions.tumblingStyle {
        case .all:
            break
        case .handspring:
            skills = skills.filter { $0.name.localizedCaseInsensitiveContains("handspring") }
        case .tuck:
            skills = skills.filter { $0.name.localizedCaseInsensitiveContains("tuck") }
        case .layout:
            skills = skills.filter { $0.name.localizedCaseInsensitiveContains("layout") }
        case .whip:
            skills = skills.filter { $0.name.localizedCaseInsensitiveContains("whip") }
        case .twist:
            skills = skills.filter {
                $0.name.localizedCaseInsensitiveContains("full")
                    || $0.name.localizedCaseInsensitiveContains("double")
                    || $0.name.localizedCaseInsensitiveContains("twist")
                    || $0.name.localizedCaseInsensitiveContains("arabian")
            }
        }

        // Sort: skills NOT in routine first, then alphabetically
        return skills.sorted { skill1, skill2 in
            let skill1InRoutine = routineSkillNames.contains(skill1.name)
            let skill2InRoutine = routineSkillNames.contains(skill2.name)

            // Prioritize skills not in routine
            if skill1InRoutine != skill2InRoutine {
                return !skill1InRoutine  // false (not in routine) comes before true (in routine)
            }

            // If both are in routine or both are not, sort alphabetically
            return skill1.name < skill2.name
        }
    }

    /// Skills grouped by category or tier, preserving prioritization
    public var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        switch groupingStrategy {
        case .category:
            let grouped = Dictionary(grouping: filteredSkills) { $0.category }
            return grouped.map { (category: $0.key, skills: $0.value) }
                .sorted { $0.category < $1.category }

        case .tier:
            var groups: [(String, [OfficialSkill])] = []

            // Level
            let levelSkills = filteredSkills.filter {
                SkillTier.from(difficulty: $0.difficulty) == .level
            }
            if !levelSkills.isEmpty {
                groups.append((SkillTier.level.displayName, levelSkills))
            }

            // Advanced
            let advancedSkills = filteredSkills.filter {
                SkillTier.from(difficulty: $0.difficulty) == .advanced
            }
            if !advancedSkills.isEmpty {
                groups.append((SkillTier.advanced.displayName, advancedSkills))
            }

            // Elite
            let eliteSkills = filteredSkills.filter {
                SkillTier.from(difficulty: $0.difficulty) == .elite
            }
            if !eliteSkills.isEmpty {
                groups.append((SkillTier.elite.displayName, eliteSkills))
            }

            return groups
        }
    }

    /// Load skills asynchronously for the configured team level
    public func loadSkills() async {
        viewState.setLoading(true)
        let skills = await OfficialSkillsData.shared.getSkillsForLevel(teamLevel)
        await MainActor.run {
            self.allSkills = skills
            self.viewState.setLoading(false)
        }
    }

    // MARK: - Selection Management

    public func toggleSelection(_ skill: OfficialSkill) {
        if selectedSkills.contains(skill.id) {
            selectedSkills.remove(skill.id)
        } else {
            selectedSkills.insert(skill.id)
        }
    }

    public func selectAll(in category: String?) {
        let skillsToSelect: [OfficialSkill]
        if let category = category {
            skillsToSelect = filteredSkills.filter { $0.category == category }
        } else {
            skillsToSelect = filteredSkills
        }

        selectedSkills.formUnion(skillsToSelect.map { $0.id })
    }

    public func clearSelection() {
        selectedSkills.removeAll()
    }
}
