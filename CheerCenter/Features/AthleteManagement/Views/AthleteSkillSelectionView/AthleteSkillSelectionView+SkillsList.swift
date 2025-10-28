//
//  AthleteSkillSelectionView+SkillsList.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct AthleteSkillSelectionSkillsList: View {
    let skills: [OfficialSkill]
    let isLoading: Bool
    @Binding var selectedSkill: OfficialSkill?
    let routineSkills: [OfficialSkill]
    let onSkillTap: (OfficialSkill) -> Void
    
    var body: some View {
        if isLoading {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Loading skills...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List(skills, id: \.id) { skill in
                OfficialSkillRowView(
                    skill: skill,
                    onTap: {
                        onSkillTap(skill)
                    },
                    isSelected: selectedSkill?.name == skill.name && selectedSkill?.difficulty == skill.difficulty,
                    isInRoutine: routineSkills.contains { $0.name == skill.name }
                )
                .listRowBackground(
                    (selectedSkill?.name == skill.name && selectedSkill?.difficulty == skill.difficulty)
                    ? Color.blue.opacity(0.1)
                    : Color.clear
                )
            }
            .listStyle(PlainListStyle())
        }
    }
}

#Preview {
    let sampleSkills = [
        OfficialSkill(name: "Back Handspring", difficulty: "Level 1", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
        OfficialSkill(name: "Round Off Back Handspring", difficulty: "Level 2", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
    ]
    
    AthleteSkillSelectionSkillsList(
        skills: sampleSkills,
        isLoading: false,
        selectedSkill: .constant(nil),
        routineSkills: []
    ) { _ in } // Pass onSkillTap closure
}
