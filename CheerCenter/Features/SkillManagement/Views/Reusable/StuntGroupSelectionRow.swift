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
                        .frame(minWidth: 44, minHeight: 44)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name ?? "Unnamed Group")
                            .font(.headline)
                            .foregroundColor(.primary)

                        let filledCount = group.filledPositionsCount
                        StuntGroupStatusBadge(stuntGroup: group)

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
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityLabel({
                let isFull = group.filledPositionsCount == StuntPosition.all.count
                let isReady = group.hasRequiredPositions
                let statusText = isFull ? "Complete" : (isReady ? "Ready" : "Incomplete")
                return "\(group.name ?? "Unnamed Group"), \(statusText) (\(group.filledPositionsCount) of \(StuntPosition.all.count))"
            }())
            .accessibilityHint(isSelected ? "Deselects stunt group" : "Selects stunt group")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
        }
        .padding(.vertical, 4)
    }
}
