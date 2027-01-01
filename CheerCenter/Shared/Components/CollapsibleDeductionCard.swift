//
//  CollapsibleDeductionCard.swift
//  CheerCenter
//
//  Created for architectural standardization.
//  A reusable component for displaying and editing deduction details within a collapsible card.
//

import CheerRulesKit
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// A standardized collapsible card for editing deductions.
/// Used in both Practice (RunThruDetailEntryView) and Competition (CompetitionDeductionForm) modes.
struct CollapsibleDeductionCard: View {
    // MARK: - Bindings

    /// The type of mistake (e.g., Bobble, Fall)
    @Binding var type: PerformanceStatus?

    /// The athlete involved (optional)
    @Binding var athlete: Athlete?

    /// The stunt group involved (optional)
    @Binding var group: StuntGroup?

    /// The specific skill involved (optional)
    @Binding var skill: Skill?

    /// The deduction amount (points)
    @Binding var amount: Double

    /// Additional notes
    @Binding var notes: String

    /// Whether this is a general group/team mistake (optional)
    var isGroupMistake: Binding<Bool>? = nil

    /// Controls the expanded/collapsed state of the card
    @Binding var isExpanded: Bool

    // MARK: - Configuration

    /// Title or index to display in the header (e.g., "Deduction 1")
    var title: String = "Deduction Details"

    /// Available mistake types for selection
    let availableTypes: [PerformanceStatus]

    /// Available athletes for selection
    let availableAthletes: [Athlete]

    /// Available stunt groups for selection
    let availableGroups: [StuntGroup]

    /// Available skills for selection (often filtered by the parent context)
    let availableSkills: [Skill]

    /// Input style (pickers or chips)
    var inputStyle: InputStyle = .pickers

    /// Whether to show the amount field
    var showAmount: Bool = true

    /// Whether to show the notes field
    var showNotes: Bool = true

    /// Whether the deduction is considered "complete" (used for visual indicators)
    var isComplete: Bool = false

    /// Optional warning message to display when collapsed (e.g., "Add Details")
    var warningMessage: String? = nil

    /// Whether the delete button is available
    var canDelete: Bool = true

    // MARK: - Actions

    /// Action to perform when delete is tapped
    var onDelete: () -> Void

    /// Action to perform when "Copy Previous" is tapped (optional)
    var onCopyPrevious: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card Header
            headerView

            // Expanded Content
            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    // "Copy Previous" Button (if available)
                    if let onCopyPrevious = onCopyPrevious {
                        Button(action: {
                            withAnimation {
                                onCopyPrevious()
                            }
                        }) {
                            Label("Copy from Previous Deduction", systemImage: "arrow.up.doc")
                                .font(.subheadline)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(AppConfiguration.Colors.primary)
                        .padding(.top, 8)
                    }

                    // The actual editor
                    DeductionEditorView(
                        type: $type,
                        athlete: $athlete,
                        group: $group,
                        skill: $skill,
                        amount: $amount,
                        notes: $notes,
                        isGroupMistake: isGroupMistake,
                        availableTypes: availableTypes,
                        availableAthletes: availableAthletes,
                        availableGroups: availableGroups,
                        availableSkills: availableSkills,
                        showAmount: showAmount,
                        showNotes: showNotes,
                        showHeader: false, // We provide our own header
                        inputStyle: inputStyle,
                        onDelete: onDelete
                    )
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(Color(.systemGray6)) // Standard card background
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(
                    isComplete ? Color.green.opacity(0.5) :
                    (type?.color.opacity(0.5) ?? Color.gray.opacity(0.3)),
                    lineWidth: 1
                )
        )
        .animation(.easeInOut(duration: 0.2), value: isExpanded)
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack(spacing: 12) {
            // Expand/Collapse Toggle & Title
            Button(action: {
                withAnimation { isExpanded.toggle() }
            }) {
                HStack(spacing: 8) {
                    BrandSystemImage(name: "chevron.right", size: 12, weight: .semibold)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(title)
                                .font(.headline)
                                .foregroundColor(.primary)

                            if isComplete && !isExpanded {
                                BrandIconView(icon: .checkmark, size: 16, tint: AppConfiguration.Colors.success)
                                    .foregroundColor(.green)
                                    .font(.caption)
                                .accessibilityHidden(true)
                            }
                        }

                        // Show summary if collapsed and has data
                        if !isExpanded {
                            if let warning = warningMessage {
                                Text(warning)
                                    .font(.caption)
                                    .foregroundColor(.orange)
                                    .fontWeight(.medium)
                            } else if type != nil || athlete != nil || group != nil || (isGroupMistake?.wrappedValue == true) {
                                summaryView
                            }
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint("Toggles deduction details")

            Spacer()

            // Header-level actions (Delete, Amount display)
            HStack(spacing: 12) {
                // Show amount in header if collapsed or if we want it always visible
                if !isExpanded, type != nil {
                    Text(String(format: "-%.2f", amount))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppConfiguration.Colors.error)
                }

                if canDelete {
                    Button(action: {
                        #if os(iOS)
                        let generator = UINotificationFeedbackGenerator()
                        generator.notificationOccurred(.warning)
                        #endif
                        onDelete()
                    }) {
                        BrandSystemImage(name: "trash", size: 16)
                            .font(.system(size: 14))
                            .foregroundColor(AppConfiguration.Colors.error)
                            .padding(AppConfiguration.UI.smallPadding)
                            .background(AppConfiguration.Colors.error.opacity(0.1))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete deduction")
                }
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .contentShape(Rectangle()) // Make the whole header area tappable (if we wanted tapping anywhere to toggle, but buttons interfere)
    }

    // MARK: - Summary View

    private var summaryView: some View {
        HStack(spacing: 4) {
            if let athlete = athlete {
                Text(AthleteNameFormatter.shortName(for: athlete))
                    .font(.caption)
                    .fontWeight(.medium)
            } else if let group = group {
                Text(group.name ?? "Group")
                    .font(.caption)
                    .fontWeight(.medium)
            } else if isGroupMistake?.wrappedValue == true {
                Text("Group/Team")
                    .font(.caption)
                    .fontWeight(.medium)
            }

            if let type = type {
                if athlete != nil || group != nil || isGroupMistake?.wrappedValue == true {
                    Text("•")
                        .foregroundColor(.secondary)
                        .font(.caption2)
                        .accessibilityHidden(true)
                }

                Text(type.rawValue)
                    .font(.caption)
                    .foregroundColor(type.color)
            }

            if let skillName = skill?.name {
                Text("•")
                    .foregroundColor(.secondary)
                    .font(.caption2)
                        .accessibilityHidden(true)
                Text(skillName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
    }
}
