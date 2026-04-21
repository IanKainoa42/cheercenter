import CoreData
import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

// MARK: - Stunt Skill Card

struct StuntSkillCard: View {
    let skill: Skill
    let assignedGroups: [StuntGroup]
    let onManageAssignments: (Skill) -> Void

    private var categoryColor: Color {
        if let categoryName = skill.category?.name {
            return SkillCategoryConstants.color(for: categoryName)
        }
        if let sectionName = skill.sectionName {
            return SkillCategoryConstants.color(for: sectionName)
        }
        return AppConfiguration.Colors.primary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StuntSkillHeader(skill: skill, hasAssignments: !assignedGroups.isEmpty)

            StuntSkillAssignedGroups(assignedGroups: assignedGroups, iconColor: categoryColor)

            StuntSkillCardActions(hasAssignments: !assignedGroups.isEmpty, tintColor: categoryColor) {
                onManageAssignments(skill)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.radius, x: AppConfiguration.UI.Shadow.x, y: AppConfiguration.UI.Shadow.y)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .strokeBorder(categoryColor.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Stunt Skill Card Components

/// Header component showing skill name, difficulty, and assignment status
struct StuntSkillHeader: View {
    let skill: Skill
    let hasAssignments: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(.primary)

                if let difficulty = skill.difficulty, !difficulty.isEmpty {
                    DifficultyBadge(difficulty: difficulty)
                }
            }

            Spacer()

            if hasAssignments {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title3)
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
        }
    }
}

/// Component showing assigned stunt groups for the skill
struct StuntSkillAssignedGroups: View {
    let assignedGroups: [StuntGroup]
    let iconColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assigned Groups")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)

            if assignedGroups.isEmpty {
                Text("No groups assigned")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(assignedGroups, id: \.objectID) { group in
                        HStack {
                            Image(systemName: "person.3.fill")
                                .foregroundColor(iconColor)
                                .font(.caption)

                            Text(group.name ?? "Unnamed Group")
                                .font(.caption)
                                .foregroundColor(.primary)

                            Spacer()
                        }
                    }
                }
            }
        }
    }
}

/// Action button for managing skill assignments
struct StuntSkillCardActions: View {
    let hasAssignments: Bool
    let tintColor: Color
    let onManageAssignments: () -> Void

    var body: some View {
        Button(action: onManageAssignments) {
            HStack(spacing: 4) {
                Image(systemName: hasAssignments ? "pencil" : "plus.circle")
                Text(hasAssignments ? "Manage Assigned Groups" : "Assign Groups")
            }
            .font(.subheadline)
            .foregroundColor(tintColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(tintColor.opacity(0.1))
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
        }
    }
}

// MARK: - Preview

#if DEBUG
    #Preview {
        func makePreview() -> some View {
            let controller = PersistenceController(inMemory: true)
            let context = controller.container.viewContext

            let team = Team(context: context)
            team.name = "Preview Team"
            team.level = 1
            team.createdDate = Date()

            let routine = Routine(context: context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team

            let group1 = StuntGroup(context: context)
            group1.id = UUID()
            group1.name = "Main Group"
            group1.team = team
            group1.createdDate = Date()

            let group2 = StuntGroup(context: context)
            group2.id = UUID()
            group2.name = "Side Group"
            group2.team = team
            group2.createdDate = Date()

            let skill = Skill(context: context)
            skill.id = UUID()
            skill.name = "Switch Up"
            skill.difficulty = "Level 2"
            skill.sectionName = "Stunts"
            skill.sectionOrder = 1
            skill.routine = routine
            skill.addToStuntGroups(group1)
            skill.addToStuntGroups(group2)

            try? context.save()

            let assignedGroups = (skill.stuntGroups as? Set<StuntGroup> ?? []).sorted {
                ($0.name ?? "") < ($1.name ?? "")
            }

            return StuntSkillCard(
                skill: skill,
                assignedGroups: assignedGroups
            ) { skill in
                AppLogger.ui("Manage assignments for \(skill.name ?? "Unknown")", level: .debug)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .environment(\.managedObjectContext, context)
        }

        return makePreview()
    }
#endif
