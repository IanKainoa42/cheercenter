import CoreData
import SwiftUI

struct BulkAddSkillsView: View {
    let routine: Routine
    let sectionName: String
    let sectionNumber: Int16

    @EnvironmentObject var skillViewModel: SkillViewModel
    @StateObject private var pickerViewModel: OfficialSkillPickerViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var selectedSkills: Set<String> = []  // Store skill IDs
    @State private var showingSaveConfirmation = false

    init(routine: Routine, sectionName: String, sectionNumber: Int16) {
        self.routine = routine
        self.sectionName = sectionName
        self.sectionNumber = sectionNumber
        self._pickerViewModel = StateObject(
            wrappedValue: OfficialSkillPickerViewModel(teamLevel: Int(routine.team?.level ?? 1))
        )
    }

    private var selectedSkillsArray: [OfficialSkill] {
        pickerViewModel.allSkills.filter { selectedSkills.contains($0.id) }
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
            .searchable(text: $pickerViewModel.searchText, prompt: "Search skills...")
            .task {
                await pickerViewModel.loadSkills()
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
        if pickerViewModel.isLoading {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Loading Level \(pickerViewModel.teamLevel) Skills...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if pickerViewModel.filteredSkills.isEmpty {
            if #available(iOS 17.0, *) {
                ContentUnavailableView {
                    Label(
                        pickerViewModel.searchText.isEmpty ? "No Skills Available" : "No Results",
                        systemImage: "magnifyingglass")
                } description: {
                    if pickerViewModel.searchText.isEmpty {
                        Text("No skills found for Level \(pickerViewModel.teamLevel)")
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
                    Text(pickerViewModel.searchText.isEmpty ? "No Skills Available" : "No Results")
                        .font(.headline)
                    if pickerViewModel.searchText.isEmpty {
                        Text("No skills found for Level \(pickerViewModel.teamLevel)")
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
                                "Select All (\(pickerViewModel.filteredSkills.count))",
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

                ForEach(pickerViewModel.groupedSkills, id: \.category) { group in
                    SwiftUI.Section {
                        ForEach(group.skills, id: \.id) { skill in
                            SelectableSkillRow(
                                skill: skill,
                                isSelected: selectedSkills.contains(skill.id),
                                onToggle: {
                                    toggleSkillSelection(skill)
                                }
                            )
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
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
                skillsToSelect = pickerViewModel.filteredSkills.filter { $0.category == category }
            } else {
                skillsToSelect = pickerViewModel.filteredSkills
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

        // Notify observers that skill assignments have changed (triggers scoring update)
        NotificationCenter.default.post(name: .skillAssignmentChanged, object: nil)
    }
}

// MARK: - Selectable Skill Row

// MARK: - Selectable Skill Row

private struct SelectableSkillRow: View {
    let skill: OfficialSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 16) {
                // Leading Icon
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 24, height: 24)

                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    } else {
                        Circle()
                            .strokeBorder(Color.secondary.opacity(0.3), lineWidth: 2)
                            .frame(width: 24, height: 24)
                    }
                }
                .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 6) {
                    Text(skill.name)
                        .font(.body)
                        .fontWeight(isSelected ? .semibold : .medium)
                        .foregroundColor(isSelected ? .primary : .primary)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        DifficultyBadge(difficulty: skill.difficulty)

                        if skill.isSequence {
                            Label("Sequence", systemImage: "link")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.1))
                                .cornerRadius(4)
                        }
                    }
                }

                Spacer()
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        isSelected
                            ? Color.blue.opacity(0.1)
                            : Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
