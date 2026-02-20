//
//  DeductionEditorView.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  Unified component for editing deductions in both Practice and Competition modes.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct DeductionEditorView: View {
    // MARK: - Bindings
    @Binding var type: PerformanceStatus
    @Binding var athlete: Athlete?
    @Binding var group: StuntGroup?
    @Binding var skill: Skill?
    @Binding var amount: Double
    @Binding var notes: String

    // MARK: - Configuration
    let availableTypes: [PerformanceStatus]
    let availableAthletes: [Athlete]
    let availableGroups: [StuntGroup]
    let availableSkills: [Skill]

    var showAmount: Bool = true
    var showNotes: Bool = true
    var showHeader: Bool = true
    var title: String = "Deduction Details"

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
                // Type Selector
                VStack(alignment: .leading, spacing: 4) {
                    Text("Type:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    MistakeTypeSelector(
                        selection: Binding<PerformanceStatus?>(
                            get: { type },
                            set: { if let val = $0 { type = val } }
                        ),
                        availableTypes: availableTypes
                    ) { newType in
                         // Auto-update amount if showing amount
                        if showAmount {
                            amount = newType.recommendedDeduction
                        }
                    }
                }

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
                    }
                }

                // Pickers
                pickersSection

                // Notes
                if showNotes {
                    TextField("Notes / Impact (Optional)", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                        .textFieldStyle(.roundedBorder)
                }
            }
        }
        // If header is hidden, we might want to let the parent handle the container style?
        // But for consistency let's keep it.
        // Actually, if showHeader is false, usually we are embedding it in another container.
        // But InlineMistakeDetailForm might want the container style.
        // CompetitionDeductionForm has the container style on the whole thing.
        // So if showHeader is false (CompetitionForm), we probably shouldn't apply padding/background here either?
        // Or we apply it to match the design?
        // CompetitionForm applies padding/background to its wrapping VStack.
        // If we apply it here too, we get double padding.
        .padding(showHeader ? AppConfiguration.UI.cardPadding : 0)
        .background(showHeader ? Color(.systemGray6) : Color.clear)
        .cornerRadius(showHeader ? AppConfiguration.UI.mediumCornerRadius : 0)
        .overlay(
            showHeader ?
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(type.color.opacity(0.5), lineWidth: 1)
            : nil
        )
    }

    private var headerView: some View {
        HStack {
            if title.isEmpty {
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

    @ViewBuilder
    private var pickersSection: some View {
        let applicable = type.applicableSkillTypes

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
                        .background(Color(.systemBackground))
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
                    .background(Color(.systemBackground))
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
                        .background(Color(.systemBackground))
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }
            }
        }
    }
}

extension Binding where Value == PerformanceStatus? {
    func withDefault(_ defaultValue: PerformanceStatus) -> Binding<PerformanceStatus> {
        Binding<PerformanceStatus>(
            get: { self.wrappedValue ?? defaultValue },
            set: { self.wrappedValue = $0 }
        )
    }
}
