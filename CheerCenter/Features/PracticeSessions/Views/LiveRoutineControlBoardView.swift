import CoreData
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct LiveRoutineControlBoardView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = LiveRoutineTrackerViewModel()
    @State private var showDiscardAlert = false
    @State private var sortedSections: [Section] = []

    let routine: Routine
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onComplete: ([PartialMistakeReport]) -> Void  // Changed: now receives ALL mistakes including incomplete

<<<<<<< HEAD
    @State private var sortedSections: [Section] = []

=======
>>>>>>> b15880f3 (⚡ Bolt: Optimize section and skill rendering in LiveRoutineControlBoardView)
    var body: some View {
        // Full-screen skills grid
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16, pinnedViews: [.sectionHeaders]) {
                VStack(spacing: 4) {
                    Text("Tap a skill to record a mistake")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    if !viewModel.partialMistakes.isEmpty {
                        Text("\(viewModel.partialMistakes.count) mistakes recorded")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .fontWeight(.medium)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, AppConfiguration.UI.smallPadding)
                .accessibilityElement(children: .combine)

                ForEach(sortedSections) { section in
                    Section(header: LiveSectionHeader(title: section.name ?? "Unknown Section")) {
                        SectionSkillsView(
                            routine: routine,
                            section: section,
                            viewModel: viewModel,
                            attendanceStatuses: attendanceStatuses
                        )
                    }
                }
            }
            .padding()
        }
        .task {
            // Sort sections once to avoid re-sorting on every view update
            sortedSections = (routine.sections?.allObjects as? [Section] ?? [])
                .sorted { ($0.order) < ($1.order) }
        }
        .navigationTitle("Live Tracker")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", role: .cancel) {
                    if viewModel.partialMistakes.isEmpty {
                        dismiss()
                    } else {
                        showDiscardAlert = true
                    }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(viewModel.partialMistakes.isEmpty ? "Finish" : "Finish (\(viewModel.partialMistakes.count))") {
                    let allMistakes = viewModel.allMistakes()  // Changed: returns ALL mistakes
                    onComplete(allMistakes)
                    dismiss()
                }
                .fontWeight(.bold)
                .accessibilityLabel(viewModel.partialMistakes.isEmpty ? "Finish" : "Finish, \(viewModel.partialMistakes.count) mistakes recorded")
            }
        }
        .alert("Discard mistakes?", isPresented: $showDiscardAlert) {
            Button("Discard", role: .destructive) {
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You have recorded mistakes that will be lost.")
        }
    }
}

// MARK: - Section Skills View

struct SectionSkillsView: View {
    let routine: Routine
    let section: Section
    @ObservedObject var viewModel: LiveRoutineTrackerViewModel
    let attendanceStatuses: [Athlete: AttendanceStatus]
<<<<<<< HEAD

=======
>>>>>>> b15880f3 (⚡ Bolt: Optimize section and skill rendering in LiveRoutineControlBoardView)
    @State private var sortedSkills: [Skill] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Skills with inline detail forms
            ForEach(sortedSkills, id: \.objectID) { skill in
                VStack(spacing: 0) {
                    // Skill button
                    SkillButtonRow(
                        skill: skill,
                        mistakeCount: viewModel.mistakeCount(for: skill),
                        isExpanded: viewModel.isSkillExpanded(skill)
                    ) {
                        viewModel.skillTapped(skill)
                        #if os(iOS)
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        UIAccessibility.post(notification: .announcement, argument: "Mistake recorded")
                        #endif
                    }

                    // Inline detail form (expands when tapped)
                    if viewModel.isSkillExpanded(skill),
                        let latestMistake = viewModel.latestMistake(for: skill) {
                        InlineMistakeDetailForm(
                            mistake: latestMistake,
                            attendanceStatuses: attendanceStatuses,
                            allSkills: routine.skills?.allObjects as? [Skill],
                            allStuntGroups: routine.team?.stuntGroups?.allObjects as? [StuntGroup],
                            onSave: { type, athlete, group, skill in
                                viewModel.updateMistake(
                                    latestMistake, type: type, athlete: athlete, group: group, skill: skill)
                            },
                            onDelete: {
                                viewModel.deleteMistake(latestMistake)
                            },
                            onCollapse: {
                                viewModel.collapseSkill(skill)
                            }
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: viewModel.isSkillExpanded(skill))
            }
        }
        .task {
            sortedSkills = (section.skills?.allObjects as? [Skill] ?? [])
                .sorted { skill1, skill2 in
                    (skill1.name ?? "") < (skill2.name ?? "")
                }
        }
    }
}

// MARK: - Live Section Header

private struct LiveSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.title3)
            .fontWeight(.semibold)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
            .background(Color(.systemBackground).opacity(0.95))
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Skill Button Row

struct SkillButtonRow: View {
    let skill: Skill
    let mistakeCount: Int
    let isExpanded: Bool
    let onTap: () -> Void

    private var skillName: String {
        skill.name ?? "Unknown"
    }

    private var accessibilityLabelString: String {
        if mistakeCount == 1 {
            return "\(skillName), 1 mistake"
        } else if mistakeCount > 1 {
            return "\(skillName), \(mistakeCount) mistakes"
        } else {
            return "\(skillName), no mistakes"
        }
    }

    private var backgroundColor: Color {
        if isExpanded {
            return Color.green.opacity(0.2)
        } else if mistakeCount > 0 {
            return Color.orange.opacity(0.2)
        } else {
            return AppConfiguration.Colors.info.opacity(0.1)
        }
    }

    private var borderColor: Color {
        if isExpanded {
            return Color.green
        } else if mistakeCount > 0 {
            return Color.orange
        } else {
            return AppConfiguration.Colors.info.opacity(0.3)
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(skillName)
                    .font(.body)
                    .fontWeight(.medium)

                Spacer()

                if mistakeCount > 0 {
                    Text("❌\(mistakeCount)")
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal, AppConfiguration.UI.smallPadding)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(backgroundColor)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .stroke(borderColor, lineWidth: isExpanded ? 2 : 1)
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabelString)
            .accessibilityHint("Double tap to record mistake")
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isExpanded ? .isSelected : [])
    }
}

// MARK: - Inline Detail Form
