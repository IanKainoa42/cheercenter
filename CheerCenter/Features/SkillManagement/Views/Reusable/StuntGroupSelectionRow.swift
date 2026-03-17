//
//  StuntGroupSelectionRow.swift
//  CheerCenter
//
//  Created by Jules on 10/24/24.
//

import SwiftUI
import UIKit

/// Unified stunt group selection row component with configurable styling
struct StuntGroupSelectionRow: View {
    let group: StuntGroup
    let isSelected: Bool
    let onToggle: () -> Void
    var selectionColor: Color = AppConfiguration.Colors.primary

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

                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name ?? "Unnamed Group")
                            .font(.headline)
                            .foregroundColor(.primary)

                        let filledPositions = group.filledPositionsCount
                        let isComplete = filledPositions == StuntPosition.all.count
                        Text(isComplete ? "Complete (\(filledPositions)/\(StuntPosition.all.count))" : "In Progress (\(filledPositions)/\(StuntPosition.all.count))")
                            .font(.caption)
                            .foregroundColor(isComplete ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)

                        Group {
                            if let flyer = group.flyer {
                                Text("Flyer: \(flyer.name ?? "Unknown")")
                            }
                            if let mainBase = group.mainBase {
                                Text("Main Base: \(mainBase.name ?? "Unknown")")
                            }
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }

                    Spacer()
                }
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(group.name ?? "Unnamed Group"), \(group.filledPositionsCount) of \(StuntPosition.all.count) positions filled, \(group.filledPositionsCount == StuntPosition.all.count ? "Complete" : "Incomplete")")
            .accessibilityHint(isSelected ? "Double tap to deselect" : "Double tap to select")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        }
        .padding(.vertical, 4)
    }
}
