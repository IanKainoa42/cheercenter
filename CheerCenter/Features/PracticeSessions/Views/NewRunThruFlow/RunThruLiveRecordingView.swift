//
//  RunThruLiveRecordingView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import SwiftUI
import UIKit

/// Phase 2: Live recording screen for flagging skills during a run-thru
/// Supports both portrait (vertical timeline) and landscape (horizontal timeline) orientations
struct RunThruLiveRecordingView: View {
    @ObservedObject var viewModel: NewRunThruViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dismiss) private var dismiss
    @State private var isLandscape: Bool = false
    @State private var showingDiscardAlert = false

    var body: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height

            VStack(spacing: 0) {
                // Header with stats
                recordingHeader

                // Timeline content
                if landscape {
                    horizontalTimeline
                } else {
                    verticalTimeline
                }

                // Bottom controls
                bottomControls
            }
            .onAppear {
                isLandscape = landscape
            }
            .onChange(of: geometry.size) { _, newSize in
                isLandscape = newSize.width > newSize.height
            }
        }
        .navigationTitle("Recording")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    viewModel.goBack()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .accessibilityHidden(true)
                        Text("Setup")
                    }
                }
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    showingDiscardAlert = true
                }
            }
        }
        .alert("Discard Recording?", isPresented: $showingDiscardAlert) {
            Button("Discard", role: .destructive) {
                dismiss()
            }
            Button("Keep Recording", role: .cancel) {}
        } message: {
            Text("Current progress will be lost.")
        }
    }

    // MARK: - Recording Header

    private var recordingHeader: some View {
        HStack(spacing: 20) {
            // Flag count
            VStack(spacing: 2) {
                Text("\(viewModel.skillFlags.count)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(viewModel.skillFlags.isEmpty ? .green : .orange)
                Text("Issues")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()
                .frame(height: 40)

            // Skills remaining
            VStack(spacing: 2) {
                let attempted = viewModel.attemptedSkills.count
                Text("\(attempted - viewModel.skillFlags.count)/\(attempted)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                Text("Clean")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Recording indicator
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.red)
                    .frame(width: 10, height: 10)
                    .modifier(PulsingAnimation())
                Text("LIVE")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
            }
            .padding(.horizontal, AppConfiguration.UI.mediumPadding)
            .padding(.vertical, AppConfiguration.UI.smallPadding)
            .background(Color.red.opacity(0.1))
            .cornerRadius(AppConfiguration.UI.largeCornerRadius)
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(Color(.systemBackground))
    }

    // MARK: - Vertical Timeline (Portrait)

    private var verticalTimeline: some View {
        let groupedSkills = viewModel.groupedAttemptedSkills

        return ScrollView {
            LazyVStack(spacing: 8, pinnedViews: [.sectionHeaders]) {
                ForEach(viewModel.availableSections, id: \.self) { section in
                    skillSection(for: section, groupedSkills: groupedSkills)
                }
            }
            .padding()
        }
    }

    @ViewBuilder
    private func skillSection(for section: String, groupedSkills: [String: [Skill]]) -> some View {
        if let sectionSkills = groupedSkills[section], !sectionSkills.isEmpty {
            SwiftUI.Section(header: sectionHeader(title: section)) {
                ForEach(sectionSkills, id: \.objectID) { skill in
                    SkillFlagButton(
                        skill: skill,
                        flagCount: viewModel.flagCount(for: skill),
                        // ⚡ Bolt: groupedSkills (from attemptedSkills) already filters excluded skills.
                        // Passing false avoids O(N^2) complexity from calling viewModel.isExcluded(skill) inside the loop.
                        isExcluded: false,
                        orientation: .vertical,
                        onTap: { viewModel.flagSkill(skill) },
                        onLongPress: { viewModel.unflagSkill(skill) }
                    )
                    .equatable()
                }
            }
        }
    }

    private func sectionHeader(title: String) -> some View {
        HStack {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(AppConfiguration.Colors.secondaryBackground)
    }

    // MARK: - Horizontal Timeline (Landscape)

    private var horizontalTimeline: some View {
        let groupedSkills = viewModel.groupedAttemptedSkills

        return ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 20) {
                ForEach(viewModel.availableSections, id: \.self) { section in
                    if let skills = groupedSkills[section], !skills.isEmpty {
                        sectionGroup(title: section, skills: skills)
                    }
                }
            }
            .padding()
        }
    }

    private func sectionGroup(title: String, skills: [Skill]) -> some View {
        HStack(spacing: 12) {
            // Section Header
            Text(title)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.secondary)
                .fixedSize()
                .rotationEffect(.degrees(-90))
                .frame(width: 20)

            // Skills
            ForEach(skills, id: \.objectID) { skill in
                SkillFlagButton(
                    skill: skill,
                    flagCount: viewModel.flagCount(for: skill),
                    isExcluded: false, // Already filtered in VM
                    orientation: .horizontal,
                    onTap: { viewModel.flagSkill(skill) },
                    onLongPress: { viewModel.unflagSkill(skill) }
                )
                .equatable()
            }
        }
        .padding(.horizontal, AppConfiguration.UI.smallPadding)
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .background(Color(.systemGray6).opacity(0.5))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        VStack(spacing: 12) {
            // Instructions
            Text("Tap a skill to flag an issue. Tap again to add more. Long press to remove.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            // Done button
            Button(action: {
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
                viewModel.finishRecording()
            }) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .accessibilityHidden(true)
                    Text("Finish Recording")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green)
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            }
            .accessibilityHint("Saves flags and proceeds to details")
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

// MARK: - Skill Flag Button

private struct SkillFlagButton: View, Equatable {
    let skill: Skill
    let flagCount: Int
    let isExcluded: Bool
    let orientation: Orientation
    let onTap: () -> Void
    let onLongPress: () -> Void

    enum Orientation {
        case vertical
        case horizontal
    }

    static func == (lhs: SkillFlagButton, rhs: SkillFlagButton) -> Bool {
        return lhs.skill.objectID == rhs.skill.objectID &&
            lhs.flagCount == rhs.flagCount &&
            lhs.isExcluded == rhs.isExcluded &&
            lhs.orientation == rhs.orientation
    }

    @State private var isPressed: Bool = false

    private var isFlagged: Bool {
        flagCount > 0
    }

    var body: some View {
        Button(action: onTap) {
            content
        }
        .buttonStyle(.plain)
        .disabled(isExcluded)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5)
                .onEnded { _ in
                    if isFlagged {
                        onLongPress()
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                }
        )
        .sensoryFeedback(.impact, trigger: flagCount)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelString)
        .accessibilityValue(isFlagged ? "\(flagCount) issues" : "Clean")
        .accessibilityHint("Flags issue")
        .accessibilityAction(named: "Remove Flag") {
            if isFlagged {
                onLongPress()
            }
        }
    }

    private var accessibilityLabelString: String {
        let name = skill.name ?? "Unknown skill"
        let section = skill.sectionName ?? "Unknown section"
        return "\(name), \(section)"
    }

    @ViewBuilder
    private var content: some View {
        switch orientation {
        case .vertical:
            verticalContent
        case .horizontal:
            horizontalContent
        }
    }

    private var verticalContent: some View {
        HStack {
            // Section indicator
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(sectionColor)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(skill.name ?? "Unknown")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(textColor)
                    .lineLimit(1)

                Text(skill.sectionName ?? "")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Flag indicator
            if isFlagged {
                ZStack {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 28, height: 28)

                    Text("\(flagCount)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
            }
        }
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .padding(.vertical, AppConfiguration.UI.mediumPadding)
        .background(backgroundColor)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(borderColor, lineWidth: isFlagged ? 2 : 0)
        )
    }

    private var horizontalContent: some View {
        VStack(spacing: 4) {
            // Flag badge
            if isFlagged {
                ZStack {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 24, height: 24)

                    Text("\(flagCount)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
            } else {
                Circle()
                    .fill(Color.clear)
                    .frame(width: 24, height: 24)
            }

            // Skill name
            Text(skill.name ?? "?")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(textColor)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 70)
        }
        .padding(.vertical, AppConfiguration.UI.mediumPadding)
        .padding(.horizontal, AppConfiguration.UI.smallPadding)
        .frame(width: 90, height: 100)
        .background(backgroundColor)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(borderColor, lineWidth: isFlagged ? 2 : 0)
        )
    }

    private var backgroundColor: Color {
        if isExcluded {
            return Color(.systemGray5)
        } else if isFlagged {
            return Color.red.opacity(0.15)
        } else {
            return Color(.systemGray6)
        }
    }

    private var textColor: Color {
        if isExcluded {
            return .secondary
        } else if isFlagged {
            return .red
        } else {
            return .primary
        }
    }

    private var borderColor: Color {
        isFlagged ? Color.red : Color.clear
    }

    private var sectionColor: Color {
        let sectionName = skill.sectionName ?? ""
        if sectionName.localizedCaseInsensitiveContains("stunt") || sectionName.localizedCaseInsensitiveContains("pyramid") {
            return AppConfiguration.Colors.primary
        } else if sectionName.localizedCaseInsensitiveContains("tumbling") {
            return .purple
        } else if sectionName.localizedCaseInsensitiveContains("toss") {
            return .orange
        } else if sectionName.localizedCaseInsensitiveContains("jump") {
            return .green
        } else if sectionName.localizedCaseInsensitiveContains("dance") {
            return .pink
        } else {
            return .gray
        }
    }
}

// MARK: - Pulsing Animation Modifier

private struct PulsingAnimation: ViewModifier {
    @State private var isPulsing = false

    func body(content: Content) -> some View {
        content
            .opacity(isPulsing ? 0.3 : 1.0)
            .animation(
                Animation.easeInOut(duration: 0.8)
                    .repeatForever(autoreverses: true),
                value: isPulsing
            )
            .onAppear {
                isPulsing = true
            }
    }
}
