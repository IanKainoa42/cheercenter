//
//  OfficialSkillPickerViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import Foundation
import SwiftUI

/// Shared ViewModel for skill picker views to eliminate code duplication
/// Handles loading, filtering, and grouping of official skills for a given team level
@MainActor
final class OfficialSkillPickerViewModel: ObservableObject {
    @Published var allSkills: [OfficialSkill] = []
    @Published var isLoading = false
    @Published var searchText = ""
    
    let teamLevel: Int
    
    init(teamLevel: Int) {
        self.teamLevel = teamLevel
    }
    
    /// Filtered skills based on search text
    var filteredSkills: [OfficialSkill] {
        guard !searchText.isEmpty else { return allSkills }
        return allSkills.filter { skill in
            skill.name.localizedCaseInsensitiveContains(searchText) ||
            skill.category.localizedCaseInsensitiveContains(searchText) ||
            skill.difficulty.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    /// Skills grouped by category, sorted alphabetically
    var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return grouped.map { (category: $0.key, skills: $0.value.sorted { $0.name < $1.name }) }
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

