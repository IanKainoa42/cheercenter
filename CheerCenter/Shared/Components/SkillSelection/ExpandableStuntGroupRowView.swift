//
//  ExpandableStuntGroupRowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI
import UIKit

/// Expandable row showing a stunt group with its members
struct ExpandableStuntGroupRowView: View {
    let stuntGroup: StuntGroup
    let isExpanded: Bool
    let isSelected: Bool
    let onToggleExpansion: () -> Void
    let onToggleSelection: () -> Void

    private var members: [Athlete] {
        stuntGroup.orderedAthletes
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Stunt Group Row
            HStack(spacing: 8) {
                Button(action: onToggleExpansion) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(isExpanded ? "Collapse \(stuntGroup.name ?? "group")" : "Expand \(stuntGroup.name ?? "group")")

                // Group Selection Toggle
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onToggleSelection()
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(isSelected ? AppConfiguration.Colors.primary : .gray)
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityHidden(true)

                        Text(stuntGroup.name ?? "Unnamed Group")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(members.count) athletes")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(stuntGroup.name ?? "Unnamed Group"), \(members.count) athletes")
                .accessibilityHint(isSelected ? "Deselects group" : "Selects group")
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .background(Color.gray.opacity(0.05))
            .contentShape(Rectangle())

            // Expanded athletes
            if isExpanded {
                ForEach(members, id: \.objectID) { athlete in
                    SkillAthleteRowView(athlete: athlete)
                        .padding(.leading, 28)
                }
            }
        }
    }
}
