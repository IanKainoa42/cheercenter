//
//  OfficialSkillRowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct OfficialSkillRowView: View {
    let skill: OfficialSkill
    let onTap: () -> Void
    let isSelected: Bool
    let isInRoutine: Bool
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(skill.difficulty)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text(skill.category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack {
                    if isInRoutine {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.blue)
                    }
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    let skill = OfficialSkill(
        name: "Back Handspring",
        difficulty: "Level 1",
        isSequence: false,
        sequenceSkills: nil,
        category: "Standing Tumbling",
        level: 1
    )
    
    return OfficialSkillRowView(
        skill: skill,
        onTap: {},
        isSelected: true,
        isInRoutine: false
    )
}
