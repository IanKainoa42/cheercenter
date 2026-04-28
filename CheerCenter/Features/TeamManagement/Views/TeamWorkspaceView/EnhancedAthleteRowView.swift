import CoreData
import Foundation
import SwiftUI

struct EnhancedAthleteRowView: View {
    let index: Int?
    let athlete: Athlete
    let skillStats: AthleteSkillStats
    let groupedSkills: [EnhancedAthleteSkillSection]
    var onEdit: ((Athlete) -> Void)?
    var isMultiSelectMode: Bool = false
    var isSelected: Bool = false
    var onToggleSelection: (() -> Void)?

    @State private var isExpanded = false
    @EnvironmentObject var workspaceViewModel: TeamWorkspaceViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                // Selection indicator
                if isMultiSelectMode {
                    Button(action: {
                        onToggleSelection?()
                    }) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundColor(isSelected ? AppConfiguration.Colors.primary : .gray)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isSelected ? "Deselect \(AthleteNameFormatter.shortName(for: athlete))" : "Select \(AthleteNameFormatter.shortName(for: athlete))")
                }

                AthleteRowHeader(
                    index: index,
                    athlete: athlete,
                    skillStats: skillStats,
                    isExpanded: $isExpanded,
                    onEdit: {
                        if let onEdit { onEdit(athlete) }
                    },
                    onAddSkill: {
                        workspaceViewModel.activeSheet = .assignSkills(athlete)
                    },
                    onViewAnalytics: {
                        workspaceViewModel.activeSheet = .athleteAnalytics(athlete)
                    }
                )
            }

            // Expanded skill details
            if isExpanded && skillStats.hasSkills {
                SkillDetailsSection(
                    groupedSkills: groupedSkills
                )
            }
        }
        .contentShape(Rectangle())
        .background(isSelected && isMultiSelectMode ? AppConfiguration.Colors.primary.opacity(0.1) : Color.clear)
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection?()
            } else if skillStats.hasSkills {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isExpanded.toggle()
                }
            }
        }
        .accessibilityHint(isMultiSelectMode ? "Toggles athlete selection" : (skillStats.hasSkills ? "Expands or collapses skill details" : ""))
        .accessibilityAddTraits(isSelected && isMultiSelectMode ? [.isButton, .isSelected] : [.isButton])
        .contextMenu {
            Button(action: {
                if let onEdit { onEdit(athlete) }
            }) {
                Label("Edit Athlete", systemImage: "pencil")
            }

            Button(action: {
                workspaceViewModel.activeSheet = .assignSkills(athlete)
            }) {
                Label(
                    skillStats.hasSkills ? "Manage Assigned Skills" : "Assign Skills",
                    systemImage: skillStats.hasSkills ? "pencil" : "plus.circle"
                )
            }

            Divider()

            Button(action: {
                workspaceViewModel.activeSheet = .athleteAnalytics(athlete)
            }) {
                Label("View Analytics", systemImage: "chart.bar")
            }
        }
    }
}

// MARK: - Supporting Components

/// Header component for athlete row showing name, stats, and action buttons
struct AthleteRowHeader: View {
    var index: Int?
    let athlete: Athlete
    let skillStats: AthleteSkillStats
    @Binding var isExpanded: Bool
    let onEdit: () -> Void
    let onAddSkill: () -> Void
    let onViewAnalytics: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Index Number
            if let index = index {
                Text("\(index)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                    .frame(minWidth: 20, alignment: .center)
                    .padding(AppConfiguration.UI.smallPadding)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(Circle())
            }

            // Athlete name
            VStack(alignment: .leading, spacing: 4) {
                Text(AthleteNameFormatter.shortName(for: athlete))
                    .font(.headline)
                    .foregroundColor(.primary)

                if skillStats.hasSkills {
                    Text(
                        "\(skillStats.totalSkills) skill\(skillStats.totalSkills == 1 ? "" : "s") in \(skillStats.sectionCount) section\(skillStats.sectionCount == 1 ? "" : "s")"
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)
                } else {
                    Text("No skills assigned")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Action buttons
            HStack(spacing: 8) {
                AthleteRowActionButton(
                    title: "Analytics",
                    systemImage: "chart.bar",
                    tint: AppConfiguration.Colors.primary,
                    action: onViewAnalytics
                )

                AthleteRowActionButton(
                    title: skillStats.hasSkills ? "Manage" : "Assign",
                    systemImage: skillStats.hasSkills ? "pencil.circle.fill" : "plus.circle.fill",
                    tint: AppConfiguration.Colors.primary,
                    iconFont: .title3,
                    action: onAddSkill
                )

                AthleteRowActionButton(
                    title: "Edit",
                    systemImage: "pencil",
                    tint: AppConfiguration.Colors.primary,
                    action: onEdit
                )

                if skillStats.hasSkills {
                    AthleteRowActionButton(
                        title: "Details",
                        systemImage: isExpanded ? "chevron.up" : "chevron.down",
                        tint: AppConfiguration.Colors.primary,
                        iconFont: .caption
                    ) {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isExpanded.toggle()
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// Section showing detailed skill information grouped by section
struct SkillDetailsSection: View {
    let groupedSkills: [EnhancedAthleteSkillSection]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(groupedSkills) { section in
                VStack(alignment: .leading, spacing: 6) {
                    Text(section.sectionName)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppConfiguration.Colors.primary.opacity(0.1))
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)

                    ForEach(section.skills, id: \.id) { skillAssignment in
                        HStack {
                            Text(skillAssignment.skillName)
                                .font(.subheadline)

                            Spacer()

                            if !skillAssignment.difficulty.isEmpty {
                                Text(skillAssignment.difficulty)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(.top, 8)
        .padding(.leading, 8)
    }
}

private struct AthleteRowActionButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let iconFont: Font
    let action: () -> Void

    init(
        title: String,
        systemImage: String,
        tint: Color,
        iconFont: Font = .body,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.iconFont = iconFont
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                    .foregroundColor(tint)
                    .font(iconFont)

                Text(title)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(minWidth: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

// MARK: - Preview

#if DEBUG
    #Preview {
        EnhancedAthleteRowViewPreview()
    }
#endif

@MainActor
private struct EnhancedAthleteRowViewPreview: View {
    private let previewData = createPreviewData()

    var body: some View {
        EnhancedAthleteRowView(
            index: 1,
            athlete: previewData.athlete,
            skillStats: previewData.skillStats,
            groupedSkills: previewData.groupedSkills
        )
        .environment(\.managedObjectContext, previewData.context)
        .environmentObject(previewData.athleteViewModel)
    }

    @MainActor
    private static func createPreviewData() -> (
        athlete: Athlete, context: NSManagedObjectContext, athleteViewModel: AthleteViewModel,
        skillStats: AthleteSkillStats, groupedSkills: [EnhancedAthleteSkillSection]
    ) {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext

        let team = Team(context: context)
        team.id = UUID()
        team.name = "Preview Team"
        team.level = 1
        team.createdDate = Date()

        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.team = team

        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = "John Doe"
        athlete.team = team

        let skill1 = Skill(context: context)
        skill1.id = UUID()
        skill1.name = "Back Handspring"
        skill1.sectionName = "Tumbling"
        skill1.sectionOrder = 1
        skill1.routine = routine

        let skill2 = Skill(context: context)
        skill2.id = UUID()
        skill2.name = "Toe Touch"
        skill2.sectionName = "Jumps"
        skill2.sectionOrder = 1
        skill2.routine = routine

        athlete.addToSkills(skill1)
        athlete.addToSkills(skill2)

        _ = try? context.save()

        let coreDataService = BaseCoreDataService(context: context)
        let athleteViewModel = AthleteViewModel(coreDataService: coreDataService)
        let skillStats = athleteViewModel.skillAssignmentService.getSkillAssignmentStats(
            for: athlete)
        let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(
            for: athlete)
        let grouped = Dictionary(grouping: skillAssignments) { $0.sectionName }
        let groupedSkills = grouped.map { sectionName, skills in
            EnhancedAthleteSkillSection(
                sectionName: sectionName,
                skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }

        return (
            athlete: athlete, context: context, athleteViewModel: athleteViewModel,
            skillStats: skillStats, groupedSkills: groupedSkills
        )
    }
}
