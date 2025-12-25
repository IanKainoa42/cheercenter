//
//  OfficialSkillPickerViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import Foundation
import SwiftUI

/// Filter options for skill selection
struct SkillFilterOptions {
    var difficultyLevel: DifficultyFilter = .all
    var category: CategoryFilter = .all
    var releaseStyle: ReleaseFilter = .all
    
    enum DifficultyFilter: String, CaseIterable {
        case all = "All"
        case levelAppropriate = "Level Appropriate"
        case advanced = "Advanced"
        case elite = "Elite"
    }
    
    enum CategoryFilter: String, CaseIterable {
        case all = "All"
        case toss = "Toss"
        case pyramid = "Pyramid"
        case stunt = "Stunt"
    }
    
    enum ReleaseFilter: String, CaseIterable {
        case all = "All"
        case release = "Release"
        case nonRelease = "Non-Release"
    }
}

/// Shared ViewModel for skill picker views to eliminate code duplication
/// Handles loading, filtering, and grouping of official skills for a given team level
@MainActor
final class OfficialSkillPickerViewModel: ObservableObject {
    @Published var allSkills: [OfficialSkill] = []
    @Published var isLoading = false
    @Published var searchText = "" // Kept for backwards compatibility, but not used in new filter UI
    @Published var filterOptions = SkillFilterOptions()
    
    let teamLevel: Int
    
    // Skills already in the routine (for prioritizing new skills)
    var routineSkillNames: Set<String> = []
    
    init(teamLevel: Int) {
        self.teamLevel = teamLevel
    }
    
    /// Update routine skill names to prioritize skills not already in routine
    func updateRoutineSkills(_ skillNames: Set<String>) {
        routineSkillNames = skillNames
    }
    
    /// Filtered skills based on filter options
    var filteredSkills: [OfficialSkill] {
        var skills = allSkills
        
        // Apply difficulty filter
        switch filterOptions.difficultyLevel {
        case .all:
            break
        case .levelAppropriate:
            // Match "Level Appropriate" but exclude "Advanced" and "Elite" variations
            skills = skills.filter { 
                let diff = $0.difficulty.lowercased()
                return diff == "level appropriate" || 
                       (diff.contains("level appropriate") && 
                        !diff.contains("advanced") && 
                        !diff.contains("elite"))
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
        
        // Apply category filter
        switch filterOptions.category {
        case .all:
            break
        case .toss:
            skills = skills.filter { $0.category.lowercased() == "toss" }
        case .pyramid:
            skills = skills.filter { $0.category.lowercased() == "pyramid" }
        case .stunt:
            skills = skills.filter { $0.category.lowercased() == "stunt" }
        }
        
        // Apply release style filter
        switch filterOptions.releaseStyle {
        case .all:
            break
        case .release:
            skills = skills.filter { $0.tags.contains(.release) }
        case .nonRelease:
            skills = skills.filter { !$0.tags.contains(.release) }
        }
        
        // Sort: skills NOT in routine first, then alphabetically
        return skills.sorted { skill1, skill2 in
            let skill1InRoutine = routineSkillNames.contains(skill1.name)
            let skill2InRoutine = routineSkillNames.contains(skill2.name)
            
            // Prioritize skills not in routine
            if skill1InRoutine != skill2InRoutine {
                return !skill1InRoutine // false (not in routine) comes before true (in routine)
            }
            
            // If both are in routine or both are not, sort alphabetically
            return skill1.name < skill2.name
        }
    }
    
    /// Skills grouped by category, preserving prioritization from filteredSkills
    /// Categories are sorted alphabetically, but skills within each category maintain
    /// the prioritization order (skills not in routine first, then alphabetically)
    var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        // Dictionary(grouping:) preserves the order of elements as they appear in filteredSkills
        // So the prioritization from filteredSkills is maintained within each group
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return grouped.map { (category: $0.key, skills: $0.value) }
            .sorted { $0.category < $1.category }
    }
    
    /// Load skills asynchronously for the configured team level
    func loadSkills() async {
        isLoading = true
        let skills = await OfficialSkillsData.shared.getSkillsForLevel(teamLevel)
        await MainActor.run {
            self.allSkills = skills
            self.isLoading = false
        }
    }
}

