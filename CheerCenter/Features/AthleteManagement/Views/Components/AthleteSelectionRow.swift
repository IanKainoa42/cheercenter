//
//  AthleteSelectionRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI
import UIKit

/// Unified athlete selection row component with configurable styling
struct AthleteSelectionRow: View {
    let athlete: Athlete
    let isSelected: Bool
    let onToggle: () -> Void
    var selectionColor: Color = AppConfiguration.Colors.primary
    var showFullName: Bool = false
    
    private var athleteName: String {
        showFullName ? (athlete.name ?? "Unknown Athlete") : AthleteNameFormatter.shortName(for: athlete)
    }

    var body: some View {
        HStack {
            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onToggle()
            }) {
                HStack {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? selectionColor : .gray)
                        .font(.title2)
                        .accessibilityHidden(true)
                        .frame(minWidth: 44, minHeight: 44)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(athleteName)
                            .font(showFullName ? .headline : .body)
                            .fontWeight(isSelected ? .medium : .regular)
                            .foregroundColor(.primary)
                    }
                    
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityLabel(athleteName)
            .accessibilityHint(isSelected ? "Deselects athlete" : "Selects athlete")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
        }
        .padding(.vertical, 4)
    }
}
