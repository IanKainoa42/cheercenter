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

                        let filledCount = group.filledPositionsCount
                        let isComplete = filledCount == StuntPosition.all.count
                        Text(isComplete ? "Complete (\(filledCount)/\(StuntPosition.all.count))" : "In Progress (\(filledCount)/\(StuntPosition.all.count))")
                            .font(.caption)
                            .foregroundColor(isComplete ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(isComplete ? AppConfiguration.Colors.success.opacity(0.1) : AppConfiguration.Colors.warning.opacity(0.1))
                            .clipShape(Capsule())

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
            .accessibilityLabel("\(group.name ?? "Unnamed Group"), \(group.filledPositionsCount == StuntPosition.all.count ? "Complete" : "In Progress") (\(group.filledPositionsCount) of \(StuntPosition.all.count))")
            .accessibilityHint(isSelected ? "Double tap to deselect" : "Double tap to select")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        }
        .padding(.vertical, 4)
    }
}
