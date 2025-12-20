import Foundation
import SwiftUI

struct WizardSkillPickerView: View {
    let teamLevel: Int
    let onSelect: (OfficialSkill) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoading = true
    @State private var searchText = ""

    private var filteredSkills: [OfficialSkill] {
        if searchText.isEmpty {
            return allSkills
        }
        return allSkills.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.category.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var groupedSkills: [(category: String, skills: [OfficialSkill])] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return grouped.map { (category: $0.key, skills: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.category < $1.category }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading level \(teamLevel) skills...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else if allSkills.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.title)
                            .foregroundColor(.secondary)
                        Text("No skills found for Level \(teamLevel)")
                            .font(.headline)
                    }
                } else {
                    List {
                        ForEach(groupedSkills, id: \.category) { group in
                            SwiftUI.Section(header: Text(group.category)) {
                                ForEach(group.skills) { skill in
                                    Button(action: {
                                        onSelect(skill)
                                        dismiss()
                                    }) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(skill.name)
                                                    .font(.body)
                                                Text(skill.difficulty)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            Spacer()
                                            Image(systemName: "plus.circle")
                                                .foregroundColor(.blue)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search skills")
                }
            }
            .navigationTitle("Select Official Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            loadSkills()
        }
    }

    private func loadSkills() {
        Task {
            let skills = await OfficialSkillsData.shared.getSkillsForLevel(teamLevel)
            await MainActor.run {
                self.allSkills = skills
                self.isLoading = false
            }
        }
    }
}
