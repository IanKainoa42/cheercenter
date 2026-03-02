//
//  QuickActionButton.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import SwiftUI

/// Quick action button for skill selection shortcuts
struct QuickActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.horizontal, AppConfiguration.UI.mediumPadding)
                .padding(.vertical, AppConfiguration.UI.smallPadding)
                .background(AppConfiguration.Colors.primary)
                .foregroundColor(.white)
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
        }
    }
}
