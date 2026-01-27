import CoreData
import Foundation
import SwiftUI

struct AddSkillView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16
    let filterToStuntSkillsOnly: Bool

    @EnvironmentObject var skillViewModel: SkillViewModel
    @StateObject private var pickerViewModel: OfficialSkillPickerViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var showingSuccessBanner = false
    @State private var lastAddedSkillName = ""

    init(
        routine: Routine, sectionName: String, sectionNumber: Int16,
        filterToStuntSkillsOnly: Bool = false
    ) {
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
        self.filterToStuntSkillsOnly = filterToStuntSkillsOnly
        self._pickerViewModel = StateObject(
            wrappedValue: OfficialSkillPickerViewModel(teamLevel: Int(routine.team?.level ?? 1))
        )
    }

    // Filter skills based on filter options and stunt filter
    private var filteredSkills: [OfficialSkill] {
        var skills = pickerViewModel.filteredSkills

        // Apply stunt filter if needed
        if filterToStuntSkillsOnly {
            skills = skills.filter { skill in
                let name = skill.name.lowercased()
                return name.contains("stunt") || name.contains("toss") || name.contains("lib")
                    || name.contains("extension") || skill.category.lowercased().contains("stunt")
            }
        }

        return skills
    }

    // Group skills by category, preserving prioritization from filteredSkills
    private var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        // Dictionary(grouping:) preserves the order of elements as they appear in filteredSkills
        // So the prioritization (skills not in routine first) is maintained within each group
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return grouped.map { (category: $0.key, skills: $0.value) }
            .sorted { $0.category < $1.category }
    }

    // Get skill names already in routine for prioritization
    private var routineSkillNames: Set<String> {
        guard let skills = routine.skills?.allObjects as? [Skill] else { return [] }
        return Set(skills.compactMap { $0.name })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter UI at the top
                SkillFilterView(filterOptions: $pickerViewModel.filterOptions)
                    .background(Color(.systemBackground))
                    .padding(.horizontal)

                Divider()

                ZStack {
                    skillsList

                    // Success banner overlay
                    if showingSuccessBanner {
                        VStack {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("Added: \(lastAddedSkillName)")
                                    .fontWeight(.medium)
                            }
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(AppConfiguration.UI.cardCornerRadius)
                            .shadow(radius: 8)
                            .padding()
                            Spacer()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }
            .navigationTitle("Add Skill to \(sectionName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if pickerViewModel.isLoading {
                        ProgressView()
                    }
                }
            }
            .task {
                await pickerViewModel.loadSkills()
                // Update routine skills for prioritization
                pickerViewModel.updateRoutineSkills(routineSkillNames)
            }
        }
    }

    @ViewBuilder
    private var skillsList: some View {
        if pickerViewModel.isLoading {
            VStack(spacing: AppConfiguration.UI.mediumPadding) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Loading Level \(pickerViewModel.teamLevel) Skills...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredSkills.isEmpty {
            if #available(iOS 17.0, *) {
                ContentUnavailableView {
                    Label("No Skills Found", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text("Try adjusting your filters to see more skills")
                }
            } else {
                // Fallback for iOS < 17
                VStack(spacing: 8) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("No Skills Found")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text("Try adjusting your filters to see more skills")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .multilineTextAlignment(.center)
                .padding()
            }
        } else {
            List {
                ForEach(groupedSkills, id: \.category) { group in
                    SwiftUI.Section {
                        ForEach(group.skills, id: \.id) { skill in
                            SkillRowButton(
                                skill: skill)                                {
                                    addSkillToRoutine(skill)
                                }
                        }
                    } header: {
                        Text(group.category)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func addSkillToRoutine(_ skill: OfficialSkill) {
        let skillService = SkillManagementService(context: viewContext)

        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            _ = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: sectionName,
                sectionNumber: sectionNumber,
                isSequence: true,
                sequenceSkills: sequenceSkills,
                categoryName: skill.category
            )
        } else {
            _ = skillService.addSkill(
                to: routine,
                name: skill.name,
                difficulty: skill.difficulty,
                sectionName: sectionName,
                sectionNumber: sectionNumber,
                categoryName: skill.category
            )
        }

        // Notify observers that skill assignments have changed (triggers scoring update)
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)

        // Show success feedback
        showSuccessFeedback(for: skill.name)
    }

    private func showSuccessFeedback(for skillName: String) {
        lastAddedSkillName = skillName
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showingSuccessBanner = true
        }

        // Auto-hide after 1.5 seconds
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5s
            withAnimation {
                showingSuccessBanner = false
            }
        }
    }
}

// MARK: - Skill Row Button

private struct SkillRowButton: View {
    let skill: OfficialSkill
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        DifficultyBadge(difficulty: skill.difficulty)

                        if skill.isSequence {
                            Label("Sequence", systemImage: "link")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()

                Image(systemName: "plus.circle.fill")
                    .foregroundColor(.blue)
                    .imageScale(.large)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Add \(skill.name), \(skill.difficulty)")
        .accessibilityHint("Adds this skill to the routine")
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()

    return AddSkillView(
        routine: routine, sectionName: "Opening", sectionNumber: 1, filterToStuntSkillsOnly: false
    )
    .environment(\.managedObjectContext, context)
    .environmentObject(SkillViewModel())
}
