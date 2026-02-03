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
    @State private var showingAddSkill = false
    @State private var showingAnalytics = false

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
                    }
                    .buttonStyle(.plain)
                }

                AthleteRowHeader(
                    index: index,
                    athlete: athlete,
                    skillStats: skillStats,
                    isExpanded: $isExpanded,
                    onEdit: {
                        if let onEdit { onEdit(athlete) }
                    },
                    onAddSkill: { showingAddSkill = true },
                    onViewAnalytics: { showingAnalytics = true }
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
        .contextMenu {
            Button(action: {
                if let onEdit { onEdit(athlete) }
            }) {
                Label("Edit Athlete", systemImage: "pencil")
            }

            Button(action: {
                showingAddSkill = true
            }) {
                Label("Assign Skills", systemImage: "plus.circle")
            }

            Divider()

            Button(action: {
                showingAnalytics = true
            }) {
                Label("View Analytics", systemImage: "chart.bar")
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            // The parent view is now responsible for providing the correct sheet content.
            // This makes EnhancedAthleteRowView more reusable.
            AthleteSkillSelectionView(athlete: athlete)  // ViewModel is injected by parent
        }
        .sheet(isPresented: $showingAnalytics) {
            if let context = athlete.managedObjectContext {
                NavigationStack {
                    AthleteAnalyticsView(athlete: athlete, context: context)
                }
            } else {
                EmptyView()
                    .onAppear {
                        AppLogger.error(
                            "Failed to retrieve managed object context for athlete analytics.",
                            category: .ui)
                    }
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
                    .padding(6)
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
                Button(action: onViewAnalytics) {
                    Image(systemName: "chart.bar")
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .font(.body)
                }

                Button(action: onAddSkill) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .font(.title3)
                }

                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .font(.body)
                }

                if skillStats.hasSkills {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isExpanded.toggle()
                        }
                    }) {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .foregroundColor(AppConfiguration.Colors.primary)
                            .font(.caption)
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
