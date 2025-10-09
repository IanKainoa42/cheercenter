//
//  AthleteSkillSelectionView+ActionBar.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct AthleteSkillSelectionActionBar: View {
    let canAssignSkill: Bool
    let isStuntOrTossSkill: Bool
    let onAssign: () -> Void
    
    var body: some View {
        Button(action: onAssign) {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text(isStuntOrTossSkill ? "Assign Stunt Group" : "Assign Skill")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(canAssignSkill ? Color.green : Color.gray)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
        .disabled(!canAssignSkill)
        .padding(.horizontal)
        .padding(.bottom, 8)
        .background(Color(.systemBackground))
    }
}

#Preview {
    AthleteSkillSelectionActionBar(
        canAssignSkill: true,
        isStuntOrTossSkill: false,
        onAssign: {}
    )
}
