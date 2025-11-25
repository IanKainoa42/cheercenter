import CoreData
import SwiftUI

struct BulkAddSkillsView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16

    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var searchText = ""
    @State private var allSkills: [OfficialSkill] = []
    @State private var selectedSkills: Set<String> = []  // Store skill IDs
    @State private var isLoadingSkills = true
    @State private var showingSaveConfirmation = false

    init(routine: Routine, sectionName: String, sectionNumber: Int16) {
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
    }

    private var teamLevel: Int {
        Int(routine.team?.level ?? 1)
    }

    private var filteredSkills: [OfficialSkill] {
        if searchText.isEmpty {
            return allSkills
        }
        return allSkills.filter { skill in
            skill.name.localizedCaseInsensitiveContains(searchText)
                || skill.category.localizedCaseInsensitiveContains(searchText)
                || skill.difficulty.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return grouped.map { (category: $0.key, skills: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.category < $1.category }
    }

    private var selectedSkillsArray: [OfficialSkill] {
        allSkills.filter { selectedSkills.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                skillsList

                if !selectedSkills.isEmpty {
                    selectionFooter
                }
            }
            .navigationTitle("Bulk Add to \(sectionName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if !selectedSkills.isEmpty {
                        Button("Clear All") {
                            withAnimation {
                                selectedSkills.removeAll()
                            }
                        }
                        .foregroundColor(.red)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search skills...")
            .onAppear {
                loadSkills()
            }
            .alert("Add \(selectedSkills.count) Skills?", isPresented: $showingSaveConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Add All", role: .destructive) {
                    addSelectedSkills()
                    dismiss()
                }
            } message: {
                Text("This will add \(selectedSkills.count) skills to \(sectionName).")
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
                // Fallback for iOS versions prior to 17.0
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text(searchText.isEmpty ? "No Skills Available" : "No Results")
                        .font(.headline)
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
                .padding()
            }
        } else {
            List {
                // Quick selection buttons
                SwiftUI.Section {
                    HStack {
                        Button {
                            selectAllInCategory(nil)
                        } label: {
                            Label(
                                "Select All (\(filteredSkills.count))",
                                systemImage: "checkmark.circle")
                        }

                        Spacer()

                        if !selectedSkills.isEmpty {
                            Text("\(selectedSkills.count) selected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                ForEach(groupedSkills, id: \.category) { group in
                    SwiftUI.Section {
                        ForEach(group.skills, id: \.id) { skill in
                            SelectableSkillRow(
                                skill: skill,
                                isSelected: selectedSkills.contains(skill.id),
                                onToggle: {
                                    toggleSkillSelection(skill)
                                }
                            )
                        }
                    } header: {
                        HStack {
                            Text(group.category)
                            Spacer()
                            Button("Select All") {
                                selectAllInCategory(group.category)
                            }
                            .font(.caption)
                            .textCase(nil)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private var selectionFooter: some View {
        VStack(spacing: 12) {
            // Selected count
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.blue)
                Text("\(selectedSkills.count) skills selected")
                    .fontWeight(.medium)
                Spacer()
            }
            .padding(.horizontal)

            // Add button
            Button {
                showingSaveConfirmation = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add \(selectedSkills.count) Skills to Section")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
                .fontWeight(.semibold)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(Color(.systemGroupedBackground))
        .shadow(color: .black.opacity(0.1), radius: 8, y: -4)
    }

    private func loadSkills() {
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let skills):
                    self.allSkills = skills
                case .failure(let error):
                    AppLogger.error(
                        "Failed to add skills: \(error.localizedDescription)", category: .ui)
                    self.allSkills = []
                }
                self.isLoadingSkills = false
            }
        }
    }

    private func toggleSkillSelection(_ skill: OfficialSkill) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if selectedSkills.contains(skill.id) {
                selectedSkills.remove(skill.id)
            } else {
                selectedSkills.insert(skill.id)
            }
        }
    }

    private func selectAllInCategory(_ category: String?) {
        withAnimation {
            let skillsToSelect: [OfficialSkill]
            if let category = category {
                skillsToSelect = filteredSkills.filter { $0.category == category }
            } else {
                skillsToSelect = filteredSkills
            }

            let ids = Set(skillsToSelect.map { $0.id })
            selectedSkills.formUnion(ids)
        }
    }

    private func addSelectedSkills() {
        let skillService = SkillManagementService(context: viewContext)

        for skill in selectedSkillsArray {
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
        }
    }
}

// MARK: - Selectable Skill Row

private struct SelectableSkillRow: View {
    let skill: OfficialSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 12) {
                // Checkbox
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .secondary)
                    .imageScale(.large)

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
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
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

    return BulkAddSkillsView(routine: routine, sectionName: "Opening", sectionNumber: 1)
        .environment(\.managedObjectContext, context)
        .environmentObject(SkillViewModel())
}
