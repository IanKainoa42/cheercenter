//
//  DifficultyBadge.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import SwiftUI

/// Shared component for displaying skill difficulty badges with consistent styling
struct DifficultyBadge: View {
    let difficulty: String
    
    private var color: Color {
        DifficultyColorHelper.color(
            for: OfficialSkill(
                name: "",
                difficulty: difficulty,
                isSequence: false,
                sequenceSkills: nil,
                category: "",
                level: 1
            ))
    }
    
    var body: some View {
        Text(difficulty)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color)
            .cornerRadius(6)
    }
}

