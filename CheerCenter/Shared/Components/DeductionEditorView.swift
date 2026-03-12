//
//  DeductionEditorView.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Unified component for editing deductions in both Practice and Competition modes.
//

import CoreData
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Defines the input style for the deduction editor.
enum DeductionInputMode {
    /// detailed editing with dropdown pickers (default)
    case pickers
    /// rapid entry with selection chips
    case chips
}

struct DeductionEditorView: View {
    // MARK: - Bindings
    @Binding var type: PerformanceStatus?
    @Binding var athlete: Athlete?
    @Binding var group: StuntGroup?
    @Binding var skill: Skill?
    @Binding var amount: Double
    @Binding var notes: String

    /// Optional binding for "Team/Group" mistake (used in Rapid Entry / Run-Thru mode)
    var isGroupMistake: Binding<Bool>? = nil

    // MARK: - Configuration
    let availableTypes: [PerformanceStatus]
    let availableAthletes: [Athlete]
    let availableGroups: [StuntGroup]
    let availableSkills: [Skill]

    var mode: DeductionInputMode = .pickers
    var showAmount: Bool = true
    var showNotes: Bool = true
    var showHeader: Bool = true
    var title: String = "Deduction Details"

    var inputStyle: InputStyle = .pickers

    enum InputStyle {
        case pickers
        case chips
    }

    // MARK: - Actions
    var onDelete: () -> Void
    var onDone: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            if showHeader {
                headerView
            }

            VStack(alignment: .leading, spacing: 16) {
                if inputStyle == .chips {
                    // Rapid Entry Mode: Who -> What
                    whoChipsSection

                    typeSelectorSection
                } else {
                    // Form Mode: What -> Details -> Who
                    typeSelectorSection

                    // Amount Override
                    if showAmount {
                        HStack {
                            Text("Deduction Amount:")
                                .font(.subheadline)
                            Spacer()
                            TextField("Amount", value: $amount, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                                .textFieldStyle(.roundedBorder)
                                .accessibilityLabel("Deduction Amount")
                        }
                    }

                    // Pickers
                    pickersSection
                }

                // Notes
                if showNotes {
                    TextField("Notes / Impact (Optional)", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("Notes or Impact")
                }
            }
        }
        .padding(showHeader ? AppConfiguration.UI.cardPadding : 0)
        .background(showHeader ? Color(.systemGray6) : Color.clear)
        .cornerRadius(showHeader ? AppConfiguration.UI.mediumCornerRadius : 0)
        .overlay(
            showHeader ?
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(type?.color.opacity(0.5) ?? Color.gray.opacity(0.3), lineWidth: 1)
            : nil
        )
    }

    private var headerView: some View {
        HStack {
            if let type = type, title.isEmpty {
                Label(type.rawValue, systemImage: type.iconName)
                    .font(.headline)
                    .foregroundColor(type.color)
            } else {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: {
                #if os(iOS)
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.warning)
                #endif
                onDelete()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .bold))
                    if onDone != nil {
                        Text("Delete")
                            .font(.caption)
                            .fontWeight(.bold)
                    }
                }
                .foregroundColor(AppConfiguration.Colors.error)
                .padding(.horizontal, onDone != nil ? 16 : 8)
                .frame(height: 44)
                .background(onDone != nil ? AppConfiguration.Colors.error.opacity(0.1) : Color.clear)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete mistake")
            .accessibilityHint("Permanently removes this record")

            if let onDone = onDone {
                Button(action: {
                    #if os(iOS)
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.success)
                    #endif
                    onDone()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                        Text("Done")
                            .font(.caption)
                            .fontWeight(.bold)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(AppConfiguration.Colors.success)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Save and close")
                .accessibilityHint("Confirms details and collapses the form")
            }
        }
    }

    private var typeSelectorSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(inputStyle == .chips ? "What happened?" : "Type:")
                .font(.caption)
                .foregroundColor(.secondary)

            MistakeTypeSelector(
                selection: $type,
                availableTypes: availableTypes,
                style: inputStyle == .chips ? .card : .capsule,
                layout: inputStyle == .chips ? .grid(columns: [GridItem(.flexible()), GridItem(.flexible())]) : .horizontal,
                showPoints: inputStyle == .chips
            ) { newType in
                 // Auto-update amount if needed (even if field is hidden, data should be consistent)
                 amount = newType.recommendedDeduction
            }
        }
    }

    @ViewBuilder
    private var whoChipsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Who?")
                .font(.caption)
                .foregroundColor(.secondary)

            if !availableGroups.isEmpty {
                 LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    if let isGroupMistakeBinding = isGroupMistake {
                        SelectionChip(
                            title: "All Groups",
                            isSelected: isGroupMistakeBinding.wrappedValue,
                            action: {
                                isGroupMistakeBinding.wrappedValue = true
                                athlete = nil
                                group = nil
                            }
                        )
                    }

                    ForEach(availableGroups, id: \.objectID) { stuntGroup in
                        SelectionChip(
                            title: stuntGroup.name ?? "Group",
                            isSelected: group?.objectID == stuntGroup.objectID,
                            action: {
                                group = stuntGroup
                                athlete = nil
                                if let isGroupMistakeBinding = isGroupMistake {
                                    isGroupMistakeBinding.wrappedValue = false
                                }
                            }
                        )
                    }
                 }
            } else if !availableAthletes.isEmpty {
                 LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                    if let isGroupMistakeBinding = isGroupMistake {
                        SelectionChip(
                            title: "Team",
                            isSelected: isGroupMistakeBinding.wrappedValue,
                            action: {
                                isGroupMistakeBinding.wrappedValue = true
                                athlete = nil
                                group = nil
                            }
                        )
                    }

                    ForEach(availableAthletes, id: \.objectID) { ath in
                        SelectionChip(
                            title: AthleteNameFormatter.shortName(for: ath),
                            isSelected: athlete?.objectID == ath.objectID,
                            action: {
                                athlete = ath
                                group = nil
                                if let isGroupMistakeBinding = isGroupMistake {
                                    isGroupMistakeBinding.wrappedValue = false
                                }
                            }
                        )
                    }
                 }
            } else {
                // If no athletes/groups provided (e.g. generic skill issue), show nothing or maybe "Team"?
                // If isGroupMistake is provided, show Team option at least?
                if let isGroupMistakeBinding = isGroupMistake {
                     SelectionChip(
                        title: "Team/Generic",
                        isSelected: isGroupMistakeBinding.wrappedValue,
                        action: {
                            isGroupMistakeBinding.wrappedValue = true
                        }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var pickersSection: some View {
        let applicable = type?.applicableSkillTypes ?? []

        if applicable.contains(.stunting) || group != nil {
             if !availableGroups.isEmpty {
                 VStack(alignment: .leading, spacing: 4) {
                    Text("Stunt Group (Optional)")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    StuntGroupPicker("Stunt Group", selection: $group, stuntGroups: availableGroups)
                        .tint(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(AppConfiguration.UI.smallPadding)
                        .background(AppConfiguration.Colors.background)
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }
             }
        }

        if !availableSkills.isEmpty {
             VStack(alignment: .leading, spacing: 4) {
                Text("Skill (Optional)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                SkillPicker("Skill", selection: $skill, skills: availableSkills)
                    .tint(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(AppConfiguration.UI.smallPadding)
                    .background(AppConfiguration.Colors.background)
                    .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
        }

        if applicable.contains(.tumbling) || applicable.contains(.jumping) || applicable.contains(.dancing) || applicable.contains(.other) || athlete != nil {
            if !availableAthletes.isEmpty {
                 VStack(alignment: .leading, spacing: 4) {
                    Text("Athlete (Optional)")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    AthletePicker("Athlete", selection: $athlete, athletes: availableAthletes)
                        .tint(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(AppConfiguration.UI.smallPadding)
                        .background(AppConfiguration.Colors.background)
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }
            }
        }
    }

    @ViewBuilder
    private var chipsSection: some View {
        // Determine what to show based on skill type or available data
        // Logic mirrored from RunThruDetailEntryView
        let isStuntSkill = type?.applicableSkillTypes.contains(.stunting) == true || !availableGroups.isEmpty

        VStack(alignment: .leading, spacing: 8) {
            Text("Who?")
                .font(.caption)
                .foregroundColor(.secondary)

            if isStuntSkill {
                // Stunt skill: Show stunt groups only
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    // "Whole Group" option for when all groups messed up together
                    if let isGroupMistakeBinding = isGroupMistake {
                        SelectableChip(
                            title: "All Groups",
                            isSelected: isGroupMistakeBinding.wrappedValue,
                            action: {
                                isGroupMistakeBinding.wrappedValue = true
                                athlete = nil
                                group = nil
                            }
                        )
                    }

                    ForEach(availableGroups, id: \.objectID) { stuntGroup in
                        SelectableChip(
                            title: stuntGroup.name ?? "Group",
                            isSelected: group?.objectID == stuntGroup.objectID,
                            action: {
                                group = stuntGroup
                                athlete = nil
                                isGroupMistake?.wrappedValue = false
                            }
                        )
                    }
                }
            } else {
                // Non-stunt skill: Show individual athletes only
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                    // "Team" option for group mistakes
                    if let isGroupMistakeBinding = isGroupMistake {
                        SelectableChip(
                            title: "Team",
                            isSelected: isGroupMistakeBinding.wrappedValue,
                            action: {
                                isGroupMistakeBinding.wrappedValue = true
                                athlete = nil
                                group = nil
                            }
                        )
                    }

                    ForEach(availableAthletes, id: \.objectID) { ath in
                        SelectableChip(
                            title: ath.name ?? "?",
                            isSelected: athlete?.objectID == ath.objectID,
                            action: {
                                athlete = ath
                                group = nil
                                isGroupMistake?.wrappedValue = false
                            }
                        )
                    }
                }
            }
        }
    }
}

// MARK: - SelectableChip

/// A chip-style button that can be selected or deselected
private struct SelectableChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? AppConfiguration.Colors.primary : Color.gray.opacity(0.15))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
