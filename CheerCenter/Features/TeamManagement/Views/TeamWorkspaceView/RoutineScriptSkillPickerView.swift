//
//  RoutineScriptSkillPickerView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/27/25.
//

import SwiftUI

/// A picker view for selecting official skills in the routine script
/// Replaces TextField inputs to avoid keyboard performance issues
/// Organizes skills by difficulty tier (Level, Advanced, Elite) like the scoring rubric
struct RoutineScriptSkillPickerView: View {
    let teamLevel: Int
    let categoryType: RoutineDifficultyCategoryType
    let requiredTier: SkillExpectation?
    @Binding var selectedSkillName: String
    @Environment(\.dismiss) private var dismiss
    
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoading = true
    @State private var searchText = ""
    
    /// Skills organized by tier (Level, Advanced, Elite) - mirrors scoring rubric structure
    /// All skills are filtered by team level and category type
    private var skillsByTier: [SkillTierGroup] {
        // Skills are already filtered by team level via getSkillsForLevel(teamLevel)
        var filtered = allSkills
        
        // Filter by category type (stunts, tosses, etc.)
        filtered = filtered.filter { skill in
            switch categoryType {
            case .stunts:
                return skill.category.hasPrefix("Stunts")
            case .tosses:
                return skill.category == "Tosses"
            case .standingTumbling:
                return skill.category == "Standing Tumbling"
            case .runningTumbling:
                return skill.category == "Running Tumbling"
            case .pyramid:
                return skill.category == "Pyramid"
            case .jumps:
                // Jumps aren't included in the official skills database yet
                return false
            }
        }
        
        // Filter by required tier if specified (for skill slots with tier requirements)
        if let requiredTier = requiredTier {
            filtered = filtered.filter { skill in
                let skillTier = skillTierFromDifficulty(skill.difficulty)
                switch requiredTier {
                case .levelAppropriate:
                    return skillTier == .level
                case .advanced:
                    return skillTier == .advanced
                case .elite:
                    return skillTier == .elite
                }
            }
        }
        
        // Filter by search text (optional search within filtered results)
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        // Group by tier for display
        var groups: [SkillTierGroup] = []
        
        let levelSkills = filtered.filter { skillTierFromDifficulty($0.difficulty) == .level }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        if !levelSkills.isEmpty {
            groups.append(SkillTierGroup(tier: .level, skills: levelSkills))
        }
        
        let advancedSkills = filtered.filter { skillTierFromDifficulty($0.difficulty) == .advanced }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        if !advancedSkills.isEmpty {
            groups.append(SkillTierGroup(tier: .advanced, skills: advancedSkills))
        }
        
        let eliteSkills = filtered.filter { skillTierFromDifficulty($0.difficulty) == .elite }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        if !eliteSkills.isEmpty {
            groups.append(SkillTierGroup(tier: .elite, skills: eliteSkills))
        }
        
        return groups
    }
    
    /// Convert difficulty string to SkillTier
    private func skillTierFromDifficulty(_ difficulty: String) -> SkillTier {
        let lowercased = difficulty.lowercased()
        if lowercased.contains("elite") {
            return .elite
        } else if lowercased.contains("advanced") {
            return .advanced
        } else {
            return .level
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar (no keyboard focus to avoid performance issues)
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search skills...", text: $searchText)
                        .textFieldStyle(.plain)
                        .autocorrectionDisabled()
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                
                if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading skills...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if skillsByTier.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "list.bullet")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        Text("No skills available")
                            .font(.headline)
                        Text(categoryType == .jumps 
                             ? "\(categoryType.displayName) skills are not in the official skills database"
                             : requiredTier != nil
                             ? "No \(requiredTier?.label ?? "") skills match your search"
                             : "No skills match your search")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    List {
                        ForEach(skillsByTier) { group in
                            SwiftUI.Section {
                                ForEach(group.skills, id: \.id) { skill in
                                    Button(action: {
                                        selectedSkillName = skill.name
                                        dismiss()
                                    }) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(skill.name)
                                                    .font(.subheadline)
                                                    .foregroundColor(.primary)
                                                Text(skill.category)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            
                                            Spacer()
                                            
                                            Text(skill.difficulty)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(DifficultyColorHelper.color(for: skill))
                                                .foregroundColor(.white)
                                                .cornerRadius(6)
                                        }
                                        .padding(.vertical, 4)
                                    }
                                    .buttonStyle(.plain)
                                }
                            } header: {
                                HStack {
                                    Text(group.tier.displayName)
                                        .font(.headline)
                                        .foregroundColor(group.tier.accentColor)
                                    Spacer()
                                    Text("\(group.skills.count)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Select Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") {
                        selectedSkillName = ""
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            loadSkills()
        }
    }
    
    private func loadSkills() {
        isLoading = true
        // Load skills filtered by team level - getSkillsForLevel ensures only level-appropriate skills are returned
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { result in
            Task { @MainActor in
                switch result {
                case .success(let skills):
                    // Skills are already filtered by team level
                    self.allSkills = skills
                    self.isLoading = false
                case .failure(let error):
                    print("Error loading skills for level \(teamLevel): \(error)")
                    self.allSkills = []
                    self.isLoading = false
                }
            }
        }
    }
}

// MARK: - Supporting Types

/// Group of skills organized by tier
struct SkillTierGroup: Identifiable {
    let id = UUID()
    let tier: SkillTier
    let skills: [OfficialSkill]
}

extension SkillTier {
    var displayName: String {
        switch self {
        case .level:
            return "Level Appropriate"
        case .advanced:
            return "Advanced"
        case .elite:
            return "Elite"
        }
    }
    
    var accentColor: Color {
        switch self {
        case .level:
            return .green
        case .advanced:
            return .orange
        case .elite:
            return .red
        }
    }
}
