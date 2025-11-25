import CoreData
import SwiftUI

struct AddSkillView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16
    let filterToStuntSkillsOnly: Bool

    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var searchText = ""
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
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
    }

    private var teamLevel: Int {
        Int(routine.team?.level ?? 1)
    }

    // Filter skills based on search and stunt filter
    private var filteredSkills: [OfficialSkill] {
        var skills = allSkills

        // Apply stunt filter if needed
        if filterToStuntSkillsOnly {
            skills = skills.filter { skill in
                let name = skill.name.lowercased()
                return name.contains("stunt") || name.contains("toss") || name.contains("lib")
                    || name.contains("extension") || skill.category.lowercased().contains("stunt")
            }
        }

        // Apply search filter
        if !searchText.isEmpty {
            skills = skills.filter { skill in
                skill.name.localizedCaseInsensitiveContains(searchText)
                    || skill.category.localizedCaseInsensitiveContains(searchText)
                    || skill.difficulty.localizedCaseInsensitiveContains(searchText)
            }
        }

        return skills
    }

    // Group skills by category
    private var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return grouped.map { (category: $0.key, skills: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.category < $1.category }
    }

    var body: some View {
        NavigationStack {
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
                        .cornerRadius(12)
                        .shadow(radius: 8)
                        .padding()
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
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
                    if isLoadingSkills {
                        ProgressView()
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search skills...")
            .onAppear {
                loadSkills()
            }
        }
    }

    @ViewBuilder
    private var skillsList: some View {
        if isLoadingSkills {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Loading Level \(teamLevel) Skills...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredSkills.isEmpty {
            if #available(iOS 17.0, *) {
                ContentUnavailableView {
                    Label(
                        searchText.isEmpty ? "No Skills Available" : "No Results",
                        systemImage: "magnifyingglass")
                } description: {
                    if searchText.isEmpty {
                        Text("No skills found for Level \(teamLevel)")
                    } else {
                        Text("Try a different search term")
                    }
                }
            } else {
                // Fallback for iOS < 17
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text(searchText.isEmpty ? "No Skills Available" : "No Results")
                        .font(.headline)
                        .foregroundColor(.primary)
                    if searchText.isEmpty {
                        Text("No skills found for Level \(teamLevel)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Try a different search term")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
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
                                skill: skill,
                                onTap: {
                                    addSkillToRoutine(skill)
                                })
                        }
                    } header: {
                        Text(group.category)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func loadSkills() {
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let skills):
                    self.allSkills = skills
                case .failure(let error):
                    AppLogger.error(
                        "Failed to add skill: \(error.localizedDescription)", category: .ui)
                    self.allSkills = []
                }
                self.isLoadingSkills = false
            }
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

        // Show success feedback
        showSuccessFeedback(for: skill.name)
    }

    private func showSuccessFeedback(for skillName: String) {
        lastAddedSkillName = skillName
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showingSuccessBanner = true
        }

        // Auto-hide after 1.5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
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
    }
}

// MARK: - Difficulty Badge

private struct DifficultyBadge: View {
    let difficulty: String

    private var color: Color {
        DifficultyColorHelper.color(
            for: OfficialSkill(
                name: "",
                difficulty: difficulty,
                isSequence: false,
                sequenceSkills: nil,
                category: "",
                level: 1
            ))
    }

    var body: some View {
        Text(difficulty)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color)
            .cornerRadius(6)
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
