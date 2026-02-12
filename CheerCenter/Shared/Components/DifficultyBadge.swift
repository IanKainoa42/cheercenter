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
        DifficultyColorHelper.color(for: difficulty)
    }
    
    var body: some View {
        Text(difficulty)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, AppConfiguration.UI.smallPadding)
            .padding(.vertical, AppConfiguration.UI.smallPadding / 2)
            .background(color)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }
}
